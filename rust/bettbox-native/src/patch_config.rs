//! 配置改写的整管道：输入输出都是 JSON 结构，无 IO、无全局状态。
//!
//! 对应 Dart 侧 `lib/common/config_patch.dart` 的 `applyConfigPatch`
//! （由 `lib/state.dart` 的 `patchRawConfig` 抽取而来）。差分测试见
//! `test/rust/patch_config_diff_test.dart`。
//!
//! 输入结构见 Dart 侧文档注释。宿主职责（读 profile 文件、跑 JS 脚本、解析
//! `ClashConfig`、取应用数据目录）留在 Dart，这里只做对配置 map 的手术。
//!
//! 与 Dart 的已知差异（只在畸形输入上体现）：
//! - `nodeExcludeFilter` 用本 crate 的 [`crate::regex_matcher`]（QuickJS libregexp，非 unicode
//!   模式，与 Dart `RegExp` 同语义）；模式语法错误时与 Dart 的 `catch (_) {}` 一致，跳过过滤。
//! - `tun` 不是对象、`proxy-groups` 元素不是对象等情形，这里返回错误（FFI 侧得到 NULL），
//!   Dart 会直接抛异常。

use std::collections::HashSet;

use serde_json::{json, Map, Value};

use crate::dns_override::apply_dns_node_override;
use crate::group_switch::apply_group_switches;
use crate::regex_matcher::RegexMatcher;
use crate::rule::{ParsedRule, RuleAction};

const EXTERNAL_UI_URL: &str =
    "https://github.com/Zephyruso/zashboard/releases/latest/download/dist.zip";
const MSFT_NCSI_HOSTS: [&str; 2] = ["131.107.255.255", "fd3e:4f5a:5b81::1"];
const QUIC_RULE: &str = "AND,((NETWORK,UDP),(DST-PORT,443)),REJECT";
const QUIC_RULE_EXCLUDE_CHINA: &str = "AND,((NETWORK,UDP),(DST-PORT,443),(NOT,((OR,((GEOSITE,geolocation-cn),(GEOIP,CN,no-resolve)))))),REJECT";

/// 把 Windows 路径转成可安全放进 `PROCESS-PATH-REGEX` 的模式（`^…$` 锚定）。
///
/// 逻辑规则（`NOT`/`OR`/`AND`）的解析器按裸 `(` `)` 切分子规则，而
/// `Program Files (x86)` 一类路径必含括号——所以括号一律写成 `\x28`/`\x29`，
/// 不留任何裸括号给 `logic.format`。逗号同理写成 `\x2c`：内核先按逗号切段再
/// `Trim(" ")`，路径里的「, 」会被压成「,」而与真实路径不等。其余正则元字符照常转义。
fn process_path_regex(path: &str) -> String {
    let mut escaped = String::with_capacity(path.len() * 2);
    for c in path.chars() {
        match c {
            '(' => escaped.push_str("\\x28"),
            ')' => escaped.push_str("\\x29"),
            ',' => escaped.push_str("\\x2c"),
            '\\' => escaped.push_str("\\\\"),
            '.' | '+' | '*' | '?' | '^' | '$' | '[' | ']' | '|' | '{' | '}' => {
                escaped.push('\\');
                escaped.push(c);
            }
            _ => escaped.push(c),
        }
    }
    format!("^{}$", escaped)
}

