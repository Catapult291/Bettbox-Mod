import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:bett_box/clash/message.dart';
import 'package:bett_box/common/common.dart';
import 'package:bett_box/enum/enum.dart';
import 'package:bett_box/models/models.dart';

mixin ClashInterface {
  Future<bool> init(InitParams params);

  Future<bool> preload();

  Future<bool> shutdown();

  Future<bool> get isInit;

  Future<bool> forceGc({bool forceFreeOSMemory = false});

  FutureOr<String> validateConfig(String data, {String? ageSecretKey});

  FutureOr<String> decryptAgeConfig(String data, String ageSecretKey);

  FutureOr<Result> getConfig(String path, {String? ageSecretKey});

  Future<Map<String, String>> generateAgeKeyPair();

  Future<Result<String>> convertAgeSecretKeyToPublicKey(String secretKey);

  Future<String> asyncTestDelay(String url, String proxyName);

  /// 批量延迟测速：一次 action 带多个 `{proxy-name, test-url}`。
  ///
  /// 内核按 [delayTestBatchConcurrency] 并发跑整批，单次请求的墙钟时间
  /// 仍约为一个节点的超时；超时或内核未连上时回一批 -1，避免界面停在测速动画上。
  Future<String> asyncTestDelayBatch(List<Map<String, String>> targets);

  FutureOr<String> updateConfig(UpdateParams updateParams);

  FutureOr<String> setupConfig(
    SetupParams setupParams, {
    Duration timeout = const Duration(seconds: 60),
  });

  FutureOr<Map> getProxies();

  FutureOr<String> changeProxy(ChangeProxyParams changeProxyParams);

  Future<bool> startListener({
    Duration timeout = const Duration(seconds: 30),
  });

  Future<bool> stopListener();

  FutureOr<String> getExternalProviders();

  FutureOr<String>? getExternalProvider(String externalProviderName);

  Future<String> updateGeoData(UpdateGeoDataParams params);

  Future<String> sideLoadExternalProvider({
    required String providerName,
    required String data,
  });

  Future<String> updateExternalProvider(String providerName);

  FutureOr<String> parseExternalProviderContent(String providerName);

  FutureOr<String> getTraffic();

  FutureOr<String> getTotalTraffic();

  FutureOr<String> getCountryCode(String ip);

  FutureOr<String> getMemory();

  FutureOr<void> resetTraffic();

  FutureOr<void> startLog();

  FutureOr<void> stopLog();

  Future<bool> crash();

  FutureOr<String> getConnections();

  FutureOr<String> getConnectionsCount();

  FutureOr<bool> closeConnection(String id);

  FutureOr<bool> closeConnections();

  FutureOr<bool> resetConnections();

  Future<bool> setState(CoreState state);

  FutureOr<bool> flushFakeIP();

  FutureOr<bool> flushDnsCache();

  Future<String> getMode();
}

mixin AndroidClashInterface {
  Future<bool> updateDns(String value);

  Future<AndroidVpnOptions?> getAndroidVpnOptions();

  Future<String> getCurrentProfileName();

  Future<DateTime?> getRunTime();
}

/// 内核连接断开时等待中的请求按此异常完成，调用方按统一 fallback 返回。
class CoreDisconnectedException implements Exception {
  const CoreDisconnectedException();
}

abstract class ClashHandlerInterface with ClashInterface {
  Map<String, Completer> callbackCompleterMap = {};
  final Map<String, Object> _requestChannels = {};

  Future<void> handleResult(ActionResult result) async {
    final completer = callbackCompleterMap.remove(result.id);
    _requestChannels.remove(result.id);
    try {
      switch (result.method) {
        case ActionMethod.message:
          clashMessage.controller.add(result.data);
          completer?.complete(true);
          return;
        case ActionMethod.getConfig:
        case ActionMethod.convertAgeSecretKeyToPublicKey:
          completer?.complete(result.toResult);
          return;
        case ActionMethod.generateAgeKeyPair:
          completer?.complete(result.data);
          return;
        default:
          completer?.complete(result.data);
          return;
      }
    } catch (e) {
      commonPrint.log('${result.id} error $e');
    }
  }

  /// 把一条消息交给传输层，返回是否真的送出去了。
  ///
  /// 内核没连上（或连接已断）时返回 false：调用方 [invoke] 会立刻按"无应答"
  /// 返回默认值，而不是空等满 [invoke] 的超时（30 秒 / 60 秒）——内核卡死或
  /// 刚被重启时，那几十秒的空等会一直占着生命周期锁，让总开关看起来"点不动"。
  Future<bool> sendMessage(String message);

  /// 当前传输通道标识（socket 版返回 socket，isolate 版返回 null 不参与）。
  ///
  /// [invoke] 发送成功后按它登记请求归属；通道断开时 [abortRequests] 按标识
  /// 批量完成等待者。签名保持 `Future<bool> sendMessage`，不断上游式改法。
  Object? get currentChannel => null;

