import AVFoundation
import MediaPlayer
import SwiftUI
import UIKit

struct Reciter: Identifiable, Hashable {
    enum Kind: String, CaseIterable { case murattal, mujawwad, muallim }
    /// The folder at everyayah.com, and on the phone.
    let id: String
    let arabic: String
    let latin: String
    var kind = Kind.murattal
    var name: String { Language.current == .en ? latin : arabic }

    // Each folder was checked to have all 6236 ayat
    static let all = [
        Reciter(id: "Alafasy_64kbps", arabic: "مشاري العفاسي", latin: "Mishary Alafasy"),
        Reciter(id: "Husary_64kbps", arabic: "محمود خليل الحصري", latin: "Mahmoud Al-Husary"),
        Reciter(id: "Minshawy_Murattal_128kbps", arabic: "محمد صديق المنشاوي", latin: "Al-Minshawi"),
        Reciter(id: "Abdul_Basit_Murattal_64kbps", arabic: "عبد الباسط عبد الصمد", latin: "Abdul Basit"),
        Reciter(id: "Abdurrahmaan_As-Sudais_64kbps", arabic: "عبد الرحمن السديس", latin: "As-Sudais"),
        Reciter(id: "Saood_ash-Shuraym_64kbps", arabic: "سعود الشريم", latin: "Ash-Shuraim"),
        Reciter(id: "MaherAlMuaiqly128kbps", arabic: "ماهر المعيقلي", latin: "Maher Al-Muaiqly"),
        Reciter(id: "Ghamadi_40kbps", arabic: "سعد الغامدي", latin: "Saad Al-Ghamdi"),
        Reciter(id: "Yasser_Ad-Dussary_128kbps", arabic: "ياسر الدوسري", latin: "Yasser Ad-Dussary"),
        Reciter(id: "Abu_Bakr_Ash-Shaatree_64kbps", arabic: "أبو بكر الشاطري", latin: "Ash-Shatri"),
        Reciter(id: "Nasser_Alqatami_128kbps", arabic: "ناصر القطامي", latin: "Nasser Al-Qatami"),
        Reciter(id: "Hudhaify_64kbps", arabic: "علي الحذيفي", latin: "Al-Hudhaify"),
        Reciter(id: "Muhammad_Ayyoub_64kbps", arabic: "محمد أيوب", latin: "Muhammad Ayyub"),
        Reciter(id: "Ali_Jaber_64kbps", arabic: "علي جابر", latin: "Ali Jaber"),
        Reciter(id: "ahmed_ibn_ali_al_ajamy_128kbps", arabic: "أحمد العجمي", latin: "Ahmed Al-Ajmi"),
        Reciter(id: "Fares_Abbad_64kbps", arabic: "فارس عباد", latin: "Fares Abbad"),
        Reciter(id: "Hani_Rifai_64kbps", arabic: "هاني الرفاعي", latin: "Hani Ar-Rifai"),
        Reciter(id: "Muhammad_Jibreel_64kbps", arabic: "محمد جبريل", latin: "Muhammad Jibreel"),
        Reciter(id: "Abdullaah_3awwaad_Al-Juhaynee_128kbps", arabic: "عبد الله الجهني", latin: "Abdullah Al-Juhani"),
        Reciter(id: "Mohammad_al_Tablaway_64kbps", arabic: "محمد محمود الطبلاوي", latin: "At-Tablawi"),
        Reciter(id: "mahmoud_ali_al_banna_32kbps", arabic: "محمود علي البنا", latin: "Mahmoud Al-Banna"),
        Reciter(id: "Minshawy_Mujawwad_64kbps", arabic: "المنشاوي (مجوّد)", latin: "Al-Minshawi (Mujawwad)", kind: .mujawwad),
        Reciter(id: "Abdul_Basit_Mujawwad_128kbps", arabic: "عبد الباسط (مجوّد)", latin: "Abdul Basit (Mujawwad)", kind: .mujawwad),
        Reciter(id: "Husary_Mujawwad_64kbps", arabic: "الحصري (مجوّد)", latin: "Al-Husary (Mujawwad)", kind: .mujawwad),
        Reciter(id: "Husary_Muallim_128kbps", arabic: "الحصري (المعلّم)", latin: "Al-Husary (teaching)", kind: .muallim)
    ]
}