/// 跑完整条改写管道，返回改写后的配置。
pub fn patch_config(input: &Value) -> Result<Value, String> {
    let raw_config = object_of(input, "rawConfig")?;
    let patch = object_of(input, "patch")?;
    let profile = object_of(input, "profile")?;
    let env = object_of(input, "env")?;

    let is_android = env_bool(env, "isAndroid");
    let is_linux = env_bool(env, "isLinux");
    let profile_id = env_str(profile, "id");

    let mut config = raw_config.clone();
    let original_proxy_groups = config.get("proxy-groups").cloned();

    let external_controller = take(patch, "external-controller");
    let allow_lan = env_bool(patch, "allow-lan");
    config.insert(
        "external-controller".to_string(),
        match (allow_lan, external_controller.as_str()) {
            (true, Some(value)) => Value::String(value.replace("127.0.0.1", "0.0.0.0")),
            _ => external_controller.clone(),
        },
    );
    if external_controller.as_str() == Some("127.0.0.1:9090") {
        if let Some(secret) = patch.get("secret").and_then(Value::as_str) {
            if !secret.is_empty() {
                config.insert("secret".to_string(), Value::String(secret.to_string()));
            }
        }
    }
    config.insert("external-ui".to_string(), env_value(env, "uiPath"));
    config.insert(
        "external-ui-url".to_string(),
        Value::String(EXTERNAL_UI_URL.to_string()),
    );
    config.remove("external-ui-name");
    if config.get("interface-name").is_none_or(Value::is_null) {
        config.insert("interface-name".to_string(), Value::String(String::new()));
    }

    for key in [
        "tcp-concurrent",
        "unified-delay",
        "ipv6",
        "log-level",
        "keep-alive-interval",
        "mixed-port",
        "redir-port",
        "tproxy-port",
        "find-process-mode",
        "allow-lan",
        "mode",
        "geodata-loader",
        "geox-url",
        "global-ua",
    ] {
        config.insert(key.to_string(), take(patch, key));
    }
    // 先清零再按配置写入，顺序与原实现一致。
    config.insert("port".to_string(), json!(0));
    config.insert("socks-port".to_string(), json!(0));
    for key in ["port", "socks-port"] {
        config.insert(key.to_string(), take(patch, key));
    }

    let patch_tun = nested_object(patch, "tun")?;
    if config.get("tun").is_none_or(Value::is_null) {
        config.insert("tun".to_string(), Value::Object(Map::new()));
    }
    let tun = ensure_object(&mut config, "tun")?;
    for key in [
        "enable",
        "device",
        "stack",
        "route-address",
        "route-exclude-address",
    ] {
        tun.insert(key.to_string(), take(patch_tun, key));
    }
    let dns_hijack = patch_tun
        .get("dns-hijack")
        .and_then(Value::as_array)
        .filter(|list| !list.is_empty())
        .cloned()
        .unwrap_or_else(|| vec![Value::String("any:53".to_string())]);
    tun.insert("dns-hijack".to_string(), Value::Array(dns_hijack));
    // 安卓只能用用户态栈：`system`/`mixed` 的 TCP 由内核 TCP 承接，而本应用被排除在
    // 自己的 VPN 之外时，回包会按物理路由发出、进不了 TUN，TUN 内 TCP 全断（UDP 走
    // 用户态栈，所以 DNS 劫持看起来仍正常）。见 `.grok/stage-log.md` §243。
    // `gvisor` 同为用户态栈，保留它供排查时手动切换。
    if is_android {
        let stack = tun
            .get("stack")
            .and_then(Value::as_str)
            .unwrap_or_default();
        if stack.is_empty() || stack == "mixed" || stack == "system" {
            tun.insert("stack".to_string(), Value::String("mips".to_string()));
        }
    }
    tun.insert("auto-route".to_string(), Value::Bool(!is_android));
    tun.insert(
        "auto-detect-interface".to_string(),
        Value::Bool(!is_android),
    );
    tun.insert("auto-redirect".to_string(), Value::Bool(is_linux));
    for key in [
        "strict-route",
        "endpoint-independent-nat",
        "disable-icmp-forwarding",
        "mtu",
    ] {
        tun.insert(key.to_string(), take(patch_tun, key));
    }

    config.insert("geodata-mode".to_string(), Value::Bool(false));

    // sniffer 端口统一转成字符串（内核要求）。注意这一步在 `sniffer ??= {}` 之前，
    // 作用于 profile 自带的 sniffer。
    if let Some(sniff) = config
        .get_mut("sniffer")
        .and_then(Value::as_object_mut)
        .and_then(|sniffer| sniffer.get_mut("sniff"))
        .and_then(Value::as_object_mut)
    {
        for entry in sniff.values_mut() {
            if let Some(ports) = entry.get_mut("ports") {
                if let Some(list) = ports.as_array() {
                    let converted: Vec<Value> = list
                        .iter()
                        .map(|item| Value::String(text_of(item)))
                        .collect();
                    *ports = Value::Array(converted);
                }
            }
        }
    }

    if config.get("profile").is_none_or(Value::is_null) {
        config.insert("profile".to_string(), Value::Object(Map::new()));
    }
    rewrite_provider_paths(&mut config, "proxy-providers", &profile_id, "proxies", env)?;
    rewrite_provider_paths(&mut config, "rule-providers", &profile_id, "rules", env)?;

    let profile_map = ensure_object(&mut config, "profile")?;
    for key in ["store-selected", "store-fake-ip"] {
        if profile_map.get(key).is_none_or(Value::is_null) {
            profile_map.insert(key.to_string(), Value::Bool(true));
        }
    }

    if config.get("hosts").is_none_or(Value::is_null) {
        config.insert("hosts".to_string(), Value::Object(Map::new()));
    }
    let hosts = ensure_object(&mut config, "hosts")?;
    if let Some(patch_hosts) = patch.get("hosts").and_then(Value::as_object) {
        for (key, value) in patch_hosts {
            hosts.insert(key.clone(), split_by_multiple_separators(&text_of(value)));
        }
    }
    hosts.insert(
        "dns.msftncsi.com".to_string(),
        json!(MSFT_NCSI_HOSTS.to_vec()),
    );

    if config.get("dns").is_none_or(Value::is_null) {
        config.insert("dns".to_string(), Value::Object(Map::new()));
    }
    let is_enable_dns = config
        .get("dns")
        .and_then(|dns| dns.get("enable"))
        .and_then(Value::as_bool)
        .unwrap_or(false);
    if env_bool(env, "overrideDns") || !is_enable_dns {
        let original_dns = config.get("dns").cloned();
        let original_hosts = config.get("hosts").cloned();
        let patch_dns = nested_object(patch, "dns")?;

        let mut dns = patch_dns.clone();
        if !is_enable_dns {
            let mut nameserver = patch_dns
                .get("nameserver")
                .and_then(Value::as_array)
                .cloned()
                .unwrap_or_default();
            nameserver.push(Value::String("system://".to_string()));
            dns.insert("nameserver".to_string(), Value::Array(nameserver));
        }
        let mut policy = Map::new();
        if let Some(entries) = dns.get("nameserver-policy").and_then(Value::as_object) {
            for (key, value) in entries {
                policy.insert(key.clone(), split_by_multiple_separators(&text_of(value)));
            }
        }
        dns.insert("nameserver-policy".to_string(), Value::Object(policy));
        config.insert("dns".to_string(), Value::Object(dns));

        // `apply_dns_node_override` 收的是整份配置的 `Value`，这里临时换手一次。
        let mut holder = Value::Object(std::mem::take(&mut config));
        apply_dns_node_override(&mut holder, original_dns.as_ref(), original_hosts.as_ref());
        if let Value::Object(back) = holder {
            config = back;
        }
    }

    if let Some(fallback_filter) = config
        .get_mut("dns")
        .and_then(Value::as_object_mut)
        .and_then(|dns| dns.get_mut("fallback-filter"))
        .and_then(Value::as_object_mut)
    {
        fallback_filter.remove("geosite");
    }

    if is_android {
        let no_providers =
            config.get("proxy-providers").is_none() && config.get("rule-providers").is_none();
        if let Some(dns) = config.get_mut("dns").and_then(Value::as_object_mut) {
            if let Some(listen) = dns.get("listen").and_then(Value::as_str) {
                let listen = listen.to_string();
                if listen.ends_with(":53") {
                    dns.insert(
                        "listen".to_string(),
                        Value::String(listen.replace(":53", ":10053")),
                    );
                }
                let has_local = match dns.get("proxy-server-nameserver") {
                    Some(Value::Array(list)) => list
                        .iter()
                        .any(|item| text_of(item).starts_with("127.0.0.1")),
                    Some(Value::String(text)) => text.starts_with("127.0.0.1"),
                    _ => false,
                };
                if no_providers && has_local && listen.starts_with("0.0.0.0") {
                    dns.insert(
                        "listen".to_string(),
                        Value::String(format!("127.0.0.1{}", &listen["0.0.0.0".len()..])),
                    );
                }
            }
        }
    }

    if config.get("ntp").is_none_or(Value::is_null) {
        config.insert("ntp".to_string(), Value::Object(Map::new()));
    }
    if env_bool(env, "overrideNtp") {
        config.insert("ntp".to_string(), take(patch, "ntp"));
    }
    if is_android {
        ensure_object(&mut config, "ntp")?
            .insert("write-to-system".to_string(), Value::Bool(false));
    }

    if config.get("sniffer").is_none_or(Value::is_null) {
        config.insert("sniffer".to_string(), Value::Object(Map::new()));
    }
    if env_bool(env, "overrideSniffer") {
        config.insert("sniffer".to_string(), take(patch, "sniffer"));
    }

    let gui_tunnels = patch
        .get("tunnels")
        .and_then(Value::as_array)
        .cloned()
        .unwrap_or_default();
    if !gui_tunnels.is_empty() {
        let mut tunnels = config
            .get("tunnels")
            .and_then(Value::as_array)
            .cloned()
            .unwrap_or_default();
        tunnels.extend(gui_tunnels);
        config.insert("tunnels".to_string(), Value::Array(tunnels));
    }

    if config.get("experimental").is_none_or(Value::is_null) {
        config.insert("experimental".to_string(), Value::Object(Map::new()));
    }
    if env_bool(env, "overrideExperimental") {
        config.insert("experimental".to_string(), take(patch, "experimental"));
    }

    apply_node_filter(&mut config, env)?;
    normalize_tolerance(&mut config);

    let mut rules = match (config.remove("rules"), config.remove("rule")) {
        (Some(Value::Array(rules)), _) => rules,
        (_, Some(Value::Array(rules))) => rules,
        _ => Vec::new(),
    };

    let script_override = env_bool(profile, "useScriptOverride");
    let added_rules = env
        .get("scriptAddedRules")
        .and_then(Value::as_array)
        .cloned()
        .unwrap_or_default();
    let script_active =
        (env_bool(env, "hasCurrentScript") || !added_rules.is_empty()) && script_override;

    let override_data = nested_object(profile, "overrideData")?;
    if env_bool(override_data, "enable") && !script_active {
        let running_rule = override_data
            .get("rules")
            .and_then(Value::as_array)
            .cloned()
            .unwrap_or_default();
        if override_data.get("type").and_then(Value::as_str) == Some("override") {
            rules = running_rule;
        } else {
            rules = running_rule.into_iter().chain(rules).collect();
        }
    }

    if script_override && !added_rules.is_empty() {
        rules = added_rules.into_iter().chain(rules).collect();
    }

    if env_bool(env, "disableQuic") {
        let is_russian = env
            .get("locale")
            .and_then(Value::as_str)
            .map(|locale| locale.to_lowercase().starts_with("ru"))
            .unwrap_or(false);
        let quic_rule = if env_bool(env, "excludeChina") && !is_russian {
            QUIC_RULE_EXCLUDE_CHINA
        } else {
            QUIC_RULE
        };
        rules.insert(0, Value::String(quic_rule.to_string()));
    }

    // 桌面进程分流（§22 轻量档）。进程规则是代理设置的例外层，插在规则链最前：
    // 黑名单把名单内进程强制判 DIRECT，白名单把名单内进程强制送到代理出口；
    // 名单外进程一律回到「出站模式 + 规则链」的判定，与关闭进程分流时一致。
    //
    // 全局 / 直连模式不走规则链，进程例外会整体失效。因此启用时让内核以 rule
    // 模式运行，并用末条 MATCH 复现用户选择的模式；关闭时模式原样不动。
    let access_mode = env_str(env, "processAccessMode");
    let access_paths = normalized_process_paths(env);
    let access_enabled =
        !access_paths.is_empty() && matches!(access_mode.as_str(), "blacklist" | "whitelist");
    let access_has_proxy = access_enabled && has_proxy_outbound(&config);
    if access_enabled {
        match config.get("mode").and_then(Value::as_str) {
            Some("global") if access_has_proxy => {
                rules = vec![Value::String("MATCH,GLOBAL".to_string())];
                config.insert("mode".to_string(), json!("rule"));
            }
            Some("direct") => {
                rules = vec![Value::String("MATCH,DIRECT".to_string())];
                config.insert("mode".to_string(), json!("rule"));
            }
            _ => {}
        }
    }

    if config.get("proxy-groups").is_none_or(Value::is_null) {
        if let Some(original) = original_proxy_groups {
            config.insert("proxy-groups".to_string(), original);
        }
    }

    apply_proxy_field_patches(&mut config);

    let switches = profile
        .get("groupSwitches")
        .cloned()
        .unwrap_or_else(|| Value::Object(Map::new()));
    let (groups, mut rules) = apply_group_switches(
        config.get("proxy-groups").unwrap_or(&Value::Null),
        &Value::Array(rules),
        &switches,
        script_active,
    );
    if !groups.is_null() {
        config.insert("proxy-groups".to_string(), groups);
    }

    // 白名单出口必须在分组开关之后解析：被禁用分组的目标已被改写成 PASS。
    if access_enabled {
        let target = match access_mode.as_str() {
            "blacklist" => Some("DIRECT".to_string()),
            _ => whitelist_target(&rules, access_has_proxy),
        };
        if let Some(target) = target {
            let access_rules = process_access_rules(&access_paths, &target);
            for (i, rule) in access_rules.into_iter().enumerate() {
                if let Some(list) = rules.as_array_mut() {
                    list.insert(i, rule);
                }
            }
            // 进程规则生效的前提是内核能解析进程路径；桌面默认 off，这里强制打开。
            config.insert("find-process-mode".to_string(), json!("always"));
        }
    }

    config.remove("rule");
    config.insert("rules".to_string(), rules);

    Ok(Value::Object(config))
}

