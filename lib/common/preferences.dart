import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bett_box/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config_blob.dart';
import 'constant.dart';
import 'path.dart';
import 'print.dart';

class Preferences {
  static Preferences? _instance;
  Completer<SharedPreferences?> sharedPreferencesCompleter = Completer();

  /// 各 [ConfigSlice] 上一次的编码结果，见 [encodeConfigBlob]。
  final Map<ConfigSlice, String> _configSliceCache = {};

  /// 落盘串行化：编码 + 写盘排队执行，避免先编码的后写盘把新值盖回旧值。
  Future<void> _saveChain = Future<void>.value();

  Future<bool> get isInit async => await sharedPreferencesCompleter.future != null;

  Preferences._internal() {
    SharedPreferences.getInstance()
        .then((value) => sharedPreferencesCompleter.complete(value))
        .onError((_, _) => sharedPreferencesCompleter.complete(null));
  }

  factory Preferences() {
    _instance ??= Preferences._internal();
    return _instance!;
  }

  Future<ClashConfig?> getClashConfig() async {
    final preferences = await sharedPreferencesCompleter.future;
    final clashConfigString = preferences?.getString(clashConfigKey);
    if (clashConfigString == null) return null;
    try {
      final clashConfigMap = json.decode(clashConfigString);
      return ClashConfig.fromJson(clashConfigMap);
    } catch (e, stackTrace) {
      commonPrint.log('Failed to parse clash config from preferences: $e\n$stackTrace');
      return null;
    }
  }

