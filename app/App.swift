import AppKit
import SwiftUI

struct ScanPiece: Decodable {
    let text: String
    let kind: String?
}

struct Detection: Decodable {
    let pieces: [ScanPiece]
}

struct Preview {
    let text: String
    let count: Int
    var unknown = 0
}

struct Conversation {
    private var originals: [String: String] = [:]
    private var tokens: [String: [Data: String]] = [:]
    var isEmpty: Bool { originals.isEmpty }

    mutating func protect(_ pieces: [ScanPiece], in source: String) -> Preview {
        var text = ""
        var count = 0
        for piece in pieces {
            guard let kind = piece.kind else { text += piece.text; continue }
            // Byte-exact keys also preserve distinct spellings and Unicode normalization.
            text += token(for: piece.text, kind: kind, in: source)
            count += 1
        }
        return Preview(text: text, count: count)
    }

    private static let marker = try! NSRegularExpression(pattern: #"\[[A-Za-z][A-Za-z0-9_ -]*_[A-Za-z0-9-]+\]"#)

    private mutating func token(for original: String, kind: String, in source: String) -> String {
        let key = Data(original.utf8)
        if let existing = tokens[kind]?[key] { return existing }
        var token: String
        repeat {
            let id = UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(16)
            token = "[\(kind)_\(id)]"
        } while originals[token] != nil || source.contains(token)
        tokens[kind, default: [:]][key] = token
        originals[token] = original
        return token
    }

    func canHide(_ selection: PreviewSelection?, in preview: Preview) -> Bool {
        guard let selection, selection.text.utf8.elementsEqual(preview.text.utf8),
              let range = Range(selection.range, in: preview.text),
              !preview.text[range].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return false }
        let text = preview.text as NSString
        return !Self.marker.matches(in: preview.text, range: NSRange(location: 0, length: text.length))
            .contains { match in
                NSIntersectionRange(selection.range, match.range).length > 0 &&
                    originals[text.substring(with: match.range)] != nil
            }
    }

    mutating func hide(_ selection: PreviewSelection, in preview: Preview) -> Preview? {
        guard canHide(selection, in: preview) else { return nil }
        let text = preview.text as NSString
        let original = text.substring(with: selection.range)
        let marker = token(for: original, kind: "MANUEL", in: preview.text)
        return Preview(text: text.replacingCharacters(in: selection.range, with: marker),
                       count: preview.count + 1)
    }

    func restore(_ reply: String) -> Preview {
        // Match against the reply once, so restored text can never trigger another substitution.
        let source = reply as NSString
        var cursor = 0
        var unknown = 0
        var chunks: [String] = []
        var count = 0
        for match in Self.marker.matches(in: reply, range: NSRange(location: 0, length: source.length)) {
            chunks.append(source.substring(with: NSRange(location: cursor, length: match.range.location - cursor)))
            let token = source.substring(with: match.range)
            if let original = originals[token] {
                chunks.append(original)
                count += 1
            } else {
                chunks.append(token)
                unknown += 1
            }
            cursor = NSMaxRange(match.range)
        }
        chunks.append(source.substring(from: cursor))
        return Preview(text: chunks.joined(), count: count, unknown: unknown)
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

enum LocalScan {
    static func run(_ text: String) throws -> Detection {
        guard let resources = Bundle.main.resourceURL else { throw CocoaError(.fileNoSuchFile) }
        let proc = Process()
        proc.executableURL = resources.appendingPathComponent("Runtime/bin/python3.11")
        proc.arguments = ["-I", "-B", resources.appendingPathComponent("scan.py").path]
        let cache = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: cache) }
        proc.currentDirectoryURL = cache
        proc.environment = ["HOME":cache.path, "TMPDIR":cache.path, "HF_HOME":cache.path,
                            "XDG_CACHE_HOME":cache.path, "HF_HUB_OFFLINE":"1", "TRANSFORMERS_OFFLINE":"1",
                            "HF_HUB_DISABLE_TELEMETRY":"1", "TOKENIZERS_PARALLELISM":"false",
                            "PATH":"/usr/bin:/bin", "LC_CTYPE":"UTF-8"]
        let input = Pipe()
        let output = Pipe()
        proc.standardInput = input
        proc.standardOutput = output
        proc.standardError = FileHandle.nullDevice
        let payload = try JSONSerialization.data(withJSONObject: ["text": text])
        try proc.run()
        defer { if proc.isRunning { proc.terminate() } }
        try input.fileHandleForWriting.write(contentsOf: payload)
        try input.fileHandleForWriting.close()
        let bytes = output.fileHandleForReading.readDataToEndOfFile()
        proc.waitUntilExit()
        guard proc.terminationStatus == 0 else { throw CocoaError(.executableRuntimeMismatch) }
        return try JSONDecoder().decode(Detection.self, from: bytes)
    }
}

struct ScanView: View {
    static let example = "Hej Mette Sørensen\n\nRing til mig på 00 24 68 10 inden fredag kl. 12. Min mail er line@example.com.\n\nVenlig hilsen\nLine Holm"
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
                              (protecting && (input.unicodeScalars.count > 4000 || protected != nil)))
                if busy { ProgressView().controlSize(.small); Text("Scanner lokalt…") }
                Spacer()
                if protecting { Text("\(input.unicodeScalars.count) / 4.000 tegn").foregroundStyle(.secondary) }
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
                        let board = NSPasteboard.general
                        board.prepareForNewContents(with: .currentHostOnly)
                        copied = board.setString(preview.text, forType: .string)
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
        win.center(); win.isReleasedWhenClosed = false
        self.window = win; win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct Juanonymizer {
    static func main() {
        if CommandLine.arguments.dropFirst().first == "--check-installation" {
            do {
                let detection = try LocalScan.run(ScanView.example)
                var session = Conversation()
                let result = session.protect(detection.pieces, in: ScanView.example)
                guard result.count >= 2, result.text.contains("[TELEFON_"), result.text.contains("[MAIL_"),
                      result.text.contains("[PERSON_"), !result.text.contains("line@example.com"),
                      !result.text.contains("00 24 68 10") else { exit(2) }
                let answer = "Tak! " + result.text + " [PERSON_FREMMED]"
                let restored = session.restore(answer)
                guard restored.text == "Tak! " + ScanView.example + " [PERSON_FREMMED]",
                      restored.count == result.count, restored.unknown == 1,
                      session.protect(detection.pieces, in: ScanView.example).text == result.text,
                      Conversation().restore(answer).count == 0 else { exit(3) }
                let selection = PreviewSelection(text: result.text, range: (result.text as NSString).range(of: "fredag"))
                guard let manual = session.hide(selection, in: result), manual.count == result.count + 1,
                      !manual.text.contains("fredag"), manual.text.contains("[MANUEL_"),
                      session.restore(manual.text).text == ScanView.example,
                      session.hide(selection, in: manual) == nil,
                      !session.canHide(PreviewSelection(text: manual.text, range: (manual.text as NSString).range(of: "MANUEL_")), in: manual),
                      Conversation().restore(manual.text).count == 0 else { exit(4) }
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