/// 名单路径规范化：trim、丢空串、按 Windows 语义（大小写不敏感）去重并稳定排序，
/// 保证同一名单生成同一规则串。
fn normalized_process_paths(env: &Map<String, Value>) -> Vec<String> {
    let Some(list) = env.get("processAccessPaths").and_then(Value::as_array) else {
        return Vec::new();
    };
    let mut seen = HashSet::new();
    let mut paths: Vec<String> = Vec::new();
    for path in list.iter().filter_map(Value::as_str) {
        let path = path.trim();
        if path.is_empty() {
            continue;
        }
        if seen.insert(path.to_lowercase()) {
            paths.push(path.to_string());
        }
    }
    paths.sort_by_key(|path| path.to_lowercase());
    paths
}

/// 配置里是否存在可用的代理出口（`proxies` 或 `proxy-groups` 非空）。
fn has_proxy_outbound(config: &Map<String, Value>) -> bool {
    let non_empty = |key: &str| {
        config
            .get(key)
            .and_then(Value::as_array)
            .is_some_and(|list| !list.is_empty())
    };
    non_empty("proxies") || non_empty("proxy-groups")
}

/// 白名单出口 `P`：最终规则链里第一条 `MATCH` 的目标；目标为直连 / 拒绝一类的
/// 非代理出口时回退 `GLOBAL`（内核在有任何代理时一定创建该保留分组）。
/// 配置没有任何代理时返回 `None`，调用方不生成白名单规则。
fn whitelist_target(rules: &Value, has_proxy: bool) -> Option<String> {
    if !has_proxy {
        return None;
    }
    let target = rules
        .as_array()
        .and_then(|list| {
            list.iter().find_map(|rule| {
                let parsed = ParsedRule::parse(rule.as_str()?);
                (parsed.action == RuleAction::Match).then_some(parsed.target)
            })
        })
        .flatten();
    match target {
        Some(name) if !name.is_empty() && !is_non_proxy_target(&name) => Some(name),
        _ => Some("GLOBAL".to_string()),
    }
}

