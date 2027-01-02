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
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.math.BigInteger
import java.security.KeyPairGenerator
import java.security.spec.ECPublicKeySpec
import java.security.spec.ECPoint
import java.security.spec.ECParameterSpec
import java.security.KeyFactory
import java.security.AlgorithmParameters
import java.security.KeyStore
import java.security.MessageDigest
import java.security.Signature
import java.security.spec.ECGenParameterSpec
import java.security.interfaces.ECPublicKey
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
    private val identityAlias = "dtd-future-link-device-identity-p256-v1"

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
                    // The JavaScript bridge is privileged. Only packaged Android assets
                    // may navigate inside this WebView; arbitrary file/content/network
                    // pages must never inherit access to DtdBridge.
                    val uri = request.url
                    val isPackagedAsset = uri.scheme == "file" &&
                        uri.host == "android_asset" &&
                        uri.path?.startsWith("/") == true
                    return !isPackagedAsset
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
        fun getCapabilityManifest(): String {
            val entries = arrayOf(
                arrayOf("device_identity", "security", "available", "Android Keystore P-256 identity is present; mutual trust pairing is not implemented."),
                arrayOf("nearby_discovery", "connectivity", "permission_required", "Wi-Fi Direct peer discovery requires runtime permission and does not authenticate or connect peers."),
                arrayOf("mutual_pairing", "security", "planned", "Mutual transcript authentication, user confirmation and trusted-device persistence are not implemented."),
                arrayOf("encrypted_sessions", "security", "planned", "No authenticated encrypted peer session is implemented yet."),
                arrayOf("auto_reconnect", "connectivity", "planned", "Trusted-peer reconnect and revocation are not implemented."),
                arrayOf("file_transfer", "sharing", "planned", "The file picker is local UI only; no peer transfer service is active."),
                arrayOf("transfer_resume", "sharing", "planned", "Chunk resume, integrity verification and transfer history are not implemented."),
                arrayOf("folder_sharing", "sharing", "planned", "Scoped folder grants and remote browsing are not implemented."),
                arrayOf("clipboard_sync", "productivity", "planned", "Clipboard synchronization is not implemented."),
                arrayOf("mesh_sessions", "connectivity", "planned", "Multi-device sessions and routing are not implemented."),
                arrayOf("keyboard_mouse", "control", "planned", "Cross-device input and emergency stop are not implemented."),
                arrayOf("screen_streaming", "media", "planned", "Screen capture, consent flow and streaming transport are not implemented."),
                arrayOf("remote_apps", "control", "planned", "Remote application/window streaming is not implemented."),
                arrayOf("phone_notifications", "phone", "planned", "Notification access and per-app permissions are not implemented."),
                arrayOf("calls_messages", "phone", "planned", "Call and messaging integrations require platform permissions and are not implemented."),
                arrayOf("camera_microphone", "media", "planned", "Camera and microphone sharing with explicit capture consent are not implemented."),
                arrayOf("plugins", "extensions", "planned", "A permissioned extension runtime and package verification are not implemented."),
                arrayOf("terminal_wol", "power", "planned", "Terminal integration and Wake-on-LAN are not implemented.")
            )
            val capabilities = JSONArray()
            entries.forEach { item ->
                capabilities.put(JSONObject()
                    .put("id", item[0])
                    .put("group", item[1])
                    .put("state", item[2])
                    .put("detail", item[3]))
            }
            return JSONObject()
                .put("protocol_version", 1)
                .put("platform", "android")
                .put("capabilities", capabilities)
                .toString()
        }

        @JavascriptInterface
        fun getDeviceIdentity(): String = try {
            val identity = loadOrCreateIdentity()
            JSONObject()
                .put("device_id", identity.first)
                .put("public_key_hex", identity.second)
                .put("algorithm", "ECDSA-P256-SHA256")
                .put("provider", "Android Keystore")
                .toString()
        } catch (error: Exception) {
            JSONObject().put("error", error.message ?: "Secure identity unavailable").toString()
        }

        @JavascriptInterface
        fun signPairingChallenge(challengeHex: String): String = try {
            val challenge = decodeHex(challengeHex)
            require(challenge.size in 32..256) { "Pairing challenge must contain 32 to 256 bytes." }
            val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            val privateKey = store.getKey(identityAlias, null) as java.security.PrivateKey
            val signer = Signature.getInstance("SHA256withECDSA")
            signer.initSign(privateKey)
            signer.update(challenge)
            encodeHex(derSignatureToRaw(signer.sign()))
        } catch (error: Exception) {
            JSONObject().put("error", error.message ?: "Could not sign pairing challenge").toString()
        }

        @JavascriptInterface
        fun verifyPeerSignature(publicKeyHex: String, challengeHex: String, signatureHex: String): Boolean = try {
            require(publicKeyHex.length == 130) { "Peer public key must be a 65-byte uncompressed P-256 point." }
            require(signatureHex.length == 128) { "P-256 signature must contain exactly 64 bytes." }
            val encoded = decodeHex(publicKeyHex)
            require(encoded.size == 65 && encoded[0] == 0x04.toByte()) { "Peer public key must be an uncompressed P-256 point." }
            val params = AlgorithmParameters.getInstance("EC").apply {
                init(ECGenParameterSpec("secp256r1"))
            }.getParameterSpec(ECParameterSpec::class.java)
            val point = ECPoint(BigInteger(1, encoded.copyOfRange(1, 33)), BigInteger(1, encoded.copyOfRange(33, 65)))
            val publicKey = KeyFactory.getInstance("EC").generatePublic(ECPublicKeySpec(point, params))
            val challenge = decodeHex(challengeHex)
            require(challenge.size in 32..256) { "Pairing challenge must contain 32 to 256 bytes." }
            val signature = decodeHex(signatureHex)
            require(signature.size == 64) { "P-256 signature must contain 64 bytes." }
            val verifier = Signature.getInstance("SHA256withECDSA")
            verifier.initVerify(publicKey)
            verifier.update(challenge)
            verifier.verify(rawSignatureToDer(signature))
        } catch (_: Exception) { false }

        @JavascriptInterface
        fun discoverPeers() {
            runOnUiThread { ensureDiscoveryPermission() }
        }
    }


    private fun loadOrCreateIdentity(): Pair<String, String> {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        if (!store.containsAlias(identityAlias)) {
            val generator = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore")
            val spec = KeyGenParameterSpec.Builder(
                identityAlias,
                KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_VERIFY
            )
                .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
                .setDigests(KeyProperties.DIGEST_SHA256)
                .setUserAuthenticationRequired(false)
                .build()
            generator.initialize(spec)
            generator.generateKeyPair()
        }
        val certificate = store.getCertificate(identityAlias)
            ?: throw IllegalStateException("Android Keystore identity certificate is missing.")
        val publicKey = certificate.publicKey as ECPublicKey
        val point = byteArrayOf(0x04) + fixedUnsigned(publicKey.w.affineX, 32) + fixedUnsigned(publicKey.w.affineY, 32)
        val fingerprint = MessageDigest.getInstance("SHA-256").digest(point).copyOfRange(0, 16)
        return Pair(encodeHex(fingerprint), encodeHex(point))
    }

    private fun fixedUnsigned(value: BigInteger, size: Int): ByteArray {
        val raw = value.toByteArray().let { if (it.size > size && it[0] == 0.toByte()) it.copyOfRange(1, it.size) else it }
        require(raw.size <= size) { "Unexpected EC public key coordinate size." }
        return ByteArray(size - raw.size) + raw
    }

    private fun decodeHex(value: String): ByteArray {
        // Match the desktop bridge: reject oversized data before allocating.
        require(value.length <= 512) { "Hex input exceeds the 256-byte limit." }
        require(value.length % 2 == 0) { "Invalid hex input length." }
        return value.chunked(2).map { it.toInt(16).toByte() }.toByteArray()
    }

    private fun encodeHex(value: ByteArray): String = value.joinToString("") { "%02x".format(it.toInt() and 0xff) }

    private fun rawSignatureToDer(raw: ByteArray): ByteArray {
        require(raw.size == 64) { "P-256 signature must contain 64 bytes." }
        fun integerPart(bytes: ByteArray): ByteArray {
            var first = 0
            while (first < bytes.size - 1 && bytes[first] == 0.toByte()) first++
            val value = bytes.copyOfRange(first, bytes.size)
            return if ((value[0].toInt() and 0x80) != 0) byteArrayOf(0) + value else value
        }
        val r = integerPart(raw.copyOfRange(0, 32))
        val s = integerPart(raw.copyOfRange(32, 64))
        val body = byteArrayOf(0x02, r.size.toByte()) + r + byteArrayOf(0x02, s.size.toByte()) + s
        return byteArrayOf(0x30, body.size.toByte()) + body
    }

    private fun derSignatureToRaw(der: ByteArray): ByteArray {
        require(der.size >= 8 && der[0] == 0x30.toByte()) { "Invalid ECDSA signature." }
        var offset = 2
        require(der[offset++] == 0x02.toByte()) { "Invalid ECDSA signature R." }
        val rLength = der[offset++].toInt() and 0xff
        val r = der.copyOfRange(offset, offset + rLength)
        offset += rLength
        require(der[offset++] == 0x02.toByte()) { "Invalid ECDSA signature S." }
        val sLength = der[offset++].toInt() and 0xff
        val s = der.copyOfRange(offset, offset + sLength)
        return fixedUnsigned(BigInteger(1, r), 32) + fixedUnsigned(BigInteger(1, s), 32)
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