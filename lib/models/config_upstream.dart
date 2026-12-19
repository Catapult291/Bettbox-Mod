// 上游 1.20.x 数据兼容层：读入规范化 + 写出上游可读格式。
//
// Mod 与上游的模型差异集中在这一层用 Map 清洗/映射处理：
// - 上游 `OverrideRule` 只有 `addedRules`；Mod 有 `type/overrideRules/addedRules`。
// - 上游脚本归属是 `profile.scriptId` + `managed/bundle`；Mod 是全局
//   `scriptProps.currentId` + `profile.useScriptOverride`。
// - 上游新增的枚举值与 Mod 支持的集合不同，解析前把不支持的枚举值清洗掉，
//   避免一个未知枚举让整个配置段被丢弃。
// - 写出时补 `profile.scriptId` 与 `rule.addedRules`，让上游覆盖安装仍可读回。

import 'dart:convert';

import 'package:bett_box/common/common.dart';
import 'package:bett_box/models/common.dart';
import 'package:bett_box/models/config.dart';

const _dashboardWidgetNames = <String>{
  'networkSpeed',
  'networkSpeedSmall',
  'outboundModeV2',
  'outboundMode',
  'trafficUsage',
  'networkDetection',
  'tunButton',
  'vpnButton',
  'systemProxyButton',
  'intranetIp',
  'memoryInfo',
  'connectionsCount',
  'ipv6Switch',
  'wakelockSwitch',
  'dnsOverride',
  'snifferOverride',
  'ntpOverride',
  'providersInfo',
  'fcmStatus',
  'onlinePanel',
  'startButton',
};

const _recoveryStrategyNames = {'compatible', 'override'};
const _accessSortNames = {'none', 'installTime', 'updateTime'};
const _trayClickBehaviorNames = {'showPanel', 'showMenu'};
const _proxiesTypeNames = {'tab', 'list'};
const _proxiesSortTypeNames = {'none', 'delay', 'name'};
const _proxiesLayoutNames = {'loose', 'standard', 'tight'};
const _proxiesIconStyleNames = {'standard', 'none', 'icon'};
const _proxyCardTypeNames = {'expand', 'shrink', 'min'};
const _delayAnimationNames = <String>{
  'none',
  'rotatingCircle',
  'pulse',
  'spinningLines',
  'threeInOut',
  'threeBounce',
  'circle',
  'fadingCircle',
  'fadingFour',
  'wave',
  'doubleBounce',
};
const _themeModeNames = {'system', 'light', 'dark'};
const _schemeVariantNames = {
  'tonalSpot',
  'fidelity',
  'monochrome',
  'neutral',
  'vibrant',
  'expressive',
  'content',
  'rainbow',
  'fruitSalad',
};
const _hotActionNames = {'start', 'view', 'mode', 'proxy', 'tun'};
const _keyboardModifierNames = {
  'alt',
  'capsLock',
  'control',
  'fn',
  'meta',
  'shift',
};
const _processAccessModeNames = {'off', 'blacklist', 'whitelist'};
const _overrideRuleTypeNames = {'override', 'added'};

const _clashModeNames = {'rule', 'global', 'direct'};
const _logLevelNames = {'debug', 'info', 'warning', 'error', 'silent'};
const _geodataLoaderNames = {'standard', 'memconservative'};
const _externalControllerNames = {'', '127.0.0.1:9090'};
const _tunStackNames = {'gvisor', 'system', 'mixed', 'mips'};
const _cacheAlgorithmNames = {'arc', 'lru'};
const _dnsModeNames = {'normal', 'fake-ip', 'redir-host', 'hosts'};
const _filterModeNames = {'blacklist', 'whitelist', 'rule'};
const _groupTypeNames = {
  'url-test',
  'select',
  'fallback',
  'load-balance',
  'Selector',
  'URLTest',
  'Fallback',
  'LoadBalance',
};

Object? _deepCopy(Object? value) {
  if (value is Map) {
    return <String, Object?>{
      for (final entry in value.entries)
        entry.key.toString(): _deepCopy(entry.value),
    };
  }
  if (value is List) {
    return <Object?>[for (final item in value) _deepCopy(item)];
  }
  return value;
}

Map<String, Object?>? _asMap(Object? value) =>
    value is Map ? value.cast<String, Object?>() : null;

