package com.dtdgroup.link

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder\nimport java.io.File

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { DtdLinkScreen { uri, host, code -> uploadFile(uri, host, code) } }
    }

    private suspend fun uploadFile(uri: Uri, host: String, code: String): String = withContext(Dispatchers.IO) {
        val cleanHost = host.trim().removePrefix("http://").removePrefix("https://").trimEnd('/')
        require(cleanHost.isNotBlank()) { "Enter your Mac IP address." }
        require(code.matches(Regex("\\d{6}"))) { "Pairing code must be 6 digits." }
        val name = queryName(uri)
        val temp = File.createTempFile("dtd-link-", ".upload", cacheDir)
        try {
            contentResolver.openInputStream(uri)?.use { input -> temp.outputStream().use { output -> input.copyTo(output) } }
                ?: error("Could not open selected file.")
            require(temp.length() <= 100L * 1024 * 1024) { "File exceeds the 100 MB first-release limit." }
            val connection = (URL("http://$cleanHost:45821/upload").openConnection() as HttpURLConnection).apply {
                requestMethod = "POST"
                connectTimeout = 8000
                readTimeout = 60000
                doOutput = true
                setFixedLengthStreamingMode(temp.length())
                setRequestProperty("Content-Type", "application/octet-stream")
                setRequestProperty("X-DTD-Pair-Code", code)
                setRequestProperty("X-File-Name", URLEncoder.encode(name, "UTF-8"))
                setRequestProperty("Connection", "close")
            }
            try {
                temp.inputStream().use { input ->
                    connection.outputStream.use { output -> input.copyTo(output) }
                }
                val responseCode = connection.responseCode
                val response = (if (responseCode in 200..299) connection.inputStream else connection.errorStream)
                    ?.bufferedReader()?.use { it.readText() }.orEmpty()
                if (responseCode !in 200..299) error("Mac rejected transfer ($responseCode): $response")
                "Sent $name to your Mac."
            } finally {
                connection.disconnect()
            }
        } finally {
            temp.delete()
        }
    }

    private fun queryName(uri: Uri): String {
        var name = "shared-file"
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val index = cursor.getColumnIndex(android.provider.OpenableColumns.DISPLAY_NAME)
            if (index >= 0 && cursor.moveToFirst()) name = cursor.getString(index) ?: name
        }
        return name
    }
}

@Composable
private fun DtdLinkScreen(onUpload: suspend (Uri, String, String) -> String) {
    val navy = Color(0xFF070D22)
    val cyan = Color(0xFF48DDF5)
    var host by remember { mutableStateOf("") }
    var code by remember { mutableStateOf("") }
    var message by remember { mutableStateOf("Connect your Mac and phone to the same Wi-Fi.") }
    var sending by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    var pendingUri by remember { mutableStateOf<Uri?>(null) }
    val picker = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        pendingUri = uri
        if (uri != null) {
            scope.launch {
                sending = true
                message = "Sending file…"
                try { message = onUpload(uri, host, code) }
                catch (e: Exception) { message = e.message ?: "Transfer failed." }
                finally { sending = false }
            }
        }
    }

    MaterialTheme {
        Surface(modifier = Modifier.fillMaxSize(), color = navy) {
            Column(
                modifier = Modifier.fillMaxSize().padding(24.dp),
                verticalArrangement = Arrangement.spacedBy(18.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("◈", color = cyan, fontSize = 32.sp, fontWeight = FontWeight.Bold)
                    Column(modifier = Modifier.padding(start = 12.dp)) {
                        Text("DTD LINK", color = Color.White, fontSize = 23.sp, fontWeight = FontWeight.Bold)
                        Text("CONNECT EVERYTHING", color = cyan, fontSize = 10.sp, letterSpacing = 2.sp)
                    }
                }
                Text("Send files to your Mac", color = Color.White, fontSize = 25.sp, fontWeight = FontWeight.Bold)
                Surface(color = Color(0xFF111C38), shape = RoundedCornerShape(20.dp)) {
                    Column(
                        modifier = Modifier.fillMaxWidth().padding(20.dp),
                        verticalArrangement = Arrangement.spacedBy(14.dp)
                    ) {
                        OutlinedTextField(
                            value = host, onValueChange = { host = it },
                            label = { Text("Mac IP address") }, singleLine = true,
                            modifier = Modifier.fillMaxWidth(),
                            placeholder = { Text("192.168.1.10") }
                        )
                        OutlinedTextField(
                            value = code, onValueChange = { if (it.length <= 6 && it.all(Char::isDigit)) code = it },
                            label = { Text("6-digit pairing code") }, singleLine = true,
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword),
                            modifier = Modifier.fillMaxWidth()
                        )
                        Button(
                            onClick = { picker.launch(arrayOf("*/*")) },
                            enabled = !sending && host.isNotBlank() && code.length == 6,
                            modifier = Modifier.fillMaxWidth(),
                            colors = ButtonDefaults.buttonColors(containerColor = cyan, contentColor = navy)
                        ) { Text(if (sending) "Sending…" else "Choose file and send") }
                        Text(message, color = Color(0xFFB7C2D9), fontSize = 13.sp)
                    }
                }
                Spacer(modifier = Modifier.weight(1f))
                Text("First release: Android → Mac on the same Wi-Fi. Max 100 MB per file.", color = Color(0xFF8390AA), fontSize = 12.sp)
                Text("A quality product of DTD Group", color = Color(0xFF8390AA), fontSize = 12.sp)
            }
        }
    }
}
