import SwiftUI
import UniformTypeIdentifiers

@main struct InjectorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject var tunnel = Tunnel(AppInfo(name: "Payload Tunnel", port: 20840))
    var body: some Scene { MainWindow(title: "Payload Tunnel", tunnel: tunnel) { InjectorHome(tunnel: tunnel) } }
}

let injectorLook = Look(bg: Color(0x0B1B1E), surface: Color(0x11262A), raised: Color(0x1A363B), line: Color(0x28494F), text: Color(0xE9F4F2), muted: Color(0x8FB0AE),
                        accent: Color(0xC8F04B), onAccent: Color(0x1B2604), good: Color(0xC8F04B), bad: Color(0xFF9385), corner: 24)

struct Server: Codable, Identifiable, Equatable {
    enum Way: String, Codable, CaseIterable { case direct = "Direct", payload = "Payload", tls = "TLS / SNI" }
    var id = UUID()
    var name = "", host = "", port = "22", user = "", password = ""
    var way = Way.payload
    var proxy = "", payload = "", sni = ""
    // A server that came as a file from HTTP Injector or HA Tunnel Plus. Its
    // contents stay in the file; only the engine reads them.
    var file: String?
    var app: String?, kind: String?, note: String?
    var expires: Int64?

    static let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Payload Tunnel/files")
    var path: String { Server.folder.appendingPathComponent(file ?? "").path }
    var expired: Bool { expires.map { Date(timeIntervalSince1970: Double($0)) < Date() } ?? false }
    var subtitle: String {
        if file != nil { return expired ? "Expired" : "\(app ?? "File"), \(kind ?? "")" }
        return way == .tls && !sni.isEmpty ? "TLS as \(sni)" : way.rawValue
    }

    var command: [String: Any] {
        ["host": host.trimmingCharacters(in: .whitespaces), "port": Int(port) ?? 0, "user": user, "password": password,
         "proxy": way == .direct ? "" : proxy.trimmingCharacters(in: .whitespaces), "payload": way == .direct ? "" : payload, "tls": way == .tls, "sni": sni.trimmingCharacters(in: .whitespaces)]
    }
    var title: String { name.isEmpty ? (host.isEmpty ? "New server" : host) : name }
}

struct InjectorHome: View {
    @ObservedObject var tunnel: Tunnel
    @State private var servers: [Server] = []
    @State private var chosen: UUID?
    @State private var editing: Server?
    @State private var sharing = false
    @State private var dropping = false
    @State private var problem: String?
    @State private var adding: [String: Server] = [:]
    private let look = injectorLook
    private var current: Server? { servers.first { $0.id == chosen } ?? servers.first }

