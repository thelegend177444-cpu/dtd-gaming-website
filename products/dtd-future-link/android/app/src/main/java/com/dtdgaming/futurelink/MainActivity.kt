package com.dtdgaming.futurelink

import android.Manifest
import android.app.Activity
import android.app.AlertDialog
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.wifi.p2p.WifiP2pConfig
import android.net.wifi.p2p.WifiP2pDevice
import android.net.wifi.p2p.WifiP2pManager
import android.os.Build
import android.os.Bundle
import android.graphics.Color
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

class MainActivity : Activity() {
    private lateinit var manager: WifiP2pManager
    private lateinit var channel: WifiP2pManager.Channel
    private lateinit var status: TextView
    private lateinit var peersContainer: LinearLayout
    private var receiverRegistered = false
    private val permissionRequest = 4102

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                WifiP2pManager.WIFI_P2P_STATE_CHANGED_ACTION -> {
                    val enabled = intent.getIntExtra(WifiP2pManager.EXTRA_WIFI_STATE, -1) == WifiP2pManager.WIFI_P2P_STATE_ENABLED
                    status.text = if (enabled) "Wi-Fi Direct is available. Search for nearby peers." else "Turn on Wi-Fi to use Wi-Fi Direct."
                }
                WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION -> requestPeers()
                WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION -> requestConnectionInfo()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.rgb(5, 11, 24)
        window.navigationBarColor = Color.rgb(5, 11, 24)
        manager = getSystemService(Context.WIFI_P2P_SERVICE) as WifiP2pManager
        channel = manager.initialize(this, mainLooper, null)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(28, 42, 28, 24)
            setBackgroundColor(Color.rgb(5, 11, 24))
        }
        val title = TextView(this).apply { text = "DTD FUTURE LINK"; textSize = 25f; setTextColor(Color.rgb(150, 235, 255)); gravity = Gravity.CENTER }
        val subtitle = TextView(this).apply { text = "DTD GAMING · WI-FI DIRECT"; textSize = 12f; setTextColor(Color.LTGRAY); gravity = Gravity.CENTER; setPadding(0, 10, 0, 30) }
        status = TextView(this).apply { text = "Ready to discover nearby Wi-Fi Direct devices."; textSize = 15f; setTextColor(Color.WHITE); gravity = Gravity.CENTER; setPadding(0, 18, 0, 24) }
        val actions = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER }
        actions.addView(Button(this).apply { text = "Find nearby"; setOnClickListener { ensurePermissionsAndDiscover() } })
        actions.addView(Button(this).apply { text = "Disconnect"; setOnClickListener { disconnectPeer() } })
        peersContainer = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(4, 22, 4, 20) }
        val note = TextView(this).apply { text = "DIRECT PEER-TO-PEER · NO ROUTER OR CLOUD REQUIRED\nSelect a discovered device to request a Wi-Fi Direct connection. App-level QR verification and encrypted file transfer are still under development."; textSize = 12f; setTextColor(Color.LTGRAY); gravity = Gravity.CENTER; setPadding(0, 22, 0, 0) }
        root.addView(title); root.addView(subtitle); root.addView(status); root.addView(actions); root.addView(peersContainer); root.addView(note)
        setContentView(ScrollView(this).apply { addView(root) })
    }

    override fun onResume() {
        super.onResume()
        val filter = IntentFilter().apply {
            addAction(WifiP2pManager.WIFI_P2P_STATE_CHANGED_ACTION)
            addAction(WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION)
            addAction(WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION)
            addAction(WifiP2pManager.WIFI_P2P_THIS_DEVICE_CHANGED_ACTION)
        }
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        else registerReceiver(receiver, filter)
        receiverRegistered = true
    }

    override fun onPause() {
        if (receiverRegistered) { unregisterReceiver(receiver); receiverRegistered = false }
        super.onPause()
    }

    private fun requiredPermissions(): Array<String> =
        if (Build.VERSION.SDK_INT >= 33) arrayOf(Manifest.permission.NEARBY_WIFI_DEVICES)
        else arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)

    private fun ensurePermissionsAndDiscover() {
        val missing = requiredPermissions().filter { checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
        if (missing.isNotEmpty()) requestPermissions(missing.toTypedArray(), permissionRequest) else discover()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequest && grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }) discover()
        else if (requestCode == permissionRequest) status.text = "Nearby devices permission is required for Wi-Fi Direct."
    }

    @Suppress("MissingPermission")
    private fun discover() {
        status.text = "Searching for nearby Wi-Fi Direct peers…"
        peersContainer.removeAllViews()
        manager.discoverPeers(channel, object : WifiP2pManager.ActionListener {
            override fun onSuccess() { status.text = "Wi-Fi Direct discovery started." }
            override fun onFailure(reason: Int) { status.text = "Discovery could not start (code $reason). Check Wi-Fi and device support." }
        })
    }

    @Suppress("MissingPermission")
    private fun requestPeers() {
        manager.requestPeers(channel) { peers ->
            val list = peers.deviceList.toList()
            peersContainer.removeAllViews()
            if (list.isEmpty()) {
                peersContainer.addView(TextView(this).apply { text = "No Wi-Fi Direct peers found. Keep nearby devices discoverable and scan again."; setTextColor(Color.WHITE) })
            } else {
                list.forEach { device ->
                    val state = when (device.status) {
                        WifiP2pDevice.AVAILABLE -> "Available"
                        WifiP2pDevice.INVITED -> "Invited"
                        WifiP2pDevice.CONNECTED -> "Connected"
                        WifiP2pDevice.FAILED -> "Failed"
                        else -> "Unavailable"
                    }
                    val item = Button(this).apply {
                        text = "${device.deviceName} · $state\nTap to request direct connection"
                        isAllCaps = false
                        setOnClickListener { confirmAndConnect(device) }
                    }
                    peersContainer.addView(item)
                }
            }
            status.text = "${list.size} Wi-Fi Direct peer(s) found."
        }
    }

    private fun confirmAndConnect(device: WifiP2pDevice) {
        AlertDialog.Builder(this)
            .setTitle("Connect to ${device.deviceName}?")
            .setMessage("Android will request a Wi-Fi Direct peer connection. Only continue if you recognize this device. This is network-level connection, not yet the app's cryptographic trust pairing.")
            .setNegativeButton("Cancel", null)
            .setPositiveButton("Connect") { _, _ -> connectPeer(device) }
            .show()
    }

    @Suppress("MissingPermission")
    private fun connectPeer(device: WifiP2pDevice) {
        status.text = "Requesting connection to ${device.deviceName}…"
        val config = WifiP2pConfig().apply { deviceAddress = device.deviceAddress }
        manager.connect(channel, config, object : WifiP2pManager.ActionListener {
            override fun onSuccess() { status.text = "Connection request sent. Waiting for peer approval…" }
            override fun onFailure(reason: Int) { status.text = "Connection request failed (code $reason)." }
        })
    }

    @Suppress("MissingPermission")
    private fun disconnectPeer() {
        manager.removeGroup(channel, object : WifiP2pManager.ActionListener {
            override fun onSuccess() { status.text = "Wi-Fi Direct group disconnected." }
            override fun onFailure(reason: Int) { status.text = "Disconnect failed or no active group (code $reason)." }
        })
    }

    @Suppress("MissingPermission")
    private fun requestConnectionInfo() {
        manager.requestConnectionInfo(channel) { info ->
            if (info.groupFormed) {
                status.text = if (info.isGroupOwner) "Wi-Fi Direct link active. This phone is group owner." else "Wi-Fi Direct link active. Group owner: ${info.groupOwnerAddress?.hostAddress ?: "connected"}"
            } else {
                status.text = "No active Wi-Fi Direct group."
            }
        }
    }
}