void _enumField(Map<String, Object?>? map, String key, Set<String> allowed) {
  if (map == null) return;
  final value = map[key];
  if (value == null) return;
  if (value is! String || !allowed.contains(value)) {
    map.remove(key);
  }
}

void _stringListField(Map<String, Object?>? map, String key) {
  if (map == null || !map.containsKey(key)) return;
  final value = map[key];
  if (value == null) return;
  if (value is! List) {
    map.remove(key);
    return;
  }
  final filtered = value.whereType<String>().toList();
  if (filtered.length != value.length) {
    map[key] = filtered;
  }
}

void _stringMapField(Map<String, Object?>? map, String key) {
  if (map == null || !map.containsKey(key)) return;
  final value = map[key];
  if (value == null) return;
  if (value is! Map) {
    map.remove(key);
    return;
  }
  final out = <String, String>{
    for (final entry in value.entries)
      if (entry.value is String) entry.key.toString(): entry.value as String,
  };
  map[key] = out;
}

void _boolField(Map<String, Object?>? map, String key) {
  if (map == null || !map.containsKey(key)) return;
  final value = map[key];
  if (value != null && value is! bool) map.remove(key);
}

void _numField(Map<String, Object?>? map, String key) {
  if (map == null || !map.containsKey(key)) return;
  final value = map[key];
  if (value != null && value is! num) map.remove(key);
}

void _stringField(Map<String, Object?>? map, String key) {
  if (map == null || !map.containsKey(key)) return;
  final value = map[key];
  if (value != null && value is! String) map.remove(key);
}

void _numListField(Map<String, Object?>? map, String key) {
  if (map == null || !map.containsKey(key)) return;
  final value = map[key];
  if (value == null) return;
  if (value is! List) {
    map.remove(key);
    return;
  }
  final filtered = <num>[
    for (final item in value)
      if (item is num) item,
  ];
  if (filtered.isEmpty && value.isNotEmpty) {
    map.remove(key);
  } else if (filtered.length != value.length) {
    map[key] = filtered;
  }
}

void _dashboardWidgetsField(Map<String, Object?>? map, String key) {
  if (map == null || !map.containsKey(key)) return;
  final value = map[key];
  if (value == null) return;
  if (value is! List) {
    map.remove(key);
    return;
  }
  final filtered = <String>[
    for (final item in value)
      if (item is String && _dashboardWidgetNames.contains(item)) item,
  ];
  if (filtered.isEmpty) {
    map.remove(key);
  } else {
    map[key] = filtered;
  }
}

Map<String, Object?>? _sanitizeAccessControl(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return null;
  _boolField(map, 'enable');
  _enumField(map, 'mode', const {'acceptSelected', 'rejectSelected'});
  // Mod 只支持 acceptSelected 模式：上游 rejectSelected 无法表达，降回默认模式，
  // 同时保留 acceptList/manualList，避免解析失败丢整段。
  if (map['mode'] == 'rejectSelected') {
    map['mode'] = 'acceptSelected';
  }
  _stringListField(map, 'acceptList');
  _stringListField(map, 'manualList');
  _enumField(map, 'sort', _accessSortNames);
  _boolField(map, 'isFilterSystemApp');
  _boolField(map, 'isFilterNonInternetApp');
  return map;
}

void _sanitizeAppSetting(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _stringField(map, 'locale');
  _stringField(map, 'testUrl');
  for (final key in const [
    'dashboardWidgets',
    'mobileDashboardWidgets',
    'desktopDashboardWidgets',
  ]) {
    _dashboardWidgetsField(map, key);
  }
  for (final key in const [
    'onlyStatisticsProxy',
    'autoLaunch',
    'silentLaunch',
    'smartDelayLaunch',
    'autoRun',
    'openLogs',
    'closeConnections',
    'showStartSwitch',
    'enableNavBarHapticFeedback',
    'autoCheckUpdate',
    'showLabel',
    'disclaimerAccepted',
    'minimizeOnExit',
    'hidden',
    'developerMode',
    'enableHighRefreshRate',
    'enableHighPriority',
  ]) {
    _boolField(map, key);
  }
  _enumField(map, 'recoveryStrategy', _recoveryStrategyNames);
}

