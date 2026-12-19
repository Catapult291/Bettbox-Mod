import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:bett_box/clash/clash.dart';
import 'package:bett_box/enum/enum.dart';
import 'package:bett_box/helper/helper.dart';

import 'package:bett_box/plugins/app.dart';
import 'package:bett_box/plugins/service.dart' as vpn_service;
import 'package:bett_box/providers/providers.dart';
import 'package:bett_box/state.dart';
import 'package:bett_box/widgets/dialog.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:synchronized/synchronized.dart';
import 'package:tray_manager/tray_manager.dart';

import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:yaml/yaml.dart';

import 'common/archive.dart' show restoreBackupFiles;
import 'common/common.dart';
import 'common/profile_recovery.dart';
import 'common/flclash_database_extractor.dart';
import 'models/models.dart';
import 'views/profiles/override_profile.dart';

class AppController {
  int? lastProfileModified;

  final BuildContext context;
  final WidgetRef _ref;
  WidgetRef get ref => _ref;

  Timer? _wakelockSyncTimer;
  Timer? _updateCheckTimer;
  String? _lastNotifiedUpdateTag;
  Completer<void>? _exitLock;
  final Lock _coreLifecycleLock = Lock(reentrant: true);
  int _backgroundLoadVersion = 0;

  /// 内核状态对账的周期。桌面端没有内核退出通知，只能主动探测。
  static const _coreReconcileInterval = Duration(seconds: 5);

  /// 运行期应用内更新提示的轮询周期。
  ///
  /// 走 GitHub API 条件请求：未发新版时返回 304，不计限速配额、几乎无流量，
  /// 因此可以做到分钟级——新版本发布后通常 1~2 分钟内弹窗。
  static const _updateCheckInterval = Duration(minutes: 2);

  /// 单次探测（内核忙时会超时）不算数，连续同向多次才动手，避免开关来回跳。
  static const _coreReconcileConfirmations = 2;

  Timer? _coreReconcileTimer;
  bool _isReconcilingCoreState = false;
  int _coreTransitionDepth = 0;
  int _coreAliveMismatch = 0;
  int _coreDeadMismatch = 0;

  int _updateGroupsRetryCount = 0;
  bool _isUpdatingGroups = false;
  Timer? _updateGroupsRetryTimer;
  Timer? _idleGcTimer;
  int _coreGeneration = 0;
  int _setupGeneration = 0;
  final Set<String> _updatingProfileIds = {};

  AppController(this.context, WidgetRef ref) : _ref = ref;

  /// 生命周期锁持有多久算异常，见 [_withCoreLock]。
  static const _coreLockWarnDuration = Duration(seconds: 20);

  /// 给内核生命周期动作套一个"具名 + 持有过久告警"的锁。
  ///
  /// 启停、下发配置、重启内核都要排这一把锁。一旦某个动作卡住（内核 IPC 不再
  /// 应答、提权等待等），排在它后面的动作会一起停住——用户看到的就是"总开关
  /// 点不动，只能退出应用重进"。持锁过久时留下日志，下次出现能直接定位到是哪个
  /// 动作卡住了。
  Future<T> _withCoreLock<T>(String name, FutureOr<T> Function() action) {
    return _coreLifecycleLock.synchronized(() async {
      final sw = Stopwatch()..start();
      final warnTimer = Timer(_coreLockWarnDuration, () {
        commonPrint.log(
          '[Core] lifecycle action "$name" has been holding the lock for '
          '${sw.elapsed.inSeconds}s',
        );
      });
      try {
        return await action();
      } finally {
        warnTimer.cancel();
        if (sw.elapsed >= _coreLockWarnDuration) {
          commonPrint.log(
            '[Core] lifecycle action "$name" finished after '
            '${sw.elapsed.inSeconds}s',
          );
        }
      }
    });
  }

  /// 后台的分组刷新用独立的锁，不与启停抢生命周期锁。
  ///
  /// 刷新是纯读取（内核代理表 + provider 原文 → 分组），内核 IPC 无响应时它会
  /// 卡住十几秒甚至更久；以前它和启停共用一把锁，于是"内核半死"时开关会被
  /// 刷新的超时一起堵死。刷新内部有 `_isUpdatingGroups` 与 generation 兜底，
  /// 且从不反向申请生命周期锁，所以单独一把锁是安全的。
  final Lock _coreRefreshLock = Lock();

  DateTime _lastModeChangeTime = DateTime.fromMillisecondsSinceEpoch(0);

  /// 大批量数据（provider 原文、分组、连接快照）用完即弃之后，等界面闲下来
  /// 再让内核做一次真正的 GC 并把内存还给系统；期间再有活干就顺延。
  void scheduleIdleGc({Duration delay = const Duration(seconds: 2)}) {
    _idleGcTimer?.cancel();
    _idleGcTimer = Timer(delay, () {
      _idleGcTimer = null;
      unawaited(clashCore.requestGc(forceFreeOSMemory: true));
    });
  }

  void setupClashConfigDebounce() {
    debouncer.call(FunctionTag.setupClashConfig, () async {
      await safeRun(() async {
        await setupClashConfig();
      }, needLoading: true);
    });
  }

  void updateClashConfigDebounce() {
    debouncer.call(FunctionTag.updateClashConfig, () async {
      await updateClashConfig();
    });
  }

  void updateGroupsDebounce() {
    debouncer.call(FunctionTag.updateGroups, updateGroups);
  }

  void addCheckIpNumDebounce() {
    debouncer.call(FunctionTag.addCheckIpNum, () {
      _ref.read(checkIpNumProvider.notifier).add();
    });
  }

  void addCheckIp() {
    _ref.read(checkIpNumProvider.notifier).add();
  }

  void applyProfileDebounce({bool silence = false}) {
    debouncer.call(FunctionTag.applyProfile, (silence) {
      applyProfile(silence: silence);
    }, args: [silence]);
  }

  void savePreferencesDebounce() {
    debouncer.call(FunctionTag.savePreferences, savePreferences);
  }

  void changeProxyDebounce(String groupName, String proxyName) {
    debouncer.call(FunctionTag.changeProxy, (
      String groupName,
      String proxyName,
    ) async {
      await changeProxy(groupName: groupName, proxyName: proxyName);
      await updateGroups();
      addCheckIp();
    }, args: [groupName, proxyName]);
  }

  void _invalidateCoreReads() {
    _coreGeneration++;
    _backgroundLoadVersion++;
    _updateGroupsRetryTimer?.cancel();
    _updateGroupsRetryTimer = null;
    _updateGroupsRetryCount = 0;
    clashCore.invalidateGroupsCache();
  }

  Future<void> restartCore() {
    return _withCoreLock('restartCore', () async {
      _ref.read(isRestartingCoreProvider.notifier).state = true;
      try {
        await _restartCore();
      } catch (err) {
        _reportCoreRestartFailure(err);
        rethrow;
      } finally {
        _ref.read(isRestartingCoreProvider.notifier).state = false;
      }
    });
  }

  /// 内核状态对账：把 UI 的启停状态拨回内核的真实状态。
  ///
  /// 桌面端既没有内核退出通知，也没有进程句柄（内核由帮助服务托管时 `process`
  /// 恒为 null），所以内核崩溃、GUI 被强杀后重启、或停止指令没有被内核应答之后，
  /// `runTimeProvider` 会与事实脱节：总开关显示已关闭而内核仍在跑（系统代理、
  /// 虚拟网卡都还生效），或显示运行中而内核已死。以前只能退出应用重进才能恢复。
  ///
  /// [force] 为 true 时跳过"过渡中"判定并立即生效，供启停动作刚结束后自查；
  /// 周期看门狗走默认可容忍单次探测误差的路径。
  Future<void> reconcileCoreState({bool force = false}) async {
    if (!system.isDesktop || globalState.isExiting) return;
    if (_isReconcilingCoreState) return;
    if (!force &&
        (_coreTransitionDepth > 0 || _ref.read(isRestartingCoreProvider))) {
      return;
    }
    final service = clashService;
    if (service == null || service.isStarting) return;

    _isReconcilingCoreState = true;
    try {
      final uiRunning = _ref.read(runTimeProvider) != null;
      final shouldRun = await globalState.shouldCoreBeRunning();
      // 内核本不应运行、UI 也不认为在运行：没有可对账的目标，省掉一次探测。
      if (!uiRunning && !shouldRun) {
        _coreAliveMismatch = 0;
        _coreDeadMismatch = 0;
        return;
      }
      final coreAlive = await service.checkCoreHealth();
      if (coreAlive == uiRunning) {
        _coreAliveMismatch = 0;
        _coreDeadMismatch = 0;
        return;
      }
      if (coreAlive) {
        // 内核活着但 UI 以为已停止：只有在内核本应在运行时才拨回运行中，
        // 否则会把"内核进程在、监听已停"的常态误判成需要启动代理。
        _coreDeadMismatch = 0;
        if (!shouldRun) {
          _coreAliveMismatch = 0;
          return;
        }
        _coreAliveMismatch++;
        if (!force && _coreAliveMismatch < _coreReconcileConfirmations) return;
        _coreAliveMismatch = 0;
        await _resyncCoreRunning();
      } else {
        _coreAliveMismatch = 0;
        _coreDeadMismatch++;
        if (!force && _coreDeadMismatch < _coreReconcileConfirmations) return;
        _coreDeadMismatch = 0;
        await _resyncCoreStopped();
      }
    } catch (e) {
      commonPrint.log('Core state reconcile failed: $e');
    } finally {
      _isReconcilingCoreState = false;
    }
  }

  /// 内核在跑、UI 却以为已停止：把开关拨回运行中，并恢复 1 秒刷新循环。
  Future<void> _resyncCoreRunning() async {
    commonPrint.log('Core is running while the app state was stopped, resyncing');
    globalState.startTime ??= DateTime.now();
    // 内核进程活着不代表监听还开着（例如内核侧被停过），按意图补一次启动。
    unawaited(clashCore.startListener());
    if (_ref.read(runTimeProvider) == null) {
      _ref.read(runTimeProvider.notifier).value = 0;
    }
    if (!globalState.backgroundMode.value) {
      await globalState.startUpdateTasks([updateRunTime, updateTraffic]);
    }
    globalState.showNotifier(appLocalizations.coreStateResynced);
  }

  /// UI 以为在跑、内核已无响应：清空运行状态，并停掉每秒刷新。
  Future<void> _resyncCoreStopped() async {
    commonPrint.log('Core is not responding while the app state was running');
    globalState.startTime = null;
    clashCore.resetTraffic();
    _ref.read(trafficsProvider.notifier).clear();
    _ref.read(totalTrafficProvider.notifier).value = Traffic();
    if (_ref.read(runTimeProvider) != null) {
      _ref.read(runTimeProvider.notifier).value = null;
    }
    globalState.stopUpdateTasks();
    globalState.showNotifier(appLocalizations.coreExited);
  }

  void startCoreStateWatchdog() {
    if (!system.isDesktop) return;
    _coreReconcileTimer ??= Timer.periodic(_coreReconcileInterval, (_) {
      unawaited(reconcileCoreState());
    });
  }

  void stopCoreStateWatchdog() {
    _coreReconcileTimer?.cancel();
    _coreReconcileTimer = null;
  }

  Future<void> _restartCore({
    bool setupConfig = true,
    bool refreshData = true,
  }) async {
    commonPrint.log('restart core');
    _coreTransitionDepth++;
    try {
      await _doRestartCore(setupConfig: setupConfig, refreshData: refreshData);
    } finally {
      _coreTransitionDepth--;
    }
  }

