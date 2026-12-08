package com.carlink.app.flutter

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.carlink.app.R

/**
 * Fork: "Voltar" over the Compose Home's top-left corner while it was opened from the Flutter Home.
 * A car-size target (76 dp high), in the Flutter Home's blue so it reads as the way back.
 */
@Composable
fun BackToFlutterButton(onClick: () -> Unit) {
    Row(
        Modifier
            .windowInsetsPadding(WindowInsets.safeDrawing)
            .padding(start = 12.dp, top = 8.dp)
            .heightIn(min = 76.dp)
            .clip(RoundedCornerShape(18.dp))
            .background(Color(0xFF2F7BFF))
            .clickable(role = Role.Button, onClick = onClick)
            .padding(horizontal = 24.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Text("‹", color = Color.White, fontSize = 34.sp, fontWeight = FontWeight.Bold)
        Text(stringResource(R.string.carlink_flutter_back), color = Color.White, fontSize = 24.sp, fontWeight = FontWeight.SemiBold)
    }
}
