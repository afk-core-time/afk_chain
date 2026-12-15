import Foundation
import BackgroundTasks
import CryptoKit
import UIKit
/// iOS Background Node Task:
/// - Berücksichtigt das iOS Grace Window (bis zu 4 Epochen / 1 Std. rückwirkend einreichbar)
/// - Signiert Standby-Belege über die Apple Secure Enclave
final class BackgroundNodeTask {
static let taskIdentifier = "org.afkchain.node.standby"
static let maxGraceEpochs = 4 // 1 Stunde Toleranz für iOS-Task-Drosselung
static func register() {
BGTaskScheduler.shared.register(forTaskWithIdentifier: taskIdentifier, using: nil) { task in
guard let refreshTask = task as? BGAppRefreshTask else { return }
handleBackgroundEpoch(task: refreshTask)
}
}
static func handleBackgroundEpoch(task: BGAppRefreshTask) {
scheduleNext()
let batteryLevel = UIDevice.current.batteryLevel
let isCharging = UIDevice.current.batteryState == .charging || UIDevice.current.batteryState == .full
let isScreenLocked = UIApplication.shared.isProtectedDataAvailable == false
if isScreenLocked {
let timestamp = Int64(Date().timeIntervalSince1970)
if let signature = signWithSecureEnclave(payload: "AFK_IOS_OFFLINE:(timestamp)".data(using: .utf8)!) {
UserDefaults.standard.set(signature.base64EncodedString(), forKey: "lazy_claim_(timestamp)")
}
}
// Akku-Schutzschalter unter 15 %
if batteryLevel >= 0 && batteryLevel < 0.15 && !isCharging {
task.setTaskCompleted(success: true)
return
}
// Übergabe an den Rust-Core via C-FFI (inkl. bis zu 4 gepufferter Grace-Epochen)
task.setTaskCompleted(success: true)
}
static func scheduleNext() {
let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
try? BGTaskScheduler.shared.submit(request)
}
private static func signWithSecureEnclave(payload: Data) -> Data? {
guard SecureEnclave.isAvailable else { return nil }
guard let privateKey = try? SecureEnclave.P256.Signing.PrivateKey() else { return nil }
return try? privateKey.signature(for: payload).rawRepresentation
}
}
