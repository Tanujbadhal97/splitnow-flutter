import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let controller = window?.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(
      name: "run.cloud.splitnow/intent",
      binaryMessenger: controller.binaryMessenger
    )
    channel.setMethodCallHandler { [weak controller] call, result in
      let args = call.arguments as? [String: Any]
      switch call.method {
      case "openUrl":
        guard let urlStr = args?["url"] as? String, let url = URL(string: urlStr) else {
          result(false)
          return
        }
        UIApplication.shared.open(url, options: [:]) { ok in result(ok) }
      case "shareText":
        let text = args?["text"] as? String ?? ""
        let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        controller?.present(activity, animated: true)
        result(true)
      case "getStorageDir":
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        if let dir = dir {
          try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
          result(dir.path)
        } else {
          result(nil)
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
