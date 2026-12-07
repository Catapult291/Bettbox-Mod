import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bett_box/common/common.dart';
import 'package:bett_box/models/models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory home;

  setUpAll(() async {
    home = await Directory.systemTemp.createTemp('bettbox_profiles_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => home.path,
        );
  });

  tearDownAll(() => home.delete(recursive: true));

  test('内容未变更时跳过写盘：mtime 不变；变更时正常写入', () async {
    // AppPath 单例构造时会调 getDownloadsDirectory，该调用在桌面测试桩下
    // 直接抛 UnsupportedError（path_provider 仅 macOS 实现）。用 zone 吃掉
    // 这个已知桩错误；dataDir/tempDir 走 mock channel 正常完成。
    await runZonedGuarded(
      () async {
        final file = File(await appPath.getProfilePath('p'));
        final first = utf8.encode('proxies: []\n');
        final second = utf8.encode('proxies: []\nrules: []\n');

        await const Profile(
          id: 'p',
          autoUpdateDuration: Duration(hours: 1),
        ).saveFile(first, validate: false);
        final stamp = DateTime(2020);
        await file.setLastModified(stamp);

        await const Profile(
          id: 'p',
          autoUpdateDuration: Duration(hours: 1),
        ).saveFile(first, validate: false);
        expect(await file.lastModified(), stamp);

        await const Profile(
          id: 'p',
          autoUpdateDuration: Duration(hours: 1),
        ).saveFile(second, validate: false);
        expect(await file.lastModified(), isNot(stamp));
        expect(await file.readAsString(), 'proxies: []\nrules: []\n');
      },
      (Object e, StackTrace s) {
        if (e is! UnsupportedError) {
          throw e;
        }
      },
    );
  });
}