    var body: some View {
        VStack(spacing: 14) {
            Stream(state: tunnel.state, way: current?.way ?? .payload).frame(height: 176).padding(.top, 36)
            VStack(spacing: 5) {
                Text(tunnel.title).font(.system(size: 24, weight: .semibold)).foregroundStyle(look.text)
                Group {
                    switch tunnel.state {
                    case .connected: LiveStats(tunnel: tunnel)
                    case .connecting: Text("Connecting to \(current?.title ?? "")")
                    case .failed: Text(tunnel.detail)
                    case .off: Text(servers.isEmpty ? "Open a file or add a server to start" : current.map { "Ready to use \($0.title)" } ?? "")
                    }
                }.font(.system(size: 13)).foregroundStyle(look.muted).multilineTextAlignment(.center).frame(minHeight: 18)
            }
            HStack {
                Text("Servers").font(.system(size: 15, weight: .semibold)).foregroundStyle(look.text)
                Spacer()
                if !servers.isEmpty {
                    Button { pick() } label: { Label("Open file", systemImage: "folder") }.buttonStyle(.plain).keyboardShortcut("o")
                    Button { editing = Server() } label: { Label("Add", systemImage: "plus") }.buttonStyle(.plain).padding(.leading, 10)
                }
            }.font(.system(size: 13, weight: .semibold)).foregroundStyle(look.accent).padding(.top, 6)
            if servers.isEmpty { empty } else {
                ScrollView { LazyVStack(spacing: 8) { ForEach(servers) { row($0) } } }
            }
            Tools(tunnel: tunnel)
            Choices(tunnel: tunnel, sharing: $sharing)
            Button(tunnel.state == .connected ? "Disconnect" : tunnel.state == .connecting ? "Cancel" : "Connect") { tunnel.isOn ? tunnel.disconnect() : connect() }
                .buttonStyle(MainButton(filled: !tunnel.isOn)).disabled(servers.isEmpty).opacity(servers.isEmpty ? 0.4 : 1).keyboardShortcut(.defaultAction)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.look, look)
        .background(Backdrop(state: tunnel.state, look: look, second: Color(0x1E9E9A)))
        .onDrop(of: [.fileURL], isTargeted: $dropping) { items in
            for i in items { _ = i.loadObject(ofClass: URL.self) { url, _ in if let url { Task { @MainActor in add(url) } } } }
            return true
        }
        .overlay { if dropping && !servers.isEmpty { RoundedRectangle(cornerRadius: 12).strokeBorder(look.accent, lineWidth: 3).padding(4).allowsHitTesting(false) } }
        .onOpenURL { if $0.isFileURL { add($0) } }
        .alert("This file cannot be used", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) { Button("OK") {} } message: { Text(problem ?? "") }
        .onAppear { tunnel.connectNow = connect; tunnel.onFile = added }
        .sheet(isPresented: $sharing) { ShareSheet(tunnel: tunnel).environment(\.look, look) }
        .sheet(item: $editing) { s in
            let done: (ServerEditor.Change) -> Void = { change in
                switch change {
                case .save(let new):
                    if let i = servers.firstIndex(where: { $0.id == new.id }) { servers[i] = new } else { servers.append(new) }
                    choose(new.id)
                case .delete:
                    if tunnel.isOn && current?.id == s.id { tunnel.disconnect() }
                    if s.file != nil { try? FileManager.default.removeItem(atPath: s.path) }
                    servers.removeAll { $0.id == s.id }
                }
                save()
            }
            Group {
                if s.file != nil { FileDetails(server: s, done: done) } else { ServerEditor(server: s, isNew: !servers.contains { $0.id == s.id }, done: done) }
            }.environment(\.look, look)
        }
        .modifier(Shell(tunnel: tunnel, look: look, width: 420, height: 810))
        .preferredColorScheme(.dark)
        #if SNAP
        .onAppear {
            servers = [Server(name: "My server", host: "ssh.example.com", user: "me", way: .tls, payload: "GET / HTTP/1.1[crlf]Host: www.example.com[crlf]Upgrade: websocket[crlf][crlf]", sni: "www.example.com"), Server(name: "Friend's file", file: "a.ehi", app: "HTTP Injector", kind: "SSH", note: "Works on any network.\nAsk me for a new file in March.", expires: 1_803_000_000), Server(name: "Work", file: "b.hat", app: "HA Tunnel Plus", kind: "VLESS")]
            if Snapshot.env["SNAP_EMPTY"] != nil { servers = [] }
            if let f = Snapshot.env["SNAP_ADD"] { servers = []; f.split(separator: ":").forEach { add(URL(fileURLWithPath: String($0))) } }
            if Snapshot.env["SNAP_FILE"] != nil { editing = servers[1] }
            if Snapshot.env["SNAP_EDIT"] != nil { editing = servers[0] }
        }
        #else
        .onAppear { if servers.isEmpty { servers = Secrets.load("Payload Tunnel", [Server].self) ?? []; chosen = UserDefaults.standard.string(forKey: "chosen").flatMap(UUID.init) } }
        #endif
    }

    private func connect() {
        guard let s = current else { return }
        tunnel.connect(s.file != nil ? ["mode": "file", "path": s.path] : ["mode": "inject", "inject": s.command])
    }

    private func pick() {
        let p = NSOpenPanel()
        p.allowsMultipleSelection = true
        p.allowedContentTypes = ["ehi", "hat", "ha"].compactMap { UTType(filenameExtension: $0) }
        p.message = "Choose files from HTTP Injector or HA Tunnel Plus"
        if p.runModal() == .OK { p.urls.forEach(add) }
    }

