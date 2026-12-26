import SwiftUI
import WebKit
import UIKit
import Security
import LocalAuthentication
import PhotosUI
import UserNotifications

/// Native device bridge exposed as window.webkit.messageHandlers.stradaDevice
final class StradaDeviceHandler: NSObject, WKScriptMessageHandler, PHPickerViewControllerDelegate {
    weak var webView: WKWebView?
    private var pendingPhotoId: Int?
    private let keychainService = Bundle.main.bundleIdentifier ?? "org.strada.mobile"

    private func resolve(id: Int, ok: Bool, result: Any? = nil, error: String? = nil) {
        var envelope: [String: Any] = ["ok": ok ? 1 : 0]
        if let result = result { envelope["result"] = result }
        if let error = error { envelope["error"] = error }
        let jsonStr: String
        if let data = try? JSONSerialization.data(withJSONObject: envelope),
           let s = String(data: data, encoding: .utf8) {
            jsonStr = s
        } else {
            jsonStr = "{\"ok\":0,\"error\":\"serialization error\"}"
        }
        let quoted: String
        if let data = try? JSONSerialization.data(withJSONObject: [jsonStr]),
           let arr = String(data: data, encoding: .utf8),
           arr.count >= 2 {
            quoted = String(arr.dropFirst().dropLast())
        } else {
            quoted = "\"{}\""
        }
        let js = "window.__stradaDeviceResolve(\(id), \(quoted));"
        DispatchQueue.main.async { [weak self] in
            self?.webView?.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let root = scenes.first?.windows.first(where: { $0.isKeyWindow })?.rootViewController
            ?? scenes.first?.windows.first?.rootViewController
        var vc = root
        while let presented = vc?.presentedViewController {
            vc = presented
        }
        return vc
    }

    private func keychainQuery(for key: String) -> [String: Any] {
        return [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key
        ]
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let id = body["id"] as? Int,
              let action = body["action"] as? String else {
            return
        }
        let payloadRaw = (body["payload"] as? String) ?? "{}"
        let payload = (try? JSONSerialization.jsonObject(with: Data(payloadRaw.utf8)) as? [String: Any]) ?? [:]

        switch action {
        case "haptic":
            let style = (payload["style"] as? String) ?? "medium"
            DispatchQueue.main.async {
                switch style {
                case "light":
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                case "heavy":
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                case "success":
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                case "warning":
                    UINotificationFeedbackGenerator().notificationOccurred(.warning)
                case "error":
                    UINotificationFeedbackGenerator().notificationOccurred(.error)
                default:
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                }
                self.resolve(id: id, ok: true, result: true)
            }

        case "secure_set":
            guard let key = payload["key"] as? String, !key.isEmpty,
                  let value = payload["value"] as? String else {
                resolve(id: id, ok: false, error: "secure_set requires key and value")
                return
            }
            var q = keychainQuery(for: key)
            SecItemDelete(q as CFDictionary)
            q[kSecValueData as String] = Data(value.utf8)
            q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let st = SecItemAdd(q as CFDictionary, nil)
            if st == errSecSuccess {
                resolve(id: id, ok: true, result: true)
            } else {
                resolve(id: id, ok: false, error: "Keychain status \(st)")
            }

        case "secure_get":
            guard let key = payload["key"] as? String, !key.isEmpty else {
                resolve(id: id, ok: false, error: "secure_get requires key")
                return
            }
            var q = keychainQuery(for: key)
            q[kSecReturnData as String] = true
            q[kSecMatchLimit as String] = kSecMatchLimitOne
            var item: CFTypeRef?
            let st = SecItemCopyMatching(q as CFDictionary, &item)
            if st == errSecSuccess, let data = item as? Data, let val = String(data: data, encoding: .utf8) {
                resolve(id: id, ok: true, result: val)
            } else if st == errSecItemNotFound {
                resolve(id: id, ok: true, result: NSNull())
            } else {
                resolve(id: id, ok: false, error: "Keychain status \(st)")
            }

        case "secure_delete":
            guard let key = payload["key"] as? String, !key.isEmpty else {
                resolve(id: id, ok: false, error: "secure_delete requires key")
                return
            }
            let st = SecItemDelete(keychainQuery(for: key) as CFDictionary)
            resolve(id: id, ok: st == errSecSuccess || st == errSecItemNotFound, result: true)

        case "share":
            let text = (payload["text"] as? String) ?? ""
            DispatchQueue.main.async {
                guard let vc = self.topViewController() else {
                    self.resolve(id: id, ok: false, error: "No root view controller")
                    return
                }
                let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
                activity.popoverPresentationController?.sourceView = self.webView
                vc.present(activity, animated: true) {
                    self.resolve(id: id, ok: true, result: true)
                }
            }

        case "notify":
            let title = (payload["title"] as? String) ?? "Notification"
            let bodyText = (payload["body"] as? String) ?? ""
            let center = UNUserNotificationCenter.current()
            center.requestAuthorization(options: [.alert, .sound]) { granted, err in
                if let err = err {
                    self.resolve(id: id, ok: false, error: err.localizedDescription)
                    return
                }
                guard granted else {
                    self.resolve(id: id, ok: false, error: "Notification permission denied")
                    return
                }
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = bodyText
                content.sound = .default
                let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
                center.add(req) { addErr in
                    if let addErr = addErr {
                        self.resolve(id: id, ok: false, error: addErr.localizedDescription)
                    } else {
                        self.resolve(id: id, ok: true, result: true)
                    }
                }
            }

        case "clipboard_get":
            DispatchQueue.main.async {
                self.resolve(id: id, ok: true, result: UIPasteboard.general.string ?? "")
            }

        case "clipboard_set":
            let text = (payload["text"] as? String) ?? ""
            DispatchQueue.main.async {
                UIPasteboard.general.string = text
                self.resolve(id: id, ok: true, result: true)
            }

        case "device_info":
            let dev = UIDevice.current
            let info: [String: Any] = [
                "platform": "ios",
                "model": dev.model,
                "name": dev.name,
                "system_name": dev.systemName,
                "system_version": dev.systemVersion,
                "os_version": ProcessInfo.processInfo.operatingSystemVersionString
            ]
            resolve(id: id, ok: true, result: info)

        case "pick_photo":
            DispatchQueue.main.async {
                guard let vc = self.topViewController() else {
                    self.resolve(id: id, ok: false, error: "No root view controller")
                    return
                }
                self.pendingPhotoId = id
                var cfg = PHPickerConfiguration()
                cfg.selectionLimit = 1
                cfg.filter = .images
                let picker = PHPickerViewController(configuration: cfg)
                picker.delegate = self
                vc.present(picker, animated: true, completion: nil)
            }

        case "biometric_auth":
            let reason = (payload["reason"] as? String) ?? "Authenticate"
            let ctx = LAContext()
            var authErr: NSError?
            guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authErr) else {
                resolve(id: id, ok: false, error: authErr?.localizedDescription ?? "Biometrics unavailable")
                return
            }
            ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { ok, err in
                if ok {
                    self.resolve(id: id, ok: true, result: true)
                } else {
                    self.resolve(id: id, ok: false, error: err?.localizedDescription ?? "Authentication failed")
                }
            }

        default:
            resolve(id: id, ok: false, error: "Unknown device action: \(action)")
        }
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true, completion: nil)
        guard let id = pendingPhotoId else { return }
        pendingPhotoId = nil
        guard let item = results.first?.itemProvider, item.canLoadObject(ofClass: UIImage.self) else {
            resolve(id: id, ok: true, result: NSNull())
            return
        }
        item.loadObject(ofClass: UIImage.self) { [weak self] obj, err in
            if let err = err {
                self?.resolve(id: id, ok: false, error: err.localizedDescription)
                return
            }
            guard let img = obj as? UIImage, let data = img.jpegData(compressionQuality: 0.85) else {
                self?.resolve(id: id, ok: false, error: "Failed to encode image")
                return
            }
            self?.resolve(id: id, ok: true, result: [
                "mime": "image/jpeg",
                "width": Int(img.size.width),
                "height": Int(img.size.height),
                "data_url": "data:image/jpeg;base64," + data.base64EncodedString()
            ])
        }
    }
}

