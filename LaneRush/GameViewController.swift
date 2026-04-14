import SceneKit
import UIKit

final class GameViewController: UIViewController {
    private enum MenuMode {
        case start
        case gameOver(score: Int)
    }

    private enum StartMenuSection {
        case home
        case settings
        case shop
        case garage
        case records
    }

    private let sceneView = SCNView()
    private let scoreLabel = UILabel()
    private let statusLabel = UILabel()
    private let menuOverlayView = UIView()
    private let menuCardView = UIView()
    private let menuEyebrowLabel = UILabel()
    private let menuTitleLabel = UILabel()
    private let menuSubtitleLabel = UILabel()
    private let menuDetailLabel = UILabel()
    private let menuFooterLabel = UILabel()
    private let startButton = UIButton(type: .system)
    private let settingsButton = UIButton(type: .system)
    private let recordsButton = UIButton(type: .system)
    private let garageButton = UIButton(type: .system)
    private let shopButton = UIButton(type: .system)
    private let gameScene = GameScene()
    private let menuAccentColor = UIColor(red: 0.45, green: 0.96, blue: 0.54, alpha: 1)
    private let menuAccentGlowColor = UIColor(red: 0.45, green: 0.96, blue: 0.54, alpha: 0.34)
    private var menuMode: MenuMode = .start
    private var startMenuSection: StartMenuSection = .home

    override func loadView() {
        view = sceneView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureSceneView()
        configureOverlay()
        bindSceneCallbacks()
        configureGestures()
        presentInitialScene()
    }

    private func configureSceneView() {
        sceneView.backgroundColor = .black
        sceneView.scene = gameScene
        sceneView.delegate = gameScene
        sceneView.isPlaying = true
        sceneView.rendersContinuously = true
        sceneView.antialiasingMode = .multisampling4X
        sceneView.pointOfView = gameScene.cameraPointOfView
        sceneView.allowsCameraControl = false
        sceneView.showsStatistics = false
    }

    private func presentInitialScene() {
        scoreLabel.text = "Score 0"
        scoreLabel.isHidden = true
        statusLabel.isHidden = true
        showStartMenu()
    }

    private func configureOverlay() {
        [scoreLabel, statusLabel, menuOverlayView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }

        scoreLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 22, weight: .bold)
        scoreLabel.textColor = .white
        scoreLabel.textAlignment = .left
        scoreLabel.layer.shadowColor = UIColor.black.cgColor
        scoreLabel.layer.shadowOpacity = 0.35
        scoreLabel.layer.shadowRadius = 4
        scoreLabel.layer.shadowOffset = CGSize(width: 0, height: 2)