fn is_non_proxy_target(name: &str) -> bool {
    ["DIRECT", "REJECT", "REJECT-DROP", "PASS", "COMPATIBLE"]
        .iter()
        .any(|reserved| reserved.eq_ignore_ascii_case(name))
}

/// 逐路径生成进程例外规则。路径含逗号时必须用 `PROCESS-PATH-REGEX` 并写成 `\x2c`：
/// 内核解析规则会按逗号切段再 `Trim(" ")`，路径中间的「, 」会被压成「,」。
fn process_access_rules(paths: &[String], target: &str) -> Vec<Value> {
    paths
        .iter()
        .map(|path| {
            let rule = if path.contains(',') {
                format!("PROCESS-PATH-REGEX,{},{}", process_path_regex(path), target)
            } else {
                format!("PROCESS-PATH,{},{}", path, target)
            };
            Value::String(rule)
        })
        .collect()
}

/// 节点过滤：把匹配 `nodeExcludeFilter` 的节点从分组里剔除，并按需补 `timeout`。
fn apply_node_filter(
    config: &mut Map<String, Value>,
    env: &Map<String, Value>,
) -> Result<(), String> {
    let node_exclude_filter = env_str(env, "nodeExcludeFilter");
    let health_check_timeout = env
        .get("healthCheckTimeout")
        .and_then(Value::as_i64)
        .unwrap_or(0);
    if (node_exclude_filter.is_empty() && health_check_timeout == 5000)
        || !config.get("proxy-groups").is_some_and(Value::is_array)
    {
        return Ok(());
    }

    let filter_regex = if node_exclude_filter.is_empty() {
        None
    } else {
        // 编译失败（模式语法非法）时与 Dart 侧 `try { RegExp(...) } catch (_) {}` 一致：
        // 跳过节点过滤，而不是让整条管道失败。
        RegexMatcher::compile(&node_exclude_filter).ok()
    };

    let mut protected_names: HashSet<String> =
        ["DIRECT", "REJECT", "REJECT-DROP", "COMPATIBLE", "PASS"]
            .iter()
            .map(|name| name.to_string())
            .collect();
    let mut groups = config
        .remove("proxy-groups")
        .and_then(|value| match value {
            Value::Array(groups) => Some(groups),
            _ => None,
        })
        .unwrap_or_default();
    for group in &groups {
        if let Some(name) = group.get("name").and_then(Value::as_str) {
            protected_names.insert(name.to_string());
        }
    }

    for group in groups.iter_mut() {
        let Some(group) = group.as_object_mut() else {
            continue;
        };
        if filter_regex.is_some() && group.get("use").is_some_and(|use_| !use_.is_null()) {
            let existing = group.get("exclude-filter").and_then(Value::as_str);
            let merged = match existing {
                Some(existing) if !existing.is_empty() => {
                    format!("{existing}|{node_exclude_filter}")
                }
                _ => node_exclude_filter.clone(),
            };
            group.insert("exclude-filter".to_string(), Value::String(merged));
        }

        if filter_regex.is_some() && group.get("proxies").is_some_and(Value::is_array) {
            let regex = filter_regex.as_ref();
            let mut filtered: Vec<Value> = group
                .get("proxies")
                .and_then(Value::as_array)
                .map(|proxies| {
                    proxies
                        .iter()
                        .filter(|item| match (item.as_str(), regex) {
                            (Some(name), Some(regex)) => {
                                protected_names.contains(name) || !regex.is_match(name)
                            }
                            _ => true,
                        })
                        .cloned()
                        .collect()
                })
                .unwrap_or_default();
            let use_is_empty = match group.get("use") {
                None | Some(Value::Null) => true,
                Some(Value::Array(list)) => list.is_empty(),
                _ => false,
            };
            if filtered.is_empty() && use_is_empty {
                filtered.push(Value::String("DIRECT".to_string()));
            }
            group.insert("proxies".to_string(), Value::Array(filtered));
        }

        if health_check_timeout != 5000 && group.get("timeout").is_none_or(Value::is_null) {
            group.insert("timeout".to_string(), json!(health_check_timeout));
        }
    }

    if filter_regex.is_some() {
        if let Some(providers) = config
            .get_mut("proxy-providers")
            .and_then(Value::as_object_mut)
        {
            for provider in providers.values_mut() {
                let Some(provider) = provider.as_object_mut() else {
                    continue;
                };
                let existing = provider.get("exclude-filter").and_then(Value::as_str);
                let merged = match existing {
                    Some(existing) if !existing.is_empty() => {
                        format!("{existing}|{node_exclude_filter}")
                    }
                    _ => node_exclude_filter.clone(),
                };
                provider.insert("exclude-filter".to_string(), Value::String(merged));
            }
        }
    }

    config.insert("proxy-groups".to_string(), Value::Array(groups));
    Ok(())
}

