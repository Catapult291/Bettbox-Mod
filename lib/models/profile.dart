// ignore_for_file: invalid_annotation_target
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bett_box/clash/core.dart';
import 'package:bett_box/common/common.dart';
import 'package:bett_box/enum/enum.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'clash_config.dart';

part 'generated/profile.freezed.dart';
part 'generated/profile.g.dart';

typedef SelectedMap = Map<String, String>;

@freezed
abstract class SubscriptionInfo with _$SubscriptionInfo {
  const factory SubscriptionInfo({
    @Default(0) int upload,
    @Default(0) int download,
    @Default(0) int total,
    @Default(0) int expire,
  }) = _SubscriptionInfo;

  factory SubscriptionInfo.fromJson(Map<String, Object?> json) =>
      _$SubscriptionInfoFromJson(json);

  factory SubscriptionInfo.formHString(String? info) {
    if (info == null) return const SubscriptionInfo();
    final list = info.split(';');
    Map<String, int?> map = {};
    for (final i in list) {
      final keyValue = i.trim().split('=');
      map[keyValue[0]] = int.tryParse(keyValue[1]);
    }
    return SubscriptionInfo(
      upload: map['upload'] ?? 0,
      download: map['download'] ?? 0,
      total: map['total'] ?? 0,
      expire: map['expire'] ?? 0,
    );
  }
}

extension SubscriptionInfoExtension on SubscriptionInfo {
  String? get expireDesc {
    if (expire > 0) {
      final expireDate =
          DateTime.fromMillisecondsSinceEpoch(expire * 1000).show;
      final isExpired =
          expire * 1000 < DateTime.now().millisecondsSinceEpoch;
      return isExpired
          ? '${appLocalizations.expired} · $expireDate'
          : expireDate;
    }
    return total > 0 ? appLocalizations.infiniteTime : null;
  }
}

@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    required String id,
    String? label,
    String? currentGroupName,
    @Default('') String url,
    DateTime? lastUpdateDate,
    required Duration autoUpdateDuration,
    SubscriptionInfo? subscriptionInfo,
    @Default(true) bool autoUpdate,
    @JsonKey(name: 'follow-update') @Default(true) bool followUpdate,
    @JsonKey(name: 'proxy-update') @Default(true) bool proxyUpdate,
    @Default({}) SelectedMap selectedMap,
    @Default({}) Set<String> unfoldSet,
    @Default(OverrideData()) OverrideData overrideData,
    @JsonKey(includeToJson: false, includeFromJson: false)
    @Default(false)
    bool isUpdating,
    @Default(true) bool useScriptOverride,
    String? ageSecretKey,
    @JsonKey(name: 'group-switches') @Default({}) Map<String, bool> groupSwitches,
  }) = _Profile;

  factory Profile.fromJson(Map<String, Object?> json) =>
      _$ProfileFromJson(json);

  factory Profile.normal({String? label, String url = '', String? ageSecretKey}) {
    return Profile(
      label: label,
      url: url,
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      autoUpdateDuration: defaultUpdateDuration,
      ageSecretKey: ageSecretKey,
    );
  }
}

@freezed
abstract class OverrideData with _$OverrideData {
  const factory OverrideData({
    @Default(false) bool enable,
    @Default(OverrideRule()) OverrideRule rule,
  }) = _OverrideData;

  factory OverrideData.fromJson(Map<String, Object?> json) =>
      _$OverrideDataFromJson(json);
}

extension OverrideDataExt on OverrideData {
  List<String> get runningRule {
    if (!enable) {
      return [];
    }
    return rule.rules.map((item) => item.value).toList();
  }
}

@freezed
abstract class OverrideRule with _$OverrideRule {
  const factory OverrideRule({
    @Default(OverrideRuleType.override) OverrideRuleType type,
    @Default([]) List<Rule> overrideRules,
    @Default([]) List<Rule> addedRules,
  }) = _OverrideRule;

  factory OverrideRule.fromJson(Map<String, Object?> json) =>
      _$OverrideRuleFromJson(json);
}

extension OverrideRuleExt on OverrideRule {
  List<Rule> get rules => switch (type == OverrideRuleType.override) {
    true => overrideRules,
    false => addedRules,
  };

  OverrideRule updateRules(List<Rule> Function(List<Rule> rules) builder) {
    if (type == OverrideRuleType.added) {
      return copyWith(addedRules: builder(addedRules));
    }
    return copyWith(overrideRules: builder(overrideRules));
  }
}

extension ProfilesExt on List<Profile> {
  Profile? getProfile(String? profileId) {
    final index = indexWhere((profile) => profile.id == profileId);
    return index == -1 ? null : this[index];
  }
}

