import 'dart:convert';

import 'package:bett_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// 上游 30bd4342 的思想：配置部分损坏时不整体丢弃，
/// 逐段试出合法子集并以此恢复。
Map<String, Object?> _validJson() {
  final config = Config(
    themeProps: defaultThemeProps,
    patchClashConfig: defaultClashConfig,
  );
  return jsonDecode(jsonEncode(config.toJson())) as Map<String, Object?>;
}

void main() {
  test('非法段被丢弃，好段保留：整体不抛', () {
    final json = _validJson();
    json['themeProps'] = 'broken';
    json['currentProfileId'] = 'keep-me';

    final config = Config.compatibleFromJson(json);

    expect(config.currentProfileId, 'keep-me');
    expect(config.themeProps, defaultThemeProps);
  });

  test('profiles 列表里坏条目被剔除，好条目保留', () async {
    final json = _validJson();
    final good = {
      'id': 'good',
      'url': 'https://example.com/sub',
      'autoUpdateDuration': 3600000000,
    };
    json['profiles'] = [
      good,
      {'id': 42, 'autoUpdateDuration': 'not-a-duration'},
    ];

    final config = Config.compatibleFromJson(json);

    expect(config.profiles.map((p) => p.id), ['good']);
  });

  test('全量损坏时不抛，回到默认', () {
    final config = Config.compatibleFromJson({'themeProps': 'broken'});

    expect(config.themeProps, defaultThemeProps);
  });
}
