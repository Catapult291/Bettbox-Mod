import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:bett_box/common/common.dart';
import 'package:bett_box/controller.dart';
import 'package:bett_box/enum/enum.dart';
import 'package:bett_box/models/models.dart';
import 'package:bett_box/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;

  @override
  Future<String?> getTemporaryPath() async => root;

  @override
  Future<String?> getDownloadsPath() async => root;
}

Map<String, Object?> _upstreamConfig() => <String, Object?>{
  'appSetting': {
    'locale': 'zh_CN',
    'dashboardWidgets': [
      'networkSpeed',
      'profileInfo',
      'startButton',
    ],
    'mobileDashboardWidgets': ['profileInfo', 'startButton'],
    'startSwitchStyle': 'tonal',
    'sidebarCollapsed': false,
  },
  'profiles': [
    {
      'id': 'p1',
      'label': '上游订阅',
      'url': 'https://example.com/sub.yaml',
      'autoUpdateDuration': 3600000000,
      'scriptId': 's1',
      'managed': false,
      'overrideData': {
        'enable': true,
        'rule': {
          'addedRules': [
            {'id': 'r1', 'value': 'DOMAIN,example.com,PROXY'},
          ],
        },
      },
      'overrideTest': 'ignored',
    },
    {
      'id': 'p2',
      'label': '另一个订阅',
      'url': '',
      'autoUpdateDuration': 7200000000,
    },
  ],
  'currentProfileId': 'p1',
  'proxiesStyle': {
    'delayAnimation': 'chasingDots',
    'type': 'list',
  },
  'vpnProps': {
    'accessControl': {'enable': true, 'mode': 'rejectSelected', 'rejectList': ['a.b']},
  },
  'themeProps': {
    'themeMode': 'dark',
    'primaryColors': [1, 2, 3],
  },
  'scriptProps': {
    'scripts': [
      {'id': 's1', 'label': 'main.js', 'content': '', 'url': null},
    ],
  },
  'hotKeyActions': [
    {'action': 'start', 'key': 70, 'modifiers': ['control', 'unknown']},
  ],
  'patchClashConfig': {
    'mode': 'rule',
    'log-level': 'warning',
    'external-controller': '127.0.0.1:9090',
    'proxy-groups': [
      {'name': 'G', 'type': 'url-test', 'proxies': ['A']},
    ],
    'dns': {'enhanced-mode': 'fake-ip', 'listen': '0.0.0.0:1053'},
    'tun': {'enable': true, 'stack': 'gvisor'},
    'unknown-field': 'x',
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dataDir;
  late SharedPreferences prefs;

  setUpAll(() async {
    dataDir = await Directory.systemTemp.createTemp('bettbox_upstream_');
    PathProviderPlatform.instance = _FakePathProvider(dataDir.path);
    SharedPreferences.setMockInitialValues({});
    prefs = (await preferences.sharedPreferencesCompleter.future)!;
  });

  tearDownAll(() async {
    try {
      await dataDir.delete(recursive: true);
    } catch (_) {}
  });

  setUp(() async {
    // 上一次 getConfig/saveConfig 可能还有未 await 完成的镜像写盘，先等它落完。
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await prefs.clear();
    preferences.clearConfigSliceCache();
    for (final entity in dataDir.listSync()) {
      try {
        entity.deleteSync(recursive: true);
      } catch (_) {}
    }
    for (final name in const ['config.json', 'config.json.bak']) {
      final file = File('${dataDir.path}/$name');
      if (file.existsSync()) file.deleteSync();
    }
    final scriptsDir = Directory('${dataDir.path}/scripts');
    if (scriptsDir.existsSync()) scriptsDir.deleteSync(recursive: true);
  });

  test('上游 config.json 继承：规则/脚本/枚举清洗不丢段', () async {
    final configFile = File('${dataDir.path}/config.json');
    await configFile.writeAsString(json.encode(_upstreamConfig()));
    final scriptFile = File('${dataDir.path}/scripts/s1.js');
    await scriptFile.parent.create(recursive: true);
    await scriptFile.writeAsString('Compatible_With_Bettbox\nfunction main(c){return c}');
    // 备份目录里不应存在任何脚本，读取后应回填 content。
    final config = await preferences.getConfig();

    expect(config, isNotNull);
    expect(config!.profiles.map((p) => p.id), ['p1', 'p2']);
    final p1 = config.profiles.first;
    expect(p1.useScriptOverride, isTrue, reason: '上游 scriptId 命中当前脚本');
    expect(p1.overrideData.rule.rules.map((r) => r.value), [
      'DOMAIN,example.com,PROXY',
    ]);
    expect(p1.overrideData.rule.type, OverrideRuleType.added);
    expect(config.scriptProps.currentId, 's1');
    expect(
      config.scriptProps.currentScript?.content,
      contains('Compatible_With_Bettbox'),
      reason: '外置脚本源码要读回内存',
    );
    expect(config.scriptProps.currentScript?.compatible, isTrue);
    // 上游未知枚举值清洗成合法值；其余字段保留。
    expect(config.proxiesStyle.delayAnimation, DelayAnimationType.none);
    expect(config.proxiesStyle.type, ProxiesType.list);
    expect(config.patchClashConfig.mode, Mode.rule);
    expect(config.patchClashConfig.dns.listen, '0.0.0.0:1053');
    expect(config.patchClashConfig.tun.stack, TunStack.gvisor);
    expect(config.patchClashConfig.proxyGroups.single.type, GroupType.URLTest);
    expect(config.hotKeyActions.single.modifiers, {KeyboardModifier.control});
    expect(config.appSetting.dashboardWidgets, [
      DashboardWidget.networkSpeed,
      DashboardWidget.startButton,
    ]);
    expect(config.vpnProps.accessControl.mode, AccessControlMode.acceptSelected);
    expect(config.appSetting.locale, 'zh_CN');
    // 迁移后偏好里也写了一份，供上游再次覆盖时 legacy 回退。
    expect(prefs.getString(configKey), isNotNull);
    expect(await configFile.exists(), isTrue);
  });

  test('config.json 损坏时回退 .bak，保存后写出上游可读字段', () async {
    await File('${dataDir.path}/config.json').writeAsString('{broken');
    await File('${dataDir.path}/config.json.bak').writeAsString(
      json.encode({
        ..._upstreamConfig(),
        'profiles': [
          {
            'id': 'p1',
            'label': 'bak',
            'url': '',
            'autoUpdateDuration': 3600000000,
            'scriptId': 's1',
          },
        ],
        'scriptProps': {
          'scripts': [
            {'id': 's1', 'label': 'main.js', 'content': 'x'},
          ],
        },
      }),
    );

    final config = await preferences.getConfig();
    expect(config?.profiles.single.label, 'bak');
    expect(config?.scriptProps.currentId, 's1');

    final saved = await preferences.saveConfig(
      config!.copyWith(
        profiles: [
          config.profiles.single.copyWith(
            overrideData: const OverrideData(
              enable: true,
              rule: OverrideRule(
                type: OverrideRuleType.override,
                overrideRules: [
                  Rule(id: 'r1', value: 'DOMAIN,override.com,PROXY'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    expect(saved, isTrue);

    final upJson =
        json.decode(await File('${dataDir.path}/config.json').readAsString())
            as Map<String, dynamic>;
    final profile = (upJson['profiles'] as List).single as Map;
    expect(profile['scriptId'], 's1');
    final rule = (profile['overrideData'] as Map)['rule'] as Map;
    expect((rule['addedRules'] as List).single['value'],
        'DOMAIN,override.com,PROXY');

    // 偏好里仍是 Mod 原格式，能原样读回。
    final fromPrefs = await preferences.getConfig();
    expect(
      fromPrefs!.profiles.single.overrideData.rule.overrideRules.single.value,
      'DOMAIN,override.com,PROXY',
    );
  });

  test('外置脚本生命周期：镜像/读回/删除与 clearPreferences 清理', () async {
    const script = Script(id: 's1', label: 'main.js', content: 'abc');
    final mirrored = await script.mirrorContent('abc');
    expect(mirrored.content, 'abc', reason: '内存 content 保留供求值链路使用');
    expect(File('${dataDir.path}/scripts/s1.js').readAsStringSync(), 'abc');
    expect(await mirrored.readContent(), 'abc');

    final external = const Script(id: 's1', label: 'main.js');
    expect(await external.readContent(), 'abc');

    await external.deleteContent();
    expect(File('${dataDir.path}/scripts/s1.js').existsSync(), isFalse);

    await File('${dataDir.path}/config.json').writeAsString('{}');
    await File('${dataDir.path}/config.json.bak').writeAsString('{}');
    await File('${dataDir.path}/scripts/s1.js').writeAsString('abc');
    await preferences.clearPreferences();
    expect(File('${dataDir.path}/config.json').existsSync(), isFalse);
    expect(File('${dataDir.path}/config.json.bak').existsSync(), isFalse);
    expect(Directory('${dataDir.path}/scripts').existsSync(), isFalse);
  });

  testWidgets('备份内联外置脚本源码', (tester) async {
    globalState.appState = AppState(
      viewSize: const Size(360, 800),
      brightness: Brightness.light,
      requests: FixedList(maxLength),
      version: 1,
      logs: FixedList(maxLength),
      traffics: FixedList(30),
      totalTraffic: Traffic(),
      systemUiOverlayStyle: const SystemUiOverlayStyle(),
    );
    await tester.runAsync(() async {
      final scriptFile = File('${dataDir.path}/scripts/s1.js');
      await scriptFile.parent.create(recursive: true);
      await scriptFile.writeAsString('function main(c){return c}');
    });

    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) {
            globalState.appController = AppController(context, ref);
            return const SizedBox();
          },
        ),
      ),
    );
    globalState.config = Config(
      themeProps: defaultThemeProps,
      patchClashConfig: defaultClashConfig,
      profiles: [
        const Profile(
          id: 'p1',
          url: 'https://example.com/sub.yaml',
          autoUpdateDuration: Duration(hours: 1),
        ),
      ],
      currentProfileId: 'p1',
      scriptProps: const ScriptProps(
        currentId: 's1',
        // 模拟上游外置脚本：内存 content 为空，源码在 scripts/s1.js。
        scripts: [Script(id: 's1', label: 'main.js')],
      ),
    );

    late List<int> bytes;
    await tester.runAsync(() async {
      bytes = await globalState.appController.backupData();
    });
    expect(bytes, isNotEmpty);
    final archive = ZipDecoder().decodeBytes(bytes);
    final configFile = archive.files.firstWhere(
      (file) => file.name == 'config.json',
    );
    final backupConfig = json.decode(utf8.decode(configFile.content)) as Map;
    final scripts = ((backupConfig['scriptProps'] as Map)['scripts'] as List);
    expect(
      (scripts.single as Map)['content'],
      'function main(c){return c}',
      reason: '备份里的脚本必须内联源码，上游恢复才拿得到',
    );

    // 恢复：脚本写回 scripts/<id>.js，profile 重新映射到当前脚本。
    await tester.runAsync(() async {
      await File('${dataDir.path}/scripts/s1.js').delete();
      globalState.config = Config(
        themeProps: defaultThemeProps,
        patchClashConfig: defaultClashConfig,
        profiles: const [],
      );
      await globalState.appController.recoveryData(bytes, RecoveryOption.all);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });

    final restoredScript = File('${dataDir.path}/scripts/s1.js');
    expect(restoredScript.existsSync(), isTrue);
    expect(restoredScript.readAsStringSync(), 'function main(c){return c}');
    final restored = globalState.config;
    expect(restored.scriptProps.currentId, 's1');
    expect(restored.scriptProps.currentScript?.content,
        'function main(c){return c}');
    expect(restored.profiles.single.id, 'p1');
    expect(restored.profiles.single.useScriptOverride, isTrue);
  });
}