    /// Keeps a private copy, still encrypted, and asks the engine whether it works.
    private func add(_ url: URL) {
        let ext = url.pathExtension.lowercased()
        guard ["ehi", "hat", "ha"].contains(ext) else { problem = "Choose a file that ends in .ehi or .hat."; return }
        let id = UUID(), copy = Server.folder.appendingPathComponent("\(id.uuidString).\(ext)")
        let allowed = url.startAccessingSecurityScopedResource()
        defer { if allowed { url.stopAccessingSecurityScopedResource() } }
        do {
            try FileManager.default.createDirectory(at: Server.folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            try Data(contentsOf: url).write(to: copy)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: copy.path)
        } catch { problem = "That file could not be read."; return }
        adding[copy.path] = Server(id: id, name: url.deletingPathExtension().lastPathComponent, file: copy.lastPathComponent)
        tunnel.send(["cmd": "inspect", "path": copy.path])
    }

    private func added(_ f: FileStatus) {
        guard var s = adding.removeValue(forKey: f.path) else { return }
        if let e = f.error {
            try? FileManager.default.removeItem(atPath: f.path)
            problem = "\(s.name): \(e)."
            return
        }
        (s.app, s.kind, s.note, s.expires) = (f.app, f.kind, f.note, f.expires)
        withAnimation { servers.append(s) }
        choose(s.id)
        save()
    }

    private func choose(_ id: UUID) {
        chosen = id
        UserDefaults.standard.set(id.uuidString, forKey: "chosen")
    }
    private func save() { Secrets.save("Payload Tunnel", servers) }

    private var empty: some View {
        VStack(spacing: 14) {
            Button { pick() } label: {
                VStack(spacing: 12) {
                    HStack(spacing: -4) {
                        FileCard(name: ".ehi", color: Color(0x4BD8F0)).rotationEffect(.degrees(-9))
                        FileCard(name: ".hat", color: Color(0xFFB84B)).rotationEffect(.degrees(9))
                    }
                    Text("Drop a file here, or click to choose").font(.system(size: 15, weight: .semibold)).foregroundStyle(look.text)
                    Text("From HTTP Injector or HA Tunnel Plus").font(.system(size: 12.5)).foregroundStyle(look.muted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(look.surface.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(look.accent.opacity(dropping ? 1 : 0.4), style: StrokeStyle(lineWidth: 1.5, dash: [7, 6])))
                .contentShape(Rectangle())
            }.buttonStyle(.plain)
            Button("Enter server details by hand") { editing = Server() }.buttonStyle(.plain).font(.system(size: 13, weight: .semibold)).foregroundStyle(look.accent)
        }
    }

    private func row(_ s: Server) -> some View {
        let on = s.id == current?.id
        return Button {
            guard s.id != chosen else { return }
            choose(s.id)
            if tunnel.isOn { connect() }
        } label: {
            HStack(spacing: 12) {
                Circle().strokeBorder(on ? look.accent : look.line, lineWidth: on ? 6 : 2).frame(width: 20, height: 20)
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.title).font(.system(size: 14, weight: .medium)).foregroundStyle(look.text).lineLimit(1)
                    Text(s.subtitle).font(.system(size: 12)).foregroundStyle(s.expired ? look.bad : look.muted).lineLimit(1)
                }
                Spacer()
                if on && tunnel.state == .connected { Text("\(tunnel.country.flag) \(tunnel.ping) ms").font(.system(size: 12)).monospacedDigit().foregroundStyle(look.muted) }
                Button { editing = s } label: { Image(systemName: s.file == nil ? "slider.horizontal.3" : "info.circle").font(.system(size: 14)).frame(width: 28, height: 28).contentShape(Rectangle()) }.buttonStyle(.plain).foregroundStyle(look.muted).accessibilityLabel(s.file == nil ? "Edit \(s.title)" : "About \(s.title)")
            }.frame(height: 56)
        }.buttonStyle(RowButton()).accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// A sheet of paper with a file type on it.
struct FileCard: View {
    let name: String
    let color: Color
    var body: some View {
        RoundedRectangle(cornerRadius: 9, style: .continuous).fill(LinearGradient(colors: [.white, Color(0xDDE9E8)], startPoint: .top, endPoint: .bottom))
            .frame(width: 58, height: 74)
            .overlay(alignment: .top) { VStack(spacing: 5) { ForEach([34, 26, 30], id: \.self) { Capsule().fill(Color(0xB9CBCB)).frame(width: $0, height: 4) } }.padding(.top, 13) }
            .overlay(alignment: .bottom) { Text(name).font(.system(size: 13, weight: .heavy, design: .rounded)).foregroundStyle(Color(0x0B1B1E)).frame(width: 58, height: 25).background(color) }
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .shadow(color: .black.opacity(0.4), radius: 9, y: 5)
    }
}

/// What may be shown about a file: everything but the server.
struct FileDetails: View {
    @State var server: Server
    let done: (ServerEditor.Change) -> Void
    @Environment(\.look) var look
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                FileCard(name: "." + ((server.file as NSString?)?.pathExtension ?? ""), color: server.app == "HTTP Injector" ? Color(0x4BD8F0) : Color(0xFFB84B))
                VStack(alignment: .leading, spacing: 4) {
                    Text(server.title).font(.system(size: 20, weight: .semibold)).foregroundStyle(look.text).lineLimit(2)
                    Text("\(server.app ?? "File"), \(server.kind ?? "")").font(.system(size: 13)).foregroundStyle(look.muted)
                    if let e = server.expires { Text("\(server.expired ? "Expired" : "Works until") \(Date(timeIntervalSince1970: Double(e)).formatted(date: .abbreviated, time: .shortened))").font(.system(size: 13)).foregroundStyle(server.expired ? look.bad : look.muted) }
                }
            }
            Field(label: "Name", text: $server.name)
            if let n = server.note, !n.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Message from the sender").font(.system(size: 12, weight: .medium)).foregroundStyle(look.muted)
                    ScrollView { Text(n).font(.system(size: 13)).foregroundStyle(look.text).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
                        .frame(maxHeight: 130).fixedSize(horizontal: false, vertical: true).padding(12).background(RoundedRectangle(cornerRadius: 11).fill(look.raised))
                }
            }
            Label("The server's details stay hidden, as the sender intended.", systemImage: "lock.fill").font(.system(size: 12.5)).foregroundStyle(look.muted)
            HStack(spacing: 10) {
                Button("Remove", role: .destructive) { done(.delete); dismiss() }.buttonStyle(.plain).foregroundStyle(look.bad)
                Spacer()
                Button("Cancel") { dismiss() }.buttonStyle(.plain).foregroundStyle(look.muted).keyboardShortcut(.cancelAction).padding(.trailing, 8)
                Button("Save") { done(.save(server)); dismiss() }.buttonStyle(MainButton()).frame(width: 120)
            }.font(.system(size: 14, weight: .medium))
        }.padding(22).frame(width: 400).background(look.surface)
    }
}

