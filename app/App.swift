import AppKit
import SwiftUI

struct ScanPiece: Decodable {
    let text: String
    let kind: String?
    let identity: String?
}

struct Detection: Decodable {
    let pieces: [ScanPiece]
    let checkedCache: String?
}

struct Preview {
    let text: String
    let count: Int
    var unknown = 0
}

struct Conversation {
    private var originals: [String: String] = [:]
    private var tokens: [String: [Data: String]] = [:]
    private var nextNumber: [String: Int] = [:]
    private var reserved: Set<String> = []
    private var nameForms: [String: [String]] = [:]
    var mappingCount: Int { originals.count }
    var isEmpty: Bool { originals.isEmpty }

    private static let marker = try! NSRegularExpression(
        pattern: #"\[[ \t]*([A-Za-zÆØÅæøå][A-Za-zÆØÅæøå0-9_ -]*?)[ \t]*_[ \t]*([A-Za-z0-9-]+)[ \t]*\]"#)

    private static func markers(in text: String) -> [(range: NSRange, key: String)] {
        let source = text as NSString
        return marker.matches(in: text, range: NSRange(location: 0, length: source.length)).map {
            let kind = source.substring(with: $0.range(at: 1)).uppercased()
            let number = source.substring(with: $0.range(at: 2)).uppercased()
            return ($0.range, "[\(kind)_\(number)]")
        }
    }

    private mutating func token(for original: String, kind: String, identity: String? = nil) -> String {
        let key = Data((identity ?? original).utf8)
        if let existing = tokens[kind]?[key] { return existing }
        var number = nextNumber[kind, default: 1]
        while reserved.contains("[\(kind)_\(number)]") { number += 1 }
        nextNumber[kind] = number + 1
        let token = "[\(kind)_\(number)]"
        tokens[kind, default: [:]][key] = token
        originals[token] = identity ?? original
        return token
    }

    mutating func protect(_ pieces: [ScanPiece], in source: String) -> Preview {
        let literals = Self.markers(in: source)
        reserved.formUnion(literals.map(\.key))
        var text = ""
        var count = 0
        var forms: [String: [String]] = [:]
        for piece in pieces {
            if let kind = piece.kind {
                let key = token(for: piece.text, kind: kind, identity: piece.identity)
                text += key
                if kind == "PERSON" { forms[key, default: []].append(piece.text) }
                count += 1
            } else if !literals.isEmpty && piece.text.contains("[") {
                // A literal from a later scan can spell an already issued token.
                let plain = NSMutableString(string: piece.text)
                for match in Self.markers(in: piece.text).reversed() where originals[match.key] != nil {
                    let literal = plain.substring(with: match.range)
                    plain.replaceCharacters(in: match.range, with: token(for: literal, kind: "SKJULT"))
                    count += 1
                }
                text += plain as String
            } else {
                text += piece.text
            }
        }
        nameForms.merge(forms) { _, latest in latest }
        return Preview(text: text, count: count)
    }

    func canHide(_ selection: PreviewSelection?, in preview: Preview) -> Bool {
        guard let selection, selection.text.utf8.elementsEqual(preview.text.utf8),
              let range = Range(selection.range, in: preview.text),
              !preview.text[range].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return false }
        return !Self.markers(in: preview.text).contains {
            originals[$0.key] != nil && NSIntersectionRange(selection.range, $0.range).length > 0
        }
    }

    mutating func hide(_ selection: PreviewSelection, in preview: Preview) -> Preview? {
        guard canHide(selection, in: preview) else { return nil }
        let text = preview.text as NSString
        let original = text.substring(with: selection.range)
        let marker = token(for: original, kind: "SKJULT")
        return Preview(text: text.replacingCharacters(in: selection.range, with: marker),
                       count: preview.count + 1)
    }

