import AVFoundation
import Foundation

struct CustomSound: Identifiable, Hashable {
    let url: URL
    var id: URL { url }
    var name: String { url.deletingPathExtension().lastPathComponent }
}

/// The user's own slap sounds: imported audio files and microphone
/// recordings, kept in Documents/CustomSounds.
@MainActor
final class CustomSoundStore: NSObject, ObservableObject, AVAudioRecorderDelegate {
    @Published private(set) var sounds: [CustomSound] = []
    @Published private(set) var isRecording = false
    @Published private(set) var recordingTime: TimeInterval = 0
    @Published var errorMessage: String?

    static let maxRecordingSeconds: TimeInterval = 5
    /// Long imports (whole MP3 songs) are cut off after this, with a short fade.
    static let maxPlaySeconds: TimeInterval = 8

    /// Called when a recording ends, so slap detection can resume.
    var onRecordingFinished: (@MainActor () -> Void)?

    private let folder: URL
    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var player: AVAudioPlayer?
    private var lastPlayed: URL?
    private var cutoff: DispatchWorkItem?

    override init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        folder = docs.appendingPathComponent("CustomSounds", isDirectory: true)
        super.init()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        reload()
    }

    // MARK: - Library

    func reload() {
        let fm = FileManager.default
        let urls = (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
        sounds = urls
            .filter { !$0.lastPathComponent.hasPrefix(".") }
            .sorted { created($0) < created($1) }
            .map(CustomSound.init)
    }

    func importFiles(_ urls: [URL]) {
        for src in urls {
            let scoped = src.startAccessingSecurityScopedResource()
            defer { if scoped { src.stopAccessingSecurityScopedResource() } }
            let dest = uniqueURL(name: src.deletingPathExtension().lastPathComponent, ext: src.pathExtension)
            do {
                try FileManager.default.copyItem(at: src, to: dest)
                _ = try AVAudioPlayer(contentsOf: dest)   // reject files iOS can't play
            } catch {
                try? FileManager.default.removeItem(at: dest)
                errorMessage = "Couldn't add \"\(src.lastPathComponent)\". It isn't an audio file iOS can play."
            }
        }
        reload()
    }

    func rename(_ sound: CustomSound, to newName: String) {
        let clean = newName
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, clean != sound.name else { return }
        let dest = uniqueURL(name: clean, ext: sound.url.pathExtension)
        do { try FileManager.default.moveItem(at: sound.url, to: dest) } catch {
            errorMessage = "Couldn't rename that sound."
        }
        reload()
    }

    func delete(_ sound: CustomSound) {
        if player?.url == sound.url { cutoff?.cancel(); player?.stop() }
        try? FileManager.default.removeItem(at: sound.url)
        reload()
    }

    // MARK: - Playback

    /// Plays a random sound, avoiding an immediate repeat. Returns what played.
    @discardableResult
    func playRandom(intensity: Double) -> CustomSound? {
        let pool = sounds.count > 1 ? sounds.filter { $0.url != lastPlayed } : sounds
        guard let sound = pool.randomElement() else { return nil }
        play(sound, volume: Float(0.6 + 0.4 * intensity))
        return sound
    }

    func play(_ sound: CustomSound, volume: Float = 1) {
        cutoff?.cancel()
        player?.stop()   // a new slap cuts off the previous sound
        guard let p = try? AVAudioPlayer(contentsOf: sound.url) else { return }
        p.volume = volume
        p.prepareToPlay()
        p.play()
        player = p
        lastPlayed = sound.url

        // Fade out and stop long tracks after maxPlaySeconds.
        let fade: TimeInterval = 0.15
        guard p.duration > Self.maxPlaySeconds + fade else { return }
        let item = DispatchWorkItem { [weak p] in
            p?.setVolume(0, fadeDuration: fade)
            DispatchQueue.main.asyncAfter(deadline: .now() + fade) { p?.stop() }
        }
        cutoff = item
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.maxPlaySeconds - fade, execute: item)
    }

    // MARK: - Recording

    func startRecording() async {
        guard !isRecording else { return }
        let session = AVAudioSession.sharedInstance()
        let granted = await withCheckedContinuation { cont in
            session.requestRecordPermission { cont.resume(returning: $0) }
        }
        guard granted else {
            errorMessage = "Microphone access is off. Turn it on in Settings → Privacy & Security → Microphone → SlapPhone."
            return
        }
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .mixWithOthers])
            try session.setActive(true)
            let url = uniqueURL(name: "Recording \(nextRecordingNumber())", ext: "m4a")
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            ]
            let r = try AVAudioRecorder(url: url, settings: settings)
            r.delegate = self
            guard r.record(forDuration: Self.maxRecordingSeconds) else {
                throw CocoaError(.fileWriteUnknown)
            }
            recorder = r
            isRecording = true
            recordingTime = 0
            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.recordingTime = self?.recorder?.currentTime ?? 0 }
            }
        } catch {
            errorMessage = "Couldn't start recording."
            restorePlaybackSession()
            onRecordingFinished?()
        }
    }

    func stopRecording() {
        recorder?.stop()   // the delegate callback finishes up
    }

    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        let url = recorder.url
        Task { @MainActor in self.finishRecording(url: url, success: flag) }
    }

    private func finishRecording(url: URL, success: Bool) {
        timer?.invalidate()
        timer = nil
        recorder = nil
        isRecording = false
        if !success {
            try? FileManager.default.removeItem(at: url)
            errorMessage = "The recording failed. Please try again."
        }
        restorePlaybackSession()
        reload()
        onRecordingFinished?()
    }

    private func restorePlaybackSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    // MARK: - Helpers

    private func nextRecordingNumber() -> Int {
        let numbers = sounds.compactMap { s -> Int? in
            guard s.name.hasPrefix("Recording ") else { return nil }
            return Int(s.name.dropFirst("Recording ".count))
        }
        return (numbers.max() ?? 0) + 1
    }

    private func uniqueURL(name: String, ext: String) -> URL {
        let base = name.isEmpty ? "Sound" : name
        let e = ext.isEmpty ? "m4a" : ext
        var url = folder.appendingPathComponent(base).appendingPathExtension(e)
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = folder.appendingPathComponent("\(base) \(n)").appendingPathExtension(e)
            n += 1
        }
        return url
    }

    private func created(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
    }
}
