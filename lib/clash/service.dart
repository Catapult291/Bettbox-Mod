import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:bett_box/clash/interface.dart';
import 'package:bett_box/common/common.dart';
import 'package:bett_box/enum/enum.dart';
import 'package:bett_box/helper/helper.dart';
import 'package:bett_box/models/core.dart';
import 'package:bett_box/state.dart';
import 'package:bett_box/utils/frame_codec.dart';
import 'package:bett_box/utils/platform_check.dart';
import 'package:path/path.dart' as p;

class ClashService extends ClashHandlerInterface {
  static ClashService? _instance;

  /// IPC 服务端就绪的上界：`_initServer` 失败时 [serverCompleter] 永不完成，
  /// 没有这个上界，整条内核生命周期链路（含 `_coreLifecycleLock`）会永久挂起。
  static const _serverReadyTimeout = Duration(seconds: 5);

  /// 上一个重启没有结束时继续等待的上界，避免重启链互相阻塞。
  static const _restartChainTimeout = Duration(seconds: 60);

  /// 内核起来后等它连上 IPC 的上界，见 [_waitForCoreReady]。
  static const _coreReadyTimeout = Duration(seconds: 5);

  Completer<ServerSocket> serverCompleter = Completer();

  Completer<Socket> socketCompleter = Completer();

  /// 当前传输通道标识：新连接建立时更新，销毁时清空。
  /// [invoke] 按它登记请求归属，socket 断开时按它批量唤醒等待者。
  Socket? _activeSocket;

  @override
  Object? get currentChannel => _activeSocket;

  bool isStarting = false;
  bool _isDestroying = false;

  Process? process;

  /// 内核在非过渡态下断开 IPC（或进程退出）时回调，用于让 UI 的启停状态与
  /// 事实对账，见 `AppController.reconcileCoreState`。
  void Function()? onCoreDisconnected;

  Completer<void>? _restartCompleter;

  TransportType _transportType = TransportType.unixSocket;
  String? _socketPath;
  int? _tcpPort;

  factory ClashService() {
    _instance ??= ClashService._internal();
    return _instance!;
  }

  ClashService._internal() {
    _initTransport();
  }

  Future<void> _initTransport() async {
    _transportType = await PlatformChecker.getRecommendedTransport();

    if (_transportType == TransportType.unixSocket) {
      final random = Random().nextInt(10000);
      final tempDir = Directory.systemTemp.path;
      _socketPath = p.join(tempDir, 'Bettbox_$random.sock');
      commonPrint.log('Using Unix Domain Socket: $_socketPath');
    } else {
      _tcpPort = PlatformChecker.getRandomPort();
      commonPrint.log('Using TCP Socket on port: $_tcpPort');
    }

    _initServer();
    reStart();
  }

  Future<void> _initServer() async {
    runZonedGuarded(
      () async {
        late final ServerSocket server;

        if (_transportType == TransportType.unixSocket) {
          final address = InternetAddress(
            _socketPath!,
            type: InternetAddressType.unix,
          );
          await _deleteSocketFile();
          server = await ServerSocket.bind(address, 0, shared: true);
        } else {
          server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
          _tcpPort = server.port;
          commonPrint.log('TCP Server bound to port: $_tcpPort');
        }

        serverCompleter.complete(server);
        await for (final socket in server) {
          await _destroySocket();
          _activeSocket = socket;
          socketCompleter.complete(socket);

          socket
              .transform(FrameDecoderTransformer())
              .listen(
                (data) {
                  handleResult(ActionResult.fromJson(json.decode(data)));
                },
                onError: (error) {
                  if (_isDestroying || globalState.isExiting) return;
                  commonPrint.log('Frame decode error: $error');
                  abortRequests(socket);
                  _notifyCoreDisconnected();
                },
                onDone: () {
                  commonPrint.log('Socket connection closed');
                  abortRequests(socket);
                  _notifyCoreDisconnected();
                },
              );
        }
      },
      (error, stack) {
        if (_isDestroying || globalState.isExiting) return;
        commonPrint.log(error.toString());
        if (error is SocketException &&
            !_isDestroying &&
            !globalState.isExiting) {
          globalState.showNotifier(error.toString());
        }
      },
    );
  }

  /// 只在非过渡态下上报断开：重启/退出过程中的 socket 关闭是预期行为。
  void _notifyCoreDisconnected() {
    if (_isDestroying || globalState.isExiting || isStarting) return;
    onCoreDisconnected?.call();
  }

  /// [serverCompleter] 的上界封装，绑定失败时抛错而不是永久等待。
  Future<ServerSocket> _awaitServerSocket() {
    if (serverCompleter.isCompleted) {
      return serverCompleter.future;
    }
    return serverCompleter.future.timeout(
      _serverReadyTimeout,
      onTimeout: () {
        throw StateError('IPC server did not bind in time');
      },
    );
  }

