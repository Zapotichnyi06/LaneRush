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

    private struct GarageVehicle {
        let title: String
        let subtitle: String
        let detailText: String
        let price: Int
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
    private let garagePreviewContainerView = UIView()
    private let garagePreviewSceneView = SCNView()
    private let menuSubtitleLabel = UILabel()
    private let menuDetailContainerView = UIView()
    private let menuDetailLabel = UILabel()
    private let menuFooterLabel = UILabel()
    private let garageControlsStackView = UIStackView()
    private let garageNavigationStackView = UIStackView()
    private let garagePreviousButton = UIButton(type: .system)
    private let garageSelectButton = UIButton(type: .system)
    private let garageNextButton = UIButton(type: .system)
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
    private var coinBalance = 0
    private var ownedGarageVehicleIndices: Set<Int> = [0]
    private var hasAwardedCoinsForCurrentRun = false
    private var selectedGarageVehicleIndex = 0
    private var garagePreviewVehicleIndex = 0
    private let coinBalanceDefaultsKey = "economy.coinBalance"
    private let ownedGarageVehiclesDefaultsKey = "economy.ownedGarageVehicleIndices"
    private let garageSelectionDefaultsKey = "garage.selectedVehicleIndex"
    private let garageVehicles: [GarageVehicle] = [
        GarageVehicle(
            title: "CITY HATCH",
            subtitle: "Short urban hatchback for quick lane changes.",
            detailText: "CLASS  Hatchback\nPRICE  Free\nSTYLE  Compact city body",
            price: 0
        ),
        GarageVehicle(
            title: "STREET SEDAN",
            subtitle: "Balanced everyday sedan with a clean low profile.",
            detailText: "CLASS  Sedan\nPRICE  180 coins\nSTYLE  Smooth city shell",
            price: 180
        ),
        GarageVehicle(
            title: "METRO SPORT",
            subtitle: "Sharp low sports car built for fast tunnel runs.",
            detailText: "CLASS  Sports coupe\nPRICE  340 coins\nSTYLE  Bold aero body",
            price: 340
        ),
        GarageVehicle(
            title: "SUNSET ROADSTER",
            subtitle: "Open roadster silhouette with a sleek front line.",
            detailText: "CLASS  Roadster\nPRICE  520 coins\nSTYLE  Light fast frame",
            price: 520
        ),
        GarageVehicle(
            title: "IRON MUSCLE",
            subtitle: "Heavy muscle body with a raw classic street stance.",
            detailText: "CLASS  Muscle car\nPRICE  690 coins\nSTYLE  Wide hood and deep rear",
            price: 690
        ),
        GarageVehicle(
            title: "TWIN MUSCLE",
            subtitle: "Second-gen muscle machine with a tougher race shell.",
            detailText: "CLASS  Muscle GT\nPRICE  840 coins\nSTYLE  Long body and power trim",
            price: 840
        ),
        GarageVehicle(
            title: "NIGHT SUV",
            subtitle: "Tall street SUV with a steady wide stance.",
            detailText: "CLASS  SUV\nPRICE  990 coins\nSTYLE  Elevated body and dark trim",
            price: 990
        ),
        GarageVehicle(
            title: "URBAN PICKUP",
            subtitle: "Pickup shell with extra mass and a rugged rear bed.",
            detailText: "CLASS  Pickup\nPRICE  1180 coins\nSTYLE  Utility body and raised ride",
            price: 1180
        ),
        GarageVehicle(
            title: "CITY TAXI",
            subtitle: "Bright taxi favorite that stands out in the lane pack.",
            detailText: "CLASS  Taxi sedan\nPRICE  1390 coins\nSTYLE  Service body and roof light",
            price: 1390
        ),
        GarageVehicle(
            title: "PATROL SEDAN",
            subtitle: "Pursuit sedan with police trim and a hard front face.",
            detailText: "CLASS  Patrol sedan\nPRICE  1980 coins\nSTYLE  Light bar and interceptor body",
            price: 1980
        ),
        GarageVehicle(
            title: "ROYAL LIMO",
            subtitle: "Long luxury limousine with an extended premium shell.",
            detailText: "CLASS  Limousine\nPRICE  2280 coins\nSTYLE  Elite stretch body",
            price: 2280
        ),
        GarageVehicle(
            title: "PATROL SPORT",
            subtitle: "Fast police sports car built for aggressive pursuit runs.",
            detailText: "CLASS  Police sports\nPRICE  2580 coins\nSTYLE  Pursuit aero trim",
            price: 2580
        ),
        GarageVehicle(
            title: "TITAN MONSTER",
            subtitle: "Huge lifted truck with oversized tires and a wild stance.",
            detailText: "CLASS  Monster truck\nPRICE  3180 coins\nSTYLE  Tall ride and giant wheels",
            price: 3180
        ),
    ]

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
        restoreEconomyState()
        restoreGarageSelection()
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

        garagePreviewContainerView.translatesAutoresizingMaskIntoConstraints = false
        garagePreviewContainerView.backgroundColor = .clear
        garagePreviewContainerView.layer.cornerRadius = 0
        garagePreviewContainerView.layer.borderWidth = 0
        garagePreviewContainerView.layer.borderColor = UIColor.clear.cgColor
        garagePreviewContainerView.clipsToBounds = false
        garagePreviewContainerView.isHidden = true

        garagePreviewSceneView.translatesAutoresizingMaskIntoConstraints = false
        garagePreviewSceneView.backgroundColor = .clear
        garagePreviewSceneView.isPlaying = true
        garagePreviewSceneView.rendersContinuously = true
        garagePreviewSceneView.autoenablesDefaultLighting = false
        garagePreviewSceneView.antialiasingMode = .multisampling4X
        garagePreviewSceneView.allowsCameraControl = false
        garagePreviewContainerView.addSubview(garagePreviewSceneView)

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

        garageControlsStackView.translatesAutoresizingMaskIntoConstraints = false
        garageControlsStackView.axis = .vertical
        garageControlsStackView.alignment = .center
        garageControlsStackView.distribution = .fill
        garageControlsStackView.spacing = 10
        garageControlsStackView.isHidden = true

        garageNavigationStackView.translatesAutoresizingMaskIntoConstraints = false
        garageNavigationStackView.axis = .horizontal
        garageNavigationStackView.alignment = .fill
        garageNavigationStackView.distribution = .fillEqually
        garageNavigationStackView.spacing = 10

        configureGarageControlButton(garagePreviousButton, title: "PREV", systemImageName: "chevron.left", filled: false, action: #selector(handleGaragePreviousButtonTap))
        configureGarageControlButton(garageSelectButton, title: "USE", systemImageName: "checkmark", filled: true, action: #selector(handleGarageSelectButtonTap))
        configureGarageControlButton(garageNextButton, title: "NEXT", systemImageName: "chevron.right", filled: false, action: #selector(handleGarageNextButtonTap))
        [garagePreviousButton, garageNextButton].forEach(garageNavigationStackView.addArrangedSubview)
        garageControlsStackView.addArrangedSubview(garageNavigationStackView)
        garageControlsStackView.addArrangedSubview(garageSelectButton)

        [menuEyebrowLabel, menuTitleLabel, garagePreviewContainerView, menuSubtitleLabel, menuDetailContainerView, menuFooterLabel, garageControlsStackView].forEach {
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
        configureShortcutButton(recordsButton, title: "RECORDS", systemImageName: "trophy.fill", action: #selector(handleRecordsButtonTap))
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

            garagePreviewSceneView.leadingAnchor.constraint(equalTo: garagePreviewContainerView.leadingAnchor),
            garagePreviewSceneView.trailingAnchor.constraint(equalTo: garagePreviewContainerView.trailingAnchor),
            garagePreviewSceneView.topAnchor.constraint(equalTo: garagePreviewContainerView.topAnchor),
            garagePreviewSceneView.bottomAnchor.constraint(equalTo: garagePreviewContainerView.bottomAnchor),
            garagePreviewContainerView.heightAnchor.constraint(equalToConstant: 220),

            menuDetailLabel.leadingAnchor.constraint(equalTo: menuDetailContainerView.leadingAnchor, constant: 18),
            menuDetailLabel.trailingAnchor.constraint(equalTo: menuDetailContainerView.trailingAnchor, constant: -18),
            menuDetailLabel.topAnchor.constraint(equalTo: menuDetailContainerView.topAnchor, constant: 16),
            menuDetailLabel.bottomAnchor.constraint(equalTo: menuDetailContainerView.bottomAnchor, constant: -16),
            menuDetailContainerView.heightAnchor.constraint(greaterThanOrEqualToConstant: 56),

            garageNavigationStackView.widthAnchor.constraint(equalTo: garageControlsStackView.widthAnchor),
            garagePreviousButton.heightAnchor.constraint(equalToConstant: 52),
            garageSelectButton.heightAnchor.constraint(equalToConstant: 52),
            garageSelectButton.widthAnchor.constraint(equalToConstant: 170),
            garageNextButton.heightAnchor.constraint(equalToConstant: 52),

            restartButton.heightAnchor.constraint(equalToConstant: 56),
            menuButton.heightAnchor.constraint(equalToConstant: 56),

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
        contentStackView.setCustomSpacing(10, after: menuFooterLabel)
    }

    private func configureShortcutButton(_ button: UIButton, title: String, systemImageName: String, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false

        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: systemImageName)
        configuration.imagePlacement = .top
        configuration.imagePadding = 0
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 10, bottom: 14, trailing: 10)
        configuration.baseForegroundColor = menuAccentColor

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

    private func configureGarageControlButton(_ button: UIButton, title: String, systemImageName: String, filled: Bool, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false

        var configuration = UIButton.Configuration.filled()
        configuration.image = UIImage(systemName: systemImageName)
        configuration.imagePlacement = .leading
        configuration.imagePadding = 8
        configuration.cornerStyle = .large
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16)

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)

        configuration.baseBackgroundColor = filled ? .white : UIColor.white.withAlphaComponent(0.07)
        configuration.baseForegroundColor = filled ? UIColor(white: 0.05, alpha: 1) : .white

        button.configuration = configuration
        button.titleLabel?.numberOfLines = 1
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.8
        button.layer.cornerRadius = 18
        button.layer.borderWidth = filled ? 0 : 1
        button.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = filled ? 0.22 : 0.10
        button.layer.shadowRadius = 12
        button.layer.shadowOffset = CGSize(width: 0, height: 8)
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
        if section == .garage || section == .shop {
            garagePreviewVehicleIndex = selectedGarageVehicleIndex
        }
        scoreLabel.isHidden = true
        centerStartButton.isHidden = section != .home
        garageControlsStackView.isHidden = !(section == .garage || section == .shop)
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
            garagePreviewContainerView.isHidden = true
            menuSubtitleLabel.isHidden = true
            menuDetailContainerView.isHidden = true
            menuFooterLabel.isHidden = true
            garageControlsStackView.isHidden = true
            menuEyebrowLabel.text = "CLICK"
            menuTitleLabel.text = "START"
            updateShortcutButtonStates()
            return
        }

        if startMenuSection == .garage {
            updateGarageContent()
            updateShortcutButtonStates()
            return
        }

        if startMenuSection == .shop {
            updateShopContent()
            updateShortcutButtonStates()
            return
        }

        menuEyebrowLabel.isHidden = false
        garagePreviewContainerView.isHidden = true
        menuSubtitleLabel.isHidden = false
        menuDetailContainerView.isHidden = false
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = true
        menuEyebrowLabel.text = "CITY RUN / READY"
        menuTitleLabel.text = "LANE RUSH"
        menuSubtitleLabel.text = "Tap the center panel to start.\nUse the side icons for menu slots."
        menuDetailLabel.text = startMenuSection.detailText
        menuFooterLabel.text = startMenuSection.footerText
        updateShortcutButtonStates()
    }

    private func updateShopContent() {
        menuEyebrowLabel.isHidden = false
        garagePreviewContainerView.isHidden = false
        menuSubtitleLabel.isHidden = false
        menuDetailContainerView.isHidden = false
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = false

        guard !garageVehicles.isEmpty else {
            menuEyebrowLabel.text = "SHOP"
            menuTitleLabel.text = "UNAVAILABLE"
            menuSubtitleLabel.text = "No vehicles are configured for the shop."
            menuDetailLabel.text = "Add garage vehicle data to populate the catalog."
            menuFooterLabel.text = "Balance: \(coinBalance) coins"
            garagePreviousButton.isEnabled = false
            garageSelectButton.isEnabled = false
            garageNextButton.isEnabled = false
            garagePreviewSceneView.scene = nil
            return
        }

        let clampedPreviewIndex = max(0, min(garageVehicles.count - 1, garagePreviewVehicleIndex))
        garagePreviewVehicleIndex = clampedPreviewIndex
        let vehicle = garageVehicles[clampedPreviewIndex]
        let isOwned = isVehicleOwned(at: clampedPreviewIndex)
        let canBuy = canPurchaseVehicle(at: clampedPreviewIndex)

        menuEyebrowLabel.text = "SHOP"
        menuTitleLabel.text = vehicle.title
        menuSubtitleLabel.text = vehicle.subtitle
        menuDetailLabel.text = vehicle.detailText
        menuFooterLabel.text = "Balance: \(coinBalance) coins • Car \(clampedPreviewIndex + 1) of \(garageVehicles.count)"

        garagePreviousButton.isEnabled = garageVehicles.count > 1
        garageNextButton.isEnabled = garageVehicles.count > 1
        updateGaragePreview()
        updateShopActionButton(isOwned: isOwned, canBuy: canBuy, price: vehicle.price)
    }

    private func showGameOverMenu(score: Int) {
        applyRunRewardIfNeeded(for: score)
        menuMode = .gameOver(score: score)
        scoreLabel.isHidden = true
        centerStartButton.isHidden = true
        closeSectionButton.isHidden = true
        garagePreviewContainerView.isHidden = true
        garageControlsStackView.isHidden = true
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

    private func restoreGarageSelection() {
        guard !garageVehicles.isEmpty else {
            selectedGarageVehicleIndex = 0
            garagePreviewVehicleIndex = 0
            return
        }

        let savedIndex = UserDefaults.standard.integer(forKey: garageSelectionDefaultsKey)
        let clampedIndex = max(0, min(garageVehicles.count - 1, savedIndex))
        ensureVehicleOwnership(for: clampedIndex)
        selectedGarageVehicleIndex = clampedIndex
        garagePreviewVehicleIndex = clampedIndex
        gameScene.setSelectedGarageVehicle(index: clampedIndex)
    }

    private func restoreEconomyState() {
        coinBalance = max(0, UserDefaults.standard.integer(forKey: coinBalanceDefaultsKey))

        let savedOwnedIndices = (UserDefaults.standard.array(forKey: ownedGarageVehiclesDefaultsKey) as? [Int] ?? [])
            .filter { garageVehicles.indices.contains($0) }
        ownedGarageVehicleIndices = Set(savedOwnedIndices)
        ownedGarageVehicleIndices.insert(0)
        saveOwnedGarageVehicles()
        saveCoinBalance()
    }

    private func saveCoinBalance() {
        UserDefaults.standard.set(coinBalance, forKey: coinBalanceDefaultsKey)
    }

    private func saveOwnedGarageVehicles() {
        UserDefaults.standard.set(Array(ownedGarageVehicleIndices).sorted(), forKey: ownedGarageVehiclesDefaultsKey)
    }

    private func ensureVehicleOwnership(for index: Int) {
        guard garageVehicles.indices.contains(index) else {
            return
        }

        ownedGarageVehicleIndices.insert(index)
        saveOwnedGarageVehicles()
    }

    private func grantCoins(_ amount: Int) {
        guard amount > 0 else {
            return
        }

        coinBalance += amount
        saveCoinBalance()
    }

    private func coinReward(for score: Int) -> Int {
        guard score > 0 else {
            return 0
        }

        return max(12, score / 8)
    }

    private func applyRunRewardIfNeeded(for score: Int) {
        guard !hasAwardedCoinsForCurrentRun else {
            return
        }

        hasAwardedCoinsForCurrentRun = true
        grantCoins(coinReward(for: score))
    }

    private func resetRunRewardState() {
        hasAwardedCoinsForCurrentRun = false
    }

    private func isVehicleOwned(at index: Int) -> Bool {
        ownedGarageVehicleIndices.contains(index)
    }

    private func canPurchaseVehicle(at index: Int) -> Bool {
        guard garageVehicles.indices.contains(index) else {
            return false
        }

        return !isVehicleOwned(at: index) && coinBalance >= garageVehicles[index].price
    }

    @discardableResult
    private func purchaseVehicle(at index: Int) -> Bool {
        guard canPurchaseVehicle(at: index) else {
            return false
        }

        coinBalance -= garageVehicles[index].price
        ownedGarageVehicleIndices.insert(index)
        saveCoinBalance()
        saveOwnedGarageVehicles()
        return true
    }

    private func updateGarageContent() {
        menuEyebrowLabel.isHidden = false
        garagePreviewContainerView.isHidden = false
        menuSubtitleLabel.isHidden = false
        menuDetailContainerView.isHidden = true
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = false

        guard !garageVehicles.isEmpty else {
            menuEyebrowLabel.text = "GARAGE"
            menuTitleLabel.text = "UNAVAILABLE"
            menuSubtitleLabel.text = "No vehicles were found for the garage."
            menuDetailLabel.text = "Add player vehicle assets to enable this section."
            menuFooterLabel.text = "Garage is currently empty."
            garagePreviousButton.isEnabled = false
            garageSelectButton.isEnabled = false
            garageNextButton.isEnabled = false
            garagePreviewSceneView.scene = nil
            return
        }

        let clampedPreviewIndex = max(0, min(garageVehicles.count - 1, garagePreviewVehicleIndex))
        garagePreviewVehicleIndex = clampedPreviewIndex
        let vehicle = garageVehicles[clampedPreviewIndex]
        let isOwned = isVehicleOwned(at: clampedPreviewIndex)
        let isSelected = isOwned && clampedPreviewIndex == selectedGarageVehicleIndex

        menuEyebrowLabel.text = "GARAGE"
        menuTitleLabel.text = vehicle.title
        menuSubtitleLabel.text = isOwned
            ? vehicle.subtitle
            : "\(vehicle.subtitle)\nUnlock this car in Shop for \(vehicle.price) coins."
        menuFooterLabel.text = isOwned
            ? "Car \(clampedPreviewIndex + 1) of \(garageVehicles.count)"
            : "Locked • \(vehicle.price) coins"

        garagePreviousButton.isEnabled = garageVehicles.count > 1
        garageNextButton.isEnabled = garageVehicles.count > 1
        updateGaragePreview()
        updateGarageSelectButton(isOwned: isOwned, isSelected: isSelected)
    }

    private func updateGaragePreview() {
        guard !garageVehicles.isEmpty else {
            garagePreviewSceneView.scene = nil
            return
        }

        garagePreviewSceneView.scene = gameScene.makeGaragePreviewScene(index: garagePreviewVehicleIndex)
        garagePreviewSceneView.pointOfView = garagePreviewSceneView.scene?.rootNode.childNodes.first(where: { $0.camera != nil })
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

    private func updateGarageSelectButton(isOwned: Bool, isSelected: Bool) {
        guard var configuration = garageSelectButton.configuration else {
            return
        }

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        let title = isSelected ? "SELECTED" : (isOwned ? "USE" : "LOCKED")
        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)
        configuration.image = UIImage(systemName: isSelected ? "checkmark.circle.fill" : (isOwned ? "checkmark" : "lock.fill"))
        configuration.baseBackgroundColor = isSelected ? UIColor.systemGreen : (isOwned ? .white : UIColor.white.withAlphaComponent(0.07))
        configuration.baseForegroundColor = isSelected ? .white : (isOwned ? UIColor(white: 0.05, alpha: 1) : .white)
        garageSelectButton.configuration = configuration
        garageSelectButton.isEnabled = isOwned
        garageSelectButton.alpha = isOwned ? 1 : 0.65
        garageSelectButton.layer.borderWidth = isOwned ? 0 : 1
        garageSelectButton.layer.borderColor = isOwned ? UIColor.clear.cgColor : UIColor.white.withAlphaComponent(0.18).cgColor
    }

    private func updateShopActionButton(isOwned: Bool, canBuy: Bool, price: Int) {
        guard var configuration = garageSelectButton.configuration else {
            return
        }

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.systemFont(ofSize: 14, weight: .bold)

        let title: String
        let imageName: String
        let backgroundColor: UIColor
        let foregroundColor: UIColor
        let isEnabled: Bool

        if isOwned {
            title = "OWNED"
            imageName = "checkmark.circle.fill"
            backgroundColor = UIColor.systemGreen
            foregroundColor = .white
            isEnabled = false
        } else if canBuy {
            title = "BUY \(price)"
            imageName = "cart.fill.badge.plus"
            backgroundColor = .white
            foregroundColor = UIColor(white: 0.05, alpha: 1)
            isEnabled = true
        } else {
            title = "NEED \(price)"
            imageName = "lock.fill"
            backgroundColor = UIColor.white.withAlphaComponent(0.07)
            foregroundColor = .white
            isEnabled = false
        }

        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)
        configuration.image = UIImage(systemName: imageName)
        configuration.baseBackgroundColor = backgroundColor
        configuration.baseForegroundColor = foregroundColor
        garageSelectButton.configuration = configuration
        garageSelectButton.isEnabled = isEnabled
        garageSelectButton.alpha = isEnabled || isOwned ? 1 : 0.65
        garageSelectButton.layer.borderWidth = (isOwned || canBuy) ? 0 : 1
        garageSelectButton.layer.borderColor = (isOwned || canBuy) ? UIColor.clear.cgColor : UIColor.white.withAlphaComponent(0.18).cgColor
    }

    private func applyMenuVisualStyle() {
        let accentColor: UIColor
        let accentGlowColor: UIColor
        let cardColor: UIColor
        let showsCardBackground: Bool
        let showsCloseSectionButton: Bool

        switch menuMode {
        case .start:
            let isVehicleSection = startMenuSection == .garage || startMenuSection == .shop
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
                : (isVehicleSection ? UIFont.systemFont(ofSize: 38, weight: .black) : UIFont.systemFont(ofSize: 50, weight: .black))
            menuTitleLabel.numberOfLines = isVehicleSection ? 2 : 1
            menuEyebrowLabel.font = startMenuSection == .home
                ? UIFont.monospacedSystemFont(ofSize: 11, weight: .bold)
                : UIFont.monospacedSystemFont(ofSize: 13, weight: .bold)
            menuSubtitleLabel.textColor = UIColor.white.withAlphaComponent(0.80)
            menuSubtitleLabel.font = UIFont.systemFont(ofSize: isVehicleSection ? 17 : 19, weight: .semibold)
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
            menuOverlayView.backgroundColor = .clear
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
        let hidesGlowBars = {
            if case .start = menuMode {
                return startMenuSection == .home
            }

            return false
        }()

        menuAccentBars.forEach { $0.backgroundColor = accentColor }
        menuGlowBars.forEach {
            $0.backgroundColor = accentGlowColor
            $0.isHidden = hidesGlowBars
        }
        menuStateIconContainerView.backgroundColor = accentColor.withAlphaComponent(0.14)
        menuStateIconContainerView.layer.borderColor = accentColor.withAlphaComponent(0.45).cgColor
        garagePreviewContainerView.backgroundColor = .clear
        garagePreviewContainerView.layer.borderColor = UIColor.clear.cgColor
        menuStateIconImageView.image = UIImage(systemName: "arrow.clockwise.circle.fill")
        menuStateIconImageView.tintColor = accentColor
        menuEyebrowLabel.textColor = accentColor
        menuDetailLabel.textColor = accentColor
        closeSectionButton.isHidden = !showsCloseSectionButton
        [garagePreviousButton, garageNextButton].forEach { button in
            button.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        }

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
            self.resetRunRewardState()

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

        resetRunRewardState()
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
    private func handleGaragePreviousButtonTap() {
        guard !garageVehicles.isEmpty else {
            return
        }

        garagePreviewVehicleIndex = (garagePreviewVehicleIndex - 1 + garageVehicles.count) % garageVehicles.count
        updateStartMenuContent()
    }

    @objc
    private func handleGarageSelectButtonTap() {
        guard !garageVehicles.isEmpty else {
            return
        }

        if startMenuSection == .shop {
            guard purchaseVehicle(at: garagePreviewVehicleIndex) else {
                return
            }

            updateStartMenuContent()
            return
        }

        guard isVehicleOwned(at: garagePreviewVehicleIndex) else {
            return
        }

        selectedGarageVehicleIndex = max(0, min(garageVehicles.count - 1, garagePreviewVehicleIndex))
        UserDefaults.standard.set(selectedGarageVehicleIndex, forKey: garageSelectionDefaultsKey)
        gameScene.setSelectedGarageVehicle(index: selectedGarageVehicleIndex)
        updateStartMenuContent()
    }

    @objc
    private func handleGarageNextButtonTap() {
        guard !garageVehicles.isEmpty else {
            return
        }

        garagePreviewVehicleIndex = (garagePreviewVehicleIndex + 1) % garageVehicles.count
        updateStartMenuContent()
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