    func restore(_ reply: String) -> Preview {
        let source = reply as NSString
        let matches = Self.markers(in: reply)
        let totals = matches.reduce(into: [String: Int]()) { $0[$1.key, default: 0] += 1 }
        var used: [String: Int] = [:]
        var cursor = 0
        var unknown = 0
        var chunks: [String] = []
        for (range, key) in matches {
            chunks.append(source.substring(with: NSRange(location: cursor, length: range.location - cursor)))
            if let original = originals[key] {
                if let forms = nameForms[key], forms.count == totals[key] {
                    chunks.append(forms[used[key, default: 0]])
                } else {
                    chunks.append(original)
                }
                used[key, default: 0] += 1
            } else {
                chunks.append(source.substring(with: range))
                unknown += 1
            }
            cursor = NSMaxRange(range)
        }
        chunks.append(source.substring(from: cursor))
        return Preview(text: chunks.joined(), count: matches.count - unknown, unknown: unknown)
    }
}

struct PreviewSelection {
    let text: String
    let range: NSRange
}

struct SelectablePreview: NSViewRepresentable {
    let text: String
    @Binding var selection: PreviewSelection?

    final class Coordinator: NSObject, NSTextViewDelegate {
        let selection: Binding<PreviewSelection?>
        init(_ selection: Binding<PreviewSelection?>) { self.selection = selection }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let view = notification.object as? NSTextView else { return }
            let ranges = view.selectedRanges
            selection.wrappedValue = ranges.count == 1 && view.selectedRange().length > 0
                ? PreviewSelection(text: view.string, range: view.selectedRange()) : nil
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator($selection) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        let view = scroll.documentView as! NSTextView
        view.isEditable = false
        view.isSelectable = true
        view.isRichText = false
        view.font = .systemFont(ofSize: NSFont.systemFontSize)
        view.textContainerInset = NSSize(width: 6, height: 8)
        view.setAccessibilityLabel("Forhåndsvisning")
        view.delegate = context.coordinator
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        let view = scroll.documentView as! NSTextView
        guard !view.string.utf8.elementsEqual(text.utf8) else { return }
        // SwiftUI resets the binding when replacing a preview. Ignore AppKit's
        // selection notifications during the corresponding programmatic update.
        view.delegate = nil
        view.string = text
        view.setSelectedRange(NSRange(location: 0, length: 0))
        view.delegate = context.coordinator
    }
}

enum PrivateClipboard {
    static let concealed = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")

    static func write(_ text: String, to board: NSPasteboard = .general) -> Bool {
        let item = NSPasteboardItem()
        guard item.setString(text, forType: .string), item.setData(Data(), forType: concealed) else { return false }
        board.prepareForNewContents(with: .currentHostOnly)
        return board.writeObjects([item])
    }
}

enum LocalScan {
    // Each app instance owns its temporary directories and active children.
    private static let lock = NSLock()
    private static var children: [URL: Process] = [:]
    private static var closing = false

    static func stop() {
        lock.lock()
        closing = true
        let running = children
        lock.unlock()
        for (cache, process) in running {
            if process.isRunning { process.terminate(); process.waitUntilExit() }
            try? FileManager.default.removeItem(at: cache)
        }
    }

    static func run(_ text: String, privacyCheck: Bool = false) throws -> Detection {
        let args = ["scan.py"] + (privacyCheck ? ["--check-privacy"] : [])
        let bytes = try execute(args, input: JSONSerialization.data(withJSONObject: ["text": text]))
        return try JSONDecoder().decode(Detection.self, from: bytes)
    }

    static func checkReferenceScans() throws {
        let bytes = try execute(["Verification/scripts/verify-scans.py"], input: Data())
        FileHandle.standardOutput.write(bytes)
    }

    static func checkCLI() throws {
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
        let bytes = try execute(["Verification/scripts/verify-cli.py", support.path], input: Data())
        FileHandle.standardOutput.write(bytes)
    }