struct ServerEditor: View {
    enum Change { case save(Server), delete }
    @State var server: Server
    let isNew: Bool
    let done: (Change) -> Void
    @Environment(\.look) var look
    @Environment(\.dismiss) var dismiss
    @State private var site = ""

    private static let samples: [(String, String)] = [
        ("Standard CONNECT", "CONNECT [host_port] HTTP/1.1[crlf]Host: SITE[crlf][crlf]"),
        ("WebSocket", "GET / HTTP/1.1[crlf]Host: SITE[crlf]Upgrade: websocket[crlf]Connection: Upgrade[crlf][crlf]"),
        ("Front request, split", "GET http://SITE/ HTTP/1.1[crlf]Host: SITE[crlf][crlf][split]CONNECT [host_port] HTTP/1.1[crlf][crlf]"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(isNew ? "Add a server" : "Edit server").font(.system(size: 20, weight: .semibold)).foregroundStyle(look.text)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    Field(label: "Name", text: $server.name, hint: "Optional")
                    HStack(spacing: 10) { Field(label: "SSH address", text: $server.host, hint: "ssh.example.com"); Field(label: "Port", text: $server.port, hint: "22").frame(width: 84) }
                    HStack(spacing: 10) { Field(label: "User name", text: $server.user); Field(label: "Password", text: $server.password, secret: true) }
                    Tabs(choice: $server.way, names: Server.Way.allCases.map { ($0, $0.rawValue) }).padding(.top, 4)
                    if server.way != .direct {
                        if server.way == .tls { Field(label: "SNI, the site name to show", text: $server.sni, hint: "www.example.com") }
                        Field(label: "Proxy", text: $server.proxy, hint: "Optional, as address:port", mono: true)
                        HStack {
                            Text("Payload").font(.system(size: 12, weight: .medium)).foregroundStyle(look.muted)
                            Spacer()
                            Menu("Insert a sample") { ForEach(Self.samples, id: \.0) { s in Button(s.0) { server.payload = s.1.replacingOccurrences(of: "SITE", with: server.sni.isEmpty ? "[host]" : server.sni) } } }
                                .menuStyle(.borderlessButton).fixedSize().font(.system(size: 12))
                        }
                        TextEditor(text: $server.payload).font(.system(size: 12.5, design: .monospaced)).scrollContentBackground(.hidden).foregroundStyle(look.text)
                            .padding(8).frame(height: 96).background(RoundedRectangle(cornerRadius: 11).fill(look.raised)).accessibilityLabel("Payload")
                        Text("You can use [host_port], [host], [port], [crlf], [lf], [split] and [ua].").font(.system(size: 12)).foregroundStyle(look.muted)
                    }
                }
            }
            HStack(spacing: 10) {
                if !isNew { Button("Delete", role: .destructive) { done(.delete); dismiss() }.buttonStyle(.plain).foregroundStyle(look.bad) }
                Spacer()
                Button("Cancel") { dismiss() }.buttonStyle(.plain).foregroundStyle(look.muted).keyboardShortcut(.cancelAction).padding(.trailing, 8)
                Button("Save") { done(.save(server)); dismiss() }.buttonStyle(MainButton()).frame(width: 120).disabled(server.host.isEmpty || server.user.isEmpty).opacity(server.host.isEmpty || server.user.isEmpty ? 0.45 : 1)
            }.font(.system(size: 14, weight: .medium))
        }.padding(20).frame(width: 400, height: 640).background(look.surface)
    }
}