  Future<void> _doRestartCore({
    required bool setupConfig,
    required bool refreshData,
  }) async {
    _invalidateCoreReads();

    final wasRunning = _ref.read(runTimeProvider.notifier).isStart;
    final keepVpnService = system.isAndroid;
    if (wasRunning) {
      await globalState.handleStop(!keepVpnService);
      _ref.read(runTimeProvider.notifier).value = null;
    }
    if (system.isAndroid) {
      await clashCore.closeConnections();
      await clashCore.flushFakeIP();
      await clashCore.flushDnsCache();
      await clashCore.requestGc(forceFreeOSMemory: true);
    }
    if (system.isDesktop) {
      lastProfileModified = null;
      await clashService!.reStart();
    }
    await _initCore();

    final configured = setupConfig ? await _setupCoreConfig() : false;
    if (refreshData && configured) {
      await updateGroups();
      await updateProviders();
      scheduleIdleGc();
    }

    if (wasRunning) {
      await globalState.handleStart([
        updateRunTime,
        updateTraffic,
      ], !keepVpnService);
      _scheduleCheckIpRefresh();
      _backgroundLoad();
    }
  }

  Future<void> updateStatus(bool isStart) async {
    // 从点击那一刻起就标记"忙"，等待锁的时间也算在内：这段时间界面若没有任何
    // 反馈，用户会当成开关卡死而直接退出应用。
    _ref.read(isCoreBusyProvider.notifier).state = true;
    try {
      await _withCoreLock(
        isStart ? 'start' : 'stop',
        () async {
          _coreTransitionDepth++;
          try {
            await _updateStatus(isStart);
          } finally {
            _coreTransitionDepth--;
          }
        },
      );
    } finally {
      _ref.read(isCoreBusyProvider.notifier).state = false;
    }
  }

  Future<void> _updateStatus(bool isStart) async {
    if (isStart) {
      await _fastStart();
      if (globalState.isStart && !_ref.read(runTimeProvider.notifier).isStart) {
        _ref.read(runTimeProvider.notifier).value = 0;
      }
      if (!globalState.isStart) {
        // 启动动作可能是"静默中止"（没有当前配置、下发配置失败）或内核没起来。
        // 不做这步自查，开关会停在"已关闭"且没有任何解释。
        commonPrint.log('Start request finished without a running core');
        await reconcileCoreState(force: true);
      } else if (system.isDesktop &&
          !(await _waitForCoreReachable(const Duration(seconds: 3)))) {
        // 界面已经显示"运行中"，但内核并不应答：这种假运行态既代理不了流量，
        // 又会把后面的启停动作继续拖进 IPC 超时。立刻按事实拨回已停止。
        commonPrint.log('Start request left the core unreachable');
        await reconcileCoreState(force: true);
      }
    } else {
      final stopped = await globalState.handleStop();
      clashCore.resetTraffic();
      _ref.read(trafficsProvider.notifier).clear();
      _ref.read(totalTrafficProvider.notifier).value = Traffic();
      if (stopped) {
        _ref.read(runTimeProvider.notifier).value = null;
      } else {
        // 停止指令没被应答、按进程也没收掉（助手不可达，内核也不是本进程拉起的）：
        // 别把开关停在"已关闭"这个假状态上（内核可能还在代理，而界面已经说停了）。
        // 交给对账按事实定夺。
        commonPrint.log('Core could not be stopped');
        await reconcileCoreState(force: true);
      }
      addCheckIpNumDebounce();
    }
  }

  /// 启动前确认内核还能应答；不应答就先重启内核。
  ///
  /// 内核进程可能还在（甚至还在代理），但 IPC 已经不应答（卡死、被挂起、连接
  /// 半死）：这种状态下 `setupConfig` / `startListener` 只会静默等到超时，开关
  /// 点了等于没点，用户只能退出应用重进——退出时内核会被杀掉、下次启动重新拉起，
  /// 所以重进能好。这里把"重进"这一步自动做掉：探测失败就走控制器级重启
  /// （`reStart` + 重新 initClash，少了后者新内核依旧被判成不可达）。
  ///
  /// 恢复期间必须**让用户看得见**：置 `isRestartingCoreProvider`（首页电源卡片
  /// 转圈并显示"重启内核"，右栏总开关转圈并禁用，顶栏开关禁用）并补一条提示，
  /// 否则用户看到开关一动不动，会像以前一样直接退出应用，恢复机制就白做了。
  Future<void> _ensureCoreReachable() async {
    if (await _waitForCoreReachable(Duration.zero)) return;
    commonPrint.log('[Core] Core is not reachable before start, restarting it');
    _ref.read(isRestartingCoreProvider.notifier).state = true;
    globalState.showNotifier(appLocalizations.coreRestarting);
    try {
      // 必须带配置重启：只把内核进程拉起来而不下发配置，新内核不会监听端口，
      // 界面随后会回到"已停止"而内核白跑一遍——恢复就等于没恢复。
      await _restartCore(setupConfig: true, refreshData: false);
    } catch (e) {
      commonPrint.log('[Core] Restart before start failed: $e');
      return;
    } finally {
      _ref.read(isRestartingCoreProvider.notifier).state = false;
    }
    if (await _waitForCoreReachable(const Duration(seconds: 15))) {
      globalState.showNotifier(appLocalizations.coreRestarted);
    }
  }

  /// 轮询等待内核 IPC 恢复应答，[timeout] 为零时只探测一次。
  Future<bool> _waitForCoreReachable(Duration timeout) async {
    final service = clashService;
    if (service == null) return true;
    final deadline = DateTime.now().add(timeout);
    while (true) {
      if (await service.checkCoreHealth()) return true;
      if (!DateTime.now().isBefore(deadline)) return false;
      await Future.delayed(const Duration(milliseconds: 500));
    }
  }

  Future<void> _fastStart() async {
    final currentProfile = _ref.read(currentProfileProvider);
    if (currentProfile == null) {
      commonPrint.log('Fast start aborted: No active profile configured.');
      return;
    }

    final patchConfig = _ref.read(patchClashConfigProvider);
    final isDesktop = system.isDesktop;

    if (isDesktop) {
      await _ensureCoreReachable();
    }

    if (isDesktop && patchConfig.tun.enable) {
      await _quickSetupConfig(enableTun: false);

      if (system.isMacOS) {
        try {
          final res = await _requestAdmin(true);
          if (res.needRestart) {
            await restartCore();
            return;
          }
          await globalState.handleStart([updateRunTime, updateTraffic]);
          await updateProviders();
          if (!res.isError) {
            Future.microtask(() async {
              try {
                await _updateClashConfig();
              } catch (e) {
                commonPrint.log('FastStart macOS TUN update failed: $e');
              }
              _backgroundLoad();
            });
          } else {
            _backgroundLoad();
          }
        } catch (e) {
          commonPrint.log('FastStart macOS auth error: $e');
          await globalState.handleStart([updateRunTime, updateTraffic]);
          await updateProviders();
          _backgroundLoad();
        }
        _scheduleCheckIpRefresh();
        return;
      }

      await globalState.handleStart([updateRunTime, updateTraffic]);
      await updateProviders();

      Future.microtask(() async {
        try {
          final res = await _requestAdmin(true);
          if (res.needRestart) {
            await restartCore();
            return;
          }
          if (!res.isError) {
            await _updateClashConfig();
          }
        } catch (e) {
          commonPrint.log('FastStart update config failed: $e');
        }
        _backgroundLoad();
      });

      _scheduleCheckIpRefresh();
      return;
    }

    final needReapply = await _needsSetupConfig();
    if (needReapply) {
      final setupResult = await _quickSetupConfig();
      if (setupResult != true) {
        commonPrint.log('Fast start aborted: setupConfig failed');
        return;
      }
    }

    await globalState.handleStart([updateRunTime, updateTraffic]);

    _scheduleCheckIpRefresh();

    await updateProviders();
    _backgroundLoad();
  }

  void _scheduleCheckIpRefresh() {
    Future.delayed(const Duration(seconds: 1), () {
      addCheckIpNumDebounce();
    });
  }

  void _backgroundLoad() {
    final version = ++_backgroundLoadVersion;
    final generation = _coreGeneration;

    Future.microtask(() async {
      try {
        List<Group> groups = [];
        for (var attempt = 0; attempt < 3; attempt++) {
          if (version != _backgroundLoadVersion) return;
          if (generation != _coreGeneration) return;
          if (attempt > 0) {
            await Future.delayed(Duration(milliseconds: 200 * attempt));
          }
          groups = await clashCore.getProxiesGroups();
          if (groups.isNotEmpty) break;
        }
        if (version != _backgroundLoadVersion) return;
        if (generation != _coreGeneration) return;

        if (groups.isNotEmpty) {
          _ref.read(groupsProvider.notifier).value = groups;
        }

        await Future.delayed(const Duration(seconds: 2));
        if (version != _backgroundLoadVersion) return;
        await clashCore.requestGc(forceFreeOSMemory: true);
      } catch (e) {
        commonPrint.log('Background load error: $e');
      }
    });
  }

  Future<bool> _checkIfNeedReapply() async {
    final currentLastModified = await _ref
        .read(currentProfileProvider)
        ?.profileLastModified;
    if (currentLastModified != null &&
        lastProfileModified != null &&
        currentLastModified <= lastProfileModified!) {
      return false;
    }
    return true;
  }

  Future<bool> _needsSetupConfig() async {
    if (_setupGeneration != _coreGeneration) {
      return true;
    }
    return _checkIfNeedReapply();
  }

  Future<bool> _setupCoreConfig({bool? enableTun}) async {
    final currentProfile = _ref.read(currentProfileProvider);
    if (currentProfile == null) {
      return false;
    }
    await currentProfile.checkAndUpdate();
    final patchConfig = _ref.read(patchClashConfigProvider);
    final targetTun = enableTun ?? patchConfig.tun.enable;

    final realTunEnable = await _prepareTun(targetTun);
    if (realTunEnable == null) return false;

    final realPatchConfig = patchConfig.copyWith.tun(enable: realTunEnable);
    final params = await globalState.getSetupParams(
      pathConfig: realPatchConfig,
    );
    final message = await clashCore.setupConfig(
      params,
      timeout: coreSetupIpcTimeout,
    );
    if (message.isNotEmpty) {
      commonPrint.log('[Core] Setup config failed: $message');
      throw message;
    }
    if (system.isDesktop) {
      final prefs = await preferences.sharedPreferencesCompleter.future;
      await prefs?.setBool('is_tun_running', realTunEnable);
    }
    lastProfileModified = await _ref.read(
      currentProfileProvider.select((state) => state?.profileLastModified),
    );
    _setupGeneration = _coreGeneration;
    return true;
  }

  Future<bool?> _quickSetupConfig({bool? enableTun}) async {
    return await safeRun(() async {
      return await _setupCoreConfig(enableTun: enableTun);
    }, needLoading: false);
  }

  Future<void> updateRunTime() async {
    if (globalState.backgroundMode.value) return;
    final startTime = globalState.startTime;
    if (startTime == null) {
      if (_ref.read(runTimeProvider) != null) {
        _ref.read(runTimeProvider.notifier).value = null;
      }
      return;
    }

    final startTimeStamp = startTime.millisecondsSinceEpoch;
    final nowTimeStamp = DateTime.now().millisecondsSinceEpoch;
    final elapsed = nowTimeStamp - startTimeStamp;

    final current = _ref.read(runTimeProvider);
    if (current == null) {
      _ref.read(runTimeProvider.notifier).value = elapsed;
      return;
    }
    _ref.read(runTimeProvider.notifier).value = elapsed;
  }

  Future<bool> _shouldUpdateDashboardTick() async {
    if (system.isDesktop) {
      final isPinned =
          _ref.read(windowSettingProvider.select((s) => s.isPinned));
      if (isPinned) return true;
      if (await window?.isVisible == false) return false;
      if (await window?.isMinimized == true) return false;
      return true;
    }

    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    if (lifecycleState != AppLifecycleState.resumed) return false;

    return true;
  }

