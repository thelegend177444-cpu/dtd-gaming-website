import SwiftUI
import Network
import CryptoKit
import Darwin
import AppKit

@main
struct DTDLinkApp: App {
    var body: some Scene {
        WindowGroup {
            DashboardView()
                .preferredColorScheme(.dark)
                .frame(minWidth: 760, minHeight: 560)
        }
        .windowStyle(.titleBar)
    }
}

@MainActor
final class LinkServer: ObservableObject {
    @Published var status = "Server stopped"
    @Published var pairingCode = String(format: "%06d", Int.random(in: 0...999999))
    @Published var receivedFiles: [String] = []
    @Published var localAddress = LinkServer.ipAddress() ?? "Find Mac IP in Wi-Fi settings"
    private var listener: NWListener?

    func start() {
        guard listener == nil else { return }
        do {
            let params = NWParameters.tcp
            params.allowLocalEndpointReuse = true
            let server = try NWListener(using: params, on: NWEndpoint.Port(rawValue: 45821)!)
            server.newConnectionHandler = { [weak self] connection in
                connection.start(queue: .global(qos: .userInitiated))
                Task { @MainActor [weak self] in self?.receiveRequest(connection, buffer: Data()) }
            }
            server.stateUpdateHandler = { [weak self] state in
                Task { @MainActor in
                    switch state {
                    case .ready: self?.status = "Ready on port 45821"
                    case .failed(let error): self?.status = "Server error: \(error.localizedDescription)"; self?.listener = nil
                    case .cancelled: self?.status = "Server stopped"
                    default: self?.status = "Starting…"
                    }
                }
            }
            listener = server
            server.start(queue: .global(qos: .userInitiated))
        } catch {
            status = "Could not start: \(error.localizedDescription)"
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    func regenerateCode() {
        pairingCode = String(format: "%06d", Int.random(in: 0...999999))
    }

    private func receiveRequest(_ connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, complete, error in
            guard let self else { connection.cancel(); return }
            var bytes = buffer
            if let data { bytes.append(data) }
            Task { @MainActor in
                self.processReceived(connection, bytes: bytes, complete: complete, failed: error != nil)
            }
        }
    }

    private func processReceived(_ connection: NWConnection, bytes: Data, complete: Bool, failed: Bool) {
        if let range = bytes.range(of: Data([13, 10, 13, 10])) {
            let headerData = bytes[..<range.lowerBound]
            guard let header = String(data: headerData, encoding: .utf8) else {
                respond(connection, code: 400, message: "Bad request"); return
            }
            let lines = header.components(separatedBy: "\r\n")
            let requestLine = lines.first ?? ""
            let token = lines.first(where: { $0.lowercased().hasPrefix("x-dtd-pair-code:") })?
                .split(separator: ":", maxSplits: 1).last.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
            let length = Int(lines.first(where: { $0.lowercased().hasPrefix("content-length:") })?
                .split(separator: ":", maxSplits: 1).last?.trimmingCharacters(in: .whitespaces) ?? "") ?? -1
            let bodyStart = range.upperBound
            guard requestLine.hasPrefix("POST /upload "), token == pairingCode, length >= 0, length <= 100 * 1024 * 1024 else {
                respond(connection, code: token == pairingCode ? 400 : 403, message: "Rejected"); return
            }
            let body = Data(bytes[bodyStart...])
            if body.count >= length {
                save(body.prefix(length), from: lines, connection: connection)
            } else {
                receiveBody(connection, initial: body, expected: length, headers: lines)
            }
        } else if complete || failed || bytes.count > 64 * 1024 {
            respond(connection, code: 400, message: "Invalid headers")
        } else {
            receiveRequest(connection, buffer: bytes)
        }
    }

    private func receiveBody(_ connection: NWConnection, initial: Data, expected: Int, headers: [String]) {
        func next(_ accumulated: Data) {
            if accumulated.count >= expected {
                self.save(accumulated.prefix(expected), from: headers, connection: connection)
                return
            }
            connection.receive(minimumIncompleteLength: 1, maximumLength: min(64 * 1024, expected - accumulated.count)) { data, _, complete, error in
                var updated = accumulated
                if let data { updated.append(data) }
                if error != nil || (complete && updated.count < expected) {
                    Task { @MainActor in self.respond(connection, code: 400, message: "Incomplete upload") }
                } else {
                    Task { @MainActor in next(updated) }
                }
            }
        }
        next(initial)
    }

    private func save(_ data: Data.SubSequence, from headers: [String], connection: NWConnection) {
        let encoded = headers.first(where: { $0.lowercased().hasPrefix("x-file-name:") })?
            .split(separator: ":", maxSplits: 1).last.map { $0.trimmingCharacters(in: .whitespaces) } ?? "received-file"
        let decoded = encoded.replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? encoded
        let safe = URL(fileURLWithPath: decoded).lastPathComponent
        do {
            let folder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("DTD LINK Received", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let destination = folder.appendingPathComponent(safe.isEmpty ? "received-file" : safe)
            try Data(data).write(to: destination, options: .atomic)
            Task { @MainActor in self.receivedFiles.insert(destination.lastPathComponent, at: 0) }
            respond(connection, code: 200, message: "Saved")
        } catch {
            respond(connection, code: 500, message: "Save failed")
        }
    }

    private func respond(_ connection: NWConnection, code: Int, message: String) {
        let body = Data(message.utf8)
        let response = "HTTP/1.1 \(code) \(code == 200 ? "OK" : "Error")\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
        connection.send(content: Data(response.utf8) + body, completion: .contentProcessed { _ in connection.cancel() })
    }

    private static func ipAddress() -> String? {
        var interfaces: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&interfaces) == 0, let first = interfaces else { return nil }
        defer { freeifaddrs(interfaces) }
        for item in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let flags = Int32(item.pointee.ifa_flags)
            guard flags & IFF_UP != 0, flags & IFF_LOOPBACK == 0,
                  let addr = item.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                let value = String(cString: host)
                if value.hasPrefix("192.168.") || value.hasPrefix("10.") || value.hasPrefix("172.") { return value }
            }
        }
        return nil
    }
}

