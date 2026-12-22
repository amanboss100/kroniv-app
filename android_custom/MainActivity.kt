package com.kroniv.kroniv

import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.kroniv.app/usage"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermission" -> result.success(hasUsagePermission())
                    "openSettings" -> {
                        openUsageSettings()
                        result.success(true)
                    }
                    "getTodayUsage" -> result.success(getTodayUsage())
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasUsagePermission(): Boolean {
        return try {
            val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    packageName
                )
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }

    private fun openUsageSettings() {
        try {
            startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
        }
    }

    private fun getTodayUsage(): Map<String, Any> {
        if (!hasUsagePermission()) {
            return mapOf("hasPermission" to false, "totalMinutes" to 0, "apps" to emptyList<Map<String, Any>>())
        }
        return try {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val cal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val stats = usm.queryUsageStats(
                UsageStatsManager.INTERVAL_DAILY,
                cal.timeInMillis,
                System.currentTimeMillis()
            ) ?: emptyList()

            val totals = mutableMapOf<String, Long>()
            for (s in stats) {
                if (s.totalTimeInForeground > 0L && s.packageName != packageName && !s.packageName.contains("launcher", true)) {
                    totals[s.packageName] = (totals[s.packageName] ?: 0L) + s.totalTimeInForeground
                }
            }

            val pm = packageManager
            val apps = totals.entries
                .sortedByDescending { it.value }
                .mapNotNull { (pkg, ms) ->
                    val mins = (ms / 60_000L).toInt()
                    if (mins <= 0) null else {
                        val label = try {
                            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
                        } catch (_: Exception) {
                            pkg.substringAfterLast('.')
                        }
                        mapOf("label" to label, "minutes" to mins)
                    }
                }

            val totalMinutes = apps.sumOf { (it["minutes"] as Int) }
            mapOf(
                "hasPermission" to true,
                "totalMinutes" to totalMinutes,
                "apps" to apps.take(6)
            )
        } catch (_: Exception) {
            mapOf("hasPermission" to true, "totalMinutes" to 0, "apps" to emptyList<Map<String, Any>>())
        }
    }
}