  Future<void> updateTraffic() async {
    final shouldUpdateDashboard = await _shouldUpdateDashboardTick();
    final networkSpeedNotification =
        system.isAndroid &&
        _ref.read(vpnSettingProvider).networkSpeedNotification;
    final enableTraySpeed =
        system.isMacOS && _ref.read(vpnSettingProvider).enableTraySpeed;

    final isScreenOn = globalState.isScreenOn;

    if (!shouldUpdateDashboard &&
        !(networkSpeedNotification && isScreenOn) &&
        !enableTraySpeed) {
      return;
    }

    final trafficSnapshot = await clashCore.getTraffic();
    _ref.read(totalTrafficProvider.notifier).value =
        trafficSnapshot.totalTraffic;
    final traffic = trafficSnapshot.traffic;

    if (shouldUpdateDashboard) {
      _ref.read(trafficsProvider.notifier).addTraffic(traffic);
    }

    if (enableTraySpeed) {
      await tray.updateSpeed(traffic);
    }

    if (networkSpeedNotification && isScreenOn) {
      final currentProfileId = _ref.read(currentProfileIdProvider);
      final profiles = _ref.read(profilesProvider);
      final profile = profiles
          .where((e) => e.id == currentProfileId)
          .firstOrNull;
      final profileName = profile?.label ?? 'Bettbox';
      final speedInfo = traffic.toString();
      await vpn_service.service?.updateNotificationSpeed(
        profileName,
        speedInfo,
      );
    }
  }

  Future<void> addProfile(Profile profile) async {
    _ref.read(profilesProvider.notifier).setProfile(profile);
    if (_ref.read(currentProfileIdProvider) != null) return;
    _ref.read(currentProfileIdProvider.notifier).value = profile.id;
  }

  Future<void> deleteProfile(String id) async {
    _ref.read(profilesProvider.notifier).deleteProfileById(id);
    await clearEffect(id);
    if (globalState.config.currentProfileId == id) {
      final profiles = globalState.config.profiles;
      final currentProfileId = _ref.read(currentProfileIdProvider.notifier);
      if (profiles.isNotEmpty) {
        final updateId = profiles.first.id;
        currentProfileId.value = updateId;
      } else {
        currentProfileId.value = null;
        updateStatus(false);
      }
    }
  }

  Future<void> updateProviders() async {
    _ref.read(providersProvider.notifier).value = await clashCore
        .getExternalProviders();
    scheduleIdleGc();
  }

  /// 「全部同步」：并发更新所有跟随更新的订阅配置。右栏按钮与配置页顶栏共用。
  ///
  /// 状态写入 [profilesSyncProvider] 驱动两处图标动画（running 自旋、结束
  /// check/error 闪现后自动回落）；[updateProfile] 自带置位/复位/去重，这里
  /// 不再手动动 `isUpdating`。失败仍弹既有汇总弹窗，图标只表达“结束 + 结论”。
  Future<void> syncAllProfiles() async {
    final profiles = getSyncAllTargets(_ref.read(profilesProvider));
    final syncNotifier = _ref.read(profilesSyncProvider.notifier);
    if (!syncNotifier.begin(profiles.length)) {
      return;
    }
    if (profiles.isEmpty) {
      syncNotifier.reset();
      return;
    }
    final messages = <String>[];
    await Future.wait(
      profiles.map((profile) async {
        try {
          // 返回 false 表示该条已在途被去重跳过，本轮计入“已结束”，不算失败。
          await updateProfile(profile);
        } on Object catch (e) {
          messages.add('${profile.label ?? profile.id}: ${e.formatError}\n');
        } finally {
          syncNotifier.finishOne(hasError: messages.isNotEmpty);
        }
      }),
    );
    if (messages.isNotEmpty) {
      globalState.showMessage(
        title: appLocalizations.tip,
        message: TextSpan(
          children: [for (final message in messages) TextSpan(text: message)],
        ),
        cancelable: false,
      );
    }
  }

  Future<void> updateLocalIp() async {
    _ref.read(localIpProvider.notifier).value = null;
    await Future.delayed(commonDuration);
    _ref.read(localIpProvider.notifier).value = await utils.getLocalIpAddress();
  }

  /// 返回是否真正执行了更新：同一配置已有更新在途时会跳过并返回 false。
  Future<bool> updateProfile(Profile profile, {bool validate = true}) async {
    if (_updatingProfileIds.contains(profile.id)) {
      _ref
          .read(profilesProvider.notifier)
          .setProfile(profile.copyWith(isUpdating: false));
      return false;
    }
    _updatingProfileIds.add(profile.id);
    try {
      final newProfile = await profile.update(validate: validate);
      _ref.read(profilesProvider.notifier).setProfile(
            newProfile.copyWith(isUpdating: false),
          );
      if (profile.id == _ref.read(currentProfileIdProvider)) {
        applyProfileDebounce(silence: true);
      }
      return true;
    } finally {
      _updatingProfileIds.remove(profile.id);
    }
  }

  void setProfile(Profile profile) {
    _ref.read(profilesProvider.notifier).setProfile(profile);
  }

  void setProfileAndAutoApply(Profile profile) {
    _ref.read(profilesProvider.notifier).setProfile(profile);
    if (profile.id == _ref.read(currentProfileIdProvider)) {
      applyProfileDebounce(silence: true);
    }
  }

  void setProfiles(List<Profile> profiles) {
    _ref.read(profilesProvider.notifier).value = profiles;
  }

  void addLog(Log log) {
    _ref.read(logsProvider.notifier).addLog(log);
  }

  void updateOrAddHotKeyAction(HotKeyAction hotKeyAction) {
    final hotKeyActions = _ref.read(hotKeyActionsProvider);
    final index = hotKeyActions.indexWhere(
      (item) => item.action == hotKeyAction.action,
    );

    final newList = List.of(hotKeyActions);
    if (index == -1) {
      newList.add(hotKeyAction);
    } else {
      newList[index] = hotKeyAction;
    }

    _ref.read(hotKeyActionsProvider.notifier).value = newList;
  }

  List<Group> getCurrentGroups() {
    return _ref.read(currentGroupsStateProvider.select((state) => state.value));
  }

  String getRealTestUrl(String? url) {
    return _ref.read(getRealTestUrlProvider(url));
  }

  int getProxiesColumns() {
    return _ref.read(getProxiesColumnsProvider);
  }

  dynamic addSortNum() {
    return _ref.read(sortNumProvider.notifier).add();
  }

  String? getCurrentGroupName() {
    final currentGroupName = _ref.read(
      currentProfileProvider.select((state) => state?.currentGroupName),
    );
    return currentGroupName;
  }

  ProxyCardState getProxyCardState(String proxyName) {
    return _ref.read(getProxyCardStateProvider(proxyName));
  }

  String? getSelectedProxyName(String groupName) {
    return _ref.read(getSelectedProxyNameProvider(groupName));
  }

  void updateCurrentGroupName(String groupName) {
    final profile = _ref.read(currentProfileProvider);
    if (profile == null || profile.currentGroupName == groupName) {
      return;
    }
    setProfile(profile.copyWith(currentGroupName: groupName));
  }

  Future<void> updateClashConfig() {
    return _withCoreLock('updateClashConfig', () async {
      await safeRun(() async {
        await _updateClashConfig();
      }, needLoading: true);
    });
  }

  Future<bool?> _prepareTun(bool targetTun) async {
    final res = await _requestAdmin(targetTun);
    if (res.needRestart) {
      await _restartCore(setupConfig: false, refreshData: false);
    } else if (res.isError) {
      return null;
    }
    return res.data ?? _ref.read(realTunEnableProvider);
  }

  Future<void> _updateClashConfig() async {
    final updateParams = _ref.read(updateParamsProvider);
    final tunResult = await _requestAdmin(updateParams.tun.enable);
    if (tunResult.isError) return;

    final bool realTunEnable =
        tunResult.data ?? _ref.read(realTunEnableProvider);
    if (tunResult.needRestart) {
      await _restartCore();
      return;
    }

    final message = await clashCore.updateConfig(
      updateParams.copyWith.tun(enable: realTunEnable),
    );
    if (message.isNotEmpty) throw message;

    if (system.isDesktop) {
      final prefs = await preferences.sharedPreferencesCompleter.future;
      await prefs?.setBool('is_tun_running', realTunEnable);
    }
    scheduleIdleGc();
  }

  Future<Result<bool>> _requestAdmin(bool enableTun) async {
    final realTunEnable = _ref.read(realTunEnableProvider);
    if (enableTun != realTunEnable && realTunEnable == false) {
      final code = await system.authorizeCore();
      switch (code) {
        case AuthorizeCode.success:
          _ref.read(realTunEnableProvider.notifier).value = enableTun;
          return Result.success(enableTun, needRestart: true);
        case AuthorizeCode.none:
          break;
        case AuthorizeCode.error:
          globalState.showNotifier(
            'TUN mode requires administrator privileges.',
          );
          enableTun = false;
          break;
      }
    }
    _ref.read(realTunEnableProvider.notifier).value = enableTun;
    return Result.success(enableTun);
  }

  Future<void> setupClashConfig() {
    return _withCoreLock('setupClashConfig', () async {
      await safeRun(() async {
        final configured = await _setupCoreConfig();
        if (configured) {
          scheduleIdleGc();
        }
      }, needLoading: false);
    });
  }

  Future<void> _applyProfile() async {
    _invalidateCoreReads();
    _ref.read(delayDataSourceProvider.notifier).value = {};
    unawaited(clashCore.requestGc());
    final configured = await _setupCoreConfig();
    if (!configured) return;
    // provider 的全节点列表只在构组时用：取一次原文，元数据进常驻状态，
    // 原文直接转交构组，构完即释放。
    final providersRawContent = await clashCore.getExternalProvidersRawContent();
    _ref
        .read(providersProvider.notifier)
        .value = await clashCore.parseExternalProvidersMeta(providersRawContent);
    await updateGroups(preloadedProvidersRawContent: providersRawContent);
  }

  Future<void> applyProfile({bool silence = false}) {
    return _withCoreLock('applyProfile', () async {
      if (silence) {
        try {
          await _applyProfile();
        } catch (err) {
          globalState.showNotifier(err.toString());
          rethrow;
        }
      } else {
        await safeRun(() async {
          await _applyProfile();
        }, needLoading: true);
      }
    });
  }

  Future<void> handleChangeProfile({bool hardRestart = false}) {
    return _withCoreLock('handleChangeProfile', () async {
      if (hardRestart) {
        _ref.read(isRestartingCoreProvider.notifier).state = true;
        try {
          await _restartCore();
        } catch (err) {
          _reportCoreRestartFailure(err);
          rethrow;
        } finally {
          _ref.read(isRestartingCoreProvider.notifier).state = false;
        }
      } else {
        if (system.isAndroid) {
          clashCore.closeConnections();
          await clashCore.flushFakeIP();
          await clashCore.flushDnsCache();
        }
        final prevProfileId = _ref.read(currentProfileIdProvider);
        try {
          await _applyProfile();
        } catch (err) {
          _ref.read(currentProfileIdProvider.notifier).value = prevProfileId;
          try {
            await _applyProfile();
          } catch (_) {}
          globalState.showNotifier(err.toString());
        }
      }
      _ref.read(logsProvider.notifier).clearLogs();
      _ref.read(requestsProvider.notifier).clearRequests();
      globalState.computeHeightMapCache = {};
      addCheckIpNumDebounce();
    });
  }

  void _reportCoreRestartFailure(Object error) {
    final message = error.formatError;
    commonPrint.log('[Core] Restart failed: ${error.formatErrorLog}');
    globalState.showNotifier('${appLocalizations.restartCoreTitle}: $message');
  }