/// The recitations on the phone. An ayah that was played once stays, so it plays offline later.
enum AudioFiles {
    static let folder: URL = {
        var url = URL.applicationSupportDirectory.appending(path: "recitations")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
        return url
    }()
    static func name(_ ayah: Int) -> String {
        let a = Quran.all[ayah - 1]
        return String(format: "%03d%03d.mp3", a.surah, a.number)
    }
    static func local(_ reciter: String, _ ayah: Int) -> URL { folder.appending(path: reciter).appending(path: name(ayah)) }
    static func has(_ reciter: String, _ ayah: Int) -> Bool { FileManager.default.fileExists(atPath: local(reciter, ayah).path) }

    static func fetch(_ reciter: String, _ ayah: Int) async throws -> URL {
        let file = local(reciter, ayah)
        if FileManager.default.fileExists(atPath: file.path) { return file }
        guard let address = URL(string: "https://everyayah.com/data/\(reciter)/\(name(ayah))") else { throw URLError(.badURL) }
        let (temporary, response) = try await URLSession.shared.download(from: address)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? FileManager.default.moveItem(at: temporary, to: file)
        guard FileManager.default.fileExists(atPath: file.path) else { throw URLError(.cannotCreateFile) }
        return file
    }
    /// Bytes that a reciter uses on the phone.
    static func size(_ reciter: String) -> Int {
        let files = try? FileManager.default.contentsOfDirectory(at: folder.appending(path: reciter), includingPropertiesForKeys: [.fileSizeKey])
        return (files ?? []).reduce(0) { $0 + ((try? $1.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0) }
    }
    static func delete(_ reciter: String) { try? FileManager.default.removeItem(at: folder.appending(path: reciter)) }
}

@MainActor
final class Player: NSObject, ObservableObject, AVAudioPlayerDelegate {
    /// The ayah that is being read. Nil when the player is closed.
    @Published private(set) var ayah: Int?
    @Published private(set) var isPlaying = false
    @Published private(set) var isLoading = false
    @Published private(set) var failed = false
    @Published private(set) var sleepAt: Date?
    /// While memorizing: these ayat go round, with a rest after each reading.
    @Published private(set) var passage: ClosedRange<Int>?
    private var passageTimes = 1, rest = 0.0
    /// How often the whole passage was heard.
    @Published private(set) var rounds = 0
    @Published var reciter: String { didSet { store.set(reciter, forKey: "reciter"); if ayah != nil, reciter != oldValue { restart() } } }
    @Published var speed: Double { didSet { store.set(speed, forKey: "speed"); sound?.rate = Float(speed); announce() } }
    /// How many times each ayah is read. 0 is without end.
    @Published var times: Int { didSet { store.set(times, forKey: "times") } }
    /// "surah", "juz" or "all": where the reading stops.
    @Published var until: String { didSet { store.set(until, forKey: "until") } }

    private let store = UserDefaults.standard
    private var sound: AVAudioPlayer?
    private var work: Task<Void, Never>?
    private var ahead: Task<Void, Never>?
    private var sleep: Task<Void, Never>?
    private var played = 0
    private var inBasmala = false
    private var isReady = false

    override init() {
        let saved = store.string(forKey: "reciter") ?? ""
        reciter = Reciter.all.contains { $0.id == saved } ? saved : Reciter.all[0].id
        speed = store.double(forKey: "speed") > 0 ? store.double(forKey: "speed") : 1
        times = store.object(forKey: "times") as? Int ?? 1
        until = store.string(forKey: "until") ?? "surah"
        super.init()
    }

    var title: String { Reciter.all.first { $0.id == reciter }?.name ?? "" }