  /// 通道断开时批量完成归属该通道的等待请求：按统一 fallback 立刻返回，
  /// 不再空等满各自的超时。
  void abortRequests(Object channel) {
    final ids = _requestChannels.entries
        .where((entry) => identical(entry.value, channel))
        .map((entry) => entry.key)
        .toList();
    for (final id in ids) {
      _requestChannels.remove(id);
      final completer = callbackCompleterMap.remove(id);
      if (completer != null && !completer.isCompleted) {
        completer.completeError(const CoreDisconnectedException());
      }
    }
  }

  FutureOr<void> reStart();

  FutureOr<bool> destroy();

  Future<T> invoke<T>({
    required ActionMethod method,
    dynamic data,
    Duration? timeout,
    FutureOr<T> Function()? onTimeout,
    T? defaultValue,
  }) async {
    final id = '${method.name}#${utils.id}';

    final completer = Completer<T>();
    callbackCompleterMap[id] = completer;

    dynamic mDefaultValue = defaultValue;
    if (mDefaultValue == null) {
      if (T == String) {
        mDefaultValue = '';
      } else if (T == bool) {
        mDefaultValue = false;
      } else if (T == Map) {
        mDefaultValue = {};
      }
    }

    final FutureOr<T> Function() fallback = onTimeout ?? () => mDefaultValue;

    final sent = await sendMessage(
      json.encode(Action(id: id, method: method, data: data)),
    );
    if (!sent) {
      callbackCompleterMap.remove(id);
      return mDefaultValue as T;
    }
    final channel = currentChannel;
    if (channel != null && !completer.isCompleted) {
      _requestChannels[id] = channel;
    }

    try {
      return await completer.safeFuture(
        timeout: timeout,
        onLast: () {
          callbackCompleterMap.remove(id);
          _requestChannels.remove(id);
        },
        onTimeout: fallback,
        functionName: id,
      );
    } on CoreDisconnectedException {
      return fallback();
    }
  }

  @override
  Future<bool> init(InitParams params) {
    return invoke<bool>(
      method: ActionMethod.initClash,
      data: json.encode(params),
    );
  }

  @override
  Future<bool> setState(CoreState state) {
    return invoke<bool>(
      method: ActionMethod.setState,
      data: json.encode(state),
    );
  }

  @override
  shutdown() async {
    return await invoke<bool>(
      method: ActionMethod.shutdown,
      timeout: Duration(seconds: 1),
    );
  }

  @override
  Future<bool> get isInit {
    return invoke<bool>(method: ActionMethod.getIsInit);
  }

  @override
  Future<bool> forceGc({bool forceFreeOSMemory = false}) {
    return invoke<bool>(
      method: ActionMethod.forceGc,
      data: forceFreeOSMemory ? 'true' : 'false',
    );
  }

  @override
  FutureOr<String> validateConfig(String data, {String? ageSecretKey}) {
    final params = {
      'data': data,
      'age-secret-key': ageSecretKey ?? '',
    };
    return invoke<String>(
      method: ActionMethod.validateConfig,
      data: json.encode(params),
    );
  }

  @override
  FutureOr<String> decryptAgeConfig(String data, String ageSecretKey) {
    final params = {
      'data': data,
      'age-secret-key': ageSecretKey,
    };
    return invoke<String>(
      method: ActionMethod.decryptAgeConfig,
      data: json.encode(params),
    );
  }

  @override
  Future<String> updateConfig(UpdateParams updateParams) async {
    return await invoke<String>(
      method: ActionMethod.updateConfig,
      data: json.encode(updateParams),
      timeout: const Duration(seconds: 60),
    );
  }

  @override
  Future<Result> getConfig(String path, {String? ageSecretKey}) async {
    final params = {
      'path': path,
      'age-secret-key': ageSecretKey ?? '',
    };
    final res = await invoke<Result>(
      method: ActionMethod.getConfig,
      data: json.encode(params),
      timeout: const Duration(seconds: 60),
      defaultValue: Result.success({}),
    );
    return res;
  }