  void updateBrightness() {
    _ref.read(systemBrightnessProvider.notifier).value =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
  }

  bool _isProfileUpdateNeeded(Profile profile) {
    if (!profile.autoUpdate) return false;
    if (profile.type == ProfileType.file) return false;
    if (profile.isUpdating) return false;
    final lastUpdate = profile.lastUpdateDate;
    if (lastUpdate == null) return true;
    final expectedNextUpdate = lastUpdate.add(profile.autoUpdateDuration);
    return DateTime.now().difference(expectedNextUpdate) >
        const Duration(minutes: 1);
  }

  Future<void> autoUpdateProfiles() async {
    for (final profile in _ref.read(profilesProvider)) {
      if (!_isProfileUpdateNeeded(profile)) continue;
      try {
        await updateProfile(profile, validate: false);
      } catch (e) {
        commonPrint.log(
          '[AutoUpdate] Failed to update ${profile.label ?? profile.id}: ${e.formatErrorLog}',
        );
      }
    }
  }

  Future<void> checkAndUpdateMissedProfiles() async {
    final profilesToUpdate = <Profile>[];
    for (final profile in _ref.read(profilesProvider)) {
      if (!_isProfileUpdateNeeded(profile)) continue;
      profilesToUpdate.add(profile);
    }
    if (profilesToUpdate.isNotEmpty) {
      var updated = false;
      for (final profile in profilesToUpdate) {
        try {
          await updateProfile(profile, validate: false);
          updated = true;
        } catch (e) {
          commonPrint.log(
            '[MissedUpdate] Failed to update ${profile.label ?? profile.id}: ${e.formatErrorLog}',
          );
        }
        if (profilesToUpdate.length > 1) {
          await Future.delayed(const Duration(seconds: 2));
        }
      }
      if (updated) {
        commonPrint.log('Updating external providers');
      }
    }

    await _syncExternalProviders();
  }

  Future<void> _syncExternalProviders() async {
    try {
      final providers = await clashCore.getExternalProviders();
      if (providers.isEmpty) return;
      _ref.read(providersProvider.notifier).value = providers;
    } catch (e) {
      commonPrint.log('[Sync] Failed to sync external providers: $e');
    }
  }

  /// 单次刷新（一轮 retry 循环）的总预算，见 [_retryGetProxiesGroups]。
  static const _groupsRefreshTimeout = Duration(seconds: 15);

  /// 单次向内核要代理表的等待上界。
  ///
  /// 内核 IPC 卡住时 `invoke` 会等满它自己的超时（默认 30 秒），乘以 retry 次数
  /// 就是以前那次"刷新独占生命周期锁 100 秒"的来源；这里给每次尝试一个更短的
  /// 上界，卡住时快速作废这一轮，而不是把后台任务拖成分钟级。
  static const _groupsIpcTimeout = Duration(seconds: 5);

  Future<void> updateGroups({String? preloadedProvidersRawContent}) {
    // 后台刷新走自己的锁，不占用生命周期锁：内核卡住时它最多拖慢自己，
    // 不会再把启停开关一起堵死。
    return _coreRefreshLock.synchronized(() async {
      try {
        await _updateGroups(preloadedProvidersRawContent: preloadedProvidersRawContent)
            .timeout(_groupsRefreshTimeout);
      } on TimeoutException {
        commonPrint.log('updateGroups exceeded ${_groupsRefreshTimeout.inSeconds}s, skipped');
      }
    });
  }

  static const List<Duration> _kGroupRetryDelays = [
    Duration.zero,
    Duration(milliseconds: 50),
    Duration(milliseconds: 150),
    Duration(milliseconds: 400),
  ];

  Future<List<Group>> _retryGetProxiesGroups(
    String? preloadedProvidersRawContent,
  ) async {
    for (var attempt = 0; attempt < _kGroupRetryDelays.length; attempt++) {
      if (attempt > 0) {
        await Future.delayed(_kGroupRetryDelays[attempt]);
      }
      final groups = await clashCore
          .getProxiesGroups(
            providersRawContent: preloadedProvidersRawContent,
          )
          .timeout(_groupsIpcTimeout, onTimeout: () => const <Group>[]);
      if (groups.isNotEmpty) return groups;
    }
    return [];
  }

  void _handleUpdateGroupsError(int generation, dynamic e) {
    if (generation != _coreGeneration) {
      return;
    }
    final currentGroups = _ref.read(groupsProvider);
    final isInitialLoad = currentGroups.isEmpty;
    final maxRetryRounds = isInitialLoad ? 6 : 4;
    final retryDelay = isInitialLoad
        ? const Duration(seconds: 2)
        : const Duration(seconds: 3);
    if (currentGroups.isNotEmpty) {
      commonPrint.log('updateGroups error: $e');
      return;
    }

    if (_updateGroupsRetryCount >= maxRetryRounds) {
      _updateGroupsRetryCount = 0;
      return;
    }
    _updateGroupsRetryCount++;
    _updateGroupsRetryTimer?.cancel();
    _updateGroupsRetryTimer = Timer(retryDelay, () {
      if (generation != _coreGeneration) return;
      Zone.root.run(() {
        unawaited(updateGroups());
      });
    });
  }

  Future<void> _updateGroups({
    String? preloadedProvidersRawContent,
  }) async {
    if (_isUpdatingGroups) {
      commonPrint.log('updateGroups already in progress, skipping');
      return;
    }
    _isUpdatingGroups = true;
    final generation = _coreGeneration;

    try {
      final currentGroups = _ref.read(groupsProvider);

      final newGroups = await _retryGetProxiesGroups(
        preloadedProvidersRawContent,
      );

      if (newGroups.isEmpty) {
        _handleUpdateGroupsError(
          generation,
          'getProxiesGroups returned empty after inner retries',
        );
        return;
      }

      try {
        final access = _ref.read(processAccessStateProvider);
        final processAccessActive =
            access.mode != ProcessAccessMode.off && access.paths.isNotEmpty;
        // 进程分流启用时内核实际跑在规则模式，模式同步会把用户选的
        // 全局 / 直连改写成规则，这里不参与同步。
        final activeMode = processAccessActive
            ? _ref.read(patchClashConfigProvider).mode
            : await clashCore.getMode();
        final currentMode = _ref.read(patchClashConfigProvider).mode;
        if (activeMode != currentMode) {
          if (DateTime.now().difference(_lastModeChangeTime) >
              const Duration(seconds: 2)) {
            _ref
                .read(patchClashConfigProvider.notifier)
                .updateState((state) => state.copyWith(mode: activeMode));
            if (activeMode == Mode.global) {
              updateCurrentGroupName(GroupName.GLOBAL.name);
            }
            addCheckIpNumDebounce();
          }
        }
      } catch (e) {
        commonPrint.log('Failed to sync active mode: $e');
      }

      final currentProfile = _ref.read(currentProfileProvider);
      final oldGroupsByName = <String, Group>{
        for (final group in currentGroups) group.name: group,
      };
      if (currentProfile != null) {
        final selectedMap = Map<String, String>.from(
          currentProfile.selectedMap,
        );
        bool hasChanged = false;

        for (final newGroup in newGroups) {
          final oldGroup = oldGroupsByName[newGroup.name];
          if (oldGroup != null &&
              newGroup.type == GroupType.Selector &&
              newGroup.now != oldGroup.now) {
            if (selectedMap[newGroup.name] != newGroup.realNow) {
              selectedMap[newGroup.name] = newGroup.realNow;
              hasChanged = true;
            }
          }
        }

        if (hasChanged) {
          _ref
              .read(profilesProvider.notifier)
              .setProfile(currentProfile.copyWith(selectedMap: selectedMap));
        }
      }

      if (currentGroups.isNotEmpty) {
        bool activeProxyChanged = false;
        for (final newGroup in newGroups) {
          final oldGroup = oldGroupsByName[newGroup.name];
          if (oldGroup != null && oldGroup.now != newGroup.now) {
            activeProxyChanged = true;
            break;
          }
        }
        if (activeProxyChanged) {
          addCheckIpNumDebounce();
        }
      }

      final proxiesStyle = _ref.read(proxiesStyleSettingProvider);
      if (!proxiesStyle.hasCustomizedStyle) {
        final hasGroupIcons = newGroups.any((g) => g.icon.trim().isNotEmpty);
        if (hasGroupIcons &&
            (proxiesStyle.type != ProxiesType.list ||
                proxiesStyle.iconStyle != ProxiesIconStyle.icon)) {
          _ref.read(proxiesStyleSettingProvider.notifier).updateState((state) {
            return state.copyWith(
              type: ProxiesType.list,
              iconStyle: ProxiesIconStyle.icon,
            );
          });
        }
      }

      _ref.read(groupsProvider.notifier).value = newGroups;
      _updateGroupsRetryCount = 0;
      _updateGroupsRetryTimer?.cancel();
      _updateGroupsRetryTimer = null;
      return;
    } catch (e) {
      _handleUpdateGroupsError(generation, e);
    } finally {
      _isUpdatingGroups = false;
    }
  }

  Future<void> updateProfiles() async {
    for (final profile in _ref.read(profilesProvider)) {
      if (profile.type == ProfileType.file) {
        continue;
      }
      try {
        await updateProfile(profile);
      } catch (e) {
        commonPrint.log(
          '[UpdateProfiles] Failed to update ${profile.label ?? profile.id}: ${e.formatErrorLog}',
        );
      }
    }
  }

  Future<void> savePreferences() async {
    final changedSlices = globalState.takeDirtyConfigSlices();
    if (changedSlices.isEmpty) {
      // 没有新的变更，但可能还有一次在途落盘：退出前要等它写完。
      await preferences.idle;
      return;
    }
    await preferences.saveConfig(
      globalState.config,
      changedSlices: changedSlices,
    );
  }

  /// 应用「应用访问控制」页面的改动。
  ///
  /// 安卓的 VPN 应用名单只能在建立 TUN 接口时确定，运行中改名单需要重建接口；
  /// 这里把新名单先同步给内核，再重建 TUN，内核与监听端口保持运行。VPN 未运行
  /// 时无需处理，下次启动会带上最新名单。
  Future<void> applyAccessControlChanges() async {
    if (!system.isAndroid) return;
    final serviceHandle = vpn_service.service;
    if (serviceHandle == null || !globalState.isStart) return;
    try {
      await clashCore.setState(globalState.getCoreState());
      final options = await clashLib?.getAndroidVpnOptions();
      if (options == null || !options.enable) return;
      await serviceHandle.refreshVpnAccessControl(options);
    } catch (e) {
      commonPrint.log('[AccessControl] Failed to apply changes: $e');
    }
  }

  Future<void> changeProxy({
    required String groupName,
    required String proxyName,
  }) async {
    await clashCore.changeProxy(
      ChangeProxyParams(groupName: groupName, proxyName: proxyName),
    );
    if (_ref.read(appSettingProvider).closeConnections) {
      await clashCore.closeConnections();
    }
    addCheckIp();
  }

  Future<void> handleBackOrExit() async {
    if (_ref.read(backBlockProvider)) {
      return;
    }
    if (system.isDesktop) {
      await savePreferences();
    }
    await system.back();
  }

  void backBlock() {
    _ref.read(backBlockProvider.notifier).value = true;
  }

  void unBackBlock() {
    _ref.read(backBlockProvider.notifier).value = false;
  }

  Future<void> setProcessPriority(bool enable) async {
    if (!system.isWindows) return;

    try {
      await system.setProcessPriority(
        '${AppIdentity.mainExecutableName}.exe',
        enable,
      );
      await helperClient.setProcessPriority(
        '${AppIdentity.coreExecutableName}.exe',
        enable,
      );
    } catch (e) {
      commonPrint.log('Set process priority error: $e');
      rethrow;
    }
  }

