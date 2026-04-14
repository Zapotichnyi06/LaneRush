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
        case records
        case garage
        case shop

        var detailText: String {
            switch self {
            case .home:
                return "TAP THE CENTER PANEL TO START"
            case .settings:
                return "SETTINGS SLOT / READY FOR OPTIONS"
            case .records:
                return "RECORDS SLOT / READY FOR STATS"
            case .garage:
                return "GARAGE SLOT / READY FOR RIDES"
            case .shop:
                return "SHOP SLOT / READY FOR ITEMS"
            }
        }

        var footerText: String {
            switch self {
            case .home:
                return "SWIPE LEFT OR RIGHT TO CHANGE LANES"
            case .settings:
                return "Controls and sound can be connected here later."
            case .records:
                return "The button is in place. Records logic can be added later."
            case .garage:
                return "A clean slot for skins, cars and upgrades."
            case .shop:
                return "A clean slot for boosts, coins and bundles."
            }
        }
    }

    private let sceneView = SCNView()
    private let scoreLabel = UILabel()
    private let menuOverlayView = UIView()
    private let menuCardView = UIView()
    private let centerStartButton = UIButton(type: .system)
    private let closeSectionButton = UIButton(type: .system)
    private let contentStackView = UIStackView()
    private let menuStateIconContainerView = UIView()
    private let menuStateIconImageView = UIImageView()
    private let menuEyebrowLabel = UILabel()
    private let menuTitleLabel = UILabel()
    private let menuSubtitleLabel = UILabel()
    private let menuDetailContainerView = UIView()
    private let menuDetailLabel = UILabel()
    private let menuFooterLabel = UILabel()
    private let settingsButton = UIButton(type: .system)
    private let recordsButton = UIButton(type: .system)
    private let garageButton = UIButton(type: .system)
    private let shopButton = UIButton(type: .system)
    private let actionButtonStackView = UIStackView()
    private let restartButton = UIButton(type: .system)
    private let menuButton = UIButton(type: .system)
    private let gameScene = GameScene()
    private let menuAccentColor = UIColor.white
    private let menuAccentGlowColor = UIColor(white: 1, alpha: 0.08)
    private let menuCardColor = UIColor(white: 0.06, alpha: 0.96)
    private let gameOverAccentColor = UIColor.white
    private let gameOverAccentGlowColor = UIColor(white: 1, alpha: 0.08)
    private let gameOverCardColor = UIColor(white: 0.06, alpha: 0.96)
    private var menuAccentBars: [UIView] = []
    private var menuGlowBars: [UIView] = []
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

    private var shortcutButtons: [UIButton] {
        [settingsButton, recordsButton, garageButton, shopButton]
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
        showStartMenu(section: .home)
    }

    private func configureOverlay() {
        [scoreLabel, menuOverlayView].forEach {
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

        menuOverlayView.backgroundColor = UIColor(white: 0.01, alpha: 0.80)

        menuCardView.translatesAutoresizingMaskIntoConstraints = false
        menuCardView.backgroundColor = menuCardColor
        menuCardView.layer.cornerRadius = 0
        menuCardView.layer.borderWidth = 1.5
        menuCardView.layer.borderColor = menuAccentColor.withAlphaComponent(0.55).cgColor
        menuCardView.layer.shadowColor = menuAccentGlowColor.cgColor
        menuCardView.layer.shadowOpacity = 0.95
        menuCardView.layer.shadowRadius = 28
        menuCardView.layer.shadowOffset = CGSize(width: 0, height: 16)
        menuOverlayView.addSubview(menuCardView)

        centerStartButton.translatesAutoresizingMaskIntoConstraints = false
        centerStartButton.backgroundColor = .clear
        centerStartButton.layer.cornerRadius = 0
        centerStartButton.addTarget(self, action: #selector(handleCenterStartTap), for: .touchUpInside)
        menuCardView.addSubview(centerStartButton)

        closeSectionButton.translatesAutoresizingMaskIntoConstraints = false
        var closeConfiguration = UIButton.Configuration.filled()
        closeConfiguration.image = UIImage(systemName: "xmark")
        closeConfiguration.baseBackgroundColor = UIColor.systemRed
        closeConfiguration.baseForegroundColor = .white
        closeConfiguration.cornerStyle = .capsule
        closeConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
        closeSectionButton.configuration = closeConfiguration
        closeSectionButton.layer.shadowColor = UIColor.black.cgColor
        closeSectionButton.layer.shadowOpacity = 0.22
        closeSectionButton.layer.shadowRadius = 10
        closeSectionButton.layer.shadowOffset = CGSize(width: 0, height: 6)
        closeSectionButton.isHidden = true
        closeSectionButton.addTarget(self, action: #selector(handleCloseSectionButtonTap), for: .touchUpInside)
        menuCardView.addSubview(closeSectionButton)

        contentStackView.translatesAutoresizingMaskIntoConstraints = false
        contentStackView.axis = .vertical
        contentStackView.alignment = .fill
        contentStackView.spacing = 14
        contentStackView.isUserInteractionEnabled = true
        menuCardView.addSubview(contentStackView)

        menuStateIconContainerView.translatesAutoresizingMaskIntoConstraints = false
        menuStateIconContainerView.layer.cornerRadius = 28
        menuStateIconContainerView.layer.borderWidth = 1.5
        menuStateIconContainerView.isHidden = true
        contentStackView.addArrangedSubview(menuStateIconContainerView)

        menuStateIconImageView.translatesAutoresizingMaskIntoConstraints = false
        menuStateIconImageView.contentMode = .scaleAspectFit
        menuStateIconContainerView.addSubview(menuStateIconImageView)

        menuEyebrowLabel.font = UIFont.monospacedSystemFont(ofSize: 13, weight: .bold)
        menuEyebrowLabel.textColor = menuAccentColor
        menuEyebrowLabel.textAlignment = .center

        menuTitleLabel.font = UIFont.systemFont(ofSize: 50, weight: .black)
        menuTitleLabel.textColor = .white
        menuTitleLabel.textAlignment = .center
        menuTitleLabel.numberOfLines = 2
        menuTitleLabel.adjustsFontSizeToFitWidth = true
        menuTitleLabel.minimumScaleFactor = 0.72

        menuSubtitleLabel.font = UIFont.systemFont(ofSize: 19, weight: .semibold)
        menuSubtitleLabel.textColor = UIColor.white.withAlphaComponent(0.86)
        menuSubtitleLabel.textAlignment = .center
        menuSubtitleLabel.numberOfLines = 0

        menuDetailLabel.font = UIFont.monospacedSystemFont(ofSize: 14, weight: .bold)
        menuDetailLabel.textColor = menuAccentColor
        menuDetailLabel.textAlignment = .center
        menuDetailLabel.numberOfLines = 0

        menuDetailContainerView.translatesAutoresizingMaskIntoConstraints = false
        menuDetailContainerView.layer.cornerRadius = 20
        menuDetailContainerView.layer.borderWidth = 1
        menuDetailContainerView.clipsToBounds = true
        menuDetailContainerView.addSubview(menuDetailLabel)

        menuFooterLabel.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        menuFooterLabel.textColor = UIColor.white.withAlphaComponent(0.72)
        menuFooterLabel.textAlignment = .center
        menuFooterLabel.numberOfLines = 0

        [menuEyebrowLabel, menuTitleLabel, menuSubtitleLabel, menuDetailContainerView, menuFooterLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentStackView.addArrangedSubview($0)
        }

        actionButtonStackView.translatesAutoresizingMaskIntoConstraints = false
        actionButtonStackView.axis = .vertical
        actionButtonStackView.alignment = .fill
        actionButtonStackView.distribution = .fill
        actionButtonStackView.spacing = 10
        contentStackView.addArrangedSubview(actionButtonStackView)

        configureActionButton(restartButton, title: "RESTART", systemImageName: "arrow.clockwise", filled: true, action: #selector(handleRestartButtonTap))
        configureActionButton(menuButton, title: "MENU", systemImageName: "house.fill", filled: false, action: #selector(handleReturnToMenuTap))
        [restartButton, menuButton].forEach(actionButtonStackView.addArrangedSubview)

        configureShortcutButton(settingsButton, title: "SETTINGS", systemImageName: "gearshape.fill", action: #selector(handleSettingsButtonTap))
        configureShortcutButton(recordsButton, title: "RECORDS", systemImageName: "chart.bar.fill", action: #selector(handleRecordsButtonTap))
        configureShortcutButton(garageButton, title: "GARAGE", systemImageName: "car.fill", action: #selector(handleGarageButtonTap))
        configureShortcutButton(shopButton, title: "SHOP", systemImageName: "cart.fill", action: #selector(handleShopButtonTap))
        shortcutButtons.forEach(menuOverlayView.addSubview)

        let topLeftAccent = makeMenuAccentBar()
        let topRightAccent = makeMenuAccentBar()
        let bottomLeftAccent = makeMenuAccentBar()
        let bottomRightAccent = makeMenuAccentBar()
        let topGlow = makeMenuGlowBar()
        let bottomGlow = makeMenuGlowBar()

        menuAccentBars = [topLeftAccent, topRightAccent, bottomLeftAccent, bottomRightAccent]
        menuGlowBars = [topGlow, bottomGlow]
        [topLeftAccent, topRightAccent, bottomLeftAccent, bottomRightAccent, topGlow, bottomGlow].forEach(menuOverlayView.addSubview)
        menuOverlayView.bringSubviewToFront(menuCardView)
        shortcutButtons.forEach(menuOverlayView.bringSubviewToFront)
        menuCardView.bringSubviewToFront(closeSectionButton)
        menuCardView.bringSubviewToFront(centerStartButton)

        NSLayoutConstraint.activate([
            scoreLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 14),
            scoreLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),

            menuOverlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            menuOverlayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            menuOverlayView.topAnchor.constraint(equalTo: view.topAnchor),
            menuOverlayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            topGlow.topAnchor.constraint(equalTo: menuOverlayView.topAnchor),
            topGlow.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor),
            topGlow.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor),
            topGlow.heightAnchor.constraint(equalToConstant: 120),

            bottomGlow.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor),
            bottomGlow.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor),
            bottomGlow.bottomAnchor.constraint(equalTo: menuOverlayView.bottomAnchor),
            bottomGlow.heightAnchor.constraint(equalToConstant: 170),

            topLeftAccent.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor, constant: 12),
            topLeftAccent.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            topLeftAccent.widthAnchor.constraint(equalToConstant: 56),
            topLeftAccent.heightAnchor.constraint(equalToConstant: 4),

            topRightAccent.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor, constant: -12),
            topRightAccent.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            topRightAccent.widthAnchor.constraint(equalToConstant: 56),
            topRightAccent.heightAnchor.constraint(equalToConstant: 4),

            bottomLeftAccent.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor, constant: 12),
            bottomLeftAccent.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            bottomLeftAccent.widthAnchor.constraint(equalToConstant: 56),
            bottomLeftAccent.heightAnchor.constraint(equalToConstant: 4),

            bottomRightAccent.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor, constant: -12),
            bottomRightAccent.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            bottomRightAccent.widthAnchor.constraint(equalToConstant: 56),
            bottomRightAccent.heightAnchor.constraint(equalToConstant: 4),

            menuCardView.leadingAnchor.constraint(equalTo: menuOverlayView.leadingAnchor),
            menuCardView.trailingAnchor.constraint(equalTo: menuOverlayView.trailingAnchor),
            menuCardView.topAnchor.constraint(equalTo: menuOverlayView.topAnchor),
            menuCardView.bottomAnchor.constraint(equalTo: menuOverlayView.bottomAnchor),

            centerStartButton.leadingAnchor.constraint(equalTo: menuCardView.leadingAnchor),
            centerStartButton.trailingAnchor.constraint(equalTo: menuCardView.trailingAnchor),
            centerStartButton.topAnchor.constraint(equalTo: menuCardView.topAnchor),
            centerStartButton.bottomAnchor.constraint(equalTo: menuCardView.bottomAnchor),

            closeSectionButton.leadingAnchor.constraint(equalTo: menuCardView.safeAreaLayoutGuide.leadingAnchor, constant: 14),
            closeSectionButton.topAnchor.constraint(equalTo: menuCardView.safeAreaLayoutGuide.topAnchor, constant: 14),
            closeSectionButton.widthAnchor.constraint(equalToConstant: 40),
            closeSectionButton.heightAnchor.constraint(equalToConstant: 40),

            menuStateIconContainerView.widthAnchor.constraint(equalToConstant: 82),
            menuStateIconContainerView.heightAnchor.constraint(equalToConstant: 82),

            menuStateIconImageView.centerXAnchor.constraint(equalTo: menuStateIconContainerView.centerXAnchor),
            menuStateIconImageView.centerYAnchor.constraint(equalTo: menuStateIconContainerView.centerYAnchor),
            menuStateIconImageView.widthAnchor.constraint(equalToConstant: 42),
            menuStateIconImageView.heightAnchor.constraint(equalToConstant: 42),

            contentStackView.leadingAnchor.constraint(equalTo: menuCardView.safeAreaLayoutGuide.leadingAnchor, constant: 22),
            contentStackView.trailingAnchor.constraint(equalTo: menuCardView.safeAreaLayoutGuide.trailingAnchor, constant: -22),
            contentStackView.centerYAnchor.constraint(equalTo: menuCardView.centerYAnchor),

            menuDetailLabel.leadingAnchor.constraint(equalTo: menuDetailContainerView.leadingAnchor, constant: 18),
            menuDetailLabel.trailingAnchor.constraint(equalTo: menuDetailContainerView.trailingAnchor, constant: -18),
            menuDetailLabel.topAnchor.constraint(equalTo: menuDetailContainerView.topAnchor, constant: 16),
            menuDetailLabel.bottomAnchor.constraint(equalTo: menuDetailContainerView.bottomAnchor, constant: -16),
            menuDetailContainerView.heightAnchor.constraint(greaterThanOrEqualToConstant: 56),

            restartButton.heightAnchor.constraint(equalToConstant: 56),
            menuButton.heightAnchor.constraint(equalToConstant: 46),

            settingsButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 22),
            settingsButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 26),
            settingsButton.widthAnchor.constraint(equalToConstant: 96),
            settingsButton.heightAnchor.constraint(equalToConstant: 96),

            recordsButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -22),
            recordsButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 26),
            recordsButton.widthAnchor.constraint(equalToConstant: 96),
            recordsButton.heightAnchor.constraint(equalToConstant: 96),

            garageButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 22),
            garageButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -28),
            garageButton.widthAnchor.constraint(equalToConstant: 96),
            garageButton.heightAnchor.constraint(equalToConstant: 96),

            shopButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -22),
            shopButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -28),
            shopButton.widthAnchor.constraint(equalToConstant: 96),
            shopButton.heightAnchor.constraint(equalToConstant: 96),
        ])

        contentStackView.setCustomSpacing(18, after: menuStateIconContainerView)
    }

    private func configureShortcutButton(_ button: UIButton, title: String, systemImageName: String, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false

        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: systemImageName)
        configuration.imagePlacement = .top
        configuration.imagePadding = 10
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 10, bottom: 12, trailing: 10)
        configuration.baseForegroundColor = menuAccentColor

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.monospacedSystemFont(ofSize: 11, weight: .bold)
        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)

        button.configuration = configuration
        button.backgroundColor = menuCardColor
        button.layer.cornerRadius = 24
        button.layer.borderWidth = 1.5
        button.layer.borderColor = UIColor.white.withAlphaComponent(0.14).cgColor
        button.layer.shadowColor = menuAccentGlowColor.cgColor
        button.layer.shadowOpacity = 0.18
        button.layer.shadowRadius = 10
        button.layer.shadowOffset = CGSize(width: 0, height: 8)
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func configureActionButton(_ button: UIButton, title: String, systemImageName: String, filled: Bool, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false

        var configuration = UIButton.Configuration.filled()
        configuration.image = UIImage(systemName: systemImageName)
        configuration.imagePlacement = .leading
        configuration.imagePadding = 8
        configuration.cornerStyle = .capsule
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 16, leading: 18, bottom: 16, trailing: 18)

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.systemFont(ofSize: 17, weight: .heavy)
        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)

        if filled {
            configuration.baseBackgroundColor = .white
            configuration.baseForegroundColor = .black
        } else {
            configuration.baseBackgroundColor = UIColor.white.withAlphaComponent(0.08)
            configuration.baseForegroundColor = .white
        }

        button.configuration = configuration
        button.layer.borderWidth = filled ? 0 : 1.2
        button.layer.borderColor = filled ? UIColor.clear.cgColor : UIColor.white.withAlphaComponent(0.20).cgColor
        button.layer.shadowColor = menuAccentGlowColor.cgColor
        button.layer.shadowOpacity = filled ? 0.75 : 0.35
        button.layer.shadowRadius = 18
        button.layer.shadowOffset = CGSize(width: 0, height: 10)
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func makeMenuAccentBar() -> UIView {
        let bar = UIView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.backgroundColor = menuAccentColor
        bar.layer.cornerRadius = 2
        return bar
    }

    private func makeMenuGlowBar() -> UIView {
        let glowBar = UIView()
        glowBar.translatesAutoresizingMaskIntoConstraints = false
        glowBar.backgroundColor = menuAccentGlowColor
        return glowBar
    }

    private func showStartMenu(section: StartMenuSection = .home) {
        menuMode = .start
        startMenuSection = section
        scoreLabel.isHidden = true
        centerStartButton.isHidden = section != .home
        actionButtonStackView.isHidden = true
        setShortcutButtonsHidden(section != .home)
        menuOverlayView.isHidden = false
        applyMenuVisualStyle()
        updateStartMenuContent()
    }

    private func updateStartMenuContent() {
        menuDetailLabel.attributedText = nil
        if startMenuSection == .home {
            menuEyebrowLabel.isHidden = false
            menuSubtitleLabel.isHidden = true
            menuDetailContainerView.isHidden = true
            menuFooterLabel.isHidden = true
            menuEyebrowLabel.text = "CLICK"
            menuTitleLabel.text = "START"
            updateShortcutButtonStates()
            return
        }

        menuEyebrowLabel.isHidden = false
        menuSubtitleLabel.isHidden = false
        menuDetailContainerView.isHidden = false
        menuFooterLabel.isHidden = false
        menuEyebrowLabel.text = "CITY RUN / READY"
        menuTitleLabel.text = "LANE RUSH"
        menuSubtitleLabel.text = "Tap the center panel to start.\nUse the side icons for menu slots."
        menuDetailLabel.text = startMenuSection.detailText
        menuFooterLabel.text = startMenuSection.footerText
        updateShortcutButtonStates()
    }

    private func showGameOverMenu(score: Int) {
        menuMode = .gameOver(score: score)
        scoreLabel.isHidden = true
        centerStartButton.isHidden = true
        closeSectionButton.isHidden = true
        actionButtonStackView.isHidden = false
        setShortcutButtonsHidden(true)
        menuEyebrowLabel.text = "GAME OVER"
        menuTitleLabel.text = "TRY AGAIN"
        menuSubtitleLabel.text = "Restart to jump back into the race."
        menuDetailLabel.attributedText = nil
        menuDetailLabel.text = nil
        menuFooterLabel.isHidden = false
        menuFooterLabel.text = "Score \(score)"
        menuOverlayView.isHidden = false
        applyMenuVisualStyle()
    }

    private func setShortcutButtonsHidden(_ isHidden: Bool) {
        shortcutButtons.forEach { $0.isHidden = isHidden }
    }

    private func updateShortcutButtonStates() {
        updateShortcutButton(settingsButton, selected: startMenuSection == .settings)
        updateShortcutButton(recordsButton, selected: startMenuSection == .records)
        updateShortcutButton(garageButton, selected: startMenuSection == .garage)
        updateShortcutButton(shopButton, selected: startMenuSection == .shop)
    }

    private func updateShortcutButton(_ button: UIButton, selected: Bool) {
        button.backgroundColor = selected ? UIColor.white.withAlphaComponent(0.12) : menuCardColor
        button.layer.borderColor = selected ? UIColor.white.withAlphaComponent(0.32).cgColor : UIColor.white.withAlphaComponent(0.14).cgColor
        button.transform = selected ? CGAffineTransform(scaleX: 1.04, y: 1.04) : .identity
    }

    private func applyMenuVisualStyle() {
        let accentColor: UIColor
        let accentGlowColor: UIColor
        let cardColor: UIColor
        let showsCardBackground: Bool
        let showsCloseSectionButton: Bool

        switch menuMode {
        case .start:
            accentColor = menuAccentColor
            accentGlowColor = menuAccentGlowColor
            cardColor = menuCardColor
            showsCardBackground = startMenuSection != .home
            showsCloseSectionButton = startMenuSection != .home
            menuOverlayView.backgroundColor = UIColor(white: 0.01, alpha: 0.80)
            menuStateIconContainerView.isHidden = true
            menuTitleLabel.textColor = .white
            menuTitleLabel.font = startMenuSection == .home
                ? UIFont.systemFont(ofSize: 58, weight: .black)
                : UIFont.systemFont(ofSize: 50, weight: .black)
            menuTitleLabel.numberOfLines = 1
            menuEyebrowLabel.font = startMenuSection == .home
                ? UIFont.monospacedSystemFont(ofSize: 11, weight: .bold)
                : UIFont.monospacedSystemFont(ofSize: 13, weight: .bold)
            menuSubtitleLabel.textColor = UIColor.white.withAlphaComponent(0.80)
            menuSubtitleLabel.font = UIFont.systemFont(ofSize: 19, weight: .semibold)
            menuDetailLabel.font = UIFont.monospacedSystemFont(ofSize: 14, weight: .bold)
            menuDetailContainerView.backgroundColor = UIColor.white.withAlphaComponent(0.04)
            menuDetailContainerView.layer.borderColor = UIColor.white.withAlphaComponent(0.10).cgColor
            menuFooterLabel.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        case .gameOver:
            accentColor = gameOverAccentColor
            accentGlowColor = gameOverAccentGlowColor
            cardColor = gameOverCardColor
            showsCardBackground = true
            showsCloseSectionButton = false
            menuOverlayView.backgroundColor = UIColor(white: 0.01, alpha: 0.80)
            menuStateIconContainerView.isHidden = true
            menuDetailContainerView.isHidden = true
            menuTitleLabel.textColor = UIColor.white
            menuTitleLabel.font = UIFont.systemFont(ofSize: 30, weight: .bold)
            menuTitleLabel.numberOfLines = 1
            menuEyebrowLabel.font = UIFont.monospacedSystemFont(ofSize: 11, weight: .bold)
            menuSubtitleLabel.textColor = UIColor.white.withAlphaComponent(0.78)
            menuSubtitleLabel.font = UIFont.systemFont(ofSize: 15, weight: .medium)
            menuDetailContainerView.backgroundColor = UIColor.clear
            menuDetailContainerView.layer.borderColor = UIColor.clear.cgColor
            menuFooterLabel.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        }

        menuCardView.backgroundColor = showsCardBackground ? cardColor : .clear
        menuCardView.layer.borderColor = showsCardBackground ? accentColor.withAlphaComponent(0.12).cgColor : UIColor.clear.cgColor
        menuCardView.layer.shadowColor = UIColor.black.withAlphaComponent(0.35).cgColor
        menuCardView.layer.shadowOpacity = showsCardBackground ? 0.75 : 0
        menuAccentBars.forEach { $0.backgroundColor = accentColor }
        menuGlowBars.forEach { $0.backgroundColor = accentGlowColor }
        menuStateIconContainerView.backgroundColor = accentColor.withAlphaComponent(0.14)
        menuStateIconContainerView.layer.borderColor = accentColor.withAlphaComponent(0.45).cgColor
        menuStateIconImageView.image = UIImage(systemName: "arrow.clockwise.circle.fill")
        menuStateIconImageView.tintColor = accentColor
        menuEyebrowLabel.textColor = accentColor
        menuDetailLabel.textColor = accentColor
        closeSectionButton.isHidden = !showsCloseSectionButton

        updateActionButtonAppearance(restartButton, accentColor: accentColor, filled: true)
        updateActionButtonAppearance(menuButton, accentColor: accentColor, filled: false)
    }

    private func updateActionButtonAppearance(_ button: UIButton, accentColor: UIColor, filled: Bool) {
        guard var configuration = button.configuration else {
            return
        }

        switch menuMode {
        case .start:
            if filled {
                configuration.baseBackgroundColor = accentColor
                configuration.baseForegroundColor = UIColor(red: 0.18, green: 0.13, blue: 0.04, alpha: 1)
                configuration.contentInsets = NSDirectionalEdgeInsets(top: 18, leading: 20, bottom: 18, trailing: 20)
                button.layer.borderWidth = 0
                button.layer.borderColor = UIColor.clear.cgColor
                button.layer.shadowOpacity = 0.82
            } else {
                configuration.baseBackgroundColor = UIColor.white.withAlphaComponent(0.08)
                configuration.baseForegroundColor = .white
                button.layer.borderWidth = 1.2
                button.layer.borderColor = UIColor.white.withAlphaComponent(0.16).cgColor
                button.layer.shadowOpacity = 0.35
            }
        case .gameOver:
            let title = button === restartButton ? "RESTART" : "MENU"
            var titleAttributes = AttributeContainer()
            titleAttributes.font = UIFont.systemFont(ofSize: button === restartButton ? 16 : 14, weight: .semibold)
            configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)
            configuration.baseBackgroundColor = UIColor.white.withAlphaComponent(button === restartButton ? 0.08 : 0.04)
            configuration.baseForegroundColor = .white
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 18, bottom: 14, trailing: 18)
            button.layer.borderWidth = button === restartButton ? 1.2 : 1
            button.layer.borderColor = UIColor.white.withAlphaComponent(button === restartButton ? 0.22 : 0.12).cgColor
            button.layer.shadowOpacity = button === restartButton ? 0.18 : 0.08
        }

        button.configuration = configuration
        button.layer.shadowColor = accentColor.withAlphaComponent(filled ? 0.46 : 0.26).cgColor
    }

    private func bindSceneCallbacks() {
        gameScene.onScoreChange = { [weak self] score in
            self?.scoreLabel.text = "Score \(score)"
        }

        gameScene.onGameOver = { [weak self] score in
            self?.showGameOverMenu(score: score)
        }

        gameScene.onRestart = { [weak self] in
            guard let self else {
                return
            }

            self.scoreLabel.text = "Score 0"

            switch self.menuMode {
            case .start:
                self.showStartMenu(section: self.startMenuSection)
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

        gameScene.movePlayerLane(direction: -1)
    }

    @objc
    private func handleRightSwipe() {
        guard menuOverlayView.isHidden else {
            return
        }

        gameScene.movePlayerLane(direction: 1)
    }

    @objc
    private func handleCenterStartTap() {
        guard case .start = menuMode else {
            return
        }

        menuOverlayView.isHidden = true
        scoreLabel.isHidden = false
        startMenuSection = .home
        gameScene.startGame()
    }

    @objc
    private func handleRestartButtonTap() {
        guard case .gameOver = menuMode else {
            return
        }

        menuOverlayView.isHidden = true
        scoreLabel.isHidden = false
        gameScene.restart()
    }

    @objc
    private func handleReturnToMenuTap() {
        startMenuSection = .home
        showStartMenu(section: .home)
        gameScene.returnToMenu()
    }

    @objc
    private func handleCloseSectionButtonTap() {
        showStartMenu(section: .home)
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
        showStartMenu(section: startMenuSection == .settings ? .home : .settings)
    }

    @objc
    private func handleRecordsButtonTap() {
        showStartMenu(section: startMenuSection == .records ? .home : .records)
    }

    @objc
    private func handleGarageButtonTap() {
        showStartMenu(section: startMenuSection == .garage ? .home : .garage)
    }

    @objc
    private func handleShopButtonTap() {
        showStartMenu(section: startMenuSection == .shop ? .home : .shop)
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