void _sanitizeVpnProps(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  for (final key in const [
    'enable',
    'systemProxy',
    'allowBypass',
    'bypassPrivateRoute',
    'dozeSuspend',
    'smartAutoStop',
    'storeFix',
    'networkFix',
    'disableQuic',
    'highPriorityNotification',
    'networkSpeedNotification',
    'excludeChina',
    'trayEnhancement',
    'enableTraySpeed',
    'alwaysShowTitleBar',
    'quickResponse',
  ]) {
    _boolField(map, key);
  }
  _stringField(map, 'smartAutoStopNetworks');
  _enumField(map, 'trayLeftClickBehavior', _trayClickBehaviorNames);
  _enumField(map, 'trayRightClickBehavior', _trayClickBehaviorNames);
  if (map.containsKey('accessControl')) {
    final access = _sanitizeAccessControl(map['accessControl']);
    if (access == null) {
      map.remove('accessControl');
    } else {
      map['accessControl'] = access;
    }
  }
}

void _sanitizeNetworkProps(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _boolField(map, 'systemProxy');
  _stringListField(map, 'bypassDomain');
  _boolField(map, 'bypassPrivateRoute');
  _stringListField(map, 'bypassPrivateRouteAddress');
  _boolField(map, 'autoSetSystemDns');
}

void _sanitizeProxiesStyle(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _enumField(map, 'type', _proxiesTypeNames);
  _enumField(map, 'sortType', _proxiesSortTypeNames);
  _enumField(map, 'layout', _proxiesLayoutNames);
  _enumField(map, 'iconStyle', _proxiesIconStyleNames);
  _enumField(map, 'cardType', _proxyCardTypeNames);
  _enumField(map, 'delayAnimation', _delayAnimationNames);
  _stringMapField(map, 'iconMap');
  _numField(map, 'concurrencyLimit');
  _boolField(map, 'showHiddenItems');
  _boolField(map, 'hasCustomizedStyle');
}

void _sanitizeThemeProps(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _numField(map, 'primaryColor');
  _numListField(map, 'primaryColors');
  _enumField(map, 'themeMode', _themeModeNames);
  _enumField(map, 'schemeVariant', _schemeVariantNames);
  _boolField(map, 'pureBlack');
  _boolField(map, 'useDarkIcon');
  _boolField(map, 'useHarmonyFont');
  _boolField(map, 'invertTrayIcon');
  if (map['textScale'] != null) {
    final textScale = _asMap(map['textScale']);
    if (textScale == null) {
      map.remove('textScale');
    } else {
      _boolField(textScale, 'enable');
      _numField(textScale, 'scale');
    }
  }
}

Map<String, Object?>? _sanitizeScript(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return null;
  if (map['id'] is! String || map['label'] is! String) return null;
  if (map['content'] != null && map['content'] is! String) {
    map['content'] = '';
  }
  if (map['content'] == null) {
    map['content'] = '';
  }
  _stringField(map, 'url');
  _stringField(map, 'digest');
  _boolField(map, 'compatible');
  _boolField(map, 'volatile');
  if (map.containsKey('custom-options') && map['custom-options'] != null) {
    final rawOptions = map['custom-options'];
    if (rawOptions is! Map) {
      map.remove('custom-options');
    } else {
      final options = <String, bool>{
        for (final entry in rawOptions.entries)
          if (entry.value is bool)
            entry.key.toString(): entry.value as bool,
      };
      if (options.isEmpty && rawOptions.isNotEmpty) {
        map.remove('custom-options');
      } else {
        map['custom-options'] = options;
      }
    }
  }
  return map;
}

void _sanitizeScriptProps(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _stringField(map, 'currentId');
  _stringListField(map, 'added-rules');
  if (map.containsKey('scripts') && map['scripts'] != null) {
    final scripts = map['scripts'];
    if (scripts is! List) {
      map.remove('scripts');
    } else {
      map['scripts'] = [
        for (final item in scripts) ?_sanitizeScript(item),
      ];
    }
  }
}

List<Map<String, Object?>> _sanitizeRules(Object? raw) {
  if (raw is! List) return [];
  return [
    for (final item in raw)
      if (item is Map && item['id'] is String && item['value'] is String)
        <String, Object?>{'id': item['id'], 'value': item['value']},
  ];
}