  Future<void> handleExit() async {
    if (_exitLock != null) {
      return _exitLock!.future;
    }

    final exitLock = Completer<void>();
    _exitLock = exitLock;
    globalState.isExiting = true;
    stopCoreStateWatchdog();
    stopUpdateCheckTimer();
    clashService?.onCoreDisconnected = null;

    try {
      if (system.isDesktop) {
        try {
          await trayManager.destroy();
        } catch (e) {
          commonPrint.log('Failed to destroy tray icon on exit: $e');
        }
      }
      stopWakelockAutoRecovery();
      await globalState.handleBackground();
      if (system.isDesktop) {
        final prefs = await preferences.sharedPreferencesCompleter.future;
        await prefs?.setBool('is_tun_running', false);
        // 退出会停掉内核，清掉"本应在运行"的意图，避免下次启动时被对账当成
        // 需要恢复运行（GUI 被强杀时不会走到这里，意图仍保留，供恢复用）。
        await prefs?.setBool(listenerRunningKey, false);
      }
      await savePreferences();
      await SystemProxy.disable();
      await clashCore.shutdown();
      if (clashService != null) {
        await clashService!.destroy();
      }
    } catch (e) {
      commonPrint.log('handleExit error: $e');
    } finally {
      if (macOS != null) {
        try {
          await macOS!.updateDns(true);
        } catch (e) {
          commonPrint.log('Failed to restore macOS system DNS on exit: $e');
        }
      }
      if (!exitLock.isCompleted) {
        exitLock.complete();
      }
      system.exit();
    }
  }

  Future handleClear() async {
    await preferences.clearPreferences();
    commonPrint.log('clear preferences');
    globalState.config = Config(
      themeProps: defaultThemeProps,
      networkProps: defaultNetworkProps.copyWith(
        systemProxy: system.isDesktop,
      ),
    );
  }

  Future<void> autoCheckUpdate() async {
    final prefs = await preferences.sharedPreferencesCompleter.future;
    final lastCheckTime = prefs?.getInt('last_check_update_time') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final isAutoCheck = _ref.read(appSettingProvider).autoCheckUpdate;

    final forceCheck =
        (now - lastCheckTime) > const Duration(days: 28).inMilliseconds;

    if (isAutoCheck || forceCheck) {
      final res = await request.checkForUpdate();
      final data = res.data;
      if (data != null) {
        _lastNotifiedUpdateTag = data['tag_name']?.toString();
        unawaited(checkUpdateResultHandle(data: data));
      }
      // 探测失败时保留旧时间戳，让下一次启动仍会重试（否则 28 天强检被白白消耗）。
      if (!res.isFailed) {
        await prefs?.setInt('last_check_update_time', now);
      }
    }

    startUpdateCheckTimer();
  }

  /// 启动运行期周期性更新检测：应用开着时，新版本发布后也会在应用内弹出提示。
  void startUpdateCheckTimer() {
    _updateCheckTimer ??= Timer.periodic(_updateCheckInterval, (_) {
      unawaited(_periodicCheckUpdate());
    });
  }

  void stopUpdateCheckTimer() {
    _updateCheckTimer?.cancel();
    _updateCheckTimer = null;
  }

  Future<void> _periodicCheckUpdate() async {
    if (!_ref.read(appSettingProvider).autoCheckUpdate) return;
    final res = await request.checkForUpdate();
    final data = res.data;
    if (data == null) return;
    final tag = data['tag_name']?.toString();
    // 同一版本只提示一次，避免每轮检测都弹窗打扰。
    if (tag == null || tag == _lastNotifiedUpdateTag) return;
    _lastNotifiedUpdateTag = tag;
    await checkUpdateResultHandle(data: data);
  }

  Future<void> checkUpdateResultHandle({
    Map<String, dynamic>? data,
    bool handleError = false,
    bool checkFailed = false,
  }) async {
    if (globalState.isPre && !handleError) {
      return;
    }
    if (data != null) {
      final tagName = data['tag_name'];
      final body = data['body'];
      final submits = utils.parseReleaseBody(body);
      final textTheme = context.textTheme;
      final res = await globalState.showMessage(
        title: appLocalizations.discoverNewVersion,
        message: TextSpan(
          text: '$tagName \n',
          style: textTheme.headlineSmall,
          children: [
            TextSpan(text: '\n', style: textTheme.bodyMedium),
            for (final submit in submits)
              TextSpan(text: '- $submit \n', style: textTheme.bodyMedium),
          ],
        ),
        confirmText: appLocalizations.goDownload,
      );
      if (res != true) {
        return;
      }
      const String assetSuffix = String.fromEnvironment('APP_ASSET_SUFFIX');
      String downloadUrl = 'https://github.com/$repository/releases/latest';

      if (assetSuffix.isNotEmpty) {
        final versionWithoutV = tagName.startsWith('v')
            ? tagName.substring(1)
            : tagName;
        downloadUrl =
            'https://github.com/$repository/releases/download/$tagName/Bettbox-$versionWithoutV-$assetSuffix';
      }

      globalState.openUrl(downloadUrl);
    } else if (checkFailed) {
      // 探测失败不等于「已是最新」，两者必须给用户不同的结论。
      globalState.showMessage(
        title: appLocalizations.checkUpdate,
        message: TextSpan(text: appLocalizations.checkUpdateFailed),
        cancelable: false,
      );
    } else if (handleError) {
      globalState.showMessage(
        title: appLocalizations.checkUpdate,
        message: TextSpan(text: appLocalizations.checkUpdateError),
        cancelable: false,
      );
    }
  }

  Future<void> _handlePreference() async {
    if (await preferences.isInit) {
      return;
    }
    final res = await globalState.showMessage(
      title: appLocalizations.tip,
      message: TextSpan(text: appLocalizations.cacheCorrupt),
    );
    if (res == true) {
      final file = File(await appPath.sharedPreferencesPath);
      final isExists = await file.exists();
      if (isExists) {
        await file.delete();
      }
    }
    await handleExit();
  }

  Future<void>? _initCoreFuture;

  Future<void> _initCore() {
    // 启动、重载配置与状态对账会从多条路径并发走到这里，去重后只实际跑一份
    // init()+setState()，避免并发初始化互相覆盖内核状态。
    return _initCoreFuture ??= () async {
      try {
        // 内核刚被拉起时 IPC 可能还没连上：先（有界地）等连接再问/初始化。
        // [ClashService.sendMessage] 在没连接时会立刻失败而不再空等 IPC 超时，
        // 所以这里必须显式等待，否则重启后的新内核会因为 initClash 没下发成功
        // 被 `getIsInit` 一直判成不可用。
        await clashService?.waitForSocket();
        final isInit = await clashCore.isInit;
        if (!isInit) {
          await clashCore.init();
          await clashCore.setState(globalState.getCoreState());
        }
      } finally {
        _initCoreFuture = null;
      }
    }();
  }

  void startWakelockAutoRecovery() {
    _wakelockSyncTimer?.cancel();
    _wakelockSyncTimer = Timer.periodic(const Duration(seconds: 168), (
      _,
    ) async {
      try {
        final userEnabled = _ref.read(wakelockStateProvider);

        if (!userEnabled) {
          stopWakelockAutoRecovery();
          return;
        }

        await syncWakelockIfNeeded();
      } catch (_) {}
    });
  }

  void stopWakelockAutoRecovery() {
    _wakelockSyncTimer?.cancel();
    _wakelockSyncTimer = null;
  }

  Future<void> syncWakelockIfNeeded() async {
    final userEnabled = _ref.read(wakelockStateProvider);
    if (!userEnabled) {
      stopWakelockAutoRecovery();
      return;
    }
    final actualState = await WakelockPlus.enabled;
    if (actualState) {
      return;
    }
    await WakelockPlus.enable();
  }

  Future<void> _initHighRefreshRateDefault() async {
    try {
      final androidVersion = await system.version;
      final currentSetting = _ref.read(appSettingProvider);

      final bool shouldEnableHighRefreshRate =
          androidVersion >= 31; // Android 12+

      if (currentSetting.enableHighRefreshRate != shouldEnableHighRefreshRate) {
        _ref
            .read(appSettingProvider.notifier)
            .updateState(
              (state) => state.copyWith(
                enableHighRefreshRate: shouldEnableHighRefreshRate,
              ),
            );
      }
    } catch (e) {
      commonPrint.log('Failed to initialize high refresh rate default: $e');
    }
  }

  Future<void> init() async {
    FlutterError.onError = (details) {
      if (kDebugMode) {
        FlutterError.dumpErrorToConsole(details);
      }
    };

    vpn_service.service?.addNativeEventCallback((method, arguments) async {
      if (method == 'vpnStartFailed') {
        globalState.showNotifier('Failed, Please try again later');
        await updateStatus(false);
      } else if (method == 'runStateChanged') {
        final state = arguments as String?;
        if (state == 'STOP' && globalState.isStart) {
          await updateStatus(false);
        }
      }
    });

    if (system.isAndroid) {
      await _initHighRefreshRateDefault();
    }

    if (system.isAndroid) {
      unawaited(app.isIgnoringBatteryOptimizations().catchError((_) => false));
    }

    try {
      final wakelockEnabled = await WakelockPlus.enabled;
      _ref.read(wakelockStateProvider.notifier).state = wakelockEnabled;

      if (wakelockEnabled) {
        startWakelockAutoRecovery();
      }
    } catch (e) {
      commonPrint.log('Failed to check wake lock status: $e');
    }

    await updateTray(true);

    await _initCore();
    if (system.isDesktop) {
      // "内核本应在运行"的意图只对本进程有效：上一次会话（崩溃/被强杀）留下的值
      // 不能代表这次启动的期望，否则 autoRun 关闭时也会被对账当成要恢复运行。
      final prefs = await preferences.sharedPreferencesCompleter.future;
      await prefs?.setBool(listenerRunningKey, false);
      // 内核异常断开（进程退出/socket 断开）后立即对账一次；重启/退出过程中的
      // 断开由 ClashService 过滤，不会走到这里。
      clashService?.onCoreDisconnected = () {
        unawaited(reconcileCoreState(force: true));
      };
    }
    try {
      await _initStatus();
    } catch (e) {
      commonPrint.log('_initStatus failed, falling back to basic startup: $e');
      try {
        await applyProfile(silence: true);
      } catch (e2) {
        commonPrint.log('Fallback applyProfile also failed: $e2');
      }
    }

    await updateGroups();

    autoLaunch?.updateStatus(_ref.read(appSettingProvider).autoLaunch);
    autoUpdateProfiles();
    autoCheckUpdate();

    final isWindowVisible = await window?.isVisible ?? false;
    if (isWindowVisible) {
      window?.show();
    } else {
      if (!_ref.read(appSettingProvider).silentLaunch) {
        window?.show();
      } else {
        window?.hide();
      }
    }
    await syncDesktopRuntimeState(preferCurrentState: true);
    await updateTray(true, false, true);
    startCoreStateWatchdog();

    await _handlePreference();
    await _handlerDisclaimer();
    if (system.isWindows) {
      unawaited(
        setProcessPriority(
          _ref.read(appSettingProvider).enableHighPriority,
        ).catchError((e) {
          commonPrint.log('Failed to set initial process priority: $e');
        }),
      );
    }
    _ref.read(initProvider.notifier).value = true;
  }