    func playPassage(_ ayat: ClosedRange<Int>, times: Int, rest: Double) {
        passage = ayat
        passageTimes = times
        rounds = 0
        self.rest = rest
        play(from: ayat.lowerBound)
    }
    func play(from id: Int) {
        if let passage, !passage.contains(id) { self.passage = nil }
        prepare()
        played = 0
        let first = Quran.all[id - 1]
        ayah = id
        // Surahs begin with the basmala, but for Al-Fatihah, which has it as an ayah, and At-Tawbah
        inBasmala = passage == nil && first.number == 1 && first.surah != 1 && first.surah != 9
        load(inBasmala ? 1 : id)
    }
    func toggle() {
        guard ayah != nil else { return }
        if isPlaying { pause() } else if let sound, !failed { sound.play(); isPlaying = true; announce() } else { restart() }
    }
    func pause() {
        work?.cancel()
        isLoading = false
        sound?.pause()
        isPlaying = false
        announce()
    }
    func move(_ step: Int) {
        guard let ayah, (1...Quran.all.count).contains(ayah + step) else { return }
        play(from: ayah + step)
    }
    func close() {
        work?.cancel()
        ahead?.cancel()
        sleep?.cancel()
        sound?.stop()
        sound = nil
        ayah = nil
        passage = nil
        isPlaying = false
        isLoading = false
        failed = false
        sleepAt = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    func setSleep(_ minutes: Int) {
        sleep?.cancel()
        sleepAt = minutes > 0 ? .now.addingTimeInterval(Double(minutes) * 60) : nil
        guard minutes > 0 else { return }
        sleep = Task { [weak self] in
            try? await Task.sleep(for: .seconds(minutes * 60))
            guard !Task.isCancelled else { return }
            self?.pause()
            self?.sleepAt = nil
        }
    }

    // MARK: One ayah after another

    private func restart() { if let ayah { play(from: ayah) } }

    private func load(_ id: Int) {
        work?.cancel()
        sound?.stop()
        sound = nil
        failed = false
        isPlaying = true
        isLoading = !AudioFiles.has(reciter, id)
        announce()
        let reciter = reciter
        // Asks iOS for time, so that the next ayah can load while the phone is locked
        let time = UIApplication.shared.beginBackgroundTask()
        work = Task { [weak self] in
            defer { UIApplication.shared.endBackgroundTask(time) }
            do {
                let file = try await AudioFiles.fetch(reciter, id)
                guard !Task.isCancelled, let self else { return }
                let sound = try AVAudioPlayer(contentsOf: file)
                sound.delegate = self
                sound.enableRate = true
                sound.rate = Float(self.speed)
                self.sound = sound
                self.isLoading = false
                sound.play()
                self.announce()
                self.loadAhead()
            } catch {
                guard !Task.isCancelled, let self else { return }
                try? FileManager.default.removeItem(at: AudioFiles.local(reciter, id))
                self.isLoading = false
                self.isPlaying = false
                self.failed = true
                self.announce()
            }
        }
    }
    private func loadAhead() {
        guard let ayah else { return }
        ahead?.cancel()
        let reciter = reciter, start = inBasmala ? ayah : ayah + 1
        ahead = Task {
            for id in start..<min(start + 5, Quran.all.count + 1) {
                guard !Task.isCancelled else { return }
                _ = try? await AudioFiles.fetch(reciter, id)
            }
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.next(after: player) }
    }
    private func next(after player: AVAudioPlayer) {
        guard player === sound, let ayah else { return }
        if inBasmala {
            inBasmala = false
            return load(ayah)
        }
        played += 1
        if let passage {
            let again = played < passageTimes, following = ayah >= passage.upperBound ? passage.lowerBound : ayah + 1
            let time = UIApplication.shared.beginBackgroundTask()
            work?.cancel()
            work = Task { [weak self, rest] in
                defer { UIApplication.shared.endBackgroundTask(time) }
                if rest > 0 { try? await Task.sleep(for: .seconds(rest)) }
                guard !Task.isCancelled, let self, self.isPlaying else { return }
                if again {
                    player.currentTime = 0
                    player.play()
                } else {
                    if ayah >= passage.upperBound { self.rounds += 1 }
                    guard self.passage == passage else { return }
                    self.play(from: following)
                }
            }
            return
        }
        if times == 0 || played < times {
            player.currentTime = 0
            player.play()
            return
        }
        let following = ayah + 1
        let sameSurah = following <= Quran.all.count && Quran.all[following - 1].surah == Quran.all[ayah - 1].surah
        let sameJuz = following <= Quran.all.count && Quran.juz(of: following) == Quran.juz(of: ayah)
        guard following <= Quran.all.count, until == "all" || (until == "juz" && sameJuz) || (until == "surah" && sameSurah) else {
            isPlaying = false
            announce()
            return
        }
        play(from: following)
    }

    // MARK: The lock screen

    private func prepare() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        guard !isReady else { return }
        isReady = true
        let center = MPRemoteCommandCenter.shared()
        func on(_ command: MPRemoteCommand, _ run: @escaping @MainActor (Player) -> Void) {
            command.addTarget { [weak self] _ in
                Task { @MainActor in if let self { run(self) } }
                return .success
            }
        }
        on(center.playCommand) { if !$0.isPlaying { $0.toggle() } }
        on(center.pauseCommand) { $0.pause() }
        on(center.togglePlayPauseCommand) { $0.toggle() }
        on(center.nextTrackCommand) { $0.move(1) }
        on(center.previousTrackCommand) { $0.move(-1) }
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let began = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue
            Task { @MainActor in if began { self?.pause() } }
        }
        NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            let unplugged = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
            Task { @MainActor in if unplugged { self?.pause() } }
        }
    }
    private func announce() {
        guard let ayah else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: Quran.all[ayah - 1].reference,
            MPMediaItemPropertyArtist: title,
            MPMediaItemPropertyPlaybackDuration: sound?.duration ?? 0,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: sound?.currentTime ?? 0,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying && !isLoading ? speed : 0
        ]
    }
}