/// `tolerance` 归一化：double 截断为 int，数字字符串转 int。
fn normalize_tolerance(config: &mut Map<String, Value>) {
    let Some(groups) = config.get_mut("proxy-groups").and_then(Value::as_array_mut) else {
        return;
    };
    for group in groups.iter_mut() {
        let Some(group) = group.as_object_mut() else {
            continue;
        };
        match group.get("tolerance") {
            Some(Value::Number(number)) if number.is_f64() => {
                if let Some(value) = number.as_f64() {
                    group.insert("tolerance".to_string(), json!(value as i64));
                }
            }
            Some(Value::String(text)) => {
                if let Ok(value) = text.parse::<i64>() {
                    group.insert("tolerance".to_string(), json!(value));
                }
            }
            _ => {}
        }
    }
}

/// 代理级字段补丁：补 `client-fingerprint`，`reality-opts.short-id` 数字转字符串。
fn apply_proxy_field_patches(config: &mut Map<String, Value>) {
    let global_client_fingerprint = config
        .get("global-client-fingerprint")
        .filter(|value| !value.is_null())
        .cloned();
    let Some(proxies) = config.get_mut("proxies").and_then(Value::as_array_mut) else {
        return;
    };
    for proxy in proxies.iter_mut() {
        let Some(proxy) = proxy.as_object_mut() else {
            continue;
        };
        let kind = proxy
            .get("type")
            .map(text_of)
            .unwrap_or_default()
            .to_lowercase();
        let is_tls = proxy.get("tls").and_then(Value::as_bool).unwrap_or(false);
        let supports = matches!(kind.as_str(), "trojan" | "anytls")
            || (matches!(kind.as_str(), "vmess" | "vless") && is_tls);
        if supports
            && global_client_fingerprint.is_some()
            && proxy.get("client-fingerprint").is_none_or(Value::is_null)
        {
            proxy.insert(
                "client-fingerprint".to_string(),
                global_client_fingerprint.clone().unwrap_or(Value::Null),
            );
        }
        if let Some(short_id) = proxy
            .get_mut("reality-opts")
            .and_then(Value::as_object_mut)
            .and_then(|reality| reality.get_mut("short-id"))
        {
            if short_id.is_number() {
                *short_id = Value::String(text_of(short_id));
            }
        }
    }
}

/// provider 的缓存文件路径（`AppPath.getProvidersFilePath` 的纯函数形态）。
fn rewrite_provider_paths(
    config: &mut Map<String, Value>,
    key: &str,
    profile_id: &str,
    kind: &str,
    env: &Map<String, Value>,
) -> Result<(), String> {
    let profiles_path = env_str(env, "profilesPath");
    let Some(providers) = config.get_mut(key).and_then(Value::as_object_mut) else {
        return Ok(());
    };
    for provider in providers.values_mut() {
        let Some(provider) = provider.as_object_mut() else {
            continue;
        };
        if provider.get("type").and_then(Value::as_str) != Some("http") {
            continue;
        }
        if let Some(url) = provider.get("url").and_then(Value::as_str) {
            let path = join_windows(
                &profiles_path,
                &["providers", profile_id, kind, &md5_hex(url)],
            );
            provider.insert("path".to_string(), Value::String(path));
        }
    }
    Ok(())
}

/// Dart `String.splitByMultipleSeparators`：按 `[, ;]+` 切分并丢空串；
/// 结果多于一段才返回数组，否则原样返回字符串。
fn split_by_multiple_separators(value: &str) -> Value {
    let parts: Vec<&str> = value
        .split([',', ' ', ';'])
        .filter(|part| !part.is_empty())
        .collect();
    if parts.len() > 1 {
        Value::Array(
            parts
                .into_iter()
                .map(|part| Value::String(part.to_string()))
                .collect(),
        )
    } else {
        Value::String(value.to_string())
    }
}

fn md5_hex(value: &str) -> String {
    format!("{:x}", md5::compute(value.as_bytes()))
}

/// `package:path` 的 `join`，本 crate 只服务 Windows。
fn join_windows(base: &str, parts: &[&str]) -> String {
    let mut result = base.trim_end_matches(['\\', '/']).to_string();
    for part in parts {
        result.push('\\');
        result.push_str(part.trim_matches(['\\', '/']));
    }
    result
}

fn object_of<'a>(parent: &'a Value, key: &str) -> Result<&'a Map<String, Value>, String> {
    parent
        .get(key)
        .and_then(Value::as_object)
        .ok_or_else(|| format!("`{key}` 必须是对象"))
}

fn nested_object<'a>(
    parent: &'a Map<String, Value>,
    key: &str,
) -> Result<&'a Map<String, Value>, String> {
    parent
        .get(key)
        .and_then(Value::as_object)
        .ok_or_else(|| format!("`{key}` 必须是对象"))
}

fn ensure_object<'a>(
    parent: &'a mut Map<String, Value>,
    key: &str,
) -> Result<&'a mut Map<String, Value>, String> {
    parent
        .get_mut(key)
        .and_then(Value::as_object_mut)
        .ok_or_else(|| format!("`{key}` 必须是对象"))
}

fn take(parent: &Map<String, Value>, key: &str) -> Value {
    parent.get(key).cloned().unwrap_or(Value::Null)
}

fn env_value(env: &Map<String, Value>, key: &str) -> Value {
    env.get(key).cloned().unwrap_or(Value::Null)
}

fn env_bool(parent: &Map<String, Value>, key: &str) -> bool {
    parent.get(key).and_then(Value::as_bool).unwrap_or(false)
}

fn env_str(parent: &Map<String, Value>, key: &str) -> String {
    parent
        .get(key)
        .and_then(Value::as_str)
        .unwrap_or_default()
        .to_string()
}

