import SwiftUI
import WebKit
import UIKit

/// Flatradar v0.1 внутри приложения: открывает защищённую паролем страницу проекта
/// (https://armanimachinena.github.io/flatradar/). Пароль вводится на телефоне,
/// поэтому ни кода прототипа, ни пароля в сборке нет.
struct WebContainer: UIViewRepresentable {
    static let startURL = URL(string: "https://armanimachinena.github.io/flatradar/")!

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()                 // localStorage сохраняется между запусками
        config.applicationNameForUserAgent = "Flatradar/0.1 (iOS prototype)"
        config.allowsInlineMediaPlayback = true

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = false
        web.scrollView.contentInsetAdjustmentBehavior = .automatic
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 0.96, green: 0.97, blue: 0.98, alpha: 1)
        context.coordinator.webView = web

        let refresh = UIRefreshControl()
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.reload), for: .valueChanged)
        web.scrollView.refreshControl = refresh
        web.load(URLRequest(url: Self.startURL, cachePolicy: .reloadRevalidatingCacheData))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        weak var webView: WKWebView?
        private var pendingFiles: [WKDownload: URL] = [:]

        @objc func reload() {
            webView?.load(URLRequest(url: WebContainer.startURL, cachePolicy: .reloadRevalidatingCacheData))
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.scrollView.refreshControl?.endRefreshing()
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            webView.scrollView.refreshControl?.endRefreshing()
            let html = """
            <html><head><meta name='viewport' content='width=device-width,initial-scale=1'></head>
            <body style='font-family:-apple-system;padding:32px;color:#0f2a44'>
            <h2>Нет соединения</h2><p>Flatradar нужен интернет. Проверьте связь и потяните экран вниз, чтобы обновить.</p></body></html>
            """
            webView.loadHTMLString(html, baseURL: nil)
        }

        // Внешние ссылки — в Safari; скачивания (CSV, ICS, JSON) — в меню «Поделиться»
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     preferences: WKWebpagePreferences,
                     decisionHandler: @escaping (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {
            if action.shouldPerformDownload { decisionHandler(.download, preferences); return }
            if let url = action.request.url, let scheme = url.scheme?.lowercased() {
                if scheme == "blob" || scheme == "data" || scheme == "about" {
                    decisionHandler(.allow, preferences); return
                }
                let host = url.host?.lowercased() ?? ""
                if (action.navigationType == .linkActivated || action.targetFrame == nil) && host != "armanimachinena.github.io" {
                    UIApplication.shared.open(url)
                    decisionHandler(.cancel, preferences); return
                }
            }
            decisionHandler(.allow, preferences)
        }

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
            download.delegate = self
        }

        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                      suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let file = dir.appendingPathComponent(suggestedFilename.isEmpty ? "flatradar-file" : suggestedFilename)
            pendingFiles[download] = file
            completionHandler(file)
        }

        func downloadDidFinish(_ download: WKDownload) {
            guard let file = pendingFiles.removeValue(forKey: download) else { return }
            DispatchQueue.main.async { self.share(file) }
        }

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            pendingFiles.removeValue(forKey: download)
        }

        // target=_blank
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url { UIApplication.shared.open(url) }
            return nil
        }

        // alert / confirm из JavaScript
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            present(a, fallback: completionHandler)
        }

        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "Отмена", style: .cancel) { _ in completionHandler(false) })
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
            present(a) { completionHandler(false) }
        }

        private func topController() -> UIViewController? {
            let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
            while let p = top?.presentedViewController { top = p }
            return top
        }

        private func present(_ vc: UIViewController, fallback: @escaping () -> Void) {
            guard let top = topController() else { fallback(); return }
            top.present(vc, animated: true)
        }

        private func share(_ file: URL) {
            guard let top = topController() else { return }
            let vc = UIActivityViewController(activityItems: [file], applicationActivities: nil)
            if let pop = vc.popoverPresentationController {
                pop.sourceView = top.view
                pop.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
            }
            top.present(vc, animated: true)
        }
    }
}