/// The request as it travels: characters that run through a gate to the server.
struct Stream: View {
    let state: ConnectionState
    let way: Server.Way
    @Environment(\.accessibilityReduceMotion) private var still
    private let look = injectorLook
    private var text: [Character] { Array(way == .direct ? "SSH-2.0 " : way == .tls ? "TLS hello " : "GET / HTTP/1.1 Host: ") }
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still || state == .off || state == .failed)) { t in
            Canvas { c, size in
                let speed = state == .connecting ? 60.0 : 34.0
                let time = state == .off || state == .failed ? 0 : t.date.timeIntervalSinceReferenceDate * speed
                let gate = size.width / 2, step = 13.0
                for lane in 0..<7 {
                    let y = size.height * (Double(lane) + 0.5) / 7, dir = lane.isMultiple(of: 2) ? 1.0 : -1.0
                    let strength = 1 - abs(Double(lane) - 3) / 4.2
                    let shift = time.truncatingRemainder(dividingBy: step * Double(text.count))
                    let base = floor(shift / step)
                    for i in -1...Int(size.width / step) + 1 {
                        let x = Double(i) * step + (shift - base * step) * dir
                        let idx = ((i - Int(base * dir) + lane * 5) % text.count + text.count) % text.count
                        let past = dir > 0 ? x > gate : x < gate
                        let edge = min(1, max(0, min(x, size.width - x) / 70))
                        let color = past && state == .connected || past && state == .connecting ? look.accent : look.muted
                        c.draw(Text(String(past ? "•" : text[idx])).font(.system(size: 13, weight: .medium, design: .monospaced)).foregroundColor(color.opacity(edge * strength * (past ? 0.95 : 0.55))), at: CGPoint(x: x, y: y))
                    }
                }
                let ring = CGRect(x: gate - 34, y: size.height / 2 - 72, width: 68, height: 144)
                let lit = state == .connected || state == .connecting
                c.fill(Path(roundedRect: ring, cornerRadius: 34), with: .color(look.bg))
                c.stroke(Path(roundedRect: ring, cornerRadius: 34), with: .color(lit ? look.accent : look.line), lineWidth: 3)
                c.draw(Text(Image(systemName: state == .connected ? "checkmark" : state == .failed ? "xmark" : "chevron.right.2")).font(.system(size: 22, weight: .bold)).foregroundColor(state == .failed ? look.bad : lit ? look.accent : look.muted), at: CGPoint(x: gate, y: size.height / 2))
            }
        }.accessibilityHidden(true)
    }
}