void _sanitizeOverrideRule(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  final hasType = map.containsKey('type') && map['type'] != null;
  final hasOverrideRules = map.containsKey('overrideRules');
  if (hasType) {
    _enumField(map, 'type', _overrideRuleTypeNames);
  } else if (!hasOverrideRules) {
    // 上游 1.20.x：只有 addedRules，语义是前置规则。
    map['type'] = 'added';
  }
  if (map.containsKey('overrideRules')) {
    map['overrideRules'] = _sanitizeRules(map['overrideRules']);
  }
  if (map.containsKey('addedRules')) {
    map['addedRules'] = _sanitizeRules(map['addedRules']);
  }
}

void _sanitizeProfile(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _stringField(map, 'label');
  _stringField(map, 'currentGroupName');
  _stringField(map, 'url');
  _stringField(map, 'lastUpdateDate');
  if (!map.containsKey('autoUpdateDuration') ||
      map['autoUpdateDuration'] == null) {
    map['autoUpdateDuration'] = defaultUpdateDuration.inMicroseconds;
  }
  if (map.containsKey('subscriptionInfo') && map['subscriptionInfo'] != null) {
    final info = _asMap(map['subscriptionInfo']);
    if (info == null) {
      map.remove('subscriptionInfo');
    } else {
      for (final key in const ['upload', 'download', 'total', 'expire']) {
        _numField(info, key);
      }
    }
  }
  for (final key in const [
    'autoUpdate',
    'follow-update',
    'proxy-update',
    'useScriptOverride',
    'isUpdating',
  ]) {
    _boolField(map, key);
  }
  if (map.containsKey('selectedMap') && map['selectedMap'] != null) {
    final selected = _asMap(map['selectedMap']);
    if (selected == null) {
      map.remove('selectedMap');
    } else {
      final out = <String, String>{
        for (final entry in selected.entries)
          if (entry.value is String)
            entry.key.toString(): entry.value as String,
      };
      map['selectedMap'] = out;
    }
  }
  _stringListField(map, 'unfoldSet');
  _stringField(map, 'ageSecretKey');
  if (map.containsKey('group-switches') && map['group-switches'] != null) {
    final switches = _asMap(map['group-switches']);
    if (switches == null) {
      map.remove('group-switches');
    } else {
      map['group-switches'] = <String, bool>{
        for (final entry in switches.entries)
          if (entry.value is bool)
            entry.key.toString(): entry.value as bool,
      };
    }
  }
  if (map.containsKey('overrideData') && map['overrideData'] != null) {
    final overrideData = _asMap(map['overrideData']);
    if (overrideData == null) {
      map.remove('overrideData');
    } else {
      _boolField(overrideData, 'enable');
      if (overrideData.containsKey('rule')) {
        if (overrideData['rule'] is Map) {
          _sanitizeOverrideRule(overrideData['rule']);
        } else {
          overrideData.remove('rule');
        }
      }
    }
  }
}

void _sanitizeProfiles(Object? raw) {
  if (raw is! List) return;
  for (final profile in raw) {
    if (profile is! Map) continue;
    _sanitizeProfile(profile);
  }
}

void _sanitizeHotKeyActions(Object? raw) {
  if (raw is! List) return;
  final out = <Map<String, Object?>>[];
  for (final item in raw) {
    final map = _asMap(item);
    if (map == null) continue;
    final action = map['action'];
    if (action is! String || !_hotActionNames.contains(action)) continue;
    _numField(map, 'key');
    if (map.containsKey('modifiers') && map['modifiers'] != null) {
      final modifiers = map['modifiers'];
      if (modifiers is! List) {
        map.remove('modifiers');
      } else {
        map['modifiers'] = [
          for (final modifier in modifiers)
            if (modifier is String &&
                _keyboardModifierNames.contains(modifier))
              modifier,
        ];
      }
    }
    out.add(map);
  }
  raw
    ..clear()
    ..addAll(out);
}

void _sanitizeDav(Map<String, Object?> json) {
  final dav = json['dav'];
  if (dav == null) return;
  final map = _asMap(dav);
  if (map == null ||
      map['uri'] is! String ||
      map['user'] is! String ||
      map['password'] is! String) {
    json.remove('dav');
    return;
  }
  _stringField(map, 'fileName');
}

void _sanitizeProcessAccess(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _enumField(map, 'mode', _processAccessModeNames);
  _stringListField(map, 'paths');
}