/// 「全部同步」要更新的配置：跳过本地文件与关闭「跟随更新」的配置。
/// 关闭该开关的配置只能在它自己的编辑页用右上角的更新按钮手动更新。
List<Profile> getSyncAllTargets(Iterable<Profile> profiles) {
  return profiles
      .where(
        (profile) => profile.type == ProfileType.url && profile.followUpdate,
      )
      .toList();
}

extension ProfileExtension on Profile {
  ProfileType get type =>
      url.isEmpty == true ? ProfileType.file : ProfileType.url;

  bool get realAutoUpdate => url.isEmpty == true ? false : autoUpdate;

  Future<void> checkAndUpdate() async {
    final isExists = await check();
    if (!isExists) {
      if (url.isNotEmpty) {
        await update();
      }
    }
  }

  Future<bool> check() async {
    final profilePath = await appPath.getProfilePath(id);
    return await File(profilePath).exists();
  }

  Future<File> getFile() async {
    final path = await appPath.getProfilePath(id);
    final file = File(path);
    final isExists = await file.exists();
    if (!isExists) {
      await file.create(recursive: true);
    }
    return file;
  }

  Future<int> get profileLastModified async {
    final file = await getFile();
    return (await file.stat()).modified.microsecondsSinceEpoch;
  }

  /// 内容与落盘一致时跳过写盘：订阅自动更新轮询到未变更的配置时，
  /// 不再刷新 mtime，避免无意义的写盘与后续重载。
  Future<bool> _hasContent(File file, String content) async {
    try {
      return await file.readAsString() == content;
    } catch (_) {
      return false;
    }
  }

  /// 名称来源优先级：用户填写的名称 → `profile-title` 响应头 → `content-disposition`
  /// 文件名 → URL 末段路径 → 配置 id。用户不填名称导入订阅时由此自动取名。
  Future<Profile> update({bool validate = true}) async {
    final response = await request.getFileResponseForUrl(
      url,
      proxy: proxyUpdate,
    );
    final headers = response.headers;
    final name = utils.getProfileName(
      profileTitle: headers['profile-title']?.firstOrNull,
      disposition: headers['content-disposition']?.firstOrNull,
      url: url,
    );
    final currentLabel = label?.trim() ?? '';
    return await copyWith(
      label: currentLabel.isEmpty ? (name ?? id) : currentLabel,
      subscriptionInfo: SubscriptionInfo.formHString(
        headers['subscription-userinfo']?.firstOrNull,
      ),
    ).saveFile(response.data, validate: validate);
  }

  Future<Profile> saveFile(Uint8List bytes, {bool validate = true}) async {
    String content = utf8.decode(bytes);
    final key = ageSecretKey;
    if (key != null && key.isNotEmpty) {
      try {
        final decrypted = await clashCore.decryptAgeConfig(content, key);
        if (decrypted.isNotEmpty) {
          content = decrypted;
        }
      } catch (_) {}
    }
    if (validate) {
      final message =
          await clashCore.validateConfig(content, ageSecretKey: ageSecretKey);
      if (message.isNotEmpty) {
        final patched = utils.patchValidateConfig(content);
        if (patched != content) {
          final patchedMessage =
              await clashCore.validateConfig(patched, ageSecretKey: ageSecretKey);
          if (patchedMessage.isEmpty) {
            content = patched;
          } else {
            throw message;
          }
        } else {
          throw message;
        }
      }
    }
    final file = await getFile();
    if (!await _hasContent(file, content)) {
      await file.writeAsString(content);
    }
    return copyWith(lastUpdateDate: DateTime.now());
  }

  Future<Profile> saveFileWithString(String value) async {
    String content = value;
    final key = ageSecretKey;
    if (key != null && key.isNotEmpty) {
      try {
        final decrypted = await clashCore.decryptAgeConfig(content, key);
        if (decrypted.isNotEmpty) {
          content = decrypted;
        }
      } catch (_) {}
    }
    final message =
        await clashCore.validateConfig(content, ageSecretKey: ageSecretKey);
    if (message.isNotEmpty) {
      final patched = utils.patchValidateConfig(content);
      if (patched != content) {
        final patchedMessage =
            await clashCore.validateConfig(patched, ageSecretKey: ageSecretKey);
        if (patchedMessage.isEmpty) {
          content = patched;
        } else {
          throw message;
        }
      } else {
        throw message;
      }
    }
    final file = await getFile();
    if (!await _hasContent(file, content)) {
      await file.writeAsString(content);
    }
    return copyWith(lastUpdateDate: DateTime.now());
  }
}
