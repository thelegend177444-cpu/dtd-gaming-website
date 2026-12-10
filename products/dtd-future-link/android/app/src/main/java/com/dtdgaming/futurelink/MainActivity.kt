package com.dtdgaming.futurelink

import android.app.Activity
import android.os.Bundle
import android.graphics.Color
import android.view.Gravity
import android.widget.*
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import kotlin.concurrent.thread

class MainActivity : Activity() {
    @Volatile private var running = false
    private var worker: Thread? = null\n    private var multicastLock: android.net.wifi.WifiManager.MulticastLock? = null
    private lateinit var status: TextView
    private lateinit var start: Button
    private val port = 39871

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.rgb(5, 11, 24)
        window.navigationBarColor = Color.rgb(5, 11, 24)
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(28, 50, 28, 28); setBackgroundColor(Color.rgb(5, 11, 24)) }
        val title = TextView(this).apply { text = "DTD FUTURE LINK"; textSize = 24f; setTextColor(Color.rgb(150, 235, 255)); gravity = Gravity.CENTER }
        val sub = TextView(this).apply { text = "DTD GAMING · LOCAL DEVICE LINK"; textSize = 11f; setTextColor(Color.LTGRAY); gravity = Gravity.CENTER; setPadding(0, 12, 0, 40) }
        status = TextView(this).apply { text = "Discovery is stopped. Connect this phone and your computer to the same Wi-Fi network."; textSize = 15f; setTextColor(Color.WHITE); gravity = Gravity.CENTER; setPadding(0, 20, 0, 30) }
        start = Button(this).apply { text = "Start local discovery"; setOnClickListener { if (running) stopDiscovery() else startDiscovery() } }
        val note = TextView(this).apply { text = "LOCAL NETWORK ONLY\nThis preview discovers nearby DTD desktop apps. Pairing and file transfer are not enabled yet."; textSize = 12f; setTextColor(Color.LTGRAY); gravity = Gravity.CENTER; setPadding(0, 50, 0, 0) }
        root.addView(title); root.addView(sub); root.addView(status); root.addView(start); root.addView(note)
        setContentView(root)
    }

    private fun startDiscovery() {
        if (running) return
        running = true; start.text = "Stop discovery"; status.text = "Listening for DTD desktops on your local Wi-Fi…";\n        val wifi = applicationContext.getSystemService(WIFI_SERVICE) as android.net.wifi.WifiManager\n        multicastLock = wifi.createMulticastLock("dtd-future-link-discovery").apply { setReferenceCounted(false); acquire() }
        worker = thread(name = "dtd-local-discovery") {
            try {
                DatagramSocket(port).use { socket ->
                    socket.broadcast = true
                    socket.soTimeout = 1000
                    val buffer = ByteArray(1024)
                    while (running) {
                        try {
                            val packet = DatagramPacket(buffer, buffer.size)
                            socket.receive(packet)
                            val message = String(packet.data, 0, packet.length)
                            if (message.startsWith("DTD_FL_DISCOVER|v1|desktop|")) {
                                val reply = "DTD_FL_DEVICE|v1|android|${android.os.Build.MODEL.replace("|", "-")}"
                                val bytes = reply.toByteArray()
                                socket.send(DatagramPacket(bytes, bytes.size, packet.address, packet.port))
                                runOnUiThread { status.text = "DTD desktop discovered: ${packet.address.hostAddress}\nDiscovery response sent. Pairing is not yet enabled." }
                            }
                        } catch (_: java.net.SocketTimeoutException) { }
                    }
                }
            } catch (e: Exception) { runOnUiThread { status.text = "Could not listen on local network: ${e.message}" } }
        }
    }

    private fun stopDiscovery() { running = false; worker?.interrupt(); multicastLock?.let { if (it.isHeld) it.release() }; multicastLock = null; start.text = "Start local discovery"; status.text = "Discovery stopped." }
    override fun onDestroy() { stopDiscovery(); super.onDestroy() }
}