  @override
  Future<void> reStart() async {
    final completer = Completer<void>();
    final previous = _restartCompleter;
    _restartCompleter = completer;

    if (previous != null) {
      await previous.future.timeout(
        _restartChainTimeout,
        onTimeout: () {
          commonPrint.log('Previous core restart did not finish, continuing');
        },
      );
    }

    try {
      // Perform a real restart so every caller is guaranteed to see a fresh
      // core after this call returns. Queued calls will run sequentially.
      await _doRestart();
    } finally {
      if (_restartCompleter == completer) {
        _restartCompleter = null;
      }
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  Future<void> _doRestart() async {
    isStarting = true;
    _isDestroying = false;
    try {
      await _startCore();
    } finally {
      // 任何一步抛错（IPC 服务没绑上、进程起不来）都不能把 [isStarting] 留在
      // true：健康探测、断开上报和状态对账都会把它当成"正在过渡"而全部跳过，
      // 此后内核状态与界面再也不会自愈——只能重启应用。
      isStarting = false;
    }
  }

  Future<void> _startCore() async {
    await _destroySocket();

    // 助手托管时 process 为 null，`process?.kill()` 砍不到那半个旧内核，
    // 必须先让助手把旧内核停掉再拉起新的（失败不阻塞后面的启动流程）。
    if (system.isWindows) {
      await helperClient.stopCore().catchError((_) => false);
    }

    process?.kill();
    if (process != null) {
      await process!.exitCode.timeout(
        const Duration(seconds: 2),
        onTimeout: () {
          process?.kill(ProcessSignal.sigkill);
          return -1;
        },
      );
    }
    process = null;

    socketCompleter = Completer();

    final serverSocket = await _awaitServerSocket();

    final String arg;
    if (_transportType == TransportType.unixSocket) {
      arg = _socketPath!;
    } else {
      arg = '${serverSocket.port}';
    }

    final homeDirPath = await appPath.homeDirPath;
    final environment = Map<String, String>.from(Platform.environment);
    environment['SAFE_PATHS'] = homeDirPath;

    if (system.isWindows) {
      final serviceOk = await windows?.registerService() ?? false;
      if (serviceOk) {
        final started = await helperClient.startCore(
          corePath: appPath.corePath,
          arg: arg,
          homeDir: homeDirPath,
        );
        if (started) {
          await _waitForCoreReady();
          if (system.isWindows && globalState.config.appSetting.enableHighPriority) {
            unawaited(
              helperClient
                  .setProcessPriority(
                    '${AppIdentity.coreExecutableName}.exe',
                    true,
                  )
                  .catchError((e) {
                    commonPrint.log('Failed to set core process priority: $e');
                    return false;
                  }),
            );
          }
          return;
        }
        commonPrint.log(
          'Helper start core failed, falling back to normal mode',
        );
      }
    }

    process = await Process.start(appPath.corePath, [
      arg,
    ], environment: environment);
    process?.stdout.listen((_) {});
    process?.stderr.listen((e) {
      final error = utf8.decode(e);
      if (error.isNotEmpty) commonPrint.log(error);
    });
    _watchCoreProcess();
    await _waitForCoreReady();
    if (system.isWindows && globalState.config.appSetting.enableHighPriority) {
      unawaited(
        helperClient
            .setProcessPriority('${AppIdentity.coreExecutableName}.exe', true)
            .catchError((e) {
              commonPrint.log('Failed to set core process priority: $e');
              return false;
            }),
      );
    }
  }

  Future<void> _waitForCoreReady() async {
    try {
      await socketCompleter.future.timeout(_coreReadyTimeout);
    } catch (_) {
      commonPrint.log(
        'Core ready timeout after ${_coreReadyTimeout.inSeconds}s',
      );
    }
  }

  /// 内核进程退出时上报一次（重启期间退出是预期行为，由 [_notifyCoreDisconnected] 过滤）。
  void _watchCoreProcess() {
    final current = process;
    if (current == null) return;
    unawaited(
      current.exitCode.then((code) {
        commonPrint.log('Core process exited with code $code');
        _notifyCoreDisconnected();
      }).catchError((_) {}),
    );
  }

  @override
  destroy() async {
    _isDestroying = true;
    ServerSocket? server;
    try {
      server = await serverCompleter.future.timeout(_serverReadyTimeout);
    } catch (e) {
      commonPrint.log('IPC server was not available on destroy: $e');
    }
    await server?.close();
    await _deleteSocketFile();
    return true;
  }

  @override
  Future<bool> sendMessage(String message) async {
    if (_isDestroying || globalState.isExiting) {
      return false;
    }
    if (!socketCompleter.isCompleted) {
      // 内核还没连上（启动中 / 刚被重启 / 已经死了）：立刻回报"没送出去"，
      // 让调用方按无应答处理。以前这里会等 3 秒、再让 invoke 空等满它自己的
      // 超时（30 秒 / 60 秒）——那几十秒正是"开关点了没反应"的主因。
      commonPrint.log('Core socket is not ready, message dropped');
      return false;
    }
    try {
      final socket = await socketCompleter.future;
      socket.add(FrameCodec.encode(message));
      return true;
    } on SocketException catch (e) {
      if (_isDestroying || globalState.isExiting || isStarting) {
        commonPrint.log(
          'Ignored message send on closed socket during transition: $e',
        );
        return false;
      }
      commonPrint.log('Message send failed on closed socket: $e');
      _notifyCoreDisconnected();
      return false;
    } on StateError catch (e) {
      if (_isDestroying || globalState.isExiting || isStarting) {
        commonPrint.log(
          'Ignored message send on closed socket during transition: $e',
        );
        return false;
      }
      commonPrint.log('Message send failed on closed socket: $e');
      _notifyCoreDisconnected();
      return false;
    }
  }

  /// 等内核连上 IPC（刚拉起 / 刚重启后需要一点时间），超时返回 false。
  ///
  /// [sendMessage] 在没连接时会立刻回报失败（不再空等 IPC 超时），所以"要等
  /// 内核连上来"的地方改由本方法显式表达。
  Future<bool> waitForSocket([
    Duration timeout = const Duration(seconds: 10),
  ]) async {
    if (socketCompleter.isCompleted) return true;
    try {
      await socketCompleter.future.timeout(timeout);
      return true;
    } catch (_) {
      commonPrint.log('Core socket not connected within ${timeout.inSeconds}s');
      return false;
    }
  }

  /// 等内核脱离重启过渡（[isStarting] 清掉），返回是否已脱离。
  ///
  /// 过渡期间旧 socket 已拆、新连接可能还没建立，[sendMessage] 会把指令立刻
  /// 丢掉；启动自检需要"等过渡落地再发"，否则几次重试都会烧在同一个窗口里。
  Future<bool> waitUntilNotStarting([
    Duration timeout = const Duration(seconds: 10),
  ]) async {
    if (!isStarting) return true;
    final deadline = DateTime.now().add(timeout);
    while (isStarting) {
      if (!DateTime.now().isBefore(deadline)) {
        commonPrint.log(
          'Core is still starting after ${timeout.inSeconds}s, continuing',
        );
        return false;
      }
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return true;
  }

  Future<void> _deleteSocketFile() async {
    if (_transportType == TransportType.unixSocket && _socketPath != null) {
      final file = File(_socketPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  Future<void> _destroySocket() async {
    if (!socketCompleter.isCompleted) return;
    try {
      final lastSocket = await socketCompleter.future;
      // close() 只做优雅关闭：内核进程已经消失（崩溃、被强杀、卡死）时，
      // 发送缓冲区可能永远写不完，close() 会一直挂着。整条启动链路都等在这里，
      // 界面就成了"开关点不动"——必须显式超时并用 destroy() 强制断开。
      await lastSocket.close().timeout(const Duration(seconds: 2));
    } catch (e) {
      commonPrint.log('[Core] Failed to close previous socket: $e');
      try {
        final lastSocket = await socketCompleter.future;
        lastSocket.destroy();
      } catch (_) {}
    } finally {
      _activeSocket = null;
      socketCompleter = Completer();
    }
  }

  /// 内核没应答停止指令时用：不再指望 IPC，直接把内核按进程收掉。
  ///
  /// 助手托管时 `process` 恒为 null，只有助手收得掉它拉起的那个内核（`core.stop`
  /// 对自己记录的子进程做 `TerminateProcess`，挂起/卡死的内核同样收得掉）；普通
  /// 形态由本进程 `kill`。返回"是否真的动了手"：两个来源都不可用时返回 false，
  /// 调用方不能据此声称内核已停。
  Future<bool> forceStopCore() async {
    var handled = false;
    if (system.isWindows) {
      handled = await helperClient.stopCore().catchError((_) => false);
    }
    final current = process;
    if (current != null) {
      process = null;
      handled = true;
      current.kill();
      await current.exitCode.timeout(
        const Duration(seconds: 2),
        onTimeout: () {
          current.kill(ProcessSignal.sigkill);
          return -1;
        },
      );
    }
    // 内核已经不应答，旧 socket 留着只会让下一次启动的 `_destroySocket()` 继续
    // 等它优雅关闭（最坏 2 秒），这里直接断开。
    await _destroySocket();
    return handled;
  }

  @override
  shutdown() async {
    _isDestroying = true;
    if (system.isWindows) {
      await helperClient.stopCore();
    }
    await _destroySocket();
    process?.kill();
    process = null;
    return true;
  }

  Future<bool> checkCoreHealth({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    if (_isDestroying || globalState.isExiting || isStarting) return false;
    if (!socketCompleter.isCompleted) return false;
    try {
      final result = await invoke<bool>(
        method: ActionMethod.getIsInit,
        timeout: timeout,
      );
      return result == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> preload() async {
    try {
      await serverCompleter.future.timeout(_serverReadyTimeout);
    } catch (e) {
      commonPrint.log('IPC server is not available on preload: $e');
    }
    return true;
  }
}

final clashService = system.isDesktop ? ClashService() : null;