  Future<String?> _readText(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      return content.isEmpty ? null : content;
    } catch (_) {
      return null;
    }
  }

  Config? _parseConfig(String? content, String source) {
    if (content == null) return null;
    try {
      final decoded = json.decode(content);
      if (decoded is! Map) return null;
      return Config.compatibleFromJson(Map<String, Object?>.from(decoded));
    } catch (e, stackTrace) {
      commonPrint.log('Failed to parse config from $source: $e\n$stackTrace');
      return null;
    }
  }

  Future<void> _writeAtomic(String path, String content) async {
    final temp = File('$path.${DateTime.now().microsecondsSinceEpoch}.tmp');
    await temp.parent.create(recursive: true);
    await temp.writeAsString(content, flush: true);
    try {
      await temp.rename(path);
    } catch (_) {
      await temp.copy(path);
      await temp.delete();
    }
  }

  /// 尽力把配置镜像到上游 `config.json`（原子写 + `.bak`），失败静默：
  /// 偏好 `config` 仍是 Mod 的主存储，文件镜像只负责被上游覆盖安装时继承。
  Future<void> _mirrorConfigFile(String blob) async {
    try {
      final path = await appPath.appConfigPathOrNull;
      if (path == null) return;
      await _writeAtomic(path, blob);
      await _writeAtomic('$path.bak', blob);
    } catch (e) {
      commonPrint.log('Mirror config.json failed: $e');
    }
  }

  /// 上游口径的 profiles 分片：Mod 的 `useScriptOverride + scriptProps.currentId`
  /// 映射回 `profile.scriptId`，供上游覆盖安装后读回。
  String _encodeUpstreamProfiles(Config config) {
    try {
      return json.encode(configToUpstreamJson(config)['profiles']);
    } catch (_) {
      return json.encode(config.profiles);
    }
  }

  /// 上游口径的完整配置 JSON。
  String _encodeUpstreamConfig(Config config) {
    try {
      return json.encode(configToUpstreamJson(config));
    } catch (_) {
      return json.encode(config.toJson());
    }
  }

  Future<Config?> getConfig() async {
    final preferences = await sharedPreferencesCompleter.future;
    final configString = preferences?.getString(configKey);

    // 读取顺序：偏好 `config` 优先（Mod 的现有口径，保证既有测试与旧版升级），
    // 缺省或解析失败时回退上游 `config.json` → `config.json.bak`。
    Config? config = _parseConfig(configString, 'preferences');
    final path = await appPath.appConfigPathOrNull;
    String? fileContent;
    String? fileConfigString;
    if (config == null && path != null) {
      fileContent = await _readText(path);
      config = _parseConfig(fileContent, 'config.json');
      if (config == null) {
        fileContent = await _readText('$path.bak');
        config = _parseConfig(fileContent, 'config.json.bak');
      }
      if (config != null) {
        fileConfigString = fileContent;
      }
    }

    if (config == null) return null;

    // 上游外置脚本：把 `scripts/<id>.js` 的源码读回内存 content（Mod 的
    // 求值/编辑器链路始终读 content）。
    final hydrated = await hydrateExternalScripts(config);
    final scriptsHydrated = hydrated != config;
    config = hydrated;

    // 上游遗留的 `config.json` 被 Mod 继承后，尽快写回偏好主存储，
    // 这样上游再次覆盖安装时 legacy 偏好回退仍能读到同一份数据。
    if (configString == null || scriptsHydrated) {
      try {
        clearConfigSliceCache();
        final blob = json.encode(config.toJson());
        await preferences?.setString(configKey, blob);
        if (fileConfigString == null || scriptsHydrated) {
          unawaited(_mirrorConfigFile(_encodeUpstreamConfig(config)));
        } else if (path != null) {
          // 备份当前选中的有效文件内容，供上游启动时的 .bak 回退。
          unawaited(_writeAtomic('$path.bak', fileConfigString));
        }
      } catch (e) {
        commonPrint.log('Migrate config to preferences failed: $e');
      }
    } else if (fileContent == null && path != null) {
      // 仅偏好有数据（旧版 Mod）：补一份上游视角的镜像，方便首次被上游覆盖。
      unawaited(_mirrorConfigFile(_encodeUpstreamConfig(config)));
    }

    if (preferences?.getBool('autoLaunch') != config.appSetting.autoLaunch) {
      await preferences?.setBool('autoLaunch', config.appSetting.autoLaunch);
    }

    return config;
  }

  /// 在途落盘全部完成的 future；没有在途任务时立即完成。
  Future<void> get idle => _saveChain;

  /// 落盘配置。[changedSlices] 为空时写全部分片；只传实际变过的分片时，
  /// 其余分片复用缓存里的编码结果（格式仍是单个 `config` 键的整包 JSON）。
  Future<bool> saveConfig(
    Config config, {
    Set<ConfigSlice>? changedSlices,
  }) {
    final next = _saveChain.then(
      (_) => _saveConfig(config, changedSlices ?? ConfigSlice.values.toSet()),
    );
    // 链上只关心顺序，单次失败不能把后续落盘一起挡掉。
    _saveChain = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<bool> _saveConfig(
    Config config,
    Set<ConfigSlice> changedSlices,
  ) async {
    final preferences = await sharedPreferencesCompleter.future;

    await preferences?.setBool('autoLaunch', config.appSetting.autoLaunch);

    // 先编码到副本：写盘失败时缓存保持上一次成功的内容，这些分片在下次落盘时
    // 是缓存未命中，会连同当前值重新编码写进去（不必重发一次保存）。
    final cache = Map<ConfigSlice, String>.of(_configSliceCache);
    final blob = encodeConfigBlob(config, changedSlices, cache);
    final saved = await preferences?.setString(configKey, blob) ?? false;
    if (saved) {
      _configSliceCache
        ..clear()
        ..addAll(cache);
      // 同步镜像到上游 config.json（尽力而为，不阻塞偏好保存结果）：
      // 复用分片缓存，只把 profiles 换成上游口径（补 `profile.scriptId`）。
      await _mirrorConfigFile(
        encodeConfigBlob(
          config,
          const {},
          _configSliceCache,
          overrides: {ConfigSlice.profiles: _encodeUpstreamProfiles(config)},
        ),
      );
    }
    return saved;
  }

  /// 丢掉分片编码缓存：整包替换 [Config]（清空设置、外部导入）后下次落盘
  /// 必须重新编码全部字段。
  void clearConfigSliceCache() => _configSliceCache.clear();

  Future<void> clearClashConfig() async {
    final preferences = await sharedPreferencesCompleter.future;
    preferences?.remove(clashConfigKey);
  }

  Future<void> clearPreferences() async {
    clearConfigSliceCache();
    final sharedPreferencesIns = await sharedPreferencesCompleter.future;
    await sharedPreferencesIns?.clear();
    final path = await appPath.appConfigPathOrNull;
    if (path != null) {
      for (final file in [File(path), File('$path.bak')]) {
        try {
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }
      final scriptsDirPath = await appPath.scriptsDirPathOrNull;
      if (scriptsDirPath == null) return;
      final scriptsDir = Directory(scriptsDirPath);
      try {
        if (await scriptsDir.exists()) {
          await scriptsDir.delete(recursive: true);
        }
      } catch (_) {}
    }
  }
}

final preferences = Preferences();