    private static func configuredProcess(_ script: [String], cache: URL) throws -> Process {
        let resources = try TerminalCLI.contentsDirectory().appendingPathComponent("Resources")
        let proc = Process()
        proc.executableURL = resources.appendingPathComponent("Runtime/bin/python3.11")
        proc.arguments = ["-I", "-B", resources.appendingPathComponent(script[0]).path] + Array(script.dropFirst())
        proc.currentDirectoryURL = cache
        proc.environment = ["HOME":cache.path, "TMPDIR":cache.path, "HF_HOME":cache.path,
                            "XDG_CACHE_HOME":cache.path, "HF_HUB_OFFLINE":"1", "TRANSFORMERS_OFFLINE":"1",
                            "HF_HUB_DISABLE_TELEMETRY":"1", "TOKENIZERS_PARALLELISM":"false",
                            "PATH":"/usr/bin:/bin", "LC_CTYPE":"UTF-8"]
        proc.standardError = FileHandle.nullDevice
        return proc
    }

    final class Worker {
        private let cache = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent(UUID().uuidString)
        private let proc: Process
        private let input = Pipe()
        private let output = Pipe()

        init() throws {
            proc = try LocalScan.configuredProcess(["scan.py", "--serve"], cache: cache)
            proc.standardInput = input
            proc.standardOutput = output
            try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: false,
                                                   attributes: [.posixPermissions: 0o700])
            do { try proc.run() }
            catch { try? FileManager.default.removeItem(at: cache); throw error }
        }

        var isRunning: Bool { proc.isRunning }

        func scan(_ text: String) throws -> Detection {
            var request = try JSONSerialization.data(withJSONObject: ["text": text])
            request.append(10)
            try input.fileHandleForWriting.write(contentsOf: request)
            var reply = Data()
            repeat {
                let block = output.fileHandleForReading.availableData
                guard !block.isEmpty else { throw CocoaError(.fileReadUnknown) }
                reply.append(block)
            } while reply.last != 10
            return try JSONDecoder().decode(Detection.self, from: reply)
        }

        deinit {
            try? input.fileHandleForWriting.close()
            if proc.isRunning { proc.terminate(); proc.waitUntilExit() }
            try? FileManager.default.removeItem(at: cache)
        }
    }

    private static func execute(_ script: [String], input payload: Data) throws -> Data {
        let cache = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let proc = try configuredProcess(script, cache: cache)
        let input = Pipe()
        let output = Pipe()
        proc.standardInput = input
        proc.standardOutput = output
        defer {
            _ = lock.withLock { children.removeValue(forKey: cache) }
            try? FileManager.default.removeItem(at: cache)
        }
        try lock.withLock {
            guard !closing else { throw CocoaError(.userCancelled) }
            try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: false,
                                                    attributes: [.posixPermissions: 0o700])
            try proc.run()
            children[cache] = proc
        }
        defer { if proc.isRunning { proc.terminate() } }
        try input.fileHandleForWriting.write(contentsOf: payload)
        try input.fileHandleForWriting.close()
        let bytes = output.fileHandleForReading.readDataToEndOfFile()
        proc.waitUntilExit()
        guard proc.terminationStatus == 0 else { throw CocoaError(.executableRuntimeMismatch) }
        return bytes
    }
}

struct ScanView: View {
    static let example = """
    Jeg kan ikke åbne vagtplanen efter opdateringen. Jeg er den eneste nattevagt og skal kende mine vagter inden weekenden. Kan I ringe inden fredag kl. 12?

    Line Holm
    Telefon: 00 24 68 10 · Mail: line@example.com
    CPR-nr.: 140280-0000
    """
    enum Mode: String, CaseIterable {
        case protect = "Beskyt tekst"
        case restore = "Gendan svar"
    }

    @State private var mode = Mode.protect
    @State private var conversation = Conversation()
    @State private var input = Self.example
    @State private var reply = ""
    @State private var protected: Preview?
    @State private var restored: Preview?
    @State private var busy = false
    @State private var failed = false
    @State private var copied = false
    @State private var selection: PreviewSelection?
    @State private var manuallyHidden = false
    @State private var confirmReset = false

    private var protecting: Bool { mode == .protect }
    private var preview: Preview? { protecting ? protected : restored }
    private var source: String { protecting ? input : reply }

