import 'dart:async';

import 'package:bett_box/common/common.dart';
import 'package:bett_box/models/models.dart';
import 'package:bett_box/state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/config.g.dart';

@riverpod
class AppSetting extends _$AppSetting with AutoDisposeNotifierMixin {
  @override
  AppSettingProps build() {
    return globalState.config.appSetting;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(appSetting: value),
      ConfigSlice.appSetting,
    );
  }

  void updateState(AppSettingProps Function(AppSettingProps state) builder) {
    state = builder(state).copyWith(minimizeOnExit: true);
  }
}

@riverpod
class WindowSetting extends _$WindowSetting with AutoDisposeNotifierMixin {
  @override
  WindowProps build() {
    return globalState.config.windowProps;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(windowProps: value),
      ConfigSlice.windowProps,
    );
  }

  void updateState(WindowProps Function(WindowProps state) builder) {
    state = builder(state);
  }
}

@riverpod
class VpnSetting extends _$VpnSetting with AutoDisposeNotifierMixin {
  @override
  VpnProps build() {
    return globalState.config.vpnProps;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(vpnProps: value),
      ConfigSlice.vpnProps,
    );
  }

  void updateState(VpnProps Function(VpnProps state) builder) {
    state = builder(state);
  }
}

@riverpod
class NetworkSetting extends _$NetworkSetting with AutoDisposeNotifierMixin {
  @override
  NetworkProps build() {
    return globalState.config.networkProps;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(networkProps: value),
      ConfigSlice.networkProps,
    );
  }

  void updateState(NetworkProps Function(NetworkProps state) builder) {
    state = builder(state);
  }
}

@riverpod
class ThemeSetting extends _$ThemeSetting with AutoDisposeNotifierMixin {
  @override
  ThemeProps build() {
    return globalState.config.themeProps;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(themeProps: value),
      ConfigSlice.themeProps,
    );
  }

  void updateState(ThemeProps Function(ThemeProps state) builder) {
    state = builder(state);
  }
}

@riverpod
class Profiles extends _$Profiles with AutoDisposeNotifierMixin {
  @override
  List<Profile> build() {
    return globalState.config.profiles;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(profiles: value),
      ConfigSlice.profiles,
    );
  }

  String? _getLabel(String? label, String id) {
    final realLabel = label ?? id;
    final hasDup =
        state.indexWhere(
          (element) => element.label == realLabel && element.id != id,
        ) !=
        -1;
    if (hasDup) {
      return _getLabel(utils.getOverwriteLabel(realLabel), id);
    } else {
      return label;
    }
  }

  void setProfile(Profile profile) {
    final List<Profile> profilesTemp = List.from(state);
    final index = profilesTemp.indexWhere(
      (element) => element.id == profile.id,
    );
    final updateProfile = profile.copyWith(
      label: _getLabel(profile.label, profile.id),
    );
    if (index == -1) {
      profilesTemp.add(updateProfile);
    } else {
      profilesTemp[index] = updateProfile;
    }
    state = profilesTemp;
  }

  void updateProfile(
    String profileId,
    Profile Function(Profile profile) builder,
  ) {
    final List<Profile> profilesTemp = List.from(state);
    final index = profilesTemp.indexWhere((element) => element.id == profileId);
    if (index != -1) {
      profilesTemp[index] = builder(profilesTemp[index]);
    }
    state = profilesTemp;
  }

  void deleteProfileById(String id) {
    state = state.where((element) => element.id != id).toList();
  }
}

@riverpod
class CurrentProfileId extends _$CurrentProfileId
    with AutoDisposeNotifierMixin {
  @override
  String? build() {
    return globalState.config.currentProfileId;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(currentProfileId: value),
      ConfigSlice.currentProfileId,
    );
  }
}

@riverpod
class AppDAVSetting extends _$AppDAVSetting with AutoDisposeNotifierMixin {
  @override
  DAV? build() {
    return globalState.config.dav;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(dav: value),
      ConfigSlice.dav,
    );
  }

  void updateState(DAV? Function(DAV? state) builder) {
    state = builder(state);
  }
}