void _sanitizeTun(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _boolField(map, 'enable');
  _stringField(map, 'device');
  _boolField(map, 'auto-route');
  _enumField(map, 'stack', _tunStackNames);
  _stringListField(map, 'dns-hijack');
  _stringListField(map, 'route-address');
  _stringListField(map, 'route-exclude-address');
  _boolField(map, 'strict-route');
  _boolField(map, 'disable-icmp-forwarding');
  _numField(map, 'mtu');
  _boolField(map, 'endpoint-independent-nat');
  _boolField(map, 'auto-redirect');
}

void _sanitizeDns(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _boolField(map, 'enable');
  _stringField(map, 'listen');
  _boolField(map, 'prefer-h3');
  _enumField(map, 'cache-algorithm', _cacheAlgorithmNames);
  _boolField(map, 'use-hosts');
  _boolField(map, 'use-system-hosts');
  _boolField(map, 'respect-rules');
  _boolField(map, 'ipv6');
  _stringListField(map, 'default-nameserver');
  _enumField(map, 'enhanced-mode', _dnsModeNames);
  _stringField(map, 'fake-ip-range');
  _stringField(map, 'fake-ip-range6');
  _enumField(map, 'fake-ip-filter-mode', _filterModeNames);
  _stringListField(map, 'fake-ip-filter');
  _numField(map, 'fake-ip-ttl');
  _stringMapField(map, 'nameserver-policy');
  _stringListField(map, 'nameserver');
  _stringListField(map, 'fallback');
  _stringListField(map, 'proxy-server-nameserver');
  _stringListField(map, 'direct-nameserver');
  _boolField(map, 'direct-nameserver-follow-policy');
  _boolField(map, 'fallback-lazy-query');
  if (map.containsKey('fallback-filter') && map['fallback-filter'] != null) {
    final filter = _asMap(map['fallback-filter']);
    if (filter == null) {
      map.remove('fallback-filter');
    } else {
      _boolField(filter, 'geoip');
      _stringField(filter, 'geoip-code');
      _stringListField(filter, 'ipcidr');
      _stringListField(filter, 'domain');
    }
  }
}

void _sanitizeSniffer(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  _boolField(map, 'enable');
  _boolField(map, 'override-destination');
  _stringListField(map, 'sniffing');
  _stringListField(map, 'force-domain');
  _stringListField(map, 'skip-src-address');
  _stringListField(map, 'skip-dst-address');
  _stringListField(map, 'skip-domain');
  _stringListField(map, 'port-whitelist');
  _boolField(map, 'force-dns-mapping');
  _boolField(map, 'parse-pure-ip');
  if (map.containsKey('sniff') && map['sniff'] != null) {
    final sniff = _asMap(map['sniff']);
    if (sniff == null) {
      map.remove('sniff');
    } else {
      for (final entry in sniff.entries.toList()) {
        final config = _asMap(entry.value);
        if (config == null) {
          sniff.remove(entry.key);
          continue;
        }
        if (config.containsKey('ports') && config['ports'] is! List) {
          config.remove('ports');
        }
        _boolField(config, 'override-destination');
      }
    }
  }
}

void _sanitizeTunnels(Object? raw) {
  if (raw is! List) return;
  final out = <Map<String, Object?>>[];
  for (final item in raw) {
    final map = _asMap(item);
    if (map == null || map['id'] is! String) continue;
    _stringListField(map, 'network');
    _stringField(map, 'address');
    _stringField(map, 'target');
    _stringField(map, 'proxyName');
    out.add(map);
  }
  raw
    ..clear()
    ..addAll(out);
}

void _sanitizeProxyGroups(Object? raw) {
  if (raw is! List) return;
  final out = <Map<String, Object?>>[];
  for (final item in raw) {
    final map = _asMap(item);
    if (map == null) continue;
    if (map['name'] is! String) continue;
    final type = map['type'];
    if (type is! String || !_groupTypeNames.contains(type)) continue;
    switch (type) {
      case 'Selector':
        map['type'] = 'select';
      case 'URLTest':
        map['type'] = 'url-test';
      case 'Fallback':
        map['type'] = 'fallback';
      case 'LoadBalance':
        map['type'] = 'load-balance';
    }
    _stringListField(map, 'proxies');
    _stringListField(map, 'use');
    for (final key in const [
      'interval',
      'timeout',
      'max-failed-times',
      'tolerance',
    ]) {
      _numField(map, key);
    }
    _boolField(map, 'lazy');
    _boolField(map, 'hidden');
    _stringField(map, 'url');
    _stringField(map, 'filter');
    _stringField(map, 'expected-filter');
    _stringField(map, 'exclude-type');
    _stringField(map, 'icon');
    out.add(map);
  }
  raw
    ..clear()
    ..addAll(out);
}