  @override
  Future<String> setupConfig(
    SetupParams setupParams, {
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final data = await Isolate.run(() => json.encode(setupParams));
    return await invoke<String>(
      method: ActionMethod.setupConfig,
      data: data,
      timeout: timeout,
    );
  }

  @override
  Future<bool> crash() {
    return invoke<bool>(method: ActionMethod.crash);
  }

  @override
  Future<Map> getProxies() {
    return invoke<Map>(
      method: ActionMethod.getProxies,
      timeout: Duration(seconds: 5),
    );
  }

  @override
  FutureOr<String> changeProxy(ChangeProxyParams changeProxyParams) {
    return invoke<String>(
      method: ActionMethod.changeProxy,
      data: json.encode(changeProxyParams),
    );
  }

  @override
  FutureOr<String> getExternalProviders() {
    return invoke<String>(method: ActionMethod.getExternalProviders);
  }

  @override
  FutureOr<String> getExternalProvider(String externalProviderName) {
    return invoke<String>(
      method: ActionMethod.getExternalProvider,
      data: externalProviderName,
    );
  }

  @override
  Future<String> updateGeoData(UpdateGeoDataParams params) {
    return invoke<String>(
      method: ActionMethod.updateGeoData,
      data: json.encode(params),
      timeout: Duration(minutes: 1),
    );
  }

  @override
  Future<String> sideLoadExternalProvider({
    required String providerName,
    required String data,
  }) {
    return invoke<String>(
      method: ActionMethod.sideLoadExternalProvider,
      data: json.encode({'providerName': providerName, 'data': data}),
    );
  }

  @override
  Future<String> updateExternalProvider(String providerName) {
    return invoke<String>(
      method: ActionMethod.updateExternalProvider,
      data: providerName,
      timeout: Duration(minutes: 1),
    );
  }

  @override
  Future<String> parseExternalProviderContent(String providerName) {
    return invoke<String>(
      method: ActionMethod.parseExternalProviderContent,
      data: providerName,
    );
  }

  @override
  FutureOr<String> getConnections() {
    return invoke<String>(method: ActionMethod.getConnections);
  }

  @override
  FutureOr<String> getConnectionsCount() {
    return invoke<String>(
      method: ActionMethod.getConnectionsCount,
      timeout: const Duration(seconds: 5),
    );
  }

  @override
  Future<bool> closeConnections() {
    return invoke<bool>(method: ActionMethod.closeConnections);
  }

  @override
  Future<bool> resetConnections() {
    return invoke<bool>(method: ActionMethod.resetConnections);
  }

  @override
  Future<bool> closeConnection(String id) {
    return invoke<bool>(method: ActionMethod.closeConnection, data: id);
  }

  @override
  FutureOr<String> getTotalTraffic() {
    return invoke<String>(method: ActionMethod.getTotalTraffic);
  }

  @override
  FutureOr<String> getTraffic() {
    return invoke<String>(method: ActionMethod.getTraffic);
  }

  @override
  resetTraffic() {
    invoke(method: ActionMethod.resetTraffic);
  }

  @override
  startLog() {
    invoke(method: ActionMethod.startLog);
  }

  @override
  stopLog() {
    invoke<bool>(method: ActionMethod.stopLog);
  }

  @override
  Future<bool> startListener({
    Duration timeout = const Duration(seconds: 30),
  }) {
    return invoke<bool>(method: ActionMethod.startListener, timeout: timeout);
  }

  @override
  stopListener() {
    return invoke<bool>(method: ActionMethod.stopListener);
  }

  @override
  Future<String> asyncTestDelay(String url, String proxyName) {
    final delayParams = {
      'proxy-name': proxyName,
      'timeout': httpTimeoutDuration.inMilliseconds,
      'test-url': url,
    };
    return invoke<String>(
      method: ActionMethod.asyncTestDelay,
      data: json.encode(delayParams),
      timeout: Duration(milliseconds: 6000),
      onTimeout: () {
        return json.encode(Delay(name: proxyName, value: -1, url: url));
      },
    );
  }

  @override
  Future<String> asyncTestDelayBatch(List<Map<String, String>> targets) {
    if (targets.isEmpty) {
      return Future.value('[]');
    }
    final params = {
      'proxies': targets,
      'timeout': httpTimeoutDuration.inMilliseconds,
    };
    final waves = (targets.length / delayTestBatchConcurrency).ceil();
    String timeoutPayload() => json.encode(
      targets
          .map(
            (t) => Delay(
              name: t['proxy-name'] ?? '',
              url: t['test-url'] ?? '',
              value: -1,
            ),
          )
          .toList(),
    );
    return invoke<String>(
      method: ActionMethod.asyncTestDelayBatch,
      data: json.encode(params),
      timeout: httpTimeoutDuration * waves + const Duration(seconds: 1),
      onTimeout: timeoutPayload,
    );
  }

  @override
  FutureOr<String> getCountryCode(String ip) {
    return invoke<String>(method: ActionMethod.getCountryCode, data: ip);
  }

  @override
  FutureOr<String> getMemory() {
    return invoke<String>(method: ActionMethod.getMemory);
  }

  @override
  FutureOr<bool> flushFakeIP() {
    return invoke<bool>(method: ActionMethod.flushFakeIP);
  }

  @override
  FutureOr<bool> flushDnsCache() {
    return invoke<bool>(method: ActionMethod.flushDnsCache);
  }

  @override
  Future<String> getMode() {
    return invoke<String>(method: ActionMethod.getMode);
  }

  @override
  Future<Map<String, String>> generateAgeKeyPair() async {
    final res = await invoke<Map>(
      method: ActionMethod.generateAgeKeyPair,
    );
    return res.map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  @override
  Future<Result<String>> convertAgeSecretKeyToPublicKey(String secretKey) async {
    final res = await invoke<Result>(
      method: ActionMethod.convertAgeSecretKeyToPublicKey,
      data: secretKey,
      defaultValue: Result.error('error'),
    );
    return Result<String>(
      data: res.data?.toString(),
      type: res.type,
      message: res.message,
    );
  }
}