@riverpod
class OverrideDns extends _$OverrideDns with AutoDisposeNotifierMixin {
  @override
  bool build() {
    return globalState.config.overrideDns;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(overrideDns: value),
      ConfigSlice.overrideDns,
    );
  }
}

@riverpod
class OverrideTestUrl extends _$OverrideTestUrl with AutoDisposeNotifierMixin {
  @override
  bool build() {
    return globalState.config.overrideTestUrl;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(overrideTestUrl: value),
      ConfigSlice.overrideTestUrl,
    );
  }
}

@riverpod
class OverrideNtp extends _$OverrideNtp with AutoDisposeNotifierMixin {
  @override
  bool build() {
    return globalState.config.overrideNtp;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(overrideNtp: value),
      ConfigSlice.overrideNtp,
    );
  }
}

@riverpod
class OverrideSniffer extends _$OverrideSniffer with AutoDisposeNotifierMixin {
  @override
  bool build() {
    return globalState.config.overrideSniffer;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(overrideSniffer: value),
      ConfigSlice.overrideSniffer,
    );
  }
}

@riverpod
class OverrideTunnel extends _$OverrideTunnel with AutoDisposeNotifierMixin {
  @override
  bool build() {
    return globalState.config.overrideTunnel;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(overrideTunnel: value),
      ConfigSlice.overrideTunnel,
    );
  }
}

@riverpod
class OverrideExperimental extends _$OverrideExperimental
    with AutoDisposeNotifierMixin {
  @override
  bool build() {
    return globalState.config.overrideExperimental;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(overrideExperimental: value),
      ConfigSlice.overrideExperimental,
    );
  }
}

@riverpod
class HotKeyActions extends _$HotKeyActions with AutoDisposeNotifierMixin {
  @override
  List<HotKeyAction> build() {
    return globalState.config.hotKeyActions;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(hotKeyActions: value),
      ConfigSlice.hotKeyActions,
    );
  }
}

@riverpod
class ProxiesStyleSetting extends _$ProxiesStyleSetting
    with AutoDisposeNotifierMixin {
  @override
  ProxiesStyle build() {
    return globalState.config.proxiesStyle;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(proxiesStyle: value),
      ConfigSlice.proxiesStyle,
    );
  }

  void updateState(ProxiesStyle Function(ProxiesStyle state) builder) {
    state = builder(state);
  }
}

