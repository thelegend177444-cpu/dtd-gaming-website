package com.dtdgaming.futurelink

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Color
import android.net.Uri
import android.net.wifi.p2p.WifiP2pDevice
import android.net.wifi.p2p.WifiP2pManager
import android.os.Build
import android.os.Bundle
import android.webkit.JavascriptInterface
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : Activity() {
    private lateinit var webView: WebView
    private lateinit var wifiManager: WifiP2pManager
    private lateinit var wifiChannel: WifiP2pManager.Channel
    private var fileCallback: ValueCallback<Array<Uri>>? = null
    private var receiverRegistered = false
    private val fileRequestCode = 7204
    private val permissionRequestCode = 4102

    private val wifiReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                WifiP2pManager.WIFI_P2P_STATE_CHANGED_ACTION -> {
                    val enabled = intent.getIntExtra(WifiP2pManager.EXTRA_WIFI_STATE, -1) == WifiP2pManager.WIFI_P2P_STATE_ENABLED
                    publishDiscovery(if (enabled) "Wi-Fi Direct is ready. Searching for nearby peers…" else "Turn on Wi-Fi to discover nearby devices.", JSONArray())
                }
                WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION -> requestPeers()
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.rgb(7, 17, 31)
        window.navigationBarColor = Color.rgb(7, 17, 31)

        wifiManager = getSystemService(Context.WIFI_P2P_SERVICE) as WifiP2pManager
        wifiChannel = wifiManager.initialize(this, mainLooper, null)

        webView = WebView(this).apply {
            setBackgroundColor(Color.rgb(7, 17, 31))
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.allowFileAccess = true
            settings.allowContentAccess = true
            settings.allowFileAccessFromFileURLs = false
            settings.allowUniversalAccessFromFileURLs = false
            settings.mediaPlaybackRequiresUserGesture = true
            addJavascriptInterface(DtdBridge(), "DtdBridge")
            webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                    return request.url.scheme != "file"
                }
            }
            webChromeClient = object : WebChromeClient() {
                override fun onShowFileChooser(view: WebView, callback: ValueCallback<Array<Uri>>, params: FileChooserParams): Boolean {
                    fileCallback?.onReceiveValue(null)
                    fileCallback = callback
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                        putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                    }
                    return try {
                        startActivityForResult(intent, fileRequestCode)
                        true
                    } catch (_: Exception) {
                        fileCallback = null
                        false
                    }
                }
            }
        }
        setContentView(FrameLayout(this).apply {
            setBackgroundColor(Color.rgb(7, 17, 31))
            addView(webView, FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            ))
        })
        webView.loadUrl("file:///android_asset/index.html")
    }

    inner class DtdBridge {
        @JavascriptInterface
        fun discoverPeers() {
            runOnUiThread { ensureDiscoveryPermission() }
        }
    }

    private fun requiredPermissions(): Array<String> =
        if (Build.VERSION.SDK_INT >= 33) arrayOf(Manifest.permission.NEARBY_WIFI_DEVICES)
        else arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)

    private fun ensureDiscoveryPermission() {
        val missing = requiredPermissions().filter { checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
        if (missing.isNotEmpty()) requestPermissions(missing.toTypedArray(), permissionRequestCode) else discoverPeers()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequestCode) {
            if (grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }) discoverPeers()
            else publishDiscovery("Nearby devices permission is required for Wi-Fi Direct discovery.", JSONArray())
        }
    }

    @Suppress("MissingPermission")
    private fun discoverPeers() {
        publishDiscovery("Searching for nearby Wi-Fi Direct devices…", JSONArray())
        wifiManager.discoverPeers(wifiChannel, object : WifiP2pManager.ActionListener {
            override fun onSuccess() { publishDiscovery("Discovery started. Keep nearby devices discoverable.", JSONArray()) }
            override fun onFailure(reason: Int) { publishDiscovery("Discovery could not start (code $reason). Check Wi-Fi and device support.", JSONArray()) }
        })
    }

    @Suppress("MissingPermission")
    private fun requestPeers() {
        wifiManager.requestPeers(wifiChannel) { peerList ->
            val peers = JSONArray()
            peerList.deviceList.forEach { device ->
                val state = when (device.status) {
                    WifiP2pDevice.AVAILABLE -> "Available"
                    WifiP2pDevice.INVITED -> "Invited"
                    WifiP2pDevice.CONNECTED -> "Connected"
                    WifiP2pDevice.FAILED -> "Failed"
                    else -> "Unavailable"
                }
                peers.put(JSONObject().put("name", device.deviceName.ifBlank { "Wi-Fi Direct device" }).put("status", state))
            }
            publishDiscovery(if (peers.length() == 0) "No nearby peers found. Keep the Mac/peer discoverable and scan again." else "${peers.length()} nearby device(s) found.", peers)
        }
    }

    private fun publishDiscovery(status: String, peers: JSONArray) {
        if (!::webView.isInitialized) return
        val safeStatus = JSONObject.quote(status)
        runOnUiThread { webView.evaluateJavascript("window.dtdDiscoveryUpdate($safeStatus,$peers)", null) }
    }

    override fun onResume() {
        super.onResume()
        val filter = IntentFilter().apply {
            addAction(WifiP2pManager.WIFI_P2P_STATE_CHANGED_ACTION)
            addAction(WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION)
            addAction(WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION)
        }
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(wifiReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        else registerReceiver(wifiReceiver, filter)
        receiverRegistered = true
    }

    override fun onPause() {
        if (receiverRegistered) {
            unregisterReceiver(wifiReceiver)
            receiverRegistered = false
        }
        super.onPause()
    }

    @Deprecated("Deprecated Android result callback retained for compatibility")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != fileRequestCode) return
        val result = if (resultCode == RESULT_OK && data != null) {
            val clip = data.clipData
            when {
                clip != null -> Array(clip.itemCount) { i -> clip.getItemAt(i).uri }
                data.data != null -> arrayOf(data.data!!)
                else -> null
            }
        } else null
        fileCallback?.onReceiveValue(result)
        fileCallback = null
    }

    override fun onBackPressed() {
        if (::webView.isInitialized && webView.canGoBack()) webView.goBack() else super.onBackPressed()
    }

    override fun onDestroy() {
        fileCallback?.onReceiveValue(null)
        fileCallback = null
        if (::webView.isInitialized) {
            webView.stopLoading()
            webView.destroy()
        }
        super.onDestroy()
    }
}