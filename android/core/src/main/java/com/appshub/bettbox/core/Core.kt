package com.appshub.bettbox.core

import android.util.Log
import java.net.InetSocketAddress

object Core {

    private external fun startTun(fd: Int, cb: TunInterface): Boolean
    private external fun suspend(suspended: Int)
    private external fun updateDns(dns: String)
    external fun stopTun()

    init {
        System.loadLibrary("core")
    }

    private fun parseInetSocketAddress(address: String): InetSocketAddress {
        val lastColonIndex = address.lastIndexOf(':')
        if (lastColonIndex == -1) {
            return InetSocketAddress(address, 0)
        }

        val host = address.substring(0, lastColonIndex).removeSurrounding("[", "]")
        val port = address.substring(lastColonIndex + 1).toIntOrNull() ?: 0

        return InetSocketAddress(host, port)
    }

    fun startTun(
        fd: Int,
        protect: (Int) -> Boolean,
        resolverProcess: (protocol: Int, source: InetSocketAddress, target: InetSocketAddress, uid: Int) -> String
    ): Boolean {
        return startTun(fd, object : TunInterface {
            override fun protect(fd: Int) {
                runCatching { protect(fd) }
                    .onFailure { Log.e("Core", "protect JNI callback error: ${it.message}") }
            }

            override fun resolverProcess(
                protocol: Int,
                source: String,
                target: String,
                uid: Int
            ): String = runCatching {
                resolverProcess(
                    protocol,
                    parseInetSocketAddress(source),
                    parseInetSocketAddress(target),
                    uid
                )
            }.onFailure {
                Log.e("Core", "resolverProcess JNI callback error: ${it.message}")
            }.getOrDefault("")
        })
    }

    fun suspended(value: Boolean) {
        runCatching {
            Log.d("Core", "suspended called with value: $value")
            suspend(if (value) 1 else 0)
            Log.d("Core", "suspend JNI call completed")
        }.onFailure {
            Log.e("Core", "Error calling suspend: ${it.message}", it)
        }
    }

    // 系统变更（WiFi ↔ 流量）产生的新 DNS 直接写进内核 systemResolver，
    // 不经 Dart 转发：service isolate 被杀时 Kotlin→FFI 链路仍然活着。
    fun setDns(dns: String) {
        runCatching { updateDns(dns) }
            .onFailure { Log.e("Core", "Error calling updateDns: ${it.message}", it) }
    }
}
