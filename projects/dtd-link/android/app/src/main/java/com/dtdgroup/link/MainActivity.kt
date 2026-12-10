package com.dtdgroup.link

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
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
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { DtdLinkScreen() }
    }
}

@Composable
private fun DtdLinkScreen() {
    val navy = Color(0xFF070D22)
    val cyan = Color(0xFF48DDF5)

    MaterialTheme {
        Surface(modifier = Modifier.fillMaxSize(), color = navy) {
            Column(
                modifier = Modifier.fillMaxSize().padding(24.dp),
                verticalArrangement = Arrangement.spacedBy(22.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("◈", color = cyan, fontSize = 32.sp, fontWeight = FontWeight.Bold)
                    Column(modifier = Modifier.padding(start = 12.dp)) {
                        Text("DTD LINK", color = Color.White, fontSize = 23.sp, fontWeight = FontWeight.Bold)
                        Text("CONNECT EVERYTHING", color = cyan, fontSize = 10.sp, letterSpacing = 2.sp)
                    }
                }
                Text("Your phone. Your Mac. One connection.", color = Color.White, fontSize = 25.sp, fontWeight = FontWeight.Bold)
                Surface(color = Color(0xFF111C38), shape = RoundedCornerShape(20.dp)) {
                    Column(
                        modifier = Modifier.fillMaxWidth().padding(22.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(14.dp)
                    ) {
                        Text("⌘", color = cyan, fontSize = 48.sp)
                        Text("Connect to your Mac", color = Color.White, fontSize = 19.sp, fontWeight = FontWeight.SemiBold)
                        Text(
                            "Secure QR pairing is planned for the next milestone. This foundation build is a UI preview and does not connect yet.",
                            color = Color(0xFFB7C2D9)
                        )
                        Button(
                            onClick = { },
                            enabled = false,
                            colors = ButtonDefaults.buttonColors(containerColor = cyan)
                        ) { Text("Pair a device") }
                    }
                }
                Spacer(modifier = Modifier.weight(1f))
                Text("A quality product of DTD Group", color = Color(0xFF8390AA), fontSize = 12.sp)
            }
        }
    }
}