/// Calls into the compiled Strada C library (libstrada_app.a via StradaApp-Bridging-Header.h)
final class StradaBridgeCoordinator: NSObject, WKScriptMessageHandler {
    weak var webView: WKWebView?
    let deviceHandler = StradaDeviceHandler()

    override init() {
        super.init()
        strada_mobile_init()
    }

    func initialHTML() -> String {
        guard let cstr = strada_mobile_html() else { return "" }
        defer { strada_mobile_free(cstr) }
        return String(cString: cstr)
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let id = body["id"] as? Int,
              let method = body["method"] as? String else {
            return
        }
        let argsJson = (body["args"] as? String) ?? "[]"

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let responseJson: String = method.withCString { mPtr in
                argsJson.withCString { aPtr in
                    guard let resPtr = strada_mobile_rpc(mPtr, aPtr) else {
                        return "{\"ok\":0,\"error\":\"null response\"}"
                    }
                    defer { strada_mobile_free(resPtr) }
                    return String(cString: resPtr)
                }
            }

            let quoted: String
            if let data = try? JSONSerialization.data(withJSONObject: [responseJson]),
               let arrStr = String(data: data, encoding: .utf8),
               arrStr.count >= 2 {
                quoted = String(arrStr.dropFirst().dropLast())
            } else {
                quoted = "\"{\\\"ok\\\":0,\\\"error\\\":\\\"encoding error\\\"}\""
            }

            let js = "window.__stradaResolve(\(id), \(quoted));"
            DispatchQueue.main.async {
                self?.webView?.evaluateJavaScript(js, completionHandler: nil)
            }
        }
    }
}

struct StradaWebView: UIViewRepresentable {
    func makeCoordinator() -> StradaBridgeCoordinator {
        StradaBridgeCoordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: "strada")
        contentController.add(context.coordinator.deviceHandler, name: "stradaDevice")

        let config = WKWebViewConfiguration()
        config.userContentController = contentController

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 11/255, green: 17/255, blue: 32/255, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        context.coordinator.webView = webView
        context.coordinator.deviceHandler.webView = webView

        webView.loadHTMLString(context.coordinator.initialHTML(), baseURL: nil)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

@main
struct StradaMobileApp: App {
    var body: some Scene {
        WindowGroup {
            StradaWebView()
                .ignoresSafeArea()
        }
    }
}
