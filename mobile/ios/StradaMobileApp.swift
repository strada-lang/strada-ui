import SwiftUI
import WebKit

/// Calls into the compiled Strada C library (libstrada_app.a via StradaApp-Bridging-Header.h)
final class StradaBridgeCoordinator: NSObject, WKScriptMessageHandler {
    weak var webView: WKWebView?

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

        // Run Strada RPC off the main UI thread so heavy Strada work stays responsive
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

            // Safely quote responseJson as a JS string literal via JSONSerialization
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

        let config = WKWebViewConfiguration()
        config.userContentController = contentController

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 11/255, green: 17/255, blue: 32/255, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        context.coordinator.webView = webView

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