void _sanitizeClashConfig(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return;
  for (final key in const [
    'mixed-port',
    'socks-port',
    'port',
    'redir-port',
    'tproxy-port',
    'keep-alive-interval',
  ]) {
    _numField(map, key);
  }
  _enumField(map, 'mode', _clashModeNames);
  _boolField(map, 'allow-lan');
  _enumField(map, 'log-level', _logLevelNames);
  _boolField(map, 'ipv6');
  _boolField(map, 'unified-delay');
  _boolField(map, 'tcp-concurrent');
  _enumField(map, 'geodata-loader', _geodataLoaderNames);
  _stringListField(map, 'rule');
  _stringField(map, 'global-ua');
  _enumField(map, 'external-controller', _externalControllerNames);
  _stringField(map, 'secret');
  _stringField(map, 'external-ui-name');
  _stringField(map, 'external-ui-url');
  _stringMapField(map, 'hosts');
  if (map.containsKey('tun') && map['tun'] != null) {
    final tun = _asMap(map['tun']);
    if (tun == null) {
      map.remove('tun');
    } else {
      _sanitizeTun(tun);
    }
  }
  if (map.containsKey('dns') && map['dns'] != null) {
    final dns = _asMap(map['dns']);
    if (dns == null) {
      map.remove('dns');
    } else {
      _sanitizeDns(dns);
    }
  }
  if (map.containsKey('ntp') && map['ntp'] != null) {
    final ntp = _asMap(map['ntp']);
    if (ntp == null) {
      map.remove('ntp');
    } else {
      _boolField(ntp, 'enable');
      _boolField(ntp, 'write-to-system');
      _stringField(ntp, 'server');
      _numField(ntp, 'port');
      _numField(ntp, 'interval');
    }
  }
  if (map.containsKey('sniffer') && map['sniffer'] != null) {
    final sniffer = _asMap(map['sniffer']);
    if (sniffer == null) {
      map.remove('sniffer');
    } else {
      _sanitizeSniffer(sniffer);
    }
  }
  if (map.containsKey('tunnels')) {
    _sanitizeTunnels(map['tunnels']);
  }
  if (map.containsKey('proxy-groups')) {
    _sanitizeProxyGroups(map['proxy-groups']);
  }
  if (map.containsKey('experimental') && map['experimental'] != null) {
    final experimental = _asMap(map['experimental']);
    if (experimental == null) {
      map.remove('experimental');
    } else {
      _boolField(experimental, 'quic-go-disable-gso');
      _boolField(experimental, 'quic-go-disable-ecn');
      _boolField(experimental, 'dialer-ip4p-convert');
    }
  }
  if (map.containsKey('geox-url') && map['geox-url'] != null) {
    final geox = _asMap(map['geox-url']);
    if (geox == null) {
      map.remove('geox-url');
    } else {
      _stringField(geox, 'mmdb');
      _stringField(geox, 'asn');
      _stringField(geox, 'geosite');
    }
  }
}

