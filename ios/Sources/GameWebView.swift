import SwiftUI
import WebKit

struct GameWebView: UIViewRepresentable {
    let version: GameVersion
    let exit: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(exit: exit) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        // Without the "Safari" part of the user agent, the games' analytics script
        // throws while starting and several versions never appear.
        configuration.applicationNameForUserAgent = "Version/26.0 Mobile/15E148 Safari/604.1"
        for (name, time) in [("AdStub", WKUserScriptInjectionTime.atDocumentStart),
                             ("ModKit", .atDocumentEnd)] {
            if let file = Bundle.main.url(forResource: name, withExtension: "js"),
               let source = try? String(contentsOf: file, encoding: .utf8) {
                configuration.userContentController.addUserScript(
                    WKUserScript(source: source, injectionTime: time, forMainFrameOnly: true))
            }
        }
        let web = WKWebView(frame: .zero, configuration: configuration)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.scrollView.isScrollEnabled = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.isOpaque = false
        web.backgroundColor = .black

        // 1.4.4 references cdn.polyfill.io, which has served malicious code. Analytics
        // is blocked too. The game files themselves are left unchanged.
        let rules = """
        [{"trigger":{"url-filter":"polyfill\\\\.io"},"action":{"type":"block"}},
         {"trigger":{"url-filter":"googletagmanager\\\\.com"},"action":{"type":"block"}}]
        """
        let version = self.version
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "block", encodedContentRuleList: rules) { list, error in
            guard let list else {
                web.loadHTMLString("<p style='color:white'>Could not set up the content blocker.</p>", baseURL: nil)
                return
            }
            web.configuration.userContentController.add(list)
            LocalServer.shared.start { base in
                web.load(URLRequest(url: base.appendingPathComponent(version.id, isDirectory: true)))
            }
        }
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.stopLoading()
        web.loadHTMLString("", baseURL: nil) // stops audio and game loops
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        private let exit: () -> Void
        private var downloads: [ObjectIdentifier: URL] = [:]
        init(exit: @escaping () -> Void) { self.exit = exit }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if action.shouldPerformDownload { decisionHandler(.download); return }
            guard let url = action.request.url, action.targetFrame?.isMainFrame == true else {
                decisionHandler(.allow); return
            }
            // The mod menus' home links go to a website's front page.
            if url.host == "localhost",
               url.path.range(of: "^(/(ovo|uhh|uhoh|dim))?/?(index\\.html)?$", options: .regularExpression) != nil
                || url.lastPathComponent == "index.html" && url.pathComponents.count == 3 {
                decisionHandler(.cancel); exit(); return
            }
            if url.host != "localhost", url.scheme == "https" || url.scheme == "http" {
                UIApplication.shared.open(url); decisionHandler(.cancel); return
            }
            decisionHandler(.allow)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url, url.scheme == "https" || url.scheme == "http" {
                UIApplication.shared.open(url)
            }
            return nil
        }

        // Downloads (replay and texture exports) go to the share sheet.
        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }
        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                      suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let file = folder.appendingPathComponent((suggestedFilename as NSString).lastPathComponent)
            downloads[ObjectIdentifier(download)] = file
            completionHandler(file)
        }
        func downloadDidFinish(_ download: WKDownload) {
            guard let file = downloads.removeValue(forKey: ObjectIdentifier(download)),
                  let top = topController() else { return }
            let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
            sheet.popoverPresentationController?.sourceView = top.view
            top.present(sheet, animated: true)
        }

        // JavaScript dialogs are silently ignored by WKWebView unless implemented.
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            if let top = topController() { top.present(alert, animated: true) } else { completionHandler() }
        }
        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
            if let top = topController() { top.present(alert, animated: true) } else { completionHandler(false) }
        }
        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            alert.addTextField { $0.text = defaultText }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak alert] _ in
                completionHandler(alert?.textFields?.first?.text)
            })
            if let top = topController() { top.present(alert, animated: true) } else { completionHandler(nil) }
        }

        private func topController() -> UIViewController? {
            var top = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
                .flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController
            while let next = top?.presentedViewController { top = next }
            return top
        }
    }
}
