import 'package:archive/archive_io.dart';
import 'package:bett_box/models/models.dart';

/// 同一订阅源的归一化标识：http(s) URL 去 fragment；本地文件配置没有源。
String? _subscriptionSource(Profile profile) {
  final uri = Uri.tryParse(profile.url.trim());
  if (uri == null ||
      !(uri.isScheme('https') || uri.isScheme('http')) ||
      uri.host.isEmpty) {
    return null;
  }
  return uri.removeFragment().toString();
}

/// 兼容恢复的 id 映射：备份里的订阅按「精确 id 优先，其次同源本地条目」落到
/// 本地 id 上，避免同一订阅恢复后出现重复条目；同源多条备份只吞第一条，
/// 其余保留原 id 共存（见 d6296529）。
class ProfileRecovery {
  final List<Profile> profiles;
  final Map<String, String> _targetIds;
  final Map<String, List<String>> _sourceIds;

  ProfileRecovery._(this.profiles, this._targetIds, this._sourceIds);

  factory ProfileRecovery.compatible(
    List<Profile> incoming,
    List<Profile> local,
  ) {
    final localById = {for (final profile in local) profile.id: profile};
    final localBySource = <String, List<Profile>>{};
    final reservedIds = incoming.map((profile) => profile.id).toSet();
    for (final profile in local) {
      final source = _subscriptionSource(profile);
      if (source != null && !reservedIds.contains(profile.id)) {
        localBySource.putIfAbsent(source, () => []).add(profile);
      }
    }

    final targetIds = <String, String>{};
    final sourceIds = <String, List<String>>{};
    final restored = <String, Profile>{};
    for (final profile in incoming) {
      final candidates = localById.containsKey(profile.id)
          ? null
          : localBySource[_subscriptionSource(profile)];
      final match = candidates == null || candidates.isEmpty
          ? null
          : candidates.removeAt(0);
      final targetId = match?.id ?? profile.id;
      targetIds[profile.id] = targetId;
      sourceIds[targetId] = [profile.id];
      restored[targetId] = match == null
          ? profile
          : profile.copyWith(id: targetId, label: match.label);
    }

    return ProfileRecovery._(restored.values.toList(), targetIds, sourceIds);
  }

  String? targetId(String? sourceId) => _targetIds[sourceId] ?? sourceId;

  Iterable<String> sourceIds(String targetId) =>
      _sourceIds[targetId] ?? [targetId];

  /// 归档里的 provider 缓存按映射改名；不属于本次恢复的源返回 null（跳过）。
  ArchiveFile? providerFile(ArchiveFile file, String normalizedName) {
    final parts = normalizedName.split('/');
    if (parts.length < 4 || parts[0] != 'profiles' || parts[1] != 'providers') {
      return file;
    }
    final sourceId = parts[2];
    final target = targetId(sourceId);
    if (target == null || sourceIds(target).first != sourceId) return null;
    if (target == sourceId) return file;
    parts[2] = target;
    return ArchiveFile.bytes(parts.join('/'), file.content);
  }

  /// 归档里的 `profiles/<id>.yaml` 按映射改名；id 未变时返回原文件。
  ArchiveFile profileFile(ArchiveFile file, String normalizedName) {
    final parts = normalizedName.split('/');
    if (parts.length != 2 || parts[0] != 'profiles') return file;
    final dot = parts[1].lastIndexOf('.');
    if (dot <= 0) return file;
    final ext = parts[1].substring(dot);
    if (ext != '.yaml' && ext != '.yml') return file;
    final sourceId = parts[1].substring(0, dot);
    final target = targetId(sourceId);
    if (target == null || target == sourceId) return file;
    return ArchiveFile.bytes('profiles/$target$ext', file.content);
  }
}