/// Loads a surah, a juz or the whole Quran onto the phone.
@MainActor
final class Downloads: ObservableObject {
    @Published private(set) var title = ""
    @Published private(set) var done = 0
    @Published private(set) var total = 0
    @Published private(set) var failed = false
    private var work: Task<Void, Never>?
    var isRunning: Bool { work != nil }

    func start(_ reciter: String, ayat: ClosedRange<Int>, title: String) {
        stop()
        self.title = title
        failed = false
        total = ayat.count
        done = 0
        UIApplication.shared.isIdleTimerDisabled = true
        work = Task { [weak self] in
            var missed = 0, next = ayat.lowerBound
            await withTaskGroup(of: Bool.self) { group in
                func add() {
                    guard next <= ayat.upperBound, !Task.isCancelled else { return }
                    let id = next
                    next += 1
                    group.addTask {
                        for _ in 0..<3 {
                            if (try? await AudioFiles.fetch(reciter, id)) != nil { return true }
                            if Task.isCancelled { return false }
                        }
                        return false
                    }
                }
                for _ in 0..<4 { add() }
                for await good in group {
                    if good { self?.done += 1 } else { missed += 1 }
                    if missed > 8 { group.cancelAll(); break }
                    add()
                }
            }
            guard !Task.isCancelled else { return }
            self?.finish(failed: missed > 0)
        }
    }
    func stop() {
        work?.cancel()
        finish(failed: false)
    }
    private func finish(failed: Bool) {
        work = nil
        self.failed = failed
        UIApplication.shared.isIdleTimerDisabled = false
        objectWillChange.send()
    }
}

// MARK: - Views

/// The small player at the bottom of the reader.
struct PlayerBar: View {
    @EnvironmentObject private var player: Player
    let onOptions: () -> Void

    var body: some View {
        if let ayah = player.ayah {
            HStack(spacing: 6) {
                Button(action: onOptions) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.title).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        Text(player.failed ? tr("noInternet") : Quran.all[ayah - 1].reference)
                            .font(.caption).foregroundStyle(player.failed ? Color.softRed : .white.opacity(0.75)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                HStack(spacing: 0) {
                    button("backward.fill", tr("previous")) { player.move(-1) }
                    Button { player.toggle() } label: {
                        ZStack {
                            Circle().fill(Color.mintAccent)
                            if player.isLoading { ProgressView().tint(Color.deepInk) } else {
                                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.system(size: 19, weight: .bold)).foregroundStyle(Color.deepInk)
                            }
                        }
                        .frame(width: 46, height: 46)
                    }
                    .accessibilityLabel(tr(player.isPlaying ? "pause" : "listen"))
                    button("forward.fill", tr("following")) { player.move(1) }
                }
                .environment(\.layoutDirection, .leftToRight)
                button("slider.horizontal.3", tr("audio"), action: onOptions)
                button("xmark", tr("close")) { player.close() }
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .padding(.leading, 18).padding(.trailing, 6).padding(.vertical, 7)
            .background(Color(red: 0.03, green: 0.14, blue: 0.13).opacity(0.72), in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .plate(30)
        }
    }
    private func button(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).frame(width: 38, height: 46).contentShape(Rectangle())
        }
        .accessibilityLabel(label)
    }
}

/// Reciter, repeating, speed, sleep timer and downloads.
struct AudioOptions: View {
    /// The surah and juz that one is reading, to offer them for downloading.
    let ayah: Int
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var downloads: Downloads
    @State private var sizes: [String: Int] = [:]

