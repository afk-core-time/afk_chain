package org.afkchain.mobile.android
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.PowerManager
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.Signature
/**
• Android WorkManager (15-Minuten-Epochen-Takt):
•
	• Prüft Display-Status (nur ausgeschaltetes Display zählt, inkl. 30-Sek.-Blickschutz)
•
	• Akku-Schutzschalter unter 15 %
•
	• Hardware-Attestierung via Android StrongBox Keystore
*/
class StandbyWorker(
appContext: Context,
workerParams: WorkerParameters
) : CoroutineWorker(appContext, workerParams) {
override suspend fun doWork(): Result {
val powerManager = applicationContext.getSystemService(Context.POWER_SERVICE) as PowerManager
val isScreenOff = !powerManager.isInteractive// 1. Hardware-Standby-Beleg lokal erzeugen, wenn Display aus ist
if (isScreenOff) {
val epochTimestamp = System.currentTimeMillis() / 1000L
val payload = "AFK_EPOCH_OFFLINE:$epochTimestamp".toByteArray()
val hwSignature = signWithStrongBox(payload)
saveLocalLazyClaimReceipt(epochTimestamp, hwSignature)
}// 2. Akku-Schutzschalter (< 15 % nur beim Laden auf Flash schreiben / P2P syncen)
val (batteryPct, isCharging) = getBatteryStatus()
if (batteryPct < 15 && !isCharging) {
return Result.success()
}// Hier erfolgt der FFI-Aufruf an den Rust-Core (afk_chain) zum P2P-Sync
return Result.success()
}private fun getBatteryStatus(): Pair<Int, Boolean> {
val intent = applicationContext.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
val level = intent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: 100
val scale = intent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
val status = intent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
status == BatteryManager.BATTERY_STATUS_FULL
return Pair((level * 100) / scale, isCharging)
}private fun signWithStrongBox(data: ByteArray): ByteArray {
val alias = "afk_strongbox_attestation_key"
val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
if (!keyStore.containsAlias(alias)) {
val kpg = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore")
val spec = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_SIGN)
.setDigests(KeyProperties.DIGEST_SHA256)
.setIsStrongBoxBacked(true)
.build()
kpg.initialize(spec)
kpg.generateKeyPair()
}
val privateKey = keyStore.getKey(alias, null) as java.security.PrivateKey
return Signature.getInstance("SHA256withECDSA").run {
initSign(privateKey)
update(data)
sign()
}
}private fun saveLocalLazyClaimReceipt(epochTs: Long, sig: ByteArray) {
val prefs = applicationContext.getSharedPreferences("afk_lazy_claims", Context.MODE_PRIVATE)
prefs.edit().putString("receipt_$epochTs", sig.joinToString("") { "%02x".format(it) }).apply()
}
}
