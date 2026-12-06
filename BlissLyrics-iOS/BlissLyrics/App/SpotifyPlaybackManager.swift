import Foundation
import Combine
import SpotifyiOS
import UIKit

@MainActor
final class SpotifyPlaybackManager: NSObject, ObservableObject {
    @Published private(set) var isConnected = false
    @Published private(set) var status = "Connect Spotify to detect the song playing there."

    private let clientID = "16a85d890d2b43f5bcf777ffb53b1d0d"
    private let redirectURI = URL(string: "blisslyrics://spotify-callback")!
    private var lastTrackURI: String?

    private lazy var configuration: SPTConfiguration = {
        let config = SPTConfiguration(clientID: clientID, redirectURL: redirectURI)
        config.playURI = ""
        return config
    }()

    private lazy var appRemote: SPTAppRemote = {
        let remote = SPTAppRemote(configuration: configuration, logLevel: .debug)
        remote.delegate = self
        return remote
    }()

    var onTrack: ((String, String, Data?) -> Void)?

    func connect() {
        status = "Opening Spotify to authorize Bliss Lyrics…"
        appRemote.authorizeAndPlayURI("")
    }

    func handleURL(_ url: URL) {
        guard url.scheme == redirectURI.scheme else { return }
        let parameters = appRemote.authorizationParameters(from: url)
        if let token = parameters?[SPTAppRemoteAccessTokenKey] {
            appRemote.connectionParameters.accessToken = token
            appRemote.connect()
            status = "Spotify authorized. Connecting…"
        } else if let error = parameters?[SPTAppRemoteErrorDescriptionKey] {
            status = "Spotify authorization failed: \(error)"
        }
    }

    func disconnect() {
        if appRemote.isConnected { appRemote.disconnect() }
        isConnected = false
        status = "Spotify disconnected."
    }
}

extension SpotifyPlaybackManager: SPTAppRemoteDelegate {
    func appRemoteDidEstablishConnection(_ appRemote: SPTAppRemote) {
        isConnected = true
        status = "Spotify connected. Waiting for playback…"
        appRemote.playerAPI?.delegate = self
        appRemote.playerAPI?.subscribe(toPlayerState: { [weak self] _, error in
            Task { @MainActor in
                if let error { self?.status = "Spotify playback updates failed: \(error.localizedDescription)" }
            }
        })
        appRemote.playerAPI?.getPlayerState { [weak self] state, _ in
            if let state = state as? SPTAppRemotePlayerState {
                self?.publish(state)
            }
        }
    }

    func appRemote(_ appRemote: SPTAppRemote, didDisconnectWithError error: Error?) {
        isConnected = false
        status = error.map { "Spotify disconnected: \($0.localizedDescription)" } ?? "Spotify disconnected."
    }

    func appRemote(_ appRemote: SPTAppRemote, didFailConnectionAttemptWithError error: Error?) {
        isConnected = false
        status = "Could not connect to Spotify. Open Spotify and try again."
    }
}

extension SpotifyPlaybackManager: SPTAppRemotePlayerStateDelegate {
    func playerStateDidChange(_ playerState: SPTAppRemotePlayerState) {
        publish(playerState)
    }

    private func publish(_ state: SPTAppRemotePlayerState) {
        let track = state.track
        guard track.uri != lastTrackURI else { return }
        lastTrackURI = track.uri
        status = state.isPaused ? "Spotify connected · playback paused." : "Spotify connected · now playing."
        appRemote.imageAPI?.fetchImage(forItem: track, with: CGSize(width: 640, height: 640)) { [weak self] image, _ in
            let data = (image as? UIImage)?.jpegData(compressionQuality: 0.85)
            Task { @MainActor in
                self?.onTrack?(track.artist.name, track.name, data)
            }
        }
    }
}