@riverpod
class ScriptState extends _$ScriptState with AutoDisposeNotifierMixin {
  @override
  ScriptProps build() {
    return globalState.config.scriptProps;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(scriptProps: value),
      ConfigSlice.scriptProps,
    );
  }

  void setScript(Script script) {
    final list = List<Script>.from(state.scripts);
    final index = list.indexWhere((item) => item.id == script.id);
    if (index != -1) {
      list[index] = script;
    } else {
      list.add(script);
    }
    state = state.copyWith(scripts: list);
    if (script.content.isNotEmpty) {
      unawaited(
        script.mirrorContent(script.content).then((mirrored) {
          final current = state.scripts
              .where((item) => item.id == script.id)
              .firstOrNull;
          if (current == null || current.content != script.content) return;
          if (current.digest == mirrored.digest &&
              current.compatible == mirrored.compatible &&
              current.volatile == mirrored.volatile) {
            return;
          }
          setScriptQuiet(
            current.copyWith(
              digest: mirrored.digest,
              compatible: mirrored.compatible,
              volatile: mirrored.volatile,
            ),
          );
        }),
      );
    } else {
      // 从上游继承的外置脚本：把磁盘上的源码写回内存，避免编辑器/求值读空。
      unawaited(
        script.readContent().then((content) {
          if (content.isEmpty) return;
          final current = state.scripts
              .where((item) => item.id == script.id)
              .firstOrNull;
          if (current == null || current.content == content) return;
          setScriptQuiet(current.copyWith(content: content));
        }),
      );
    }
  }

  /// 仅更新内存中的脚本内容，不再回写外置文件（读取外置文件后回填用）。
  void setScriptQuiet(Script script) {
    final list = List<Script>.from(state.scripts);
    final index = list.indexWhere((item) => item.id == script.id);
    if (index == -1) return;
    list[index] = script;
    state = state.copyWith(scripts: list);
  }

  void setId(String id) {
    state = state.copyWith(currentId: state.currentId != id ? id : null);
  }

  void del(String id) {
    final list = List<Script>.from(state.scripts);
    final index = list.indexWhere((item) => item.label == id);
    Script? removed;
    if (index != -1) {
      removed = list.removeAt(index);
    }
    final nextId = removed?.id == state.currentId ? null : state.currentId;
    state = state.copyWith(scripts: list, currentId: nextId);
    if (removed != null) {
      unawaited(removed.deleteContent());
    }
  }

  void addAddedRule(String value) {
    state = state.copyWith(addedRules: [value, ...state.addedRules]);
  }

  void updateAddedRule(String oldValue, String newValue) {
    state = state.copyWith(
      addedRules: [
        for (final rule in state.addedRules)
          rule == oldValue ? newValue : rule,
      ],
    );
  }

  void deleteAddedRules(Set<String> values) {
    state = state.copyWith(
      addedRules: state.addedRules
          .where((rule) => !values.contains(rule))
          .toList(),
    );
  }

  bool isExits(String label) {
    return state.scripts.indexWhere((item) => item.label == label) != -1;
  }

  String getAvailableLabel(String baseLabel) {
    if (!isExits(baseLabel)) {
      return baseLabel;
    }
    var i = 1;
    while (isExits('$baseLabel$i')) {
      i++;
    }
    return '$baseLabel$i';
  }

  Future<void> syncScript(String id) async {
    final script = state.scripts.firstWhere((item) => item.id == id);
    final url = script.url;
    if (url == null || url.isEmpty) return;
    final res = await request.getTextResponseForUrl(url);
    final oldContent = await script.readContent();
    if (oldContent != res.data) {
      JavaScriptRuntimeManager.invalidateCachedOptions(oldContent);
    }
    final updated = await script.mirrorContent(res.data);
    setScript(updated);
  }
}

/// 桌面按进程分流（§22 轻量档）：模式 + exe 路径名单。
@riverpod
class ProcessAccessState extends _$ProcessAccessState
    with AutoDisposeNotifierMixin {
  @override
  ProcessAccessProps build() {
    return globalState.config.processAccess;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(processAccess: value),
      ConfigSlice.processAccess,
    );
  }

  void updateState(ProcessAccessProps Function(ProcessAccessProps state) builder) {
    state = builder(state);
  }
}

@riverpod
class PatchClashConfig extends _$PatchClashConfig
    with AutoDisposeNotifierMixin {
  @override
  ClashConfig build() {
    return globalState.config.patchClashConfig;
  }

  void updateState(ClashConfig? Function(ClashConfig state) builder) {
    final newState = builder(state);
    if (newState == null) {
      return;
    }
    state = newState;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(patchClashConfig: value),
      ConfigSlice.patchClashConfig,
    );
  }
}

@riverpod
class NodeExcludeFilter extends _$NodeExcludeFilter
    with AutoDisposeNotifierMixin {
  @override
  String build() {
    return globalState.config.nodeExcludeFilter;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(nodeExcludeFilter: value),
      ConfigSlice.nodeExcludeFilter,
    );
  }

  void updateState(String Function(String state) builder) {
    state = builder(state);
  }
}

@riverpod
class HealthCheckTimeout extends _$HealthCheckTimeout
    with AutoDisposeNotifierMixin {
  @override
  int build() {
    return globalState.config.healthCheckTimeout;
  }

  @override
  onUpdate(value) {
    globalState.updateConfig(
      globalState.config.copyWith(healthCheckTimeout: value),
      ConfigSlice.healthCheckTimeout,
    );
  }

  void updateState(int Function(int state) builder) {
    state = builder(state);
  }
}