    private func scanOrRestore() {
        copied = false
        selection = nil
        manuallyHidden = false
        if !protecting {
            restored = conversation.restore(reply)
            return
        }
        let original = input
        busy = true; failed = false; protected = nil
        Task {
            let detection = await Task.detached { try? LocalScan.run(original) }.value
            if let detection {
                protected = conversation.protect(detection.pieces, in: original)
            } else {
                failed = true
            }
            busy = false
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Picker("Handling", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented).labelsHidden().disabled(busy)
                Spacer()
                Button("Ny samtale") { confirmReset = true }.disabled(busy || conversation.isEmpty)
            }
            .onChange(of: mode) { copied = false; selection = nil }
            Label(protecting ? "Beskyt tekst" : "Gendan et svar", systemImage: protecting ? "lock.shield" : "lock.open")
                .font(.title.bold())
            Text(protecting ? "Scan teksten, før du kopierer den til din AI-chat." :
                    "Indsæt svaret fra din AI-chat med pladsholderne intakte.")
                .foregroundStyle(.secondary)
            TextEditor(text: protecting ? $input : $reply).font(.body).padding(5)
                .accessibilityLabel(protecting ? "Din tekst" : "Svar fra din AI-chat")
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.secondary.opacity(0.35)))
                .disabled(busy)
                .onChange(of: input) { protected = nil; selection = nil; manuallyHidden = false; copied = false; failed = false }
                .onChange(of: reply) { restored = nil; copied = false }
            HStack {
                Button(protecting ? "Scan tekst" : "Gendan oplysninger", action: scanOrRestore)
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(busy || source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              (protecting && (input.unicodeScalars.count > 100_000 || protected != nil)))
                Button("Ryd tekst") { if protecting { input = "" } else { reply = "" } }
                    .disabled(busy || source.isEmpty)
                    .help("Tømmer tekstfeltet. Samtalens koblinger bliver bevaret.")
                if busy { ProgressView().controlSize(.small); Text("Scanner lokalt…") }
                Spacer()
                if protecting { Text("\(input.unicodeScalars.count) / 100.000 tegn").foregroundStyle(.secondary) }
            }
            if protecting && input.unicodeScalars.count > 100_000 {
                Text("Del teksten i stykker på højst 100.000 tegn, og scan ét ad gangen.")
            }
            Divider()
            HStack {
                Text("Forhåndsvisning").font(.headline)
                Spacer()
                if protecting, let preview {
                    Button("Skjul og husk") {
                        guard let selection, let updated = conversation.hide(selection, in: preview) else { return }
                        protected = updated
                        self.selection = nil
                        manuallyHidden = true
                        copied = false
                    }
                    .disabled(!conversation.canHide(selection, in: preview))
                    .help("Markér synlig tekst i forhåndsvisningen for at skjule den.")
                }
            }
            Group {
                if protecting, let preview {
                    SelectablePreview(text: preview.text, selection: $selection)
                } else {
                    ScrollView {
                        Text(verbatim: preview?.text ?? (failed && protecting ? "Scanningen mislykkedes. Prøv igen." : ""))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                    }
                }
            }
            .frame(minHeight: 65)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.secondary.opacity(0.35)).allowsHitTesting(false))
            if let preview {
                HStack {
                    Label(status(preview), systemImage: "info.circle")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button(copied ? "Kopieret" : (protecting ? "Kopiér beskyttet tekst" : "Kopiér gendannet svar")) {
                        copied = PrivateClipboard.write(preview.text)
                    }.disabled(!protecting && preview.count == 0)
                }
            }
            Text("Gendannelse virker, indtil du starter en ny samtale eller lukker appen.")
                .font(.footnote).foregroundStyle(.secondary)
        }.padding(24).frame(minWidth: 570, idealWidth: 660, minHeight: 500, idealHeight: 550)
        .alert("Start en ny samtale?", isPresented: $confirmReset) {
            Button("Annuller", role: .cancel) {}
            Button("Start ny samtale", role: .destructive) {
                conversation = Conversation()
                input = ""; reply = ""; protected = nil; restored = nil
                mode = .protect; failed = false; copied = false
            }
        } message: { Text("Det sletter koblingerne til den nuværende samtale. Dens svar kan derefter ikke gendannes.") }
    }

    private func status(_ preview: Preview) -> String {
        if protecting {
            if manuallyHidden { return copied ? "Den opdaterede tekst er kopieret." : "Markeringen er skjult. Kopiér den opdaterede tekst." }
            return preview.count == 0 ? "Ingen fund. Markér selv tekst, du vil skjule." : "Gennemlæs teksten. Markér mere, hvis det skal skjules."
        }
        if preview.unknown > 0 {
            return "\(preview.count) gendannet. Ukendte pladsholdere er bevaret (\(preview.unknown))."
        }
        return preview.count == 0 ? "Ingen kendte pladsholdere i svaret." : "\(preview.count) gendannet. Kopien vil indeholde personoplysninger."
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow?
    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        let appMenu = NSMenu(title: "Juanonymizer")
        appMenu.addItem(withTitle: "Afslut Juanonymizer", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = NSMenu(title: "Rediger")
        for (name, action, key) in [("Klip", "cut:", "x"), ("Kopiér", "copy:", "c"), ("Sæt ind", "paste:", "v"), ("Vælg alt", "selectAll:", "a")] {
            edit.addItem(withTitle: name, action: NSSelectorFromString(action), keyEquivalent: key)
        }
        for submenu in [appMenu, edit] {
            let item = NSMenuItem()
            item.title = submenu.title; item.submenu = submenu; menu.addItem(item)
        }
        NSApp.mainMenu = menu
        let win = NSWindow(contentViewController: NSHostingController(rootView: ScanView()))
        win.title = "Juanonymizer"; win.setContentSize(NSSize(width: 640, height: 520))
        win.isRestorable = false
        win.center(); win.isReleasedWhenClosed = false
        self.window = win; win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationWillTerminate(_ notification: Notification) { LocalScan.stop() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct Juanonymizer {
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        if args == ["--check-cli"] {
            do { try LocalScan.checkCLI() } catch { exit(9) }
            return
        }
        if TerminalCLI.handles(args) { exit(TerminalCLI.run(args)) }
        if CommandLine.arguments.dropFirst().first == "--check-scans" {
            do { try LocalScan.checkReferenceScans() } catch { exit(9) }
            return
        }
        if CommandLine.arguments.dropFirst().first == "--check-privacy" {
            // Generated locally; the caller can search for it after this process exits.
            let canary = "demo-" + UUID().uuidString.lowercased() + "@example.com"
            do {
                let found = try LocalScan.run(canary, privacyCheck: true)
                guard let cache = found.checkedCache,
                      !FileManager.default.fileExists(atPath: cache) else { exit(13) }
                var session = Conversation()
                let result = session.protect(found.pieces, in: canary)
                let reply = session.restore(result.text)
                let board = NSPasteboard.withUniqueName()
                defer { board.releaseGlobally() }
                guard reply.text == canary, result.count == 1 else { exit(10) }
                for text in [result.text, reply.text] {
                    guard PrivateClipboard.write(text, to: board), board.types?.contains(PrivateClipboard.concealed) == true,
                          board.string(forType: .string) == text else { exit(11) }
                }
                print(canary)
            } catch { exit(12) }
            return
        }
        if CommandLine.arguments.dropFirst().first == "--check-installation" {
            do {
                let detection = try LocalScan.run(ScanView.example)
                var session = Conversation()
                let result = session.protect(detection.pieces, in: ScanView.example)
                guard result.count == 4, result.text.contains("[PERSON_1]"),
                      result.text.contains("Telefon: [TELEFON_1] · Mail: [MAIL_1]"),
                      result.text.contains("CPR-nr.: [CPR_1]"), result.text.contains("fredag kl. 12") else { exit(2) }
                let answer = "Tak! " + result.text + " [PERSON_FREMMED]"
                let restored = session.restore(answer)
                guard restored.text == "Tak! " + ScanView.example + " [PERSON_FREMMED]",
                      restored.count == result.count, restored.unknown == 1,
                      session.protect(detection.pieces, in: ScanView.example).text == result.text,
                      Conversation().restore(answer).count == 0 else { exit(3) }
                let selection = PreviewSelection(text: result.text, range: (result.text as NSString).range(of: "den eneste nattevagt"))
                guard let manual = session.hide(selection, in: result), manual.count == result.count + 1,
                      !manual.text.contains("den eneste nattevagt"), manual.text.contains("[SKJULT_1]"),
                      session.restore("Hjælp [SKJULT_1]. Ring til [PERSON_1] på [TELEFON_1].").text ==
                        "Hjælp den eneste nattevagt. Ring til Line Holm på 00 24 68 10.",
                      session.restore(manual.text).text == ScanView.example,
                      session.hide(selection, in: manual) == nil,
                      !session.canHide(PreviewSelection(text: manual.text, range: (manual.text as NSString).range(of: "SKJULT_")), in: manual),
                      Conversation().restore(manual.text).count == 0 else { exit(4) }
                var names = Conversation()
                let source = "Line Holm kom. Lines svar og Line Holms svar er ens. Holm er enig."
                let people = names.protect(try LocalScan.run(source).pieces, in: source)
                guard people.text == "[PERSON_1] kom. [PERSON_1]s svar og [PERSON_1]s svar er ens. [PERSON_1] er enig.",
                      names.restore(people.text).text == source,
                      names.restore("**[PERSON_1]** [person_1]s `[ PERSON_1 ]` [PERSON_99]").text ==
                        "**Line Holm** Line Holms `Line Holm` [PERSON_99]",
                      names.restore("[PERSON_99]").unknown == 1 else { exit(5) }
                // The short form can come first. The fallback is the person's
                // identity, independent of order and of the length of an alias.
                var shortFirst = Conversation()
                let sourceNames = ["Line", "Line Holm"].map {
                    ScanPiece(text: $0, kind: "PERSON", identity: "Line Holm")
                }
                let example = [sourceNames[0], ScanPiece(text: " / ", kind: nil, identity: nil), sourceNames[1]]
                let pair = shortFirst.protect(example, in: "Line / Line Holm")
                guard pair.text == "[PERSON_1] / [PERSON_1]",
                      shortFirst.restore(pair.text).text == "Line / Line Holm",
                      shortFirst.restore("[PERSON_1]").text == "Line Holm",
                      shortFirst.restore("[PERSON_1], [PERSON_1], [PERSON_1]").text == "Line Holm, Line Holm, Line Holm"
                else { exit(9) }
                let literal = "Tekst med [ person_1 ]."
                let escaped = names.protect([ScanPiece(text: literal, kind: nil, identity: nil)], in: literal)
                guard escaped.text == "Tekst med [SKJULT_1].",
                      names.restore(escaped.text).text == literal else { exit(6) }
                let collision = "[ person_1 ] Line"
                var fresh = Conversation()
                let first = fresh.protect([ScanPiece(text: "[ person_1 ] ", kind: nil, identity: nil),
                                           ScanPiece(text: "Line", kind: "PERSON", identity: nil)], in: collision)
                guard first.text == "[ person_1 ] [PERSON_2]", fresh.restore(first.text).text == collision else { exit(7) }
                let longSource = "Sara Lind hjælper. " + String(repeating: "Der er tid inden fredag kl. 12. ", count: 650) + "Sara er klar."
                var longSession = Conversation()
                let longResult = longSession.protect(try LocalScan.run(longSource).pieces, in: longSource)
                guard longResult.text.hasPrefix("[PERSON_1] hjælper."), longResult.text.hasSuffix("[PERSON_1] er klar."),
                      longSession.restore(longResult.text).text == longSource else { exit(8) }
                print("OK: lokal scanning, manuel markering og gendannelse af svar")
            } catch { exit(1) }
            return
        }
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate; app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
}
