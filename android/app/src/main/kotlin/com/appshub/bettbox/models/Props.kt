package com.appshub.bettbox.models

import java.net.InetAddress

enum class AccessControlMode {
    acceptSelected,
}

data class AccessControl(
    val enable: Boolean,
    val mode: AccessControlMode,
    val acceptList: List<String>,
)

data class CIDR(val address: InetAddress, val prefixLength: Int)

data class VpnOptions(
    val enable: Boolean,
    val port: Int,
    val accessControl: AccessControl,
    val allowBypass: Boolean,
    val systemProxy: Boolean,
    val bypassDomain: List<String>,
    val routeAddress: List<String>,
    val routeMode: String = "config",
    val ipv4Address: String,
    val ipv6Address: String,
    val dnsServerAddress: String,
    val dozeSuspend: Boolean = false,
    val mtu: Int = 4064,
    /// 内核 TUN 栈：`Mips`/`GVisor`/`System`/`Mixed`（取自内核 `getAndroidVpnOptions`）。
    /// 只有用户态栈能把本应用安全排除在 VPN 外，见 `BettboxVpnService.start()`。
    val stack: String = "",
)

data class StartForegroundParams(
    val title: String,
    val content: String,
)