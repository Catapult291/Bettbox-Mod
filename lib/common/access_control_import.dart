import 'dart:convert';

import 'package:bett_box/models/models.dart';

const _packageNamePattern = r'^[a-zA-Z0-9_]+(\.[a-zA-Z0-9_]+)+$';
final _packageNameRegex = RegExp(_packageNamePattern);
final _packageSplitRegex = RegExp(r'[\n,\s]+');
final _wrappingCharsRegex = RegExp(r'''["\[\]{}()<>:]''');

const _accessControlJsonKeys = <String>{
  'enable',
  'mode',
  'acceptList',
  'manualList',
  'sort',
  'isFilterSystemApp',
  'isFilterNonInternetApp',
};

/// 「剪贴板导入」解析结果：要么是完整导出配置，要么是包名列表。
class AccessControlImport {
  final AccessControl? config;
  final List<String> packages;

  const AccessControlImport({this.config, this.packages = const []});

  bool get isEmpty => config == null && packages.isEmpty;
}

/// 解析剪贴板/手动粘贴的文本：优先识别「导出剪贴板」的配置 JSON，
/// 否则按分隔符拆出合法包名（兼容只粘贴包名列表的场景）。
AccessControlImport parseAccessControlImportText(String text) {
  final trimmed = text.replaceFirst('\uFEFF', '').trim();
  if (trimmed.isEmpty) return const AccessControlImport();

  final config = _tryParseAccessControlConfig(trimmed);
  if (config != null) {
    return AccessControlImport(config: config);
  }

  // 输入法剪贴板可能截断长文本（如只保留 JSON 前半段），或用户复制的是
  // 带引号/括号的列表；统一下去掉包裹符号再按分隔符提取包名。
  final packages = trimmed
      .replaceAll(_wrappingCharsRegex, ' ')
      .split(_packageSplitRegex)
      .map((e) => e.trim())
      .where((e) => _packageNameRegex.hasMatch(e))
      .toSet()
      .toList();
  return AccessControlImport(packages: packages);
}

AccessControl? _tryParseAccessControlConfig(String text) {
  if (!text.startsWith('{')) return null;
  try {
    final decoded = json.decode(text);
    if (decoded is! Map) return null;
    final map = Map<String, Object?>.from(decoded);
    if (!map.keys.any(_accessControlJsonKeys.contains)) return null;
    return AccessControl.fromJson(map);
  } catch (_) {
    return null;
  }
}

/// 把解析结果合并到当前访问控制设置；没有可导入内容时返回 null。
AccessControl? applyAccessControlImport(
  AccessControl current,
  AccessControlImport imported,
) {
  final config = imported.config;
  if (config != null) {
    return config;
  }
  if (imported.packages.isEmpty) return null;
  final merge = <String>{...current.acceptList, ...imported.packages}.toList();
  final manual = <String>{...current.manualList, ...imported.packages}.toList();
  return current.copyWith(
    enable: true,
    acceptList: merge,
    manualList: manual,
  );
}
