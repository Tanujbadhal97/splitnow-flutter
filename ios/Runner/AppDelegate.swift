import UIKit
import Flutter
import Security

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let channelName = "run.cloud.splitnow/intent"
  private let keychainService = "run.cloud.splitnow"
  private let keychainAccount = "session_v1"
  private var channel: FlutterMethodChannel?
  private var initialLink: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let url = launchOptions?[.url] as? URL {
      initialLink = url.absoluteString
    }
    let controller = window?.rootViewController as! FlutterViewController
    let ch = FlutterMethodChannel(name: channelName, binaryMessenger: controller.binaryMessenger)
    self.channel = ch
    ch.setMethodCallHandler { [weak self, weak controller] call, result in
      let args = call.arguments as? [String: Any]
      switch call.method {
      case "getInitialLink":
        let out = self?.initialLink
        self?.initialLink = nil
        result(out)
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
      case "secureWrite":
        let value = args?["value"] as? String ?? ""
        let ok = self?.writeKeychain(value: value) ?? false
        result(ok)
      case "secureRead":
        result(self?.readKeychain())
      case "secureDelete":
        result(self?.deleteKeychain() ?? false)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    initialLink = url.absoluteString
    channel?.invokeMethod("onLink", arguments: url.absoluteString)
    return true
  }

  private func writeKeychain(value: String) -> Bool {
    guard let data = value.data(using: .utf8) else { return false }
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecAttrAccount as String: keychainAccount,
    ]
    SecItemDelete(query as CFDictionary)
    var attrs = query
    attrs[kSecValueData as String] = data
    attrs[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
    return SecItemAdd(attrs as CFDictionary, nil) == errSecSuccess
  }

  private func readKeychain() -> String? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecAttrAccount as String: keychainAccount,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
          let data = item as? Data else { return nil }
    return String(data: data, encoding: .utf8)
  }

  private func deleteKeychain() -> Bool {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecAttrAccount as String: keychainAccount,
    ]
    SecItemDelete(query as CFDictionary)
    return true
  }
}