/// Dart 侧 `item.toString()` / `shortId.toString()` 的等价物。
fn text_of(value: &Value) -> String {
    match value {
        Value::String(text) => text.clone(),
        Value::Number(number) => number.to_string(),
        Value::Bool(value) => value.to_string(),
        Value::Null => "null".to_string(),
        other => other.to_string(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::ffi::{CStr, CString};
    use std::ptr;

    fn minimal_input() -> Value {
        json!({
            "rawConfig": {
                "proxies": [
                    {"name": "节点1", "type": "ss", "server": "a.example.com"},
                    {"name": "节点2", "type": "ss", "server": "b.example.com"},
                ],
                "proxy-groups": [
                    {"name": "自动选择", "type": "url-test", "proxies": ["节点1", "节点2"]},
                    {"name": "DIRECT", "type": "select", "proxies": ["DIRECT"]},
                ],
                "rules": ["DOMAIN,a.example.com,自动选择", "MATCH,自动选择"],
            },
            "patch": {
                "dns": {"enable": true},
                "tun": {"enable": false, "device": "Bettbox", "dns-hijack": []},
                "ipv6": false,
                "allow-lan": false,
                "external-controller": "127.0.0.1:9090",
                "secret": "s3cret",
                "log-level": "error",
                "mode": "rule",
                "find-process-mode": "off",
                "geodata-loader": "memconservative",
                "mixed-port": 7890,
                "port": 7891,
                "geox-url": {"mmdb": "m", "asn": "a", "geosite": "g"},
                "hosts": {"example.com": "203.0.113.10, 203.0.113.11"},
                "tunnels": [],
                "sniffer": {},
                "ntp": {},
                "experimental": {},
            },
            "profile": {
                "id": "p1",
                "useScriptOverride": true,
                "groupSwitches": {"自动选择": false},
                "overrideData": {"enable": false, "type": "override", "rules": []},
            },
            "env": {
                "isAndroid": false,
                "isLinux": false,
                "uiPath": "C:\\demo\\ui",
                "profilesPath": "C:\\demo\\profiles",
                "nodeExcludeFilter": "",
                "healthCheckTimeout": 5000,
                "scriptAddedRules": [],
                "hasCurrentScript": false,
                "disableQuic": false,
                "excludeChina": false,
                "processAccessMode": "off",
                "processAccessPaths": [],
            },
        })
    }

    #[test]
    fn applies_patch_fields_and_rewrites_rules() {
        let output = patch_config(&minimal_input()).unwrap();
        assert_eq!(output["external-ui"], "C:\\demo\\ui");
        assert_eq!(output["port"], 7891);
        assert_eq!(output["secret"], "s3cret");
        // 禁用分组被移除，指向它的规则改判 PASS。
        assert_eq!(output["proxy-groups"].as_array().unwrap().len(), 1);
        assert_eq!(output["rules"][0], "DOMAIN,a.example.com,PASS");
        assert_eq!(output["rules"][1], "MATCH,PASS");
        assert_eq!(output["hosts"]["dns.msftncsi.com"][0], "131.107.255.255");
        // 多值 hosts 走分隔符切分，单值原样保留字符串。
        assert_eq!(
            output["hosts"]["example.com"],
            json!(["203.0.113.10", "203.0.113.11"])
        );
        assert!(output.get("rule").is_none());
    }

    #[test]
    fn node_filter_is_applied_when_supported() {
        let mut input = minimal_input();
        input["env"]["nodeExcludeFilter"] = json!("节点2");
        // 关掉分组开关，否则 `自动选择` 会被移除、看不到过滤结果。
        input["profile"]["groupSwitches"] = json!({});
        let output = patch_config(&input).unwrap();
        let members = output["proxy-groups"][0]["proxies"].as_array().unwrap();
        assert_eq!(members, &vec![json!("节点1")]);
    }

    #[test]
    fn brace_quantifier_filter_works_after_libregexp() {
        // 旧 mini_regex 对 `{n}` 会整条回退；换成 libregexp 后直接可用，不再需要 Dart 兜底。
        let mut input = minimal_input();
        input["env"]["nodeExcludeFilter"] = json!("^节点1{1}$");
        input["profile"]["groupSwitches"] = json!({});
        let output = patch_config(&input).unwrap();
        let members = output["proxy-groups"][0]["proxies"].as_array().unwrap();
        assert_eq!(members, &vec![json!("节点2")]);
    }

    #[test]
    fn invalid_filter_pattern_skips_filtering_like_dart() {
        // Dart 侧 `try { RegExp(...) } catch (_) {}`：语法错误时 filterRegex 为 null、
        // 整段过滤被跳过。Rust 现在与之一致，而不是让整条管道失败。
        let mut input = minimal_input();
        input["env"]["nodeExcludeFilter"] = json!("[a");
        input["profile"]["groupSwitches"] = json!({});
        let output = patch_config(&input).unwrap();
        let members = output["proxy-groups"][0]["proxies"].as_array().unwrap();
        assert_eq!(members, &vec![json!("节点1"), json!("节点2")]);
    }

    #[test]
    fn android_forces_userspace_tun_stack() {
        // `system`/`mixed` 的 TCP 走内核 TCP，安卓上本应用被排除在 VPN 外时回包进不了
        // TUN（§243）。因此安卓配置里这两档一律改写成 mips，gvisor 保留。
        for (input_stack, expected) in [
            ("mixed", "mips"),
            ("system", "mips"),
            ("", "mips"),
            ("mips", "mips"),
            ("gvisor", "gvisor"),
        ] {
            let mut input = minimal_input();
            input["env"]["isAndroid"] = json!(true);
            input["patch"]["tun"]["stack"] = json!(input_stack);
            let output = patch_config(&input).unwrap();
            assert_eq!(
                output["tun"]["stack"], expected,
                "安卓 stack={input_stack:?} 应改写成 {expected}"
            );
        }

        // 非安卓保持用户选择，方便桌面用 system/mixed。
        let mut input = minimal_input();
        input["patch"]["tun"]["stack"] = json!("mixed");
        let output = patch_config(&input).unwrap();
        assert_eq!(output["tun"]["stack"], "mixed");
    }

    #[test]
    fn missing_sections_are_reported_as_errors() {
        let mut input = minimal_input();
        input.as_object_mut().unwrap().remove("patch");
        assert!(patch_config(&input).is_err());

        let mut input = minimal_input();
        input["patch"].as_object_mut().unwrap().remove("tun");
        assert!(patch_config(&input).is_err());
    }

    #[test]
    fn provider_paths_use_the_profiles_directory_and_md5() {
        let mut input = minimal_input();
        input["rawConfig"]["proxy-providers"] = json!({
            "机场A": {"type": "http", "url": "https://example.com/sub.yaml"},
            "本地": {"type": "file", "path": "./local.yaml"},
        });
        let output = patch_config(&input).unwrap();
        let path = output["proxy-providers"]["机场A"]["path"].as_str().unwrap();
        assert!(path.starts_with("C:\\demo\\profiles\\providers\\p1\\proxies\\"));
        assert_eq!(
            path.rsplit('\\').next().unwrap(),
            md5_hex("https://example.com/sub.yaml")
        );
        // 非 http provider 的 path 保持原样。
        assert_eq!(output["proxy-providers"]["本地"]["path"], "./local.yaml");
    }

    #[test]
    fn split_by_multiple_separators_matches_dart() {
        assert_eq!(split_by_multiple_separators("a"), json!("a"));
        assert_eq!(
            split_by_multiple_separators("a, b;c"),
            json!(["a", "b", "c"])
        );
        assert_eq!(split_by_multiple_separators(""), json!(""));
        // 只有一段时返回原字符串（连分隔符一起）。
        assert_eq!(split_by_multiple_separators("a,"), json!("a,"));
        assert_eq!(split_by_multiple_separators(" , "), json!(" , "));
    }

    #[test]
    fn md5_hex_matches_dart_crypto() {
        assert_eq!(md5_hex(""), "d41d8cd98f00b204e9800998ecf8427e");
        assert_eq!(md5_hex("abc"), "900150983cd24fb0d6963f7d28e17f72");
    }

    #[test]
    fn process_access_blacklist_prepends_top_level_rules() {
        let mut input = minimal_input();
        input["env"]["processAccessMode"] = json!("blacklist");
        input["env"]["processAccessPaths"] =
            json!(["C:\\App\\a.exe", "C:\\Program Files (x86)\\B\\b.exe"]);
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        assert_eq!(rules[0], "PROCESS-PATH,C:\\App\\a.exe,DIRECT");
        // 含括号的路径走顶层 PROCESS-PATH 即可（不进逻辑规则，解析器不切括号）。
        assert_eq!(
            rules[1],
            "PROCESS-PATH,C:\\Program Files (x86)\\B\\b.exe,DIRECT"
        );
        // 生效时强制 find-process-mode，否则进程匹配静默无效。
        assert_eq!(output["find-process-mode"], "always");
    }

    /// 进程分流用例的输入：默认分组保持启用，保证 `MATCH` 目标不被改成 `PASS`。
    fn process_access_input(mode: &str, paths: Value) -> Value {
        let mut input = minimal_input();
        input["env"]["processAccessMode"] = json!(mode);
        input["env"]["processAccessPaths"] = paths;
        input["profile"]["groupSwitches"] = json!({});
        input
    }

    /// 模拟内核 `ParseRulePayload` 对 `PROCESS-PATH-REGEX` 的处理：按逗号切段、
    /// 逐段 `Trim(" ")`，最后一段是目标，其余逗号 join 回 payload。
    fn kernel_regex_payload(rule: &str) -> (String, String) {
        let items: Vec<&str> = rule.split(',').map(|item| item.trim_matches(' ')).collect();
        let (target, rest) = items.split_last().expect("规则不能为空");
        (rest[1..].join(","), (*target).to_string())
    }

    #[test]
    fn process_access_blacklist_uses_regex_when_path_has_comma() {
        let input = process_access_input("blacklist", json!(["C:\\App, Inc\\a.exe"]));
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        let rule = rules[0].as_str().unwrap();
        assert_eq!(
            rule,
            "PROCESS-PATH-REGEX,^C:\\\\App\\x2c Inc\\\\a\\.exe$,DIRECT"
        );
        // 内核切段后 payload 与真实路径一一对应：\x2c 不会被 Trim 破坏。
        let (payload, target) = kernel_regex_payload(rule);
        assert_eq!(target, "DIRECT");
        assert_eq!(payload, process_path_regex("C:\\App, Inc\\a.exe"));
        assert!(!payload.contains(','));
        let matcher = RegexMatcher::compile(&payload).unwrap();
        assert!(matcher.is_match("C:\\App, Inc\\a.exe"));
        assert!(!matcher.is_match("C:\\App,Inc\\a.exe"));
    }

    #[test]
    fn process_access_whitelist_forces_proxy_per_path() {
        let input = process_access_input(
            "whitelist",
            json!(["C:\\Program Files (x86)\\B\\b.exe", "C:\\App\\a.exe"]),
        );
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        // 名单内进程强制走代理出口（默认 MATCH 目标），名单外仍走原规则链。
        assert_eq!(rules[0], "PROCESS-PATH,C:\\App\\a.exe,自动选择");
        assert_eq!(
            rules[1],
            "PROCESS-PATH,C:\\Program Files (x86)\\B\\b.exe,自动选择"
        );
        assert_eq!(rules[2], "DOMAIN,a.example.com,自动选择");
        assert_eq!(rules[3], "MATCH,自动选择");
        assert_eq!(output["find-process-mode"], "always");
        assert_eq!(output["mode"], "rule");
    }

    #[test]
    fn process_access_whitelist_falls_back_to_global_when_default_is_direct() {
        let mut input = process_access_input("whitelist", json!(["C:\\App\\a.exe"]));
        input["rawConfig"]["rules"] = json!(["DOMAIN,a.example.com,DIRECT", "MATCH,DIRECT"]);
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        assert_eq!(rules[0], "PROCESS-PATH,C:\\App\\a.exe,GLOBAL");
    }

    #[test]
    fn process_access_whitelist_falls_back_to_global_when_group_is_disabled() {
        let mut input = process_access_input("whitelist", json!(["C:\\App\\a.exe"]));
        // 关闭默认出口分组：MATCH 目标被分组开关改写成 PASS，必须回退 GLOBAL。
        input["profile"]["groupSwitches"] = json!({"自动选择": false});
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        assert_eq!(rules[0], "PROCESS-PATH,C:\\App\\a.exe,GLOBAL");
    }

    #[test]
    fn process_access_whitelist_without_any_proxy_injects_nothing() {
        let mut input = process_access_input("whitelist", json!(["C:\\App\\a.exe"]));
        input["patch"]["mode"] = json!("global");
        input["rawConfig"]["proxies"] = json!([]);
        input["rawConfig"]["proxy-groups"] = json!([]);
        input["rawConfig"]["rules"] = json!(["MATCH,DIRECT"]);
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        assert!(rules.iter().all(|rule| {
            let text = rule.as_str().unwrap();
            !text.contains("PROCESS-PATH")
        }));
        assert_ne!(output["find-process-mode"], "always");
        // 没有代理可走时不改模式，避免生成指向不存在 GLOBAL 的配置。
        assert_eq!(output["mode"], "global");
    }

    #[test]
    fn process_access_global_mode_runs_as_rule_with_match_global() {
        let mut input = process_access_input("blacklist", json!(["C:\\App\\a.exe"]));
        input["patch"]["mode"] = json!("global");
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        assert_eq!(output["mode"], "rule");
        // 全局模式本来不看规则链，原规则整体丢弃。
        assert_eq!(
            rules.as_slice(),
            [
                json!("PROCESS-PATH,C:\\App\\a.exe,DIRECT"),
                json!("MATCH,GLOBAL"),
            ]
        );
        assert_eq!(output["find-process-mode"], "always");
    }

    #[test]
    fn process_access_direct_mode_keeps_whitelist_alive() {
        let mut input = process_access_input("whitelist", json!(["C:\\App\\a.exe"]));
        input["patch"]["mode"] = json!("direct");
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        assert_eq!(output["mode"], "rule");
        // 直连模式下唯一的代理出口是 GLOBAL，名单外继续直连。
        assert_eq!(
            rules.as_slice(),
            [
                json!("PROCESS-PATH,C:\\App\\a.exe,GLOBAL"),
                json!("MATCH,DIRECT"),
            ]
        );
    }

    #[test]
    fn process_access_rules_precede_quic_and_script_rules() {
        let mut input = process_access_input("blacklist", json!(["C:\\App\\a.exe"]));
        input["env"]["disableQuic"] = json!(true);
        input["profile"]["useScriptOverride"] = json!(true);
        input["env"]["scriptAddedRules"] = json!(["DOMAIN,script.example.com,DIRECT"]);
        input["env"]["hasCurrentScript"] = json!(true);
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        assert_eq!(rules[0], "PROCESS-PATH,C:\\App\\a.exe,DIRECT");
        assert_eq!(rules[1], QUIC_RULE);
        assert_eq!(rules[2], "DOMAIN,script.example.com,DIRECT");
    }

    #[test]
    fn process_access_paths_are_trimmed_deduped_and_sorted() {
        let input = process_access_input(
            "blacklist",
            json!([" C:\\B\\b.exe ", "c:\\b\\B.EXE", "C:\\A\\a.exe"]),
        );
        let output = patch_config(&input).unwrap();
        let rules = output["rules"].as_array().unwrap();
        assert_eq!(rules[0], "PROCESS-PATH,C:\\A\\a.exe,DIRECT");
        assert_eq!(rules[1], "PROCESS-PATH,C:\\B\\b.exe,DIRECT");
        assert_eq!(rules.len(), 4);
    }

    #[test]
    fn process_access_empty_paths_leave_mode_and_find_process_alone() {
        let mut input = process_access_input("whitelist", json!([]));
        input["patch"]["mode"] = json!("global");
        let output = patch_config(&input).unwrap();
        assert_eq!(output["mode"], "global");
        assert_ne!(output["find-process-mode"], "always");
        assert!(output["rules"]
            .as_array()
            .unwrap()
            .iter()
            .all(|rule| !rule.as_str().unwrap().contains("PROCESS-PATH")));
    }

    #[test]
    fn process_access_off_injects_nothing() {
        let output = patch_config(&minimal_input()).unwrap();
        let rules = output["rules"].as_array().unwrap();
        assert!(rules.iter().all(|r| {
            let s = r.as_str().unwrap();
            !s.contains("PROCESS-PATH") && !s.starts_with("NOT,")
        }));
        assert_ne!(output["find-process-mode"], "always");
        assert_eq!(output["mode"], "rule");
    }

    #[test]
    fn process_access_regex_escape_covers_meta_chars() {
        assert_eq!(process_path_regex("a(b)c"), "^a\\x28b\\x29c$");
        assert_eq!(process_path_regex("a+b"), "^a\\+b$");
        assert_eq!(process_path_regex("a\\b"), "^a\\\\b$");
        assert_eq!(process_path_regex("a, b"), "^a\\x2c b$");
    }

    fn process_profile_via_ffi(input: &Value, script: &str) -> Value {
        let input_json = CString::new(input.to_string()).unwrap();
        let script_c = CString::new(script).unwrap();
        let out = unsafe {
            crate::ffi::bb_process_profile(input_json.as_ptr(), script_c.as_ptr(), ptr::null())
        };
        assert!(!out.is_null(), "bb_process_profile 返回 NULL");
        let text = unsafe { CStr::from_ptr(out) }.to_str().unwrap().to_string();
        unsafe { crate::ffi::bb_string_free(out) };
        serde_json::from_str(&text).unwrap()
    }

    #[test]
    fn process_profile_runs_script_then_patch() {
        // 脚本加的 `scriptMarker` 是管道不认识的键，能证明脚本输出确实喂给了 patch。
        let envelope = process_profile_via_ffi(
            &minimal_input(),
            "function main(c){ c['scriptMarker'] = 'yes'; return c; }",
        );
        assert_eq!(envelope["ok"], true);
        assert_eq!(envelope["config"]["scriptMarker"], "yes");
        assert!(envelope.get("scriptError").is_none());
    }

    #[test]
    fn process_profile_reports_script_error_and_still_patches() {
        let envelope = process_profile_via_ffi(
            &minimal_input(),
            "function main(c){ throw new Error('boom'); }",
        );
        assert_eq!(envelope["ok"], true);
        let error = envelope["scriptError"].as_str().unwrap();
        assert!(error.starts_with("JS Script Error: "), "{error}");
        assert!(error.contains("boom"), "{error}");
        // 脚本失败不阻止 patch：正常产物仍在。
        assert!(envelope["config"]["external-controller"].is_string());
    }

    #[test]
    fn process_profile_null_for_non_object_raw_config() {
        let mut input = minimal_input();
        input["rawConfig"] = json!("not an object");
        let input_json = CString::new(input.to_string()).unwrap();
        let script = CString::new("function main(c){ return c; }").unwrap();
        let out = unsafe {
            crate::ffi::bb_process_profile(input_json.as_ptr(), script.as_ptr(), ptr::null())
        };
        assert!(out.is_null());
    }
}
