import Foundation
import Network
import UniformTypeIdentifiers

/// Serves the bundled website on the loopback interface. The port is fixed because
/// saves are stored per origin; all versions share them, as on the website.
final class LocalServer {
    static let shared = LocalServer()
    private let port: NWEndpoint.Port = 8317
    private let queue = DispatchQueue(label: "ovo.server", attributes: .concurrent)
    private let root = Bundle.main.resourceURL!.appendingPathComponent("web", isDirectory: true)
    // Site path -> file in web/blobs (identical files are stored once; see stage.py).
    private lazy var manifest: [String: String] = {
        guard let data = try? Data(contentsOf: root.appendingPathComponent("manifest.json")),
              let map = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return map
    }()
    private var listener: NWListener?
    private var ready = false
    private var waiting: [(URL) -> Void] = []
    private var base: URL { URL(string: "http://localhost:\(port.rawValue)/")! }

    /// Call on the main thread. Restarts the listener if iOS closed it.
    func start(_ completion: @escaping (URL) -> Void) {
        if ready { completion(base); return }
        _ = manifest // load before requests arrive on other threads
        waiting.append(completion)
        if listener != nil { return }
        do {
            let parameters = NWParameters.tcp
            parameters.allowLocalEndpointReuse = true
            parameters.requiredLocalEndpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: port)
            let listener = try NWListener(using: parameters)
            listener.stateUpdateHandler = { [weak self] state in
                DispatchQueue.main.async {
                    guard let self else { return }
                    switch state {
                    case .ready:
                        self.ready = true
                        self.waiting.forEach { $0(self.base) }
                        self.waiting = []
                    case .failed, .cancelled:
                        self.ready = false
                        self.listener = nil
                    default: break
                    }
                }
            }
            listener.newConnectionHandler = { [weak self] connection in
                guard let self else { return }
                connection.start(queue: self.queue)
                self.receive(connection, Data())
            }
            self.listener = listener
            listener.start(queue: queue)
        } catch {
            NSLog("Server failed to start: \(error)")
        }
    }

    private func receive(_ connection: NWConnection, _ buffered: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16384) { [weak self] data, _, done, error in
            var request = buffered
            if let data { request.append(data) }
            if request.range(of: Data("\r\n\r\n".utf8)) != nil {
                self?.respond(connection, String(decoding: request, as: UTF8.self))
            } else if done || error != nil || request.count > 65536 {
                connection.cancel()
            } else {
                self?.receive(connection, request)
            }
        }
    }

    private func respond(_ connection: NWConnection, _ request: String) {
        let lines = request.components(separatedBy: "\r\n")
        let parts = lines[0].split(separator: " ")
        guard parts.count >= 2, parts[0] == "GET" || parts[0] == "HEAD",
              let path = parts[1].split(separator: "?", maxSplits: 1).first
                .flatMap({ String($0).removingPercentEncoding }),
              !path.split(separator: "/").contains("..") else {
            finish(connection, "400 Bad Request"); return
        }
        var name = path.split(separator: "/").joined(separator: "/")
        if manifest[name] == nil, manifest[name + "/index.html"] != nil {
            // Relative links in a page only work if its folder URL ends in a slash.
            if !path.hasSuffix("/") {
                finish(connection, "301 Moved Permanently", "Location: \(parts[1])/\r\n"); return
            }
            name += "/index.html"
        }
        guard let blob = manifest[name],
              let body = try? Data(contentsOf: root.appendingPathComponent("blobs/" + blob), options: .mappedIfSafe) else {
            finish(connection, "404 Not Found"); return
        }
        let ext = (name as NSString).pathExtension.lowercased()
        let type: String
        switch ext {
        case "js", "mjs": type = "application/javascript"
        case "json": type = "application/json"
        case "wasm": type = "application/wasm"
        default: type = UTType(filenameExtension: ext)?.preferredMIMEType ?? "application/octet-stream"
        }
        var status = "200 OK"
        var extra = ""
        var slice = body.startIndex..<body.endIndex
        // Media elements ask for byte ranges.
        if let header = lines.first(where: { $0.lowercased().hasPrefix("range: bytes=") }) {
            let bounds = header.dropFirst(13).split(separator: "-", omittingEmptySubsequences: false)
            if bounds.count == 2, let start = Int(bounds[0]), start >= 0, start < body.count {
                let end = max(start, min(Int(bounds[1]) ?? body.count - 1, body.count - 1))
                slice = start..<(end + 1)
                status = "206 Partial Content"
                extra = "Content-Range: bytes \(start)-\(end)/\(body.count)\r\n"
            }
        }
        var response = Data(("HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(slice.count)\r\n" +
            "Accept-Ranges: bytes\r\nCache-Control: no-store\r\nConnection: close\r\n\(extra)\r\n").utf8)
        if parts[0] == "GET" { response.append(body.subdata(in: slice)) }
        connection.send(content: response, completion: .contentProcessed { _ in connection.cancel() })
    }

    private func finish(_ connection: NWConnection, _ status: String, _ extra: String = "") {
        let response = "HTTP/1.1 \(status)\r\nContent-Length: 0\r\nConnection: close\r\n\(extra)\r\n"
        connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in connection.cancel() })
    }
}