    var body: some View {
        let surah = Quran.all[ayah - 1].surah, info = Quran.surahs[surah - 1], juz = Quran.juz(of: ayah)
        let juzEnd = juz < 30 ? Quran.juzStarts[juz] - 1 : Quran.all.count
        Form {
            Section {
                if downloads.isRunning {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(downloads.title).font(.subheadline.weight(.semibold))
                        ProgressView(value: Double(downloads.done), total: Double(max(downloads.total, 1)))
                        HStack {
                            Text(say("\(num(downloads.done)) \(tr("of")) \(num(downloads.total)) \(tr("ayat"))")).font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Button(tr("stop")) { downloads.stop() }
                        }
                    }
                } else {
                    if downloads.failed { Text(tr("downloadFailed")).font(.subheadline).foregroundStyle(Color.softRed) }
                    download(Quran.all[ayah - 1].surahTitle, info.firstAyah...(info.firstAyah + info.count - 1))
                    download(say("\(tr("juzOne")) \(num(juz))"), Quran.juzStarts[juz - 1]...juzEnd)
                    download(tr("wholeQuran"), 1...Quran.all.count)
                    if let size = sizes[player.reciter], size > 0 {
                        Button(role: .destructive) {
                            AudioFiles.delete(player.reciter)
                            measure()
                        } label: { Label(say("\(tr("deleteAudio")) (\(megabytes(size)))"), systemImage: "trash") }
                    }
                }
            } header: { Text(tr("download")) } footer: { Text(tr("downloadHint")) }
            .listRowBackground(Color.white.opacity(0.1))
            Section(tr("playback")) {
                Picker(tr("repeat"), selection: $player.times) {
                    ForEach([1, 2, 3, 5, 10], id: \.self) { Text("\(num($0))×").tag($0) }
                    Text("∞").tag(0)
                }
                Picker(tr("stopAt"), selection: $player.until) {
                    Text(tr("endSurah")).tag("surah")
                    Text(tr("endJuz")).tag("juz")
                    Text(tr("noStop")).tag("all")
                }
                Picker(tr("speed"), selection: $player.speed) {
                    ForEach([0.75, 1, 1.25, 1.5], id: \.self) { Text("\($0.formatted())×").tag($0) }
                }
                Picker(tr("sleep"), selection: Binding(get: { player.sleepAt == nil ? 0 : 1 }, set: { player.setSleep($0) })) {
                    Text(tr("off")).tag(0)
                    if let end = player.sleepAt { Text(end, style: .time).tag(1) }
                    ForEach([15, 30, 60], id: \.self) { Text(say("\(num($0)) \(tr("minutes"))")).tag($0) }
                }
            }
            .listRowBackground(Color.white.opacity(0.1))
            ForEach(Reciter.Kind.allCases, id: \.self) { kind in
                Section(tr(kind.rawValue)) {
                    ForEach(Reciter.all.filter { $0.kind == kind }) { item in
                        Button { player.reciter = item.id } label: {
                            HStack {
                                Text(item.name).foregroundStyle(.white)
                                Spacer()
                                if let size = sizes[item.id], size > 0 { Text(megabytes(size)).font(.caption).foregroundStyle(.secondary) }
                                if item.id == player.reciter { Image(systemName: "checkmark").fontWeight(.semibold) }
                            }
                            .contentShape(Rectangle())
                        }
                        .accessibilityAddTraits(item.id == player.reciter ? .isSelected : [])
                    }
                }
                .listRowBackground(Color.white.opacity(0.1))
            }
        }
        .scrollContentBackground(.hidden)
        .background { Backdrop() }
        .onAppear(perform: measure)
        .onChange(of: downloads.isRunning) { measure() }
    }

    private func download(_ title: String, _ ayat: ClosedRange<Int>) -> some View {
        let reciter = player.reciter
        let isDone = ayat.count < 700 && ayat.allSatisfy { AudioFiles.has(reciter, $0) }
        return Button { downloads.start(reciter, ayat: ayat, title: title) } label: {
            HStack {
                Text(title).foregroundStyle(.white)
                Spacer()
                Image(systemName: isDone ? "checkmark.circle.fill" : "arrow.down.circle").font(.title3)
            }
            .contentShape(Rectangle())
        }
        .disabled(isDone)
    }
    private func measure() { sizes = Dictionary(uniqueKeysWithValues: Reciter.all.map { ($0.id, AudioFiles.size($0.id)) }) }
    private func megabytes(_ size: Int) -> String { "\(num(max(1, size / 1_000_000))) MB" }
}