        statusLabel.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        statusLabel.textColor = .white
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.28)
        statusLabel.layer.cornerRadius = 18
        statusLabel.layer.masksToBounds = true

        menuOverlayView.backgroundColor = UIColor(red: 0.02, green: 0.05, blue: 0.04, alpha: 0.72)

        menuCardView.translatesAutoresizingMaskIntoConstraints = false
        menuCardView.backgroundColor = .clear
        menuOverlayView.addSubview(menuCardView)

        menuEyebrowLabel.translatesAutoresizingMaskIntoConstraints = false
        menuEyebrowLabel.font = UIFont.monospacedSystemFont(ofSize: 13, weight: .semibold)
        menuEyebrowLabel.textColor = menuAccentColor
        menuEyebrowLabel.textAlignment = .center
        menuEyebrowLabel.text = "SYSTEM READY"

        menuTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        menuTitleLabel.font = UIFont.systemFont(ofSize: 50, weight: .black)
        menuTitleLabel.textColor = .white
        menuTitleLabel.textAlignment = .center
        menuTitleLabel.numberOfLines = 2
        menuTitleLabel.adjustsFontSizeToFitWidth = true
        menuTitleLabel.minimumScaleFactor = 0.72
        menuTitleLabel.text = "LaneRush"

        menuSubtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        menuSubtitleLabel.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
        menuSubtitleLabel.textColor = UIColor.white.withAlphaComponent(0.84)
        menuSubtitleLabel.textAlignment = .center
        menuSubtitleLabel.numberOfLines = 0
        menuSubtitleLabel.text = "Drive through the metro traffic\nSwipe left or right to switch lanes"

        menuDetailLabel.translatesAutoresizingMaskIntoConstraints = false
        menuDetailLabel.font = UIFont.monospacedSystemFont(ofSize: 15, weight: .semibold)
        menuDetailLabel.textColor = menuAccentColor
        menuDetailLabel.textAlignment = .center
        menuDetailLabel.numberOfLines = 0

        menuFooterLabel.translatesAutoresizingMaskIntoConstraints = false
        menuFooterLabel.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        menuFooterLabel.textColor = UIColor.white.withAlphaComponent(0.72)
        menuFooterLabel.textAlignment = .center
        menuFooterLabel.numberOfLines = 0

        startButton.translatesAutoresizingMaskIntoConstraints = false
        startButton.setTitle("Start", for: .normal)
        startButton.setTitleColor(UIColor(red: 0.03, green: 0.10, blue: 0.05, alpha: 1), for: .normal)
        startButton.titleLabel?.font = UIFont.systemFont(ofSize: 22, weight: .heavy)
        startButton.backgroundColor = menuAccentColor
        startButton.layer.cornerRadius = 26
        startButton.layer.shadowColor = menuAccentGlowColor.cgColor
        startButton.layer.shadowOpacity = 1
        startButton.layer.shadowRadius = 26
        startButton.layer.shadowOffset = CGSize(width: 0, height: 12)
        startButton.addTarget(self, action: #selector(handleMenuButtonTap), for: .touchUpInside)
        menuCardView.addSubview(menuEyebrowLabel)
        menuCardView.addSubview(menuTitleLabel)
        menuCardView.addSubview(menuSubtitleLabel)
        menuCardView.addSubview(menuDetailLabel)
        menuCardView.addSubview(menuFooterLabel)
        menuCardView.addSubview(startButton)

        configureEdgeMenuButton(settingsButton, title: "SETTINGS", action: #selector(handleSettingsButtonTap))
        configureEdgeMenuButton(recordsButton, title: "RECORDS", action: #selector(handleRecordsButtonTap))
        configureEdgeMenuButton(garageButton, title: "GARAGE", action: #selector(handleGarageButtonTap))
        configureEdgeMenuButton(shopButton, title: "SHOP", action: #selector(handleShopButtonTap))

        [settingsButton, recordsButton, garageButton, shopButton].forEach(menuOverlayView.addSubview)

        let topLeftHorizontal = makeMenuAccentBar(color: menuAccentColor)
        let topLeftVertical = makeMenuAccentBar(color: menuAccentColor)
        let topRightHorizontal = makeMenuAccentBar(color: menuAccentColor)
        let topRightVertical = makeMenuAccentBar(color: menuAccentColor)
        let bottomLeftHorizontal = makeMenuAccentBar(color: menuAccentColor)
        let bottomLeftVertical = makeMenuAccentBar(color: menuAccentColor)
        let bottomRightHorizontal = makeMenuAccentBar(color: menuAccentColor)
        let bottomRightVertical = makeMenuAccentBar(color: menuAccentColor)
        let topGlow = makeMenuGlowBar(color: menuAccentGlowColor)
        let bottomGlow = makeMenuGlowBar(color: menuAccentGlowColor)

        [
            topLeftHorizontal,
            topLeftVertical,
            topRightHorizontal,
            topRightVertical,
            bottomLeftHorizontal,
            bottomLeftVertical,
            bottomRightHorizontal,
            bottomRightVertical,
            topGlow,
            bottomGlow,
        ].forEach(menuOverlayView.addSubview)
        menuOverlayView.bringSubviewToFront(menuCardView)
        [settingsButton, recordsButton, garageButton, shopButton].forEach(menuOverlayView.bringSubviewToFront)

        NSLayoutConstraint.activate([
            scoreLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 14),
            scoreLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),

            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.topAnchor.constraint(equalTo: scoreLabel.bottomAnchor, constant: 18),
            statusLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),
            
            menuOverlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            menuOverlayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            menuOverlayView.topAnchor.constraint(equalTo: view.topAnchor),
            menuOverlayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            menuCardView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            menuCardView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            menuCardView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 96),
            menuCardView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),

            menuEyebrowLabel.topAnchor.constraint(equalTo: menuCardView.topAnchor, constant: 26),
            menuEyebrowLabel.leadingAnchor.constraint(equalTo: menuCardView.leadingAnchor),
            menuEyebrowLabel.trailingAnchor.constraint(equalTo: menuCardView.trailingAnchor),

            menuTitleLabel.topAnchor.constraint(equalTo: menuEyebrowLabel.bottomAnchor, constant: 46),
            menuTitleLabel.leadingAnchor.constraint(equalTo: menuCardView.leadingAnchor),
            menuTitleLabel.trailingAnchor.constraint(equalTo: menuCardView.trailingAnchor),

            menuSubtitleLabel.topAnchor.constraint(equalTo: menuTitleLabel.bottomAnchor, constant: 18),
            menuSubtitleLabel.leadingAnchor.constraint(equalTo: menuCardView.leadingAnchor, constant: 10),
            menuSubtitleLabel.trailingAnchor.constraint(equalTo: menuCardView.trailingAnchor, constant: -10),

            menuDetailLabel.topAnchor.constraint(equalTo: menuSubtitleLabel.bottomAnchor, constant: 24),
            menuDetailLabel.leadingAnchor.constraint(equalTo: menuCardView.leadingAnchor),
            menuDetailLabel.trailingAnchor.constraint(equalTo: menuCardView.trailingAnchor),

            menuFooterLabel.leadingAnchor.constraint(equalTo: menuCardView.leadingAnchor, constant: 12),
            menuFooterLabel.trailingAnchor.constraint(equalTo: menuCardView.trailingAnchor, constant: -12),
            menuFooterLabel.bottomAnchor.constraint(equalTo: startButton.topAnchor, constant: -16),

            startButton.leadingAnchor.constraint(equalTo: menuCardView.leadingAnchor),
            startButton.trailingAnchor.constraint(equalTo: menuCardView.trailingAnchor),
            startButton.bottomAnchor.constraint(equalTo: menuCardView.bottomAnchor),
            startButton.heightAnchor.constraint(equalToConstant: 64),

            settingsButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 18),
            settingsButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 18),
            settingsButton.widthAnchor.constraint(equalToConstant: 128),
            settingsButton.heightAnchor.constraint(equalToConstant: 46),

            recordsButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -18),
            recordsButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 18),
            recordsButton.widthAnchor.constraint(equalToConstant: 128),
            recordsButton.heightAnchor.constraint(equalToConstant: 46),

            garageButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 18),
            garageButton.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -4),
            garageButton.widthAnchor.constraint(equalToConstant: 118),
            garageButton.heightAnchor.constraint(equalToConstant: 52),

            shopButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -18),
            shopButton.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -4),
            shopButton.widthAnchor.constraint(equalToConstant: 118),
            shopButton.heightAnchor.constraint(equalToConstant: 52),

            topGlow.topAnchor.constraint(equalTo: menuOverlayView.topAnchor),
            topGlow.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor),
            topGlow.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor),
            topGlow.heightAnchor.constraint(equalToConstant: 120),

            bottomGlow.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor),
            bottomGlow.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor),
            bottomGlow.bottomAnchor.constraint(equalTo: menuOverlayView.bottomAnchor),
            bottomGlow.heightAnchor.constraint(equalToConstant: 170),

            topLeftHorizontal.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            topLeftHorizontal.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor, constant: 14),
            topLeftHorizontal.widthAnchor.constraint(equalToConstant: 64),
            topLeftHorizontal.heightAnchor.constraint(equalToConstant: 4),

            topLeftVertical.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            topLeftVertical.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor, constant: 14),
            topLeftVertical.widthAnchor.constraint(equalToConstant: 4),
            topLeftVertical.heightAnchor.constraint(equalToConstant: 64),

            topRightHorizontal.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            topRightHorizontal.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor, constant: -14),
            topRightHorizontal.widthAnchor.constraint(equalToConstant: 64),
            topRightHorizontal.heightAnchor.constraint(equalToConstant: 4),

            topRightVertical.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            topRightVertical.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor, constant: -14),
            topRightVertical.widthAnchor.constraint(equalToConstant: 4),
            topRightVertical.heightAnchor.constraint(equalToConstant: 64),

            bottomLeftHorizontal.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            bottomLeftHorizontal.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor, constant: 14),
            bottomLeftHorizontal.widthAnchor.constraint(equalToConstant: 64),
            bottomLeftHorizontal.heightAnchor.constraint(equalToConstant: 4),

            bottomLeftVertical.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            bottomLeftVertical.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor, constant: 14),
            bottomLeftVertical.widthAnchor.constraint(equalToConstant: 4),
            bottomLeftVertical.heightAnchor.constraint(equalToConstant: 64),

            bottomRightHorizontal.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            bottomRightHorizontal.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor, constant: -14),
            bottomRightHorizontal.widthAnchor.constraint(equalToConstant: 64),
            bottomRightHorizontal.heightAnchor.constraint(equalToConstant: 4),

            bottomRightVertical.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            bottomRightVertical.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor, constant: -14),
            bottomRightVertical.widthAnchor.constraint(equalToConstant: 4),
            bottomRightVertical.heightAnchor.constraint(equalToConstant: 64),
        ])

        statusLabel.layoutMargins = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
    }

    private func configureEdgeMenuButton(_ button: UIButton, title: String, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(title, for: .normal)
        button.setTitleColor(menuAccentColor, for: .normal)
        button.titleLabel?.font = UIFont.monospacedSystemFont(ofSize: 13, weight: .bold)
        button.backgroundColor = UIColor.black.withAlphaComponent(0.26)
        button.layer.cornerRadius = 18
        button.layer.borderWidth = 1.5
        button.layer.borderColor = menuAccentColor.withAlphaComponent(0.55).cgColor
        button.layer.shadowColor = menuAccentGlowColor.cgColor
        button.layer.shadowOpacity = 0.8
        button.layer.shadowRadius = 18
        button.layer.shadowOffset = CGSize(width: 0, height: 8)
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func makeMenuAccentBar(color: UIColor) -> UIView {
        let bar = UIView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.isUserInteractionEnabled = false
        bar.backgroundColor = color
        bar.layer.cornerRadius = 2
        return bar
    }

    private func makeMenuGlowBar(color: UIColor) -> UIView {
        let glowBar = UIView()
        glowBar.translatesAutoresizingMaskIntoConstraints = false
        glowBar.isUserInteractionEnabled = false
        glowBar.backgroundColor = color
        return glowBar
    }

    private func showStartMenu(section: StartMenuSection? = nil) {
        menuMode = .start
        if let section {
            startMenuSection = section
        }
        scoreLabel.isHidden = true
        setMenuNavigationHidden(false)
        updateStartMenuContent()
        startButton.setTitle("START RUN", for: .normal)
        menuOverlayView.isHidden = false
    }

    private func updateStartMenuContent() {
        switch startMenuSection {
        case .home:
            menuEyebrowLabel.text = "NEON TUNNEL / READY"
            menuTitleLabel.text = "LANE\nRUSH"
            menuSubtitleLabel.text = "Metro traffic is live.\nPick your panel and hit the green lane."
            menuDetailLabel.text = "SWIPE LEFT / RIGHT TO SWITCH LANES"
            menuFooterLabel.text = "SETTINGS UP LEFT  •  RECORDS UP RIGHT  •  GARAGE AND SHOP ON THE SIDES"
        case .settings:
            menuEyebrowLabel.text = "CONTROL / SETTINGS"
            menuTitleLabel.text = "SYSTEM\nTUNE"
            menuSubtitleLabel.text = "Sound, controls and HUD tuning can live here.\nFor now this is your control panel preview."
            menuDetailLabel.text = "FAST ACCESS / LEFT TOP BUTTON"
            menuFooterLabel.text = "This panel is decorative for now. You can jump straight into a run anytime."
        case .shop:
            menuEyebrowLabel.text = "CITY / SHOP"
            menuTitleLabel.text = "TUNNEL\nSHOP"
            menuSubtitleLabel.text = "A good place for boosts, skins and tunnel upgrades.\nRight now the button is part of the main menu layout."
            menuDetailLabel.text = "SHOP SLOT / RIGHT EDGE"
            menuFooterLabel.text = "Start works as usual. Shop logic can be connected later without rebuilding the menu."
        case .garage:
            menuEyebrowLabel.text = "DRIVER / GARAGE"
            menuTitleLabel.text = "CAR\nBAY"
            menuSubtitleLabel.text = "Garage is ready as a menu slot for rides and paint.\nIt now has its own button on the left edge."
            menuDetailLabel.text = "GARAGE SLOT / LEFT EDGE"
            menuFooterLabel.text = "We kept this pass visual and safe so the game flow stays untouched."
        case .records:
            menuEyebrowLabel.text = "RUN / RECORDS"
            menuTitleLabel.text = "BEST\nRUNS"
            menuSubtitleLabel.text = "Records button is in place.\nStats screen will be wired up in a separate pass."
            menuDetailLabel.text = "RECORDS / COMING SOON"
            menuFooterLabel.text = "This button is added visually now, without changing score storage yet."
        }

        startButton.setTitle("START RUN", for: .normal)
        updateMenuButtonStates()
    }

    private func showGameOverMenu(score: Int) {
        menuMode = .gameOver(score: score)
        scoreLabel.isHidden = true
        setMenuNavigationHidden(true)
        menuEyebrowLabel.text = "IMPACT / SHUTDOWN"
        menuTitleLabel.text = "RUN\nENDED"
        menuSubtitleLabel.text = "The car hit tunnel traffic.\nReset the lane and go again."
        menuDetailLabel.text = "FINAL SCORE / \(score)"
        menuFooterLabel.text = "Smoke is gone, engine is down. Restart when you're ready."
        startButton.setTitle("RESTART RUN", for: .normal)
        menuOverlayView.isHidden = false
    }

    private func setMenuNavigationHidden(_ isHidden: Bool) {
        [settingsButton, recordsButton, garageButton, shopButton].forEach {
            $0.isHidden = isHidden
        }
    }

    private func updateMenuButtonStates() {
        updateMenuButton(settingsButton, selected: startMenuSection == .settings)
        updateMenuButton(recordsButton, selected: startMenuSection == .records)
        updateMenuButton(garageButton, selected: startMenuSection == .garage)
        updateMenuButton(shopButton, selected: startMenuSection == .shop)
    }

    private func updateMenuButton(_ button: UIButton, selected: Bool) {
        if selected {
            button.backgroundColor = menuAccentColor
            button.setTitleColor(UIColor(red: 0.03, green: 0.10, blue: 0.05, alpha: 1), for: .normal)
            button.layer.borderColor = menuAccentColor.cgColor
        } else {
            button.backgroundColor = UIColor.black.withAlphaComponent(0.26)
            button.setTitleColor(menuAccentColor, for: .normal)
            button.layer.borderColor = menuAccentColor.withAlphaComponent(0.55).cgColor
        }
    }

    private func bindSceneCallbacks() {
        gameScene.onScoreChange = { [weak self] score in
            self?.scoreLabel.text = "Score \(score)"
        }

        gameScene.onGameOver = { [weak self] score in
            self?.statusLabel.isHidden = true
            self?.showGameOverMenu(score: score)
        }

        gameScene.onRestart = { [weak self] in
            guard let self else {
                return
            }

            self.scoreLabel.text = "Score 0"
            self.statusLabel.isHidden = true

            switch self.menuMode {
            case .start:
                self.scoreLabel.isHidden = true
                self.showStartMenu()
            case .gameOver:
                self.scoreLabel.isHidden = false
                self.menuOverlayView.isHidden = true
            }
        }
    }

    private func configureGestures() {
        let leftSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleLeftSwipe))
        leftSwipe.direction = .left

        let rightSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleRightSwipe))
        rightSwipe.direction = .right

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))

        [leftSwipe, rightSwipe, tapGesture].forEach(sceneView.addGestureRecognizer)
    }

    @objc
    private func handleLeftSwipe() {
        guard menuOverlayView.isHidden else {
            return
        }

        statusLabel.isHidden = true
        gameScene.movePlayerLane(direction: -1)
    }

    @objc
    private func handleRightSwipe() {
        guard menuOverlayView.isHidden else {
            return
        }

        statusLabel.isHidden = true
        gameScene.movePlayerLane(direction: 1)
    }

    @objc
    private func handleMenuButtonTap() {
        menuOverlayView.isHidden = true
        scoreLabel.isHidden = false
        statusLabel.isHidden = true

        switch menuMode {
        case .start:
            gameScene.startGame()
        case .gameOver:
            gameScene.restart()
        }
    }

    @objc
    private func handleTap() {
        guard menuOverlayView.isHidden, gameScene.canRestart else {
            return
        }

        gameScene.restart()
    }

    @objc
    private func handleSettingsButtonTap() {
        let nextSection: StartMenuSection = startMenuSection == .settings ? .home : .settings
        showStartMenu(section: nextSection)
    }

    @objc
    private func handleRecordsButtonTap() {
        let nextSection: StartMenuSection = startMenuSection == .records ? .home : .records
        showStartMenu(section: nextSection)
    }

    @objc
    private func handleGarageButtonTap() {
        let nextSection: StartMenuSection = startMenuSection == .garage ? .home : .garage
        showStartMenu(section: nextSection)
    }

    @objc
    private func handleShopButtonTap() {
        let nextSection: StartMenuSection = startMenuSection == .shop ? .home : .shop
        showStartMenu(section: nextSection)
    }

    override var prefersStatusBarHidden: Bool {
        true
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        if UIDevice.current.userInterfaceIdiom == .phone {
            .portrait
        } else {
            .portrait
        }
    }
}