  Future<void> _initStatus() async {
    if (system.isAndroid) {
      await globalState.updateStartTime();
      if (globalState.isStart && _ref.read(runTimeProvider) == null) {
        _ref.read(runTimeProvider.notifier).value = 0;
      }
    } else if (system.isDesktop) {
      await syncDesktopRuntimeState();
    }

    final needRecovery = await _detectAbnormalExit();

    if (needRecovery) {
      commonPrint.log('Abnormal exit detected');
      if (system.isAndroid) {
        try {
          await applyProfile(silence: true);
        } catch (e) {
          commonPrint.log('Recovery failed: $e');
        }
      }
    }
    if (system.isMacOS && !globalState.isStart) {
      await macOS?.updateDns(true);
    }
    final hasProfile = _ref.read(currentProfileProvider) != null;
    final shouldStart =
        hasProfile &&
        (globalState.isStart || _ref.read(appSettingProvider).autoRun);

    if (shouldStart) {
      try {
        await updateStatus(true);
      } catch (e) {
        commonPrint.log('Auto start failed: $e');
        await applyProfile();
        addCheckIpNumDebounce();
      }
    } else {
      await applyProfile();
      addCheckIpNumDebounce();
    }
  }

  Future<void> syncDesktopRuntimeState({
    bool preferCurrentState = false,
  }) async {
    if (!system.isDesktop) return;
    if (!preferCurrentState || !globalState.isStart) {
      await globalState.updateStartTime();
    }

    if (globalState.isStart) {
      if (_ref.read(runTimeProvider) == null) {
        _ref.read(runTimeProvider.notifier).value = 0;
      }
      await globalState.startUpdateTasks([updateTraffic]);
      return;
    }

    if (_ref.read(runTimeProvider) != null) {
      _ref.read(runTimeProvider.notifier).value = null;
    }
    globalState.stopUpdateTasks();
  }

  Future<bool> _detectAbnormalExit() async {
    final prefs = await preferences.sharedPreferencesCompleter.future;

    if (system.isAndroid) {
      final isVpnRunningFlag = prefs?.getBool('is_vpn_running') ?? false;
      return !globalState.isStart && isVpnRunningFlag;
    }

    if (system.isDesktop) {
      final wasTunRunning = prefs?.getBool('is_tun_running') ?? false;
      return !globalState.isStart && wasTunRunning;
    }

    return false;
  }

  void setDelay(Delay delay) {
    _ref.read(delayDataSourceProvider.notifier).setDelay(delay);
  }

  void setDelays(Iterable<Delay> delays) {
    _ref.read(delayDataSourceProvider.notifier).setDelays(delays);
  }

  int? getTrayProxyDelay({required String proxyName, String? testUrl}) {
    return _ref.read(getDelayProvider(proxyName: proxyName, testUrl: testUrl));
  }

  void toPage(PageLabel pageLabel) {
    final context = globalState.navigatorKey.currentState?.context;
    if (context != null && context.mounted) {
      Navigator.of(
        context,
        rootNavigator: true,
      ).popUntil((route) => route.isFirst);
    }
    _ref.read(currentPageLabelProvider.notifier).value = pageLabel;
  }

  void toProfiles() {
    toPage(PageLabel.profiles);
  }

