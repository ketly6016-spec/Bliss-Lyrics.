import Foundation
import Combine
import AVFoundation
import ShazamKit

@MainActor
final class MusicRecognitionService: NSObject, ObservableObject, SHSessionDelegate {
    @Published private(set) var isListening = false
    @Published private(set) var status = "Ready to identify a song"
    var onMatch: ((String, String, String) -> Void)?

    private let engine = AVAudioEngine()
    private let session = SHSession()
    private var didMatch = false

    override init() {
        super.init()
        session.delegate = self
    }

    func identify() async {
        guard !isListening else { return }
        status = "Requesting microphone permission…"
        let granted = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { continuation.resume(returning: $0) }
        }
        guard granted else {
            status = "Microphone permission is required to identify nearby music."
            return
        }

        do {
            didMatch = false
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playAndRecord, mode: .measurement,
                                         options: [.mixWithOthers, .defaultToSpeaker])
            try audioSession.setActive(true)

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.removeTap(onBus: 0)
            let shazamSession = session
            input.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, audioTime in
                shazamSession.matchStreamingBuffer(buffer, at: audioTime)
            }
            engine.prepare()
            try engine.start()
            isListening = true
            status = "Listening briefly for a song…"
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(15))
                if self.isListening && !self.didMatch {
                    self.stop()
                    self.status = "No match found. Try moving closer to the speaker."
                }
            }
        } catch {
            stop()
            status = "Could not start song recognition: \(error.localizedDescription)"
        }
    }

    func stop() {
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        isListening = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated func session(_ session: SHSession, didFind match: SHMatch) {
        guard let item = match.mediaItems.first else { return }
        let title = item.title ?? "Unknown title"
        let artist = item.artist ?? "Unknown artist"
        let album = item.subtitle ?? ""
        Task { @MainActor in
            self.didMatch = true
            self.stop()
            self.status = "Identified: \(title) — \(artist)"
            self.onMatch?(artist, title, album)
        }
    }

    nonisolated func session(_ session: SHSession, didNotFindMatchFor signature: SHSignature, error: Error?) {
        if let error {
            Task { @MainActor in self.status = "Recognition issue: \(error.localizedDescription)" }
        }
    }
}