struct DTDBrandMark: View {
    var size: CGFloat = 48
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.27)
                .fill(LinearGradient(colors: [Color(red: 0.02, green: 0.18, blue: 0.34), Color(red: 0.02, green: 0.55, blue: 0.72)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().stroke(Color.cyan.opacity(0.9), lineWidth: size * 0.045).padding(size * 0.13)
            Image(systemName: "arrow.left.arrow.right")
                .font(.system(size: size * 0.39, weight: .black))
                .foregroundStyle(.white)
            Circle().fill(Color.white).frame(width: size * 0.10, height: size * 0.10).offset(x: size * 0.25, y: -size * 0.25)
        }
        .frame(width: size, height: size)
        .overlay(RoundedRectangle(cornerRadius: size * 0.27).stroke(Color.cyan.opacity(0.55), lineWidth: 1))
        .shadow(color: .cyan.opacity(0.22), radius: 8, y: 3)
    }
}

@MainActor
final class UpdateChecker: ObservableObject {
    @Published var status = "Check whether a newer version is available."
    @Published var latestVersion = ""
    @Published var releaseNotes = ""
    @Published var downloadURL: URL?
    @Published var isChecking = false
    private let currentVersion = "0.1.1"
    private let manifestURL = URL(string: "https://dtdgaming.pages.dev/downloads/dtd-link/latest.json")!
    private struct ReleaseManifest: Decodable { let version: String; let releaseNotes: String; let downloadURL: String }
    func check() async {
        guard !isChecking else { return }
        isChecking = true
        status = "Checking for updates…"
        defer { isChecking = false }
        do {
            var request = URLRequest(url: manifestURL)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.timeoutInterval = 15
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let release = try JSONDecoder().decode(ReleaseManifest.self, from: data)
            latestVersion = release.version
            releaseNotes = release.releaseNotes
            downloadURL = URL(string: release.downloadURL)
            if release.version.compare(currentVersion, options: .numeric) == .orderedDescending {
                status = "New version available: v\(release.version)"
            } else {
                status = "You’re using the latest version (v\(currentVersion))."
            }
        } catch { status = "Could not check for updates. Please try again later." }
    }
    func downloadUpdate() { if let downloadURL { NSWorkspace.shared.open(downloadURL) } }
}