void _normalizeScriptProfileMapping(Map<String, Object?> json) {
  final scriptProps = _asMap(json['scriptProps']);
  final profiles = json['profiles'];
  if (scriptProps == null || profiles is! List) return;

  final scriptIds = <String>{
    for (final script in (scriptProps['scripts'] is List
            ? scriptProps['scripts'] as List
            : const []))
      if (script is Map && script['id'] is String) script['id'] as String,
  };

  String? chosen;
  final existing = scriptProps['currentId'];
  if (existing is String && existing.isNotEmpty) {
    chosen = existing;
  } else if (scriptIds.isNotEmpty) {
    final currentProfileId = json['currentProfileId'];
    String? candidate;
    for (final profile in profiles) {
      if (profile is! Map) continue;
      if (profile['id'] == currentProfileId &&
          profile['scriptId'] is String &&
          scriptIds.contains(profile['scriptId'])) {
        candidate = profile['scriptId'] as String;
        break;
      }
    }
    if (candidate == null) {
      for (final profile in profiles) {
        if (profile is! Map) continue;
        final sid = profile['scriptId'];
        if (sid is String && scriptIds.contains(sid)) {
          candidate = sid;
          break;
        }
      }
    }
    chosen = candidate;
  }

  if (scriptProps['currentId'] == null && chosen != null) {
    scriptProps['currentId'] = chosen;
  }

  for (final profile in profiles) {
    if (profile is! Map) continue;
    final hasUse = profile['useScriptOverride'] is bool;
    if (hasUse) continue;
    // 旧版 Mod 配置没有 useScriptOverride 时沿用 Mod 默认值 true；只有上游
    // 写出的 profile（带 `scriptId` 键）才按脚本归属映射。
    if (!profile.containsKey('scriptId')) continue;
    final managed = profile['managed'] == true || profile['bundle'] != null;
    final sid = profile['scriptId'];
    profile['useScriptOverride'] =
        !managed && chosen != null && sid is String && sid == chosen;
  }
}

/// 读入规范化：深拷贝输入后做旧版迁移 + 上游字段/枚举清洗与映射，
/// 不改动调用方传入的 Map（供 `Config.compatibleFromJson` 调用）。
Map<String, Object?> normalizeUpstreamConfigJson(Map<String, Object?> input) {
  final json = (_deepCopy(input) as Map).cast<String, Object?>();

  // 旧版 AccessControl 顶层字段迁移。
  try {
    final accessControlMap = json['accessControl'];
    final isAccessControl = json['isAccessControl'];
    if (accessControlMap is Map) {
      accessControlMap['enable'] = isAccessControl;
      if (json['vpnProps'] is Map) {
        (json['vpnProps'] as Map)['accessControl'] = accessControlMap;
      }
    }
  } catch (_) {}

  // 旧版访问控制排序值：'name' -> 'none'，'time' -> 'updateTime'。
  try {
    void migrateSort(dynamic accessControl) {
      if (accessControl is Map) {
        final sort = accessControl['sort'];
        if (sort == 'name') {
          accessControl['sort'] = 'none';
        } else if (sort == 'time') {
          accessControl['sort'] = 'updateTime';
        }
      }
    }

    migrateSort(json['accessControl']);
    if (json['vpnProps'] is Map) {
      migrateSort((json['vpnProps'] as Map)['accessControl']);
    }
  } catch (_) {}

  // 旧版 int profile ID -> string。
  try {
    final currentProfileId = json['currentProfileId'];
    if (currentProfileId is int) {
      json['currentProfileId'] = currentProfileId.toString();
    }
  } catch (_) {}

  try {
    final profiles = json['profiles'];
    if (profiles is List) {
      for (final profile in profiles) {
        if (profile is Map) {
          final id = profile['id'];
          if (id is int) {
            profile['id'] = id.toString();
          }
        }
      }
    }
  } catch (_) {}

  // 旧版双脚本角色字段迁移。
  try {
    final scriptProps = json['scriptProps'];
    if (scriptProps is Map) {
      final ruleScriptId = scriptProps['rule-script-id'];
      if (ruleScriptId is String) {
        scriptProps['currentId'] = ruleScriptId;
      }
    }
  } catch (_) {}

  // 逐段清洗：先清洗枚举/字段，再做脚本归属映射。
  if (json['appSetting'] is Map) _sanitizeAppSetting(json['appSetting']);
  if (json['vpnProps'] is Map) _sanitizeVpnProps(json['vpnProps']);
  if (json['networkProps'] is Map) _sanitizeNetworkProps(json['networkProps']);
  if (json['proxiesStyle'] is Map) _sanitizeProxiesStyle(json['proxiesStyle']);
  if (json['themeProps'] is Map) _sanitizeThemeProps(json['themeProps']);
  if (json['scriptProps'] is Map) _sanitizeScriptProps(json['scriptProps']);
  if (json['profiles'] is List) _sanitizeProfiles(json['profiles']);
  if (json['hotKeyActions'] is List) _sanitizeHotKeyActions(json['hotKeyActions']);
  if (json['processAccess'] is Map) {
    _sanitizeProcessAccess(json['processAccess']);
  }
  if (json['patchClashConfig'] is Map) {
    _sanitizeClashConfig(json['patchClashConfig']);
  }
  _sanitizeDav(json);

  _normalizeScriptProfileMapping(json);
  return json;
}