  void initLink() {
    linkManager.initAppLinksListen((url) async {
      final res = await globalState.showMessage(
        title: appLocalizations.add,
        message: TextSpan(
          children: [
            TextSpan(text: appLocalizations.doYouWantToPass),
            TextSpan(
              text: ' $url ',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                decoration: TextDecoration.underline,
                decorationColor: Theme.of(context).colorScheme.primary,
              ),
            ),
            TextSpan(text: appLocalizations.create),
          ],
        ),
      );

      if (res != true) {
        return;
      }
      addProfileFormURL(url);
    });
  }

  Future<bool> showDisclaimer() async {
    return await globalState.showCommonDialog<bool>(
          dismissible: false,
          child: CommonDialog(
            title: appLocalizations.disclaimer,
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop<bool>(false);
                },
                child: Text(appLocalizations.exit),
              ),
              TextButton(
                onPressed: () {
                  _ref
                      .read(appSettingProvider.notifier)
                      .updateState(
                        (state) => state.copyWith(disclaimerAccepted: true),
                      );
                  Navigator.of(context).pop<bool>(true);
                },
                child: Text(appLocalizations.agree),
              ),
            ],
            child: SelectableText(appLocalizations.disclaimerDesc),
          ),
        ) ??
        false;
  }

  Future<void> _handlerDisclaimer() async {
    if (_ref.read(appSettingProvider).disclaimerAccepted) {
      return;
    }
    final isDisclaimerAccepted = await showDisclaimer();
    if (!isDisclaimerAccepted) {
      await handleExit();
    }
    return;
  }

  Future<void> addProfileFormURL(String url, {String? ageSecretKey}) async {
    _ref.read(loadingProvider.notifier).value = true;
    try {
      final profile = await Profile.normal(
        url: url,
        ageSecretKey: ageSecretKey,
      ).update();
      if (globalState.navigatorKey.currentState?.canPop() ?? false) {
        globalState.navigatorKey.currentState
            ?.popUntil((route) => route.isFirst);
      }
      toProfiles();
      await addProfile(profile);
    } on Object catch (e) {
      await globalState.showMessage(
        title: appLocalizations.add,
        message: TextSpan(text: e.formatError),
        cancelable: false,
      );
    } finally {
      _ref.read(loadingProvider.notifier).value = false;
    }
  }

  Future<void> addProfileFormFile() async {
    final platformFiles = await safeRun(
      () => picker.pickerFiles(
        allowMultiple: true,
        allowedExtensions: ['yaml', 'yml'],
      ),
    );
    if (platformFiles == null || platformFiles.isEmpty) {
      return;
    }
    if (!context.mounted) return;

    final validFiles = platformFiles.where((file) {
      final name = file.name.toLowerCase();
      return name.endsWith('.yaml') || name.endsWith('.yml');
    }).toList();

    if (validFiles.isEmpty) {
      return;
    }

    _ref.read(loadingProvider.notifier).value = true;
    int successCount = 0;
    try {
      for (final platformFile in validFiles) {
        final bytes = platformFile.bytes;
        if (bytes == null || bytes.isEmpty) continue;

        try {
          final profile = await Profile.normal(
            label: platformFile.name,
          ).saveFile(bytes);
          await addProfile(profile);
          successCount++;
        } on Object catch (e) {
          if (!context.mounted) break;
          await globalState.showMessage(
            title: '${platformFile.name} (${appLocalizations.add})',
            message: TextSpan(text: e.formatError),
            cancelable: false,
          );
        }
      }

      if (successCount > 0) {
        globalState.navigatorKey.currentState?.popUntil(
          (route) => route.isFirst,
        );
        toProfiles();
      }
    } finally {
      _ref.read(loadingProvider.notifier).value = false;
    }
  }

  Future<void> addProfileFormQrCode() async {
    final url = await safeRun(picker.pickerConfigQRCode);
    if (url == null) return;
    addProfileFormURL(url);
  }

  void updateViewSize(Size size) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ref.read(viewSizeProvider.notifier).value = size;
    });
  }

  void setProvider(ExternalProvider? provider) {
    _ref.read(providersProvider.notifier).setProvider(provider);
  }

  List<Proxy> _sortOfName(List<Proxy> proxies) {
    return List.of(proxies)..sort(
      (a, b) =>
          utils.sortByChar(utils.getPinyin(a.name), utils.getPinyin(b.name)),
    );
  }

  int _delayValue(int? delay) =>
      (delay == null || delay == -1) ? 1 << 30 : delay;

  List<Proxy> _sortOfDelay({required List<Proxy> proxies, String? testUrl}) {
    return List.of(proxies)..sort((a, b) {
      final aDelay = _ref.read(
        getDelayProvider(proxyName: a.name, testUrl: testUrl),
      );
      final bDelay = _ref.read(
        getDelayProvider(proxyName: b.name, testUrl: testUrl),
      );
      return _delayValue(aDelay).compareTo(_delayValue(bDelay));
    });
  }

  List<Proxy> getSortProxies({
    required List<Proxy> proxies,
    required ProxiesSortType sortType,
    String? testUrl,
  }) {
    return switch (sortType) {
      ProxiesSortType.none => proxies,
      ProxiesSortType.delay => _sortOfDelay(proxies: proxies, testUrl: testUrl),
      ProxiesSortType.name => _sortOfName(proxies),
    };
  }

  Future<void> clearEffect(String profileId) async {
    final profilePath = await appPath.getProfilePath(profileId);
    final providersDirPath = await appPath.getProvidersDirPath(profileId);
    await Isolate.run(() async {
      final profileFile = File(profilePath);
      final isExists = await profileFile.exists();
      if (isExists) {
        await profileFile.delete(recursive: true);
      }
      final providersFileDir = Directory(providersDirPath);
      final providersFileIsExists = await providersFileDir.exists();
      if (providersFileIsExists) {
        await providersFileDir.delete(recursive: true);
      }
    });
  }

  void updateTun() {
    _ref
        .read(patchClashConfigProvider.notifier)
        .updateState((state) => state.copyWith.tun(enable: !state.tun.enable));
    if (system.isLinux && globalState.backgroundMode.value) {
      unawaited(updateClashConfig());
    } else {
      updateClashConfigDebounce();
    }
  }

  void updateSystemProxy() {
    _ref
        .read(networkSettingProvider.notifier)
        .updateState(
          (state) => state.copyWith(systemProxy: !state.systemProxy),
        );
  }

  Future<List<Package>> getPackages({bool forceRefresh = false}) async {
    final cached = _ref.read(packagesProvider);
    if (!forceRefresh && cached.isNotEmpty) return cached;

    final packages = await app.getPackages(forceRefresh: forceRefresh);
    _ref.read(packagesProvider.notifier).value = packages;
    return packages;
  }

  void updateStart() {
    updateStatus(!_ref.read(runTimeProvider.notifier).isStart);
  }

  void updateCurrentSelectedMap(String groupName, String proxyName) {
    final currentProfile = _ref.read(currentProfileProvider);
    if (currentProfile != null &&
        currentProfile.selectedMap[groupName] != proxyName) {
      final SelectedMap selectedMap = Map.from(currentProfile.selectedMap)
        ..[groupName] = proxyName;
      _ref
          .read(profilesProvider.notifier)
          .setProfile(currentProfile.copyWith(selectedMap: selectedMap));
    }
  }

  void updateCurrentUnfoldSet(Set<String> value) {
    final currentProfile = _ref.read(currentProfileProvider);
    if (currentProfile == null) {
      return;
    }
    _ref
        .read(profilesProvider.notifier)
        .setProfile(currentProfile.copyWith(unfoldSet: value));
  }

  void changeMode(Mode mode) {
    _lastModeChangeTime = DateTime.now();
    _ref
        .read(patchClashConfigProvider.notifier)
        .updateState((state) => state.copyWith(mode: mode));
    if (mode == Mode.global) {
      updateCurrentGroupName(GroupName.GLOBAL.name);
    }
    final access = _ref.read(processAccessStateProvider);
    final processAccessActive =
        access.mode != ProcessAccessMode.off && access.paths.isNotEmpty;
    if (processAccessActive) {
      // 进程规则按出站模式生成（全局 / 直连翻译成末条 MATCH），切模式必须重写
      // 运行配置；只推 UpdateParams 带不动规则。
      setupClashConfigDebounce();
    } else if (system.isLinux && globalState.backgroundMode.value) {
      unawaited(updateClashConfig());
    } else {
      updateClashConfigDebounce();
    }
    updateGroupsDebounce();
    addCheckIpNumDebounce();
  }

  void updateAutoLaunch() {
    _ref
        .read(appSettingProvider.notifier)
        .updateState((state) => state.copyWith(autoLaunch: !state.autoLaunch));
  }

  Future<void> updateVisible() async {
    final visible = await window?.isVisible;
    if (visible != null && !visible) {
      window?.show();
    } else {
      window?.hide();
    }
  }

  void updateMode() {
    _lastModeChangeTime = DateTime.now();
    _ref.read(patchClashConfigProvider.notifier).updateState((state) {
      final index = Mode.values.indexWhere((item) => item == state.mode);
      if (index == -1) {
        return null;
      }
      final nextIndex = index + 1 > Mode.values.length - 1 ? 0 : index + 1;
      return state.copyWith(mode: Mode.values[nextIndex]);
    });
    final access = _ref.read(processAccessStateProvider);
    if (access.mode != ProcessAccessMode.off && access.paths.isNotEmpty) {
      // 与 changeMode 同理：进程规则要按新出站模式重写。
      setupClashConfigDebounce();
    }
  }

  Future<void> handleAddOrUpdate(WidgetRef ref, [Rule? rule]) async {
    final res = await globalState.showCommonDialog<Rule>(
      child: AddRuleDialog(
        rule: rule,
        snippet: ref.read(
          profileOverrideStateProvider.select((state) => state.snippet!),
        ),
      ),
    );
    if (res == null) {
      return;
    }
    ref.read(profileOverrideStateProvider.notifier).updateState((state) {
      final model = state.copyWith.overrideData!(
        rule: state.overrideData!.rule.updateRules((rules) {
          final index = rules.indexWhere((item) => item.id == res.id);
          if (index == -1) {
            return List.from([res, ...rules]);
          }
          return List.from(rules)..[index] = res;
        }),
      );
      return model;
    });
  }

  Future<bool> exportLogs() async {
    _ref.read(logsProvider.notifier).flushBatch();
    final logsRaw = _ref.read(logsProvider).list.map((item) => item.toString());
    final data = await Isolate.run<List<int>>(() async {
      final logsRawString = logsRaw.join('\n');
      return utf8.encode(logsRawString);
    });
    return await picker.saveFile(utils.logFile, Uint8List.fromList(data)) !=
        null;
  }

  Future<List<int>> backupData() async {
    final homeDirPath = await appPath.homeDirPath;
    final profilesPath = await appPath.profilesPath;
    // 上游 1.20.x 把脚本内容外置到 scripts/<id>.js，备份需要内联源码
    // 才能被两边恢复（上游恢复会再 externalize 写回文件）。
    final inlinedScripts = await Future.wait(
      globalState.config.scriptProps.scripts.map((script) async {
        final content = await script.readContent();
        return content == script.content
            ? script
            : script.copyWith(content: content);
      }),
    );
    // 备份按上游可读口径写 config.json：脚本内联 + profile.scriptId +
    // rule.addedRules 镜像。
    final backupConfig = globalState.config.copyWith(
      scriptProps: globalState.config.scriptProps.copyWith(
        scripts: inlinedScripts,
      ),
    );
    final configJson = configToUpstreamJson(backupConfig);

    // Get valid profile IDs
    final validProfileIds = globalState.config.profiles
        .map((p) => p.id)
        .toSet();
    final currentProfileId = globalState.config.currentProfileId;

    commonPrint.log(
      'Starting backup: ${validProfileIds.length} profiles, current: $currentProfileId',
    );

    return Isolate.run<List<int>>(() async {
      // Use ZipFileEncoder like FLClash - more reliable than ZipEncoder + Archive
      final tempDir = Directory.systemTemp;
      final tempZipPath = join(
        tempDir.path,
        'bettbox_backup_${DateTime.now().millisecondsSinceEpoch}.zip',
      );
      final encoder = ZipFileEncoder();
      encoder.create(tempZipPath);

      // Add marker file
      final markerData = json.encode({
        'app': 'Bettbox',
        'version': '1.0',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
      final markerBytes = utf8.encode(markerData);
      final tempMarkerFile = File(
        join(
          tempDir.path,
          'bettbox_marker_${DateTime.now().millisecondsSinceEpoch}.tmp',
        ),
      );
      await tempMarkerFile.writeAsBytes(markerBytes);
      await encoder.addFile(tempMarkerFile, '.bettbox_marker');
      await tempMarkerFile.delete();

      // Add config file
      final configStr = json.encode(configJson);
      final tempConfigFile = File(
        join(
          tempDir.path,
          'bettbox_config_${DateTime.now().millisecondsSinceEpoch}.tmp',
        ),
      );
      await tempConfigFile.writeAsString(configStr);
      await encoder.addFile(tempConfigFile, 'config.json');
      await tempConfigFile.delete();

      // Add profiles dir (valid subscriptions only)
      final profilesDir = Directory(profilesPath);
      if (await profilesDir.exists()) {
        final files = await profilesDir
            .list(recursive: false)
            .toList(); // First level only

        for (final file in files) {
          if (file is File) {
            // Check if valid subscription config
            final fileName = basename(file.path);
            final profileId = fileName.replaceAll(RegExp(r'\.(yaml|yml)$'), '');

            if (validProfileIds.contains(profileId)) {
              // Normalize path: use Unix-style / separator
              final relativePath = relative(
                file.path,
                from: homeDirPath,
              ).replaceAll('\\', '/');
              await encoder.addFile(file, relativePath);
            }
          }
        }

        // Add current active subscription Providers
        if (currentProfileId != null &&
            validProfileIds.contains(currentProfileId)) {
          final providersDir = Directory(
            join(profilesPath, 'providers', currentProfileId),
          );

          if (await providersDir.exists()) {
            final providerFiles = await providersDir
                .list(recursive: true)
                .toList();

            for (final providerFile in providerFiles) {
              if (providerFile is File) {
                final relativePath = relative(
                  providerFile.path,
                  from: homeDirPath,
                ).replaceAll('\\', '/');
                await encoder.addFile(providerFile, relativePath);
              }
            }
          }
        }
      }

      encoder.close();

      // Read the zip file and return bytes
      final zipFile = File(tempZipPath);
      final bytes = await zipFile.readAsBytes();
      await zipFile.delete();
      return bytes;
    });
  }

  Future<void> updateTray([
    bool focus = false,
    bool silent = false,
    bool force = false,
  ]) async {
    final trayState = _ref.read(trayStateProvider);
    await tray.update(
      trayState: trayState,
      focus: focus,
      silent: silent,
      force: force,
    );
  }

  Future<void> _processRecoveryArchive(
    Future<Archive> Function() getArchive,
    RecoveryOption recoveryOption,
  ) async {
    try {
      final archive = await getArchive();
      commonPrint.log('Archive decoded: ${archive.files.length} files');
      await _recoveryFromArchive(archive, recoveryOption);
    } catch (e) {
      commonPrint.log('Recovery failed: $e');
      throw 'Backup file is corrupted or invalid: $e';
    }
  }

  /// Restore data from bytes
  Future<void> recoveryData(
    List<int> data,
    RecoveryOption recoveryOption,
  ) async {
    commonPrint.log('Starting recovery from bytes: ${data.length} bytes');
    await _processRecoveryArchive(
      () => Isolate.run<Archive>(() {
        final zipDecoder = ZipDecoder();
        return zipDecoder.decodeBytes(data);
      }),
      recoveryOption,
    );
  }

  /// Restore data from file path
  Future<void> recoveryDataFromFile(
    String path,
    RecoveryOption recoveryOption,
  ) async {
    commonPrint.log('Starting recovery from file: $path');
    await _processRecoveryArchive(
      () => Isolate.run<Archive>(() {
        try {
          final input = InputFileStream(path);
          final zipDecoder = ZipDecoder();
          final result = zipDecoder.decodeStream(input);
          input.close();
          if (result.files.isNotEmpty) {
            return result;
          }
        } catch (e) {
          commonPrint.log('Stream decoding failed: $e');
        }

        final bytes = File(path).readAsBytesSync();
        final zipDecoder = ZipDecoder();
        return zipDecoder.decodeBytes(bytes);
      }),
      recoveryOption,
    );
  }

  /// Unified recovery entry: check marker and dispatch to recovery logic
  Future<void> _recoveryFromArchive(
    Archive archive,
    RecoveryOption recoveryOption,
  ) async {
    if (archive.files.isEmpty) {
      throw 'Backup file is empty or corrupted';
    }

    final homeDirPath = await appPath.homeDirPath;

    // Check for Bettbox marker
    final hasBettboxMarker = archive.files.any(
      (file) => file.name == '.bettbox_marker',
    );

    if (hasBettboxMarker) {
      // Bettbox backup
      await _recoveryBettboxBackup(archive, recoveryOption, homeDirPath);
    } else {
      // Legacy backup
      await _recoveryLegacyBackup(archive, recoveryOption, homeDirPath);
    }
  }

  /// Restore Bettbox
  Future<void> _recoveryBettboxBackup(
    Archive archive,
    RecoveryOption recoveryOption,
    String homeDirPath,
  ) async {
    // Separate config and profile files
    final configs = archive.files
        .where(
          (item) =>
              item.name.endsWith('.json') && item.name != '.bettbox_marker',
        )
        .toList();
    final profiles = archive.files.where(
      (item) => !item.name.endsWith('.json') && item.name != '.bettbox_marker',
    );

    // Find config.json
    final configIndex = configs.indexWhere(
      (config) => config.name == 'config.json',
    );
    if (configIndex == -1) throw 'invalid backup file';

    // Parse config
    final configFile = configs[configIndex];
    final configContent = configFile.content;
    if (configContent.isEmpty) {
      throw 'Config file is empty or corrupted';
    }
    var tempConfig = Config.compatibleFromJson(
      json.decode(utf8.decode(configContent)),
    );

    // 兼容恢复：备份里的订阅按精确 id / 同源本地条目落到本地 id，避免恢复后
    // 出现重复订阅；归档里的 yaml 与 provider 缓存按同一映射改名后再落盘。
    final recoveryStrategy = _ref.read(
      appSettingProvider.select((state) => state.recoveryStrategy),
    );
    final recovery = recoveryStrategy == RecoveryStrategy.compatible
        ? ProfileRecovery.compatible(tempConfig.profiles, _ref.read(profilesProvider))
        : null;
    if (recovery != null) {
      tempConfig = tempConfig.copyWith(
        profiles: recovery.profiles,
        currentProfileId: recovery.targetId(tempConfig.currentProfileId),
      );
    }
    final mappedFiles = <ArchiveFile>[];
    for (final file in profiles) {
      if (recovery == null) {
        mappedFiles.add(file);
        continue;
      }
      final name = file.name.replaceAll('\\', '/');
      final parts = name.split('/');
      if (parts.length >= 4 &&
          parts[0] == 'profiles' &&
          parts[1] == 'providers') {
        // provider 缓存：不属于本次恢复的直接丢弃。
        final mapped = recovery.providerFile(file, name);
        if (mapped != null) mappedFiles.add(mapped);
      } else {
        mappedFiles.add(recovery.profileFile(file, name));
      }
    }
    await restoreBackupFiles(mappedFiles, homeDirPath);

    // 上游 1.20.x 的备份里脚本可能是外置文件（scripts/<id>.js）或内联在
    // config.json 中：两种都读回内存并把源码写回 scripts/<id>.js。
    final scripts = tempConfig.scriptProps.scripts;
    if (scripts.isNotEmpty) {
      final inlined = <Script>[];
      for (final script in scripts) {
        if (script.content.isEmpty) {
          final archived = archive.files.firstWhereOrNull((file) {
            final name = file.name.replaceAll('\\', '/');
            return name == 'scripts/${basename(script.id)}.js';
          });
          if (archived != null) {
            final content = utf8.decode(archived.content, allowMalformed: true);
            inlined.add(script.copyWith(content: content));
            continue;
          }
        }
        inlined.add(script);
      }
      tempConfig = tempConfig.copyWith(
        scriptProps: tempConfig.scriptProps.copyWith(scripts: inlined),
      );
    }
    tempConfig = tempConfig.copyWith(
      scriptProps: await mirrorScriptProps(tempConfig.scriptProps),
    );

    // Apply recovery logic
    _recovery(tempConfig, recoveryOption);
  }

  /// Restore legacy
  Future<void> _recoveryLegacyBackup(
    Archive archive,
    RecoveryOption recoveryOption,
    String homeDirPath,
  ) async {
    // Separate config and profile files
    final configs = archive.files
        .where((item) => item.name.endsWith('.json'))
        .toList();
    final profileFiles = archive.files
        .where(
          (item) =>
              !item.name.endsWith('.json') && !item.name.endsWith('.sqlite'),
        )
        .toList();

    // Find config.json
    final configIndex = configs.indexWhere(
      (config) => config.name == 'config.json',
    );
    if (configIndex == -1) throw 'invalid backup file';

    // Parse backup config
    final configFile = configs[configIndex];
    final configContent = configFile.content;
    if (configContent.isEmpty) {
      throw 'Config file is empty or corrupted';
    }
    final backupConfig = Config.compatibleFromJson(
      json.decode(utf8.decode(configContent)),
    );

    await restoreBackupFiles(profileFiles, homeDirPath);

    // Extract profiles from backup
    List<Profile> profiles = [];
    bool extractedFromDatabase = false;

    // 1. Try SQLite database first (FlClash backup)
    final dbFile = archive.files.firstWhereOrNull(
      (file) => file.name.endsWith('database.sqlite'),
    );

    if (dbFile != null && dbFile.content.isNotEmpty) {
      try {
        // Save database temporarily
        final tempDbPath = join(await appPath.tempPath, 'temp_flclash.db');
        final tempDb = File(tempDbPath);
        await tempDb.writeAsBytes(dbFile.content);

        // Extract profiles from database
        profiles = await FlClashDatabaseExtractor.extractProfiles(tempDbPath);
        extractedFromDatabase = true;

        // Clean up temp file
        if (await tempDb.exists()) {
          await tempDb.delete();
        }

        commonPrint.log(
          'Extracted ${profiles.length} profiles from FlClash database',
        );
      } catch (e) {
        commonPrint.log(
          'Failed to extract from database, fallback to file names: $e',
        );
        profiles = [];
        extractedFromDatabase = false;
      }
    }

    // 2. Fallback if database extraction failed
    if (profiles.isEmpty) {
      // Get from config.json
      if (backupConfig.profiles.isNotEmpty) {
        profiles = backupConfig.profiles;
      } else {
        // Extract ID from profile file names (FlClash mode)
        for (final profileFile in profileFiles) {
          final fileName = profileFile.name.split('/').last;
          if (fileName.endsWith('.yaml') || fileName.endsWith('.yml')) {
            final id = fileName.replaceAll(RegExp(r'\.(yaml|yml)$'), '');

            // Try to extract friendly label from YAML
            final label = await _extractLabelFromYaml(profileFile) ?? id;

            // Create basic Profile object
            profiles.add(
              Profile(
                id: id,
                label: label,
                autoUpdateDuration: defaultUpdateDuration,
                url: '', // Mark empty, user needs to add
              ),
            );
          }
        }
      }
    }

    // Create limited recovery config (subscriptions only)
    Config limitedConfig = globalState.config.copyWith(profiles: profiles);

    // Android: also restore app list
    if (system.isAndroid) {
      // FlClash uses accessControlProps instead of accessControl
      final vpnProps = backupConfig.vpnProps;
      AccessControl? accessControl;

      // Try to get from vpnProps.accessControl
      try {
        accessControl = vpnProps.accessControl;
      } catch (_) {
        // Fallback: try accessControlProps from raw JSON
        try {
          final configJson = json.decode(utf8.decode(configFile.content));
          final vpnPropsJson = configJson['vpnProps'];
          if (vpnPropsJson != null && vpnPropsJson is Map) {
            final accessControlPropsJson = vpnPropsJson['accessControlProps'];
            if (accessControlPropsJson != null) {
              accessControl = AccessControl.fromJson(
                accessControlPropsJson as Map<String, dynamic>,
              );
            }
          }
        } catch (_) {}
      }

      if (accessControl != null) {
        limitedConfig = limitedConfig.copyWith.vpnProps(
          accessControl: accessControl,
        );
      }
    }

    // Apply limited recovery
    _recoveryLimited(limitedConfig, recoveryOption);

    // Show recovery result message
    _showRecoveryResultMessage(profiles, extractedFromDatabase);
  }

  /// Extract label
  Future<String?> _extractLabelFromYaml(ArchiveFile profileFile) async {
    try {
      final yamlContent = utf8.decode(profileFile.content);

      // Try to extract from comments
      final lines = yamlContent.split('\n');
      for (final line in lines) {
        if (line.trim().startsWith('#')) {
          final comment = line.trim().substring(1).trim();
          if (comment.isNotEmpty &&
              comment.length < 50 &&
              !comment.startsWith('!')) {
            return comment;
          }
        }
      }

      // Try to extract from first proxy name
      final yamlMap = loadYaml(yamlContent);
      if (yamlMap is Map && yamlMap['proxies'] is List) {
        final proxies = yamlMap['proxies'] as List;
        if (proxies.isNotEmpty && proxies[0] is Map) {
          final firstProxy = proxies[0] as Map;
          final name = firstProxy['name'];
          if (name != null && name.toString().isNotEmpty) {
            return 'Sub - $name';
          }
        }
      }
    } catch (e) {
      commonPrint.log('Failed to extract label from YAML: $e');
    }
    return null;
  }

  /// Show results
  void _showRecoveryResultMessage(
    List<Profile> profiles,
    bool extractedFromDatabase,
  ) {
    if (profiles.isEmpty) return;

    final hasEmptyUrl = profiles.any((p) => p.url.isEmpty);

    String message;
    if (extractedFromDatabase) {
      // Successfully extracted from database
      message = 'Restored ${profiles.length} subscriptions with URLs.';
    } else if (hasEmptyUrl) {
      // Partial recovery, missing URLs
      message =
          'Restored ${profiles.length} subscriptions.\n\n'
          'Warning: URLs not included. Edit subscriptions to add URLs for auto-update.';
    } else {
      // Complete recovery
      message = 'Restored ${profiles.length} subscriptions.';
    }

    globalState.showMessage(
      title: appLocalizations.recoverySuccess,
      message: TextSpan(text: message),
      cancelable: false,
    );
  }

  void _restoreProfiles(List<Profile> profiles) {
    final recoveryStrategy = _ref.read(
      appSettingProvider.select((state) => state.recoveryStrategy),
    );
    if (recoveryStrategy == RecoveryStrategy.override) {
      _ref.read(profilesProvider.notifier).value = profiles;
    } else {
      for (final profile in profiles) {
        _ref.read(profilesProvider.notifier).setProfile(profile);
      }
    }
  }

  void _ensureCurrentProfile(List<Profile> profiles) {
    final currentProfile = _ref.read(currentProfileProvider);
    if (currentProfile == null && profiles.isNotEmpty) {
      _ref.read(currentProfileIdProvider.notifier).value = profiles.first.id;
    }
  }

  /// Partial restore
  void _recoveryLimited(Config config, RecoveryOption recoveryOption) {
    final profiles = config.profiles;

    // Restore subscriptions
    _restoreProfiles(profiles);

    // Android: restore app list
    if (system.isAndroid) {
      _ref
          .read(vpnSettingProvider.notifier)
          .updateState(
            (state) =>
                state.copyWith(accessControl: config.vpnProps.accessControl),
          );
    }

    // Ensure current profile exists
    _ensureCurrentProfile(profiles);
  }

  /// Full restore
  void _recovery(Config config, RecoveryOption recoveryOption) {
    final profiles = config.profiles;

    // Restore subscriptions
    _restoreProfiles(profiles);

    final onlyProfiles = recoveryOption == RecoveryOption.onlyProfiles;
    if (!onlyProfiles) {
      // Restore settings

      // 1. Clash config
      if (system.isDesktop) {
        // Desktop: preserve current TUN state, avoid mobile backup override
        final currentTunEnable = _ref.read(patchClashConfigProvider).tun.enable;
        _ref.read(patchClashConfigProvider.notifier).value = config
            .patchClashConfig
            .copyWith
            .tun(enable: currentTunEnable);
      } else {
        // Mobile: restore directly
        _ref.read(patchClashConfigProvider.notifier).value =
            config.patchClashConfig;
      }

      // 2. App settings
      final backupAppSetting = config.appSetting;

      _ref.read(appSettingProvider.notifier).value = backupAppSetting.copyWith(
        mobileDashboardWidgets: backupAppSetting.mobileDashboardWidgets,
        desktopDashboardWidgets: backupAppSetting.desktopDashboardWidgets,
        dashboardWidgets: system.isAndroid
            ? backupAppSetting.mobileDashboardWidgets
            : backupAppSetting.desktopDashboardWidgets,
      );

      // 3. Restore current profile ID
      _ref.read(currentProfileIdProvider.notifier).value =
          config.currentProfileId;

      // 4. Restore WebDAV settings
      _ref.read(appDAVSettingProvider.notifier).value = config.dav;

      // 5. Restore theme settings
      _ref.read(themeSettingProvider.notifier).value = config.themeProps;

      // 6. Restore window settings (desktop only)
      if (system.isDesktop) {
        _ref.read(windowSettingProvider.notifier).value = config.windowProps;
      }

      // 7. VPN settings
      if (system.isAndroid) {
        final currentVpnProps = _ref.read(vpnSettingProvider);
        final hasBackupAccessControl =
            config.vpnProps.accessControl.enable ||
            config.vpnProps.accessControl.acceptList.isNotEmpty;
        _ref.read(vpnSettingProvider.notifier).value = config.vpnProps.copyWith(
          accessControl: hasBackupAccessControl
              ? config.vpnProps.accessControl
              : currentVpnProps.accessControl,
        );
      } else if (system.isDesktop) {
        // Desktop: restore network settings, preserve TUN state
        final currentVpnProps = _ref.read(vpnSettingProvider);
        _ref.read(networkSettingProvider.notifier).value = config.networkProps;

        // Only restore non-platform-specific VPN settings
        _ref.read(vpnSettingProvider.notifier).value = config.vpnProps.copyWith(
          enable: currentVpnProps.enable, // Preserve current TUN state
        );
      }

      // 8. Restore proxy style
      _ref.read(proxiesStyleSettingProvider.notifier).value =
          config.proxiesStyle;

      // 9. Restore DNS override settings
      _ref.read(overrideDnsProvider.notifier).value = config.overrideDns;

      // 10. Restore hotkey settings (desktop only)
      if (system.isDesktop) {
        _ref.read(hotKeyActionsProvider.notifier).value = config.hotKeyActions;
      }

      // 11. Restore script settings
      _ref.read(scriptStateProvider.notifier).value = config.scriptProps;
    }

    // Ensure current profile exists
    _ensureCurrentProfile(profiles);
  }



  Future<T?> safeRun<T>(
    FutureOr<T> Function() futureFunction, {
    String? title,
    bool needLoading = false,
    bool silence = true,
  }) async {
    try {
      if (needLoading) {
        _ref.read(loadingProvider.notifier).value = true;
      }
      final res = await futureFunction();
      return res;
    } on Object catch (e) {
      commonPrint.log(e.formatErrorLog);
      final errorMessage = e.formatError;
      if (needLoading) {
        _ref.read(loadingProvider.notifier).value = false;
      }
      if (silence) {
        globalState.showNotifier(errorMessage);
      } else {
        try {
          await globalState.showMessage(
            title: title ?? appLocalizations.tip,
            message: TextSpan(text: errorMessage),
            cancelable: false,
          );
        } catch (_) {
          globalState.showNotifier(errorMessage);
        }
      }
      return null;
    } finally {
      if (needLoading) {
        _ref.read(loadingProvider.notifier).value = false;
      }
    }
  }
}
