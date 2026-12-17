package com.otaketech.iot_signals

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.wifi.ScanResult
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import java.net.Inet4Address

/**
 * StreamHandler responsável por ler o sinal Wi-Fi no Android e enviar
 * eventos contínuos (Map) para o Flutter via EventChannel.
 */
class WifiSignalStreamHandler(
    private val context: Context,
) : EventChannel.StreamHandler {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val connectivityManager =
        context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager

    private var eventSink: EventChannel.EventSink? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var lastWifiInfo: WifiInfo? = null
    // Guardamos a última Network e NetworkCapabilities para ler IP local
    // (via LinkProperties) e validação de internet sem chamadas redundantes.
    private var lastNetwork: Network? = null
    private var lastCapabilities: NetworkCapabilities? = null
    private var pollingRunnable: Runnable? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        registerWifiCallback()
        startPolling()
    }

    override fun onCancel(arguments: Any?) {
        stopPolling()
        unregisterWifiCallback()
        lastWifiInfo = null
        lastNetwork = null
        lastCapabilities = null
        eventSink = null
    }

    private fun registerWifiCallback() {
        val request = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
            .build()

        // No Android 12+ (API 31), FLAG_INCLUDE_LOCATION_INFO permite receber
        // SSID/BSSID no WifiInfo quando a permissão de localização for concedida.
        val callback = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            object : ConnectivityManager.NetworkCallback(FLAG_INCLUDE_LOCATION_INFO) {
                override fun onCapabilitiesChanged(
                    network: Network,
                    networkCapabilities: NetworkCapabilities,
                ) {
                    val info = networkCapabilities.transportInfo as? WifiInfo ?: return
                    lastNetwork = network
                    lastCapabilities = networkCapabilities
                    lastWifiInfo = info
                    emitSignal(info)
                }

                override fun onLost(network: Network) {
                    lastWifiInfo = null
                    lastNetwork = null
                    lastCapabilities = null
                    // Notifica imediatamente o Flutter que a conexão Wi-Fi caiu,
                    // mantendo o EventChannel vivo para reconexão automática.
                    emitDisconnected()
                }
            }
        } else {
            object : ConnectivityManager.NetworkCallback() {
                override fun onCapabilitiesChanged(
                    network: Network,
                    networkCapabilities: NetworkCapabilities,
                ) {
                    lastNetwork = network
                    lastCapabilities = networkCapabilities
                    readLegacyWifiInfo()?.let { info ->
                        lastWifiInfo = info
                        emitSignal(info)
                    }
                }

                override fun onLost(network: Network) {
                    lastWifiInfo = null
                    lastNetwork = null
                    lastCapabilities = null
                    emitDisconnected()
                }
            }
        }

        networkCallback = callback
        connectivityManager.registerNetworkCallback(request, callback)
    }

    private fun unregisterWifiCallback() {
        networkCallback?.let { callback ->
            try {
                connectivityManager.unregisterNetworkCallback(callback)
            } catch (_: IllegalArgumentException) {
                // Callback já desregistrado; ignorar com segurança.
            }
        }
        networkCallback = null
    }

    /**
     * Emite a leitura a cada 1 segundo para alimentar o gráfico em tempo real,
     * mesmo quando o sistema não dispara onCapabilitiesChanged com frequência.
     */
    private fun startPolling() {
        val runnable = object : Runnable {
            override fun run() {
                val info = currentWifiInfo()
                if (info != null) {
                    emitSignal(info)
                } else {
                    // Sem Wi-Fi ativo (ex.: desligado na abertura do app):
                    // avisa o Flutter para não ficar preso em loading eterno.
                    emitDisconnected()
                }
                mainHandler.postDelayed(this, POLLING_INTERVAL_MS)
            }
        }
        pollingRunnable = runnable
        mainHandler.post(runnable)
    }

    private fun stopPolling() {
        pollingRunnable?.let { mainHandler.removeCallbacks(it) }
        pollingRunnable = null
    }

    private fun currentWifiInfo(): WifiInfo? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return lastWifiInfo
        }
        return readLegacyWifiInfo()
    }

    @Suppress("DEPRECATION")
    private fun readLegacyWifiInfo(): WifiInfo? {
        val wifiManager =
            context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
        return wifiManager?.connectionInfo?.takeIf {
            it.networkId != -1 && it.rssi != -127
        }
    }

    private fun emitSignal(info: WifiInfo) {
        val hasInternet =
            lastCapabilities?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true

        val payload = mapOf<String, Any?>(
            "connected" to true,
            "ssid" to sanitizeSsid(info.ssid),
            "bssid" to sanitizeBssid(info.bssid),
            "level" to info.rssi,
            "frequency" to info.frequency,
            "securityType" to mapSecurityType(info),
            // Velocidade atual do link em Mbps; -1 indica valor indisponível.
            "linkSpeedMbps" to info.linkSpeed.takeIf { it >= 0 },
            // Padrão Wi-Fi (Wi-Fi 4, 5, 6, 7) disponível no Android 11+ (API 30).
            "wifiStandard" to mapWifiStandard(info),
            // Endereço IPv4 local lido via LinkProperties da rede Wi-Fi ativa.
            "localIp" to readLocalIp(lastNetwork),
            // True quando o Android confirma conectividade real à internet.
            "hasInternet" to hasInternet,
            "timestamp" to System.currentTimeMillis(),
        )

        // EventSink.success precisa ser chamado sempre na Main Thread (UI Thread).
        mainHandler.post {
            eventSink?.success(payload)
        }
    }

    /**
     * Emite um evento explícito de desconexão mantendo o stream ativo,
     * permitindo retomada automática assim que o Wi-Fi voltar.
     */
    private fun emitDisconnected() {
        val payload = mapOf<String, Any?>(
            "connected" to false,
            "timestamp" to System.currentTimeMillis(),
        )
        mainHandler.post {
            eventSink?.success(payload)
        }
    }

    private fun sanitizeSsid(rawSsid: String?): String? {
        if (rawSsid.isNullOrBlank() || rawSsid == UNKNOWN_SSID) return null
        return rawSsid.removeSurrounding("\"")
    }

    private fun sanitizeBssid(rawBssid: String?): String? {
        if (rawBssid.isNullOrBlank() || rawBssid == MASKED_BSSID) return null
        return rawBssid
    }

    /**
     * Lê o primeiro endereço IPv4 não-loopback da interface Wi-Fi ativa
     * usando LinkProperties (não exige permissão de localização).
     */
    private fun readLocalIp(network: Network?): String? {
        val activeNetwork = network ?: connectivityManager.activeNetwork ?: return null
        val linkProperties = connectivityManager.getLinkProperties(activeNetwork) ?: return null
        return linkProperties.linkAddresses
            .map { it.address }
            .firstOrNull { it is Inet4Address && !it.isLoopbackAddress }
            ?.hostAddress
    }

    /**
     * Converte o código numérico de WifiInfo.wifiStandard (API 30+)
     * para o nome comercial legível (Wi-Fi 4, Wi-Fi 5, Wi-Fi 6, Wi-Fi 7).
     */
    private fun mapWifiStandard(info: WifiInfo): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null

        val standard = info.wifiStandard
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            standard == ScanResult.WIFI_STANDARD_11BE
        ) {
            return "Wi-Fi 7"
        }

        return when (standard) {
            ScanResult.WIFI_STANDARD_LEGACY -> "Legacy (a/b/g)"
            ScanResult.WIFI_STANDARD_11N -> "Wi-Fi 4"
            ScanResult.WIFI_STANDARD_11AC -> "Wi-Fi 5"
            ScanResult.WIFI_STANDARD_11AX -> "Wi-Fi 6"
            ScanResult.WIFI_STANDARD_11AD -> "WiGig (11ad)"
            else -> null
        }
    }

    private fun mapSecurityType(info: WifiInfo): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return "unknown"
        return when (info.currentSecurityType) {
            WifiInfo.SECURITY_TYPE_OPEN,
            WifiInfo.SECURITY_TYPE_OWE,
            -> "open"

            WifiInfo.SECURITY_TYPE_WEP -> "wpa"

            WifiInfo.SECURITY_TYPE_PSK,
            WifiInfo.SECURITY_TYPE_EAP,
            -> "wpa2"

            WifiInfo.SECURITY_TYPE_SAE,
            WifiInfo.SECURITY_TYPE_EAP_WPA3_ENTERPRISE,
            WifiInfo.SECURITY_TYPE_EAP_WPA3_ENTERPRISE_192_BIT,
            -> "wpa3"

            else -> "unknown"
        }
    }

    companion object {
        private const val POLLING_INTERVAL_MS = 1000L
        private const val UNKNOWN_SSID = "<unknown ssid>"
        private const val MASKED_BSSID = "02:00:00:00:00:00"
    }
}
