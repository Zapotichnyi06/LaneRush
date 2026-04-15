import AVFoundation

enum EngineSoundProfile {
    case light
    case sport
    case muscle
    case heavy
}

final class AudioManager {
    private enum MusicTrack: Equatable {
        case menu
        case race
    }

    private var musicPlayer: AVAudioPlayer?
    private var enginePlayer: AVAudioPlayer?
    private var crashPlayer: AVAudioPlayer?
    private var currentMusicTrack: MusicTrack?
    private var currentEngineProfile: EngineSoundProfile?
    private var pendingMenuMusicWorkItem: DispatchWorkItem?

    init() {
        configureAudioSessionIfNeeded()
    }

    func enterMenu(menuMusicEnabled: Bool) {
        cancelPendingMenuMusic()
        stopEngineLoop()

        guard menuMusicEnabled else {
            stopMusic()
            return
        }

        playMusicTrack(
            .menu,
            resourceName: "menu_chill",
            fileExtension: "wav",
            volume: 0.82
        )
    }

    func enterRace(engineProfile: EngineSoundProfile, gameMusicEnabled: Bool) {
        cancelPendingMenuMusic()

        if gameMusicEnabled {
            playMusicTrack(
                .race,
                resourceName: "pure_raceway_bpm160",
                fileExtension: "mp3",
                volume: 0.76
            )
        } else {
            stopMusic()
        }

        playEngineLoop(profile: engineProfile, forceRestart: true)
    }

    func updateEngineProfile(_ profile: EngineSoundProfile) {
        currentEngineProfile = profile

        guard enginePlayer?.isPlaying == true else {
            return
        }

        playEngineLoop(profile: profile, forceRestart: true)
    }

    func updateMenuMusicEnabled(_ isEnabled: Bool, isCurrentlyInMenu: Bool) {
        guard isCurrentlyInMenu else {
            return
        }

        if isEnabled {
            enterMenu(menuMusicEnabled: true)
        } else {
            stopMusic()
        }
    }

    func updateGameMusicEnabled(_ isEnabled: Bool, isCurrentlyInRace: Bool) {
        guard isCurrentlyInRace else {
            return
        }

        if isEnabled {
            playMusicTrack(
                .race,
                resourceName: "pure_raceway_bpm160",
                fileExtension: "mp3",
                volume: 0.76
            )
        } else {
            stopMusic()
        }
    }

    func playCrashAndTransitionToMenuMusic(menuMusicEnabled: Bool) {
        cancelPendingMenuMusic()
        stopEngineLoop()
        stopMusic()
        playCrashEffect()

        guard menuMusicEnabled else {
            return
        }

        let workItem = DispatchWorkItem { [weak self] in
            self?.enterMenu(menuMusicEnabled: true)
        }
        pendingMenuMusicWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: workItem)
    }

    private func playMusicTrack(
        _ track: MusicTrack,
        resourceName: String,
        fileExtension: String,
        volume: Float
    ) {
        configureAudioSessionIfNeeded()

        if currentMusicTrack == track, musicPlayer?.isPlaying == true {
            return
        }

        musicPlayer?.stop()
        musicPlayer = makePlayer(
            resourceName: resourceName,
            fileExtension: fileExtension,
            volume: volume,
            numberOfLoops: -1
        )
        currentMusicTrack = track
        startPlayback(musicPlayer, label: "music:\(resourceName)")
    }

    private func playEngineLoop(profile: EngineSoundProfile, forceRestart: Bool) {
        configureAudioSessionIfNeeded()

        if currentEngineProfile == profile, enginePlayer?.isPlaying == true, !forceRestart {
            return
        }

        currentEngineProfile = profile
        enginePlayer?.stop()

        let resourceName: String
        let volume: Float
        switch profile {
        case .light:
            resourceName = "engine_light"
            volume = 0.42
        case .sport:
            resourceName = "engine_sport"
            volume = 0.44
        case .muscle:
            resourceName = "engine_muscle"
            volume = 0.46
        case .heavy:
            resourceName = "engine_heavy"
            volume = 0.40
        }

        enginePlayer = makePlayer(
            resourceName: resourceName,
            fileExtension: "wav",
            volume: volume,
            numberOfLoops: -1
        )
        startPlayback(enginePlayer, label: "engine:\(resourceName)")
    }

    private func playCrashEffect() {
        configureAudioSessionIfNeeded()
        crashPlayer?.stop()
        crashPlayer = makePlayer(
            resourceName: "crash",
            fileExtension: "wav",
            volume: 0.92,
            numberOfLoops: 0
        )
        startPlayback(crashPlayer, label: "sfx:crash")
    }

    private func stopEngineLoop() {
        enginePlayer?.stop()
        enginePlayer = nil
    }

    private func stopMusic() {
        cancelPendingMenuMusic()
        musicPlayer?.stop()
        musicPlayer = nil
        currentMusicTrack = nil
    }

    private func cancelPendingMenuMusic() {
        pendingMenuMusicWorkItem?.cancel()
        pendingMenuMusicWorkItem = nil
    }

    private func configureAudioSessionIfNeeded() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
        } catch {
            print("[AudioManager] Failed to configure audio session: \(error)")
        }
    }

    private func makePlayer(
        resourceName: String,
        fileExtension: String,
        volume: Float,
        numberOfLoops: Int
    ) -> AVAudioPlayer? {
        let resourceURL =
            Bundle.main.url(forResource: resourceName, withExtension: fileExtension) ??
            Bundle.main.url(
                forResource: resourceName,
                withExtension: fileExtension,
                subdirectory: "AudioAssets"
            )

        guard let resourceURL else {
            print("[AudioManager] Missing resource: \(resourceName).\(fileExtension)")
            return nil
        }

        do {
            let player = try AVAudioPlayer(contentsOf: resourceURL)
            player.volume = volume
            player.numberOfLoops = numberOfLoops
            player.prepareToPlay()
            return player
        } catch {
            print("[AudioManager] Failed to create player for \(resourceURL.lastPathComponent): \(error)")
            return nil
        }
    }

    private func startPlayback(_ player: AVAudioPlayer?, label: String) {
        guard let player else {
            print("[AudioManager] Playback skipped, player missing for \(label)")
            return
        }

        if player.play() == false {
            print("[AudioManager] Failed to start playback for \(label)")
        }
    }
}