/// 写出层：把 Config 转成上游可读的 JSON Map。
///
/// Mod 的 `useScriptOverride + scriptProps.currentId` 映射回上游
/// `profile.scriptId`；`OverrideRule` 的 `addedRules` 镜像在
/// `profile.g.dart` 的 `_$OverrideRuleToJson` 中处理。
Map<String, dynamic> configToUpstreamJson(Config config) {
  final json = jsonDecode(jsonEncode(config.toJson())) as Map<String, dynamic>;
  final scriptId = config.scriptProps.realId ?? config.scriptProps.currentId;
  // 上游 `OverrideRule` 只有 `addedRules`：Mod 的 override 规则镜像到
  // addedRules，保证上游覆盖安装后生效规则不丢；Mod 自己的偏好存储仍是
  // 原来的 `type/overrideRules/addedRules` 三分结构。
  final profiles = json['profiles'];
  if (profiles is List) {
    for (var i = 0; i < profiles.length; i++) {
      final profile = profiles[i];
      if (profile is! Map) continue;
      if (i < config.profiles.length) {
        profile['scriptId'] = config.profiles[i].useScriptOverride
            ? scriptId
            : null;
      }
      final overrideData = profile['overrideData'];
      if (overrideData is Map) {
        final rule = overrideData['rule'];
        if (rule is Map && rule['type'] == 'override') {
          final overrideRules = rule['overrideRules'];
          if (overrideRules is List && overrideRules.isNotEmpty) {
            rule['addedRules'] = overrideRules;
          }
        }
      }
    }
  }
  // Mod 的 ProxyGroup 枚举序列化为 `Selector/URLTest/Fallback/LoadBalance`，
  // 上游 `GroupType.parseProfileType` 只认 clash 的 `select/url-test/...`：
  // 不改写的话上游解析 `patchClashConfig` 抛错会整段回默认。
  final patch = json['patchClashConfig'];
  if (patch is Map) {
    final groups = patch['proxy-groups'];
    if (groups is List) {
      for (final group in groups) {
        if (group is! Map) continue;
        final type = group['type'];
        group['type'] = switch (type) {
          'Selector' => 'select',
          'URLTest' => 'url-test',
          'Fallback' => 'fallback',
          'LoadBalance' => 'load-balance',
          _ => type,
        };
      }
    }
  }
  return json;
}

/// 上游脚本外置：把内联 content 写回 `scripts/<id>.js` 并回填内存 content。
Future<ScriptProps> hydrateScriptProps(ScriptProps props) async {
  if (props.scripts.isEmpty) return props;
  var changed = false;
  final next = <Script>[];
  for (final script in props.scripts) {
    if (script.content.isNotEmpty) {
      next.add(script);
      continue;
    }
    final content = await script.readContent();
    if (content.isNotEmpty) {
      changed = true;
      final head = content.length > 2000 ? content.substring(0, 2000) : content;
      next.add(
        script.copyWith(
          content: content,
          digest: script.digest ?? content.toMd5(),
          compatible: script.compatible ||
              head.contains('Compatible_With_Bettbox'),
          volatile:
              script.volatile ?? volatileScriptPattern.hasMatch(content),
        ),
      );
    } else {
      next.add(script);
    }
  }
  return changed ? props.copyWith(scripts: next) : props;
}

/// 恢复/保存时把脚本内容镜像到 `scripts/<id>.js`，并返回带完整 content 的
/// [ScriptProps]（外置脚本先从文件读回）。
Future<ScriptProps> mirrorScriptProps(ScriptProps props) async {
  final next = <Script>[];
  for (final script in props.scripts) {
    final content = await script.readContent();
    if (content.isEmpty) {
      next.add(script);
      continue;
    }
    next.add(await script.mirrorContent(content));
  }
  return props.copyWith(scripts: next);
}

/// 应用启动时把外置脚本内容读回内存（Mod 的求值/编辑器链路读取 `content`）。
Future<Config> hydrateExternalScripts(Config config) async {
  if (config.scriptProps.scripts.every((script) => script.content.isNotEmpty)) {
    return config;
  }
  final props = await hydrateScriptProps(config.scriptProps);
  if (props == config.scriptProps) return config;
  return config.copyWith(scriptProps: props);
}
