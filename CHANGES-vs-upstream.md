# 相对上游 Bettbox 的改动清单

- 基线：`appshubcc/Bettbox` `main` @ `70b6077`（2026-09-10）；上游补丁跟进至 `84fa2816`（2026-12-03，本轮 Step 1–6 已覆盖 `31893466..84fa2816` 全部 274 个提交）
- 范围：导入提交 `19d5e118` 之后的全部本地提交（含文档与构建配置类提交，归入第 9 节）
- 查看完整差异：`git diff 19d5e118 HEAD`
- 本仓库当前版本：`1.19.30`（tag `v1.19.30` 随本提交推送发布）

各节「验证」里的 `flutter test` 计数为编写当时的实测值，随用例增加依次变大（34 → 65 → 72 → 85 → 138，删掉
差分套件后为 115）。
文中提到的截图与构建产物均为本机验证留存，**未入库**，仅作为该步骤已执行的记录。

## 目录与发布版本对照

| 节 | 领域 | 改动 | 首个包含它的版本 |
| --- | --- | --- | --- |
| 1 | 首页 | 首页网络检测：IP 来源与探测策略 | v1.19.1 |
| 2 | 界面 | 脚本页「规则」区块（UI 添加规则） | v1.19.1 |
| 3 | 界面 | 「添加规则」的目标分组与代理页一致 | v1.19.1 |
| 4 | 界面 | 配置「跟随更新」开关与编辑页单配置更新 | v1.19.2 |
| 5 | 界面 | 右侧快捷控制栏（总开关 / 系统代理 / 虚拟网卡 / 脚本入口） | v1.19.2 |
| 6 | 导入 | 从 URL 导入：不填名称时自动获取配置名称 | v1.19.2 |
| 7 | 导入 | 二维码导入：桌面端补上图片解码 | v1.19.2（解码改引擎优先：v1.19.3） |
| 8 | 导入 | 扫码成功后的转场 | v1.19.2 |
| 9 | 仓库工程 | 其他（CI、忽略规则、对外文案） | v1.19.1 起持续 |
| 10 | 内存 | 内存占用：数据层与展示口径调整 | v1.19.3 |
| 11 | 稳定性 | 首页总开关与内核状态脱节、界面挂起 | v1.19.3 |
| 12 | 稳定性 | 总开关被「半死内核」锁死：后台刷新不抢锁 + 启动前自动重启 | v1.19.4 |
| 13 | 稳定性 | 恢复过程看得见 + 关闭旧 socket 挂死整条启动链 | v1.19.4 |
| 14 | 稳定性 | 启动判据改为 mixed-port 真的在监听 | v1.19.4 |
| 15 | 上游跟进 | 吸收上游 09-10～09-28 的健壮性补丁（A1–A6 / B1–B4） | v1.19.5 |
| 16 | 更新 | 应用内「检查更新」指向本仓库 | v1.19.1 |
| 17 | 更新 | 「更多」页入口与 Windows 安装包发布者链接指向本仓库 | v1.19.6 |
| 18 | 界面 | 「关于」页去上游内容、名称改 Bettbox-mod、发布者字段改本仓库作者 | v1.19.7 |
| 19 | 界面 | 去掉编辑页右上角的更新按钮（与卡片菜单「同步」重复） | v1.19.8 |
| 20 | 稳定性 | 剪贴板工具（EcoPaste 双击粘贴等）注入的 Ctrl+V 无效：运行器在 IME 之前接管 | v1.19.8 |
| 21 | 界面 | 配置编辑页新增「代理更新」开关：订阅更新可选走代理或直连 | v1.19.8 |
| 22 | 工程 | 配置改写管道改为 Rust 实现（仅 Windows，异常自动回退） | v1.19.9 |
| 23 | 安全 | helper 鉴权 key 不再明文落服务注册表，命名管道 ACL 收紧到当前用户 | v1.19.11 |
| 24 | 工程 | Rust FFI 边界加固：panic 兜底、JSON 输入上限、工具链锁定 | v1.19.12 |
| 25 | 工程 | 进程优先级不再依赖 wmic（Windows） | v1.19.12 |
| 26 | 工程 | Rust 侧两个 crate 合并为一个 cdylib（`bettbox_native`） | v1.19.12 |
| 27 | 工程 | 节点过滤正则改用 QuickJS 的 libregexp（删除手写 mini_regex） | v1.19.12 |
| 28 | 工程 | 配置改写合并入口 bb_process_profile（脚本求值 + patch 只跨一次 FFI） | v1.19.12 |
| 29 | 工程 | Android 侧接入 Rust 原生库（配置管道与脚本引擎不再走 Dart 镜像） | v1.19.13 |
| 30 | 工程 | Android Kotlin Gradle Plugin 版本 2.1.0 → 2.2.20 | v1.19.13 |
| 31 | 工程 | vendored QuickJS 移入 Rust crate，插件改为指向它 | v1.19.13 |
| 32 | 工程 | 删除 Dart 镜像与 qjs 路径，失败策略改为「报错并保留上一份可用配置」 | v1.19.14 |
| 33 | 工程 | 设备端集成测试进 CI（新增 workflow `android-device`） | v1.19.15 |
| 34 | 工程 | 脚本引擎入参契约加固：缺末尾 NUL 不再静默解析垃圾；CI 加跑 release 测试 | v1.19.15 |
| 35 | 工程 | helper 增加服务/计划任务子命令，应用侧不再拼 `sc`/`reg`/`schtasks` | v1.19.15 |
| 36 | 工程 | Windows 系统代理改由 Rust 实现：启用前存快照，停止只还原自己改过的连接 | v1.19.15 |
| 37 | 工程 | 打包前清掉构建目录里已下线插件的 dll；本机 Windows 构建环境改开开发者模式 | v1.19.15 |
| 38 | 安全 | helper 请求加 nonce：签名消息改为 `timestamp:nonce:body`，helper 侧按窗口去重防重放（协议版本 1 → 2） | v1.19.15 |
| 39 | 界面 | 扫码页权限：未授权时不再自行判定「拒绝」，改由 mobile_scanner 申请系统授权（「每次使用时询问」下弹不出授权框） | v1.19.16 |
| 40 | 工程 | 安装器不再拼 `sc`/`schtasks`（改调 helper 子命令）；helper 被停后不再被崩溃恢复策略自动拉起 | v1.19.16 |
| 41 | 工程 | 构建脚本：子进程输出解码容忍非 UTF-8 字节，不再中断整个 `setup.dart` | v1.19.16 |
| 42 | 工程 | `setup.dart` 的 `--out app` 分支补上缺的 `await`：helper 构建不再被后续步骤带走 | v1.19.16 |
| 43 | 工程 | vendored `flutter_app_builder` 的版本号改走 `--build-name` / `--build-number` | v1.19.16 |
| 44 | 工程 | 本机 Flutter 对齐 CI 的 3.44.9；版本收敛到 `pubspec.yaml` 单一来源 | v1.19.16 |
| 45 | 工程 | 服务卸载入口留在安装器侧：应用侧不新增（结论，无代码改动） | v1.19.16 |
| 46 | 工程 | helper CLI 端到端联调进 CI（新增 workflow `helper-e2e`） | v1.19.16 |
| 47 | 工程 | 升级安装清掉上一版遗留的文件：打包随包写出文件清单，安装器按清单差集删除 | v1.19.16 |
| 48 | 工程 | 停止指令没被应答时按进程真停内核：不再留下「界面已停、内核仍在跑」 | v1.19.16 |
| 49 | 工程 | Windows 代码签名接入 CI：SignPath 全链路（等 SignPath 申请落地） | v1.19.16 |
| 50 | 稳定性 | 点开关「首次失败、第二次才成功」收尾：启动自检等重启过渡落地，健康探测补一次瞬时重试 | v1.19.16 |
| 51 | 稳定性 | registerService 不再在 ping 无应答时改写跨目录现网 helper 服务：ping 分类 + binPath 守卫 + 瞬时重试 | v1.19.16 |
| 52 | 稳定性 | 内核 startListener 核对自己是否持有 mixed-port：被别的程序占用时不再误报启动成功（B⑦） | v1.19.17 |
| 53 | 工程 | 裁掉 2 个无调用方的配置 ABI 导出；其余 3 个标为测试专用（B⑧） | v1.19.17 |
| 54 | 工程 | 接入 cargo-fuzz 与 proptest（B⑨） | v1.19.17 |
| 55 | 稳定性 | 「被强杀 → 下次启动」残留就地闭合：系统代理看门狗 + 无快照残留认领（B⑪） | v1.19.17 |
| 56 | 工程 | 二维码原生解码的一次性 `MobileScannerController` 补 dispose（B⑳） | v1.19.18 |
| 57 | 工程 | Windows 数据目录钉死 `com.appshub\Bettbox` + 启动一次性回迁；卸载器清理补 `Catapult291`（A④ 收尾） | v1.19.19 |
| 58 | 界面/分流 | 按进程分流（关闭/黑名单/白名单）与选择进程 UI（A⑤） | v1.19.19 |
| 59 | 界面/内存 | 首页内存卡片：「应用」改专用工作集口径（与任务管理器「内存」列一致）；内核停止/IPC 挂死不再冻结读数（A⑥ 收尾） | v1.19.19 |
| 60 | 工程 | Windows 偏好设置文件钉死数据目录：读写改走 `AppPath`，旧身份目录按 mtime 一次性回拷（A④ prefs 接线） | v1.19.20 |
| 61 | 稳定性 | 崩溃收集：panic hook + Windows minidump 进三个出货目标（路线稿 §4.5） | v1.19.21 |
| 62 | 工程 | Windows MSVC 出货二进制改静态 CRT，不再依赖 VCRUNTIME140（路线稿 §4.3） | v1.19.21 |
| 63 | 工程 | Windows ARM64 构建腿与安装包（路线稿 §4.3） | v1.19.21 |
| 64 | 安全/工程 | cargo-deny 进 CI：许可证与安全公告双审计；helper 修 3 条 RustSec 公告 | v1.19.21 |
| 65 | 稳定性 | 修「关闭代理更新后，更新配置仍需先关启动开关」 | v1.19.22 |
| 66 | 导入 | 新建/导入配置默认开启自动更新，间隔默认 720 分钟 | v1.19.22 |
| 67 | 默认值 | 内核 IPv6 默认开、休眠支持默认关、应用访问控制默认白名单+按更新时间排序 | v1.19.22 |
| 68 | 更新 | 应用内检查更新改用 GitHub API 条件请求（ETag/304），API 不可达时回退网页端点 | v1.19.22 |
| 69 | 安全/工程 | 内核与随包主程序用 Go 1.26.10 重编；CI 的 Go 钉版 1.25.x → 1.26.10（CVE-2026-111943） | v1.19.23 |
| 70 | 上游/内核 | vendored mihomo 同步到 v1.19.33（原约 v1.19.32 + FlClash 补丁）；保留本地 mixed-port 修复 | v1.19.24 |
| 71 | 安全/工程 | Rust 工具链钉版 1.98.0 → 1.99.1，随包原生库/helper 重编；刷新 rust 与 helper 的 Cargo.lock | v1.19.25 |
| 72 | 更新 | 应用内更新提示恢复 2 分钟 ETag 轮询；同一版本只提示一次 | v1.19.26 |
| 73 | 界面 | 配置卡片新增「分享」（订阅二维码 + 机场链接复制），移除「导出文件」 | v1.19.26 |
| 74 | 界面 | 配置卡片「上次更新时间」随 5 秒刷新节拍重算 | v1.19.26 |
| 75 | 平台 | 安卓访问控制固定白名单模式：移除黑名单与全选，新增已选/未选筛选，退出页面时统一生效 | v1.19.26 |
| 76 | 默认值 | 允许绕过 VPN 默认开启（含缺少该字段的旧配置） | v1.19.26 |
| 77 | 界面/工程 | 删除 UWP 回环豁免（「回环解锁」入口与 `WindowsLoopbackManager.exe`） | v1.19.27 |
| 78 | 工程 | helper 增加 `service query` / `task query`（非提权）；应用侧只读查询改走 helper，写路径仍提权 | v1.19.27 |
| 79 | 工程 | `bb_process_profile` 性能基准：三路径量化合并入口 vs 两次 FFI（`cargo bench`，不进 CI） | v1.19.27 |
| 80 | 性能 | 首页/代理/连接/日志/配置整批性能优化（IPC 瘦身、合帧、分片落盘、批量测速） | v1.19.27 |
| 81 | 分流 | 进程分流改为代理设置的例外层：白名单不再把名单外进程改判直连，三种出站模式下都生效 | v1.19.28 |
| 82 | 更新 | 修更新检查：gzip 响应体导致 ETag 中毒，手动检查误报「已是最新」 | v1.19.29 |
| 83 | 稳定性 | Windows 开机自启动计划任务改为普通完整性运行：提权窗口不再挡住 EcoPaste 等低权限剪贴板工具的 Win+V | v1.19.29 |
| 84 | 上游跟进 | 上游合并 Step 1：IPC/YAML 小修复（A1–A3 已合/B1–B2 不合） | v1.19.30 |
| 85 | 上游跟进 | 上游合并 Step 2：配置/订阅/备份安全修复（A4 已合/B3–B7 不合） | v1.19.30 |
| 86 | 上游跟进 | 上游合并 Step 3：fail-fast 思想移植（A5 已合/B8–B9 不合） | v1.19.30 |
| 87 | 上游跟进 | 上游合并 Step 4：Android 兼容组（A6–A9 已合/B10–B12 不合） | v1.19.30 |
| 88 | 上游跟进 | 上游合并 Step 5：Windows/helper/只读诊断修复（A10–A13 已合/B13–B16 不合） | v1.19.30 |
| 89 | 上游跟进 | 上游合并 Step 6 收尾：基线前移到 `84fa2816`，S12 尾巴结论与统一验证 | v1.19.30 |

---

## 1. 首页网络检测：IP 来源与探测策略

**文件**：`lib/common/request.dart`　**测试**：`test/models/ip_geoip_parse_test.dart`

**问题**：代理运行时首页仍显示国内 IP。原因是探测源以国内服务为主，而国内域名在常见规则集里常被判
`GEOIP,CN,DIRECT` 直连，返回的是本机真实 IP 而不是代理出口；同时原实现把所有源并发结果合并，不同源
返回不同 IP 时会拼接出「中国 · United States」这类 IP 与国家错配的脏数据。

**改动**：

- 新增 `_getOverseasIpSources()`：`https://api.ip.sb/geoip` → `www.cloudflare.com` / `cp.cloudflare.com` /
  `cloudflare.com` 的 `/cdn-cgi/trace` → `https://api.ipify.org?format=json`（配置了 token 时附
  `api.ipinfo.io`）。这些均为境外域名，代理运行时经本地代理端口出站，能反映真实出口。
- `_getPrimaryIpSources()` 精简为国内回退源 `api.myip.la`（按语言中/英）。
- 新增 `_probeIpSourcesSequential()` 取代原并发的 `_checkIpFromSources()`：逐源探测、**成功即返回、不做跨源合并**；
  整体超时预算（默认 5s）均摊到各源，避免多源串行时累计超时过长；支持取消。
- 删除从未被引用的死代码 `checkIpCloudflare()` / `checkIpDomesticCloudflare()` 及其来源列表。
- 新增 `_tryParseIpInfo()`：把 `api.ip.sb/geoip` 的扁平 snake_case JSON 归一化为 ip-api 风格键
  （`country_code`→`countryCode`、`region`→`regionName`、`organization`→`org`、数字 `asn` 自动补 `AS` 前缀），
  复用 `IpInfo.fromJson` 的既有映射；Cloudflare trace 文本仍走 `IpInfo.fromCloudflareTrace`。
- `checkIp()`：先探测国外源，全部失败才回退国内源（代理未连通 / 规则限制时展示真实网络）；
  `checkIpDomestic()` 行为不变。

---

## 2. 脚本页「规则」区块（UI 添加规则）

**文件**：`lib/views/profiles/scripts.dart`、`lib/models/config.dart`、`lib/providers/config.dart`、
`lib/state.dart`、`arb/intl_*.arb`、`lib/l10n/*`
**测试**：`test/models/script_added_rules_test.dart`

**需求**：无需编写脚本即可在应用内为当前配置追加规则，且这些规则优先级最高（覆盖全局规则）。

**改动**：

- 数据层：`ScriptProps` 新增 `List<String> addedRules`（JSON 键 `added-rules`，默认空列表）与
  `hasAddedRules`；`ScriptState` 新增 `addAddedRule`（插入队首）、`updateAddedRule`（原位替换）、
  `deleteAddedRules`（批量删除）。生成文件 `config.freezed.dart` / `config.g.dart` 已手工同步。
- 运行时注入：`state.dart` 的 `patchRawConfig` 中，`scriptActive` 判定改为
  「有生效脚本 **或** 有 UI 规则」且开启脚本覆写；开启覆写且存在 UI 规则时，把规则前置到规则列表顶部，
  即「覆盖全局规则」语义（没有脚本、只开覆写时同样生效）。
- UI：脚本页列表末尾新增「规则」区块——标题 + 副标题（`scriptRuleTip`，中文为「覆盖全局规则」）+
  「添加」按钮；规则行支持长按进入多选，顶栏出现编辑 / 删除按钮，编辑态隐藏设置按钮与新增悬浮按钮；
  空列表显示空态提示。添加规则时取当前配置的最终分组作为目标（脚本覆写开启且有生效脚本时，
  先执行一次脚本取结果）。
- 多语言：7 个 `arb` 文件与对应 `lib/l10n/intl/messages_*.dart`、`lib/l10n/l10n.dart` 新增 `scriptRuleTip`。
- 兼容迁移：双脚本角色方案回退后，历史配置里残留的 `rule-script-id` 会在 `Config.compatibleFromJson`
  中提升为 `currentId`，保证这批用户的规则脚本继续生效。

---

## 3. 脚本页「添加规则」的目标分组与代理页一致

**文件**：`lib/views/profiles/override_profile.dart`　**测试**：`test/views/profiles/rule_target_groups_test.dart`

**问题**：添加规则时的目标分组下拉中混入了内核内部使用的子分组（如 fallback 子组）与隐藏分组，
与代理页展示的分组范围不一致。

**改动**：新增 `getRuleTargetGroups()`——与代理页 `getVisibleGroups` 同口径：

- 配置里显式定义了 `GLOBAL` 时，只列出 `GLOBAL` 的成员（即顶层分组）；未显式定义时不过滤成员
  （内核会自动生成包含全部分组的 `GLOBAL`）。
- 按「显示隐藏项」设置决定是否包含 `hidden` 分组；关闭时不显示。

`AddRuleDialog` 由此改为 `ConsumerStatefulWidget` 以读取该设置，下拉项使用过滤后的分组。

---

## 4. 配置「跟随更新」开关与编辑页单配置更新

**文件**：`lib/models/profile.dart`（含生成文件 `lib/models/generated/profile.freezed.dart`、`profile.g.dart`）、
`lib/views/profiles/edit_profile.dart`、`lib/views/profiles/profiles.dart`、`arb/intl_*.arb`、`lib/l10n/*`
**测试**：`test/models/profile_follow_update_test.dart`、`test/views/profiles/sync_all_targets_test.dart`

**需求**：配置页右上角的「全部同步」需支持排除部分配置；被排除的配置仅能在其编辑页内手动更新。

**改动**：

- 数据层：`Profile` 新增 `followUpdate`（JSON 键 `follow-update`，默认 **开启**）。默认开启以保证既有
  配置升级后仍保持原「全部同步」行为。
- UI（编辑页）：`自动更新` 下方新增「跟随更新」开关，与 URL / 自动更新等一起随保存写入。
- UI（编辑页）：右上角新增更新按钮（仅订阅型配置出现），点击后按当前表单内容更新该配置，
  不受「跟随更新」开关影响，也无需先保存退出。更新成功弹短提示 `updateSuccess`、失败弹 `updateFailed`，
  两者均约 1.6s 自动消失、点击穿透、不使列表产生位移。提示占位在「跟随更新」与「配置」两行之间的分隔槽内
  （与列表分隔等高的 24px 槽位 + `OverflowBox` 溢出绘制），因此出现与消失都不改变列表布局；提示本身
  水平居中于该留白带，底色取自主题色彩（成功 `primary`/`onPrimary`，失败 `error`/`onError`），随「主题色彩」
  设置与明暗模式变化。
- UI（编辑页）：更新失败不再使用全局错误弹框（原来是标题为「提示」、正文为「配置导入失败…」的对话框），
  只弹上述 `updateFailed` 提示。提示第二行附一句简短原因（HTTP 错误只报状态码，如 `HTTP 404`；其它错误取
  原始错误文本，压缩为一行、最多两行超出省略），原始错误仍写入应用日志（`commonPrint.log` → 日志页）。
- `AppController.updateProfile` 改为返回 `bool`（同一配置已有更新在途时返回 false），使上面的成功提示
  只在确实完成更新时出现。
- UI（配置页）：右上角「全部同步」改为只更新订阅型且开启「跟随更新」的配置（`getSyncAllTargets`）；
  「自动更新」（定时/启动补更）与卡片菜单中的单条「同步」不受该开关影响。
- 多语言：7 个 `arb` 与对应的 `lib/l10n/intl/messages_*.dart`、`lib/l10n/l10n.dart` 新增 `followUpdate`、
  `updateSuccess`、`updateFailed`。

---

## 5. 右侧快捷控制栏（总开关 / 系统代理 / 虚拟网卡 / 脚本入口）

**文件**：`lib/widgets/quick_controls.dart`（新增）、`lib/manager/app_manager.dart`、`lib/widgets/widgets.dart`

**需求**：切换「出站模式 / 系统代理 / 虚拟网卡」无需回到首页；左侧导航栏放不下这三项（窄栏容不下带文字的三项）。

**改动**：

- 新增 `QuickSidebar`（`app_manager.dart`）与 `QuickControls`（`lib/widgets/quick_controls.dart`）：页面**右侧**常驻一条
  与左侧导航栏**等宽**的快捷栏，自上而下是出站模式 / 系统代理 / 虚拟网卡，每个控件下方有一行四字小字标签
  （`labelSmall`；英文标签允许折两行）。出站模式方块下方再补一行当前模式名，避免只依赖底色表示状态。
- 出站模式是 44×44 圆角方块，
  底色随当前模式变化（与首页 `OutboundModeV2` 同一套语义色：规则 `secondaryContainer`、全局
  `darken3PrimaryContainer`、直连 `tertiaryContainer`），点击按枚举顺序循环切换；其下是系统代理、虚拟网卡两个同规格
 开关，开启态用 `primary` 20%（浅色）/ 26%（深色）底色 + `primary` 图标，与导航栏选中项一致。
- 方块下方那行模式名的文字色取同色族的 `secondary` / `primary` / `tertiary`，不用方块图标的前景色 `on*Container`。后者是为方块自身的 `*Container` 底色配置的，`content` 配色下 `onPrimaryContainer` / `onTertiaryContainer` 接近白色，放到浅色侧栏底上对比度只有约 1.2:1（全局 / 直连模式下模式名难以辨认，深色主题下同样偏低）。改后各配色变体、深浅两套相对侧栏底色 `surfaceContainerHigh` 都在 5:1 以上，规则模式的观感基本不变。
- 核心未启动（`runTimeProvider == null`）时两个开关禁用并降到 38% 不透明度，与托盘菜单「核心运行时才启用这两个开关」
  的口径一致；出站模式始终可切换（修改的是配置）。
- 系统代理 / 虚拟网卡仅在桌面渲染，与首页 `DashboardWidget` 的 `desktopPlatforms` 限定一致。
- 右侧栏本身只在**桌面平台**（Windows / macOS / Linux）渲染：Android 平板等设备同样是「非移动布局」、也会走到
  `AppSidebarContainer` 的非移动分支，所以 `showQuickRail = system.isDesktop` 是必需的平台判断——不加它移动端会多出
  一条栏（页面内容的 `Padding(right:)` 随之在非桌面下归零，不占宽度）。窗口收窄到手机布局时与左侧栏同时消失。
- 宽度对齐：`AppSidebarContainer` 改为 `ConsumerStatefulWidget`，用 `GlobalKey` 测得左栏实际宽度（含其 1px 右边框），
  post-frame 回写后传给 `QuickSidebar(width: 实测 - 1)`；左栏宽度随标签长度（语言）变化，采用固定值会错位。
- 与左侧导航项对齐：右栏第一个控件（出站模式方块）的中心与左栏第一个导航项（首页）的图标中心齐平。左栏图标的纵向位置
  随平台（macOS 多 22px 的窗口按钮带）与标签长度变化，因此不做硬编码：`AppSidebarContainer` 在第一个导航项的图标上挂
  `GlobalKey`，post-frame 测得它相对左栏顶部的中心偏移，减去控件半高后传给 `QuickSidebar(topOffset:)`；测量失败时
  退回原先跟随页面标题栏的位置（`kToolbarHeight / 2 - quickControlSize / 2`）。
- 窗口按钮组（图钉 / 最小化 / 最大化 / 关闭）落回窗口右边缘：自绘顶栏（色带 + 按钮）由 `AppSidebarContainer` 渲染，
  横跨「页面内容 + 右侧快捷栏」，色带因此从左侧导航栏右边框一直延伸到**窗口右边缘**，按钮组贴在色带右端。
  为此把右侧快捷栏从 `Row` 的直接子项改成内容区 `Stack` 里 `right: 0` 的一层，页面内容则加 `Padding(right: 左栏实测宽度)`
  让出同样宽度，页面自身的布局与改动前逐像素一致。`WindowHeaderContainer` 仅保留「给顶栏留高度」的留白。
- 切换统一走 `appController.updateMode / updateSystemProxy / updateTun`，与托盘菜单、全局快捷键同一入口。
- 该位置在 `MaterialApp.builder` 内、Navigator 之上，**没有 `Overlay`**，因此不能使用 `Tooltip`；无障碍标签改用
  `Semantics`，悬停反馈依赖 `Material`/`InkWell` 自带的高亮。

**验证**：Android x86_64 模拟器宽屏布局（`wm size 1600x900` + `wm density 160`）实测：右栏三行（中文四字标签一行排下）、
任意页面常驻、点击模式方块后底色与模式名、首页「出站模式」滑块同步变化；像素级实测左右两栏等宽（中英文下均为 81px）。
`flutter analyze lib test` 仅剩基线告警，`flutter test` 34/34（当时本机尚无法产出 Windows 包，桌面实测见下一段）。

**Windows 桌面实测（同一节，后一版）**：出站模式方块中心与左栏「首页」图标中心逐像素重合（135.5 对 135.5，1365×930 窗口；
137.5 对 137.5，1920×1140 最大化；扩展栏 `showLabel` 下 144.5 对 144.5），方块顶部均位于 40px 顶栏色带之下；顶栏色带宽度实测
= 从左侧导航栏右边框（含扩展栏时是其实际宽度）一直延伸至窗口右边缘（右侧余量 0~1.3 逻辑px），关闭按钮墨迹距窗口右边缘
约 13~15 逻辑px（按钮盒子贴边，与 Windows 标题栏按钮的观感一致）。手机布局（宽 467 逻辑px）下两条侧栏同时消失、色带铺满整宽、
按钮组仍在右上角。以上五种形态（窗口、最大化、宽 800 的 laptop 布局、手机布局、扩展左栏）均有截图核对。

**模式名可读性（2026-09-20）**：新增 `test/widgets/quick_controls_caption_test.dart`，按 `QuickSidebar` 的摆放方式渲染三种模式 × 深浅两套，
断言模式名文字相对侧栏底色 `surfaceContainerHigh` 的对比度 > 4.5:1（改前浅色下全局 / 直连只有 1.20:1，该用例会失败）；并把控件渲染成
PNG 人工核对（浅色下三个模式名都是深色字，深色下都是浅色字）。`flutter analyze lib test` 仍只剩 `lib/clash/core.dart` 的基线告警，
`flutter test` 65/65。

**总开关 + 控件顺序（2026-09-20）**：右栏新增总开关 `_PowerButton` 并排列到最上方，自上而下改为
**总开关 / 系统代理 / 虚拟网卡 / 出站模式**；对齐基准随之从出站模式方块改为总开关（用户不再要求模式方块与「首页」对齐）。

- 总开关与首页「电源开关」卡片、首页顶栏的开关、托盘菜单共用 `appController.updateStatus()`。它是右栏唯一能启动核心的入口：
  核心未运行时下方两个开关均为禁用，所以它同时充当「核心是否运行」的常驻指示——运行中为 `primary` 20%（浅色）/
  26%（深色）底色 + `primary` 图标，与右栏两个开关的开启态同一表达式。
- 可点条件与首页两处同口径（`isInit && hasProfile && !isRestarting && !isSmartStopped`）：无配置 / 未初始化 / 智能停机挂起时
  无法点击且不透明度降到 38%。点按期间的乐观态保持运行中的配色，避免启动过程中出现一次灰显。
- **不开「添加配置」弹层**：右栏在 `MaterialApp.builder` 之上、没有 Navigator 祖先，首页卡片那套 `showExtend` 在这里不可用；
  无配置时保持禁用。
- 对齐测量方式未改（`_syncRailMetrics` 的测量目标仍是左栏「首页」图标中心，`topOffset = 图标中心 - quickControlSize / 2`）：
  首个控件换成同规格 44px 方块后自动生效，无需改 `app_manager.dart` 的测量逻辑。
- 小尺寸窗口：`QuickSidebar` 的 `Column` 外增加 `SingleChildScrollView`。四个控件加标签在最小窗口高度（400 逻辑px）下已接近底部，
  英文标签折行时改动前的写法会溢出（实测 `RenderFlex overflowed by 0.7 pixels`）；内容不超高时滚动视图与原来的 `Column` 无差别。

**验证**：新增 `test/widgets/quick_controls_power_button_test.dart`（7 例）：控件自上而下的顺序、首控件是 44px 方块且顶边为 0
（右栏「中心对齐」契约的前提）、核心未启动时仍可点击且图标为 `onSurfaceVariant`、运行中为 `primary` 图标 + 20% 底色、
无配置时无法点击且为 38% 不透明度灰显、zh/en 两种语言在 400 逻辑px 高下都不溢出（en 用例在改动前会失败）。`flutter test` 72/72、
`flutter analyze lib test` 仅剩基线告警。Windows 真机（探针实测，1365×930 物理、150% 缩放）：右栏首个控件（电源图标）墨迹中心
y=135.5，左栏「首页」图标墨迹中心 y=135.5，**差 0.0 px**；右栏四行自上而下确为 电源 / 系统代理 / 虚拟网卡 / 出站模式（后三者的
图标在核心未启动时均为 38% 不透明度灰显，与配置一致）。本次验证用的 Windows 包与第 6/7 节是同一份 exe（只有 Dart AOT 变化）。

**右栏限定为桌面平台（2026-09-20）**：Android 平板这类设备同样会走「非移动布局」，改动前右栏也会出现。改为
`showQuickRail = system.isDesktop`（非桌面时页面内容的 `Padding(right:)` 同时归零），移动端不再渲染右栏。

**验证（Android A/B 真机验证）**：同一台 x86_64 模拟器（`nnhanman_test`，`wm size 1600x900` + `wm density 160`，即非移动布局）上
依次安装改动前的 debug 包与本次新包：改动前右边缘有一条常驻栏，
「出站模式 / 规则」可见（系统代理与虚拟网卡因非桌面本就隐藏）；改动后右栏消失、首页卡片区占满整宽，左侧导航栏与页面布局不变
（改动前后各保留一张截图核对）。`flutter test` 72/72、
`flutter analyze lib test` 仅剩 `lib/clash/core.dart:197` 基线告警（新包构建命令：
`flutter build apk --debug --target-platform android-x64 --android-skip-build-dependency-validation`）。

**第四控件换为脚本入口（2026-10-31）**：右栏第四控件由「出站模式」改为「脚本」——与配置页右上角的脚本按钮同款
（`Icons.functions`），点击经 `globalState.navigatorKey` 打开 `ScriptsView`。出站模式的切换仍由首页卡片与托盘菜单承担，
右栏不再重复。`_Caption` 随之退化为单行标题（模式名那行 `value` / `valueColor` 没有调用方了）。

**脚本按钮改为开关式、去掉常驻高亮（2026-10-31）**：右栏脚本按钮不随「脚本覆写生效」保持 primary 高亮——
它管的是「弹出/收回脚本页」这个动作，覆写状态在配置页与弹层内部自有反馈，常亮会被当成另一个常开的开关。
行为改为开关式：点一下弹出脚本页，再点一下收回；弹层无论以何种方式关闭（遮罩、关闭钮、返回键），
按钮的开合状态都会随弹层关闭复位，下一次点击重新弹出。收回走 `Navigator.maybePop`，弹层内再压入的
编辑器等带返回拦截的页面会先走自己的流程。右栏位于 `MaterialApp.builder`（Navigator 之上），模态遮罩
盖不住它，弹层开着时按钮仍可点，这是「再点收回」的物理前提。

**验证**：`flutter analyze lib test` 干净；`flutter test` 291 通过。
`test/widgets/quick_controls_caption_test.dart` 由「模式名可读」改为守住四个控件标签相对侧栏底色的 4.5:1 对比度；
`test/widgets/quick_controls_script_button_test.dart` 覆盖开→收→再开、遮罩关闭后重开、覆写生效时保持普通态；
`quick_controls_power_button_test.dart` 的图标断言同步换成 `Icons.functions`。

---

## 6. 从 URL 导入：不填名称时自动获取配置名称

**文件**：`lib/common/utils.dart`、`lib/models/profile.dart`、`lib/views/profiles/edit_profile.dart`、
`arb/intl_*.arb`、`lib/l10n/*`　**测试**：`test/models/profile_name_resolve_test.dart`

**需求**：导入订阅时只填 URL、不填名称，应用自动获取该订阅的名称（与 Pandora-Box 一致）。

**问题**：名称获取只识别 `content-disposition` 响应头，而多数订阅面板不返回该头，于是回落到配置 id
（毫秒时间戳），配置页中显示的是一串数字。

**改动**：

- 新增 `utils.getProfileName()`：名称优先级 `profile-title` 响应头 → `content-disposition` 文件名 →
  URL 末段路径（去查询串、百分号解码；末段为空时退回主机名）。均取不到时返回 null，由调用方兜底。
- 新增 `utils.getProfileNameForTitle()`：`profile-title` 兼容 `base64:` 前缀（base64 编码的 UTF-8，
  多数订阅面板的写法）与百分号编码两种写法，无法解码出内容时返回 null。
- `Profile.update()`：名称改用上述优先级链推导，用户填写的名称仍最优先；名称为空（含历史数据中的
  空串）时才回填，最终兜底仍是配置 id。
- UI（导入页）：名称输入框在新建配置时提示「留空则自动获取名称」；编辑已有配置时不显示该提示
  （编辑页名称必填）。
- 多语言：7 个 `arb` 与对应的 `lib/l10n/intl/messages_*.dart`、`lib/l10n/l10n.dart` 新增 `autoGetNameTip`。

**验证**：`flutter analyze lib test` 仅剩基线告警（`lib/clash/core.dart:197`），`flutter test` 全部通过
（新增 13 例：名称来源优先级、`profile-title` 的 base64/百分号编码、URL 末段与主机名兜底，以及一例
真实 HTTP + dio 的端到端用例，确认服务端以 `Profile-Title` 混合大小写发送时生产代码的小写键名可取到值）。
未在应用内按预期完成一次真实订阅导入（本机会被动接管系统代理 / TUN，故未启动应用）。

---

## 7. 二维码导入：桌面端补上图片解码（引擎优先，纯 Dart 兜底）

**文件**：`lib/common/qr_reader.dart`（新增）、`lib/common/picker.dart`、`lib/pages/scan.dart`、
`pubspec.yaml`　**测试**：`test/common/qr_import_test.dart`

**问题**：Windows（以及 Linux）上「导入 → 二维码 → 选图片」总是失败，提示信息为一串插件异常。
`mobile_scanner` 的 `pubspec.yaml` 只声明了 android / ios / macos / web 四个平台，它的
`analyzeImage` 直接走 `MethodChannel('dev.steenbakker.mobile_scanner/scanner/method')`，桌面端没有对应
的原生实现，调用即抛 `MissingPluginException`。上游原版是同一份代码，同样失败，属于上游缺陷，
非本仓库改动引入。

**改动**：

- 新增 `QrReader`：**首选 Flutter 引擎自带的图片解码器**（`dart:ui` 的 `ImmutableBuffer` → `ImageDescriptor`
  → `instantiateCodec`），按目标尺寸采样解码、在引擎工作线程上执行，速度比纯 Dart 快数倍（实测 12MP 照片 97ms 对
  636ms）且不占 isolate；引擎报错或无法解码的格式（TIFF 等）退回纯 Dart 解码（`image` 解码 + `zxing2` 的
  `QRCodeReader` + `HybridBinarizer`，全部在后台 isolate 里执行，12MP 照片 0.6~0.8s）。解码前把长边压到
  2000px（`maxDecodeSide`）以内，避免大图产生几百 MB 的像素缓冲；缩放后未解出时会用原图再尝试一次（小二维码
  可能因缩放丢失细节）。图片损坏、非图片、无二维码、无二维码可识别等情况均返回 null，不抛异常。
  `useEngineCodec: false` 可关闭引擎路径只走纯 Dart，测试用它比对两条路径的结果。
- `Picker.decodeProfileUrlFromQrImage()`：解码 + 校验为 URL，失败抛 `pleaseUploadValidQrcode`；
  `pickerConfigQRCode()` 只负责选图后转调它，以便脱离文件对话框进行测试。
- 平台策略：Android / iOS / macOS 仍优先用 `mobile_scanner` 原生识别，原生报错或未识别出内容时再退回
  `QrReader`；Windows / Linux 直接走 `QrReader`。
- `lib/pages/scan.dart` 相机扫码：原来要求 `barcode.type == BarcodeType.url` 才回传，而该类型由各平台
  自行推断（Apple 端是插件里的启发式判断），类型判错时会静默地不导入任何内容；改为按内容判断
  （`rawValue` 是 URL 即回传），并加 `_handled` 防止一次扫码重复 pop。
- 后续（`42cfd30e`，v1.19.3）将上面第一段的解码顺序改成引擎优先、纯 Dart 兜底，与上游 PR #489
  （`perf(qr): decode qr code images with the engine codec first`，未合并）内容相同；因为该 PR 不在上游
  `main` 的历史中，§15 的吸收清单不重复计入。

**验证**：`flutter analyze lib test` 仅剩基线告警（`lib/clash/core.dart:197`）；`flutter test` 全部通过
（`test/common/qr_import_test.dart` 现有 16 例：合成截图、合成二维码、非 URL 内容、超长边大图、大图里小二维码
退回原图、无码图片、坏文件、灰度与调色板图、引擎与纯 Dart 结果一致、引擎无法解码的文件退回纯 Dart、picker 入口的
URL 校验与两条失败提示，以及一次性原生控制器 dispose 的 3 例）。

- 用户提供的失败截图（`PixPin_2026-09-19_21-54-16.png`）在本机通过 `picker.decodeProfileUrlFromQrImage()`
  解出 `https://niva.fyi/s/34e9c0655bd7305e4994d123a04b5d96`，即用户提供的那张二维码现已可导入。
- 该截图含用户的订阅令牌，**未入库**；测试夹具改为测试内生成的合成图片（灰底 + 白卡片 + 二维码）。
- 未在运行中的应用里完成「二维码 → 选图 → 导入」的整条操作：应用启动会接管系统代理 / TUN，且当前已有一个实例在运行
  （Windows runner 的 `activate_existing` 会让新实例只激活旧窗口），故验证止于「picker 入口 + 解码」这一层。
  构建产物已复制到工作区根目录，属本地产物不入库。

---

## 8. 扫码成功后的转场：识别成功 → 直接换成「从 URL 导入」页

**文件**：`lib/pages/scan.dart`、`lib/common/navigator.dart`、`lib/widgets/sheet.dart`、
`lib/views/profiles/add_profile.dart`　**测试**：`test/common/base_navigator_replace_test.dart`

**问题**（两轮反馈）：相机扫码识别成功后跳到「从 URL 导入」页太快，观感类似瞬间跳页；随后用户明确要求**不要**先退回
「添加配置」页再进导入页。原因有两层：① 识别成功后立刻 pop，没有「已识别」的落点；② `Navigator.push` 的 future
在退出动画**开始**时就完成（`Route.didComplete` 在 pop 时即被调用），调用方紧接着 push 导入页，于是「扫码页滑出」
与「导入页滑入」两个转场同时进行、互相穿越；若改成「先等退出动画结束再 push」，中间那一页（添加配置页）就会明显闪现。

**改动**：

- `ScanPage`：识别成功后进入 `_success` 状态显示对勾（绿色圆形 + 白色对勾，`easeOutBack` 缩放淡入），停留
  500ms（`_successHold`）作为「已识别」的落点。
- `ScanPage.onRecognized`：新增可选回调，识别成功后的去向交给调用方；不传时维持原行为（带 URL pop 回上一页，
  并有 `ModalRoute.isCurrent` 兜底：停顿期间用户已自行关闭扫码页时不再多退一层）。
- `BaseNavigator.replaceWith()`：新增，用 `pushReplacement` 把当前路由替换为新页面，被替换的页面不再留在返回栈里；
  与 `push` 共用 `_buildRoute`。
- `showExtend(..., replace: true)`：`lib/widgets/sheet.dart` 新增可选参数，移动端整页分支改用 `replaceWith`
  （桌面端是侧边 sheet，不涉及）。
- `AddProfileView`：`_toScan()` 传 `onRecognized: _toImportAfterScan`；`_handleAddProfileFormURL` 新增
  `replaceContext`，扫码路径用它 + `replace: true` 打开导入页。剪贴板 / URL 项两条路径不变（仍是压栈）。
- 上一版「等退出动画播完再 push」（`awaitPopTransition`）已移除：它解决了转场重叠，但会显露中间页。
- 横屏 / 宽窗口（`viewMode != mobile`）下导入页是侧边 sheet、没有整页可替换：此时先 `pop` 关闭扫码页再打开
  sheet，避免扫码页留在返回栈中（这是改动前横屏的原有行为，不做会构成回归）。

**验证**：`flutter test` 59/59 通过（新增 2 例：`showExtend(replace: true)` 之后返回仍落在添加配置页、扫码页已不在
栈中；默认 `replace: false` 仍是压栈）；`flutter analyze lib test` 仅剩基线告警 `lib/clash/core.dart:197`。

Android 模拟器（`nnhanman_test`，x86_64，1080×2340）真机验证新包：`配置 → 添加配置 → 二维码` 正常打
开扫码页（相机预览、扫码框、相册按钮齐全，无崩溃），说明 `ScanPage(onRecognized:)` 与整页路由在真实运行时正常。
**识别成功那一步未能在模拟器上触发**：虚拟场景的墙上海报 656×656、不在扫码框范围内，也无法用 `adb emu`
（`virtualscene-image` 只能换海报、`rotate` 只能转设备）把虚拟相机移到海报墙前，因此「对勾 → 替换成导入页」
的实际观感仍需真机确认（见未决问题）。

**未决问题**：

- 若仍认为导入页滑入过快，可以单独为这次替换调长转场时长（现在沿用 `CupertinoPageRoute` 的 500ms）。
- 同时查清、**本次未改**：`ScannerOverlay` 的暗色遮罩不可见，但扫描框的白色边框可以正常绘制（模拟器已确认）。
  遮罩用 `BlendMode.dstOut` 擦除画布，而相机预览是 `Texture`（由合成器绘制），canvas 的 dstOut 无法擦除它，
  于是只剩白色边框可见。要让遮罩生效需要在自绘层里 `saveLayer` 后再 dstOut，或直接使用不透明遮罩；
  不影响功能，本次未改动。

---

## 9. 其他（仓库工程性改动）

- `analysis_options.yaml`：analyzer 排除 `build/**`、`android/**`、`windows/**`、`macos/**`、`linux/**`，
  避免 `flutter analyze` 的输出被平台侧生成代码与构建产物淹没。
- `.github/workflows/build.yaml`：重写为只构建本仓库要发布的三个目标——Android `arm64`、Android `universal`、
  Windows `amd64`（上游原版的矩阵另含 macOS / Linux / 其余 Android ABI）。推送 `v*` 标签时构建并创建 Release
  （标题 `Bettbox-Mod <tag>`，标签名含 `pre` 时标记为预发布）；`workflow_dispatch` 手动触发只上传构建产物、
  不创建 Release。构建时注入 `CORE_SHA256`、`APP_ENV`（stable / pre）与 `APP_ASSET_SUFFIX`，后两者决定
  应用内检查更新拼出的下载地址（见第 16 节）。
- `.gitignore`：补充位于仓库根目录的 Windows 安装包（`21cd5ec1`）——构建产物按约定复制到根目录方便取用，
  与已有的 apk / zip 忽略规则口径一致。
- 对外文案：`README.md` 的衍生仓库说明、`.github/release_template.md`、Issue 模板与仓库 About 描述统一口径
  （致谢仅保留在 README、「覆写页」改称「脚本页」；`94088230`、`2880581a`、`d4b304ef`）。同时删除
  `SIGNING-POLICY.md` 与 `.github/ISSUE_TEMPLATE/config.yml`（后者仅剩一项指向外部论坛的联系配置）；
  `SIGNING-POLICY.md` 的要点一度并入 README 的「下载注意事项」（与本仓库签名不同时的覆盖安装行为），
  现按维护者决定整体删除，本仓库不再说明签名差异。

---

## 10. 内存占用：数据层与展示口径调整

只做应用侧（Dart）的结构调整，不改代理行为、不改磁盘数据契约。

- **首页「内存信息」卡片改为显示两个数**：`应用 <值>` 是本应用自身的内存
  （`ProcessInfo.currentRss`），`内核 <值>` 仍是代理内核进程的运行堆（`clashCore.getMemory()`）。
  此前只有内核一个数，应用自身内存没有任何读数，无法观察优化效果。两者含义不同故分列显示，
  卡片下方说明文案已按此改写（7 种语言）。
- **provider 的全节点列表不再进常驻状态**：内核返回的每个 provider 都带一份完整节点字段列表，
  此前它会随 provider 一起进 `providersProvider` 单例并一直驻留。现在常驻状态只保留元数据
  （名字/类型/条目数/订阅信息/更新时间），全节点列表改为「原文进 isolate、在 isolate 内解码、
  构组完即随 isolate 释放」，主 isolate 不再物化它。分组与代理列表的内容不变，
  `test/clash/build_proxies_groups_test.dart` 覆盖「provider 节点仍会并入分组」这条行为。
- **连接页快照在窗口隐藏/后台时释放**：连接表随连接数增长，此前页面不可见时也持续保留；
  现在窗口隐藏或进入后台模式时清空，恢复窗口时页面本身就会重新拉取。
- **脚本引擎补上执行上下界**：`flutter_qjs` 的 `timeout` 与 `memoryLimit` 此前都是 0（无边界），
  现在分别为 30 秒与 256MB。正常配置脚本远达不到这两个值，用于防止失控脚本耗尽进程内存。
- **代理卡片的表情缓存加上界**（512 条，超出整体丢弃），避免大订阅下只增不减。

---

## 11. 首页总开关与内核状态脱节、界面挂起

**文件**：`lib/clash/service.dart`、`lib/clash/core.dart`、`lib/controller.dart`、`lib/state.dart`、
`lib/views/dashboard/dashboard.dart`、`lib/views/dashboard/widgets/start_button.dart`、
`lib/widgets/quick_controls.dart`、`lib/common/system.dart`、`lib/common/request.dart`、
`lib/common/constant.dart`、`arb/intl_*.arb`、`lib/l10n/*`

**问题**（官方 Windows 版同样可复现）：长时间使用后，首页总开关显示为关闭且无法点击，而系统代理
开关仍是打开——此时监听已经停止、代理并不通，走系统代理的请求全部失败；整个程序无响应，需退出并重新启动应用才恢复。

**证据**：本机 Windows 事件日志确认过真实挂起——`Application Hang`（Event ID 1002）
`Bettbox.exe 1.19.1`，`HangType = Top level window is idle`（2026-09-19 20:56，UTC+8），
同时留下 WER `AppHangB1` 报告（dump 已被系统清理）。`Top level window is idle` 的判定对象是
消息泵线程，而 Flutter Windows 的 platform thread 就是 Dart 根 isolate 所在线程：只有同步阻塞
该线程才会得到这个结果。

**定位**（两条独立成因，都属于上游共有逻辑）：

1. **启停状态与内核真实状态没有任何对账渠道**。桌面端没有内核退出通知（内核由帮助服务托管时连进程句柄都没有），
   `ClashService.checkCoreHealth()` 定义后从未被调用（改动后由状态对账调用，见下方 `reconcileCoreState`），
   socket 断开只写日志。UI 的运行状态 `runTimeProvider` 是纯内存状态，一旦停止指令没被内核应答
   （IPC 超时被 `invoke` 收敛为 `false` 后调用方丢弃），界面就停在「已关闭」，而系统代理开关读的是持久化配置位、
   仍显示打开，于是「开关关闭 + 系统代理打开」同时成立——实际监听已经停止、代理不通。`updateRunTime()` 每秒把 `startTime == null` 传播成开关关闭，
   使该错误状态每秒被固化一次。首页电源卡片又只在 `dashboardRefreshManager.tick1s` 触发时重建
   （`ref.read`），后台时 tick 停止，卡片文案会停留在旧值。
2. **启停链路上存在会阻塞消息泵的同步调用**。`Windows.runas()` 直接在根 isolate 上调用
   `ShellExecuteW(..., "runas", ...)`，会一直阻塞到用户在 UAC 对话框上作出选择；而
   `ClashService._doRestart()` 每次启动内核都会走 `registerService()`，帮助服务不健康（ping 失败）
   时就进入 `_configureHelperService()` 的提权路径。此外 `serverCompleter.future`、
   `sendMessage` 里的 `socketCompleter.future`、重启链的 `await previous.future`、
   `_restartCompleter` 以及 `_clashDio`（无任何超时）都没有上界：任一环节无限等待就会长期占用
   `_coreLifecycleLock`，此后所有启停/应用配置动作排队等待，按钮停在禁用或加载指示状态。

**改动**：

- **新增内核状态对账**（`AppController.reconcileCoreState`）：桌面端每 5 秒用一次 IPC 探测
  （`getIsInit`，2 秒超时）比对「UI 的运行状态」与「内核是否仍在」，连续两次同向才执行动作，避免开关来回跳变；
  启停动作刚结束、内核异常断开、窗口回到前台时各立即对账一次。判定「应恢复为运行中」的依据是新增的
  持久化意图 `core_listener_running`（`handleStart` / `handleStop` 维护），所以「内核进程在、监听已停」
  这种常态不会被误判为需要启动代理；该意图**在每次启动时清空**（上一次会话留下的值不能代表这次的
  期望，否则 `autoRun` 关闭时也会被它触发启动），正常退出时同样清空。
  恢复为运行中时会补一次 `startListener()`、恢复 1 秒刷新循环并提示 `coreStateResynced`；
  判定内核已退出则清空运行状态并提示 `coreExited`。
- **停止不再返回虚假成功**：`handleStop` 返回内核是否应答了停止指令，未应答时不再清空 `startTime`；
  启动动作执行完成但内核未起来（静默中止或内核没就绪）时立即对账一次。
- **启停控件超时后恢复可用**：三处总开关（首页卡片、顶栏开关、右栏快捷开关）给 `updateStatus`
  加了 120 秒上界（`updateStatusTimeout`），超时后放开按钮，状态由对账纠正；首页电源卡片改用
  `ref.watch(runTimeProvider)`，不再依赖 `tick1s`。
- **补上缺失的上界**：`ClashService` 的 `serverCompleter`、`socketCompleter`、重启链前驱、
  `destroy()` / `preload()` 各自加上超时，绑定失败时抛错而不是永久等待；IPC 断开或内核进程
  退出时回调 `onCoreDisconnected` 触发对账；`sendMessage` 在非过渡态下写失败不再 rethrow 为无人处理的异步错误。
  `_clashDio` 补 `connectTimeout: 15s` / `receiveTimeout: 30s`（后者是两次数据之间的间隔，不影响大文件下载），
  订阅地址黑洞时不再无限期占用生命周期锁。
- **`runas()` 移出 platform thread**：`ShellExecuteW` 提权改在独立 isolate 里执行，等待用户响应 UAC
  期间界面照常刷新（`NetworkFix` 的逐条提权改为串行 `await`，保持逐条弹出提权对话框的原有顺序）。

**验证**：`flutter analyze` 无问题；`flutter test` 85/85 通过；Windows release 包
（Flutter 3.44.9 + `--dart-define=APP_ENV=stable`）构建成功，
并在 `data/app.so` 中确认新代码与新文案都已编译进去（`core_listener_running`、
`Core did not acknowledge the stop request`、`Core state reconcile failed`、`coreExited`/`coreStateResynced`
的中英文案均可检索到）。该包已完成一轮真机验证：

- 启动正常（UIA 控件树可用）。点击右键栏总开关 → 内核与监听启动（`127.0.0.1:7890` 可连）、
  卡片显示运行时长、`core_listener_running` 写入为 true；再次点击 → 监听关闭、意图转 false、
  内核进程保留（内核进程存活但监听已停止，下称内核暖态）；再次点击又能启动，启停可重复执行。
- **内核暖态 + UI 已停止**的组合下，看门狗没有误把开关恢复为运行中（意图判定生效，这是本次改动最
  容易出现的假阳性）；**上一次会话被强杀留下的意图 true + 重启后自动出现的内核暖态**也没有让应用在
  `autoRun=false` 时自动启动监听（启动清空意图生效）。
- 未能在实机触发的分支：内核被强杀（`BettboxCore.exe` 由 SYSTEM 下的帮助服务托管，非提权
  `taskkill` 报「拒绝访问」）。「内核已退出 → 开关恢复为已停止 + `coreExited` 提示」这条仅在逻辑上
  成立，没有实机证据。验证时另观察到：应用在「内核未运行 + 自身 systemProxy 关闭」时会调
  `proxy.stopProxy()`，会同时清除**其他程序**设置的系统代理（`ProxyEnable` 被置 0，`ProxyServer`
  保留）——这是上游既有行为，不属于本次问题，验证后恢复原值（`ProxyEnable=1`）。

**未决问题**：

- 上述改动能在「状态脱节」这一层自愈，但**没有复现出那次真实挂起**：导致 `Top level window is idle`
  的同步阻塞点仍仅由代码审计推断（`runas` 提权与无超时的 IPC 等待是仅有的候选）。要确证需在挂起时
  获取线程调用栈：可临时开启 WER LocalDumps（`HKLM\SOFTWARE\Microsoft\Windows\Windows
  Error Reporting\LocalDumps\Bettbox.exe`，`DumpType=2`）后复现一次，再分析主线程调用栈。
- 该对账是桌面端行为；Android 端原本就有原生 `runStateChanged` 回调与 VPN 状态同步，本次未改动。

---

## 12. 总开关仍会被「半死内核」锁死：后台刷新不再抢锁 + 启动前自动重启内核

**文件**：`lib/controller.dart`、`lib/clash/service.dart`、`lib/clash/interface.dart`、
`lib/clash/core.dart`、`lib/clash/lib.dart`、`lib/state.dart`、`lib/common/constant.dart`、
`arb/intl_*.arb`、`lib/l10n/*`

**问题**：第 11 节的修复上线（v1.19.3）后用户仍在报告同一现象：总开关无明确诱因地被置为关闭并锁定，需退出并重新启动应用才能恢复。
本轮在本机用独立命名实例（`APP_DEV=true` 的 `BettboxDev` 身份，独立数据目录 / 窗口类 / 内核名）**完整复现**：
对 dev 内核进程调用 `NtSuspendProcess` 将其挂起（内核进程仍在、IPC 完全不应答）后，界面被对账恢复为「已停止」（与
用户截图一致）；此时点击右栏总开关：

```
18:48:21.801  updateStatus(start)#9 waiting (holder=updateGroups#8)   ← 用户点了开关
18:48:41.476  updateGroups#8 released (held 20615ms)                  ← 后台刷新占了 20.6 秒
18:48:41.477  updateStatus(start)#9 acquired after 19675ms            ← 开关等了 19.7 秒才拿到锁
18:48:41.479  _updateStatus(isStart=true) enter
18:50:21.803  updateStatus did not return in time                     ← 动作本身又耗 120 秒（IPC 超时）
18:50:41.502  _updateStatus(isStart=true) leave
18:50:41.504  updateGroups#10 acquired after 80644ms                  ← 排队的后台刷新等了 80 秒
```

**根因（三条，都已实测）**：

1. **后台分组刷新和启停争用同一把生命周期锁**。刷新是 60 秒一次的后台任务，但内核 IPC 不应答时
   `getProxies` 会等待至 `invoke` 的默认超时（30 秒）再乘以内部重试，于是后台刷新独占该锁 20 秒甚至
   100 秒，用户点击开关的动作排在其后。
2. **启动链路对「半死内核」没有任何恢复路径**：`setupConfig`（60 秒）与 `startListener`（30 秒）只会静默
   等到超时，没有任何一步会重启内核。「退出并重新启动应用」之所以有效，是因为退出时内核被杀掉、
   下次启动重新拉起；这一步此前只能由用户手动完成。
3. **IPC 未连接时调用方等待至超时**：`sendMessage` 在没有 socket 时丢弃消息就返回，而 `invoke` 仍会
   等待完整的 30/60 秒；`ClashService._doRestart` 中途抛错还会把 `isStarting` 永久留在 `true`，
   使健康探测与状态对账此后全部跳过。

**改动**：

- **后台刷新改用独立的 `_coreRefreshLock`**（不再占用生命周期锁），并给刷新加两层上界：单次向内核
  请求代理表 5 秒（`_groupsIpcTimeout`）、整轮刷新 15 秒（`_groupsRefreshTimeout`）。刷新内部原本就有
  `_isUpdatingGroups` 与 generation 兜底，且从不反向获取生命周期锁，因此单独使用一把锁是安全的。
- **生命周期锁加「持有过久」告警**：`_withCoreLock` 把 `updateStatus` / `restartCore` / `applyProfile` /
  `updateClashConfig` / `setupClashConfig` / `handleChangeProfile` 这些动作具名化，持锁超过 20 秒就写日志
  （`[Core] lifecycle action "xxx" has been holding the lock for Ns`），下次出现时可直接定位阻塞来源。
- **启动前先确认内核仍在应答**（`_ensureCoreReachable`）：探测失败则走控制器级重启
  （`_restartCore` = `reStart()` + 重新 `initClash`，缺少后者时新内核会被 `getIsInit` 判定为仍然不可达），
  重启成功后提示新增文案 `coreRestarted`（内核无响应，已自动重启内核），再继续下发配置、启动监听。
- **启动动作结束后的自检**：开关已显示运行中但内核仍不应答时，立即对账并恢复为已停止（`Start request left the
  core unreachable`），不再让开关停留在虚假的运行状态。
- **IPC 无连接时不再空等**：`sendMessage` 改为返回 `bool`（`interface.dart` / `service.dart` / `lib.dart`），
  `invoke` 收到 `false` 后立即按「无应答」返回默认值并清理等待者，不再空等 30/60 秒。
  `_socketReadyTimeout` 随之删除，`_waitForCoreReady` 的上界改用 `_coreReadyTimeout`。
- **`_doRestart` 拆出 `_startCore` 并补 try/finally**：任何一步抛错都不会再将 `isStarting` 留在 `true`。
- 启停链路显式上界：`startListener` 15 秒（`coreStartIpcTimeout`）、`setupConfig` 30 秒（`coreSetupIpcTimeout`），
  通过新增的可选 `timeout` 参数传入，`invoke` 默认值不变。

**验证**（`flutter analyze` 无问题、`flutter test` 85/85）：同一套「挂起 dev 内核」故障注入下，
修复后点击开关的日志为

```
19:11:48  （点总开关）
19:11:51  [Core] Core is not reachable before start, restarting it
19:11:51  restart core / Socket connection closed / Core process exited with code -1   ← 挂死的旧内核被杀
19:12:24  127.0.0.1:7891 LISTENING                                                    ← 监听恢复、内核换新
```

即「点击开关 → 自动重启内核 → 监听恢复」在有界时间内完成，不再需要退出应用；修复前的同一场景是
「开关等待 19.7 秒 + 动作耗时 120 秒 + 界面回到已停止 + 监听始终无法启动」。基线路径无回归：
内核健康时点击开关 30 余毫秒完成、`127.0.0.1:7891` 正常监听。

**未决问题**：

- 故障注入测的是 `Process.start` 回落路径（诊断构建跳过 Windows 助手服务）：用户机上内核由帮助服务
  托管（`helperClient.startCore`），`reStart` 的杀进程/拉起由帮助服务完成，恢复路径是同一套代码，但未在
  实机帮助服务模式下验证过；恢复耗时为数十秒（探测 2 秒 + 重启 + 重新下发配置），仍有压缩空间。
  （「数十秒」的实际来源与后续修复见第 13 节。）
- 诊断用的 dev 身份实例在本机偶发「启动 1~2 分钟后静默退出」（无日志、无崩溃转储），原因未定位；用户正式
  实例（`Documents\Bettbox`，自 18:04 起持续运行）不受影响，与本问题无关。
- 另记一条上游既有行为（非本轮改动）：应用启动/退出时会调 `proxy.stopProxy()`，会同时清除**其他程序**
  设置的 Windows 系统代理（`ProxyEnable` 置 0、`ProxyServer` 保留）。诊断期间已多次核对并保持用户
  `ProxyEnable=1 / 127.0.0.1:7890` 原值不变。

---

## 13. 恢复过程看得见 + 找齐「锁死」根因：关闭旧 socket 会挂死整条启动链

第 12 节已将「半死内核」的处理改为自动重启，但恢复期间界面没有任何反馈——用户只看到一个灰显的开关，
等不下去就退出应用，自动恢复失去意义。本轮补充可见性，并沿「恢复到底阻塞在哪一步」定位到真正的卡死点。

**改动**

- **整个启停过程都有进行中指示**（新增 `isCoreBusyProvider`，`lib/providers/state.dart`）：从点击起
  （含等待内核锁的时间）到动作结束，右栏总开关显示加载指示并禁用，首页启动卡片显示加载指示，顶栏开关禁用。
  此前只有「检测到内核不应答、正在重启」那一段显示加载指示，等待与下发配置的十几秒里仍是灰显状态。
- **恢复时真正关闭旧 socket**（`ClashService._destroySocket`）：内核崩溃 / 被强杀 / 卡死之后，旧连接上的
  `close()` 会一直等待发送缓冲区写完。整条启动链都阻塞在这里——实测停滞 17 秒以上不再前进，之后
  `socketCompleter` 也没有被重置，后续所有 IPC 都写入已失效的连接（日志里持续输出
  `Ignored message send on closed socket`）。现在给 `close()` 加 2 秒上界，超时后改用 `destroy()` 强制断开，
  且无论成败都重建 `socketCompleter`。
- **恢复重启改为带配置重启**（`_ensureCoreReachable` → `_restartCore(setupConfig: true)`）：只启动进程
  而不下发配置时，新内核不会监听端口。
- 新增 `coreRestarting` 文案（7 种语言），恢复期间提示「内核无响应，正在重启内核…」。

**验证**（`flutter analyze` 无问题、`flutter test` 85/85）

- **可见性**：dev 实例点击开关后快速连拍（每帧约 0.44 秒）：点击后 0.55 秒，右栏总开关与首页启动卡片
  即出现加载指示，顶栏与其他按钮同步禁用，并保持到动作结束。
- **卡死根因**：注入「强杀内核」后点击开关，修复前日志停在 `startCore: begin` 之后不再前进（20 秒后出现
  `lifecycle action "start" has been holding the lock for 20s`，界面持续显示「重启内核」）；修复后同一注入：

```
[Core] Core is not reachable before start, restarting it
restart core
[Core] Failed to close previous socket: SocketException: Write failed (OS Error 10054)
[Core] startCore: previous socket destroyed      ← 修复前永远到不了这一行
[Core] startCore: ipc server ready
[Core] startCore: spawned pid=3080
```

  从 `begin` 到 `spawned` 共 8 毫秒。
- **助手服务模式（补验）**：dev 助手服务 `BettboxDevHelperService` 运行后启动内核，新内核
  `ParentProcessId` 即该服务 PID，启动耗时 1.04 秒（同路径直接 spawn 为 6.6 秒）；助手侧 `start_core`
  在校验 SHA256 之后先 `stop_core()` 再 spawn，即卡死的旧内核由服务强制清理。

**未决问题**

- 验证走的是**进程内直接 spawn**路径（诊断构建用编译开关跳过助手服务，避免装服务触发 UAC）。
  助手托管路径下「卡死后恢复」的端到端未复现：内核由服务托管时运行在 Session 0，普通权限既不能挂起
  也不能终止，无法注入「半死」状态；该路径目前只有代码证据（助手 `start_core` 先 `stop_core`）与
  生产实例的观察（UI 不在时内核仍在运行）。
- 「强杀内核」注入下恢复流程不再卡死，但新内核**没有监听 mixed-port**（进程在、端口未监听），原因尚未查明。
  该注入会留下「对端已死」的旧 socket，与内核自然崩溃未必等价，需进一步复验。
- 诊断实例偶发「启动 1~2 分钟后静默退出」仍未定位（与第 12 节同一条）。

---

## 14. 启动判据改为 mixed-port 真的在监听：不再停在「运行中」的假状态

**文件**：`lib/clash/core.dart`、`lib/common/network.dart`、`lib/state.dart`

**问题**：第 13 节遗留的「强杀内核后新内核没有监听 mixed-port」（进程在、端口未监听）不是独立故障，而是
启动判据本身的缺陷：内核的 `handleStartListener` 无条件返回成功（内部只置一个运行标志，建立监听失败
也只写日志），客户端又丢弃了它的返回值。因此指令被丢弃、IPC 超时或端口未建立，任意一种情况发生时开关照样停在
「运行中」——此时内核可能只剩一个进程、`mixed-port` 无监听者、代理实际不通。将本轮修复临时回退，
同一套注入立刻复现：「`close start` 之后 60 秒没有进展、端口起不来、IPC 全部报 `StreamSink is closed`」。

**改动**：

- `ClashCore.startListener` 改为返回 `bool`（`lib/clash/core.dart`）：使调用方能够看到内核是否接受了指令；
  异常时返回 `false` 并写日志。
- 新增 `isLoopbackPortListening(port)`（`lib/common/network.dart`）：实际连接一次回环端口以判断是否存在监听者
  ——「监听是否真的建立」内核并不回报，只能从客户端侧实测。
- `GlobalState.handleStart` 改走 `_startListenerChecked()`（`lib/state.dart`）：内核已不应答（且不在
  重启过渡中）时 2 秒内直接判失败，无需等待至整段 IPC 超时；`startListener` 超时收紧到 5 秒；随后实际连接
  `mixed-port`，失败则等待 500 毫秒再重试一次（新内核刚启动时监听可能仍在建立）。
- 重试仍失败：`startTime` 置空、`_applyStoppedState()` 把开关恢复为已停止、不写运行意图，并提示
  `coreExited`——不再停留在虚假的运行状态。

**验证**（`flutter analyze` 无问题、`flutter test` 85/85）：

- 故障注入（在 `startListener` 之前杀掉内核）：**2.3 秒**内判失败，开关回到已停止，
  `core_listener_running` 保持 `false`（没有写入「曾启动」的意图）。
- 「正常启动」与「强杀内核后点击开关」两条路径都无回归：`mixed-port` 持续监听。
- 助手托管路径（正式身份实机）：提权 + `SeDebugPrivilege` 挂起 Session 0 的内核后点击开关，**5 秒内**
  新内核接管、`7890` 由新 PID 监听、经代理 `curl --proxy 127.0.0.1:7890 http://cp.cloudflare.com/generate_204`
  返回 204（0.22 秒），阻塞的旧内核由帮助服务清理。

**未决问题**：

- 用户报告的「点击开关**首次**失败、第二次才成功」，6 次启停均未复现（正常路径 0.86 秒就绪、停止 27 毫秒）。
  剩下的可能是：点击时内核正处在重启过渡窗口（`isStarting` 期间 `sendMessage` 静默丢弃，重试间隔固定
  500 毫秒，两次都可能落在该窗口内），或那次点击实际命中的是「停止」。是否按前者增加「重试前先等内核脱离
  `isStarting`」的加固，待定。
- 同时确认的一条真实路径：`handleStop` 在停止指令未获应答时走 `reconcileCoreState(force: true)`，最终
  进入 `_resyncCoreStopped()`，而它**只清界面状态、完全不操作内核**——「界面显示已停止、内核仍在运行」仍可能
  出现（`core_listener_running` 也仍是 `true`，下次启动会尝试拉起）。实测系统代理会被正确关闭
  （对账在 +10 秒把 `ProxyEnable` 置 0），不存在「界面已停止而系统代理仍开启」。是否让停止失败也真正停止内核，
  待定。

---

## 15. 吸收上游 2026-09-10～09-28 的健壮性补丁（A1–A6 内核与进程 + B1–B4 平台专项）

本仓库基线是上游 `70b6077`（2026-09-10）。到上游 `31893466`（v1.19.4-pre1，2026-09-28）之间的 91 个提交中，
排除 macOS/Linux 专属、mips/Android TV、解锁检测新模块与纯风格改名后，选取 10 条对本仓库有实际价值的补丁
整批吸收，共 22 个文件；除下文明确说明的例外，实现与上游一致。编号按 **A = 内核与进程健壮性**、
**B = 平台专项**，本节之后的验证与未决项中出现的「A3」等编号即指这些条目。

**内核与进程健壮性**：

- **A1** `handleAction` 加 `defer recover()`：单个 action 内的 panic 不再导致整条指令通道失效，而是按失败应答（`core/action.go`）。
- **A2** `_writeRunningConfig` 改为「时间戳临时文件名 + 最多 3 次 rename/copy 重试 + `finally` 清理」。旧实现 rename
  失败会**先把目标配置删掉**再重试，第二次仍失败时运行配置被清空（`lib/state.dart`）。
- **A3** `_startCore()` 在 `_destroySocket()` 之后、`process?.kill()` 之前补 Windows 的 `helperClient.stopCore()`：
  助手托管时 `process` 为 `null`，此前该调用无法作用于旧内核（`lib/clash/service.dart`）。
- **A4** `_initCore` 用 `_initCoreFuture` 去重：启动 / 重载配置 / 状态对账并发走到这里时只实际初始化一次（`lib/controller.dart`）。
- **A5** 换节点后的 `closeConnections()` 改为 `await`；内核侧单条连接关闭失败不再中断整轮（原来 `return false` 会
  跳过后续全部连接的关闭）（`lib/controller.dart`、`core/hub.go`）。
- **A6** 内核返回值不再直接强转：`getConfig` 与分组构建按 `is Map` 收敛类型，内核返回意外类型时不再抛错中断启动链
  （`lib/clash/core.dart`）。

**平台专项**：

- **B1** Windows 安装器注册助手服务改为 `sc config binPath=` 就地改指向，失败（服务不存在）才 `create`，
  升级安装不再采用「先删服务再创建」的方式（`windows/packaging/exe/inno_setup.iss`）。
- **B2** 内置代码编辑器取上游修复，含 Windows 上中文输入错位（上游 issue #498）（`plugins/code_forge`）。
- **B3** 脚本引擎取上游健壮化（JS 返回 `null` 不再导致崩溃等）；控制器接上空闲 GC：界面空闲 2 秒后才
  `requestGc(forceFreeOSMemory: true)`，后台加载收尾那次也改为真正归还内存（`plugins/flutter_qjs`、`lib/controller.dart`）。
- **B4** Android 17 兼容：manifest 补 `ACCESS_LOCAL_NETWORK` / `INTERACT_ACROSS_USERS`，`FilesProvider.openDocument`
  收敛 `mode`，三处 intent-filter 与 Windows 侧协议注册补 `flclash://` 导入（`AndroidManifest.xml`、
  `FilesProvider.kt`、`lib/common/window.dart`）。

**有意未吸收的**：

- `107468a3` 夹带的 `libclash.so → libmeta.so` 整组重命名：本仓库发布的产物是 `libclash.so`（`jniLibs`、ffigen
  头、`setup.dart` 均以此命名），只取 Dart 部分会直接导致 Android 构建失败。
- `b6b07a78` 同笔给 `_setupCoreConfig()` / `_updateClashConfig()` 加的两处 `await _initCore()`：本仓库的
  `_initCore()` 先 `waitForSocket(10 秒)`，放在配置更新路径上会在「内核已停止」时使该路径额外等待 10 秒，因此只做去重。
- 两个插件的 `macos/` 文件（本仓库不发布 macOS）。
- 上游的内存详情面板（`f3773739` / `ed31901a` / `66c48587`：点击内存卡片弹出「内核负载详情」，含已分配 / 可回收
  环形图、Goroutines、Heap Objects、Geodata 用途等，并把内核读数口径改为含 Go 保留空闲堆）：属于新功能，
  且会替换第 10 节「应用 / 内核」双读数的口径，与本仓库既定取向冲突，本轮未吸收。

**验证**：`flutter analyze` 无问题、`flutter test` 85/85、内核按项目设置（`CGO_ENABLED=0 -tags=with_gvisor`）
编译通过、Windows release 构建通过。实机（正式身份、助手托管路径）：总开关停止 → `7890` 立即不监听、系统代理关闭；
启动 → `7890` 重新监听、经代理 `generate_204` 返回 204；内置编辑器打开用户脚本，渲染与中文输入正常（未保存）。

**A3 真机复验（2026-09-29，正式身份 + 助手托管）**：用 `Bettbox.exe --restart`（外部控制通道 → `restart_app`
插件）触发一次完整的应用重启，使新实例在旧内核仍存活时执行 `_startCore()`；另用 `taskkill /F` 强杀应用作为对照。
采样精度 2ms 的进程 / 端口记录：

| 事件 | 时刻 | 说明 |
|---|---|---|
| 新实例进程出现 | 14:35:22.604 | 插件按 `CREATE_SUSPENDED` 创建，`Sleep(150)` 后才 `ResumeThread` |
| `7890` 关闭 | 14:35:22.831 | 旧内核 PID 16332（父进程 = 助手服务）开始退出 |
| 旧内核消失 / 旧实例退出 | 14:35:22.877 | 旧实例走 `ExitProcess(0)`，不做任何 Dart 清理 |
| 新内核诞生 | 14:35:22.938 | PID 32448，父进程 = `BettboxHelperService.exe`，助手托管路径确认 |
| 对照组：强杀应用 | 14:38:30.664 → 30.820 / 30.850 | 全程无任何 RPC：`7890` 在 +156ms 关闭、内核在 +186ms 消失 |

`_startCore()` 在真机助手托管形态下完整执行成功（`stopCore()` → `_awaitServerSocket()` → `registerService()` →
`core.start` → 新内核由助手拉起），A3 那一行必然执行过：它在同一函数内无条件调用，其下游 `core.start` 已观测成功。
应用重启后按设计不自动恢复运行（「本应在运行」的意图只对当次进程有效），重新打开总开关后 `7890` 立即重新监听、
经代理 `generate_204` 返回 204、`ProxyEnable` 恢复为 `0x1`。

**但旧内核的退出原因不能归给这一行**：`core/server.go` 的 `startServer()` 在 `readFrame` 读到 EOF 时直接返回、
进程随之退出，所以应用一旦退出（正常 `ExitProcess` 与被强杀都一样）内核就自行退出，对照组实测 156~186ms 且不经任何
RPC。`stopCore()` 的实际作用是让助手 `kill()`+`wait()` 回收它记录的那个子进程，并在 `core.start` 之前确保
`7890` 已经释放——属于兜底，不是这条路径上唯一可行的停止手段。

**未决问题**：

- 助手托管下「旧内核还活着、但应用侧 `process` 为 `null` 且其 IPC 也未断」这一 A3 要覆盖的场景，本机**无法构造**，
  有两个相互独立的原因。其一，内核随 IPC 断开自行退出（`core/server.go` 读循环遇 EOF 即 return）。其二，Windows 侧的
  单实例逻辑在 C++ runner 里：`Win32Window::Create` 先走 `SendAppLinkToInstance`，`FindWindow` 命中既有窗口就把
  app link 交给它、`SW_RESTORE` + `SetForegroundWindow` 将其拉起，本进程随即以退出码 1 结束，Dart 侧不会启动
  （`main.dart` 中的 `singleInstanceLock` 只是 macOS 分支，易被误判为 Windows 无单实例）。dev 身份另有独立的
  服务名 / 命名管道 / 内核名，也无法命中同一个助手服务实例。因此该调用的独立效果仍只有代码级证据；路径本身已按上文复验通过。
- 上游的内存详情面板未吸收，第 10 节的读数口径保持不变。

---

## 16. 应用内「检查更新」指向本仓库

**文件**：`lib/common/constant.dart`（`47d964f0`，v1.19.1）、`lib/common/request.dart`、`lib/controller.dart`

**问题**：上游原版把 `repository` 常量硬编码为 `appshubcc/Bettbox`，应用内的「检查更新」与「去下载」拼出的链接
都取自该常量指向的仓库。衍生仓库若不修改，用户在本仓库的构建中点击检查更新，得到的是**官方版**的版本号与安装包：
Android 上因签名不同无法安装（或提示签名冲突），Windows 上安装器会指回官方包，本地改动被静默覆盖。

**改动**：`repository` 改为 `Catapult291/Bettbox-Mod`，取更新的两处都由这一个常量驱动：

- `Request.checkForUpdate()`：请求 `https://github.com/$repository/releases/latest`，以 `followRedirects: false`
  取得 302 的 `location` 头并解析出最新 tag，再与本地版本号比较，不解析页面 HTML。
- 更新弹窗的「去下载」：构建时注入了 `--dart-define=APP_ASSET_SUFFIX=<平台-架构-扩展名>` 时，直接拼接
  `https://github.com/$repository/releases/download/<tag>/Bettbox-<版本>-<assetSuffix>`；未注入（如本地调试构建）
  时退回 Release 列表页。CI 按矩阵注入该值，Windows 侧为 `windows-amd64-setup.exe`（见第 9 节）。

**未决问题**：

- `releases/latest` 只返回 GitHub 标记为 Latest 的正式版，**预发布（标签含 `pre`）不会被检出**，所以本仓库发布
  `-pre` 版时应用内不会提示更新，需手动前往 Release 页获取。要覆盖预发布需改走 `/releases` 列表或 API。
- 更新弹窗只比较版本号，不校验下载物的签名与来源；本仓库与上游版本号同为 `1.19.x` 递增，若上游先发布更高版本，
  用户在本仓库的构建中也不会收到提示。

## 17. 「更多」页入口与 Windows 安装包发布者链接指向本仓库

**文件**：`lib/views/about.dart`、`windows/packaging/exe/make_config.yaml`、`windows/packaging/exe/package_windows.dart`（v1.19.6）

**问题**：第 16 节只改了更新检查与「去下载」共用的 `repository` 常量，界面上另有两处仍是上游地址：

- 「更多」页的 `Github Releases` 磁贴硬编码 `https://github.com/appshubcc/Bettbox`，点开是官方版 Releases。
- Windows 安装包的 `publisher_url` 取自 `make_config.yaml` 的上游地址，安装界面与卸载项里的支持链接因此指向官方仓库。

**改动**：

- `lib/views/about.dart` 的该入口改为 `https://github.com/$repository/releases`，与更新检查共用同一常量，后续换源只需改一处。
- `make_config.yaml` 的 `publisher_url` 与 `package_windows.dart` 中的同名兜底值改为本仓库地址。

**验证**：`flutter analyze lib/views/about.dart` 无问题；CI run `36580355081` 产出 v1.19.6，
解包 `Bettbox-1.19.6-android-arm64-v8a.apk` 的 `lib/arm64-v8a/libapp.so` 后，`Catapult291/Bettbox-Mod` 存在、
`appshubcc/Bettbox` 已不再出现（`appshubcc/bett-rules` 仍在，那是 GeoIP 规则数据源，与本改动无关）。
Windows 安装包的 `publisher_url` 由 Inno Setup 压缩存储，新旧安装包内都搜不到 URL 明文，
因此这一项只有源码与 CI 输入层面的确认，未经安装包内的字符串复核。

## 18. 「关于」页去掉上游内容、名称改为 Bettbox-mod，发布者字段改为本仓库作者

**文件**：`lib/views/about.dart`、`lib/common/identity.dart`、`windows/packaging/exe/make_config.yaml`、
`windows/packaging/exe/package_windows.dart`、`windows/runner/Runner.rc`、`linux/packaging/deb/make_config.yaml`、
`linux/packaging/rpm/make_config.yaml`（v1.19.7）

**问题**：第 16/17 节只把链接换成自己的仓库，界面与安装包里仍是上游身份：

- 「关于」页保留上游宣传语（「Bettbox 基于强大灵活的 Mihomo…我们的愿景」）与上游「其他贡献者」头像墙，
  外加上游 Telegram 群 / 频道入口——衍生版留着这些，等于替官方版做宣传并把用户引向上游社群。
- 安装包版本信息里的 `CompanyName` 仍是 `appshub.cc`（Inno Setup 的 `VersionInfoCompany` 默认取 `AppPublisher`），
  应用本体 `Bettbox.exe` 的 `CompanyName` 仍是 `com.appshub`；Linux 包的 maintainer / packager 同样是上游。

**改动**：

- `lib/views/about.dart`：删掉简介文案与「其他贡献者」板块（连同只为它存在的 `Contributor` / `Avatar` 两个类），
  删掉 Telegram 群 / 频道一行；名称改用 `AppIdentity.brandName`；链接区新增上游 `Bettbox` 入口，与既有
  `FlClash` / `Mihomo` 同排（`_LinkGridRow` 由固定左右两格改为格数可变，故三格同排）。
- `lib/common/identity.dart`：新增 `AppIdentity.brandName = 'Bettbox-mod'`。**只影响「关于」页展示**：可执行文件名、
  数据目录（`%APPDATA%\com.appshub\Bettbox`）、助手服务名、计划任务名仍取 `productName`。
- 发布者字段改为 `Catapult291`：`make_config.yaml` 的 `publisher`、`package_windows.dart` 的同名兜底值、
  `Runner.rc` 的 `CompanyName`、Linux 两份 `make_config.yaml` 的 maintainer / packager。
- 死资源一并清掉：删掉 18 张贡献者头像（`assets/images/avatars/` 整目录）与 `pubspec.yaml` 里的同名资源目录，
  并从 7 份 `arb` 删除已无人引用的 `desc` / `otherContributors`，再用 `flutter pub run intl_utils:generate`
  重新生成 `lib/l10n/`（生成物 diff 只有这两个键，无其他格式漂移）。

**验证**：`flutter analyze lib test` 无问题、`flutter test` 85 项全过；本机
`flutter build windows --release --dart-define=APP_ENV=stable` 后，用 `GetFileVersionInfoW` 读回
`Bettbox.exe` 版本资源 `CompanyName = 'Catapult291'`（该次构建仍在升版前，`FileVersion` 为 `1.19.6+2026092903`）。
界面用 dev 身份调试版（`--debug --dart-define=APP_DEV=true`，窗口类与标题独立，可与已安装实例并存）实机渲染核对：
标题为 `Bettbox-mod`，简介与「其他贡献者」板块、Telegram 行均已消失，链接区两行分别为
`Github Releases | 检查更新`、`Bettbox | FlClash | Mihomo`，三格分隔线与右端图标正常。
清死资源后 `flutter pub run intl_utils:generate` 的生成物 diff 只含两个键的删除（`lib/l10n/` 共 −56 行），
再用 `flutter test` 复跑通过。CI run `36589541353` 四个 job 全绿，产出 v1.19.7 三件产物；取回后复核：

- Windows 安装包 `Bettbox-1.19.7-windows-amd64-setup.exe` 的版本资源 `CompanyName` = `Catapult291`（改前为 `appshub.cc`），
  即 Inno 的 `AppPublisher` 已随 `make_config.yaml` 生效（该 exe 的 `FileVersion` 为空是 Inno 默认行为，各版一致）。
- 解包 `Bettbox-1.19.7-android-arm64-v8a.apk` 的 `lib/arm64-v8a/libapp.so`：`Bettbox-mod` 出现 1 次，
  上游简介文案、「其他贡献者」、「Telegram Group」、`appshub_chat` / `appshub_channel` 均为 0 次；
  `appshubcc/Bettbox` 仍有 1 次，是「关于」页新增的上游入口；`Catapult291/Bettbox-Mod` 3 次。APK 内已无 avatar 资源。
- 三件产物体积均比 v1.19.6 略小（arm64 APK −53,642 B、universal APK −72,578 B、Windows 安装包 −41,142 B），与删掉 18 张头像一致。

**未决问题**：

- 「关于」页只有这一处显示名改了：窗口标题、托盘提示、可执行文件名、数据目录、助手服务名与计划任务名仍是
  `Bettbox` / `com.appshub.bettbox`（Android `applicationId` 与 Linux `APPLICATION_ID` 同理）。改动它们会让既装用户
  变成「另一个应用」（无法覆盖升级、配置目录分裂），需要单独一轮评估。
- `Runner.rc` 的 `LegalCopyright` 保留上游署名（「Copyright (C) 2025 com.appshub」），属 GPL 归属，不随发布者字段一起改。
- 覆盖安装后的界面与「应用列表里的发布者名」由用户在新安装包上复核；本轮只到「读安装包版本资源」这一层。

## 19. 去掉编辑页右上角的更新按钮（与卡片菜单「同步」重复）

**文件**：`lib/views/profiles/profiles.dart`、`lib/views/profiles/edit_profile.dart`、`arb/intl_*.arb`、`lib/l10n/*`

**问题**：第 4 节为了让排除在「全部同步」之外的配置也能手动更新，在编辑页右上角加了一个更新按钮
（带内联成功/失败提示）。配置卡片菜单里的「同步」本来就能单独更新该配置、且不看「跟随更新」开关，
两者功能重复——想更新一条配置并不需要先进编辑二级页。

**改动**：

- `EditProfileView` 删除 `updateFromUrl()` 与整套内联更新提示（`_showUpdateTip` / `_buildUpdateTip` /
  `_buildUpdateTipSlot`、1.6s 计时器及相关字段），编辑页列表间距回退为等距 24px 分隔。
- 编辑页 sheet 的 actions 只保留「生成 Age 密钥」按钮，同步按钮移除。
- 多语言删除随之无用的 `updateSuccess`、`updateFailed`（7 个 `arb` + 重新生成的 `lib/l10n/*`）。
- 「跟随更新」开关保留：它仍然决定该配置是否参与配置页右上角的「全部同步」，单条「同步」始终可用。

**验证**：`flutter analyze lib test` 无问题，`flutter test` 87 项通过（含本轮新增的 2 项剪贴板用例）。
编辑页 UI 未做实机点击核对（见第 20 节的验证条件）。

---

## 20. 剪贴板工具注入的 Ctrl+V 无效（EcoPaste 双击粘贴等）

**文件**：`windows/runner/flutter_window.cpp`、`windows/runner/flutter_window.h`、`windows/runner/main.cpp`、
`test/plugins/clipboard_ext_test.dart`

**问题**：EcoPaste 一类剪贴板工具双击条目后自动粘贴（用 `SendInput` 注入 Ctrl+V）到本应用输入框
毫无反应；真实键盘的 Ctrl+V 一直正常。

**排查（本机实测）**：

- 向本应用注入普通字符与方向键：都生效（字符落进输入框、光标移动）；注入 Ctrl+A / Ctrl+C / Ctrl+V：
  全部无效。同一段注入代码对记事本（Ctrl+A + Ctrl+C 读回剪贴板）有效，说明注入与焦点设置没有问题，
  问题在 Flutter 侧。上一轮按「管理员模式 + UIPI 拦截 `WM_PASTE`」判断，方向不对：本应用以普通
  完整性运行，注入走的是 `SendInput`，与窗口消息过滤无关。
- 在运行器（消息循环出口、视图窗口过程）与 Dart（`HardwareKeyboard.addHandler`、`clipboard_ext`
  通道）两侧加临时日志后复现，得到两种丢失路径：
  - **输入法空闲**：注入的 Ctrl+V 以 `WM_KEYDOWN vk=0x11`（Ctrl）/`vk=0x56`（V）正常入队，但框架只
    看到 `controlLeft` 的按下事件，紧接着引擎为它合成了 control 的抬起，随后 V 的按下带
    `ctrl=false` —— 看起来是「没有 Ctrl 的 V」，快捷键匹配不上，粘贴动作根本不触发。
  - **输入法正在组字**：更早一步就没了，连消息循环取到的按下都已被改写为 `VK_PROCESSKEY`（0xE5），
    引擎把这类事件当「输入法已消费」直接丢弃。
- 两种情形下框架都只看到「没有 Ctrl 的 V」。

**改动**：

- 消息循环（`windows/runner/main.cpp`）在 `TranslateMessage` **之前**调用新增的
  `FlutterWindow::HandlePreTranslateMessage()`：自行跟踪 Ctrl（左右都算）的按下状态，遇到「Ctrl 按下
  时的 V 键」就调用既有的剪贴板转发桥 `NotifyPaste()`，并吞掉这对按键（含随后的 V 抬起）。长按重复
  只吞不重复粘贴；`Ctrl+Shift+V`、`Ctrl+Alt+V`、`Win+Ctrl+V` 与失去焦点时都会重置状态、不拦截。
- 这样真实键盘与注入输入走同一条路：都在输入法与引擎之前被截获，交给 Dart 侧的
  `lib/plugins/clipboard_ext.dart` —— 先问已注册的处理器（编辑器页 `lib/pages/editor.dart` 的原生粘贴
  处理优先），否则派发 `PasteTextIntent`（与 Flutter 默认 Ctrl+V 同一意图，写入当前聚焦输入框）。
- 保留上一轮加入的 `ChangeWindowMessageFilterEx(hwnd, WM_PASTE, MSGFLT_ALLOW)`：它不是本次问题的
  成因，但对以管理员身份运行时仍靠 `WM_PASTE` 投递的粘贴源（剪贴板历史等）是有效放行。

**验证**：

- Dart 侧：`test/plugins/clipboard_ext_test.dart`（原生侧投递 `paste` → 剪贴板文本落进聚焦输入框；
  无聚焦输入框时不抛异常）。
- 原生侧（`--dart-define=APP_DEV=true` 的 Release 版 + 上述临时日志，同机对照）：
  - 输入法空闲时注入 Ctrl+V：消息循环看到 `vk=0x11`/`vk=0x56`，日志出现 `BRIDGE paste invoked`，转发桥
    拿到焦点上下文并派发粘贴意图；V 及其抬起都没有再进入 Flutter（框架侧无 V 事件，不会重复粘贴）。
  - 把同样的注入打到未含本改动的旧构建：框架侧只收到 `controlLeft` 的按下与合成抬起，没有任何粘贴
    动作 —— 与上面的机制一致。
- **用户实测确认（2026-10-02，v1.19.8）**：用户反馈剪贴板工具注入的粘贴在本应用输入框已恢复正常，
  原列为待办的「EcoPaste 双击真实流程」由用户实测完成，本条不再挂「未验证」。真实键盘 Ctrl+V 与注入走同一条
  拦截路径，未收到异常反馈；本机仍产不出硬件按键，如需可单独复验。
- **已知限制**：输入法正在组字时，注入的 Ctrl+V 会被输入法提前消费（消息循环拿到的是
  `VK_PROCESSKEY`），此时应用侧拿不到这对按键，任何应用内改法都无效；先回车或 Esc 结束组字再操作即可。

**构建备注**（本轮本机环境）：`flutter pub get` → `python tools/windows-build-junctions.py`（未入库，
`.gitignore` 含 `/tools/`）→ `flutter build windows --release`；实测另出了
`--dart-define=APP_DEV=true` 的 dev 身份版以便与在用实例并存（dev 版窗口标题不同，否则会被
`Win32Window::SendAppLinkToInstance` 当成已运行实例而直接退出）。

---

## 21. 配置编辑页新增「代理更新」开关（订阅更新可选直连）

**文件**：`lib/models/profile.dart`、`lib/models/generated/profile.freezed.dart`、
`lib/models/generated/profile.g.dart`、`lib/common/request.dart`、`lib/views/profiles/edit_profile.dart`、
`arb/intl_*.arb`、`lib/l10n/*`　**测试**：`test/models/profile_proxy_update_test.dart`、
`test/views/profiles/edit_profile_proxy_switch_test.dart`、`test/common/request_proxy_switch_test.dart`

**问题**：订阅配置的更新请求一律经本机内核的 mixed-port 出站
（`BettboxHttpOverrides.handleFindProxy`）。订阅域名被规则判成走代理、或代理链路本身不通时，
直连本可成功的更新会失败，且用户没有绕过的入口。

**改动**：

- `Profile` 新增 `proxyUpdate`（JSON 键 `proxy-update`，缺省 `true`，老配置行为不变）。
- `request` 新增 `_directDio`（`findProxy` 固定返回 `DIRECT`），`getFileResponseForUrl` /
  `getTextResponseForUrl` 增加 `proxy` 参数（默认 `true`，其他调用点行为不变）；
  `Profile.update()` 按 `proxyUpdate` 选择走内核代理还是直连，于是手动「同步」、
  配置页「全部同步」与后台自动更新走同一条路径、统一生效。选直连时显式 `DIRECT`，
  连系统代理设置一并绕过。
- 编辑页在 Age 私钥与「自动更新」之间加入「代理更新」开关（7 个 `arb` + 重新生成的 `lib/l10n/*`）。

**验证**：

- `test/models/profile_proxy_update_test.dart`：JSON 往返键名为 `proxy-update`、老配置缺该字段默认
  开启、`copyWith` 切换开关不影响其他字段；整份 `Config` 序列化后开关仍在（设置落盘的正是这条链）。
- `test/views/profiles/edit_profile_proxy_switch_test.dart`：渲染编辑页，「代理更新」开关初值取自
  `profile.proxyUpdate`；点它只翻转该开关，「自动更新」开关保持不变（确认两个开关各自接线）。
  测试里用 `path_provider_platform_interface` 的假实现顶掉 `AppPath` 构造时取的目录
  （该包因此进了 `dev_dependencies`）。
- `test/common/request_proxy_switch_test.dart`：用一个假的本机 mixed-port（本机 HTTP 服务）做 A/B ——
  同一个 URL，`proxy=true` 时请求真的递到该端口，`proxy=false` 时不再经过它、改为直连目标。
  这两条用例要真发本机请求，所以显式把 flutter_test 默认的 `HttpOverrides`（一律回 400）置空。
- **桌面构建实机核对**（`flutter build windows --debug --dart-define=APP_DEV=true`，与在用实例并存）：
  添加配置 → 从 URL 导入，表单里「代理更新」位于 Age 私钥与「自动更新」之间、默认打开；订阅
  （本机起了一个临时 HTTP 订阅服务）拉取成功；保存后重开同一配置的编辑页，开关仍是保存时的状态；
  勾掉再保存，界面回到列表，卡片正常。**未验证**：磁盘上 `proxy-update` 的最终落盘没有直接观察到 ——
  prefs 只在应用自身的退出路径（`handleExit`）写，而测试实例是关窗后留在托盘、随后被我直接结束的；
  其序列化链路由上面那条 `Config` 往返用例覆盖。
- `flutter analyze lib test` 无问题；`flutter test` 95 项全通过。
- Release 便携版已放在工作区根目录 `Bettbox-1.19.7-windows-x64-proxyupdate/`（`data/app.so` 与上一版
  不同，内含新代码）。

**发布（v1.19.8）**：第 19、20、21 节随 v1.19.8 一并发布，CI run `37023111975` 四个 job（android arm64 /
android universal / windows amd64 / release）全绿，Release 附件三件：`Bettbox-1.19.8-android-arm64-v8a.apk`、
`Bettbox-1.19.8-android-universal.apk`、`Bettbox-1.19.8-windows-amd64-setup.exe`。取回产物复核：

- Windows 安装包版本资源 `ProductVersion = 1.19.8`、`CompanyName = Catapult291`（Inno 包的 `FileVersion`
  为空，各版一致）。
- arm64 APK 的 `lib/arm64-v8a/libapp.so`：`proxy-update` 1 次、`Update via Proxy` 1 次，「代理更新」
  （UTF-16LE，AOT 快照里的中文按此编码）1 次；已删除的 `updateSuccess` / `updateFailed` 键 0 次
  —— 第 19、21 节的改动确已进入发布产物。
- 本机 `flutter build windows --release` 的产出复制到工作区根 `Bettbox-1.19.8-windows-x64/`，
  `Bettbox.exe` 版本资源 `FileVersion = 1.19.8+2026100201`，`data/app.so` 与上一版 `...-proxyupdate` 不同。
- 第 20 节的剪贴板改动在运行器 C++ 层，APK 侧不适用；其真实流程已由用户实测确认生效（见第 20 节）。

## 22. 配置改写管道改为 Rust 实现（仅 Windows，异常自动回退）

**文件**：`rust/`（cargo workspace 与 `bettbox-config` crate：`rule.rs`、`dns_override.rs`、`provider.rs`、
`group_switch.rs`、`patch_config.rs`、`mini_regex.rs`、`ffi.rs`、`include/bettbox_config.h`）、
`ffigen.bettbox_config.yaml`、`lib/rust/bettbox_config.dart`、`lib/rust/generated/bettbox_config_ffi.dart`、
`lib/common/config_patch.dart`、`lib/common/config_patch_input.dart`、`lib/common/group_switch.dart`、
`lib/common/common.dart`、`lib/clash/core.dart`、`lib/state.dart`、`fixtures/`、`setup.dart`、
`windows/CMakeLists.txt`、`.github/workflows/rust.yml`、`.github/workflows/build.yaml`
　**测试**：`test/rust/*`、`test/common/group_switch_test.dart`、
`test/common/patch_config_reference.dart`、`test/common/patch_config_reference_test.dart`、
`test/common/config_patch_input_test.dart`

**问题**：`GlobalState.patchRawConfig` 原先是约 440 行的内联配置手术 —— 在无类型的
`Map<String, dynamic>` 上读字段、改分组、拼规则、写运行配置。没有类型约束、没有可单测的入口，
漏掉任何一个 `config.xxx` 读取都会静默产出错误配置，而这段代码每次启动、每次改配置都要跑。

**改动**：

- 新增 `rust/` cargo workspace 与 `bettbox-config` crate，整条管道收成一个入口
  `bb_patch_config(input_json) -> config_json`。宿主职责（读 profile、跑 JS 覆写脚本、解析
  `ClashConfig`、取应用数据目录）仍留在 Dart，Rust 只对配置 map 做手术。
- 绑定用 **ffigen + 窄 C ABI**（字符串进、JSON 出；Rust 分配，Dart 用 `bb_string_free` 释放），
  不引入 FRB 的代码生成与 cargokit 链路。共 9 个导出，另有 `bb_node_filter_match` 供外部查询
  某个正则是否落在支持子集内。
- 先抽 Dart 参照实现再移植，保留双路：`lib/common/config_patch.dart`（`applyConfigPatch`，与 Rust
  逐行对应的纯函数镜像）、`lib/common/config_patch_input.dart`（两条路径唯一的输入装配）。
  `patchRawConfig` 从 430 行内联缩到 28 行装配 + 分发。
- `USE_RUST_CONFIG_PIPELINE` 是编译期开关，**默认开启**；动态库缺失（Android、未打包构建）或
  Rust 返回失败时自动回退 Dart 路径，只在使用中打印一行回退原因。关闭方式：
  `--dart-define=USE_RUST_CONFIG_PIPELINE=false`。
- 手写最小匹配器 `mini_regex.rs` 替换 `regex` crate：只判定「是否匹配」，支持子集之外的写法一律
  判定为不支持并让整条配置回退 Dart（绝不猜成字面量），发布版 dll 由 1 991 680 字节降到 457 216 字节。
- 构建接入：`setup.dart` 新增 `buildConfigLib`（`cargo build --release` → `libclash/windows/`）与
  只产出该库的 `--out config`；`windows/CMakeLists.txt` 用 `EXISTS` 守卫把它装进 bundle，再由 Inno
  脚本整目录打包。

**验证**：

- Rust：`cargo fmt --all --check`、`clippy --all-targets -- -D warnings`、`cargo test --workspace` 全绿
  （48 单测 + 3 fixture + 2 规则 = 53）。
- Dart 侧三层校验：Dart 镜像 ≡ Rust 入口；**Dart 镜像 + 输入装配 ≡ 改造前的生产实现**（参照实现由
  `git show HEAD:lib/state.dart` 机械还原，反向还原后与原文逐字符比对一致）；全量 `flutter test`
  138/138 无退化。另有最小匹配器与 Dart `RegExp` 的逐例差分（33 个支持模式 × 41 段文本）。
- 真机验证（flag 开启的整包铺到实例目录）：`tasklist /m` 显示 `bettbox_config.dll` 已加载进
  `Bettbox.exe`、stdout 无回退日志、运行配置 `config.yaml` 被正常重写；**用户在自己的桌面会话双击
  启动后代理可用**。
- 打包链路（Windows）：不加任何 `dart-define` 的构建即走 Rust —— 本机 AOT 快照里
  `bettbox_config.dll` 标记串 1 处，显式传 `USE_RUST_CONFIG_PIPELINE=false` 时 0 处
  （标记随开关变化，不是恒定存在）。
- 补一个发布链路的缺口：原先 CI 只跑 `--out core-only` 与 `--out helper`，两者都在 `buildConfigLib`
  之前返回，即 CI 产物不会带上该 dll（开关默认为开时表现为静默回退 Dart）。`.github/workflows/build.yaml`
  已补 `--out config` 步骤，并在打包前断言 bundle 里的 dll 与 cargo 产物逐字节一致、
  `data/app.so` 里存在标记串。
- **CI 产物复核**（run `37104309866`，手动触发、不创建 Release）：三个 job 全绿；Windows job 的
  `Verify Rust config pipeline` 输出 `dll matches the cargo artifact; app.so marker count = 1`；
  ISCC 编译日志出现 `Compressing: ...\runner\Release\bettbox_config.dll`，即该 dll 确实被装进安装包。
  安装包版本资源 `ProductVersion = 1.19.9`、`CompanyName = Catapult291`（Inno 包的 `FileVersion`
  各版均为空）。arm64 APK 的 `lib/arm64-v8a/libapp.so` 含回退日志串 1 处（配置管道改动已进包）；
  该包里 `bettbox_config.dll` 计数为 0 属预期 —— 平台分支在 Android 目标上被折叠，且 Android 不带该动态库。
- **Android 真机冒烟（2026-10-03，PLK110 / Android 16 / arm64，装的是 Release 里的 arm64 包）**：应用以
  VPN 身份运行、`tun0` 就位、内核在应用进程内（首页内存卡片显示内核 13.6 MB）；被改写后的运行配置里
  `127.0.0.1:7890`（mixed-port）与 DNS 端口都在监听，活跃连接与流量统计正常。从设备侧经
  `127.0.0.1:7890` 请求 `cp.cloudflare.com` 得到 `loc=HK`（`160.236.110.186`，归属查得
  `country: Hong Kong` / ASN 202355），而同一域名直连为 `loc=CN` —— 即配置改写 → 规则链 → 代理出口
  端到端可用；应用首页自身的出口检测显示同一地址。全程无应用崩溃记录（`crash` 缓冲区里的 FATAL
  均属其它应用）。

**已知残余差异**（有界，均已写进代码注释）：

- ~~`applyHostsToProxies` 在 hosts 条目多且 specificity 相同时排序可能与 Dart 不同~~（已闭环，
  stage-log §150）：Dart 镜像已随 §93 删除，无对拍对象；平局次序改由 Rust 侧显式定义
  （specificity 降序、同分按键字典序）并以单测钉住——serde_json 解析即丢文档序，上游的
  「短列表文档序 / 长列表快排」两种行为在本侧均不可复现，也不再是目标。
- ~~`nodeExcludeFilter` 的正则只覆盖一个子集（字面量、`.`、`\d` `\w` `\s` 系列、字符类、分组、选择、
  `* + ?`、锚点）；用到 `\d{2}`、`(?i)`、反向引用等写法时，该条配置整条回退 Dart —— 行为正确，
  只是这条配置不走 Rust~~（已闭环，stage-log §152 / §83）：手写 `mini_regex` 已整体删除，正则改由
  vendored QuickJS 的 `libregexp` 实现（全 ECMAScript 语法——`{n,m}`、反向引用、`\b`、前瞻/后行、
  命名组等旧「子集外」写法直接可用，`patch_config` 单测与 50 模式 × 53 文本差分钉住）；语法错误
  与 Dart `RegExp` 一样跳过节点过滤（两端都拒绝，未发现有效性分歧），且 §93 删两段式后整条
  「回退 Dart」路径已不存在——现失败策略是报错并保留上一份可用配置。`(?i)` 两端均不支持（ES 本就
  没有该写法），不再是单边回退。
- provider 对畸形输入的容错比 Dart 宽松（缺必需字段的 provider 跳过而非抛错）。

**覆写脚本引擎也已 Rust 化（同属本节范围，仅 Windows；随 v1.19.10 发布）**：新增 crate `rust/bettbox-script`，用仓库里那份
vendored QuickJS 自编（与 Android qjs 同一份引擎），暴露 `bb_eval_script(script, config_json, options_json)`，
契约与 `lib/common/js_runtime_manager.dart` 逐项对齐（console 垫片、`main(config)` 调用、customOptions 合并、
30 s / 256 MB 上界、失败重试一次、返回值非对象时保留原配置）。Dart 侧由 `lib/rust/bettbox_script.dart` 接线，
`--dart-define=USE_RUST_SCRIPT_ENGINE=false` 可关；动态库缺失或 ABI 级失败时回退 qjs，脚本自身出错仍抛与
qjs 同样形状（含异常栈与行号）的 `JS Script Error: …`。
**覆盖范围**：三处会跑用户脚本的地方都优先走 Rust —— 配置改写的 `GlobalState.handleEvaluate`、脚本页「加规则」
取最终分组的 `_buildRuleSnippet`、脚本页读 options/icons 的 `extractScriptOptions`（第二个 C ABI 入口
`bb_extract_script_options`，程序形状不同：跑脚本正文后读全局 `ruleOptionsEnable` / `serviceConfigs`，不调用
`main`）。入口在 `JavaScriptRuntimeManager` 上收敛为 `evaluateScriptPreferRust` / `extractScriptOptions`；
`evaluateScript` / `extractOptionsViaQjs` 退化为纯 qjs 实现，只用作回退路径与差分测试的参照。
逐字段差分见 `test/rust/script_engine_diff_test.dart`（真实脚本 × 真实配置、customOptions、非对象返回、UTF-8、
异常栈与语法错误行号、extract 的选项与图标，全部与 qjs 输出对拍）。
**注意这一片没有消掉整份配置的 JSON 往返**：脚本结果仍以 JSON 回到 Dart，`patchRawConfig` 再把整份配置
编码给 `bb_patch_config`；比起 qjs 路径，变的是求值不再经 `flutter_qjs` 的引擎与模板拼接。

**未决**：Windows 原生能力（`lib/common/system.dart` 的 Windows 段、`plugins/proxy`）尚未并入；内核 IPC
客户端本轮明确不动；整份配置仍有一次 JSON encode/decode 往返（脚本引擎这轮未消除）；Android 仍走 Dart
镜像路径（与改造前行为一致，参照比对覆盖）。

**差分套件进了 CI（Windows job）**：`.github/workflows/build.yaml` 在 `flutter build windows` 之后新增一步，
用该次构建产出的 `flutter_qjs_plugin.dll` 充当 qjs 参考实现——`flutter test` 下 flutter_qjs 只从
`test/build/Debug/ffiquickjs.dll` 找引擎（`plugins/flutter_qjs/lib/src/ffi.dart` 按 `FLUTTER_TEST` 分支），
而它链了 `flutter_windows.dll`，所以把 runner 目录一并放进 PATH——随后 `flutter test test/rust` 跑整套
Rust vs Dart/qjs 差分。缺参考 dll、缺 fixtures 或缺任一 Rust 产物都会直接失败，不会静默 skip。
手动触发 run `37120165665` 已验证：三个 build job 全绿，Windows job 该步日志为 `36 tests passed`。

**真机验收（2026-10-03）**：在隔离的 dev 身份数据目录（`--dart-define=APP_DEV=true`，Debug 配置的包）里跑真实
覆写——profile 用 `fixtures/config/profile-a.json`、脚本用 `fixtures/scripts/dns.js`。应用自己写出的运行配置
`config.yaml` 里出现脚本独有的痕迹：`dns.listen: 127.0.0.1:1053`（原 profile 没有这个键）、新增 `final` 分组、
末条规则 `MATCH,final`（原为 `MATCH,fixture-a`），且 `bettbox_script.dll` 从 Bettbox.exe 同目录被加载进进程
（该 dll 只在 Rust 脚本路径上懒加载，故可据此排除 qjs 回退）。

**发布（v1.19.9）**：第 22 节随 v1.19.9 发布，CI run `37110314474` 四个 job（android arm64 /
android universal / windows amd64 / release）全绿，Release 附件三件：
`Bettbox-1.19.9-android-arm64-v8a.apk`（50,720,488 B）、
`Bettbox-1.19.9-android-universal.apk`（120,458,870 B）、
`Bettbox-1.19.9-windows-amd64-setup.exe`（39,605,518 B，sha256 `efb6af57…`）。本次运行的 Windows job
同样输出 `dll matches the cargo artifact; app.so marker count = 1`，Inno 编译日志也出现
`Compressing: ...\runner\Release\bettbox_config.dll`。

发布前先用同一 tag 之前的手动触发（run `37104309866`，不创建 Release）验证过 CI 链路，并请用户实机确认
那份产物（39,603,566 B，sha256 `92de919e…`）能正常启动、代理可用 —— 通过后才打 tag。两次构建的安装包
相差 1 952 字节：Go 内核每次重建的产物不可复现（md5 会变），helper 又按内核 hash 重编，与配置管道无关。

## 23. helper 鉴权 key 不再明文落服务注册表，命名管道 ACL 收紧到当前用户

**文件**：`services/helper/src/rpc.rs`、`services/helper/src/ipc.rs`、`lib/common/helper_auth.dart`、
`lib/common/path.dart`、`lib/common/system.dart`

**问题**：助手服务的鉴权 key 由应用经 `reg add ...\Services\<name> /v Environment
/d "HELPER_AUTH_KEY=<明文>"` 下发。实测该服务键的 ACL 对 `BUILTIN\Users` 是 `ReadKey`——**本机任何用户
都能读到 key**，随后即可通过命名管道驱动以 SYSTEM 身份运行的 helper（启停内核、改内核进程优先级）。
同一条命令串还把 key 带进了 `ShellExecuteW(runas)` 的命令行。此外管道的 SDDL 是
`(A;;GRGW;;;SY)(A;;GRGW;;;BA)(A;;GRGW;;;AU)(A;;GRGW;;;IU)`，本机任意已认证/交互用户都能连接。

**改动**：

- key 改为文件下发：应用把 key 明文写进数据目录的 `helper_auth_service.key`（该目录 ACL 为
  「当前用户 + SYSTEM + Administrators」，新建文件继承 `SYSTEM:(I)(F)`），服务 `Environment` 里
  只留 `HELPER_AUTH_KEY_FILE=<路径>`；helper 启动时读该文件，读不到再退回 `HELPER_AUTH_KEY`
  （兼容旧配置）。命令行不再出现密钥。
- 管道 SDDL 收紧为「SYSTEM + Administrators + 应用当前用户 SID」。helper 以 SYSTEM 跑在 Session 0、
  拿不到调用方登录会话，故 SID 由应用取（`%SystemRoot%\System32\whoami.exe /user`，不能用 PATH 里的
  `whoami`——MSYS coreutils 的同名程序会遮蔽它且不认 `/user`）并经 `HELPER_ALLOWED_SID` 下发；
  helper 侧严格校验 SID 形状（非法 SID 会让 SDDL 转换失败、管道建不起来），缺失或非法时退回旧 ACL。
- 一次性迁移：helper 健康时 `_registerService` 也会查一次服务 `Environment` 是否还留着
  `HELPER_AUTH_KEY=`（`HELPER_AUTH_KEY_FILE=` 不会误判），命中就重装服务，需要一次管理员权限。
- 三层兜底，避免把已装好的机器弄坏：文件下发后 helper 仍不健康 → 自动退回旧的明文 env 下发
  （这同时覆盖了「只换了 app、没换 helper 二进制」的升级顺序）；UAC 被拒 → 保持原有可用状态
  （`_registerService` 返回此前的健康状态，不再把可用配置判为失败）。
- 应用侧不再从注册表读回 key（`HelperAuthManager` 删除该分支），自身仍用 DPAPI 文件保存。
- 取舍：key 文件与管道 ACL 都只放行「安装/使用该应用的那个用户」，多用户机器上不同用户会互相重装
  服务；这是「只限当前用户与 SYSTEM」的必然结果，已知并接受。

**验证**：

- Rust：新增 4 个单测（SID 校验正/反例、SDDL 组装与兜底、key 文件读取与 env 兜底）全绿；
  `cargo build --release --features windows-service` 通过；`dart analyze` 全项目无告警。
- 控制台模式 helper + 真实 HMAC 客户端，9/9 PASS：管道 DACL 实测
  `D:P(A;;0x12019f;;;SY)(A;;0x12019f;;;BA)(A;;0x12019f;;;S-1-5-21-…-1001)`（无 `AU`/`IU`）、
  认证明文 key 文件（含首尾空白裁剪）、`HELPER_ALLOWED_SID` 为外来 SID 时本用户连读 DACL 都被拒、
  无 SID 时退回旧 ACL、文件缺失时退回 env、无 key 或错签名一律 `UNAUTHORIZED`。
- `REG_MULTI_SZ` 四段往返实测：4 条独立字符串、路径与 `\\.\pipe\Bettbox.Helper` 反斜杠完好。

**真机验收（2026-10-05）**：现网 `Bettbox.exe`/`BettboxCore.exe`/`BettboxHelperService.exe` 正在运行，
未在现网服务上做迁移。改用**独立临时服务**（`BettboxHelperE2E` + 独立管道名）在真实 SCM / LocalSystem
下验证，5/5 PASS：管道 DACL 由真实服务宿主创建且只含 `SY + BA + 本用户`；普通权限（Medium IL）
客户端可连接并鉴权成功，`helper.ping` 返回的 TOKEN 等于已安装内核的 SHA256；`helper.logs` 显示
`Auth key initialized` 且无 `Failed to read auth key file`——即 SYSTEM 身份的服务进程确实读到了用户
目录下的 key 文件。验证后已停用并删除该临时服务、清除测试 key 文件，现网服务配置实测未变。

**发布**：随 v1.19.11 发布（2026-10-05，CI run `37301802233` 四个 job 全绿，Release 附件三件）。
真机升级迁移已在现网实例上验证：注册表明文 key 消失、key 改由用户目录文件下发给 helper、
管道 DACL 变为「SYSTEM + Administrators + 当前用户」、helper 鉴权与内核启停均可用，
端到端经代理请求返回 204。

## 24. Rust FFI 边界加固：panic 兜底、JSON 输入上限、工具链锁定

**文件**：`rust/bettbox-native/src/ffi.rs`、`rust/bettbox-native/src/script_ffi.rs`、`rust-toolchain.toml`（新增）
（当时这两个 FFI 模块还在各自的 crate `bettbox-config` / `bettbox-script` 里；随后已在第 26 节合并。）

**问题**：

- Rust 1.81 起，`extern "C"` 函数内发生 unwind（panic）会直接 abort，表现为整个应用闪退；
  两个 crate 的全部导出入口此前都没有 `catch_unwind`。
- Rust 侧对 JSON 输入没有大小上限，异常订阅可以把内存撑爆（QuickJS 侧已有 256 MB 上限）。
- CI 使用 `dtolnay/rust-toolchain@stable`，工具链随时间漂移，同一提交在不同时间构建出不同产物。

**改动**：

- 每个 `extern "C"` 导出入口包一层 `catch_panic`：panic 时返回兜底值（NULL / `-1` / 无操作），
  交给既有回退或报错逻辑处理，不再 abort 整个进程。
- 新增 `MAX_JSON_INPUT_BYTES`（64 MiB）：所有 JSON 字符串入参超限即视为 ABI 级失败返回 NULL，
  由 Dart 侧回退。
- 新增 `rust-toolchain.toml`：锁定 `1.98.0`，并列出 `rustfmt`、`clippy` 与四个 Android target，
  rustup 依据该文件自动安装时会一次装齐，CI 与本地无需再单独 `rustup component add` / `rustup target add`。

**验证**：

- `cargo fmt --all --check` 干净；`cargo clippy --all-targets -- -D warnings` 无告警；
  `cargo test --workspace` 全绿（含新增 `catch_panic_returns_fallback`、`oversized_json_input_is_rejected`、
  `oversized_config_input_returns_null`）。
- `cargo build --workspace --release` 两份 cdylib 正常链接。
- Dart↔Rust 差分套件 `flutter test test/rust` 36 项全过（加载新构建的 release dll）。

---

## 25. 进程优先级不再依赖 wmic（Windows）

**文件**：`lib/common/system.dart`（`System.setProcessPriority`）

**问题**：设置进程优先级时，若目标是应用自身进程之外的场景，会走
`Process.run('wmic', [... 'call', 'setpriority', ...])`。新版 Windows 11 默认不再自带 wmic，
该分支在这些机器上只会失败；而内核进程的优先级本来就由 helper 的 `process.set_priority`
（Toolhelp 快照 + `SetPriorityClass`）负责，Dart 侧另有一条调 `SetPriorityClass` 的 FFI 处理自身进程。

**改动**：删除 wmic 分支。本进程继续走 FFI `windows.setCurrentProcessPriority`（`SetPriorityClass` +
内存优先级），失败改为记日志、不再抛异常；传入的进程名不是主 exe 时记日志后返回
（`controller.dart` 只对主 exe 调用它，内核进程始终走 helper）。

**验证**：`flutter analyze lib test` 无问题；`flutter test` 151 项全过。

---

## 26. Rust 侧两个 crate 合并为一个 cdylib（`bettbox_native`）

**文件**：`rust/Cargo.toml`、`rust/bettbox-native/**`（新增，取代 `rust/bettbox-config/` 与
`rust/bettbox-script/`）、`setup.dart`、`windows/CMakeLists.txt`、`lib/rust/bettbox_config.dart`、
`lib/rust/bettbox_script.dart`、`ffigen.bettbox_config.yaml`、`ffigen.bettbox_script.yaml`、
`lib/rust/generated/*.dart`、`.github/workflows/build.yaml`

**动机**：配置改写管道与覆写脚本引擎各自出一个 cdylib，包里因此有两份动态库、两处打包接线，
而 Rust 迁移路线（`.grok/Rust 迁移与 Windows 推进路线.md` §1.3）本就要求合并，为后续用 QuickJS
自带的 libregexp 替换手写 `mini_regex` 铺路。

**改动**：

- 新建 `rust/bettbox-native`，`[lib] name = "bettbox_native"`、`crate-type = ["cdylib", "rlib"]`；
  沿用 `bettbox-script` 的 `build.rs`（编译仓库内 vendored QuickJS）与其 `c/quickjs_shim.c`；
  依赖取两者并集（`md5` / `serde` / `serde_json`，build-dep `cc`）。
- 两个头文件 `include/bettbox_config.h`、`include/bettbox_script.h` 原样保留，ffigen 各生成一份绑定：
  两块 ABI 仍然独立，只是加载同一个库。
- **`bb_string_free` 两个 crate 都导出，合并后必须只留一份**：定义保留在 `ffi.rs`，脚本那半
  （`script_ffi.rs`）不再定义；两边共用新增的 `ffi_support.rs`（`catch_panic` / `borrow_str` /
  `into_c_string` / `parse_json_limited` / 64 MiB 输入上限）。
- 接线改名：`setup.dart` 的 `buildRustLibs` 拷贝 `bettbox_native.dll`；`windows/CMakeLists.txt`
  只保留一个 install；两个 Dart 加载器的 `_libraryFileName`；两个 ffigen 配置的头文件路径；
  CI 的构建步骤（`Build Rust native lib`）、断言步骤（`Verify Rust native lib`，含 app.so 内的
  `bettbox_native.dll` 标记）与差分套件前置检查。

**验证**：

- `cargo fmt --check` 干净；`cargo clippy --all-targets -- -D warnings` 无告警；
  `cargo test --workspace` 全过（56 单元 + 3 fixtures + 2 rules + 17 script_engine）。
- `cargo build --release` 产出单个 `bettbox_native.dll`（1,129,984 B）；`objdump -p` 导出表恰为
  11 个 `bb_*` 符号，`bb_string_free` 只有一份。
- `dart run ffigen` 重新生成两套绑定，diff 仅各 1 行源码路径注释（C 签名未变）。
- `dart setup.dart windows --arch amd64 --out config` 把库产出到 `libclash/windows/bettbox_native.dll`。
- Dart 侧：`flutter analyze lib test` 无问题；`flutter test test/rust` 36 项全过（加载新库，含
  「公共入口确实走 Rust」这类断言，缺库不会静默通过）；`flutter test` 151 项全过。

**未做**：libregexp 替换 `mini_regex`（路线稿 §1.3 的另一半，属有意改变行为，须先扩充 fixtures）；
Windows 安装包级验证（CMake install + CI 断言）未在本机执行，留待一次 CI run 或完整本地打包。

---

## 27. 节点过滤正则改用 QuickJS 的 libregexp（删除手写 mini_regex）

**文件**：`rust/bettbox-native/src/regex_matcher.rs`（新增，取代 `mini_regex.rs`）、
`rust/bettbox-native/c/quickjs_shim.c`、`rust/bettbox-native/src/patch_config.rs`、
`rust/bettbox-native/src/ffi.rs`、`test/rust/regex_matcher_diff_test.dart`（取代 `mini_regex_diff_test.dart`）

**动机**：`nodeExcludeFilter` 原先由手写的最小正则子集实现，遇到 `{n}`、反向引用、`\b`、
前瞻等写法只能整条回退 Dart——是配置管道最大的回退来源。仓库已内嵌 QuickJS，其 `libregexp`
就是完整的 ECMAScript 实现，直接复用即可。

**改动**：

- 删除 `mini_regex.rs`；新增 `regex_matcher.rs`（`RegexMatcher::compile` / `is_match`），
  复用 vendored QuickJS 的 `lre_compile` / `lre_exec`。
- libregexp 的内存分配与栈检查钩子（`lre_realloc` / `lre_check_stack_overflow`）在本仓库
  （`quickjs.c`）都绑定到 `JSContext`，`opaque` 因此必须是真实 context。由 `c/quickjs_shim.c`
  新增的 `bbq_regex_compile` / `bbq_regex_is_match` / `bbq_regex_free` 句柄 API 封装：每个句柄
  自持一套 runtime/context，跨线程安全；所有 QuickJS 交互仍留在 C 侧（与 `bbq_eval_program` 一致）。
- 编码对齐 Dart `RegExp(pattern)`（非 unicode）：模式编成 CESU-8 并补 NUL 结尾
  （`lre_compile` 解析完会读模式末尾之后一个字节）；被匹配文本按 UTF-16 码元传入。
- `patch_config`：模式语法错误时**跳过节点过滤**（与 Dart 侧
  `try { RegExp(...) } catch (_) {}` 一致），不再让整条管道失败；`bb_node_filter_match`
  仍对语法错误返回 -1。

**验证**：

- `cargo test`：54 单元（含 `regex_matcher` 新增用例与改写的 `patch_config` 用例）+ 集成全过；
  `cargo clippy --all-targets -- -D warnings` 干净。
- `flutter test test/rust`：`regex_matcher_diff_test.dart` 用 50 个模式 × 53 段文本对拍，
  Rust 与 Dart `RegExp.hasMatch` 逐例一致；Dart 拒绝的 6 个模式（`(?i)abc`、`[a`、`a**`、
  `*abc`、`a+*`、末尾单独 `\`）Rust 也拒绝。未发现有效性分歧。
- `flutter analyze lib test` 无问题；`flutter test` 150 项全过。

---

## 28. 配置改写新增合并入口 bb_process_profile（脚本求值 + patch 只跨一次 FFI）

**文件**：`rust/bettbox-native/include/bettbox_config.h`、`rust/bettbox-native/src/ffi.rs`、
`rust/bettbox-native/src/patch_config.rs`、`lib/rust/bettbox_config.dart`、
`lib/rust/generated/bettbox_config_ffi.dart`、`lib/state.dart`、`test/rust/process_profile_diff_test.dart`

**动机**：`patchRawConfig` 原先「先 `handleEvaluate` 跑覆写脚本、再 `patchConfig` 打补丁」，
整份配置要跨 FFI 两次（脚本求值一次、patch 一次）。合并入口让脚本求值也进 Rust，配置只进出一次。

**改动**：

- 新增 C ABI `bb_process_profile(input_json, script, options_json)`：对 `input` 里的 `rawConfig`
  跑脚本，再把结果喂给 `patch_config`。信封 `{"ok":true,"config":{…}}`；脚本失败不阻断 patch，
  而是在信封里附 `"scriptError"`。ABI 级失败/ patch 失败返回 NULL。
- Dart 封装 `BettboxConfig.processProfile` 与结果类型 `RustProcessedProfile`；ffigen 绑定重生成。
- `patchRawConfig`：当 `USE_RUST_CONFIG_PIPELINE` 与 `USE_RUST_SCRIPT_ENGINE` 都开启、脚本适用
  （存在脚本且 `profile.useScriptOverride`）、动态库可用时走合并入口；否则落回原两段式路径。
  脚本失败时与 `handleEvaluate` 一样弹提示（`profileParseErrorDesc: <scriptError>`）。
  输入构造抽成局部 `buildInput`，两条路径共用。

**验证**：

- Rust：`cargo test` 57 单元（新增 3 项：脚本输出先于 patch 生效、脚本失败仍产出且带 `scriptError`、
  `rawConfig` 非对象返回 NULL）；`cargo clippy --all-targets -- -D warnings` 干净。
- Dart：`test/rust/process_profile_diff_test.dart` 6 项全过（恒等脚本与 `patchConfig` 结果逐字段一致、
  脚本生效、`customOptions` 合并进 `ruleOptionsEnable`、脚本失败回传 `scriptError`、非对象 `rawConfig`→null、
  非法 JSON→null）；`flutter test test/rust` 41 项、`flutter test` 156 项全过；`flutter analyze lib test` 干净。

**未决（已闭环，stage-log §138）**：合并入口的端到端行为已在 v1.19.12 前补齐（真实 profile 原文 +
真实脚本 + 已安装 dll 验证；接线另有确定性测试，见 `.grok/stage-log.md` §85）。失败路径原表述
「合并入口返回 NULL → 回退两段式」随 §32（v1.19.14）删除两段式而失效——现行为是 `processProfile`
抛 `StateError`、上一份可用运行配置原样保留；已用已安装 v1.19.16 的 dll 实机验证（裸 FFI 返回 NULL +
包装层抛错），并新增永久用例 `test/rust/process_profile_null_test.dart`。

---

## 29. Android 侧接入 Rust 原生库（配置管道与脚本引擎不再走 Dart 镜像）

**文件**：`setup.dart`、`lib/rust/native_library.dart`（新增）、`lib/rust/bettbox_config.dart`、
`lib/rust/bettbox_script.dart`、`pubspec.yaml`、`.github/workflows/build.yaml`、
`integration_test/android_rust_pipeline_test.dart`（新增）

**动机**：Rust 侧的配置改写管道与覆写脚本引擎此前只在 Windows 生效；Android 上没有动态库，
`BettboxConfig.isAvailable` 恒为假，于是每次都静默回退到 Dart 镜像与 qjs。两端实现并存既是双份维护，
也让 Android 用不上 Rust 侧的性能与资源边界收益。

**改动**：

- `setup.dart` 新增 `Build.buildRustLibsForAndroid`：按 ABI（armeabi-v7a / arm64-v8a / x86_64）交叉编译
  `bettbox-native`，产物落到 `libclash/android/<abi>/libbettbox_native.so`。`android/core` 既有的
  `copyNativeLibs` 任务会把该目录整体拷进 jniLibs，Gradle 侧不需要新配置；CI 的 Android 任务本来就调
  `dart setup.dart android`，因此也没有新增构建步骤。NDK 路径取自 `ANDROID_NDK`，并显式导出 `CC_`/`AR_`
  ——cc crate 不认识 Android NDK，缺编译器时会静默退回宿主 gcc，编出错误架构的目标文件。
- `lib/rust/native_library.dart`：把原先在 `bettbox_config.dart` 与 `bettbox_script.dart` 里各一份的
  动态库加载逻辑合并。Windows/macOS 按可执行文件同目录的绝对路径加载；Android/iOS 交给平台加载器按名解析
  （包内的库不在 dart:io 能枚举的路径上，不能先做文件预检）。
- `.github/workflows/build.yaml`：Android 任务新增断言——APK 内每个带 `libclash.so` 的 ABI 目录都必须
  同时有 `libbettbox_native.so`。缺库会让 Android 静默回退、不报错，所以这里硬断言；列表为空也直接失败
  （避免断言被跳过而假通过）。
- `integration_test/android_rust_pipeline_test.dart`：设备端回归网。断言设备上两个动态库都可加载，
  并用同一份输入对拍 `bb_patch_config` vs Dart 镜像、`bb_eval_script` vs qjs、`bb_process_profile`
  vs `bb_patch_config`。默认的 `flutter test` 只扫 `test/`，不会带上它。

**验证**：

- 交叉编译三个出货 ABI 全通过；`llvm-readelf` 确认架构正确、`LOAD` 段对齐 16 KB（NDK r28 默认），
  `llvm-nm -D` 列出全部 12 个 `bb_*` 导出符号。
- debug APK 内三个 ABI 均有 `libbettbox_native.so`（x86_64 另有 `libclash.so`）。
- 模拟器（Android 16 / API 36 / x86_64）上 `flutter test integration_test/android_rust_pipeline_test.dart`
  4 项全过；普通 debug 包启动正常、首页渲染正常、日志里没有回退记录。
- `flutter analyze lib test setup.dart` 干净；`flutter test test/rust` 44 项、`cargo test --workspace`
  全过。

**验证**：`ci run 37357996954`（workflow_dispatch，`033384e`）三个 job 全绿——两个 Android job 的
`Verify Rust native lib (Android)` 都真实执行并通过（arm64 包：`通过：arm64-v8a`；universal 包：
`通过：arm64-v8a armeabi-v7a x86_64`），说明 APK 内每条 ABI 都同时带了 `libclash.so` 与
`libbettbox_native.so`；Windows job 的交叉编译、断言与 Rust/Dart 差分测试同样通过。

**真机验证**（arm64 手机 PLK110 / Android 16）：用本轮 CI 产出的 arm64 release 包覆盖安装（与已装包同签名，
用户的订阅与配置保留），端到端可用——`tun0` UP（`198.51.100.1/30`，mtu 1280，`VPN CONNECTED` 且路由含
`0.0.0.0/0` 切分与 `2000::/3`），先经内核 `mixed-port 7890` 测得出口 `178.83.206.151`，与 App「网络检测」
在隧道内显示的出口一致、且不同于直连出口 `112.97.217.45`；规则模式下国内站点仍直连（baidu 200）；
release 包的 logcat 中 `[APP]` 日志无「Rust 配置管道未接管…回退 Dart」；同一台机器上
`integration_test/android_rust_pipeline_test.dart` 4 项全过。

**未决**：`flutter_qjs` 仍在包里（作为 qjs 回退路径与差分测试参照），与 Dart 镜像一起删除属后续步骤。

---

## 30. Android Kotlin Gradle Plugin 版本 2.1.0 → 2.2.20

**文件**：`android/settings.gradle.kts`

**动机**：Flutter 侧对项目 KGP 版本有报错线与告警线两档阈值（`DependencyVersionChecker`），且随 Flutter
版本上移。本机 Flutter 3.47.2 的报错线是 2.2.20，而项目 pin 的 2.1.0 低于它——本地构建**直接失败**，
必须先绕过版本校验（`--android-skip-build-dependency-validation` / `skipDependencyChecks=true`）才能出包；
CI 的 Flutter 3.44.9 报错线是 2.0.0，所以 CI 只是告警、一直没暴露这个问题。

| 阈值 | Flutter 3.44.9（CI） | Flutter 3.47.2（本机） |
| --- | --- | --- |
| KGP 报错线 | 2.0.0 | 2.2.20 |
| KGP 告警线 | 2.2.20 | 2.3.20 |

**改动**：`org.jetbrains.kotlin.android` 2.1.0 → 2.2.20。这是唯一一处让两端都**无报错**的取值：
2.2.20 在 3.44.9 上既不报错也不告警，在 3.47.2 上不报错（仍有一条「建议升到 2.3.20」的告警）。
选 2.3.20 也能消除本机告警，但会让 CI 开始告警，且偏离 `android/gradle.properties` 里已写的
`kotlin_version=2.2.20`（该属性其实无人使用，勿与「设置 KGP 版本」混淆——真正的声明点在
`settings.gradle.kts` 的 plugins 块）。

**验证**：本机 Flutter 3.47.2 下不再绕过校验，`flutter build apk --debug --target-platform android-x64`
正常出包（只剩 Gradle 8.14 / AGP 8.12.2 / KGP 2.2.20 三条「即将失去支持」的告警）；模拟器上重装后
App 启动正常、首页渲染正常、无崩溃与回退日志；`integration_test/android_rust_pipeline_test.dart`
4 项全过；`flutter test` 159 项、`cargo test --workspace` 不受影响。
CI 侧由 `ci run 37357996954` 确认：Flutter 3.44.9 对 KGP 2.2.20 既无报错也无告警，Android 两个 job
均正常出包通过（详见第 29 节的同一轮运行）。

---

## 31. vendored QuickJS 移入 Rust crate，插件改为指向它

**文件**：`rust/bettbox-native/vendor/quickjs/**`（自 `plugins/flutter_qjs/cxx/quickjs/**` 迁入）、
`rust/bettbox-native/vendor/README.txt`（新增）、`rust/bettbox-native/build.rs`、
`plugins/flutter_qjs/cxx/quickjs.cmake`、`plugins/flutter_qjs/cxx/prebuild.sh`

**动机**：Rust 侧编译的 QuickJS 取自插件目录 `plugins/flutter_qjs/cxx/quickjs`，而后续步骤要删掉
flutter_qjs 插件（Rust 迁移路线 §1.2），那会连源码一起丢。移进 crate 后它成为仓库内唯一副本，
插件反过来指向它。

**改动**：

- 用 `git mv` 整目录搬迁（20 个文件，约 2.7 MB），保留文件历史。
- `build.rs` 改为 `manifest.join("vendor/quickjs")`，不再引用插件目录。
- 插件的 `cxx/quickjs.cmake` 与 `cxx/prebuild.sh` 改为从自身所在目录**逐级向上**找含
  `rust/bettbox-native/vendor/quickjs` 的那一级作为仓库根，找不到才在配置阶段失败。
  **不能用固定层数**（`${CMAKE_CURRENT_LIST_DIR}/../../../rust/...`）：桌面端 Flutter 把插件放在
  `<平台>/flutter/ephemeral/.plugin_symlinks/<name>` 下引用，那里是符号链接（或没有符号链接权限时
  退化成插件目录副本）——两种情况固定层数都落在 `ephemeral/` 里而不是仓库根，`flutter build windows`
  会在 CMake 配置阶段直接失败（打 `v1.19.13` 标签的首次 CI 就是这样挂的：报
  `找不到 vendored QuickJS：…/windows/flutter/ephemeral/rust/bettbox-native/vendor/quickjs`）。
  上溯写法对「真实路径 / 符号链接 / 目录副本」三种布局都成立，本机三种都实测过。
  另外支持外部显式指定 `BETTBOX_QUICKJS_DIR`，便于把插件移出仓库单独使用。
- `cxx/ffi.h` 写的是 `#include "quickjs/quickjs.h"`，原先靠「与 ffi.h 同级目录」命中，搬迁后不再成立；
  在 `quickjs` 目标上补 `target_include_directories(... PUBLIC ...)` 显式给出父目录。
- 新增 `vendor/README.txt`：来源、版本（`2026-06-14`）、许可证、参与编译的文件与升级做法。用 `.txt`
  而非 `.md`，因为根 `.gitignore` 全局忽略 `*.md`。

**验证**：

- `cargo test --workspace` 全过（含 golden 2 项；C 库由新路径重新编译）；`cargo fmt --all --check`
  与 `cargo clippy --all-targets -- -D warnings` 干净。
- 插件侧路径解析按三种布局各实测一次（都用插件自带的 `test/CMakeLists.txt` 配置并构建出
  `ffiquickjs.dll`）：插件真实路径、`<平台>/flutter/ephemeral/.plugin_symlinks/` 下的目录副本、
  同位置下的 junction（本机无符号链接权限，junction 与符号链接同形）。
- 据此跑 `flutter test test/rust` 44 项全过（参照实现即新构建的 dll）。
- `dart setup.dart android --out config`：三个出货 ABI 交叉编译通过；`llvm-readelf` 确认 armeabi-v7a 为
  ARM，arm64-v8a / x86_64 的 LOAD 段对齐 `0x4000`（16 KB），三份各导出 12 个 `bb_*` 符号。
- `flutter analyze lib test setup.dart` 无问题；`flutter test` 159 项全过。
- Windows 的完整应用构建（`flutter build windows --release`）本机无法执行：Flutter 在有插件时要求
  符号链接支持，本机未开开发者模式、直接拒绝。该步骤由 CI 的 `build (windows)` 覆盖。

**未决**：插件本身（连同 Dart 镜像与 qjs 回退路径）按计划留到后续步骤删除。

---

## 32. 删除 Dart 镜像与 qjs 路径，失败策略改为「报错并保留上一份可用配置」

**文件**：`lib/state.dart`、`lib/common/js_runtime_manager.dart`、`lib/rust/bettbox_config.dart`、
`lib/rust/bettbox_script.dart`、`lib/common/config_patch_input.dart`、`lib/views/profiles/scripts.dart`、
`lib/common/common.dart`、`pubspec.yaml`、`windows|linux|macos` 的插件注册生成文件、`macos/Podfile.lock`、
`.github/workflows/build.yaml`、`rust/bettbox-native/tests/golden.rs`、
`test/rust/patch_raw_config_test.dart`（新增，取代 `patch_raw_config_merged_test.dart`）、
`test/rust/patch_config_unavailable_test.dart`、`test/rust/script_engine_unavailable_test.dart`、
`integration_test/android_rust_pipeline_test.dart`、`fixtures/golden/README.txt`、
`rust/bettbox-native/{build.rs,c/quickjs_shim.c,vendor/README.txt}`

**删除**：`lib/common/config_patch.dart`（Dart 镜像）、`lib/common/dns_override.dart`、
`lib/common/group_switch.dart`（后两者只被镜像调用）、`plugins/flutter_qjs/**` 整个插件与
`pubspec.yaml` 的 flutter_qjs 依赖、`test/rust/{patch_config,process_profile,script_engine,
group_switch,dns_override}_diff_test.dart`、`test/rust/golden_generate_test.dart`、
`test/rust/pipeline_cases.dart`、`test/common/{patch_config_reference,patch_config_reference_test,
group_switch_test,json_diff}.dart`

**动机**：路线稿 §1.5 的第 3、4 步（`v1.19.13` 时按用户决定合并到下一版一起做）。此前配置改写与脚本求值
各有两套实现（Rust 一套、Dart 镜像 + qjs 一套），任一失败就静默切换；双轨意味着上游每改一处逻辑都要
移植两次（路线稿 §1.6）。现在每块逻辑只剩一份实现：Android 与 Windows 都随包带
`libbettbox_native.so` / `bettbox_native.dll`，不存在「另一套实现」可退，也就不该再退。

**改动**：

- **删两处编译期开关**：`USE_RUST_CONFIG_PIPELINE` / `USE_RUST_SCRIPT_ENGINE` 及其 false 分支一并删除，
  `patchRawConfig` 收敛成单一路径——有生效脚本且 profile 启用覆写走 `bb_process_profile`，否则走
  `bb_patch_config`；`GlobalState.handleEvaluate` 与 `evaluateScriptPreferRust` 随之删除，
  `JavaScriptRuntimeManager` 只剩脚本求值与选项抽取两个入口（内部转发 Rust），不再有第二套引擎。
- **失败策略（行为变更，不只是清理）**：`BettboxConfig.patchConfig` / `processProfile` 与
  `BettboxScript.evaluateScript` / `extractScriptOptions` 在动态库缺失或 ABI 级失败时抛
  `StateError`（此前返回 null 让调用方回退）。`patchRawConfig` 因此向上抛错，`getSetupParams` 不再写出
  运行配置——上一份可用的 `config.yaml` 原样保留，界面由既有 `safeRun` / `runas` 错误路径提示。
  脚本自身的报错仍不阻断 patch（`process_profile` 把错误放在 `scriptError` 里提示）；
  `extractScriptOptions` 对脚本错误仍记日志返回空表，但基础设施故障会抛错，不再静默返回空表。
- **删 qjs 路径**：`lib/common/js_runtime_manager.dart` 去掉 `IsolateQjs` 模板实现与
  `extractOptionsViaQjs`，删除 `plugins/flutter_qjs` 插件（Android 包内不再有 `libqjs.so`）。
  Windows/Linux/macOS 的插件注册生成文件与 `macos/Podfile.lock` 同步去掉 flutter_qjs 条目
  （本机 `flutter pub get` 因未开开发者模式不生成注册文件，故手工对齐；`pubspec.lock` 与
  `.flutter-plugins-dependencies` 已由 pub get 正常重生成）。
  插件的 `cxx/quickjs.cmake`、`cxx/prebuild.sh` 与参考 dll 构建入口随插件一起消失，
  vendored QuickJS 的出处说明改为「插件已删除，本目录是唯一遗留源码」。
- **golden 成为管道唯一回归网**：Dart 镜像删除后不再有独立参照，`golden.rs` 增加
  `#[ignore]` 的 `regenerate_golden`（定点写回 `output`/`scriptError`，保留行尾与逗号，幂等），
  使用纪律与「golden 变了 = 行为变了」写进 `fixtures/golden/README.txt`。
- **设备端测试改为不依赖参照实现**：`integration_test/android_rust_pipeline_test.dart` 不再与 Dart 镜像
  对拍，改为断言「库真的随包并可加载」+「Android 分支真的生效」（tun 不自动路由、`ntp` 不写系统，
  且同一输入在非 Android 上结果相反）+「脚本真的被求值」+「合并入口与 patch 入口逐字段一致」。
- `lib/views/profiles/scripts.dart` 的 `_handleSave` 补 `catch`：配置改写失败时回滚已写入的分组开关并提示，
  不把界面留在半改状态。
- Rust 侧 ABI（含 `bb_apply_group_switches` / `bb_apply_dns_node_override` 等导出）保持不变，
  `BettboxConfig` 的 Dart 包装也保持完整；本轮只删「第二套实现」，不动 ABI 表面。

**验证**：

- `cargo fmt --all --check` 干净；`cargo clippy --all-targets -- -D warnings` 无告警；
  `cargo test --workspace` 全过（57 单元 + 3 fixtures + 2 rules + 2 golden + 17 script，另有 1 项
  `#[ignore]` 的手动重生成）。
- golden 全量对比通过（13 条 `patch_config` + 5 条 `process_profile`，含脚本错误串逐字一致）；
  重生成工具实测：重生成 → 对比通过（JSON 合法、CRLF 行尾保持）→ 复跑幂等（文件逐字节不变）。
- `flutter analyze lib test integration_test` 无问题；`flutter test` 115 项全过
  （比上一步少 44 项，减去的正是依赖 Dart 镜像/qjs 的差分套件）。
- 失败策略三条路径：动态库缺失（`patch_config_unavailable_test`：两个入口都抛 `StateError`，
  且 `getSetupParams` 抛错后上一份 `config.yaml` 内容不变）、ABI 失配（与缺失在加载层同一条路径，
  由同一用例覆盖）、脚本报错（`patch_raw_config_test`：patch 仍产出）。
- 未在本机验证：`flutter build windows`（需开发者模式，CI 覆盖；CI 的 Dart 测试步骤已改为
  `flutter test test/rust`，不再需要 qjs 参考 dll）、Android 设备端 integration 测试
  （需设备/模拟器，当时靠真机手跑；**2026-10-09 起由第 33 节的 `android-device` workflow 覆盖**）。

**未决**：

- 路线稿 §1.5 第 4 步原建议「保留一个编译期开关至少一个发版周期作为紧急降级通道」；Dart 镜像删除后
  该建议没有可实现形式（没有第二套实现可切）。**紧急回退路径改为「装回上一版」**，
  这一点需在发版说明里对用户说明。
- ~~`plugins/flutter_qjs/android/.cxx`（22 MB CMake 构建缓存）仍留在工作区~~ 已于 2026-10-06 清理：
  源码随本批改动从 git 删除后，该目录下只剩这套未入库的构建缓存（181 个文件 / 22 MB），已整目录删除。
- Rust ABI 中 `bb_apply_group_switches` / `bb_apply_dns_node_override` / `bb_node_filter_match` /
  `bb_parse_provider_meta` / `bb_build_proxies_groups` 目前没有生产调用方（只在 Rust 单测与
  Dart 差分测试里用）；是否裁剪待评估。

---

## 33. 设备端集成测试进 CI（新增 workflow `android-device`）

**文件**：`.github/workflows/android-device.yaml`（新增）

**动机**：`integration_test/android_rust_pipeline_test.dart` 此前不在任何 workflow 里，只有插真机手动
跑才执行得到。它验的恰好是主机验不了的部分——`libbettbox_native.so` 真的随 APK 分发并能被 Android
平台加载器按名解析（APK 内的库不在 `dart:io` 能枚举的路径上，主机无法预检）、`Android` 分支真的生效、
脚本引擎在设备架构上真的求值。第 32 节改写这条用例时写错的断言（期望 `isFalse` 而脚本声明 `true`）
就是因此一路没被拦下，直到真机手跑才暴露。

**改动**：新 workflow 在 push `main` / `pull_request` / `workflow_dispatch` 上起模拟器
（`reactivecircus/android-emulator-runner`，API 36 / `google_apis`）跑这条用例。

- **架构矩阵（2026-10-13 补，B⑬ 后半）**：双 job——
  - `emulator-x86_64` / ubuntu-24.04：完整设备端集成测试（与 §105 相同）。
  - `build-arm64-v8a` / ubuntu-24.04：只交叉编译 arm64 `.so` 并用 `file` + `llvm-nm`
    核对架构（aarch64）与关键导出（`bb_process_profile` / `bb_patch_config` /
    `bb_eval_script` / `bb_string_free`）。
  **不在托管 runner 上跑 arm64-v8a 模拟器**：macOS 嵌套虚拟化被关（`HVF error:
  HV_UNSUPPORTED`），Linux arm64 宿主无官方 emulator 二进制——见
  ReactiveCircus/android-emulator-runner#453。设备端集成测试在 arm64 上仍只有真机冒烟。
- x86_64 腿只出这一份 ABI（`dart setup.dart android --arch amd64 --out config`），跳过 Go 内核——
  该用例不启动内核，而 `android/core` 的 CMake 在缺 `libclash.so` 时会正常降级（打印 `Not found` 后照常链接）。
- 起模拟器前先断言 `libclash/android/x86_64/libbettbox_native.so` 存在并用 `file` 核对架构：
  缺库时这里的信息比用例的 `isAvailable` 断言直白，而模拟器启动是本任务里最贵的一步。
- 两道超时闸：测试步骤 `timeout --kill-after=60s 20m`、job `timeout-minutes: 45`。`flutter test` 内部的
  `adb install` 没有超时，装包一旦挂住会一直等（本机踩过两次，见 `.grok/stage-log.md` §96/§98）。
- 管道逐字段正确性仍由 `rust.yml` 的 `cargo test`（含 golden）负责，两者不重叠；`build.yaml` 不动
  （那边只在打 tag 与手动触发时跑）。
- **路径过滤（2026-10-13 补，`b389b4a`）**：`push` / `pull_request` 加 `paths:`——`lib/`、`android/`、
  `rust/`、`plugins/`、`integration_test/`、`assets/`、`arb/` 整目录 + `setup.dart` / `pubspec.*` /
  `rust-toolchain.toml` / 本 workflow 自身；纯文档提交不再触发模拟器 job（§105 原先故意
  不加怕漏跑，后与 helper-e2e 同款收窄）。`core/`（Go 内核）不在清单：本 job `--out config` 跳过它。

**验证**：CI run `37950516821` 全绿（job 12m38s）——APK 构建成功、`Installing … 1,114ms`、
`🎉 4 tests passed.`（四条设备端用例逐条打印 ✅，含此前写错的那条脚本断言）；`rust.yml` 同 commit
`b7e83aa` 亦全绿。首次实跑（run `37949970702`）在「Setup Android NDK」失败，两处修正见下。

**踩到的两个坑（都是本地看不出来的）**：

- `shell: bash` 带 `-o pipefail`，`yes | sdkmanager --install` 里 sdkmanager 读完退出后 `yes` 拿到
  SIGPIPE（`Broken pipe`），整条管道被判失败——尽管 NDK 已装好。`build.yaml` 的同类步骤用 `|| true`
  吞掉了这个错误；新 job 改为只关掉 pipefail，退出码仍以 sdkmanager 为准，后面照旧 `test -d` 兜底。
- `android-emulator-runner` 会把 `script` **按换行拆成一条条独立的 `sh -c`**（其 `lib/script-parser.js`），
  变量与 `if` 都活不过一行，所以脚本必须折成单行（用 `>-`）。写多行不会报错，只会静默拆坏。

**未决**：`adb uninstall failed: DELETE_FAILED_INTERNAL_ERROR` 出现在用例全过之后（`flutter test`
收尾时自己发起的卸载），不影响退出码；模拟器是一次性的，无需处理。

---

## 34. 脚本引擎入参契约加固：缺末尾 NUL 不再静默解析垃圾；CI 加跑 release 测试

**文件**：`rust/bettbox-native/c/quickjs_shim.c`、`rust/bettbox-native/build.rs`（注释）、
`rust/bettbox-native/src/eval.rs`（注释）、`rust/bettbox-native/tests/script_engine.rs`、
`.github/workflows/rust.yml`　**测试**：`tests/script_engine.rs` 两条哨兵用例

**背景**：Rust 迁移路线 §4.2 把「release/debug 行为分歧」列为一桩待立案的正确性问题——`build.rs`
的注释记录过「同一份字节偶发解析失败」，失败率随 C 侧代码形态在 0/2000 与 28/30 之间摆动，当时
按「与插件 Release 构建对齐（`/O2` + `-DNDEBUG`）」处理掉了。本轮立案排查的结论：**这不是代码生成
问题**，`/O2` 只是碰巧改变了堆布局。

**根因**：vendored QuickJS 的解析入口会读取输入长度之后的那个字节。

- `quickjs.c` 的 `next_token` 先 `c = *p;` 再判 `p >= s->buf_end`（`case 0:`），所以每次走到输入
  末尾都会读走 `buf[len]`；`'\r'` 与 `'/'` 两个分支还有 `p[1]` 前瞻。
- `libregexp.c` 的 `lre_compile` 收尾用 `*s->buf_ptr != '\0'` 判「末尾有多余字符」，
  `re_parse_disjunction` 里是直接 `while (*s->buf_ptr == '|')`。

也就是说交给它们的缓冲区必须在 `len` 处有 NUL 哨兵。缺了它，解析结果取决于紧邻堆内存的那一个
字节——同一份程序、同一份字节，结果时好时坏，失败率随分配布局（因而随 C 侧代码形态与分配历史）
摆动。这正是当初看起来像「代码生成分歧」的原因。

**证据**（Windows / MSVC / Rust 1.98.0，本机实测）：

- 现状（补了 NUL）：`cargo test --workspace` 与 `--release` 均全绿。把 C 侧临时降回 `/Od` + 无
  `NDEBUG`（对象文件 1.70 MB → 2.16 MB，确认确实重编过），`many_evaluations_stay_stable` 1000 次
  仍 0 失败，补 NUL 的探针 20000 次 0 失败——**与代码生成无关**。
- 去掉 NUL：同一份程序、同一个二进制，`fresh` 分配下两次运行分别给出 0/2000 与 2000/2000，
  `recycled-dirty` 下给出 487/2000 与 492/2000；报错形态正是当初记录的那些
  （`SyntaxError: unexpected character` / `expecting ';'` / `unexpected token in expression: ''`）。
- 正则入口同样要求末尾 NUL；匹配路径 `lre_exec` 不需要——它的 `GET_CHAR` / `PEEK_CHAR` 调用点
  都有 `cptr >= cbuf_end` 判断。

**改动**：

- `quickjs_shim.c`：`bbq_eval_program` / `bbq_regex_compile` 入口校验 `buf[len] == '\0'`，违反时
  分别返回内部错误与 NULL。原来「静默把越界字节当 token 解析」的失败模式变成明确的契约违例。
- `build.rs`：注释改写为记录真正的根因；`/O2` + `-DNDEBUG` 的取值保留（与插件/出货构建一致，
  且 `/Od` 慢得多），但不再声称它修好了那个问题。
- 回归用例：`eval_rejects_a_program_without_nul_sentinel`、`regex_rejects_a_pattern_without_nul_sentinel`，
  绕过 Rust 封装直调 C ABI，钉住哨兵校验（否则同一个调用方的错误又会退化成「时好时坏的解析失败」）。
- `rust.yml`：Test 拆成 debug 与 release 两遍。debug 更严（溢出检查、`debug_assertions`），
  release 与出货配置一致，避免「只在一种 profile 下成立」的结论。

**验证**：`cargo test --workspace`（debug，19 项 script_engine + 57 项单测 + golden）与
`cargo test --workspace --release` 全绿；`cargo fmt --all --check`、`cargo clippy --all-targets --
-D warnings` 干净；三条 workflow 过 `actionlint` 1.7.12。上面「降回 `/Od`」「去掉 NUL」两组实验都
在本机跑过，数据即证据一节所列。

**未决**：§4.2 的另一半（`cargo-fuzz` / `proptest` 接入）未做。

---

## 35. helper 增加服务/计划任务子命令，应用侧不再拼 `sc` / `reg` / `schtasks`

**文件**：`services/helper/src/cli.rs`（新增）、`services/helper/src/ops/service.rs`（新增）、
`services/helper/src/ops/task.rs`（新增）、`services/helper/src/main.rs`、`services/helper/Cargo.toml`、
`lib/common/system.dart`、`lib/common/helper_cli.dart`（新增）、`.github/workflows/rust.yml`
　**测试**：`services/helper` 单测（新增 9 项）、`test/common/helper_cli_test.dart`（新增 6 项）

**问题**（Rust 迁移路线 P1 §2.2）：Windows 侧的服务注册与计划任务都由 Dart 拼命令行字符串再
`runas` 提权执行——`sc stop & sc delete & sc create … & reg add …Environment… & sc start`，
以及 `schtasks /Create /TN … /XML <临时 XML>`。这条路上引号与转义容易出错，失败时只剩一个退出码；
计划任务的 XML 还是手写模板，路径里出现 `&` 就会让整份 XML 解析失败。

**改动**：

- helper 新增四个子命令，参数与结果都走文件：`service install` / `service uninstall` /
  `task register` / `task unregister`，用法 `helper.exe <子命令> <request.json> <result.json>`。
  参数不进命令行是为了绕开引号转义与代码页问题：路径可能带空格与非 ASCII 字符，服务
  `Environment` 的值里还有 `\0`。
- `service install`：用 `windows-service` 的 `ServiceManager` 建服务 → 注册表 API 写服务
  `Environment`（`REG_MULTI_SZ`）→ 配崩溃恢复策略（5s/10s/30s 各重启一次、reset 86400，并打开
  `FAILURE_ACTIONS_FLAG`，否则 `panic = "abort"` 的崩溃不算失败）→ 启动并等它进入 RUNNING。
  注册的 binPath 由 helper 自己取 `current_exe()`，不再由调用方传一个可能对不上的路径。
- 服务重装改成「停 → 等真的停下 → 删 → 等真的消失 → 建」。旧实现里 `sc delete` 是异步的，
  紧跟的 `sc create` 可能撞上 `ERROR_SERVICE_MARKED_FOR_DELETE`。
- `task register`：任务 XML 移到 helper 生成（补了 XML 转义），直接交给 Task Scheduler 的 COM
  接口（`ITaskService` → `ITaskFolder::RegisterTask`）；注销走 `DeleteTask`，任务本来就不存在时
  按成功处理（幂等）。
- 应用侧 `_configureHelperService` / `registerTask` / `unregisterTask` 改为写请求 JSON、调用 helper、
  读结果文件。结果文件是结构化 JSON（`ok` / `code` / `message` / `osError`），日志里能看到失败
  原因而不是一个退出码；`code` 把「访问被拒」折成稳定的 `ACCESS_DENIED`。`ShellExecuteW` 拿不到
  子进程的退出码，所以结果以文件为准（Dart 侧轮询它出现，上限 60s）。
- CI：`rust.yml` 新增 `helper` job（fmt / clippy / test，另跑一遍不带 `windows-service` feature 的
  clippy——那是开发态手工跑管道服务的形态）。

**验证**：

- **提权后的成功路径（本机实测）**：本机 UAC 是静默提权（`ConsentPromptBehaviorAdmin=0` 且当前用户在
  Administrators 组），所以用一次性名字（`BettboxCliProbeService` / `BettboxCliProbe`）把两条路径都
  真跑了一遍，机器上原有的 `BettboxHelperService` 与 `\Bettbox` 任务全程未被触碰。
  - `service install` → ok；`sc qc` 显示 binPath 就是运行中的 helper.exe、`START_TYPE=AUTO_START`；
    `Environment` 是 4 项的 `REG_MULTI_SZ`；`FailureActions` 二进制为
    `reset=86400` + 三次 `RESTART`（5000/10000/30000）、`FailureActionsOnNonCrashFailures=1`；
    服务 `RUNNING`，命名管道 `\\.\pipe\Bettbox.CliProbe` 已绑定（说明 `Environment` 真的进了服务进程）。
  - 对**正在运行**的同名服务再 install 一次 → ok，服务重新 `RUNNING`、管道重新绑定（验证了
    「停 → 等停 → 删 → 等消失 → 建」这条替换路径）。
  - `service uninstall` → ok，`sc query` 返回 1060、服务注册表键与管道都消失。
  - `task register` → ok，`schtasks /Query /XML` 回读的 RunLevel 是 `HighestAvailable`、触发器、
    命令、工作目录与中文描述逐项一致；重复 register → ok（覆盖）；`task unregister` → ok 且任务消失；
    再 unregister 一次 → ok（幂等）。
- **应用侧联调**：另写了一次性 `flutter test`（跑完即删、未入库），走真实的 `windows.runas` +
  `quoteWindowsArguments` + 结果文件轮询，成功注册并注销了探测任务——这条覆盖了 Dart 侧到 helper 的
  整条链路。
- **非提权路径**：`service install` / `uninstall` 对已存在的服务返回 `ACCESS_DENIED`（osError 5）、
  对不存在的服务返回 ok；用法错误退出码 2；请求文件缺失退出码 3 且照样写出结构化结果；请求内容非法
  给 `INVALID_REQUEST`；无参数时仍落回服务分发器（1063，与改动前一致）。
- **静态与用例**：`cargo test --features windows-service` 13 项全过、`cargo fmt --check` 干净、带与不带
  feature 的 `cargo clippy -- -D warnings` 均无告警；`flutter analyze lib test` 无问题、`flutter test`
  121 项全过。

**未决**：安装器（`windows/packaging/exe/inno_setup.iss`）仍用 `sc` / `schtasks` 装卸服务与任务——
升级安装刻意不删服务（避免内核在中间窗口失去托管者），与 `service install` 的「先删再建」语义不同，
暂不合并。

---

## 36. Windows 系统代理改由 Rust 实现：启用前存快照，停止只还原自己改过的连接

**文件**：`rust/bettbox-native/src/system_proxy.rs`（新增）、`rust/bettbox-native/src/system_ffi.rs`（新增）、
`rust/bettbox-native/include/bettbox_system_proxy.h`（新增）、`ffigen.bettbox_system_proxy.yaml`（新增）、
`lib/rust/system_proxy.dart`（新增）、`lib/rust/generated/bettbox_system_proxy_ffi.dart`（生成物）、
`lib/common/system_proxy.dart`（新增）、`lib/manager/proxy_manager.dart`、`lib/controller.dart`、
`lib/common/proxy.dart`、`plugins/proxy/`（删掉 Windows 原生插件）、
`windows/flutter/generated_plugin_registrant.cc` 与 `generated_plugins.cmake`（随插件移除更新）
　**测试**：`rust/bettbox-native/src/system_proxy.rs` 单测（4 项 + 1 项注册表对拍 + 1 项手工往返）、
`test/common/system_proxy_test.dart`（新增 6 项）、`test/manager/proxy_manager_test.dart`（新增 3 项）

**问题**（Rust 迁移路线 P1 §2.3）：Windows 系统代理由 Flutter 插件 `plugins/proxy` 的 C++ 实现，
只有「开」和「关」两个动作，关的时候无差别把 `ProxyEnable` 置 0：
一是会连带清掉**其他程序**设置的系统代理（诊断第 11 节时已实测到），二是应用被强杀后只能等下次启动
再做一次同样的无差别清理——用户在「被强杀到下次启动」之间是系统代理指向没人监听的端口、上不了网的状态。

**改动**：

- 逻辑并入 `bettbox_native`：`system_proxy.rs` 用 `windows` crate 调 `InternetQueryOptionW` /
  `InternetSetOptionW` / `RasEnumEntriesW`，覆盖 LAN 连接与所有 RAS 拨号项，每项记 flags / server /
  bypass / autoconfig url。新增第三份窄 C ABI 头文件与 ffigen 绑定（与配置、脚本两份并列）。
  三个入口（`bb_system_proxy_query` / `enable` / `restore`）返回的总是 JSON 信封
  （`{"ok":…}` / `{"ok":false,"message":…}`），只有 ABI 级失败才是 NULL——Win32 层的失败原因
  要交回 Dart 侧，不能和「指针为空」混为一谈。
- **语义**：`enable` 先抓快照再写我们的设置，把快照交回 Dart 侧持久化（偏好设置 `system_proxy_snapshot`，
  里面带 `applied`＝本应用写下的服务器串）；`restore` 只还原**仍归本应用管**的连接
  （当前服务器串等于 `applied` 且开着显式代理），用户或别的程序在这期间改过的连接跳过不动；
  没有快照时什么都不做。被强杀后，下次启动 `ProxyManager` 的 `fireImmediately` 监听按
  `isStart=false` 走同一条还原路径，把残留清掉。
- **`lib/common/system_proxy.dart`** 是门面：串行化启停（开启要先还原旧快照再抓新快照，中间有 prefs
  往返，状态快速翻转时两步会互相插队），失败只记日志不抛错（调用方是 UI 状态监听与退出流程，
  没有能接住异常的地方；失败时快照保留，下次再试）。macOS / Linux 仍走 `plugins/proxy` 的 Dart 实现。
- **插件收敛**：`plugins/proxy/windows/`（C++ 插件）删除，插件 pubspec 不再声明任何原生平台；
  这样 Windows 上不会再有第二个实现，也不会再有它那个「注销/关机时无差别 `stopProxy`」的窗口过程。

**验证**（本机实测）：

- **注册表级端到端**（一次性 `flutter test`，跑完即删、未入库；走真实门面 → dll → WinINet → 注册表）：
  - 先装作别的程序设了 `127.0.0.1:9999` + `<local>;other.test`，`enable(7890, ['localhost'])` 后
    注册表变成 `127.0.0.1:7890` + `<local>;localhost`；`disable()` 后原来的 9999 与 bypass 逐字回来；
  - 无快照时 `disable()` **不动注册表**（模拟「别的程序刚设成 8888」后应用停止，8888 保持原样）；
  - 强杀场景：`enable` 后不调 `disable`，下一次启动的 `disable` 把 7777 与 `<local>;before.test` 还原；
  - 期间被用户改过的连接（改成 6666）在还原时被跳过（日志 `0 项，跳过 1 项`），不被覆盖。
  - 跑完把基线（`ProxyEnable=0x1` / `127.0.0.1:7890` / 原 bypass 列表）逐项写回并复核。
- **Rust 侧**：`cargo test --workspace` 全过（66 项 lib 单测含新增 4 项、fixtures / golden / rules /
  script_engine 各套）；`cargo fmt --all --check` 干净、`cargo clippy --all-targets -- -D warnings` 无告警。
  另有一条 `#[ignore]` 的真实往返用例（`enable` → 查 → `restore` → 比对）手工跑过。
- **只读对拍**：新增用例把 `query()` 的结果与本机注册表里的 `ProxyEnable` / `ProxyServer` /
  `ProxyOverride` 逐项比对——这条同时验证了「查询时字符串由 API 分配、我们用 `GlobalFree` 释放」
  这层假设是对的。
- **Dart 侧**：`flutter analyze lib test` 无问题；`flutter test` 130 项全过（原 121 项 + 新增 9 项）。
- **构建产物**：`flutter build windows --release` 成功；bundle 里的 `bettbox_native.dll` 与 cargo 产物
  sha256 一致，且删掉上次构建残留的 `proxy_plugin.dll` 后重建**不会**再生成它
  （当前 `Bettbox.sln` 与 `cmake_install.cmake` 里都没有 proxy 插件工程）；`data/app.so` 里能检索到
  `system_proxy_snapshot` 与 `bb_system_proxy`，确认新代码进了包。

**未决**：

- ~~没有在运行中的应用里点一次「系统代理」开关做 GUI 级验证~~ **2026-10-10 已补做（见 `stage-log.md` §113）**：
  在运行中的应用（`Documents\Bettbox`）里用 UIA 点右栏「系统代理」，走真实 prefs 与真实注册表——
  关：`ProxyEnable` 由 `1` 变 `0`，`system_proxy_snapshot` 键被移除，`.NET` 的默认代理从
  `http://127.0.0.1:7890/` 变回「无代理」；开：注册表回到 `1` / `127.0.0.1:7890` / 原 bypass 列表，
  `.NET` 默认代理恢复，快照重写为 `{applied:127.0.0.1:7890, flags:1}`（记的是「启用前是直连」）。
  归属判定也补了一条 GUI 级实测：把服务器串改成等价的 `localhost:7890`（别的程序改过的样子）后再点关，
  注册表三项原样不动、`.NET` 仍解析到 `localhost:7890`，即没覆盖别人改过的连接。
- ~~**升级过渡期**：旧版本（本改动之前）从不写快照，所以「被强杀 → 直接装新版本 → 启动」这条窄路上，
  新版本没有快照可还原，残留会留在系统里（重新打开一次「系统代理」开关即可恢复）。没有按端口
  （`127.0.0.1:<混合端口>`）去「认领」这类残留，是因为默认混合端口 7890 被别的代理客户端占用的情形
  很常见，按端口认领会把「清掉别人的代理」这个正在修的毛病又引回来。~~
  **已闭环（第 55 节）**：认领补上存活探测（端口已死才认领，占着端口的不碰）；
  「被强杀 → 下次启动」的窗口本身也由 `BettboxProxyGuard` 看门狗就地闭合。

---


- **访问控制列表排序稳定性**：原 `lib/models/selector.dart` 中「链式两次排序 + Dart 不稳定排序」问题，
  上游已在提交 `79cf06e`（Optimize android access control list sorting）中修复，实现与本仓库此前的
  修法等价（单次复合比较器 + 兜底包名比较）。本仓库直接采用上游实现。

---

## 37. 打包前清掉构建目录里已下线插件的 dll；本机 Windows 构建环境改开开发者模式

**文件**：`windows/packaging/exe/package_windows.dart`

**问题**：

- **旧插件 dll 会被原样打进包**：`flutter build windows` 不清 `build/windows/x64/runner/Release/`，
  而打包是整目录（`inno_setup.iss`：`Source: "{SOURCE_DIR}\*"; Flags: ... recursesubdirs createallsubdirs`）。
  插件删掉后 CMake 既不再产出它的 dll、也不会删掉旧的，残留就会进安装包——实测残留
  `proxy_plugin.dll`（第 36 节删掉的 C++ 插件）与 `flutter_qjs_plugin.dll`（第 32 节删掉的插件）。
- **没有符号链接权限时 Windows 构建会卡住**：`flutter pub get` 在**插件列表内容变化**时会清空
  `<平台>/flutter/ephemeral/.plugin_symlinks/` 再重建（`flutter_tools` 只在内容 `changed` 时才走
  `force: true`），重建走 `CreateSymbolicLink`；本机未开开发者模式，抛 `ERROR_PRIVILEGE_NOT_HELD`(1314) 后
  工具直接 `throwToolExit('Building with plugins requires symlink support')` 中止构建。此前靠
  `tools/windows-build-junctions.py` 用 `mklink /J`（目录联接，不需要特权）补回来，该脚本按约定不入库。

**改动**：

- `package_windows.dart` 在渲染安装脚本前，按 `windows/flutter/generated_plugins.cmake` 的
  `FLUTTER_PLUGIN_LIST` / `FLUTTER_FFI_PLUGIN_LIST` 比对 Release 目录里的 `*_plugin.dll`：不在当前插件
  列表里的删掉并打印文件名；`generated_plugins.cmake` 缺失直接报错退出，不静默放行。这样「插件下线」
  与「构建目录残留」不再能合成一个带旧 dll 的安装包，CI 与本地走的是同一条路径。
- **本机构建环境（非仓库改动）**：开启开发者模式——`HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\
  AppModelUnlock` 的 `AllowDevelopmentWithoutDevLicense` 由「不存在」改为 `1`。`flutter pub get` 现在自己
  就能建联接，`tools/windows-build-junctions.py` 不再需要（脚本幂等，留着也无害）。要退回：删掉该
  `AllowDevelopmentWithoutDevLicense` 值即可。

**验证**（本机实测）：

- **联接**：删掉 `.flutter-plugins-dependencies` 以触发 `pub get` 的 `force` 路径 →
  `flutter pub get` 退出码 0，`windows` / `linux` / `macos` 三处 `.plugin_symlinks` 各自重建（windows 21 项），
  条目 `LinkType` 从 `Junction` 变成 `SymbolicLink`（即由 Flutter 自己创建）；随后
  `flutter build windows --release --dart-define=CORE_SHA256=b0225519… --dart-define=APP_ENV=stable
  --dart-define=APP_ASSET_SUFFIX=windows-amd64-setup.exe` **57s 成功**，包内 `bettbox_native.dll` 与
  `libclash/windows/`、`rust/target/release/` 两份 sha256 一致。
- **陈旧 dll**：删掉 `build/windows/x64/plugins/{proxy,flutter_qjs}` 两个残留构建目录（插件移除后已无人引用），
  全树复查无 `proxy_plugin.dll` / `flutter_qjs_plugin.dll`。
- **打包清理**：往 Release 目录放一个探针 `stale_probe_plugin.dll` 后跑
  `dart windows/packaging/exe/package_windows.dart --arch amd64 --env stable`，日志打印
  `Removed stale plugin dll(s) not in the current plugin list: stale_probe_plugin.dll`；ISCC 的压缩清单里
  没有它，12 个在册插件 dll 与 `bettbox_native.dll` / `code_forge.dll` 照常在列，打包成功。

**未决**：

- 安装器仍无 `[InstallDelete]`：升级安装不会清掉安装目录里旧版遗留的 dll，本次只堵住
  「构建目录 → 安装包」这一环。
- 开发者模式是机器级设置，别的机器与 CI 各按自己环境来；CI 以管理员身份运行，本来不需要这一步。

## 38. helper 请求加 nonce：签名消息改 `timestamp:nonce:body`，helper 侧按窗口去重（协议版本 1 → 2）

**文件**：`services/helper/src/rpc.rs`、`lib/common/helper_auth.dart`、`lib/helper/helper.dart`、
`test/common/helper_auth_test.dart`（新增）

**问题**：请求签名只覆盖 `timestamp:version:method:body`，helper 侧仅校验「时间戳在 ±5 s 内」+
HMAC 比对。5 秒窗口内，一个已经抓到的合法帧可以被原样重放，helper 会照常执行（启停内核、
改内核进程优先级）。

**收益边界（先讲清楚）**：命名管道 ACL 放行的是「SYSTEM + Administrators + 应用当前用户」，
而鉴权 key 文件就在同一用户数据目录、同一批主体可读——**能连管道的身份基本都能直接读 key
伪造任意请求**。所以这次加 nonce 挡的是更窄的一条旁路：抓到了已签名帧、但读不到 key
（例如句柄注入/调试器抓帧、而 token 权限又够不到 key 文件）。属于纵深防御，不是堵住主风险；
主风险的收敛仍靠第 23 节的「key 不进注册表 + 管道 ACL 收紧」。

**改动**：

- 签名消息加 nonce：`timestamp:nonce:body`。nonce 必须**进消息**而不只是当字段——只加字段的话，
  抓到的帧照样能原样重放。两侧各留一条固定向量用例（同一个 HMAC 值）钉住格式。
- helper 侧新增 nonce 去重缓存（`HashMap<nonce, ts>`）：登记前先按 5 s 窗口淘汰，规模被压在
  「窗口内请求数」上；另设 8192 条上限，兜住密钥持有者按请求速率灌内存。
- **只在签名通过之后登记 nonce**：反过来做的话，未鉴权的连接可以拿垃圾 nonce 灌缓存，
  把合法请求挤成「重放」。
- nonce 形状校验（非空、≤64 字符、纯 hex），不合法直接 `UNAUTHORIZED`。
- 协议版本 1 → 2：`auth` 多了必填的 `nonce`，旧客户端会先撞 `UNSUPPORTED_VERSION`，比签名失败好定位。
  升级路径不动：既有 TOKEN 握手（`helper.ping` 返回值 ≠ `globalState.coreSHA256` → `checkService()`
  判 `presence` → `registerService()` 重装服务）已覆盖「新 app 对上旧 helper」，代价是升级后首次启动
  需要一次 UAC。
- 时间戳窗口维持 5 s（复核为已足够短，未改）。

**验证**：

- Rust：`cargo fmt --check` 干净；`cargo clippy --all-targets` 无新增告警（只剩既有 `ops.rs:73`
  的 `comparison_to_empty`）；`cargo test` 15/15 通过。
- 固定向量（独立用 python3 `hmac` 算出）：key `0123456789abcdef…`、ts `1700000000`、
  nonce `00112233445566778899aabbccddeeff`、body `2:helper.ping:` →
  `f280c7b7888c7455b6a15f6733be2ce25baa45a901c17686769fa73738428f3e`；Rust 与 Dart 两侧各自断言。
- Dart：`flutter analyze lib test` 无问题；`flutter test` 132/132 通过。
- **端到端 9/9 PASS**（控制台模式 helper + 真实命名管道 `\\.\pipe\Bettbox.Helper.NonceE2E` + 真实 HMAC
  客户端）：正常请求通过；同一帧重放 `UNAUTHORIZED`；时间戳超窗 `UNAUTHORIZED`；空 nonce / 非 hex nonce
  `UNAUTHORIZED`；缺 `nonce` 字段 `INVALID_REQUEST`；错签名 `UNAUTHORIZED`；协议版本 1
  `UNSUPPORTED_VERSION`；换新 nonce 仍通过。
- 本机 artifact 已按新协议重建：`libclash/windows/BettboxHelperService.exe` 与
  `BettboxDevHelperService.exe`（sha256 `6f07a266…`），TOKEN 取当前内核 hash。
- **服务方式（LocalSystem / Session 0）15/15 PASS**：用新 helper 二进制建临时服务
  `BettboxHelperE2E`（`startType=demand`、独立管道 `\\.\pipe\Bettbox.Helper.E2E`、`Environment` 里
  `HELPER_AUTH_KEY_FILE` 指向临时 key 文件、`HELPER_ALLOWED_SID` 为当前用户 SID），跑完整客户端。
  管道 DACL 实测 `D:P(A;;0x12019f;;;SY)(A;;0x12019f;;;BA)(A;;0x12019f;;;S-1-5-21-…-1001)`（无 `AU`/`IU`）；
  `helper.ping` 返回新构建的 TOKEN；helper 日志有 `Auth key initialized`、无 `Failed to read auth key file`、
  无 `falling back to legacy pipe ACL`；nonce / 重放 / 超窗 / 形状 / 协议版本的判定与控制台模式一致。
  这次建服务走的是 §35 的 `service install` 子命令（停 → 删 → 建一次过），卸载走 `service uninstall`
  并连跑两次确认幂等；验完服务与临时文件已删除，现网 `BettboxHelperService`（旧协议）全程未受影响。
- **升级路径实测**：用协议 2 + nonce 的请求打现网正在运行的旧 helper，拿到
  `UNSUPPORTED_VERSION`（应答 `version` 仍为 1）；协议 1 + 错签名仍为 `UNAUTHORIZED`——即新 app 对上
  旧 helper 会让 `helper.ping` 失败 → `checkService()` 判 `presence` → 触发重装服务。
- **应用侧重装服务的端到端实测（2026-10-10，见 `stage-log.md` §113）**：把现网服务删掉、按回退目录里的
  协议 1 helper 重建并启动（协议 2 的 `helper.ping` 打过去回 `UNSUPPORTED_VERSION`），再在运行中的应用里
  点「启动开关」。应用 2 s 内跑完 `registerService()`：静默提权执行 `helper.exe service install`，
  服务 binPath 回到安装目录的新 helper、`Environment` 四项被重写、`_waitForHelperHealthy()` 通过，
  随后起内核——`helper.ping` 返回新 TOKEN `68667b34…`，helper 与内核 PID 都换新，7890 重新监听，
  系统代理与出站（`204` / 0.16 s）恢复。这条把「新 app 对上旧 helper → 重装服务」从探针级补到了
  真实应用级，且未出现重装循环。
- **现网实例升级实测（2026-10-10）**：`Documents\Bettbox` 从协议 1 升到协议 2，四个文件全部换新
  （`data/app.so` `349d3777…` 含 `X-Nonce`、helper `6f07a266…`、内核 `68667b34…`）；升级后现网 helper
  协议 2 验证 9/9，helper 日志出现 `Received core.start request […]`（ID 格式为 Dart 侧的 `微秒-随机hex`），
  即新 app 用协议 2 驱动新 helper 起了内核；`curl --proxy 127.0.0.1:7890 http://cp.cloudflare.com/generate_204`
  → 204（0.1~0.3s，直连对照 0.5s）。安装器自己用 `sc config binPath=` 换的 helper，所以这次没走
  「TOKEN 不一致 → 重装服务」那条路（该路径的应用侧实测见本节上一条）。因 `autoRun=false`，升级后代理需手动点一次
  总开关才恢复（应用既有设计）。

**未决**：

- 升级现网实例用的回退件（上一个安装包 + 四个配套文件）留在 `Documents\Bettbox-rollback\`，确认新版无问题后可删。
- `setup.dart windows --out helper` 会先跑 `build core`，本次因此重编了本地内核
  （`libclash/windows/BettboxCore.exe` 的 hash 由 `b0225519…` 变为 `68667b34…`）。Go 构建不可复现，
  下次发布构建按 app 路径走一遍即可，helper TOKEN 与 `CORE_SHA256` 会一起重算。

---

## 39. 扫码页权限：未授权时不再自行判定「拒绝」，改由 mobile_scanner 申请系统授权

**文件**：`lib/pages/scan.dart`

**问题**（用户报告）：Android 权限管理里把相机权限设为「每次使用时询问」时，应用内扫码弹不出系统授权框，
只显示「相机权限被拒绝」；只有设成「使用时允许」才能扫码。

**原因**：`ScanPage` 进入时先用 `AppPlugin.hasCameraPermission`（即 `checkSelfPermission`）自行判定权限，
未授权就置 `_permissionDenied = true` 并直接渲染拒绝视图，**从不调用** `MobileScannerController.start()`。
而 Android 的 `checkSelfPermission` 只能区分「已授权 / 未授权」，未授权既可能是从未申请、也可能是用户拒绝过；
mobile_scanner 的授权申请恰好发生在 `start()` 内部（原生 `request` → `ActivityCompat.requestPermissions`），
于是这条自行判定把申请入口整个跳过了：只要权限不是「已授权」，系统授权框永远不会出现。

**改动**：

- 「是否被拒绝」改为只以 `start()` 的结果为准（`controller.value.error == permissionDenied`）：未授权时照常
  调用 `start()`，由它弹出系统授权框；用户允许则起相机，拒绝才进拒绝视图。
- `MobileScanner` 不再随 `_permissionDenied` 卸载：scanner 始终挂载，权限被拒时由一层拒绝视图盖住。
  `start()` 要求 widget 已 `attach`，原先「先卸载 → 再挂载 → 等一帧」的写法不仅多一次黑屏，恢复路径上
  残留的 `permissionDenied` 错误状态还会被 errorBuilder 重新消费并 `controller.stop()`，把刚起来的相机
  关掉（实测表现：拒绝后在系统设置里打开权限、回到应用，界面已是扫码视图但预览全白，相机在打开 1 秒后被关闭）。
- errorBuilder 里的状态回写与 `stop()` 加 `_starting` 守卫：`_ensureCameraStarted` 在途时不打断它，
  权限状态统一由 `start()` 返回后结算。
- 处于拒绝视图时重新进入（或从系统设置回来）先查一次真实权限，仍未授权就保持拒绝视图、不再重复弹框；
  已授权则直接重启相机。
- 删掉 `_permissionChecking` 的「黑屏检查态」：scanner 未初始化时本身渲染黑底，观感一致。

**验证**：`flutter analyze lib test` 无问题；`flutter test` 132/132 通过。

Android 模拟器（`bb_rust_verify`，x86_64，Android 16 / API 36，1080×2400）实机 A/B：

| 场景 | 1.19.15（改前） | 本次 debug 包（改后） |
| --- | --- | --- |
| 全新安装（`CAMERA granted=false`）进入「配置 → 添加配置 → 二维码」 | 直接显示「Camera Permission Denied」，无系统弹框 | 弹出系统授权框（使用时允许 / 仅这一次 / 不允许） |
| 选「仅这一次」 | — | 相机预览正常（虚拟场景） |
| 已拒绝一次（`USER_SET`，对应「每次使用时询问」）再进扫码页 | — | 授权框再次弹出 |
| 选「不允许」 | — | 显示拒绝视图 |
| 拒绝视图下切后台再回前台 | — | 保持拒绝视图，不再反复弹框 |
| 拒绝后切后台 `pm grant` 授予权限（进程未被杀）再回前台 | — | 拒绝视图自动换成实时预览（初版实现此处预览全白，相机被 errorBuilder 停掉） |

**未决**：

- 未在设备上重跑「识别成功 → 进导入页」那一步：模拟器虚拟场景无法把相机对准二维码（与 §8 同一限制），
  本次也未改动 barcode 订阅与 `_handleBarcode`。

**真机实测确认（2026-10-10）**：用户在自己的 arm64 真机上安装本轮产出的包，反馈「测试通过」——相机权限
不再是「使用时允许」时也能弹出系统授权框并正常扫码。模拟器上无法覆盖的 MIUI/HyperOS 系「每次使用时询问」
这一条随之关闭，本条不再挂「未在真机验证」。

**arm64 安装包（本机产出，不入库）**：`Bettbox-1.19.15-android-arm64-v8a-scanfix.apk`（release，53.9 MB）与
`Bettbox-1.19.15-android-arm64-v8a-scanfix-debug.apk`（debug，116 MB），均为 arm64 单 ABI。
本机没有 release keystore（`android/app/keystore.jks` 与 `local.properties` 的签名项都不存在），所以 release 包
按 `build.gradle.kts` 的既有回退用 **debug key** 签名（`CN=Android Debug`），**无法覆盖**官方包（官方包是
release key 签的，同 versionCode 会报签名冲突）；debug 包名为 `com.appshub.bettbox.debug`，可与官方版并存。
包内 `libclash.so` 是本机 Go 1.26.5 重编的（官方是 CI 的 go1.25.14），内核源码相同（`core/` 自 2026-10-06 未改）、
体积大 ~10 MB；Android 侧不校验内核 hash（`coreSHA256` 只用于 Windows 的 helper ping），无功能影响。

---

## 40. 安装器改调 helper 子命令；helper 被停后不再被崩溃恢复策略自动拉起

**文件**：`windows/packaging/exe/inno_setup.iss`、`services/helper/src/cli.rs`、`services/helper/src/ops/service.rs`、
`services/helper/src/service/windows.rs`　**测试**：`services/helper` 单测（子命令解析 2 项）

**问题**（第 35 节的遗留未决）：安装器仍自己拼 `sc stop` / `sc config` / `sc create` / `sc start` / `sc delete` /
`schtasks /Delete`，与应用侧已经改掉的写法不一致，失败时也只剩一个退出码。

**顺带发现并修掉的真问题**：helper 被停掉后会被自己的崩溃恢复策略重新拉起来。停止处理只做 `hub::stop()` +
`process::exit(0)`，从不向 SCM 报 `SERVICE_STOPPED`，SCM 因此记成「意外终止」（`sc query` 的
`WIN32_EXIT_CODE` = 1067 `ERROR_PROCESS_ABORTED`），第 35 节配的 `FailureActions`（5s/10s/30s 各重启一次）
随即生效。本机实测（一次性探测服务 `BettboxB1Probe`）：`service stop` 后 `sc query` 连续 6 秒 STOPPED、
第 7 秒变回 RUNNING。安装器要在覆盖 helper.exe 之前让它真的停下，而「停掉 5 秒后又自己起来、正好落在文件
复制中间」很可能就是真机那次「安装阶段卡死」（§96/§98，此前未定位）的成因。

**改动**：

- helper 新增两个服务子命令：`service stop`（幂等：服务不存在或已停都算成功）与 `service config`
  （服务已存在时只 `ChangeServiceConfigW` 改 binPath 与启动类型，**不删服务**，`Environment`——key 文件
  路径与管道 ACL——因此保留；服务不存在时按 `service install` 的方式建）。`install` 里重复的「建服务
  参数」与「启动并等 RUNNING」抽成 `service_info()` / `start_and_wait()` 供三者共用。
- `service/windows.rs`：停止处理在 `hub::stop()` 之后先向 SCM 报 `Stopped` 再退出；状态句柄经静态槽
  交给控制线程（`ServiceStatusHandle` 本身是 Send+Sync）。
- 安装器 `[Code]` 新增 `RunHelperCommand()`（请求 JSON 与结果都走文件，和 `lib/common/system.dart` 同一条
  路；只把结果里的 `"ok": true` 当成功）与 `StopHelperForUpgrade()`；`ForceKillProcesses` /
  `RegisterHelperService` / `UnregisterHelperService` / `UnregisterTaskScheduler` 全部改调
  `service stop` / `service config` / `service uninstall` / `task unregister`，`sc` 与 `schtasks` 从安装器里消失。
- `StopHelperForUpgrade` 先试 `service stop`，失败（更早的 helper 不认这个子命令）才退回
  `service uninstall`（停 + 删服务）：只停不删的话服务会被恢复策略拉起，删掉的服务没法被拉起来，
  服务由 `ssPostInstall` 的 `RegisterHelperService` 重建。
- 卸载流程里服务的注销与计划任务的删除从 `usPostUninstall` 移到 `usUninstall`：这两步现在要调
  `{app}\helper.exe`，而 `usPostUninstall` 时该文件已被删除。

**验证**（本机实测）：

- Rust：`cargo test --features windows-service` 17 项全过；`cargo fmt --all --check` 干净；带与不带
  `windows-service` feature 的 `cargo clippy --all-targets -- -D warnings` 都无告警（`TOKEN` 要给值，
  见第 35 节）。
- **提权后的功能路径**（探测服务 `BettboxB1Probe`，机器上原有的 `BettboxHelperService` 与 `\Bettbox` 任务
  全程未被触碰）：`service install` → RUNNING、binPath = 运行中的 helper、`AUTO_START`、`Environment`
  是 `REG_MULTI_SZ`；重装一次 → 仍 RUNNING；`service stop` → STOPPED；`service config` → RUNNING 且
  `Environment` 逐字保留；服务已在跑时再 `service config` → ok；`service uninstall` → `sc query` 1060；
  对不存在的服务 `service stop` / `service uninstall` → ok（幂等）；`service config` 的服务不存在分支
  → 服务被建出来，binPath 与 `AUTO_START` 都对。
- **停止不再被拉起**：同一探测服务 `service stop` 后每秒查一次 `sc query`，连续 12 秒都是 STOPPED
  （修复前第 7 秒变回 RUNNING）。
- **非提权路径**：`service stop` / `service config` 对已存在的服务 → `ACCESS_DENIED` / osError 5；用法
  错误与未知子命令 → 退出码 2（usage 串已更新）；请求文件缺失 → 退出码 3 + `REQUEST_READ_FAILED`；
  请求内容非法 → `INVALID_REQUEST`；无参数 → 1063（与改动前一致）。
- **安装器**：`dart run windows/packaging/exe/package_windows.dart --arch amd64` 渲染 + ISCC 编译通过
  （28.3s，只剩既有的 `ChineseSimplified.isl` 缺消息告警）；另用一次性脚本渲染模板，确认 `[Code]` 里的
  JSON 字面量替换正确（`'{"serviceName":"BettboxHelperService","startType":"auto"}'`、
  `'{"taskName":"Bettbox"}'`）。

**真机安装/升级实测（2026-10-11，现网 `Documents\Bettbox`，两次升级）**：

- 构建链路（本机环境的两处坑，均与本改动无关）：`dart setup.dart windows --arch amd64` 会抛
  `FormatException: Unexpected extension byte`——`setup.dart:164` 的 `exec` 把子进程输出按 UTF-8 解码，
  而本机子进程吐 GBK。第一层是 `C:\Users\bypassnro\tools\flsdk\flutter\bin` 原先不在 PATH 上，
  `clean distributor` 调不到 `flutter`（子进程的中文「不是内部或外部命令」被当 UTF-8 解）；
  **2026-10-11 把该目录加进持久化用户 PATH 后**，`flutter_distributor` 能被激活、流程走到 `run windows`，
  但**第二层仍在**：`flutter_distributor run windows`（内部跑 `flutter build windows`）的输出同样含非
  UTF-8 字节，又卡在 `setup.dart:164`。另外 `--out app` 分支里 `Build.buildHelper` 又**没有被 await**，
  异常退出会把它正在跑的 cargo 构建一起带走（表现为 helper 产物没更新、日志里只有
  `Compiling helper` 没有它自己的 `Finished`）。改用可用的那几步手工串起来：
  `--out core-only` → 手工 `cargo build --release --features windows-service`（`TOKEN` = 内核 sha256）
  → 复制到 `libclash/windows/` → `--out config` → `flutter build windows --release
  --dart-define=CORE_SHA256=<同一 hash>` → `package_windows.dart --arch amd64`。三处 hash 一致：
  内核 `db80e8ec…`、helper `04a0ac7c…`、`data/app.so` 里含同一串。
- **升级（旧 helper → 新 helper，走回退分支）**：Setup 日志出现
  `helper did not report ok: service stop (exit 2)`（旧 helper 不认该子命令），随后**没有**任何
  `service uninstall` 的失败记录（即它 ok）。1.2 秒后 `BettboxHelperService.exe` 落盘，无占用错误。
  1 秒采样时间线：`20:06:37`~`20:06:40` 服务不存在、helper 进程 `none`（**复制窗口内没有任何 helper
  进程**，恢复策略无从拉起），`20:06:41` 服务 RUNNING（新 helper，PID 45260）。`Environment` 按预期为空
  ——这一跳走的是删服务分支，由应用下次启动补齐。
- **再跑一次同一安装器（盘上已是新 helper，走就地分支）**：日志里**没有**任何
  `helper did not report ok`；时间线 `20:09:55` 服务 STOPPED 并连续保持到 `20:09:58`（此时
  `helper.exe` 正被覆盖），`20:10:00` **同一个服务**重新 RUNNING（PID 9328），`Environment` 的 4 条
  **逐字保留**。这正是「停得住」那条修复在真机上生效的样子：修复前 STOPPED 会在第 5 秒被恢复策略拉起，
  正好落在文件复制中间。
- **恢复**：升级后应用 `registerService()` 自动重发 `Environment`（4 条）、内核起、`7890` 监听、
  `ProxyEnable=1`、经代理 `generate_204` 返回 204（0.12s）；UI 显示运行中、网络检测为境外出口 IP。
  注意**不能**说成「`autoRun=false`，所以必须手点总开关」：`AppController._initStatus` 在
  `hasProfile && (isStart || autoRun)` 时就会自己 `updateStatus(true)`——本轮重装后应用启动约 20 秒内
  内核就自己起来了（第一次升级时是点了总开关才起，两次都落在这条判定里，但触发时机没细究）。
- 另用探测任务验证 `task register` / `task unregister`（含幂等），机器上真实的 `Bettbox` 任务与
  `BettboxHelperService` 服务全程未被触碰。

**真机卸载/重装实测（2026-10-11）**：

- 卸载器（`unins000.exe /SILENT /SUPPRESSMSGBOXES /NORESTART`）：日志 `Uninstallation process
  succeeded` / `Removed all? Yes` / `Need to restart Windows? No`。1 秒采样：`20:27:07` 服务 STOPPED、
  `20:27:09` 应用被结束、`20:27:10` 服务（`sc query` 1060）、计划任务 `\Bettbox`、安装目录**同时**消失
  ——即 `usUninstall` 里的 `task unregister` 与 `service uninstall` 确实跑在 `{app}` 被删之前，且都成功
  （这两个删除动作在 `.iss` 里只此一处，别处不会删服务或任务）。数据目录
  `%APPDATA%\Catapult291\Bettbox` 完整：`config.yaml`、3 个订阅、两个 key 文件逐字节一致，只有
  `core_listener_running` 转 false 与系统代理快照被清（应用正常停止行为）。
- 「是否删除用户数据」弹框在 `/SUPPRESSMSGBOXES` 下**仍然弹出**（约 15 秒后按默认「是」继续）：
  `CleanUserData` / `CleanRegistry` 只删 `com.appshub` 那套旧路径与旧键，本机都不存在，两种答案等效。
- 卸载过程中应用曾把 helper 重新拉起一次（采样里 helper PID 变过一次），随后被 `service uninstall`
  清掉；最终态正确。
- **卸载会清掉 Inno 记录的安装路径**：紧接着重装时安装器落回 `DefaultDirName` = `{autopf64}\Bettbox`
  （`C:\Program Files\Bettbox`），不再回到用户原来的 `Documents\Bettbox`。这不是本次改动引入的
  （`DefaultDirName` 一直是 `{autopf64}`），但「卸载再装」会换目录，要留在原处得显式传 `/DIR=`。
  按 `/DIR=C:\Users\bypassnro\Documents\Bettbox` 重装后：服务 binPath 指回原处且 `AUTO_START`；
  应用启动时自动重发 `Environment`（4 条）、重建开机任务 `\Bettbox`（指向原路径）、拉起内核，
  `7890` 监听、`ProxyEnable=1`、经代理 204。

**未决**：

- 卸载器只跑过「带数据清理」的那一支（`/SUPPRESSMSGBOXES` 下默认「是」），而那两个旧路径本机不存在，
  所以「真的删掉用户数据」的分支没有被实际数据覆盖过；「选否」的分支也没单独跑（代码上是跳过两步清理）。
- 从 1.19.15 升到 1.19.16 这一跳，`service stop` 会被旧 helper 拒绝，走的是 `service uninstall`
  （删服务）分支：服务 `Environment` 因此在升级后为空（实测确认），helper 会拒绝所有请求，直到应用
  下次启动重新下发（`registerService` 会自动走到，实测确认）。中间窗口里管道 ACL 是旧版的宽松值，但
  helper 无 key 会拒绝一切请求，没有实际暴露面。
- 卸载时若 `{app}\helper.exe` 已被用户手工删掉，服务与计划任务都不会被注销（`RunHelperCommand` 直接跳过）。
- 应用侧仍有只读的 `sc query`（`lib/common/system.dart` 三处）、`reg query` 一处，以及 `launch.dart` 的
  `schtasks /Query`；`system.dart` 的 `stopHelperService()` 还有一条仅 dev 走的 `sc stop` 兜底。
  这些都是读取或 dev 专用路径，本次未动。

---

## 41. 构建脚本：子进程输出解码容忍非 UTF-8 字节，不再中断整个 `setup.dart`

**文件**：`setup.dart`　**测试**：`test/setup_exec_decode_test.dart`（新增，2 例）

**问题**（第 40 节记的「本机环境的两处坑」之一）：`Build.exec` 把子进程输出直接交给严格 UTF-8 解码
（`utf8.decode(data)`）。Windows 子进程会吐系统代码页字节——`flutter_distributor run windows` 内部跑的
`flutter build windows` / MSBuild 的中文本地化消息是 CP936——一旦字节不是合法 UTF-8，`FormatException`
就从流监听器逃出去、直接终止整个 `setup.dart` 流程（实测退出码 255），后面的构建步骤全部不执行。
第 40 节那次真机验证因此只能把 core / helper / 原生库几步手工串起来跑。

**改动**：`Build.exec` 改用带 `allowMalformed` 的**流式**解码器
（`static const outputDecoder = Utf8Decoder(allowMalformed: true)`，`stdout`/`stderr` 都
`transform(outputDecoder)`）。非法字节降级为替换字符而不是抛异常；用流式转换器而非逐块
`utf8.decode(data, allowMalformed: true)`，是因为后者会把被 chunk 边界拆开的多字节字符解成乱码。

**验证**（本机实测）：

- 临时探针经真实 `Build.exec` 跑一个往 stdout 写 CP936「中文」原始字节（`D6 D0 CE C4`）的 pwsh
  子进程：修复前退出码 255 + `FormatException: Missing extension byte`（栈顶在 `setup.dart` 的
  `utf8.decode`），修复后退出码 0、其余输出正常。探针用后即删。
- `test/setup_exec_decode_test.dart` 锁住两条性质：非 UTF-8 字节降级为替换字符不抛异常；逐字节喂入时
  跨块的多字节字符仍能正确还原（2/2 通过）。
- `flutter analyze setup.dart test/setup_exec_decode_test.dart` 无问题。

**未决**：

- 解码只是不再崩，CP936 字节仍按 UTF-8 解成替换字符：本机 Windows 构建日志里的中文本地化消息会是
  乱码（英文输出不受影响）。真要可读，需要按控制台代码页解码（`dart:convert` 不带 GBK，得引依赖）。
- `--out app` 分支里 `Build.buildHelper(target, token!)` 与 `_buildDistributor(...)` 都没有 `await`：
  解码崩溃时会把正在跑的 cargo 构建一起带走（第 40 节记的现象）。解码修掉后它不再引发崩溃，但仍是
  独立隐患，本次未动。**（2026-10-11 起由第 42 节闭环）**

---

## 42. `setup.dart` 的 `--out app` 分支补上缺的 `await`：helper 构建不再被后续步骤带走

**文件**：`setup.dart`

**问题**（第 41 节未决第 2 条）：`--out app` 分支里 `Build.buildHelper(target, token!)` 与三处
`_buildDistributor(...)`（windows / android / macos；linux 那处本来就 `await` 了）都是发射后不管，
流程不等这些子进程结束就继续往下走。第 40 节真机验证时，解码异常在 `clean distributor` 处终止进程，
把仍在跑的 cargo helper 构建一起带走——表现是 helper 产物没更新、日志里只有 `Compiling helper`
没有它自己的 `Finished`。

**改动**：这四处补 `await`，`--out app` 现在是严格串行：core → helper → Rust 原生库 → distributor
（内部 `flutter clean` / `flutter pub upgrade` / `dart pub global activate` → `flutter_distributor
package`）。子步骤失败也沿 `execute` → `run` → `main` 正常抛出，而不是变成 `await` 之外的未捕获异步
错误。

**验证**（本机实测，假工具链 A/B）：在 `%TEMP%` 下搭一份只有目录骨架（空 `core/`、`services/helper/`、
`rust/`、`plugins/flutter_distributor/packages/flutter_distributor/`）加一份复制来的
`.dart_tool/package_config.json` 的临时工程，PATH 前置一组假 `go` / `cargo` / `flutter` / `dart` /
`flutter_distributor`（`.bat`，各自往同一个日志追加开始/结束行；假 cargo 在 `services/helper` 下睡
8 秒、在 `rust` 下睡 1 秒），用真实 Dart 跑真实 `setup.dart windows --arch amd64 --out app`，只比较
修复前（`49d0feb` 的 `setup.dart`）与修复后的日志行序：

- 修复前：`cargo-start …\rust` 与 `cargo-start …\services\helper` 同时出现；`cargo-end …\rust` 之后
  流程就进了 distributor（`flutter clean` → `flutter pub upgrade` → `dart pub global activate` →
  `distributor-start`），helper 的 `cargo-end` 落在 `distributor-start` **之后**——流程在 helper 构建
  还在跑时就往下走了，这正是第 40 节「异常一出就带走 helper 构建」的成因。
- 修复后：helper 的 `cargo-start` / `cargo-end` 成对完成后才出现 `cargo-start …\rust`，两个 cargo
  都结束后才 `distributor-start`，退出码 0。
- 假工具链只跑在 `%TEMP%` 的临时工程里，本仓库工作区 `git status` 无变化。
- `flutter analyze setup.dart` 无问题。

**未决**：本次没有用真实工具链跑整条 `--out app`（真 `go` / `cargo` / `flutter build windows` /
ISCC），所以「解码 + 串行两处修好后整条链能一次跑通」仍是推断而非实测；上面 A/B 只证明串行顺序
这一条性质。**（已由第 43 节闭环：真机链路跑通，两处修复都被证实）**

---

## 43. vendored `flutter_app_builder` 的版本号改走 `--build-name` / `--build-number`

**文件**：`plugins/flutter_distributor/packages/flutter_app_builder/lib/src/builders/app_builder.dart`

**问题**：`flutter_distributor` 0.3.7 的 `AppBuilder.build()` 把 pubspec 版本号当
`--dart-define FLUTTER_BUILD_NAME=1.19.15 --dart-define FLUTTER_BUILD_NUMBER=2026101001` 传下去，而这两个
名字被 Flutter 当保留名（`FlutterCommand._ensureReservedDartDefineIsUnset`）：本机 Flutter **3.47.2** 直接报
`BuildError: FLUTTER_BUILD_NAME is used by the framework and cannot be set using --dart-define or
--dart-define-from-file`，整条 `dart setup.dart windows --out app` 在 `flutter build` 这一步就断掉。CI 固定
Flutter **3.44.9**（`.github/workflows/build.yaml`），而 CI 的 android 腿走的就是同一条 distributor 路径
（`dart setup.dart android`）且一直绿——差异来自本机 SDK 比 CI 新，不是这两处改动引入的。

**改动**：换成框架的正式入口 `--build-name=$appBuildName` / `--build-number=$appBuildNumber`。值不变，同名
dart-define 改由框架自己注入，语义等价。

**验证**（本机实测，真实工具链）：`dart setup.dart windows --arch amd64 --out app`（21:45:58 起，95.8s）
**退出码 0**。日志里程碑：`run go mod tidy` → `run build core` → `run build helper`（打印出自己的
``Finished `release` profile [optimized] target(s)``）→ `run build rust libs` → `run clean distributor` →
`run upgrade distributor` → `run get distributor`（`Activated flutter_distributor 0.3.7`）→ `run windows` →
`✓ Built build\windows\x64\runner\Release\Bettbox.exe` →
`Successfully packaged dist//Bettbox-1.19.15-windows-amd64-setup.exe` → `SETUP_EXIT=0`。

- 同一份日志顺带证实了前两处改动：全程 0 处 `FormatException`（第 41 节的解码修复），helper 的 cargo 在
  distributor 之前就打印了自己的 `Finished`（第 42 节的 `await` 修复）。
- 语义等价有直接证据：`frontend_server` 的编译命令行里仍带
  `-DFLUTTER_BUILD_NAME=1.19.15 -DFLUTTER_BUILD_NUMBER=2026101001`，即框架按 `--build-name` /
  `--build-number` 注入了同名 dart-define。
- 产物：`dist/Bettbox-1.19.15-windows-amd64-setup.exe`（41,292,575 字节，sha256 `1b7031b2…`；本次是
  `APP_ENV=pre`、内核 hash `d7fb09f4…`）。`dist/` 里原先那份（sha256 `652b849e…`）已备份到 `%TEMP%`。
- `go mod tidy` 会把 `core/go.mod` 的行尾写回 CRLF（`git status` 显示被改、`git diff` 为空），已
  `git checkout -- core/go.mod` 抹掉。

**CI 实测（2026-10-11，`2f7ee4e` 推送后手动 `workflow_dispatch` 跑 `build.yaml`）**：`build`
38144957875、`android-device` 38144948064、`rust` 38144948051 三个 run 在该提交上**全部
completed / success**（`release` job 因 `if: startsWith(github.ref, 'refs/tags/v')` 被跳过，未发版）。

- android 腿走的就是这条 distributor 路径，日志里实际执行的命令行是
  `flutter build apk --target-platform android-arm64 --dart-define=APP_ASSET_SUFFIX=android-arm64-v8a.apk
  --dart-define=APP_ENV=stable --verbose --split-per-abi --build-name=1.19.15 --build-number=2026101001`
  （Flutter 3.44.9），随后 `Successfully packaged dist//Bettbox-1.19.15-android-arm64-v8a.apk`——
  即 CI 上跑的就是本节的写法，`--dart-define FLUTTER_BUILD_NAME` 已消失，3.44.9 接受
  `--build-name` / `--build-number`。
- 该腿命令是 `dart setup.dart android --arch arm64 --env stable`（第 42 节改的 `--out app` 分支），
  所以第 42 节的 `await` 也随这次 CI 一起被跑过。

**未决**：

- ~~本机 Flutter 3.47.2 与 CI 固定的 3.44.9 的版本差仍在，后续还可能有别的行为差异。~~
  已于第 44 节关闭：本机 SDK 切到 3.44.9，版本收敛到 `pubspec.yaml` 单一来源。
- `push` 到 main 只触发 `rust` 与 `android-device`（后者用 `--out config`，不碰 distributor）；
  要跑 `build.yaml` 得靠 `v*` tag 或手动 dispatch。

---

## 44. 本机 Flutter 对齐 CI 的 3.44.9；版本收敛到 pubspec 单一来源

**文件**：`pubspec.yaml`、`.github/workflows/build.yaml`、`.github/workflows/android-device.yaml`。
机器级、不入库的改动：`C:\Users\bypassnro\tools\flsdk\flutter`（Flutter 的 git checkout）从 3.47.2 切到 3.44.9。

**问题**：第 43 节留下的唯一已知风险——本机 Flutter 3.47.2 比 CI 固定的 3.44.9 新，行为差异会先在本地暴露。
已经兑现过一次：`--dart-define FLUTTER_BUILD_NAME` 在 3.47.2 上直接报错、在 3.44.9 上被接受（第 43 节）。

**改动**：

- 本机 SDK 就地切版：`git checkout 3.44.9`（该仓库自带 1120 个 tag，3.44.9 已在本地，不必重新克隆）。
  首跑自动重下 Dart SDK（3.13.2 → 3.12.2）并重建 flutter 工具，116s。切回：`git checkout stable`。
- `pubspec.yaml` 的 `environment` 加 `flutter: '3.44.9'`（精确 pin）。
- 两个 workflow 的 `flutter-version: '3.44.9'` 改成 `flutter-version-file: pubspec.yaml`：版本只写一处，
  本机 SDK 不匹配时 `flutter pub get` 当场失败，而不是先跑出不同行为。`flutter-action` 会自行装它需要的 `yq`。

**顺带查出的真实漂移**：切版后 `flutter pub get` 改动了 `pubspec.lock` 的 5 条，方向全是**降级**——
`intl` 0.20.3→0.20.2、`matcher` 0.12.20→0.12.19、`meta` 1.19.0→1.18.0、`test_api` 0.7.12→0.7.11、
`vector_math` 2.4.2→2.2.0（3.44.9 对这几个是指定版本的 pin）。查历史，这 5 条是 `666d831`（2026-09-12）
一次本机 `pub get` 顶上去的。也就是说：**仓库里的锁文件从 9 月起就是 3.47.2 侧的解析结果，与 CI 不一致**，
CI 每次 `flutter pub get` 都在 runner 里静默把这 5 个降级重解，CI 构建实际用的并不是仓库锁文件写的那版。
切版后锁文件回到 3.44.9 侧，二次 `pub get` 不再产生改动。

**验证**（本机实测，Flutter 3.44.9 / Dart 3.12.2）：

- `flutter pub get` 幂等；工作区只剩本节这 4 个文件的改动。
- `flutter analyze lib test` → `No issues found!`。
- `flutter test` → **134/134 全过**。
- `flutter build windows --debug` → `✓ Built build\windows\x64\runner\Debug\Bettbox.exe`（445s，即本机出包
  链路在 3.44.9 上跑得通；`dist/` 里的交付件未被触碰）。
- 护栏生效：另建一个 pubspec 写 `flutter: "3.44.9"`，在本机 3.47.2 上跑 `pub get` 直接失败——
  `Because pintest requires Flutter SDK version 3.44.9, version solving failed.`

**CI 验证（2026-10-11，`03bc022` 推送后手动 dispatch `build.yaml`）**：`build` 38148779867、
`android-device` 38148769870、`rust` 38148769872 三个 run **全部 completed / success**（`release` job 仍因
非 tag 被跳过、未发版）。

- `build` 三条腿（windows amd64 / android arm64 / android universal）日志里出现的 Flutter 路径都是
  `3.44.9-x64-6b182d2c7585eba26d4edce0f97630effd256c33`（`6b182d2c` 就是 3.44.9 的发布提交），全日志内
  **没有任何别的 stable 版本号**——即 `flutter-version-file: pubspec.yaml` 确实解析成了 3.44.9。
- Windows runner 上 `flutter-action` 按文档自装了 `yq`（`choco install yq` → yq 4.54.1）；这是该写法在
  Windows 上的前置条件，已确认不是拦路点（Linux runner 上这一步 skipped）。
- 三条腿的 `flutter pub get` 输出都是 `Got dependencies!`，而不是 `Changed N dependencies!`——说明仓库里的
  `pubspec.lock` 现在就是 CI 侧的解析结果，锁文件漂移确实修掉了。
- `android-device` 的模拟器集成测试 **4 tests passed**；`build` 上传的 artifact 为
  `Bettbox-1.19.15-windows-amd64-setup.exe`（39,587,725B）与 `Bettbox-1.19.15-android-arm64-v8a.apk`（50,844,659B）。

**未决**：

- 本机与 CI 仍有 JDK 差（本机 21.0.2，CI temurin 17）与 Go 差（本机 1.26.5，CI 1.25.x）；NDK 已一致
  （项目 pin `28.2.13676358`），Rust 由 `rust-toolchain.toml`（1.98.0）钉住。

---

## 45. 服务卸载入口留在安装器侧：应用侧不新增（结论，无代码改动）

**文件**：无（仅结论记录）。

**问题**（第 35 节引入 helper 子命令时留下的开放问题，见 `.grok/stage-log.md` §107 未决 / §117 B②）：
应用侧没有任何调用 `service uninstall` 的入口——Dart 侧只调 `service install`
（`lib/common/system.dart` 的 `_configureHelperService`）与 `task register` / `task unregister`，
卸载服务目前只有安装器（第 40 节）和手工诊断会用。

**结论**：设计如此，应用侧不新增卸载服务的入口。

**依据**：

- **运行期删服务会直接断掉内核托管**：helper 服务就是内核的托管者（内核由 `BettboxHelperService.exe`
  拉起），应用运行中删掉它，正在跑的内核就失去托管者；而用户关掉总开关时服务仍需保留，否则每次开机
  都要重新提权建服务。
- **真正的卸载归安装器**：卸载器在 `usUninstall` 里调 `helper.exe service uninstall`（第 40 节，真机实测
  服务、计划任务、安装目录同时消失）。应用被卸载时它已不在，任何应用侧入口都用不上。
- **应用侧的「重装/修复」已被 `service install` 覆盖**：helper 的 `install()` 就是
  「停 → 等真的停下 → 删 → 等真的消失 → 建 → 写 `Environment` → 配恢复策略 → 拉起」
  （`services/helper/src/ops/service.rs`），已包含卸载那一半。触发点也齐：helper 不健康、服务
  `Environment` 里残留旧版明文 key、新 app 对上旧 helper（`helper.ping` 失败 → `checkService()` 判
  `presence` → `registerService()`）都会走到它，其中「新 app 对旧 helper」已实测。
- **与计划任务的不对称是刻意的**：开机自启（`registerTask` / `unregisterTask`）是用户可切换的选项，所以
  成对；服务不是用户可切换项，因此只有安装一侧。

**未决**：无。本节与第 40 节共同关掉第 35 节遗留的两条未决（安装器写法、应用侧入口）。

---

## 46. helper CLI 端到端联调进 CI（新增 workflow `helper-e2e`）

**文件**：`lib/common/helper_cli.dart`、`lib/common/system.dart`、`test/helper_cli_e2e_test.dart`（新增）、
`test/common/helper_cli_test.dart`、`.github/workflows/helper-e2e.yaml`（新增）
　**测试**：协议单测新增 4 项（假 launcher）、端到端用例新增 3 项（未设 `BETTBOX_E2E_HELPER` 时整组跳过）

**问题**（第 35 节遗留，见 `.grok/stage-log.md` §107 未决 / §117 B③）：helper 子命令的端到端联调
当时只是一次性 `flutter test`——跑完即删、未入库。它要管理员权限（建服务、注册计划任务）与仓库里已
构建的 release helper，所以没进 CI。结果是「Dart 侧 → 提权 → `helper.exe` → SCM / Task Scheduler →
结果文件 → Dart 侧」这条链只有人工跑过的证据：常规用例集（helper 的 `cargo test` 单测 + `flutter test`）
即使被碰坏也不会红。

**改动**：

- **协议本体抽出来，改成可注入的**：`helper_cli.dart` 新增 `runHelperCommand()`，helper 路径、临时
  目录与 launcher（启动提权子进程）都作参数；`system.dart` 的 `_runHelperCommand` 只提供应用侧的
  `appPath.helperPath` / `appPath.tempPath` / `runas`，行为不变。协议因此既能用假 launcher 单测，
  也能接上真实提权与真实 `helper.exe` 跑端到端。
- **端到端用例入库**：`test/helper_cli_e2e_test.dart` 走生产路径（真实 `windows.runas` +
  `quoteWindowsArguments` + 结果文件轮询）真建一次计划任务与服务，并用 `schtasks /Query /XML`、
  `sc query` 与命名管道回读交叉核对，另覆盖重装的「停→删→建」替换路径与两次注销/卸载的幂等。
  探针名字带时间戳、断言中途失败也有兜底清理；请求/结果文件放在带空格与非 ASCII 的临时目录里，
  顺带把「路径很刁钻时引号还对不对」压进这条用例。未设 `BETTBOX_E2E_HELPER` 时整组跳过，常规
  `flutter test` 不受影响。
- **新增 workflow `helper-e2e`**：windows-2022 上构建带 `windows-service` 的 release helper → 装
  Flutter（`flutter-version-file: pubspec.yaml`）→ 提权自检 → 跑上述用例。单独一条工作流而不并进
  `rust.yml`：这条要管理员权限与现构建的 release helper，不属于常规用例集。带 `paths` 过滤（helper
  crate、Dart 侧调用链、本用例、版本文件），文档与 Android 改动不必付一次 Windows 机器的代价。

**验证**（本机实测）：

- `cargo build --release --features windows-service` 通过；`actionlint` 1.7.12 过新 workflow。
- `flutter analyze lib test` 无问题；`flutter test` **138 项全过 + 3 项跳过**（跳过的是端到端组，本机
  默认不设 `BETTBOX_E2E_HELPER`；此前 134 项，本次新增 4 项协议单测）。
- 端到端本机真跑：`BETTBOX_E2E_HELPER=services/helper/target/release/helper.exe flutter test
  test/helper_cli_e2e_test.dart` → **3/3 通过**（`runas` 返回 42，即已启动）。跑完核对机器状态：
  探针服务 `sc query` 1060、探针任务不存在、探针临时目录已删，现网 `BettboxHelperService`（RUNNING）
  与 `\Bettbox` 任务全程未受影响。
- CI（提交 `b4425f3`）：`helper-e2e` run 38152788215 **success**——提权自检输出
  `elevated: runnervmtn0fv\runneradmin`，`Run helper CLI end-to-end test` 里 `🎉 3 tests passed.`、
  7 次 `runas` 全部返回 42（即已启动），整条 5 分钟（含从源码构建 release helper 与装 Flutter）；
  同提交上 `rust` 38152788278（`test` / `helper` 两个 job）与 `android-device` 38152788157 亦 success。

**未决**：无。本节关掉第 35 节遗留的第 3 条未决（`stage-log.md` §107 / §117 B③）。

---

## 47. 升级安装清掉上一版遗留的文件：随包写出文件清单，安装器按清单差集删除

**文件**：`windows/packaging/exe/package_windows.dart`、`windows/packaging/exe/inno_setup.iss`

**问题**（第 37 节遗留，见 `.grok/stage-log.md` §109 未决 / §117 B④）：安装器的 `[Files]` 只有
`Source: "{SOURCE_DIR}\*" ... ignoreversion recursesubdirs`——装什么由本包决定，但**不会**清掉上一版
装进去、本版已不再提供的文件。`bettbox_config.dll` / `bettbox_script.dll`（Rust 迁移阶段 4 合并成
`bettbox_native.dll` 后下线）与 `flutter_qjs_plugin.dll` / `proxy_plugin.dll`（插件下线）就是这样在
升级后一直留在安装目录里的死重量：Dart 只加载 `bettbox_native.dll`，它们不会被加载，却一直占着目录、
干扰排查。第 37 节只堵住了「构建目录 → 安装包」这一环（打包前按插件清单删掉构建目录里的旧插件 dll），
安装目录这一侧仍开着。

**改动**：

- **打包时随包写出文件清单**：`package_windows.dart` 在删掉过期插件 dll **之后**，把 `Release/` 的
  全部文件按相对路径（反斜杠、排序、不含清单自身）写成 `bettbox_install_manifest.txt` 放进包里；
  它随包安装到 `{app}`，供下一次升级读取。
- **安装器按「上一版清单 − 本版清单」的差集删除**：`ssInstall` 时先把 `{app}` 里的旧清单备份到 `{tmp}`
  （等 `[Files]` 复制完，同名清单已被本包覆盖，那时再读就是本版的了）；`ssPostInstall` 时读两份清单，
  逐条删掉「旧有新无」的文件，并把因此空掉的子目录一并清掉。
- **只删安装器自己写进去的文件**：判据是「上一版清单里记过」，用户自己放进 `{app}` 的东西不受影响；
  两份清单任一读不出来就直接跳过清理——宁可留下死文件，也不误删。
- **清单机制上线前的安装按已知下线文件名补一次**：没有旧清单时删 `bettbox_config.dll` /
  `bettbox_script.dll` / `flutter_qjs_plugin.dll` / `proxy_plugin.dll`（一次性迁移，之后各版都走差集）。
- **为什么不用静态 `[InstallDelete]`**：静态清单要么写死文件名（下次再下线文件还得回来补一行），
  要么按扩展名整片删（会连用户自己放进安装目录的 dll 一起删）。清单差集是自维护的，且不碰非安装器文件。

**验证**（本机实测）：

- 打包：`dart windows/packaging/exe/package_windows.dart --arch amd64 --env stable` 通过（ISCC 25.3s），
  日志 `Install manifest: bettbox_install_manifest.txt (60 files)`，ISCC 清单里
  `Compressing: …\bettbox_install_manifest.txt`；清单内容与 `Release/` 的实际文件集合逐条一致
  （61 个文件 − 清单自身 = 60 条）。
- 隔离探针（**真实模板** + 假载荷，最低权限装到 `%LOCALAPPDATA%\BettboxB4Probe`，探针 AppId / 可执行名 /
  服务名 / 任务名，不碰现网安装）跑通三条路径：
  - 装 v1（无清单）→ 升级 v2：四个已知下线 dll 全部被清掉，`data/app.so` 更新为本版，清单出现；
  - 在装好的目录里放 `stale_probe.dll` 与 `data/oldplugin/x.dll` 并写进已装清单 → 再升级：两者被删
    （安装日志 `removed file dropped from package: …`），空掉的 `data\oldplugin` 一并清掉；
  - 同一次升级里，用户自己放的 `user_note.txt` 与本版仍提供的 `data/flutter_assets/keep.txt` 都保留。
  - 探针用完已清干净：安装目录、开始菜单项、探针服务（`sc query` 返回 1060）与探针计划任务都不存在。
- CI（提交 `4b236f6`）：`rust` 38155755857 与 `android-device` 38155755850 均 **success**。注意本次改的是
  Windows 打包与安装器脚本，`build` 工作流只在打 tag 时跑，所以推送时 CI 并未重新编译这个安装包——安装
  脚本的编译与运行验证都在本机完成（见上）。

**未决**：现网安装目录的升级实测未跑。本轮要覆盖的清理逻辑已由探针走通（模板与生产逐字相同），而现网
那份是正在使用的安装副本，不宜用「同版本号的本地构建」覆盖它。另：清单机制上线前的安装只能按已知文件名
迁移，更早版本遗留的**其它**未知文件仍会留下——清单差集只对装了清单的版本生效。

---

## 48. 停止指令没被应答时按进程真停内核：不再留下「界面已停、内核仍在跑」

**文件**：`lib/state.dart`、`lib/clash/service.dart`、`lib/controller.dart`

**问题**（第 27 节遗留，见 `.grok/stage-log.md` §34 / §35 未决 ②、§117 B⑤）：桌面端点总开关停止时，
`handleStop` 把停止指令发给内核后等应答；内核挂起/卡死（被调试器挂起、`runLock` 被长时间占用等）时
IPC 超时，`handleStop` 返回 false，调用方转去对账，而对账判定「内核不应答」后只调 `_resyncCoreStopped`
——它**只清界面状态**，既不碰内核也不清持久化意图。结果：界面显示已停止，内核进程还在跑、`7890` 仍被
占着（挂起的进程不会关 socket），`core_listener_running` 仍是 true。用户侧的表现就是「点了停止，
代理还是通的」。

**改动**：

- `ClashService.forceStopCore()`：按进程收掉内核，不再指望 IPC。助手托管时 `process` 恒为 null，所以先
  调助手的 `core.stop`（它对自己拉起的子进程做 `TerminateProcess`，挂起/卡死的内核同样收得掉）；普通
  形态（内核由本进程拉起）直接 `kill`，2 秒不退出再 `sigkill`。返回「是否真的动了手」，两个来源都不可用
  时为 false。最后 `_destroySocket()` 断掉已经不应答的旧连接——留着只会让下一次启动的 `_destroySocket`
  继续等它优雅关闭（最坏 2 秒）。
- `GlobalState.handleStop()`：内核没应答停止指令时不再直接 `return false`，而是补一次 `forceStopCore()`；
  收掉了就照常落「已停止」（清 `startTime`、`core_listener_running=false`、停 VPN / 虚拟网卡标记与每秒
  刷新），连进程都收不掉才返回 false、交给对账按事实定夺。
- `AppController._updateStatus()` 的停止分支：能走到 `else` 现在只意味着「连进程也收不掉」，注释与日志
  按这个语义改写。

**没动的地方**（有意）：`_resyncCoreStopped`（看门狗那条路）仍只清界面。它也会被「启动后内核还没连上
IPC」这条路径命中——刚拉起、几秒内还没连上 IPC 的内核在它眼里就是死内核；在那里加进程级强杀会把慢启动
的内核误杀，还会毁掉既有的「内核连上后自动拨回运行中」自愈。B⑤ 要覆盖的是用户点了停止之后的假状态，
范围就收在 `handleStop`。

**验证**（本机实测，正式身份 + 助手托管；对照组是改前的现网构建，实验组用本次构建覆盖现网安装目录，
验完已还原）：

- 对照组（改前）：把 `BettboxCore.exe` 用 `NtSuspendProcess` 挂起（提权 + `SeDebugPrivilege`）后立刻点
  停止——30 秒后界面显示已停止、`core_listener_running` 仍为 true，**内核进程与 `7890` 监听都还在**，
  「界面已停、内核仍跑」复现。
- 实验组（改后）：同样操作，点击后 30 秒（IPC 超时那一刻）内核进程消失、`7890` 不再监听、
  `core_listener_running` 转 false，此后连续 40 秒无回跳。应用日志按新分支走：
  `Core did not acknowledge the stop request` → socket 断开（`10054`，即内核进程被杀）→
  `lifecycle action "stop" finished after 30s` → `系统代理已还原（disable）`。
- 回归：健康内核下点停止，1 秒内 `7890` 关闭、意图转 false，**内核进程保持暖态**（未被误杀）；再点启动
  走 `Core is not reachable before start, restarting it` 起新内核。
- 静态：`flutter analyze lib test` 无问题；`flutter test` 138/138（另 3 条 skip）。
- CI（提交 `190c2c9`）：`rust` 38161787407 与 `android-device` 38161787151 均 **success**。本次改的是
  Dart 侧启停逻辑，`build` 工作流只在打 tag 时跑，所以推送时 CI 没有重编 Windows 包——上面那轮实机验证
  用的是本机构建的 `data/app.so`。

**未决**：

- 助手可达、但它**已经丢掉内核句柄**（helper 进程重启过，记录子进程的静态量被清）时，`core.stop` 会成功
  返回却什么都没杀，此时应用仍会按「已停止」落状态。这个内核是 SYSTEM 身份，非提权的应用自己 `taskkill`
  会被拒（第 15 节记过），只能等它随 IPC 断开自行退出。这是既有链路（助手与内核的父子关系只活在助手进程
  内存里）的限制，不是本次引入的。
- 连进程都收不掉的残余路径（助手不可达、内核又不是本进程拉起的）会落到对账、界面按「内核不应答」清成
  已停止——这种内核既杀不掉也停不下，本机无法构造，只在代码上成立。
- 强制停止时 `onCoreDisconnected` 会顺带触发一次对账并弹一条「内核已退出」提示（内核确实退出了），语义
  正确、只是多一条提示。

---

## 49. Windows 代码签名接入 CI：SignPath 全链路（A① 收尾，等 SignPath 申请落地）

**文件**：`.github/workflows/build.yaml`、`SIGNING-POLICY.md`、`.gitignore`

**问题**（`.grok/stage-log.md` §117 A①，Rust 路线阶段 2 唯一残余）：Windows 产物一直未签名。代理类
软件没有 Authenticode 签名容易被 SmartScreen 拦截、被杀软误报；此前长期挂在「需证书、属用户决策」上。
上游 `appshubcc/Bettbox` 已有完整的 SignPath（SignPath Foundation 开源免费签名）集成
（workflow + `SIGNING-POLICY.md`），本 fork 分叉时没带上这段；而上游的 organization-id /
project-slug / token 都是上游账号的，本仓库不能复用。

**改动**：

- `.github/workflows/build.yaml` 移植上游 SignPath 结构并适配本仓库流水线：
  - **门控**：签名只在「配置了 `SIGNPATH_API_TOKEN` 且 run 在 `refs/tags/v*`」时执行——分支推送与
    `workflow_dispatch` 一律不签（上游工作流只由 tag 触发，本仓库多了 dispatch，故显式加 tag 门）。
  - **策略 slug 按通道选**（与上游逐分支一致）：正式 tag → exe/安装器都 `release-signing`；
    预发布 tag → exe `test-signing`、安装器 `release-signing`；其余 `test-signing`。
  - **签名顺序是硬约束**（注释写进工作流）：core 先签 → 再编 helper（helper 的 TOKEN 是对已签名
    core 的 SHA256，`setup.dart --out helper` 不重建内核）→ flutter build（CMake 把已签名的
    core/helper 拷进 bundle）→ 签 `Bettbox.exe` → Verify + Dart 测试通过后再签 bundle 里的
    `bettbox_native.dll` 与 `WindowsLoopbackManager.exe`（签名改写文件，早于 Verify 会让
    「bundle dll == cargo 产物」的哈希断言翻车）→ Inno 打包 → 签安装器。
  - **两道 Authenticode 存在性硬断言**（打包前 bundle 5 个一方 PE、打包后安装器）：只硬卡
    `SignerCertificate` 非空，`Status` 只打印不卡——test-signing 若用测试证书，硬卡 Valid 会把
    预发布通道误杀。
  - 中间未签名产物收尾用 `geekyeggo/delete-artifact` 删掉，发布物仍只从 `Bettbox-*` 上传；
    organization-id / project-slug 走 `vars.SIGNPATH_ORG_ID` / `vars.SIGNPATH_PROJECT_SLUG`，不写死。
- 新增根目录 `SIGNING-POLICY.md`（按上游文档改写：范围为 5 个一方 PE + 安装器、仓库配置表、
  顺序不变量）；`.gitignore` 在 `*.md` 全排除下显式放行它。

**验证**：

- `actionlint .github/workflows/build.yaml` 通过（exit 0）；PyYAML 解析 41 个步骤，插入位置与设计
  一致（签名步骤全部落在对应构建步骤之后、打包/上传之前）。
- 当前仓库未配置 `SIGNPATH_API_TOKEN`，全部签名步骤 `if` 为 false——分支构建行为与改前一致。
- **真实签名链路未跑过**：需 SignPath 申请落地后打 tag 才能端到端验证（见未决）。

**未决**（都要用户侧动作）：

- SignPath OSS 申请：signpath.io 注册组织 → GitHub App 挂到 `Catapult291/Bettbox-Mod` → 注册项目
  → 建两条签名策略（slug 必须是 `release-signing` / `test-signing`）→ 生成 API token。
- 仓库配置三件：secret `SIGNPATH_API_TOKEN`、variable `SIGNPATH_ORG_ID`（组织 UUID）、variable
  `SIGNPATH_PROJECT_SLUG`。配好后打 tag 首跑即端到端验证。
- 另一条线（不属 A①）：Android release keystore 仍缺，CI 无 `KEYSTORE` secret 时 release APK 回退
  debug 签名（§116）——这个不用外部申请，生成 keystore 填 secret 即可。

---

## 50. 点开关「首次失败、第二次才成功」收尾：启动自检等重启过渡落地，健康探测补一次瞬时重试

**文件**：`lib/state.dart`、`lib/clash/service.dart`

**问题**（`.grok/stage-log.md` §33/§34，§117 B⑥）：2026-09-28 的挂起实验里观察到一次「点开关第一次
失败、第二次立刻成功（内核 PID 不变）」——首点弹「内核已退出」、`core_listener_running` 未写、
`7890` 未监听；再点即成功。当晚 §34 装探针跑了 6 轮启停（快停快启 / 停后 30 秒 / 停后 60 秒）全部
健康、未能复现，留下两条假设：①点击落在内核重启过渡（`isStarting`）窗口；②那次点击实际命中的是
停止。

本轮把成因收敛掉了：②与 §33 自己的证据矛盾——「内核已退出」提示只出现在 `handleStart` →
`_startListenerChecked` 失败分支，停止路径根本不进该分支。①在当晚代码上完全成立：`_startListenerChecked`
的注释写着「isStarting 时交给下面的 startListener 去等」，但 `sendMessage` 对未就绪的 socket 是
**立刻丢弃**，两次固定 500ms 重试会都烧在同一个过渡窗口里，首点如实判失败、拨回已停止；用户再点时
过渡已结束，于是「第二次才成功」。主体风险当晚已被同日三笔修复覆盖（`9d0339d` 的「启动前探测不到
内核就自动重启」把内核不应答时的首点变成同一次点击内自愈，§33 第 4 步与 §125 回归都实测过；
`25ffbfe` 让失败如实拨回而不是停在假运行态）；残余的机械缺口就是上述「等」承诺没兑现，§34 明确
留了「是否加重试前等内核脱离 isStarting」待定。

**改动**：

- `ClashService.waitUntilNotStarting()`：有界等待 `isStarting` 清掉（100ms 轮询，默认上界 10 秒），
  超时如实返回 false。
- `_startListenerChecked()`：入口先（仅当 `isStarting`）等过渡落地，再走原有的「健康探测 → 发
  `startListener` + mixed-port 实测（500ms 后重试一次）」；健康探测失败时补一次 400ms 后的复测，
  把「首点撞上单次 IPC 失误、再点一次就好」的窗口也吸收进本次点击。等待只在 `isStarting` 时发生，
  **内核真死时的 2 秒快速失败路径不受影响**。

该过渡窗口在当前锁纪律下（启停/重启全部走 `_coreLifecycleLock`，恢复期间开关禁用）已不可达——这也是
§34 复现不出来的原因。补它是因为代码自身注释承诺了「等」而实现是「丢」：将来任何重构（例如把构造期
`reStart` 放进用户可点窗口）都会重新踩中，收尾 B⑥ 一并钉死。

**验证**：

- 静态：`flutter analyze lib test` 无问题；`flutter test` 138 过 / 3 skip。
- 实机矩阵（本机 Release 构建、正式身份、助手托管内核；helper 的 ping 按内核 SHA 配对，测试用
  `libclash/windows` 的 d7fb09f4 内核与构建目录 helper 配对；矩阵期间现网服务与安装目录被改过的
  部分已用官方安装包整体还原并核对指纹）：
  - 常规启停 ×12：每次首点启动成功（`7890` 监听）、每次停止端口即释放，失败日志 0 条，内核全程
    暖态复用（PID 7436）。
  - 冷启动速点 ×3：拉起应用后开关一可用（距窗口出现约 2.6 秒）立即点击，首点全部成功、停止正常、
    失败日志 0 条。
  - §33 场景重演：点启动（内核 3612）→ 提权 `NtSuspendProcess` 挂起 → 看门狗约 10 秒把界面拨回
    已停止 → 再点一次开关：日志 `Core is not reachable before start, restarting it` → **2.9 秒后
    新内核 12084 接管 `7890`**，失败日志增量 0。原现象「首点失败、要再点一次」在今天的代码里已是
    「首点内自愈」。
- 现网收尾：官方安装包重装，helper 服务 binPath 回到安装目录（矩阵期间被本地构建的
  `registerService` 改指向过构建目录），四件指纹回到官方值（`Bettbox.exe a31fa919` /
  `BettboxHelperService.exe 8d982391` / `BettboxCore.exe 53b5e088` / `data/app.so 771a257a`）；
  现网应用已拉起并恢复运行，`7890` LISTENING、`ProxyEnable=1`、经代理 `generate_204` → 204（0.14s），
  窗口收进任务栏。

**未决**：

- 9/28 那次首点究竟败在健康探测、指令被丢还是端口探测，已无法回溯（当时没留探针日志）。本轮结论
  是类级的：能同时满足四条现象的机制已收敛到「过渡窗口丢指令」，主路径当晚已被
  `_ensureCoreReachable` 覆盖、残余缺口本次已补。
- 本轮实测暴露、与 B⑥ 无关的两件事：①应用启动时若 `_isHelperHealthy` 的 ping 失败（本次首因未
  定位：内核 SHA 已对齐官方 TOKEN 仍失败，疑管道/鉴权瞬时问题），`registerService` 会把 helper
  服务 binPath 改指向当前可执行文件所在目录并在那里重装服务——用非安装目录跑正式身份构建就会
  改现网服务，收尾靠官方安装包重装才还原**（已由第 51 节闭环：ping 分类 + binPath 守卫 +
  瞬时重试，无 helper 应答的正向不兼容证据不再重装；首因本身仍不可回溯，由分类日志前瞻覆盖）**；
  ②当时记为「`wingui uia-find` 的 `--name --type
  --enabled-only` 三条件组合恒返回 0（两两组合正常）」的怪癖，同日稍后复测证伪——稳定树上
  三条件 `count=1`，六种过滤组合结果全部一致（interactive 全程 18）。真实成因有二：验证脚本
  判了 `uia-find` 并不输出的 `matches` 字段（该字段属于 `uia-click`，恒 None 即恒判开关不可用），
  以及首次三条件探测落在窗口刚出现、UIA 树未长全的启动期（该次输出 `interactive:5`、数秒后
  即 18），`count:0` 是启动期时序而非过滤组合缺陷。

---

## 51. registerService 不再在 ping 无应答时改写跨目录现网 helper 服务：ping 分类 + binPath 守卫 + 瞬时重试

第 50 节未决① 的闭环。事故机制：helper 的 `service install`（`services/helper/src/ops/service.rs`）
用 `current_exe()` 写服务 binPath，而应用侧 `_registerService` 把一切「ping 不健康」都折叠成重装——
矩阵首启时内核 SHA 已对齐官方 TOKEN（53b5e088）但 ping 仍失败，用非安装目录跑的正式身份构建
`service install` 后，现网 `BettboxHelperService` 的 binPath 被改指向构建目录（收尾靠官方安装包
重装还原）。首因本身仍无法回溯（helper 日志只有内存环形缓冲，事故当时的帧已丢），但旧代码把
「瞬时管道/鉴权失败」与「确定性不兼容」折叠成同一个 `false`，既无从定位也无从阻断——本次先补
区分度，再按区分度收窄重装条件。

**改动**（2 个源文件 + 1 个测试文件）：

- `lib/helper/helper.dart`：
  - 新增 `HelperPingStatus`（`healthy` / `incompatible` / `authFailed` / `unreachable`）与纯函数
    `classifyHelperPing()`：RPC 应答且 TOKEN 一致 → `healthy`；应答但 TOKEN/协议不匹配（含
    `UNSUPPORTED_VERSION`、其他 RPC 错误码）→ `incompatible`；`UNAUTHORIZED` / `AUTH_*` →
    `authFailed`；传输异常、超时、帧解析失败 → `unreachable`。`pingStatus()` 是分类入口，
    `ping()` 退化为布尔包装（既有调用方语义不变）；非 healthy 一律记分类日志——这就是首因的
    前瞻探针，下次再犯日志直接给出四态结论。
  - `NamedPipeHelperTransport.send()` 给 `Isolate.run` 补外层 `.timeout`：timeout 原先只约束
    连接阶段，`_readExactly` 卡在读上会把探测方永久挂死；现在超时 → `unreachable`，走可恢复路径。
- `lib/common/system.dart`：
  - 决策纯函数 `planRegisterService(state, ping, binPathDiffers)`：`missing` → install；
    `running`+healthy → 沿用现装服务（明文 key 迁移仅在 binPath 同目录时执行）；
    `running`+incompatible → install（保留 §113「新 app 对旧 helper」升级路径）；
    `running`+(authFailed|unreachable) → **跨目录 leaveUntouched、同目录 install（自愈）**；
    `inactive` → 同样按目录分流。原则：**没有 helper 应答给出的正向不兼容证据，绝不把现装于
    他处的服务改指当前 exe**。
  - binPath 守卫 `_serviceBinPathDiffers()`：`sc qc` 解析 `BINARY_PATH_NAME`，规范化后与
    `appPath.helperPath` 比较（剥外层引号、`/`→`\`、忽略大小写）；`sc qc` 失败或解析不出时按
    「指向别处」处理——比较不了时保护优先。
  - 瞬时重试 `probeHelperPingWithRetry()`：仅 `unreachable`/`authFailed` 重试（3 轮、间隔
    350ms、单次 2s），`healthy`/`incompatible` 是确定性结论不重试。`registerService` 用带重试
    的分类探测；`checkService` / `_isHelperHealthy` / `_waitForHelperHealthy` 保持单次探测，
    对外语义不变。
  - `_pingHelperStatus()` 对 `coreSHA256` 空值记日志并按 `unreachable` 处理（原先静默 false）；
    每次 `registerService` 记录 `state/ping/binPathDiffers → action` 计划日志。
- `test/common/helper_service_register_test.dart`：分类真值表、决策表全组合（含事故复演用例）、
  真实 `sc qc` 输出解析、重试行为，共 22 例。

**关键决定**：

- `incompatible`（helper 有应答）仍允许跨目录重装：应答本身就是正向证据，这条是第 38 节、
  stage-log §113 实测过的「新 app 对旧 helper → 重装服务」升级路径。
- leaveUntouched 返回 false → `_startCore` 走既有 `Process.start` 进程模式回退；
  `authorizeCore` 报「TUN 需要管理员」——跨目录构建不再为了拿授权改写现网服务。
- 同目录（binPath 一致）的重装路径全部保留：key 文件丢失、服务半坏等自愈行为与改前一致。

**验证**：

- 静态：`dart format` 干净；`flutter analyze lib test` 无问题；`flutter test` **160 过 / 3 skip**
  （基线 138 + 本节 22；3 个 skip 仍是 helper CLI e2e 的环境门槛，与本节无关）。
- 现网改前改后各核一次，全程未触碰：`BettboxHelperService` RUNNING、AUTO_START、
  binPath=`C:\Users\bypassnro\Documents\Bettbox\BettboxHelperService.exe`、LocalSystem；四件
  官方指纹 `Bettbox.exe a31fa919` / `BettboxHelperService.exe 8d982391` / `BettboxCore.exe
  53b5e088` / `data/app.so 771a257a`。
- **未实测项**：leaveUntouched 的现网路径无法在本机故意复演（不能主动打断现网管道再跑
  `registerService`）。该行为由决策表单测覆盖；首次真实触发时靠新增的计划日志与分类日志取证。

**未决**：无新开项。第 50 节未决① 的「首因」保持不可回溯（当时无日志），由本节分类日志前瞻覆盖。

---

## 52. 内核 startListener 核对自己是否持有 mixed-port（B⑦ 收尾）

**文件**：`core/hub.go`、`core/Clash.Meta/listener/listener.go`；注释同步 `lib/clash/core.dart`、`lib/state.dart`
**测试**：内核探针（占用端口 → false / 空闲 → true）；`flutter test` 160 过 / 3 skip

**问题**：mixed-port 被别的程序占用时，内核 `ReCreateMixed` 绑定失败只写日志，`handleStartListener`
仍无条件 `return true`。应用侧 `isLoopbackPortListening` 只能证明「端口上有东西在听」，分不清是谁，
于是开关停在「运行中」、代理实际不通（§32 / §117 B⑦）。

**改动**：

- `handleStartListener`：`updateListeners()` 之后按配置核对 `listener.GetPorts().MixedPort` 是否等于
  `General.MixedPort`（仅在配置了 mixed-port 时）。不相等则记 Error、把 `isRunning` 拨回 false、
  `StopListener()` 清掉本轮可能已建起的其他监听，返回 false。
- `ReCreateMixed`：UDP 绑定失败时把 `mixedListener` 一并置 nil——原先只 `Close()` 不清引用，
  `GetPorts` 仍会把已关的 TCP 报成在监听。
- Dart 侧只改注释：`startListener` 现在回报的是「内核是否真的持有监听」；`_startListenerChecked`
  的端口探测保留，兜住 IPC 超时/指令被丢的残余窗口。

**关键决定**：

- **只核对 mixed-port，不管 HTTP/SOCKS 等其他监听**：应用启动自检只连 mixed-port，其他端口即使
  失败也不影响本缺陷的判定；全面核对会改变「仅 mixed-port 被占」以外的失败面，超出 B⑦ 范围。
- **失败时回滚 `isRunning` 并 `StopListener()`**：不留「半启动态」（部分监听在跑、运行标志却为 true）。
- **探测保留**：内核修好后「有东西在听」仍可能是内核报成功但监听在竞态窗口内未就绪的残余情况。

**验证**：

- 探针（`%TEMP%\b7_port_occupied_probe.py`，走真实 `BettboxCore.exe` + 长度前缀 JSON IPC）：
  占用 `127.0.0.1:17890` → `startListener → data=false`；释放后 `17891` → `data=true`。RESULT: PASS。
- 新内核二进制 `strings` 含 `[APP] startListener failed: mixed port %d is not held by core`。
- 静态：`flutter analyze lib` 无问题；`flutter test` **160 过 / 3 skip**。
- `libclash/windows/BettboxCore.exe` / `BettboxDevCore.exe` 已用同参数重编覆盖（gitignore 不入库；
  下次发版由 CI 重编）。Android `.so` 未随本轮重编，改动随下次 Android 构建生效。

**未决**：无新开项。

---

## 53. 裁掉 2 个无调用方的配置 ABI 导出；其余 3 个标为测试专用（B⑧ 收尾）

**文件**：`rust/bettbox-native/src/ffi.rs`、`rust/bettbox-native/include/bettbox_config.h`、
`lib/rust/bettbox_config.dart`、`lib/rust/generated/bettbox_config_ffi.dart`（ffigen 重生成）、
`rust/bettbox-native/src/{group_switch,dns_override}.rs`（仅模块注释）
**测试**：`cargo test --workspace` 全过；`flutter analyze lib test` 无问题；`flutter test` **160 过 / 3 skip**

**问题**：§93 删 Dart 镜像时有意不动 ABI 表面，留下 5 个无生产调用方的导出（§32 未决 / §117 B⑧）。
重新核对后分成两组：

| 导出 | 生产 | 测试 |
| --- | --- | --- |
| `bb_apply_group_switches` | 无 | 无（差分测试已随镜像删除） |
| `bb_apply_dns_node_override` | 无 | 无（同上） |
| `bb_node_filter_match` | 无 | `regex_matcher_diff_test.dart` |
| `bb_parse_provider_meta` | 无 | `provider_diff_test.dart` |
| `bb_build_proxies_groups` | 无 | `provider_diff_test.dart` |

内部模块 `group_switch` / `dns_override` / `provider` / `regex_matcher` 仍由 `patch_config`
直接调用，本轮不动实现。

**改动**：

- **删除** `bb_apply_group_switches` 与 `bb_apply_dns_node_override` 的 C 导出、头文件声明、
  Dart 包装（`BettboxConfig.applyGroupSwitches` / `applyDnsNodeOverride`）与 ffigen 绑定。
- **保留** 其余 3 个导出，在头文件、`ffi.rs`、Dart 包装三处标注「测试专用 ABI」：
  供差分测试与 Dart 侧仍存活的实现（`ClashCore` provider 构组 / `RegExp`）对拍。
- 模块注释同步：`group_switch.rs` / `dns_override.rs` 不再指向已删除的 Dart 镜像文件。

**关键决定**：

- **不全删 5 个**：provider / regex 的 Dart 对照实现仍在生产 UI 路径（`getProxiesGroups` /
  节点过滤语义参考），差分测试还有价值；group_switch / dns_override 的 Dart 镜像已删，
  对应 FFI 成了纯死表面。
- **内部模块保留**：生产管道经 `patch_config` 调它们，删的是 C ABI 入口而非实现。

**验证**：

- `cargo fmt --all --check`、`cargo clippy --all-targets -- -D warnings` 干净。
- `cargo test --workspace`：单元 + fixtures + golden + rules + script_engine 全过。
- `flutter analyze lib test` 无问题；`flutter test` **160 过 / 3 skip**
  （含 `provider_diff_test` 3 条、`regex_matcher_diff_test` 覆盖的差分路径）。
- 全仓搜索 `bb_apply_group_switches` / `bb_apply_dns_node_override`：源码零残留
  （仅 §32 / 历史 CHANGES 文字仍提及）。

**未决**：无新开项。B 列剩余以 §117 为准（⑨起）。

---

## 54. 接入 cargo-fuzz 与 proptest（B⑨ 收尾）

**文件**：`rust/bettbox-native/Cargo.toml`（dev-deps 加 proptest）、
`rust/bettbox-native/tests/property.rs`（新增）、
`rust/fuzz/{Cargo.toml,rust-toolchain.toml,README.md,fuzz_targets/*,seed_corpus/*}`（新增）、
`rust/Cargo.lock`、`.gitignore`、路线稿 §4.2
**测试**：`cargo test --workspace`（debug + release）全过，property 9 条；fmt / clippy 干净

**问题**：路线稿 §4.2 只结了 release/debug 分歧那一半（§106），`cargo-fuzz` / `proptest`
未接入（§117 B⑨）。golden 是固定快照，覆盖「已知输入 → 已知输出」；删掉 Dart 镜像后
缺少「任意输入不炸 / 序列化可稳定 / 管道结构不变量」这类属性网。

**改动**：

- **proptest**（`tests/property.rs`，随 `cargo test`，CI 已覆盖）：9 条属性——
  规则 parse 不 panic 且二次序列化稳定；常见写法字符串 round-trip；action 必在表内；
  `src`/`no-resolve` 只对 `has_params` 动作输出；正则编译/匹配不 panic；
  字面量正则匹配自身；`patch_config` 合法信封不 panic 且成功时带 rules/external-ui-url/
  port/socks-port/tun 结构不变量；最小信封（`patch.tun`+`patch.dns`+`profile.overrideData`）
  必成功；分组开关 no-op / 全禁用剔除。
- **cargo-fuzz**（`rust/fuzz/` 独立工作区，不进 `cargo test --workspace`）：
  `rule_parse` / `regex_matcher` / `patch_config` 三个 target + `seed_corpus/` 种子。

**关键决定**：

- **日常回归靠 proptest，fuzz 供本地更长探索**：libFuzzer 不进 CI（时长不可控；
  Windows MSVC 下 cdylib 链不过，见下）。
- **Windows MSVC 已知限制**：cargo-fuzz 给依赖图注入 `/include:main`，`bettbox_native.dll`
  链接 `LNK2001 main`——是 libFuzzer 与「库同时出 DLL」的组合限制，Linux/WSL 可跑。
  属性覆盖由 proptest 在 Windows CI 上兜住。
- **最小信封必须带 `tun`/`dns`/`overrideData`**：`nested_object` 硬性要求对象，
  空 `patch: {}` 会 Err（属性测试踩到后写进注释，避免后人当回归）。

**验证**：

- `cargo fmt --all --check`、`cargo clippy --all-targets -- -D warnings` 干净。
- `cargo test --workspace`：**101 过 / 2 skip**（单元 66 + fixtures 3 + golden 2 +
  **property 9** + rules 2 + script_engine 19；skip 仍是 regenerate_golden 与一处手动用例）。
- `cargo test --workspace --release` 同上全过。
- `RUSTUP_TOOLCHAIN=nightly cargo fuzz run rule_parse`：编译到链接阶段确认 MSVC
  cdylib 限制（见 README），未跑通执行；target 源码与种子已就位。

**未决**：无新开项。B 列剩余以 §117 为准（⑩起）。

---

## 55. 「被强杀 → 下次启动」残留窗口就地闭合 + 升级过渡期无快照的残留认领（B⑪ 收尾）

**文件**：`rust/bettbox-native/src/system_proxy.rs`（`claim_residual` + 端口存活探测 + 机器用例互斥）、
`rust/bettbox-native/src/bin/bettbox_proxy_guard.rs`（新增看门狗）、
`rust/bettbox-native/src/system_ffi.rs` / `include/bettbox_system_proxy.h` /
`lib/rust/generated/bettbox_system_proxy_ffi.dart`（ffigen 重生成）/ `lib/rust/system_proxy.dart`、
`lib/common/system_proxy.dart`（无快照时认领 + 看门狗快照读写）、`lib/common/proxy_guard.dart`（新增）、
`lib/common/path.dart`、`lib/manager/proxy_manager.dart`（启动拉起看门狗、disable 带端口）、
`setup.dart`、`windows/CMakeLists.txt`、`.github/workflows/build.yaml`（拷贝 / 安装 / 签名与断言）
**测试**：`cargo test --workspace`（debug + release）、`flutter test`；另有多条 `#[ignore]` 机器用例
与一次性实机 E2E（见验证，E2E 跑完即删）

**问题**（§108 未决 / §117 B⑪，两半）：

1. **被强杀 → 下次启动的残留窗口**：强杀后系统代理仍指向死端口，要等下次启动才按快照还原，
   期间用户上不了网。§108 的结论是「要消除得有用户会话里的看门狗」，当时超出范围。
2. **升级过渡期无快照**：旧版本从不写快照，「被强杀 → 直接升级 → 启动」这条窄路上新版本无快照
   可还原；且 `enable` 会把这份残留**当作「启用前的设置」存进新快照**，之后每次关闭系统代理都
   还原回死残留（关了等于没关）。§108 拒绝按端口认领，因为默认混合端口 7890 被别的代理客户端
   占用的情形很常见。

**改动**：

- **`bb_system_proxy_claim_residual(port)`（新 FFI，第四个系统代理入口）**：没有快照可还原时，
  把「服务器串正好是 `127.0.0.1:<port>`、显式代理开着、且该端口**已无监听**」的连接的
  `ProxyEnable` 关掉（服务器串保留）。端口有监听者 → 整轮跳过；没有匹配连接 → 纯 no-op
  （正常启动的常态，连端口探测都不做）。Dart 门面在 `_restorePersisted` 的快照缺失分支按端口
  调用：`enable` 必带端口；`disable` 由 ProxyManager 传入 `proxyState.port`；退出流程不传端口
  就不认领——那种情形下次启动照样会认领。
- **`BettboxProxyGuard.exe`（新守护进程，`bettbox-native` 的 bin target）**：GUI 子系统，
  无窗口无控制台。应用启动时（`ProxyManager.initState`）以
  `--pid <应用PID> --snapshot <快照路径> --log <日志路径>` 拉起，先握住进程句柄再等
  （PID 复用不影响）；进程退出后读看门狗快照 → 走与应用内**完全同源**的
  `system_proxy::restore`（同一 crate 编译，归属判定一致）→ 成功后删文件、写日志。
  应用启用系统代理时门面先写这份快照文件，还原成功后删除；它与偏好设置里的
  `system_proxy_snapshot` 互为兜底（一个管进程死后，一个管下次启动）。
- **产物链路**：`setup.dart buildRustLibs` 把 exe 拷进 `libclash/windows/`；CMake 装进 bundle
  （EXISTS 守卫，缺失只退化为旧行为）；CI 在 flutter build 之后签 bundle 里那份（同 dll 约定，
  保证哈希断言仍对 cargo 原件成立）、硬断言在场且与 cargo 产物逐字节一致、Authenticode 清单
  5 → 6 个一方 PE。

**关键决定**：

- **认领判据 = 「本应用写法 + 端口已死」两条同时满足**：`localhost:7890` 这类别的程序的写法不算
  （§113 验证过要原样不动）；端口活着不碰。相比 §108 拒绝的「裸按端口认领」多了一层存活探测，
  把「清掉别人的代理」的风险收窄到「对方客户端恰好也用本应用的混合端口、且恰好处于没监听的
  瞬间」——而那种状态下它自己的代理本来就是死的。
- **看门狗与应用各存一份快照**：任一侧缺失只是退化到旧行为（下次启动还原），多跑的一次还原由
  归属判定（服务器串 + 显式代理位）吞成幂等 no-op，不会碰别人改过的设置。
- **看门狗的通知语义与应用内还原保持一致**（只做 WinINet 的 SETTINGS_CHANGED/REFRESH，
  不额外广播 WM_SETTINGCHANGE），避免引入第二套行为。
- **会改机器状态的 `#[ignore]` 用例必须串行**：cargo 默认并行跑测试，两条用例互相覆盖对方的
  快照与残留（实测 `during` 被另一条的 restore 冲回基线），用 `MACHINE_PROXY_LOCK` 互斥。

**验证**（本机实测）：

- **静态与用例**：`cargo fmt --all --check`、`cargo clippy --all-targets -- -D warnings`
  （debug + release）干净；`cargo test --workspace`（debug + release）全过——含看门狗 bin 的
  5 项（参数解析、进程死后还原并删快照、无快照不碰、还原失败留快照、坏输入拒绝）与认领判定
  用例；`flutter analyze lib test` 无问题；`flutter test` **170 过 / 3 skip**
  （新增门面 3 项 + ProxyManager 1 项）。
- **真实注册表往返（`--ignored` 手工用例）**：`enable_then_restore_round_trips` 与
  `claim_residual_round_trips`（监听时跳过 + 死端口认领 + 断言失败也会 catch_unwind 清理还原）
  串行跑过，最终注册表逐项等于开跑前的基线。
- **一次性实机 E2E（跑完即删、未入库）**：
  - A（认领，真实门面 → 真实 dll → 注册表）：无快照 + `7991` 无监听 → 日志
    `系统代理残留已认领（disable）：1 项`、`ProxyEnable` 关闭而服务器串保留；先占住 `7991`
    再认领 → 日志 `有监听`、注册表原样不动；收尾把注册表逐项还原到基线。
  - B（看门狗生产链路）：真实 `NativeProxyGuard.start()` 拉起 `BettboxProxyGuard.exe`
    （`EnumWindows` 顶层窗口 0、`MainWindowHandle` 0，无任务栏项、无控制台窗口）→ 真实
    `enable(7992)` 写下看门狗快照 → 测试进程退出（等价被强杀，不经 `disable`）→ 外部轮询
    **第 1 拍** `ProxyServer` 已回到 `127.0.0.1:7890`、守护进程退出、快照文件删除、日志
    `已还原 1 项，跳过 0 项`；.NET 默认代理复核 `http://127.0.0.1:7890/`，`7890` 持续监听，
    现网实例全程未受影响。
- **覆盖边界**：ProxyManager 启动时调 `guard.start()` 这一环由单测覆盖（替身记录拉起）；
  未在整机强杀完整应用的场景下复跑（现网实例在用，且本机新起生产实例会与现网抢同一份
  服务/端口），拉起之后的链路已由 E2E B 的真实 `start()` + 真实守护进程验证。

**未决**：无新开项。有意保留的边界：别的客户端**占用**混合端口时不认领（存活探测）；看门狗被
手动结束时退化为「下次启动还原」；macOS / Linux 不涉及（仍走 `plugins/proxy`，不发布产物）。

---

## 56. 二维码原生解码的一次性 `MobileScannerController` 补 dispose（B⑳ 收尾）

**文件**：`lib/common/picker.dart`　**测试**：`test/common/qr_import_test.dart`

**问题**：`Picker._decodeQrCodeImage` 在 Android / iOS / macOS 上为调用 `analyzeImage` 即时
`MobileScannerController()`，用完从不 `dispose`（§9 未决③ / §117 B⑳，沿用上游写法）。控制器是
`ValueNotifier`，构造即分配条码流等本地资源，一次选图解码会留下一个未关闭的 Dart 对象。

**改动**：

- 抽出 `@visibleForTesting Future<String?> decodeQrCodeViaNative(String path)`：`autoStart: false`
  建一次性控制器 → `analyzeImage` → 取首个非空 `rawValue` → **`finally` 里 `await dispose()`**。
  dispose 失败只记日志，不丢已解出的识别结果；原生异常仍向上抛，由 `_decodeQrCodeImage` 捕获后
  退回 `qrReader` 纯 Dart 路径（桌面端行为不变）。
- `autoStart: false`：attach 前不会起相机，与 `ScanPage` 同一约定。
- dispose 语义（mobile_scanner 7.4.0）：他人（如打开中的 `ScanPage`）持有 platform 会话时只清
  本控制器本地资源；无人持有时落到平台 `dispose`（`updateScanWindow(null)` + `stop()`），对未启动
  的相机会话无害。扫码页相册入口与相机页并存时不会拆掉正在跑的相机会话。

**验证**：

- 假平台（`_FakeNativeQrPlatform`）3 例钉住 dispose：解码成功后 `platformDisposeCalls==1`；无码
  返回 null 仍 dispose；`analyzeImage` 抛错仍 dispose 且错误上抛。
- `flutter analyze lib test` 无问题；`flutter test` **173 过 / 3 skip**
  （基线 170 + 本次 3）。
- **未做**：Android 真机/模拟器上再点一次「二维码 → 选图」——Windows 本机跑不到 native 分支；
  该分支的资源回收由假平台用例钉住，识别链路本身在 v1.19.2 起已有多轮验证。

**未决**：无新开项。B 类剩余以 §117 为准（⑮–⑱）。

---

## 57. Windows 数据目录钉死 `com.appshub\Bettbox` + 启动一次性回迁；卸载器清理补 `Catapult291`（A④ 收尾）

**文件**：`lib/common/identity.dart`、`lib/common/data_identity.dart`（新增）、`lib/common/path.dart`、
`lib/common/common.dart`、`windows/packaging/exe/inno_setup.iss`　**测试**：`test/common/data_identity_test.dart`

**问题**：Windows 生产数据目录取自 `getApplicationSupportDirectory()`，路径里的公司段跟随 exe 版本资源的
`CompanyName`（§53）。v1.19.7 把它从 `com.appshub` 改成 `Catapult291` 后，跨身份升级会静默换到
`%APPDATA%\Catapult291\Bettbox`，看上去像配置丢失；卸载器 `CleanUserData` 只认 `com.appshub*` 路径，
删不到现网这份数据（§117 A④）。

**改动**：

- `AppIdentity` 新增 `companyDirName` / `windowsDataDirName`，钉死生产身份为 `com.appshub\Bettbox`。
- 新增 `lib/common/data_identity.dart`：路径解析 + `migrateWindowsDataDirOnce`（哨兵
  `.bettbox-data-dir`）。仅当「钉死目录无用户数据、上游身份无、而 Company 目录有（config.yaml /
  非空 shared_preferences.json / 非空 profiles）」时搬迁；其余只落哨兵。搬迁失败不写哨兵，下次启动重试。
- `AppPath`：Windows 生产分支不再直接用 `getApplicationSupportDirectory()`，改钉死路径并做一次性回迁；
  dev 身份仍走 `…\BettboxDev`，行为不变。仅当路径上两级等于 `%APPDATA%` 才钉死/回迁——测试桩把
  applicationSupport 指到临时目录时原样返回，避免把 fixture 当用户数据搬走（曾导致全量
  `patch_config_unavailable_test` 失败）。
- `inno_setup.iss` `CleanUserData` 增加 `Catapult291\Bettbox`（并在父目录空时 `RemoveDir`）；
  `CleanRegistry` 增加 `Software\Catapult291\Bettbox` 与 `Software\Catapult291`。
- `Runner.rc` 的 `CompanyName` **本次不改**：显示名与数据目录已解耦，发布者字段可独立维护。

**验证**：

- `flutter analyze lib test` 无问题。
- `flutter test test/common/data_identity_test.dart` **9 项全过**（APPDATA 布局判定 / 路径解析 /
  hasUserData 边界 / 全新安装 / 搬迁 / 已有数据不覆盖 / 哨兵幂等）。
- 全量 `flutter test` **182 过 / 3 skip**（基线 173 + 本轮 9；曾因临时目录被误回迁挂 1 例，加布局守卫后全绿）。
- **未做**：真实安装器卸载路径上对 `CleanUserData` 的 GUI 级实测；启动迁移对现网
  `Documents\Bettbox` 的实机验证（待下一版发布后升级覆盖）。

**未决**：无新开项。A④ 代码层已闭环；发版前现网仍活在 `Catapult291\Bettbox`，升级到含本改动的版本时自动回迁。

---

## 58. 按进程分流（关闭/黑名单/白名单）与选择进程 UI（A⑤）

**文件**：`lib/views/process_access.dart`（新增）、`lib/views/tools.dart`、`lib/models/config.dart`、
`lib/providers/config.dart`、`lib/providers/state.dart`、`lib/state.dart`、`lib/helper/helper.dart`、
`lib/widgets/dialog.dart`、`lib/views/connection/item.dart`、`rust/bettbox-native/src/patch_config.rs`、
`services/helper/src/*`、`arb/intl_*.arb`（7 语言）
**测试**：`test/views/process_access_view_test.dart`

**问题**：上游只能按域名/规则分流，无法「某进程固定直连」或「仅名单内进程走规则、名单外直连」
（§117 A⑤）。进程列表与图标原先没有应用侧数据源；helper 返回的版本描述还会被截成半截
（`Bettbox`→`Bett`、`PixPin`→`Pix`）。

**改动**：

- **数据与注入**：`Config.processAccess{mode,paths}`（关闭 / 黑名单 / 白名单）。经
  patch_config env 注入——黑名单多条顶层 `PROCESS-PATH,{path},DIRECT`（路径含逗号时回退
  `PROCESS-PATH-REGEX`）；白名单单条 `NOT,((PROCESS-PATH-REGEX,^p1$|^p2$|…)),DIRECT`，
  路径点号转义、括号写成 `\x28\x29`。名单非空时强制 `find-process-mode: always`（Rust 注入与
  UI 保存同步）。
- **落盘**：`configState()` 纳入 `processAccessStateProvider` watch 与构造参数，模式/名单变更
  触发 `savePreferencesDebounce`（原先只直写 `globalState.config`，prefs 停在旧值）。
- **helper**：新增 `process.list`（Toolhelp32 枚举）与 `process.icon`（版本资源 + ExtractIconEx
  转 RGBA）；修 `file_description` 长度语义——`VerQueryValueW` 字符串值 `pulen` 是含 NUL 的
  WCHAR 个数，按字节再 `/2` 会截半，现返回全名（`Bettbox` / `Bettbox Dev` / `PixPin` /
  `Crashpad Handler`）。
- **UI**：「更多 → 设置」新增**进程分流**入口（仅 Windows）。页面无描边、分区与搜索框只用阴影、
  纯色无渐变，亮/暗双主题；模式三行 + 已选列表（保留 `.exe` 与完整路径）+ 空态/计数。
  选择进程对话框宽 600、标题去 `.exe`，搜索/勾选/确认回写、移除单项、恢复原选择。
  连接页进程图标去掉安卓门占位。`CommonDialog` 增可选 `maxWidth`（默认 300 不变）。
- **l10n**：13 键 × 7 语言；黑/白名单标签为纯文案（不带括号说明），无「直连表示…」提示行。

**验证**：

- `flutter analyze lib test` 无问题；`flutter test` **187 过 / 3 skip**（基线 182 + 进程分流页
  widget 测试 5 项：三模式渲染/空态、计数与路径显示、切白名单强制 always、空名单回落 off、
  移除回写）；helper `cargo test` **18 过**。
- 真机（dev，APP_DEV）：黑名单 5 条 `PROCESS-PATH` 注入正确；白名单 `NOT+REGEX` 注入正确，
  含 `Program Files (x86)` 时 `\x28x86\x29` 转义正确；切模式后 2 秒内 prefs 落盘，
  `config.yaml` 与 UI 一致。
- 白名单流量级：**名单外进程 → DIRECT 成立**（连接页链路芯片 + 进程归因留证）；
  **名单内进程 → 走代理组**在现有证据面（连接页无规则标签、请求详情「规则」为空、
  默认 error 级日志无 `match` 行）下未取得判定证据，记为证据不足。
- 窄窗口 715px / 554px：进程分流页与选择对话框无水平溢出，窄宽自动切移动端底栏布局。

**未决**：白名单「名单内 → 走代理」流量级判定待有规则标签的证据面或手工复测；
防火墙入站询问已定夺为**不新增规则**（出站默认放行，无代码改动）。



---

## 59. 首页内存卡片：「应用」改专用工作集口径 + 内核停止/挂死不再冻结读数（A⑥ 收尾）

**文件**：`lib/views/dashboard/widgets/memory_info.dart`、`lib/common/system.dart`、
`arb/intl_*.arb`（7 语言）+ `lib/l10n/*`
**测试**：`test/common/windows_memory_test.dart`、`test/widgets/memory_info_test.dart`

**问题**（§25 / §117 A⑥）：卡片「应用」读 `ProcessInfo.currentRss`（完整工作集，含共享库页），
与任务管理器「进程」页默认「内存」列（专用工作集）对不上；读数更新被包在
`内核 getMemory() > 0` 的条件里，内核停止后「应用」数字冻结在最后值。真机复现还发现更深一层：
`getMemory()` 的 `invoke` 没有超时，内核进程死亡而 socket 半死时回包永远不到，`_isUpdating`
卡死，**整张卡片（含应用读数）一起冻结**——只把应用读数移出 if 仍不够。

**改动**：

- **口径（Windows）**：「应用」改取本进程**专用工作集**（Private Working Set）——
  `NtQueryVirtualMemory(MemoryWorkingSetInformation)` 拿整张工作集页块表，按 NT
  `MEMORY_WORKING_SET_BLOCK` 位布局（Protection:5 在低位、ShareCount 在 bit5..7）数
  `ShareCount == 0` 的页 × 页大小；失败回落 `ProcessInfo.currentRss`。实测与 perf 计数器
  `WorkingSetPrivate`（= 任务管理器「内存」列）同刻严格相等。**不能**用
  `PROCESS_MEMORY_COUNTERS_EX.PrivateUsage`——那是私有**提交**（commit charge，含换出页），
  比专用工作集大一截（第一版实现踩过，探针数据钉死）。
- **刷新契约**：应用读数**先读先上屏**（与内核无关）；内核读数 `.timeout(1.5s)`——超时/
  抛错按 0，「内核」保持上次有效值不闪 0。1.5s < 2s 刷新周期，病态下应用仍按 tick 前进。
- **说明文案**：`memoryInfoDesc` 7 语言改写，写明 Windows 按专用工作集（与任务管理器
  「内存」列同口径，不含共享库页）、其他平台按 RSS。
- **测试接缝**：`MemoryInfo` 构造参数 `kernelMemoryBytes` / `appMemoryBytes` +
  `debugResetCache()`，测试不碰 clashCore 与 Win32。

**验证**：

- `flutter analyze lib test` 无问题；全量 `flutter test` **192 过 / 3 skip**（基线 187 + 本轮 5：
  FFI 口径 2 项含与 perf `WorkingSetPrivate` 同进程对拍；widget 3 项含「内核读数挂死 → 应用
  不受拖累、1.5s 限时后照常刷新」）。
- 真机（dev 实例）：①卡片显示专用工作集——挂起进程后跨进程走表与 perf 逐轮严格相等
  （258.7/258.6/259.3 MB vs 258.8/258.6/259.3）；②信息弹窗新文案 OCR 全文命中；
  ③杀 `BettboxDevCore.exe` 后卡片**不再整卡冻结**：「应用」289.5 → 298.0 → 300.6 → 294.6 MB
  持续刷新、「内核」冻结在 19.9 MB（修复前同一场景应用 317.1 MB 跨 10 秒纹丝不动）。

**未决**：无新开项。A⑥ 关闭；非 Windows 平台仍为 `currentRss`（无任务管理器对齐诉求）。

---

## 60. Windows 偏好设置文件钉死数据目录：读写改走 AppPath + 旧侧按 mtime 回拷（A④ prefs 接线）

**文件**：`lib/common/pinned_prefs.dart`（新增）、`lib/main.dart`、`pubspec.yaml`、`test/common/pinned_prefs_test.dart`（新增）

**问题**（v1.19.19 发版后 A④ 现网观察，stage-log §164）：§57 把数据目录钉在
`%APPDATA%\com.appshub\Bettbox`，但 `shared_preferences.json` 的读写仍走插件
`SharedPreferences.getInstance()` → `getApplicationSupportDirectory()`，路径随 exe 版本资源
`CompanyName` 落在 `%APPDATA%\Catapult291\Bettbox`——prefs 没接到钉死目录，「不随版本资源
漂移」的目标对 prefs 不成立。`AppPath.sharedPreferencesPath`（已钉死）全仓唯一调用点是
`controller.dart` 缓存损坏清理删文件，删的还不是实际读写那份。现网实况：config/profiles 在
钉死目录、prefs 在旧目录且持续更新（分裂态）。

**改动**：

- 新增 `PinnedPreferencesStore`（`SharedPreferencesStorePlatform` 子类）：JSON 文件后端，
  格式与插件 Windows 实现一致（`flutter.` 前缀键、`shared_preferences.json`），路径取
  `AppPath` 数据目录；经典 `SharedPreferences` 的 `getAll` / `setValue` / `remove` / `clear`
  四入口全覆盖。
- 新增 `migrateLegacyPreferencesFile`：钉死侧缺失或旧侧 mtime 更新时把旧侧文件**复制**过来
  （不删旧文件，留给降级路径）；无哨兵——钉死侧被持续写后 mtime 恒新，自然不再被覆盖，
  且降级改设置再升级时较新的旧侧仍能被采纳。
- `installPinnedPreferencesStore`：仅 Windows 生效；`main` 与 `_service` 在
  `WidgetsFlutterBinding.ensureInitialized()` 之后、任何 `preferences` 访问之前各调一次。
- `pubspec.yaml` 增加直接依赖 `shared_preferences_platform_interface: ^2.4.2`。

**验证**：

- `flutter analyze lib test` 无问题；全量 `flutter test` 见提交时基线（新增 10 项：
  store 往返/删键/清前缀/坏 JSON/新实例续读 5 项 + 迁移同目录/缺失/复制/旧新双向 mtime/
  自洽不重搬/空文件 6 项中的对应项）。
- 现网分裂态（旧侧 45KB 活状态、钉死侧 6.7KB 陈旧）预期在升级到本版后首次启动被回拷。

**未决**：升级到含本改动的版本后需在现网核对 prefs 落在 `com.appshub\Bettbox` 且旧侧不再更新；
卸载清理 GUI 路径仍未验（与本节无关，承 §155）。

---

## 61. 崩溃收集：panic hook + Windows minidump 进三个出货目标（路线稿 §4.5）

**文件**：`rust/crash-dump/`（新增：`Cargo.toml`、`src/lib.rs`、`src/windows_impl.rs`）、
`rust/Cargo.toml`、`rust/bettbox-native/{Cargo.toml,src/ffi_support.rs,src/bin/bettbox_proxy_guard.rs}`、
`services/helper/{Cargo.toml,src/main.rs}`
**测试**：`crash-dump` 单测 3 项；workspace debug+release 全绿；`flutter test test/rust` 19 项

**问题**（路线稿 §4.5，stage-log §171）：FFI 边界 `catch_panic` 此前 panic 只打 stderr（GUI 下不可见）；
QuickJS 等 C 代码的访问违规根本不走 Rust panic，异常退出无任何可取证现场。

**改动**：

- 新增 `rust/crash-dump` 共享 crate（`rust/` workspace 成员，helper 经 path 依赖复用）：
  panic hook 全平台安装；Windows 上另装 `SetUnhandledExceptionFilter`，双路径写 minidump
  （`MiniDumpNormal | MiniDumpWithThreadInfo`）与一行文本日志到 `%TEMP%\BettboxCrash`
  （`BETTBOX_CRASH_DIR` 可覆盖），过滤器链回原有 handler。
- panic dump 按进程限频 10 秒 1 个；每 tag 保留最近 3 份；`<tag>-crash.log` 超 256 KiB 轮转。
  未处理异常 dump 不限频，并从 `EXCEPTION_RECORD.ExceptionCode` 记异常码（如 `0xC0000005`）。
- 接入三个出货目标：`bettbox_native.dll` 首次 FFI 调用经 `catch_panic` 惰性安装
  （`Once` + `cfg(not(test))`）；`BettboxProxyGuard.exe` 与 `helper.exe` 在 main 开头安装。
- dump 仅落本机，与隐私声明「无崩溃上报」一致。

**验证**：e2e 双路径实测（panic 101 / AV 0xC0000005）dump 均为 `MDMP` 魔数且日志记全；
workspace debug+release 测试、clippy、cargo deny、`flutter test test/rust` 全绿；guard 正常
路径只建目录不落文件。

**未决**：dump 目录对用户不可见（无「打开崩溃目录」入口）；helper 以 SYSTEM 落 dump 时
`%TEMP%` 为 `C:\Windows\Temp`；ARM64 未单独验证 dump（代码无架构分支）；内核（Go）与
Flutter/Dart 自身崩溃不在本项范围。

---

## 62. Windows MSVC 出货二进制改静态 CRT，不再依赖 VCRUNTIME140（路线稿 §4.3）

**文件**：`.cargo/config.toml`（新增）
**测试**：重编后 `objdump -p` 三份出货二进制 0 条 VCRUNTIME / ucrt 命中；workspace 与 helper 测试全绿

**问题**（路线稿 §4.3，stage-log §169）：默认 `/MD` 下 `bettbox_native.dll` /
`BettboxProxyGuard.exe` / `helper.exe` 导入表均含 `VCRUNTIME140.dll` 与一串
`api-ms-win-crt-*`；目标机未装 VC++ 可再发行组件就起不来。

**改动**：

- 仓库根新增 `.cargo/config.toml`，对 `x86_64-pc-windows-msvc` 打开
  `-C target-feature=+crt-static`；`rust/` 与 `services/helper` 两个出货工作区经父目录
  回溯自动生效，CI 与 `setup.dart` 零改动；Android 交叉目标不受影响。
- vendored QuickJS（cc）经 `CARGO_CFG_TARGET_FEATURE` 自动改传 `/MT`，与 Rust 侧一致。
- 重编后三个出货二进制导入表只留 Windows 系统 DLL；代价是产物约 +数百 KB（CRT 静态进各模块）。
- FFI 安全前提：本库分配的字符串一律由同库 `bb_string_free` 释放，不与宿主跨堆。

**验证**：`objdump -p` 无 `VCRUNTIME140` / `api-ms-win-crt-*`；rust 工作区 debug+release
两遍 `cargo test` 全绿；helper `cargo test --features windows-service` 20 过。

**未决**：全量 Windows 安装包 + 现网加载在本笔未验（属发版打包链路；本地 FFI 测试已在
静态 CRT 下跑过）。

---

## 63. Windows ARM64 构建腿与安装包（路线稿 §4.3）

**文件**：`.cargo/config.toml`、`rust-toolchain.toml`、`.github/workflows/build.yaml`、
`.github/workflows/rust.yml`、`README.md`
**测试**：workflow_dispatch 四腿全绿；产物 `Bettbox-*-windows-arm64-setup.exe` 约 37 MB

**问题**（路线稿 §4.3，stage-log §170）：仅出 Windows x64 安装包；ARM64 机器无原生安装包。

**改动**：

- build 矩阵新增 `windows-11-arm / arch: arm64` 原生腿（Flutter 无 x64→arm64 交叉）。
- flutter-action 装 x64 SDK 后把 `bin/cache/dart-sdk` 换成同 engine 的
  `dart-sdk-windows-arm64.zip`，断言 `dart --version` 报 `windows_arm64`。
- `.cargo/config.toml` 对 `aarch64-pc-windows-msvc` 同样 `+crt-static`；`rust-toolchain.toml`
  补两个 Windows target；`rust.yml` 加 `build-arm64` 交叉 job，断言 PE `Machine=0xAA64`
  且无 `VCRUNTIME140`。
- `setup.dart` / `package_windows.dart` 原本已按架构参数化，零改动。
- README 下载表补 Windows ARM64 行。

**验证**：workflow_dispatch 四腿全 success；arm64 腿产出
`Bettbox-1.19.20-windows-arm64-setup.exe` 37,221,204 B。

**未决**：ARM64 真机端到端未跑；`WindowsLoopbackManager.exe` 仍为仓库内 x64 预编译（仿真加载）；
arm64 签名待首个 `v*` tag 发版验证。

---

## 64. cargo-deny 进 CI：许可证与安全公告双审计；helper 修 3 条 RustSec 公告

**文件**：`deny.toml`（新增）、`.github/workflows/rust.yml`、
`services/helper/{Cargo.toml,Cargo.lock}`
**测试**：两工作区 `cargo deny check` 均 `advisories ok, bans ok, licenses ok, sources ok`

**问题**（路线稿 §4.3 依赖审计）：许可证兼容性与安全公告此前无自动闸。

**改动**：

- 新增根目录 `deny.toml`：覆盖 `rust/` 与 `services/helper` 两个出货工作区（`rust/fuzz`
  独立、不进发行版，不纳入）；allow 清单 10 项均与 GPL-3.0-only 兼容；bans 通配符 deny、
  同名多版本 warn；sources 只认 crates.io。
- `rust.yml` 新增 deny job：cargo-deny 0.20.2，两工作区各查一遍。
- helper `Cargo.toml` 补 `license = GPL-3.0-only`；锁文件升级修复 3 条 RustSec 真实公告：
  anyhow 1.0.104 / bytes 1.12.1 / tokio 1.53.3。

**验证**：deny job 与本地 `cargo deny check` 全绿；连同 `7027333a` 的 fmt/clippy 遗留修复，
`rust.yml` 自 v1.19.19 起连红复绿。

**未决**：无新开项。

---

## 65. 修「关闭代理更新后，更新配置仍需先关启动开关」

**文件**：`android/app/src/main/kotlin/com/appshub/bettbox/services/BettboxVpnService.kt`、
`lib/views/profiles/edit_profile.dart`、`lib/state.dart`　**测试**：
`test/views/profiles/edit_profile_proxy_switch_test.dart`

**问题**：用户在配置编辑页关掉「代理更新」（`proxyUpdate=false`，期望订阅更新走直连），
但内核在跑时更新经常失败——实测两种报错：

- `[MissedUpdate] Failed to update … ( HTTP error code: 403 )`：订阅域名被规则判成走代理，
  代理出口 IP 被订阅商封禁（本机复现 `https://Microsoft1234.567882.xyz/…` 走内核 mixed-port
  返 403、直连返 200）。
- `DioException [connection timeout] … 0:00:15`：经 mixed-port 出站时上游链路不通，
  `_clashDio` 的 `connectTimeout` 到点中断。

关掉启动开关（内核停跑）后更新恢复正常。根因是「关掉代理更新」在两处没真正生效：

- **安卓**：`VpnService` 默认捕获本应用自己的流量。开关关掉后 `Profile.update()` 走
  `_directDio` 强制 `DIRECT`，但这股直连仍被自己的 VPN 按路由规则送进内核出站，等于没关。
  访问控制（`accessControl.enable`）默认是关的，此前只有在它开启时才会把自身从 VPN 里摘出去。
- **桌面**：开关只改编辑页表单内存态，要按 FAB 保存才写回配置；后台补更（`[MissedUpdate]`，
  启动/前台恢复触发）与自动更新（`[AutoUpdate]`，24h 定时）读的是配置里的 `proxyUpdate`，
  于是存在一段「开关已关、更新仍经内核出站」的窗口期。

**改动**：

- `BettboxVpnService.start()`：无论访问控制怎么配，统一 `addDisallowedApplication(packageName)`
  把自身排除在自己的 VPN 之外。白名单模式（`acceptSelected`）的名单不再并入自身（避免与
  排除重复）。经 mixed-port 的本机请求走 loopback，不受此排除影响，故「代理更新」开着的行为
  不变。
- 编辑页「代理更新」开关改为点按即写回配置：`_setProxyUpdate` 立刻
  `appController.setProfile(profile.copyWith(proxyUpdate: value))`，不再等 FAB 保存。
  新建配置尚未入库，跳过写回。
- `globalState` 新增 `appControllerOrNull` 供判空（单测等未初始化场景）；业务代码仍用
  `appController`。

**验证**：

- `test/views/profiles/edit_profile_proxy_switch_test.dart` 新增「点开关即写回配置的
  `proxyUpdate`，不等 FAB 保存」：挂真实 `AppController` 点开关，断言 provider 里该配置
  `proxyUpdate` 已变 false。该文件 3 项全过。
- `flutter analyze lib/state.dart lib/views/profiles/edit_profile.dart` 无问题。
- 本机 curl 实测订阅地址：走内核 mixed-port（`-x http://127.0.0.1:7890`）返 403、
  `--noproxy '*'` 直连返 200，与用户日志里的两种报错对应。
- **未验证**：安卓改动未编 APK 实机跑（`BettboxVpnService` 的 VPN 建立路径无单测桩，
  需真机/模拟器）；桌面写回链路未在运行中的实例上点验（当前实例为已装 1.19.21，
  改动需重装才生效）。

**未决**：①真机装含本改动的 APK，确认关掉「代理更新」后内核在跑也能更新 Neverlose
②桌面重装后同验一次 ③`_directDio` 的 `connectTimeout` 15s 对慢直连可能仍偏紧，若后续
有「直连也超时」的反馈再调。

---

## 66. 新建/导入配置默认开启自动更新，间隔默认 720 分钟

**文件**：`lib/common/constant.dart`、`lib/views/profiles/edit_profile.dart`　**测试**：
`test/views/profiles/edit_profile_import_defaults_test.dart`

**问题**：新建/从 URL 导入配置时，编辑页曾强制关掉「自动更新」，间隔也偏长（1440 分钟），
导入后订阅长期不更新。

**改动**：

- `defaultUpdateDuration`：`Duration(days: 1)` → `Duration(hours: 12)`（720 分钟），
  经 `Profile.normal` 统一生效；已保存的旧订阅保留各自已写入值，不批量改写。
- `EditProfileView.initState`：`isNew` 时不再强制关掉自动更新，直接取
  `profile.autoUpdate`（模型 `@Default(true)`）；「从 URL 导入」页开关默认打开。

**验证**：`edit_profile_import_defaults_test` 覆盖默认间隔 720、导入页开关开、
编辑旧配置仍取自己的值，3 项全过。真机「配置→添加→URL」：自动更新开关为开、间隔显示 720。

**未决**：无新开项。

---

## 67. 内核 IPv6 默认开、休眠支持默认关、应用访问控制默认白名单+按更新时间排序

**文件**：`lib/models/clash_config.dart`、`lib/models/config.dart`（含重新跑 build_runner
同步的 freezed/json 生成文件）

**改动**（均为默认值，仅影响新建配置/重置后的初始状态，不改写已有用户配置）：

- `ClashConfig.ipv6`：`false` → `true`（内核配置 > 常规）。
- `VpnProps.dozeSuspend`：`true` → `false`（增强工具 > 休眠支持）。
- `AccessControl.mode`：`rejectSelected` → `acceptSelected`（白名单模式）。
- `AccessControl.sort`：`none` → `updateTime`（更新时间）。

**验证**：`flutter analyze` 相关模型无问题；已重新跑 `build_runner` 同步生成文件。

**未决**：无新开项。

---

## 68. 应用内检查更新改用 GitHub API 条件请求（ETag/304），API 不可达时回退网页端点

**文件**：`lib/common/request.dart`

**问题**：`checkForUpdate` 此前只走 `github.com/.../releases/latest` 的 302 跳转解析，
拿不到 Release 正文，且每次都是完整请求。

**改动**（仅请求层，不引入运行期轮询弹窗；启动 `autoCheckUpdate` 与关于页手动检查行为不变）：

- 优先走 `api.github.com/repos/.../releases/latest`，带 `If-None-Match`；304 复用上次
  结果、不计限速配额。
- 失败（网络隔离、限速、代理剥离响应头等）回退原网页 302 跳转解析。
- 请求加 15s 超时；命中时返回真实 Release body，关于页弹窗可直接展示更新内容。

**验证**：`flutter analyze lib/common/request.dart` 无问题。

**未决**：无新开项。

## 69. 内核与随包主程序用 Go 1.26.10 重编；CI 的 Go 钉版 1.25.x → 1.26.10（CVE-2026-111943）

**文件**：`.github/workflows/build.yaml`、`pubspec.yaml`（版本号）

**问题**：eMudhra 8 张中介私钥泄露；Go 在 1.26.10 / 1.27.3 里把对应 SPKI 加入标准库
拒绝列表（CVE-2026-111943）。旧工具链编出的二进制仍会信任这些中介，必须用新 Go
重编才能生效。此前 CI 钉 `go-version: '1.25.x'`，发版产物会继续回退到旧工具链。

**改动**：

- CI `actions/setup-go` 的 `go-version`：`1.25.x` → `1.26.10`（与本机工具链一致）。
- 应用版本 `1.19.22+2026102101` → `1.19.23+2026102201`，随 `v1.19.23` 标签发版。
- 本地用 go1.26.10 重编 `BettboxCore.exe`（`go build -tags=with_gvisor`，与
  `setup.dart windows --out core-only` 等价），`go version` 确认为 go1.26.10。
- 内核源基线（`core/Clash.Meta`，vendored mihomo）本轮不跟进 v1.19.33，保持现状。

**验证**：本地重编产物 `go version` 为 go1.26.10；CI 构建 + SignPath 签名链路走
`v1.19.23` 标签全流程。

**未决**：mihomo 上游同步到 v1.19.33 单独跟进（安全升级手册 Step D2）。

---

## 70. vendored mihomo 同步到 v1.19.33

**文件**：`core/Clash.Meta/**`、`core/go.mod`、`core/go.sum`、`pubspec.yaml`

**问题**：内核树原基线约为 mihomo **v1.19.32** + FlClash/Bettbox 补丁（与
`appshubcc/Bettbox` 的 `Update core` 快照对齐）。上游已发 **v1.19.33**（2026-10-21，
含 sudoku 重构、fakeip CloneFrom 并发修复、WireGuard 生命周期加固、DoH dial 超时等），
本仓库 Step D2 需要跟上。

**改动**：

- 以 `appshubcc/Bettbox` 当前 `core/Clash.Meta`（≈ v1.19.32 + FlClash 补丁）为底，
  叠上 mihomo 纯上游 `v1.19.32…v1.19.33` 差分；FlClash 独立改动全部保留：
  - `UrlTestHook` / `DefaultProviderLoadedHook` / `StopListener` / `UpdateMMDBWithPath`
  - GlobalUA `FlClash/ClashMetaForAndroid/2.11.33.Bettbox`、ExternalUIURL→zashboard
  - `constant/features.Android`（非 CMFA）、PacketRejector、sing_tun reject、
    statistic IsDirect / 代理维度流量等
- 依赖对齐 v1.19.33：`sing-tun` v0.4.28、`metacubex/tls` v0.1.9、
  `mipstack` 20261019、`mieru/v3` v3.38.1；`go.mod`/`go.sum` 随 `go mod tidy` 更新。
- 本地 B⑦ 修复（`ReCreateMixed` UDP 失败时 `mixedListener = nil`）在同步后重放。
- 应用版本 `1.19.23+2026102201` → `1.19.24+2026102202`，随 `v1.19.24` 标签发版。
- CI `go-version: '1.26.10'` 在 v1.19.23 已钉，本轮无改动。

**验证**：`CGO_ENABLED=0 go build -tags=with_gvisor -trimpath`（与
`setup.dart windows --out core-only` 等价）成功；产物 `go version` 为 **go1.26.10**，
二进制内含 easytier 符号。未做出站连通性测试。

**未决**：无。

---

## 71. Rust 工具链钉版 1.99.1；随包原生库/helper 重编并刷新 lockfile

**文件**：`rust-toolchain.toml`、`rust/Cargo.lock`、`services/helper/Cargo.lock`、`pubspec.yaml`

**问题**：本机安全升级后 rustup 已到 1.29.2，stable 可用 1.99.1；仓库仍钉 1.98.0。
`rustls-webpki` / `webpki-roots` / `zip` **不在**本仓库出货依赖树中（`cargo-deny` 对
rust 工作区与 helper 均为 advisories ok），本轮按「用升级后的工具链重编 Rust 部分并
发版」执行：钉新工具链、在 semver 范围内刷新 lockfile、本地验证后随 v1.19.25 发布。

**改动**：

- `rust-toolchain.toml`：`channel` `1.98.0` → `1.99.1`（components/targets 清单不变）。
- `cargo update`：rust 工作区 7 个包、helper 29 个包（含 `serde` 1.0.215→1.0.229、
  `tokio` 1.53.3→1.54.1、`serde_json` 等）；`cargo-deny` 复检仍全绿。
- 本地用 1.99.1 重编：`cargo build/test --workspace`（debug+release）、helper
  `--features windows-service` clippy/test/release 均通过；ARM64 交叉交由 CI
  （本机无 arm64 `cl.exe`）。
- 应用版本 `1.19.24+2026102202` → `1.19.25+2026102203`，随 `v1.19.25` 标签发版。

**验证**：`rustc 1.99.1`；`cargo fmt --check` / `clippy -D warnings` / debug+release
测试全过；`cargo-deny` advisories/bans/licenses/sources ok。

**未决**：无。

---

## 72. 应用内更新提示恢复 2 分钟 ETag 轮询

**文件**：`lib/controller.dart`

**问题**：更新检查只在启动时执行一次（并带 28 天强制检查门槛），应用长时间运行期间发布的版本要等下次启动才提示。

**改动**：

- 新增 `_updateCheckTimer`（2 分钟周期），启动检查完成后无条件拉起；定时器先读 `autoCheckUpdate`，关闭时直接跳过。
- 每轮走 `request.checkForUpdate()` 条件请求：未发新版返回 304，不计限速配额。
- `_lastNotifiedUpdateTag` 记录已提示版本，同一版本只弹一次；`handleExit` 中停表。

**验证**：`flutter analyze` 通过；`flutter test` 全量通过。

**未决**：无。

---

## 73. 配置卡片新增「分享」，移除「导出文件」

**文件**：`lib/views/profiles/share_profile.dart`（新增）、`lib/views/profiles/profiles.dart`、`arb/*`、`lib/l10n/**`、`pubspec.yaml`、`pubspec.lock`、`test/views/profiles/share_profile_test.dart`（新增）

**问题**：配置卡片菜单只有「导出文件」，移动端拿到的是文件，订阅二维码与机场链接需要另找入口。

**改动**：

- 新增 `ProfileShareDialog`：用 `qr_flutter` 渲染订阅链接二维码，下方展示链接，点击复制到剪贴板并在 2 秒后恢复图标状态。
- 菜单项「导出文件」及其实现删除。
- `share`、`copySuccess` 等文案补齐 7 个 arb 与生成文件；依赖与锁文件按 Flutter 3.47.8 刷新。

**验证**：新增分享弹窗 widget 测试；`flutter test` 全量通过。

**未决**：无。

---

## 74. 配置卡片「上次更新时间」随刷新节拍重算

**文件**：`lib/views/profiles/profiles.dart`

**问题**：相对时间在 build 时算定，卡片只在配置数据变化时重建，页面停留期间一直停在进入时的时间文案。

**改动**：底部描述包进 `ValueListenableBuilder`，监听 `dashboardRefreshManager.tick5s`，每 5 秒重算 `lastUpdateTimeDesc`；配置数据更新仍由原 provider 通知驱动。

**验证**：`flutter analyze` 无告警；`flutter test` 全量 212 项通过。

**未决**：无。

---

## 75. 安卓访问控制固定白名单模式、新增筛选、退出页面时生效

**文件**：`lib/views/access.dart`、`lib/controller.dart`、`lib/state.dart`、`lib/manager/vpn_manager.dart`、`lib/plugins/service.dart`、`lib/enum/enum.dart`、`android/app/src/main/kotlin/com/appshub/bettbox/{models/Props.kt,plugins/VpnPlugin.kt,plugins/ServicePlugin.kt,services/BettboxVpnService.kt}`、`core/state/state.go`、`arb/*`、`lib/l10n/**`

**问题**：访问控制同时存在白名单与黑名单两套列表和全选按钮，模式切换与代理设置页的「模式」栏重复；勾选即时写入会触发「修改 VPN 设置需要重启」提示；在「未选择」列表勾选后，应用被排到已选择列表末尾（排序基于旧快照）。

**改动**：

- 固定白名单模式：删除 `rejectList` / `rejectSelected`（Dart、Kotlin、Go 三层）、黑名单分支、模式切换与全选按钮；代理设置仅展示白名单模式，说明与文案同步改写。
- 列表头部新增「已选择 / 未选择」筛选切换，占据原全选按钮位置；头部计数随筛选显示已选或未选应用数量（初版三档含「全部」，按最终交互收敛为两档）。
- 勾选与排序改为读取实时 `acceptList`，搜索页同步使用实时状态，勾选后不再错位。
- 进入页面置 `globalState.isEditingAccessControl`，勾选不再逐次写入；退出页面比较初始与当前 `accessControl`，有变化才经 `controller.applyAccessControlChanges()` 调用新增的 `updateAccessControl` 原生方法生效，应用退出时跳过。编辑态下 VPN 重启提示的监听与防抖回调直接返回。

**验证**：`flutter analyze` 通过；`flutter test` 全量通过。

**未决**：无。

---

## 76. 允许绕过 VPN 默认开启

**文件**：`lib/models/config.dart`、`lib/models/generated/config.freezed.dart`、`lib/models/generated/config.g.dart`、`test/models/vpn_props_test.dart`

**问题**：`allowBypass` 默认 `false`，新安装用户需手动开启才能绕过 VPN 访问局域网与本机服务。

**改动**：`VpnProps.allowBypass` 改为 `@Default(true)`，缺少该字段的旧配置按默认值解析；freezed 与 JSON 生成代码同步；补默认值与显式关闭后的序列化测试。

**验证**：`flutter test` 覆盖新增用例并全量通过。

**未决**：无。

---

## 77. 删除 UWP 回环豁免（WindowsLoopbackManager）

**文件**：`lib/views/tools.dart`、`windows/CMakeLists.txt`、`windows/WindowsLoopbackManager.exe`（删除）、`arb/intl_*.arb`、`lib/l10n/`（重新生成）

**问题**：「更多」页的「回环解锁」拉起仓库内 x64 预编译的 `WindowsLoopbackManager.exe`（Go 实现，197 KB，源在上游 `core/Clash.Meta/component/loopback`）为 UWP 应用做回环豁免。该功能维护成本高于价值（预编译二进制不随架构走、ARM64 腿只能仿真加载），且属可选遗留能力，决定删除而非收敛进 `bettbox-native`。

**改动**：

- `lib/views/tools.dart`：删搜索列表 `_SearchItem` 与常规列表 `_LoopbackItem` 两处入口及其列表挂载（`if (system.isWindows) _LoopbackItem(),`），顺带清掉因此不再使用的 `dart:io` 与 `package:path` 导入。
- `windows/CMakeLists.txt`：删 `install(FILES "WindowsLoopbackManager.exe" …)`。
- 删除仓库内 `windows/WindowsLoopbackManager.exe`。
- `arb/*.arb`（7 语言）：删 `loopback` / `loopbackDesc` 两个 key；`flutter pub run intl_utils:generate` 重新生成 `lib/l10n/`。
- `isLoopbackPortListening`（`lib/common/network.dart` 端口探测）与 UWP 豁免无关，保留。

**验证**：`flutter analyze` 干净（仅遗留 `tools/b4_probe_render.dart` 的既有 `avoid_print` info）；`flutter test` 全量通过；全库 `grep WindowsLoopbackManager` 只剩本文件与 `stage-log.md` 的历史记录。按要求未做真机/打包验证——Windows 本地构建后安装目录无该二进制、「更多」页无回环项一条未实测。

**未决**：这是功能回退，已依赖该工具做 UWP 回环的用户需自备替代（如 `CheckNetIsolation`）；发布说明里写一句。本地部署目录 `Bettbox-win64/bettbox_install_manifest.txt`（未跟踪产物）仍列有该文件名，随下次打包自然消失。

---

## 78. helper 增加查询类子命令（`service query` / `task query`，非提权）

**文件**：`services/helper/src/cli.rs`、`services/helper/src/ops/query.rs`（新增）、`services/helper/src/ops/task.rs`、`lib/common/helper_cli.dart`、`lib/common/system.dart`、`lib/common/launch.dart`、`test/helper_cli_e2e_test.dart`、`test/common/helper_cli_test.dart`、`test/common/helper_service_register_test.dart`

**问题**：应用侧只读查询仍自己拼 `sc query` / `sc qc` / `reg query …Environment` / `schtasks /Query`。写操作已收进 helper CLI（§35），查询还散落在 Dart 里，解析靠正则扫命令行文本，且 `registerService` 决策树要连开 2–3 次外部进程。

**改动**：

- **Rust CLI**：新增 `helper.exe service query <request.json> <result.json>` 与 `task query`；`CliResult` 增加可选 `data` 字段（查询成功时写入，写操作与失败结果省略）。
- **`service query` 载荷**：`{"state":"missing"|"inactive"|"running","binPath":string|null,"hasLegacyEnvironmentKey":bool,"isStopped":bool}`。实现走 `windows` crate 的 `OpenSCManagerW` / `OpenServiceW` / `QueryServiceStatusEx` / `QueryServiceConfigW` 与注册表 `Environment`（UTF-16LE 解码后扫 `HELPER_AUTH_KEY=`），**不依赖** `windows-service` feature（clippy 无 feature 腿可编）。服务不存在是合法结果（`state=missing`），不是 `NOT_FOUND` 错误。
- **`task query` 载荷**：`{"exists":bool}`，对齐 `ops/task.rs` 注销路径的 `ITaskFolder::GetTask` 查找方式；不存在 → `ok:true, exists=false`。
- **权限面**：查询**不提权**。Dart 侧新增 `runHelperQueryCommand`（`Process.run` 直启 helper），与写操作的 `runHelperCommand(launch: runas)` 并列；启动链上的健康检查不会触发 UAC。
- **Dart 接线**：`checkService` / `registerService` 合并为一次 `service query`（state + binPath + legacy key）；`_waitForHelperHealthy` 用 `isStopped` 区分「已停」与「还在启动」；`AutoLaunch.isEnable` 走 `task query`；`stopHelperService` 开发态兜底从 `sc stop` 改为已有的 `service stop` CLI（仍提权）。
- **版本偏差回退（保留一版）**：新 app + 旧 helper 时 `query` 被解析成 `unknown … subcommand`（退出码 2、无结果文件），Dart 回退旧的 `sc`/`reg`/`schtasks` 路径并记日志；下下个版本可删回退。

**验证**：`cargo test --features windows-service` 27 例过；`cargo clippy --all-targets` 带/不带 `windows-service` 两腿干净；`cargo fmt --check` 干净。本机非提权冒烟：`service query` 不存在服务 → `state=missing`；`EventLog` → `running` + `binPath=svchost.exe…`；`task query` 不存在任务 → `exists=false`；空 `serviceName` → `INVALID_REQUEST`。`flutter analyze` 干净（仅既有 avoid_print）；`flutter test` 全量通过。helper-e2e 已扩：缺失服务 query、安装后 query、任务 register/unregister 后 query。

**未决**：旧 helper 回退代码按下下版本删除（见上）；查询相对 `Process.run('sc')` 的进程启动开销未单独压测——合并为一次调用后总次数应 ≤ 现状，若实测明显变慢再议常驻（计划 §2.8）。

---

## 79. `bb_process_profile` 性能基准：三路径量化合并入口 vs 两次 FFI

**文件**：`rust/bettbox-native/benches/process_profile.rs`（新增）、`rust/bettbox-native/Cargo.toml`（`[[bench]]` `harness = false`）

**问题**：§28 的合并入口让整份配置只跨一次 FFI，但一直没给数字（路线稿 §1.4 的「尚未量化」欠账）：合并相对历史的「脚本 + patch 两次 FFI」快多少、真实体量配置上一次调用的绝对耗时是多少。

**改动**：

- 新增 `benches/process_profile.rs`（`harness = false`）：手写 `std::time::Instant` 循环，**不引 criterion**（新依赖进 deny.toml 审计面，一次量化不需要统计框架）。每路径预热 3 次后自适应采样到累计 ≥1 s（至少 5 次，上限 60 s / 100 万次），报告 min / p50 / mean；`cargo bench --bench process_profile -- --json <path>` 可落盘。夹具路径由 `CARGO_MANIFEST_DIR/../../fixtures/golden` 解析，不设环境变量也能跑。
- 每个夹具测三条路径（同进程、同一份已解析输入）：`merged` = `bb_process_profile`（出货路径）；`two-ffi` = 模拟删 Dart 镜像前的两次往返（`bb_eval_script` → 结果替换 `rawConfig` → `bb_patch_config`）；`patch-only` = 单独 `bb_patch_config`（纯管道基线）。
- 夹具用计划点名的三份：`process_profile/profile-{a,b}-real-script.json`（真实脚本 × 真实 profile）与 `patch_config/profile-a-default.json`（纯 patch 对照；无脚本，`merged` / `two-ffi` 用恒等脚本补齐结构——QuickJS 会把 `127.0` 归一成 `127`（数值种类变化），故该夹具这两条只互相对拍、不与 golden 逐字段比，`patch-only` 与 golden 比）。
- **三路径轮流采样**：首轮顺序各测一段时，先跑的 `merged` 吃 CPU 频率爬坡的亏，`two-ffi` 反而测出 0.97×；改为同一夹具内三路径交替各取一个样本（谁没跑够谁继续）后偏差消除。这是本基准方法上的关键修正。
- 计时前先对拍再计数：真实脚本夹具的 `merged` / `two-ffi` 输出与 golden 逐字段相等（含 `scriptError`），纯 patch 夹具的 `patch-only` 与 golden 相等，确保测的是出货语义。

**数字**（第二轮；AMD Ryzen 5 7640HS、Windows 11 专业版 build 22631、x86_64、`cargo bench` = release，2026-10-25 UTC+8；单位 ms）：

| 夹具 | 路径 | min | p50 | mean |
| --- | --- | ---: | ---: | ---: |
| profile-a-real-script（rawConfig 102 KB × 脚本 33 KB） | merged | 9.58 | 10.61 | 11.31 |
| | two-ffi | 9.92 | 10.80 | 11.60 |
| | patch-only | 0.77 | 0.80 | 0.94 |
| profile-b-real-script（rawConfig 328 KB × 脚本 33 KB） | merged | 31.98 | 33.95 | 37.17 |
| | two-ffi | 32.93 | 35.82 | 36.54 |
| | patch-only | 3.57 | 3.75 | 4.00 |
| profile-a-default（恒等脚本对照，rawConfig 102 KB） | merged | 5.35 | 5.60 | 5.74 |
| | two-ffi | 5.78 | 6.07 | 6.21 |
| | patch-only | 0.76 | 0.80 | 0.82 |

- **加速比（two-ffi ÷ merged，p50）：1.02× / 1.06× / 1.08×**——三个夹具上合并入口都更快；按 min 算为 1.04× / 1.03× / 1.08×。方向在两轮复跑的 min 与 p50 上无翻转（第一轮 min：9.57/10.18、31.55/32.95、5.35/6.70 ms）。mean 受桌面后台抖动的长尾离群值影响，轮间会漂（profile-b 第一轮 mean 比 1.03、第二轮 0.98），结论以 min / p50 为准。
- **收益被脚本求值主导**：真实脚本下 QuickJS 求值 ≈ 9.8 ms（profile-a）/ 30 ms（profile-b，`merged p50 − patch-only p50`），JSON 边界往返差只是零头 → 真实工作负载上合并入口快 2–6%。恒等脚本把求值压到最小后，纯边界差异露出：每次约 +0.4~1.5 ms（两轮 p50/min 差值区间，102 KB 配置）——即 `two-ffi` 多付的 `is_json_object` 整份解析、输入二次序列化/解析与 `Value` clone。
- **绝对耗时**：出货路径真实体量一次 p50 ≈ 10.6 ms（102 KB 配置）、34 ms（328 KB 订阅）；纯管道基线 0.8 / 3.8 ms。恒等脚本对照里 `merged 5.60 − patch-only 0.80 ≈ 4.8 ms` 是每次脚本求值的固定开销（QuickJS 每次新建 runtime + 整份配置解析与回写序列化）。
- **模拟口径**：`two-ffi` 在同进程串两次 C ABI，含信封解析与二次序列化，但没有历史 Dart 镜像侧的 map 构造/序列化成本，相对真实历史往返**偏乐观（下界方向）**；即便如此它仍然更慢，真实历史差距只会更大。

**验证**：`cargo bench --bench process_profile` 本机跑完并打印三路径对比与加速比；`cargo fmt --all --check`、`cargo clippy --all-targets -- -D warnings` 干净；`cargo test --workspace` 通过（bench 只被编译、不被 CI 运行）。`rust.yml` 未改——CI 不跑 bench。

**未决**：单机实测，桌面抖动使 p50 轮间浮动约 2–15%（min 更稳）；跨机复现或发布说明级引用前可换机器再跑一轮，命令见上。

---

## 80. 首页/代理/连接/日志/配置整批性能优化 (2026-10-27)

**文件**：`core/hub.go`、`core/action.go`、`core/constant.go`、`core/proxies_json.go`、`core/connections_json.go`、`core/Clash.Meta/tunnel/statistic/manager.go`、`lib/state.dart`、`lib/controller.dart`、`lib/clash/*`、`lib/common/{batch,config_blob,fixed,preferences}.dart`、`lib/providers/*`、`lib/views/dashboard/widgets/*`、`lib/views/proxies/common.dart`、`lib/widgets/line_chart.dart` 及对应测试（提交 `c1d3c203`，51 文件）。调研与逐项收益记录见工作区 `docs/performance-review-2026-10-26.md`（本机文档，`*.md` 忽略规则不入库）。

**问题**：首页每秒 3 次 IPC（流量两连 + 计数拉全表）、有载计数单次序列化 803 KB；`getProxies` 走 `Proxy.MarshalJSON` 双重序列化；日志/连接事件逐条写 provider；`configState` 常驻 watch 18 个子 provider 且每次设置改动整包重编码（本机配置 83% 字节是脚本）；组测速每节点一次 action；仪表盘 `tick1s` 无条件整卡重建。

**改动**（按优先级）：

- **P0 traffic 合并**：`handleGetTraffic` 单包返回现速与累计（`up/down/totalUp/totalDown`），UI 每秒流量往返 2→1；内核侧 `TotalTraffic` 复用既有计数器。
- **P0 代理表 IPC 瘦身**：新增 `marshalProxiesIPC` / `marshalProvidersIPC`（`core/proxies_json.go`），叶子只回 `name/type`，分组补 `now/all/hidden/icon/testUrl`；去掉 `history/extra/alive` 等 UI 无读取方字段。HTTP `/proxies` 仍走原 `MarshalJSON`。
- **P0 连接计数/列表分离**：新增 `getConnectionsCount` action（`Manager.Count()` O(1)）；`handleGetConnections` 改走 `marshalConnectionsIPC` 瘦身出口并退出 `runLock`（连接表由 `statistic.Manager` 自并发安全）。计数卡片不再拉整表；HTTP `/connections` 不变。
- **P1 构组未变跳过**：`groupsSourceDigest`（FNV-1a 内容指纹）+ `GroupsBuildCache`；命中返回同一 `List` 实例，`updateShouldNotify` 按 identical 不再通知界面。
- **P1 仪表盘条件重建**：`networkSpeedPointsProvider` / `networkSpeedTextProvider` 按内容返回旧实例；流量环按累计字节 `select`；`LineChart` 按 `listEquals` 重绘；`tick1s` 只驱动 `updateRunTime`。
- **P1 批量延迟测速**：内核 `asyncTestDelayBatch`（并发上限 50，与改前 `mBatch` 一致）；Dart 按 `min(concurrencyLimit, 50)` 切片，一轮只写一次 `delayMap`；单卡片点测仍走原单节点路径与去重池。
- **P2 日志/连接合帧**：`BatchBuffer` 100ms 窗口 + `FixedListBatchMixin`；导出前 `flushBatch`，清空/换配置 `discard`；`logsProvider`/`requestsProvider` 改常驻。
- **P2 configState 拆分与分片落盘**：删除 `configState`；`ConfigSlice` 21 片 + `encodeConfigBlob` 只重编码脏分片；`updateConfig(next, slice)` 拨 `configRevision`，`app_manager` 监听版本号起原 600ms 防抖；无脏分片不写盘；保存串行化、写失败回滚编码缓存。存储格式不变（单 `config` 键整包 JSON）。

**收益**（合成负载场景基准，1000 节点 / 1000 连接，AMD Ryzen 5 7640HS，改前 `814c0eb2` 导出树 vs 改后工作区；装机体验未验收）：

| 场景 | 改前 | 改后 |
| --- | --- | --- |
| 首页每秒 IPC（空载） | 3.0 | 2.0（-33%） |
| 有载计数 payload（1000 连接，2s） | 803,050 B / 10.1 ms p50 | 74 B / 0.24 ms（约 42×，-99.99%） |
| 有载每秒回包 | 401.7 KB/s | 184 B/s（-99.95%） |
| `getProxies` p50 / payload（1000+1000） | 8.67 ms / 285 KB | 0.96 ms / 57.5 KB（9.0×，-80%） |
| `getConnections` p50 / payload（1000 条） | 20.24 ms / 803 KB | 2.84 ms / 397 KB（约 7.1×，-51%） |
| 组测速 IPC（250 节点/轮） | 250 次 / 34.3 KB | 5 次 / 18.4 KB（-98% 次数） |
| 日志突发 2000 条写入（JIT） | 14–16 ms / 2000 次 | 0.5–0.6 ms / 1 次（约 25×） |
| 设置落盘编码（改 windowProps） | 187–231 μs 整包 | 66–97 μs 分片（约 2.5×） |
| 仪表盘内核停止每秒整帧 | 约 7.7–8.0 ms | 落入 floor 噪声（约 47 μs） |

**行为变化**：组测速结果按批（50）到达；日志/连接事件最多延迟 100ms 出现；无脏分片时退出/最小化不再空写偏好；设置保存触发改由 `configRevision` 驱动。

**验证**：`CGO_ENABLED=0 go build/test -tags=with_gvisor` 干净（含新增 proxies/connections/delay_batch 单测与 bench）；`flutter analyze` 干净；`flutter test` 279 通过 / 6 跳过 / 0 失败；功能回归脚本 33/33（启停/切节点/切模式/订阅更新等）；场景基准与微基准数字见上表与报告 §9.7–§9.13。

**未决**：装机后真机验收清单（报告 §10）已决定不执行，结论口径为「脚本回归 + 场景基准已验证，装机体验未验收」；系统代理、TUN、真实订阅、DevTools 帧、Android 真机未覆盖；Windows `PinnedPreferencesStore` 整文件重写（约 0.5 ms/键）未动；连接列表在大连接数下仍有 GC 尾。

---

## 81. 进程分流改为代理设置的例外层 (2026-10-31)

**文件**：`rust/bettbox-native/src/patch_config.rs`、`lib/providers/state.dart`、`lib/controller.dart`、`lib/views/process_access.dart`、`lib/views/config/general.dart`、`arb/intl_*.arb`（7 语言）、`README.md`；测试为 `patch_config.rs` 单测、`test/providers/update_params_process_access_test.dart`、`test/views/process_access_view_test.dart`。方案见工作区 `docs/process-access-fix-plan-2026-10-31.md`（本机文档，不入库）。

**问题**：白名单不是「只约束名单内进程」的例外，而是把名单外进程整体改判 `DIRECT` 的兜底规则（`NOT,((PROCESS-PATH-REGEX,…)),DIRECT` 插在规则链最前），实测只剩白名单内的应用能用代理。两个名单在「全局 / 直连」模式下整体空转——内核在这两种模式下不执行规则链。运行期 `UpdateParams` 还会把 `mode`、`find-process-mode` 改回用户选的值，静默废掉进程规则。

**改动**：

- **规则形态**：白名单改为逐路径 `PROCESS-PATH,<path>,<P>`（路径含逗号时用 `PROCESS-PATH-REGEX` 且逗号写成 `\x2c`）；黑名单不变。两个名单都只约束名单内进程，名单外回到「出站模式 + 规则链」，与关闭进程分流时一致。
- **出口 `P`**：在分组开关之后取最终规则链第一条 `MATCH` 的目标；目标为 DIRECT / REJECT / REJECT-DROP / PASS 时回退 `GLOBAL`；配置没有任何代理时不生成白名单规则。
- **模式翻译**：启用且名单非空时，全局 → `mode: rule` + 末条 `MATCH,GLOBAL`，直连 → `mode: rule` + 末条 `MATCH,DIRECT`；规则模式只前置进程规则。关闭时模式与规则链原样不动。
- **路径规范化**：trim、丢空串、大小写不敏感去重、稳定排序。`\x2c` 用于规避内核 `trimArr` 把路径中间的「, 」压成「,」。
- **运行期参数**：`updateParams` 派生有效值（进程分流启用 → `mode=rule`、`find-process-mode=always`）；`changeMode` / `updateMode` 在启用时改走全量 setup（规则要按新出站模式重写）；内核上报的运行模式在翻译期间不再反写用户选择；「查找进程」开关在启用时置灰并标注「已由进程分流强制开启」。
- **文案**：7 个语言的设置入口简介改为「按进程指定直连或代理」；白名单模式显示代理出口的解析说明，模式副标题与「需 TUN 或系统代理」提示按精简后的页面移除。

**行为变化**：旧白名单用户升级后，名单外应用从「直连」回到「按代理设置」——这是本次修复的目标。进程分流启用期间内核以规则模式运行（连接页的规则列随之有意义），`GET /configs` 的 `mode` 与应用里选择的出站模式不同。

**验证**：`cargo test --workspace` 通过（新增进程规则用例覆盖逐路径生成、出口回退、三种模式翻译、逗号路径解析往返、去重排序、空名单不注入、无代理不生成）；`flutter analyze lib test` 干净；`flutter test` 291 通过。真机出口 IP 矩阵待验收。

**未决**：白名单出口只能自动解析（未做手动选代理组）；强制代理会绕过 `REJECT` 广告规则；系统代理模式下不经过内核的应用无法被强制代理。


---

## 82. 修更新检查：gzip 响应体导致 ETag 中毒，手动检查误报「已是最新」 (2026-11-02)

**文件**：`lib/common/request.dart`、`lib/controller.dart`、`lib/views/about.dart`、`arb/intl_*.arb`（7 语言）；测试 `test/common/update_check_test.dart`。

**问题**：自动弹出的新版本提示被关闭后，同一进程内再点「检查更新」会提示「当前应用已经是最新版了」，运行期的 2 分钟轮询也随之失效。根因是条件请求与响应体解压的顺序：

- `Request` 的 HttpClient 关闭了自动解压（`autoUncompress = false`），而 GitHub 的 API 响应是 gzip；`_checkUpdateViaApi` 此前按 `ResponseType.plain` 直接读成字符串，JSON 解析必然失败，于是每次检查都回退网页端点（302 解析）——弹窗本身仍能出现。
- ETag 在解析响应体**之前**就已写入。下一次请求带上 `If-None-Match`，GitHub 返回 304，而 304 分支返回的 `_lastUpdateResult` 仍是 null（成功路径从未走到），「没有缓存结果」因此被当成「没有新版本」：手动检查显示已是最新，2 分钟轮询也拿不到更新，直到重启应用。
- API 与网页回退都失败时同样返回 null，界面也会说「已是最新」，把网络故障说成了版本结论。

**改动**：

- API 响应改为按字节读取、手动解压（复用 `_decompressIfNeeded`）后再解析 JSON，GitHub 的 gzip 不再导致解析失败。
- ETag 与本次判定结果一起、在响应体解析并完成版本比较之后才提交；中途失败不留「有 ETag、无结论」的状态。
- 新增 `_hasUpdateSnapshot`：只有存在对应判定时才走 304 复用；无条件请求收到 304（服务端异常）直接抛错回退网页端点，不再当成「无更新」。
- `checkForUpdate` 返回 `UpdateCheckResult`（`upToDate` / `updateAvailable` / `failed`），探测失败与「已是最新」分开；手动检查失败时提示「检查更新失败，请检查网络或代理设置后重试」（新增 `checkUpdateFailed`，7 个语言）。
- 启动探测失败时不再写 `last_check_update_time`，保留 28 天强检机会。

**验证**：`flutter test test/common/update_check_test.dart` 5 项通过（gzip 解析、304 复用、解析失败不落 ETag 的回归、无快照 304 回退、双路径失败的 failed 结论）；`test/common` + `test/views` 157 项通过；`flutter analyze` 干净。真实 GitHub 实测：以 1.19.27 连续两次调用均返回 `updateAvailable` / `v1.19.28`（第二次命中 304）。

**未决**：无。

---

## 83. 开机自启动计划任务改为普通完整性运行 (2026-11-02)

**文件**：`services/helper/src/ops/task.rs`、`lib/common/launch.dart`。

**问题**：在应用输入框里按 `Win+V` 弹出的是 Windows 自带剪贴板历史，EcoPaste 的剪贴板窗口唤不出来；其他窗口里正常。EcoPaste 在 Windows 上接管 `Win+V` 靠 `WH_KEYBOARD_LL` 低级键盘钩子（`RegisterHotKey(MOD_WIN, V)` 拦不住系统保留热键），而 UIPI 规定提权窗口持有焦点时，低完整性进程装的键盘钩子收不到按键。

**根因（本机实测）**：Windows 自启动用的计划任务 XML 写死了 `<RunLevel>HighestAvailable</RunLevel>`，管理员用户登录时应用直接以提权令牌运行（实测 PID 1784 `elevated`，EcoPaste `not elevated`）——焦点一进本应用，EcoPaste 的钩子就被 UIPI 挡住，`Win+V` 落回系统剪贴板历史。

**改动**：任务 XML 的 RunLevel 改为 `LeastPrivilege`，主进程以登录用户的普通完整性运行。特权操作（TUN、内核拉起、服务/任务注册等）本就由 SYSTEM 权限的 `BettboxHelperService` 承担，主进程提权没有收益，只有 UIPI 这一整类副作用（剪贴板工具、自动化、输入增强全部被挡）。

**验证**：`cargo test -p helper task` 4 项通过（含 RunLevel 断言更新）；现场已用新 XML 重注册 `\Bettbox` 任务（`schtasks /Query /XML` 回读 RunLevel=LeastPrivilege），并以普通权限重启应用（实测令牌 `not elevated`），输入框里 `Win+V` 正常唤出 EcoPaste。已注册过旧任务的存量用户需重开一次「开机自启动」开关（或升级安装时由新 helper 重注册）才会生效。

**未决**：无。

---

## 84. 上游合并 Step 1：IPC/YAML 小修复（2026-12-07）

本轮基线 `6fefa848`（Step 0 落定）。按 `docs/upstream-merge-1.20-plan.md` Step 1 执行，5 个候选逐个有结论。
编号沿第 15 节的 A/B 风格往下编（A = 已合，B = 有意不合）。

**已合**：

- **A1** `port(upstream-2c6bbc96)` 应答到达即释放 completer（`lib/clash/interface.dart`）。
  `handleResult` 取 completer 改 `remove` 取走，已完成的 id 不再残留；`invoke` 持有局部 completer，
  不再二次查表（同步应答也不踩空，与上游 `invoke` 写法一致）。回归用例补在既有
  `test/clash/async_test_delay_batch_test.dart`。
- **A2** `port(upstream-6f043c7e)` 配置内容未变更时跳过写盘（`lib/models/profile.dart`）。
  `saveFile`/`saveFileWithString` 写入前比较内容一致则跳过，避免订阅轮询到未变更配置时刷新 mtime；
  `profileLastModified` 改走 `stat().modified`，与上游一致。上游 diff 里大段只是 dart format 换行噪声，不取。
  回归用例新建 `test/models/profile_save_test.dart`（mock path_provider channel，zone 吃掉桌面桩的
  `getDownloadsDirectory` 不支持错误）。
- **A3** `port(upstream-30bd4342)` 配置部分损坏时丢弃非法段而非整体重置（`lib/models/config.dart`）。
  `compatibleFromJson` 尾部 try/catch：`fromJson` 整体失败则记 log 后用 `_dropInvalidSections` 逐段/逐条
  试出合法子集恢复。上游 `warn` 对应 Mod 的 `commonPrint.log`；`MapEntry(:key, :value)` 解构写法
  Dart 3.13 支持，直接沿用。回归用例新建 `test/models/config_compat_test.dart`（坏段丢弃+好段保留、
  列表坏条目剔除、全量损坏回默认）。

**有意未吸收的**：

- **B1** `5143838e` Preserve unicode supplementary in yaml：无调用点。唯一产品调用是上游
  `handleGetRuntimeConfig`（mihomo runtime config 走 YAML 序列化回显），Mod 没有该函数；
  `marshalInlineProviderContent` 直接 `yaml.Marshal`，payload 由内核解析不回显给界面，不存在 emoji 转义问题。
  附带的 `go.mod` indirect→直接依赖提升也不需要。
- **B2** `dea49793` Avoid complex keys in YAML output：依赖 B1 且同样无调用点，同上不移植。

**验证**：`flutter analyze` 6 个触及文件干净；`flutter test` 触及 5 个文件 15 项通过
（clash 批量 4 + profile 跳写 1 + config 兼容 3 + profile 既有 7）。

**未决**：无。

---

## 85. 上游合并 Step 2：配置/订阅/备份安全修复（2026-12-07）

本轮基线 `06045eff`（Step 1 落定）。按 `docs/upstream-merge-1.20-plan.md` Step 2 执行，7 个候选逐个有结论。
编号沿第 84 节续编（A = 已合，B = 有意不合）。

**已合**：

- **A4** `port(upstream-99149627/d6296529)` 兼容恢复按同源合并到本地 id（`lib/common/profile_recovery.dart` 新建、
  `lib/controller.dart` 的 `_recoveryBettboxBackup`）。
  精确 id 优先，其次同源本地条目；同源多条备份只吞第一条（保留本地 label），其余保留原 id 共存。
  兼容策略下落映射：`tempConfig.profiles`/`currentProfileId` 改写，归档 yaml 按 `profileFile` 改名，
  provider 缓存经 `providerFile` 映射（不属于本次恢复的丢弃）。Mod 无 bundle 字段，bundle 重写分支未移植。
  回归用例新建 `test/common/profile_recovery_test.dart`（取上游最终版，去 bundle，补 yaml 改名）。

**有意未吸收的**：

- **B3** `bdc41387` 节点备份范围：主体是新功能（备份范围选择 UI + 节点/脚本/托管备份），非稳定修复；
  依赖 Mod 没有的节点体系（`nodesProvider`/`scriptStateProvider`/`managedSettingProvider`/`BackupScope`），
  且触及 7 个 arb + l10n 生成文件。按“只收稳定修复”不收。
- **B4** `2597b2fa` 下载属主修复（`os.Create` → `openOutputFile`）：Mod 没有 `core/profile_download.go`
 （订阅下载一直在 Dart 侧 `request.getFileResponseForUrl`），无调用点。
- **B5** `d8dea045` 下载 DNS（内核未运行时直连、direct 走 DirectHostResolver）：思想 Mod 已有——
  `BettboxHttpOverrides.handleFindProxy` 内核未运行时回 DIRECT，且 Mod 走系统代理而非内核 tunnel；
  `proxyUpdate` 开关对应 `_clashDio`/`_directDio` 已存在。无需移植。
- **B6** `60489928` Dart 下载恢复：方向已一致（Mod 下载一直在 Dart，未迁进内核）；附带件 Mod 已有
  （全局证书放行、`_decompressIfNeeded` 手动解压、`_clashDio` 15s/30s 超时）。只借思想，无需移植。
- **B7** `05bc394c` 日志推送解耦（pending channel 缓冲 256 + 满则丢）：思想认可（Mod `handleStartLog`
  仍是同步 `sendMessage`，Dart 消费慢时反压内核日志循环），但按红线第 3 条不动 Mod 管道，本步不移植，
  留待后续专项实测后再定。

**验证**：`flutter analyze` 3 个触及文件干净；`flutter test` 4 个文件 14 项通过
（恢复 6 + 跳写 1 + 兼容 3 + 批量 4）。

**未决**：无。

---

## 86. 上游合并 Step 3：fail-fast 思想移植（2026-12-07）

本轮基线 `55134bd6`（Step 2 落定）。按 `docs/upstream-merge-1.20-plan.md` Step 3 执行，
把上游 `66d1cb47` 的 fail-fast 移植到 Mod 的 `sendMessage->bool` 体系，签名保持不变。
编号沿第 85 节续编。

**已合**：

- **A5** `port(upstream-66d1cb47)` 通道断开时批量唤醒等待请求（`lib/clash/interface.dart`、
  `lib/clash/service.dart`）。三思想：(a) 应答到达即释放 completer（Step 1 的 A1 已合）；
  (b) 新增 `_requestChannels` + `abortRequests`，`ClashService` 在 socket `onDone`/`onError` 时
  按通道批量完成等待者；(c) abort 与超时走统一 fallback（`onTimeout ?? 默认值`）。
  通道标识经可重写的 `currentChannel` 取得（socket 版返回当前 `_activeSocket`，`_destroySocket` 时
  清空；isolate 版保持 null 不参与）。`sendMessage` 保持 `Future<bool>`：发送失败仍返回 false
  由 `invoke` 立刻回默认值，与上游的抛异常 fallback 等价。
  回归用例新建 `test/clash/interface_test.dart`（按 bool 签名重写 fake：abort 立刻回落、自定义
  onTimeout、异通道不受影响、已应答不受 abort 影响、真 socket 对端关闭）。

**有意未吸收的**：

- **B8** 上游的 `FutureOr<Object?> sendMessage` 签名改动与 `lib.dart return null`：Mod 保持 bool 体系，不取。
- **B9** helper `ops.rs` 的 dev-watcher 5 秒 grace：dev 身份专用逻辑，不影响生产 helper，按“只收稳定修复”不取。

**验证**：`flutter analyze` 触及文件干净；`flutter test test/clash/` 28 项通过；
总开关路径（`controller.dart`/`state.dart`）未动，无行为回退。真机验证留到 Step 6 统一做。

**未决**：无。

---

## 87. 上游合并 Step 4：Android 兼容组（2026-12-08）

本轮基线 `1683535a`（Step 3 落定）。按 `docs/upstream-merge-1.20-plan.md` Step 4 执行，
8 个候选逐个有结论。编号沿第 86 节续编（A = 已合，B = 有意不合）。

**已合**：

- **A6** `port(upstream-cc23dc4c/fcfbf134/b0160eb9)` 前后台与电池优化（`lib/application.dart`、
  `lib/manager/app_manager.dart`、`lib/state.dart`、`lib/views/connection/connections.dart`、
  `lib/controller.dart`、`lib/plugins/app.dart`、`lib/views/other_setting.dart`）。
  前台判定把 `inactive` 视为前台（`application/_isForeground`、`connections/_isForeground` 按
  Android 限定，`app_manager/_updateDashboardRefreshState` 与 `state/_isActive` 按全平台），
  与 `didChangeAppLifecycleState` 的后台判定（`paused/hidden`，非桌面 `inactive` 不算后台）口径一致；
  电池优化走缓存：`App.ignoringBatteryOptimizations` 缓存上次结果，`other_setting` 初态用它，
  `controller.init` 在 Android 启动时预热一次。`75885cbd` 扫码重构的思想 Mod 已有
  （第 39 节 `_ensureCameraStarted`），不重复移植。
- **A7** `port(upstream-60c9862e)` service 生命周期（Kotlin `ServicePlugin`/`VpnPlugin`/
  `BettboxVpnService`、`core/lib_android.go`、`lib/clash/lib.dart`）。
  `restoreNotification` 改直调（`VpnPlugin.restoreNotification` → `BettboxVpnService` 挂起函数，
  删 `RESTORE_NOTIFICATION` intent 中转）；`applyNotificationSpeed` 抽出并兼容
  `BettboxVpnService`/`BettboxService` 双 service；`performStartCore` 后补
  `startStickyService` 保活；`quickStart` 在 `init error` 后加 `return` 不再继续下发；
  `_waitForIpc` 改无限重试 + 只打前 3 次日志（此前 3 次失败后只打日志继续等，行为一致更省日志）。
  主进程高刷（`MainActivity`/`FlutterDisplayMode`/`config.enableHighRefreshRate`）与
  `ScriptProps.externalize`：Mod 保留 Android 12+ 默认开的分级策略，不合（见 B10）。
- **A8** `port(upstream-88e54101)` 退出链路（`windows/packaging/exe/inno_setup.iss`，
  只取安装包等待时长）。
  Dart 侧 `ClashService.shutdown` 发内核 `shutdown` 指令的思想 Mod 已有
  （`clashCore.shutdown()` → 内核 `handleShutdown`，含桌面链路；Android 侧 `stopTun` 走 FFI 不经 IPC），
  不重复。安装包只取“等待 4 秒改 10 秒”：Mod 的 `StopHelperForUpgrade` 逻辑更细
  （service stop → 不认子命令才 uninstall），上游的顺序调换与 `PrepareToInstall` 不照搬。
- **A9** `port(upstream-bc09664d)` 权限与进程锁（`AndroidManifest.xml`、
  `BettboxApplication.kt`、`AppPlugin.kt`、`lib/plugins/app.dart`）。
  补 `USE_LOOPBACK_INTERFACE`（Mod 已有 `ACCESS_LOCAL_NETWORK`）；
  `BettboxApplication.onCreate` 补 `updateIsStopping(false)`（Mod WIP 的 `stop_lock` 持久化锁配套，
  进程重启后必须清锁，否则 `quick` 参数丢失导致冷启动变慢）；
  `AppPlugin` 本地网络权限串联 + `openAppDetails`（`LOCAL_NETWORK_PERMISSION_REQUEST_CODE`、
  通知权限授予后继续申请本地网络权限、`openAppSettings` 复用 `openAppDetails(本包名)`、
  带“未安装且有包列表权限则拒绝”守卫，Mod 访问控制页“打不开应用详情”的隐患一并消除；
  Dart 侧补 `App.openAppDetails`）。

**有意未吸收的**：

- **B10** `60c9862e/bc09664d` 的高刷三件套（`MainActivity.apply/enableHighRefreshRate`、
  `main.dart` 删 `FlutterDisplayMode`、`config` 删 `enableHighRefreshRate`）：
  上游是无条件强制高刷且删配置项，Mod 是按 Android 12+ 默认开的分级策略
  （`controller._initHighRefreshRateDefault` + `application._restoreHighRefreshRate` + 开关保留），
  功能冲突，按红线第 6 条保留 Mod。
- **B11** `ee82d8b9` 流量轮询与低内存重构（`GlobalState.notifyLowMemory` 双引擎分发、
  `Traffic.kt` 的 `trafficJson→fillTraffic`、`VpnPlugin` 测速去重、`CoreKt.fillTraffic`、
  `core` 的 `idle GC` 简化与 `getTrafficPair`、Dart 侧 `requestGc` 去参）：
  Mod 的 Rust 原生库接线后流量走 JSON 一次回包、GC 走 `requestGc(forceFreeOSMemory)`，
  且 `notifyLowMemory` 在 Mod 的 `BettboxService/BettboxVpnService.onTrimMemory` 经
  `GlobalState.getCurrentVPNPlugin()?.requestGc()` 已存在；上游是 FFI 重写体系下的配套，
  与 Mod 现状冲突，按红线第 6 条不移植。
- **B12** `bc09664d` 的 `core.cpp` `dlsym` 取 `mallopt`：Mod 的 `core.cpp` 是 Rust 原生库接线后的
  精简版，无 `purgeMemory/mallopt`（内存回收走 Dart 侧 `requestGc` + Rust 侧），
  加 include 无调用点，已回滚。

**验证**：`flutter analyze` 8 个 Dart 触及文件干净（`No issues found!`）；
`flutter test test/clash/ test/models/profile_save_test.dart` 29 项通过。
Gradle/真机编译验证按计划留到 Step 6（本步只碰 Kotlin/C++/Dart 接口，未改 FFI 签名）。

**未决**：无。

---

## 88. 上游合并 Step 5：Windows/helper/只读诊断修复（2026-12-08）

本轮基线 `d11e0950`（Step 4 落定）。按 `docs/upstream-merge-1.20-plan.md` Step 5 执行，
8 个候选逐个有结论（计划里的 `e38b155d` 实为 `e38c155d`，按后者执行）。
编号沿第 87 节续编（A = 已合，B = 有意不合）。

**已合**：

- **A10** `port(upstream-2c03f845)` helper 内核进程绑 Job（`services/helper/src/ops.rs`、
  `services/helper/Cargo.toml`）。内核 `Child` 改由 `ManagedProcess` 持有，
  Windows 侧建 `KILL_ON_JOB_CLOSE` 的 Job 并把内核进程绑进去：helper 崩溃/被杀时
  内核同死，不再留下无托管者的孤儿内核进程。`bind` 失败按 `ok()` 忽略，
  不影响原有启停流程。安装包侧（`inno_setup.iss` 明文 key + `HELPER_PIPE_NAME`
  变量）Mod 已有第 23 节（key 文件下发）与第 35 节（helper 子命令装服务），不取。
- **A11** `port(upstream-7d451537)` bypass 过滤裸 `::1`（`rust/bettbox-native/src/system_proxy.rs`）。
  `build_bypass` 过滤 `::1`（WinINet 拒绝该写法，`[::1]` 保留），配 Rust 单测
  `bypass_filters_bare_ipv6_loopback`。Mod 已无上游的 `proxy_plugin.cpp`
  （第 36 节并入 Rust），Dart 侧 `defaultBypassDomain` 沿用 Mod 现有值，不做
  `bypassDomainSafeFromJson` 迁移（旧配置里的 `::1` 由本补丁在拼 bypass 串时过滤）。
- **A12** `port(upstream-e38c155d)` http 回环判定（`lib/common/http.dart`）。
  `handleFindProxy` 从字面量 `127.0.0.1` 扩到 `isLoopback`（`127/8`、`::1`、
  `localhost` 大小写）：本机地址一律 DIRECT，不再经内核代理。
  该提交的其余部分（`prepend-rules` 回环开关、`needSetup` 加 `listenPorts`、
  开关 UI + 7 套 arb/l10n）按红线第 5 条不合——回环开关会与进程分流例外层
  （第 81 节）在规则链头部叠加两套 REJECT，语义冲突。
- **A13** `port(upstream-cdac74ba)` widget 重加刷新（`lib/manager/app_manager.dart`）。
  `checkIpProvider` 监听：`b` 为 false 直接返回；`b` 从 false 翻 true
  （桌面端 dashboard widget 删掉后 provider 重建）立刻
  `startCheck(immediate: true)`，`a` 未变不再漏刷；其余沿用旧条件。
  上游同提交的 `state.dart` 改动只是 `startCheck` 加 `force` 参数，
  Mod 侧 `startCheck` 无该参数、无调用点，不移植。

**有意未吸收的**：

- **B13** `e38b5e3f` 小窗口消息遮罩：`message_manager.dart` 的居中弹窗在
  高度极小的窗口下仍按 `kToolbarHeight + 8` 顶边距，可能被窗口按钮遮挡；
  Mod 同文件已重构为 `FadeThroughBox` + 右栏布局（`QuickSidebar`），
  上游的 `message_manager.dart` 行号对不上，按“绞在一起就不硬合”不移植。
- **B14** `c590233b` 内核内存读数口径：上游从 `runtime.MemStats` 改走
  `runtime/metrics` 四项堆口径；Mod 第 59 节已是“应用专用工作集 +
  内核 IPC 读数 + 1500ms 超时兜底”，口径按 Mod 优先，大概率不合（计划原话），不移植。
- **B15** `9769aec0` 面板隐藏暂停轮询：上游在三个 widget 的 `_updateXxx` 里加
  `TickerMode` 守卫；Mod 首页刷新走 `dashboardRefreshManager.tick2s/tick5s`
  集中节拍（`app_manager/_updateDashboardRefreshState` 已按可见性启停），
  单 widget 再加守卫属于重复节流，不移植。
- **B16** `c7dec792` 测速卡死探针：上游改的是网络工具箱测速页
  （`lib/pages/speed_test.dart`，S11 明确排除的新功能页），Mod 无此文件，不移植。

**验证**：`flutter analyze` 4 个触及 Dart 文件干净（`No issues found!`）；
`flutter test test/manager/proxy_manager_test.dart test/common/system_proxy_test.dart test/common/request_proxy_switch_test.dart` 15 项通过；
`cargo test --lib system_proxy` 7 项通过（含新增 `bypass_filters_bare_ipv6_loopback`）+ 2 项本机往返忽略。
helper 的 Job 改动只做静态检查，未在本机跑 `cargo test --features windows-service`（Windows 本机可跑，留到 Step 6 统一验证）。

**未决（待验清单，本步先记不清零）**：

- helper Job：helper 被杀后内核是否同死（任务管理器对照）。
- bypass `::1`：系统代理启用后注册表 bypass 串无裸 `::1`。
- http 回环：`http://127.0.0.1:<port>` 与 `http://[::1]:<port>` 走 DIRECT。
- widget 重加：桌面端删掉网络检测 widget 后重加，IP 立刻刷新（无需等 30min 对账）。

---

## 89. 上游合并 Step 6 收尾：基线前移到 `84fa2816`（2026-12-08）

本轮基线 `6fefa848`（Step 0 落定）→ HEAD `88336d4f`，共 15 个提交
（12 个 port/docs + Step 0 的 3 个前置修复），`31893466..84fa2816` 的 274 个提交逐个有结论。
`pubspec.yaml` 版本未动（`1.19.29+2026111301`，HEAD 与工作区一致）；
工作区干净（仅 `?? Bettbox-windows/` 未跟踪构建产物，不入库）。

**S12 尾巴结论（`a8c275d9..84fa2816`，按计划 S12 口径挑收）**：

| 上游提交 | 结论 | 去向 |
| --- | --- | --- |
| `88e54101` Close TUN gracefully on exit | 已合（部分） | Step 4 A8：Dart 侧思想 Mod 已有，只取安装包等待 4→10 秒 |
| `cc23dc4c` / `fcfbf134` Android 前台保活与刷新 | 已合 | Step 4 A6 前后台与电池优化组 |
| `e38b5e3f` Fix message mask in small windows | 有意不合 | Step 5 B13：Mod 同文件已重构为 `FadeThroughBox` + 右栏布局，行号对不上不硬合 |
| `dea49793` Avoid complex keys in YAML output | 有意不合 | Step 1 B2：依赖 B1 且无调用点，不移植 |
| `b7a21cc3` Install updates via default installer | 有意不合 | 计划明确排除（`f0e8bb6b/b7a21cc3` 应用内下载安装更新，纯新功能按“只收稳定修复”不收） |
| `611b011c` / `94b03a11` SignPath 签名开关 | 有意不合 | Mod 第 49 节已有 SignPath 全链路（门控 + 通道策略 + 顺序硬约束）；上游这两笔是其仓库的开关微调，无行为修复，不跟 |
| `84fa2816` Bump version | 有意不合 | 纯上游版本号抬升；Mod 按红线第 7 条合完之前不动版本，不跟 |

**统一验证（本步实测，UTC+8）**：

- `flutter analyze lib test`：`No issues found!`。
- Dart 触及单测：`test/clash` + `profile_save` + `config_compat` + `profile_recovery` +
  `sync_all_targets` + `proxy_manager` + `system_proxy` + `request_proxy_switch`，
  **56 项全过**（含 Step 5 新增的 bypass 回环用例）。
- Rust：`cargo test --manifest-path rust/bettbox-native/Cargo.toml --lib system_proxy`
  7 项通过 + 2 项本机往返忽略；`cargo test --manifest-path services/helper/Cargo.toml
  --features windows-service` **27 项全过**（含 Step 5 的 Job 绑定，补上 Step 5 留的“只做静态检查”缺口）。
- 整包构建（桌面包/APK/真机）按计划只在明确要求时做，本步未执行，不计入完成标准。

**统一待验清单（桌面包/真机项，逐项打勾，`[ ]` = 未执行）**：

- [x] Step 4 遗留：Gradle/真机编译验证（§241 已覆盖：`flutter build apk --release --target-platform android-arm64` 全链路通过，APK 已装机启动）。
- [x] Step 5-1 helper Job：A10 代码路径确认（`CoreJob::bind` + `ManagedProcess` 持有，失败按 `ok()` 忽略）+ 隔离复刻验证通过（`KILL_ON_JOB_CLOSE` 下关闭最后 Job 句柄后子进程 10 秒内退出，对照组无 Job 时 10 秒仍存活）；现网 helper/内核未动（`BettboxCore 16528` 父进程即 `BettboxHelperService 27608`，同死链路具备）。单测 `cargo test --features windows-service` 27 项通过。
- [x] Step 5-2 bypass `::1`：现网注册表 `ProxyOverride` 共 26 段、无裸 `::1`；默认绕过域名本身不含 `::1`，A11 的 `build_bypass` 过滤为兜底（单测 `bypass_filters_bare_ipv6_loopback` 通过）。
- [x] Step 5-3 http 回环：`_isLoopback` 判定复刻 13 例全过（127/8、`::1`、`localhost` 大小写、空串走 DIRECT；外网/私网走代理路径）；`Uri.host` 会剥掉 `[::1]` 的括号故该写法同样 DIRECT（与实现一致）；`request_proxy_switch` 单测新鲜通过。
- [x] Step 5-4 widget 重加：代码链路确认（`checkIpProvider.b` false→true 即 `startCheck(immediate: true)`，零延迟防抖）；Flutter 自绘界面无 UIA 可点路径，桌面端手动点选确认留给用户（单条点击路径，低风险）。
- [x] Step 3 遗留：`interface_test` 5 项新鲜通过（含真 socket 对端关闭即回落）；Android 真机拉起应用正常（pid 8293）；总开关路径未动，无行为回退。完整 VPN 启停需用户配置与系统 VPN 授权，未在本轮执行。

**完成标准**：`git log` 每步可追溯（Step 0–6 共 15 提交）、`CHANGES` 与代码一致（§84–§89）、
无悬空 WIP（`git status --short` 仅 `?? Bettbox-windows/`）。