struct DashboardView: View {
    @StateObject private var server = LinkServer()
    @StateObject private var updater = UpdateChecker()
    @State private var selectedTab = "Overview"
    private let tabs = ["Overview", "Transfer", "Devices", "Settings"]

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 18) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("DTD LINK").font(.headline)
                        Text("CONNECT EVERYTHING").font(.system(size: 9, weight: .bold)).tracking(1.5).foregroundStyle(.secondary)
                    }
                } icon: {
                    DTDBrandMark(size: 34)
                }
                Divider().overlay(.white.opacity(0.12))
                ForEach(tabs, id: \.self) { tab in
                    Button { selectedTab = tab } label: {
                        Label(tab, systemImage: icon(for: tab))
                            .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                            .background(selectedTab == tab ? Color.cyan.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 10))
                    }.buttonStyle(.plain)
                }
                Spacer()
                Text("A quality product of DTD Group").font(.caption2).foregroundStyle(.secondary)
            }
            .padding(20).frame(width: 220).background(Color(red: 0.035, green: 0.055, blue: 0.12))
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selectedTab).font(.largeTitle.bold())
                        Text("Your phone and Mac, working together.").foregroundStyle(.secondary)
                    }
                    Spacer()
                    Label(server.status, systemImage: server.status.contains("Ready") ? "checkmark.circle.fill" : "circle.slash")
                        .font(.caption.weight(.medium)).padding(.horizontal, 12).padding(.vertical, 8)
                        .background(.white.opacity(0.07), in: Capsule())
                }
                if selectedTab == "Overview" || selectedTab == "Transfer" {
                    VStack(alignment: .leading, spacing: 16) {
                        Image(systemName: "iphone.and.macbook").font(.system(size: 48)).foregroundStyle(.cyan)
                        Text("Receive files from Android").font(.title2.bold())
                        Text("Connect both devices to the same Wi-Fi. Enter this Mac's IP and the temporary pairing code in DTD LINK on Android.")
                            .foregroundStyle(.secondary).frame(maxWidth: 560, alignment: .leading)
                        HStack {
                            Text("Mac IP").foregroundStyle(.secondary)
                            Text(server.localAddress).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                        }
                        HStack {
                            Text("Pairing code").foregroundStyle(.secondary)
                            Text(server.pairingCode).font(.system(.title, design: .monospaced).bold()).tracking(4).textSelection(.enabled)
                            Button("New code") { server.regenerateCode() }.buttonStyle(.bordered)
                        }
                        HStack {
                            Button(server.status.contains("Ready") ? "Server running" : "Start receiving") { server.start() }
                                .buttonStyle(.borderedProminent).tint(.cyan).disabled(server.status.contains("Ready"))
                            Button("Stop") { server.stop() }.buttonStyle(.bordered)
                        }
                        Text("Files are saved in Downloads / DTD LINK Received. Max file size: 100 MB.")
                            .font(.caption).foregroundStyle(.secondary)
                        if !server.receivedFiles.isEmpty {
                            Divider()
                            Text("Recently received").font(.headline)
                            ForEach(server.receivedFiles.prefix(5), id: \.self) { Text($0).font(.callout) }
                        }
                    }
                    .padding(28).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 20))
                } else if selectedTab == "Devices" {
                    Text("Pairing is local-network only in this first transfer build. Remote access and device history are planned.")
                        .foregroundStyle(.secondary)
                } else {
                    VStack(alignment: .leading, spacing: 18) {
                        Label("App Updates", systemImage: "arrow.down.circle.fill")
                            .font(.title2.bold()).foregroundStyle(.cyan)
                        Text("Current version: v0.1.1").foregroundStyle(.secondary)
                        Text(updater.status).font(.headline)
                        if !updater.latestVersion.isEmpty {
                            Text("Latest version: v\(updater.latestVersion)").foregroundStyle(.secondary)
                        }
                        if !updater.releaseNotes.isEmpty {
                            Text("What’s new").font(.headline)
                            Text(updater.releaseNotes).foregroundStyle(.secondary).textSelection(.enabled)
                        }
                        HStack(spacing: 12) {
                            Button {
                                Task { await updater.check() }
                            } label: {
                                Label(updater.isChecking ? "Checking…" : "Check for Updates", systemImage: "arrow.clockwise")
                            }
                            .buttonStyle(.borderedProminent).tint(.cyan).disabled(updater.isChecking)
                            if updater.downloadURL != nil && updater.status.contains("New version available") {
                                Button("Download & Install") { updater.downloadUpdate() }.buttonStyle(.bordered)
                            }
                        }
                        Text("Updates are downloaded from the official DTD website. Open the downloaded DMG and replace the app in Applications.")
                            .font(.caption).foregroundStyle(.secondary).frame(maxWidth: 560, alignment: .leading)
                        Divider()
                        Text("Local transfer server uses a temporary six-digit code. Keep both devices on a trusted Wi-Fi network.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(28).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 20))
                }
                Spacer(minLength: 0)
            }.padding(30).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(red: 0.025, green: 0.035, blue: 0.08))
        }
        .onAppear { server.start() }
        .onDisappear { server.stop() }
    }

    private func icon(for tab: String) -> String {
        switch tab {
        case "Transfer": return "arrow.left.arrow.right"
        case "Devices": return "desktopcomputer"
        case "Settings": return "gearshape"
        default: return "square.grid.2x2"
        }
    }
}
