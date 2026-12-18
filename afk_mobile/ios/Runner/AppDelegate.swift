import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterStreamHandler {
    private let screenChannelName = "afk_chain/screen_events"
    private var eventSink: FlutterEventSink?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        GeneratedPluginRegistrant.register(with: self)

        if let controller = window?.rootViewController as? FlutterViewController {
            let channel = FlutterEventChannel(
                name: screenChannelName,
                binaryMessenger: controller.binaryMessenger
            )
            channel.setStreamHandler(self)
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(handleScreenLocked),
            name: UIApplication.protectedDataWillBecomeUnavailableNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleScreenUnlocked),
            name: UIApplication.protectedDataDidBecomeAvailableNotification,
            object: nil
        )
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        NotificationCenter.default.removeObserver(self)
        self.eventSink = nil
        return nil
    }

    @objc private func handleScreenLocked() {
        eventSink?("SCREEN_OFF")
    }

    @objc private func handleScreenUnlocked() {
        eventSink?("SCREEN_ON")
        eventSink?("USER_PRESENT")
    }
}
