import SwiftUI
import UniformTypeIdentifiers
import WidgetKit

/// All that the reader keeps in the app, in one file.
struct BackupFile: FileDocument {
    static let readableContentTypes: [UTType] = [.propertyList, .xmlPropertyList, .binaryPropertyList]
    var data: Data

    private static let own: [String] = ["saved", "lastPage", "ribbon", "khatm", "finished", "zikr", "tasbih", "notes", "memory", "readDays", "readGoal", "memTimes", "memRest", "pictureLook", "pictureMeaning", "tracker", "owed", "owedMade", "madhhab", "reciter", "speed", "times",
                                        "adhanOn", "adhanBefore", "popupOn", "popupEvery", "popupKind", "reminderOn", "reminderMinutes", "kahfOn", "kidStars", "kidTimes", "nightOn", "hadithOn", "savedHadith", "liveOn", "fastHour", "fastWeek", "fastWhite", "fastAshura", "fastArafah", "fastShawwal", "tajweed", Key.turning, Key.readerScale]
        + Prayer.prayers.map { "adhan-\($0.key)" }
    private static let shared = [Key.minutes, Key.font, Key.language, Key.pageStyle, Key.hiddenBooks, Key.textSize, Key.showHijri, Key.hijriOffset, Key.look, Key.place, Key.offsets, Key.digits]

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }

    init() {
        func read(_ keys: [String], _ store: UserDefaults) -> [String: Any] {
            Dictionary(uniqueKeysWithValues: keys.compactMap { key in store.object(forKey: key).map { (key, $0) } })
        }
        let all: [String: Any] = ["app": "quran", "version": 1, "date": Date(), "own": read(Self.own, .standard), "shared": read(Self.shared, SharedStore.defaults)]
        data = (try? PropertyListSerialization.data(fromPropertyList: all, format: .xml, options: 0)) ?? Data()
    }

    static var name: String { "Quran backup \(WorshipStore.key(.now))" }

    /// Puts everything back. Only known keys are taken from the file.
    static func restore(_ data: Data) -> Bool {
        guard let all = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any], all["app"] as? String == "quran",
              let mine = all["own"] as? [String: Any], let other = all["shared"] as? [String: Any] else { return false }
        for (keys, values, store) in [(own, mine, UserDefaults.standard), (shared, other, SharedStore.defaults)] {
            for key in keys {
                if let value = values[key] { store.set(value, forKey: key) } else { store.removeObject(forKey: key) }
            }
        }
        UserDefaults.standard.set(all["date"] as? Date, forKey: "lastBackup")
        return true
    }
}

struct BackupView: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var prayer: PrayerStore
    @EnvironmentObject private var zikr: ZikrStore
    @EnvironmentObject private var worship: WorshipStore
    @EnvironmentObject private var notes: NoteStore
    @EnvironmentObject private var memory: MemoryStore
    @EnvironmentObject private var reading: ReadingStore
    @EnvironmentObject private var theme: Theme
    @State private var saving = false
    @State private var opening = false
    @State private var file = BackupFile()
    @State private var waiting: Data?
    @State private var message: String?
    @State private var last = UserDefaults.standard.object(forKey: "lastBackup") as? Date

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 18) {
                    Tile(icon: "arrow.up.doc.fill", color: 0x1FAE86, size: 84)
                    Text(tr("backupHint")).font(.subheadline).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.85))
                }
                .padding(.vertical, 18).padding(.horizontal, 24)
                card {
                    action("square.and.arrow.up.fill", 0x3A86D8, "backupSave", "backupSaveHint") {
                        file = BackupFile()
                        saving = true
                    }
                    line
                    action("arrow.down.doc.fill", 0xE39A45, "backupOpen", "backupOpenHint") { opening = true }
                }
                if let last {
                    card {
                        HStack {
                            Text(tr("lastBackup")).font(.headline)
                            Spacer()
                            Text(last.formatted(.dateTime.day().month().year().hour().minute().locale(Digits.locale)))
                                .font(.subheadline).foregroundStyle(Color.mintAccent)
                        }
                    }
                }
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("backup")).navigationBarTitleDisplayMode(.inline)
        .fileExporter(isPresented: $saving, document: file, contentType: .propertyList, defaultFilename: BackupFile.name) { result in
            if case .success = result {
                last = .now
                UserDefaults.standard.set(last, forKey: "lastBackup")
                message = tr("backupDone")
            }
        }
        .fileImporter(isPresented: $opening, allowedContentTypes: BackupFile.readableContentTypes) { result in
            guard case .success(let url) = result else { return }
            let open = url.startAccessingSecurityScopedResource()
            defer { if open { url.stopAccessingSecurityScopedResource() } }
            waiting = try? Data(contentsOf: url)
            if waiting == nil { message = tr("backupBad") }
        }
        .alert(tr("backupAsk"), isPresented: Binding(get: { waiting != nil }, set: { if !$0 { waiting = nil } })) {
            Button(tr("backupReplace"), role: .destructive) {
                if let data = waiting, BackupFile.restore(data) {
                    library.reload()
                    worship.reload()
                    notes.reload()
                    memory.reload()
                    reading.reload()
                    zikr.reload()
                    prayer.reload()
                    theme.update()
                    WidgetCenter.shared.reloadAllTimelines()
                    message = tr("backupBack")
                } else {
                    message = tr("backupBad")
                }
            }
            Button(tr("close"), role: .cancel) {}
        } message: { Text(tr("backupAskHint")) }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) { Button("OK") {} }
    }

    private func action(_ icon: String, _ color: UInt32, _ title: String, _ hint: String, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            HStack(spacing: 12) {
                Tile(icon: icon, color: color)
                VStack(alignment: .leading, spacing: 3) {
                    Text(tr(title)).font(.headline)
                    Text(tr(hint)).font(.caption).foregroundStyle(.white.opacity(0.75))
                }
                Spacer()
                Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.5))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
