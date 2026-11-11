package com.example.mobile_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Telephony
import androidx.core.app.NotificationCompat
import java.util.regex.Pattern

class SmsReceiver : BroadcastReceiver() {

    companion object {
        const val CHANNEL_ID = "scanphish_realtime_alerts"
        const val CHANNEL_NAME = "ScanPhish Real-Time Threat Alerts"
        private const val URL_REGEX = "(https?://[a-zA-Z0-9.-]+(?:/[a-zA-Z0-9&%_.~#=?-]*)?|www\\.[a-zA-Z0-9.-]+(?:/[a-zA-Z0-9&%_.~#=?-]*)?)"

        fun showThreatNotification(
            context: Context,
            sender: String,
            message: String,
            url: String
        ) {
            val notificationManager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            // Create notification channel for Android O+
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Warns if an incoming SMS contains a dangerous phishing link"
                    enableVibration(true)
                }
                notificationManager.createNotificationChannel(channel)
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("threat_url", url)
                putExtra("threat_sms", message)
                putExtra("threat_sender", sender)
            }

            val pendingIntent = PendingIntent.getActivity(
                context,
                (System.currentTimeMillis() % 10000).toInt(),
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )

            val bigText = """
                URL with dangerous pattern
                Source: Messages ($sender)
                Risk: Critical Phishing Threat
                Analyzed: Text + URL
                Key signal: $url
                Next step: Do not open the link until verified.
            """.trimIndent()

            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("⚠️ URL with dangerous pattern")
                .setContentText("Source: Messages ($sender) • Risk: Critical")
                .setStyle(NotificationCompat.BigTextStyle().bigText(bigText))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
                .addAction(
                    android.R.drawable.ic_menu_view,
                    "View analysis",
                    pendingIntent
                )
                .setContentIntent(pendingIntent)
                .build()

            notificationManager.notify((System.currentTimeMillis() % 10000).toInt(), notification)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Telephony.Sms.Intents.SMS_RECEIVED_ACTION) {
            try {
                val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
                if (messages.isNullOrEmpty()) return

                val sender = messages[0].displayOriginatingAddress ?: "Unknown"
                val bodyBuilder = StringBuilder()
                for (msg in messages) {
                    bodyBuilder.append(msg.displayMessageBody)
                }
                val fullMessage = bodyBuilder.toString()

                // Check for URL in the SMS message
                val pattern = Pattern.compile(URL_REGEX, Pattern.CASE_INSENSITIVE)
                val matcher = pattern.matcher(fullMessage)
                if (matcher.find()) {
                    val foundUrl = matcher.group(1) ?: ""
                    showThreatNotification(context, sender, fullMessage, foundUrl)
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }
}
