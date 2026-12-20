import 'dart:convert';

import 'package:bett_box/common/common.dart';
import 'package:bett_box/enum/enum.dart';
import 'package:bett_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const current = AccessControl(
    enable: false,
    acceptList: ['com.existing.app'],
    manualList: ['com.existing.app'],
  );

  test('导出 JSON 原样恢复访问控制配置', () {
    final exported = const AccessControl(
      enable: true,
      acceptList: ['com.a.b', 'com.c.d'],
      manualList: ['com.e.f'],
      sort: AccessSortType.none,
      isFilterSystemApp: true,
    );
    final parsed = parseAccessControlImportText(json.encode(exported.toJson()));
    expect(parsed.config, exported);
    expect(applyAccessControlImport(current, parsed), exported);
  });

  test('纯包名列表合并进现有名单并启用访问控制', () {
    final parsed = parseAccessControlImportText(
      'com.a.b\ncom.c.d, com.a.b  "com.e.f"',
    );
    expect(parsed.config, isNull);
    expect(parsed.packages, ['com.a.b', 'com.c.d', 'com.e.f']);

    final merged = applyAccessControlImport(current, parsed)!;
    expect(merged.enable, isTrue);
    expect(merged.acceptList, ['com.existing.app', 'com.a.b', 'com.c.d', 'com.e.f']);
    expect(merged.manualList, ['com.existing.app', 'com.a.b', 'com.c.d', 'com.e.f']);
  });

  test('被截断的导出 JSON 退回按包名提取；无有效内容返回空', () {
    final truncated = parseAccessControlImportText(
      '{"enable":true,"mode":"acceptSelected","acceptList":["com.a.b","com.c.d',
    );
    expect(truncated.config, isNull);
    expect(truncated.packages, ['com.a.b', 'com.c.d']);

    final empty = parseAccessControlImportText('hello world');
    expect(empty.isEmpty, isTrue);
    expect(applyAccessControlImport(current, empty), isNull);
  });
}
