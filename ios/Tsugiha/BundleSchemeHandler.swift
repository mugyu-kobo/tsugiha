import Foundation
import UniformTypeIdentifiers
import WebKit

/// Serves the files in the app bundle's "Web" folder at tsugiha://app/<path>.
/// Supports byte ranges, which the audio player uses for the background music.
final class BundleSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "tsugiha"
    static let startURL = URL(string: "tsugiha://app/index.html")!

    private let root: URL? = Bundle.main.url(forResource: "Web", withExtension: nil)?.standardizedFileURL

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, let root else { return fail(task, 404) }
        var path = url.path
        if path.isEmpty || path == "/" { path = "/index.html" }
        let file = root.appendingPathComponent(String(path.dropFirst())).standardizedFileURL
        // never serve anything outside the Web folder
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file, options: .mappedIfSafe) else {
            return fail(task, 404)
        }
        let type = UTType(filenameExtension: file.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        var headers = ["Content-Type": type, "Cache-Control": "no-cache", "Accept-Ranges": "bytes"]

        if let range = task.request.value(forHTTPHeaderField: "Range"), let (start, end) = Self.parse(range, size: data.count) {
            let slice = data.subdata(in: start..<(end + 1))
            headers["Content-Range"] = "bytes \(start)-\(end)/\(data.count)"
            headers["Content-Length"] = String(slice.count)
            task.didReceive(HTTPURLResponse(url: url, statusCode: 206, httpVersion: "HTTP/1.1", headerFields: headers)!)
            task.didReceive(slice)
        } else {
            headers["Content-Length"] = String(data.count)
            task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!)
            task.didReceive(data)
        }
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    private func fail(_ task: WKURLSchemeTask, _ status: Int) {
        let url = task.request.url ?? BundleSchemeHandler.startURL
        task.didReceive(HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: [:])!)
        task.didFinish()
    }

    /// "bytes=100-199", "bytes=100-" or "bytes=-500" → inclusive start and end.
    static func parse(_ header: String, size: Int) -> (Int, Int)? {
        guard size > 0, header.hasPrefix("bytes=") else { return nil }
        let parts = header.dropFirst(6).split(separator: ",")[0].split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        let a = Int(parts[0]), b = Int(parts[1])
        var start: Int, end: Int
        if let a { start = a; end = min(b ?? size - 1, size - 1) }
        else if let b { start = max(0, size - b); end = size - 1 }
        else { return nil }
        guard start <= end, start < size else { return nil }
        return (start, end)
    }
}
