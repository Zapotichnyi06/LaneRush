import GameKit
import SceneKit
import UIKit

final class GameViewController: UIViewController {
    private enum MenuMode {
        case start
        case gameOver(score: Int)
    }

    private enum StartMenuSection {
        case home
        case scenes
        case settings
        case records
        case garage
        case shop

        var detailText: String {
            switch self {
            case .home:
                return "TAP THE CENTER PANEL TO START"
            case .scenes:
                return "SCENES SLOT / READY FOR LOCATIONS"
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
            case .scenes:
                return "Choose a scene and press START."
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

    private struct SceneStoreItem {
        let environment: GameScene.DriveEnvironment
        let subtitle: String
        let detailText: String
        let price: Int
    }

    private enum ShopSection: Int {
        case root
        case cars
        case scenes
    }

    private let sceneView = SCNView()
    private let scoreLabel = UILabel()
    private let runStatusStackView = UIStackView()
    private let runCoinsCardView = UIView()
    private let runCoinsIconView = UIImageView()
    private let runCoinsValueLabel = UILabel()
    private let runDistanceCardView = UIView()
    private let runDistanceIconView = UIImageView()
    private let runDistanceValueLabel = UILabel()
    private let speedometerCardView = UIView()
    private let speedometerIconView = UIImageView()
    private let speedometerValueLabel = UILabel()
    private let nitroButton = UIButton(type: .system)
    private let nitroProgressContainerView = UIView()
    private let nitroProgressFillView = UIView()
    private let coinGainLabel = UILabel()
    private let menuOverlayView = UIView()
    private let recordsLoadingOverlayView = UIView()
    private let recordsLoadingIndicator = UIActivityIndicatorView(style: .large)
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
    private let garagePreviewLoadingIndicator = UIActivityIndicatorView(style: .large)
    private let menuSubtitleLabel = UILabel()
    private let menuDetailContainerView = UIView()
    private let menuDetailLabel = UILabel()
    private let homeCategoryStackView = UIStackView()
    private let homeVehiclesCategoryButton = UIButton(type: .system)
    private let homeScenesCategoryButton = UIButton(type: .system)
    private let shopCategoryStackView = UIStackView()
    private let shopCarsCategoryButton = UIButton(type: .system)
    private let shopScenesCategoryButton = UIButton(type: .system)
    private let homeStatusStackView = UIStackView()
    private let homeCurrencyCardView = UIView()
    private let homeCurrencyIconView = UIImageView()
    private let homeCurrencyValueLabel = UILabel()
    private let homeRecordCardView = UIView()
    private let homeRecordIconView = UIImageView()
    private let homeRecordValueLabel = UILabel()
    private let settingsControlsStackView = UIStackView()
    private let menuMusicSwitch = UISwitch()
    private let gameMusicSwitch = UISwitch()
    private let menuBalanceLabel = UILabel()
    private let menuFooterLabel = UILabel()
    private let shopSectionControl = UISegmentedControl(items: ["CARS", "SCENES"])
    private let garageControlsStackView = UIStackView()
    private let garageNavigationStackView = UIStackView()
    private let garageActionRowStackView = UIStackView()
    private let garagePreviousButton = UIButton(type: .system)
    private let garageSelectButton = UIButton(type: .system)
    private let garageNitroUpgradeButton = UIButton(type: .system)
    private let garageNitroDimView = UIView()
    private let garageNitroPanelView = UIView()
    private let garageNitroPanelTitleLabel = UILabel()
    private let garageNitroPanelStatusLabel = UILabel()
    private let garageNitroActionButton = UIButton(type: .system)
    private let garageNextButton = UIButton(type: .system)
    private let settingsButton = UIButton(type: .system)
    private let recordsButton = UIButton(type: .system)
    private let garageButton = UIButton(type: .system)
    private let shopButton = UIButton(type: .system)
    private let actionButtonStackView = UIStackView()
    private let restartButton = UIButton(type: .system)
    private let menuButton = UIButton(type: .system)
    private let gameScene = GameScene()
    private let audioManager = AudioManager()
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
    private var currentRunCoins = 0
    private var currentRunDistance = 0
    private var currentRunSpeed = 0
    private var nitroOwnedVehicleIndices: Set<Int> = []
    private var nitroUpgradeLevelsByVehicleIndex: [Int: Int] = [:]
    private var nitroRemainingSeconds = 0
    private var isNitroUsedThisRun = false
    private var isNitroActive = false
    private var isGarageNitroPanelPresented = false
    private var ownedGarageVehicleIndices: Set<Int> = [0]
    private var ownedDriveEnvironments: Set<GameScene.DriveEnvironment> = [.nightHighway]
    private var selectedGarageVehicleIndex = 0
    private var selectedDriveEnvironment: GameScene.DriveEnvironment = .nightHighway
    private var garagePreviewVehicleIndex = 0
    private var shopPreviewDriveEnvironment: GameScene.DriveEnvironment = .nightHighway
    private var scenePreviewScenes: [GameScene.DriveEnvironment: SCNScene] = [:]
    private var garagePreviewLoadWorkItem: DispatchWorkItem?
    private var garagePreviewLoadGeneration = 0
    private var currentShopSection: ShopSection = .root
    private var isOpeningRecords = false
    private var pendingGameCenterAuthenticationCompletion: ((Bool) -> Void)?
    private let gameCenterLeaderboardID = "zapotichnyi.lanerush.bestscore"
    private let coinBalanceDefaultsKey = "economy.coinBalance"
    private let ownedGarageVehiclesDefaultsKey = "economy.ownedGarageVehicleIndices"
    private let ownedDriveEnvironmentsDefaultsKey = "economy.ownedDriveEnvironmentRawValues"
    private let garageSelectionDefaultsKey = "garage.selectedVehicleIndex"
    private let driveEnvironmentDefaultsKey = "garage.selectedDriveEnvironment"
    private let garageCatalogVersionDefaultsKey = "garage.catalogVersion"
    private let nitroOwnedVehicleIndicesDefaultsKey = "garage.nitroOwnedVehicleIndices"
    private let nitroUpgradeLevelsDefaultsKey = "garage.nitroUpgradeLevels"
    private let legacyNitroUpgradeLevelDefaultsKey = "garage.nitroUpgradeLevel"
    private let menuMusicEnabledDefaultsKey = "settings.audio.menuMusicEnabled"
    private let gameMusicEnabledDefaultsKey = "settings.audio.gameMusicEnabled"
    private let bestScoreDefaultsKey = "records.bestScore"
    private let economyVersionDefaultsKey = "economy.version"
    private let currentEconomyVersion = 2
    private let currentGarageCatalogVersion = 2
    private let maxNitroUpgradeLevel = 5
    private let nitroPurchaseCost = 4_000
    private let nitroUpgradeCosts = [2_500, 5_000, 8_000, 12_000, 17_000]
    private let removedLimousineLegacyIndex = 10
    private var isMenuMusicEnabled = true
    private var isGameMusicEnabled = true
    private var bestScore = 0
    private let garageVehicles: [GarageVehicle] = [
        GarageVehicle(
            title: "CITY HATCH",
            subtitle: "Short urban hatchback for quick lane changes.",
            detailText: "CLASS  Hatchback\nSTYLE  Compact city body",
            price: 0
        ),
        GarageVehicle(
            title: "STREET SEDAN",
            subtitle: "Balanced everyday sedan with a clean low profile.",
            detailText: "CLASS  Sedan\nSTYLE  Smooth city shell",
            price: 900
        ),
        GarageVehicle(
            title: "METRO SPORT",
            subtitle: "Sharp low sports car built for fast tunnel runs.",
            detailText: "CLASS  Sports coupe\nSTYLE  Bold aero body",
            price: 1_700
        ),
        GarageVehicle(
            title: "SUNSET ROADSTER",
            subtitle: "Open roadster silhouette with a sleek front line.",
            detailText: "CLASS  Roadster\nSTYLE  Light fast frame",
            price: 2_100
        ),
        GarageVehicle(
            title: "IRON MUSCLE",
            subtitle: "Heavy muscle body with a raw classic street stance.",
            detailText: "CLASS  Muscle car\nSTYLE  Wide hood and deep rear",
            price: 2_300
        ),
        GarageVehicle(
            title: "TWIN MUSCLE",
            subtitle: "Second-gen muscle machine with a tougher race shell.",
            detailText: "CLASS  Muscle GT\nSTYLE  Long body and power trim",
            price: 2_600
        ),
        GarageVehicle(
            title: "NIGHT SUV",
            subtitle: "Tall street SUV with a steady wide stance.",
            detailText: "CLASS  SUV\nSTYLE  Elevated body and dark trim",
            price: 1_900
        ),
        GarageVehicle(
            title: "URBAN PICKUP",
            subtitle: "Pickup shell with extra mass and a rugged rear bed.",
            detailText: "CLASS  Pickup\nSTYLE  Utility body and raised ride",
            price: 2_200
        ),
        GarageVehicle(
            title: "CITY TAXI",
            subtitle: "Bright taxi favorite that stands out in the lane pack.",
            detailText: "CLASS  Taxi sedan\nSTYLE  Service body and roof light",
            price: 1_500
        ),
        GarageVehicle(
            title: "PATROL SEDAN",
            subtitle: "Pursuit sedan with police trim and a hard front face.",
            detailText: "CLASS  Patrol sedan\nSTYLE  Light bar and interceptor body",
            price: 2_900
        ),
        GarageVehicle(
            title: "PATROL SPORT",
            subtitle: "Fast police sports car built for aggressive pursuit runs.",
            detailText: "CLASS  Police sports\nSTYLE  Pursuit aero trim",
            price: 3_400
        ),
        GarageVehicle(
            title: "TITAN MONSTER",
            subtitle: "Huge lifted truck with oversized tires and a wild stance.",
            detailText: "CLASS  Monster truck\nSTYLE  Tall ride and giant wheels",
            price: 3_900
        ),
    ]

    private let sceneStoreItems: [SceneStoreItem] = [
        SceneStoreItem(
            environment: .nightHighway,
            subtitle: "Default autobahn route available from the start.",
            detailText: "CLASS  Autobahn\nSTYLE  Open road / trees / guide posts",
            price: 0
        ),
        SceneStoreItem(
            environment: .metro,
            subtitle: "Abandoned underground route with dim utility lights and cold concrete.",
            detailText: "CLASS  Metro line\nSTYLE  Cold tunnel / service lights",
            price: 1_500
        ),
        SceneStoreItem(
            environment: .industrialZone,
            subtitle: "Heavy industrial corridor with containers and hazard lights.",
            detailText: "CLASS  Industrial zone\nSTYLE  Worksite / concrete / amber glow",
            price: 2_200
        ),
        SceneStoreItem(
            environment: .neonTunnel,
            subtitle: "Futuristic neon route with glowing rails and synth lighting.",
            detailText: "CLASS  Neon tunnel\nSTYLE  Cyan-magenta / future corridor",
            price: 3_000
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

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        nitroProgressContainerView.layer.cornerRadius = nitroButton.bounds.height * 0.24
        if !isNitroActive {
            resetNitroProgress(animated: false)
        }
    }

    private var shortcutButtons: [UIButton] {
        [settingsButton, recordsButton, garageButton, shopButton]
    }

    private var currentEngineSoundProfile: EngineSoundProfile {
        engineSoundProfile(for: selectedGarageVehicleIndex)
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
        scoreLabel.isHidden = true
        resetRunStatusContent()
        runStatusStackView.isHidden = true
        speedometerCardView.isHidden = true
        restoreAudioSettings()
        restoreEconomyState()
        restoreBestScore()
        restoreGarageSelection()
        restoreOwnedDriveEnvironments()
        restoreDriveEnvironmentSelection()
        restoreNitroState()
        resetNitroRunState()
        showStartMenu(section: .home)
        audioManager.enterMenu(menuMusicEnabled: isMenuMusicEnabled)
    }

    private func engineSoundProfile(for vehicleIndex: Int) -> EngineSoundProfile {
        switch vehicleIndex {
        case 2, 3, 10:
            return .sport
        case 4, 5:
            return .muscle
        case 6, 7, 11:
            return .heavy
        default:
            return .light
        }
    }

    private var isInMenuAudioContext: Bool {
        !menuOverlayView.isHidden
    }

    private var isInRaceAudioContext: Bool {
        menuOverlayView.isHidden
    }

    private func restoreAudioSettings() {
        let defaults = UserDefaults.standard
        if let savedValue = defaults.object(forKey: menuMusicEnabledDefaultsKey) as? Bool {
            isMenuMusicEnabled = savedValue
        } else {
            isMenuMusicEnabled = true
        }

        if let savedValue = defaults.object(forKey: gameMusicEnabledDefaultsKey) as? Bool {
            isGameMusicEnabled = savedValue
        } else {
            isGameMusicEnabled = true
        }
    }

    private func saveAudioSettings() {
        UserDefaults.standard.set(isMenuMusicEnabled, forKey: menuMusicEnabledDefaultsKey)
        UserDefaults.standard.set(isGameMusicEnabled, forKey: gameMusicEnabledDefaultsKey)
    }

    private func restoreBestScore() {
        bestScore = max(0, UserDefaults.standard.integer(forKey: bestScoreDefaultsKey))
    }

    private func saveBestScore() {
        UserDefaults.standard.set(bestScore, forKey: bestScoreDefaultsKey)
    }

    private func restoreNitroState() {
        let defaults = UserDefaults.standard
        let savedCatalogVersion = defaults.integer(forKey: garageCatalogVersionDefaultsKey)

        let savedNitroOwnedIndices = (defaults.array(forKey: nitroOwnedVehicleIndicesDefaultsKey) as? [Int] ?? [])
            .compactMap { migrateGarageIndexIfNeeded($0, savedCatalogVersion: savedCatalogVersion) }
            .filter { garageVehicles.indices.contains($0) }
        nitroOwnedVehicleIndices = Set(savedNitroOwnedIndices)

        let savedUpgradeLevels = defaults.dictionary(forKey: nitroUpgradeLevelsDefaultsKey) as? [String: Int] ?? [:]
        nitroUpgradeLevelsByVehicleIndex = Dictionary(
            uniqueKeysWithValues: savedUpgradeLevels.compactMap { key, value in
                guard let rawIndex = Int(key),
                      let migratedIndex = migrateGarageIndexIfNeeded(rawIndex, savedCatalogVersion: savedCatalogVersion),
                      garageVehicles.indices.contains(migratedIndex) else {
                    return nil
                }

                return (migratedIndex, max(0, min(maxNitroUpgradeLevel, value)))
            }
        )
        nitroUpgradeLevelsByVehicleIndex = nitroUpgradeLevelsByVehicleIndex.filter { nitroOwnedVehicleIndices.contains($0.key) }

        if defaults.object(forKey: nitroOwnedVehicleIndicesDefaultsKey) == nil,
           defaults.object(forKey: nitroUpgradeLevelsDefaultsKey) == nil,
           defaults.object(forKey: legacyNitroUpgradeLevelDefaultsKey) != nil,
           garageVehicles.indices.contains(selectedGarageVehicleIndex) {
            let legacyLevel = max(0, min(maxNitroUpgradeLevel, defaults.integer(forKey: legacyNitroUpgradeLevelDefaultsKey)))
            nitroOwnedVehicleIndices.insert(selectedGarageVehicleIndex)
            nitroUpgradeLevelsByVehicleIndex[selectedGarageVehicleIndex] = legacyLevel
        }

        saveNitroState()
    }

    private func saveNitroState() {
        UserDefaults.standard.set(Array(nitroOwnedVehicleIndices).sorted(), forKey: nitroOwnedVehicleIndicesDefaultsKey)
        let encodedLevels = Dictionary(uniqueKeysWithValues: nitroUpgradeLevelsByVehicleIndex.map { (String($0.key), $0.value) })
        UserDefaults.standard.set(encodedLevels, forKey: nitroUpgradeLevelsDefaultsKey)
    }

    private func migrateGarageIndexIfNeeded(_ index: Int, savedCatalogVersion: Int) -> Int? {
        guard savedCatalogVersion < currentGarageCatalogVersion else {
            return index
        }

        if index == removedLimousineLegacyIndex {
            return nil
        }

        return index > removedLimousineLegacyIndex ? index - 1 : index
    }

    private func audioSettingsStatusText() -> String {
        let menuState = isMenuMusicEnabled ? "ON" : "OFF"
        let gameState = isGameMusicEnabled ? "ON" : "OFF"
        return "Menu music \(menuState) • Game music \(gameState)"
    }

    private func updateBestScoreIfNeeded(with score: Int) {
        guard score > bestScore else {
            return
        }

        bestScore = score
        saveBestScore()
        submitBestScoreToGameCenterIfPossible()
    }

    private func configureOverlay() {
        [scoreLabel, runStatusStackView, speedometerCardView, nitroButton, coinGainLabel, menuOverlayView, recordsLoadingOverlayView].forEach {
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
        scoreLabel.isHidden = true

        runStatusStackView.translatesAutoresizingMaskIntoConstraints = false
        runStatusStackView.axis = .vertical
        runStatusStackView.alignment = .fill
        runStatusStackView.distribution = .fillEqually
        runStatusStackView.spacing = 8
        runStatusStackView.isHidden = true

        configureHomeStatusCard(
            runCoinsCardView,
            iconView: runCoinsIconView,
            valueLabel: runCoinsValueLabel,
            systemImageName: "centsign.circle.fill",
            iconTintColor: UIColor(red: 1.0, green: 0.84, blue: 0.28, alpha: 1)
        )
        configureHomeStatusCard(
            runDistanceCardView,
            iconView: runDistanceIconView,
            valueLabel: runDistanceValueLabel,
            systemImageName: "location.north.line.fill",
            iconTintColor: UIColor(red: 0.90, green: 0.92, blue: 1.0, alpha: 1)
        )
        runStatusStackView.addArrangedSubview(runCoinsCardView)
        runStatusStackView.addArrangedSubview(runDistanceCardView)

        configureHomeStatusCard(
            speedometerCardView,
            iconView: speedometerIconView,
            valueLabel: speedometerValueLabel,
            systemImageName: "gauge",
            iconTintColor: UIColor(red: 0.92, green: 0.96, blue: 1.0, alpha: 1)
        )
        speedometerCardView.isHidden = true
        speedometerValueLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 18, weight: .black)

        var nitroConfiguration = UIButton.Configuration.filled()
        nitroConfiguration.image = UIImage(systemName: "bolt.fill")
        nitroConfiguration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 22, weight: .black)
        nitroConfiguration.imagePlacement = .top
        nitroConfiguration.imagePadding = 8
        nitroConfiguration.cornerStyle = .large
        nitroConfiguration.titleAlignment = .center
        nitroConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 10, bottom: 12, trailing: 10)
        nitroButton.configuration = nitroConfiguration
        nitroButton.titleLabel?.numberOfLines = 2
        nitroButton.titleLabel?.textAlignment = .center
        nitroButton.titleLabel?.adjustsFontSizeToFitWidth = true
        nitroButton.titleLabel?.minimumScaleFactor = 0.72
        nitroButton.contentHorizontalAlignment = .center
        nitroButton.layer.shadowColor = UIColor.black.cgColor
        nitroButton.layer.shadowOpacity = 0.24
        nitroButton.layer.shadowRadius = 12
        nitroButton.layer.shadowOffset = CGSize(width: 0, height: 8)
        nitroButton.addTarget(self, action: #selector(handleNitroButtonTap), for: .touchUpInside)
        nitroButton.isHidden = true

        nitroProgressContainerView.translatesAutoresizingMaskIntoConstraints = false
        nitroProgressContainerView.isUserInteractionEnabled = false
        nitroProgressContainerView.clipsToBounds = true
        nitroProgressContainerView.backgroundColor = UIColor(white: 0.10, alpha: 0.18)
        nitroProgressContainerView.alpha = 0
        nitroButton.addSubview(nitroProgressContainerView)

        nitroProgressFillView.translatesAutoresizingMaskIntoConstraints = false
        nitroProgressFillView.backgroundColor = UIColor(white: 0.08, alpha: 0.42)
        nitroProgressContainerView.addSubview(nitroProgressFillView)

        coinGainLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 28, weight: .black)
        coinGainLabel.textColor = UIColor(red: 1.0, green: 0.84, blue: 0.28, alpha: 1)
        coinGainLabel.textAlignment = .center
        coinGainLabel.text = "+1"
        coinGainLabel.alpha = 0
        coinGainLabel.layer.shadowColor = UIColor.black.cgColor
        coinGainLabel.layer.shadowOpacity = 0.38
        coinGainLabel.layer.shadowRadius = 8
        coinGainLabel.layer.shadowOffset = CGSize(width: 0, height: 3)

        menuOverlayView.backgroundColor = UIColor(white: 0.01, alpha: 0.80)

        recordsLoadingOverlayView.backgroundColor = UIColor(white: 0, alpha: 0.62)
        recordsLoadingOverlayView.isHidden = true
        recordsLoadingOverlayView.isUserInteractionEnabled = true

        recordsLoadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        recordsLoadingIndicator.color = .white
        recordsLoadingIndicator.hidesWhenStopped = true
        recordsLoadingOverlayView.addSubview(recordsLoadingIndicator)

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

        homeStatusStackView.translatesAutoresizingMaskIntoConstraints = false
        homeStatusStackView.axis = .vertical
        homeStatusStackView.alignment = .fill
        homeStatusStackView.distribution = .fillEqually
        homeStatusStackView.spacing = 8
        homeStatusStackView.isHidden = true
        menuOverlayView.addSubview(homeStatusStackView)

        configureHomeStatusCard(
            homeCurrencyCardView,
            iconView: homeCurrencyIconView,
            valueLabel: homeCurrencyValueLabel,
            systemImageName: "centsign.circle.fill",
            iconTintColor: UIColor(red: 1.0, green: 0.84, blue: 0.28, alpha: 1)
        )
        configureHomeStatusCard(
            homeRecordCardView,
            iconView: homeRecordIconView,
            valueLabel: homeRecordValueLabel,
            systemImageName: "trophy.fill",
            iconTintColor: UIColor(red: 0.90, green: 0.92, blue: 1.0, alpha: 1)
        )
        homeStatusStackView.addArrangedSubview(homeCurrencyCardView)
        homeStatusStackView.addArrangedSubview(homeRecordCardView)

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

        garagePreviewLoadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        garagePreviewLoadingIndicator.color = .white
        garagePreviewLoadingIndicator.hidesWhenStopped = true
        garagePreviewContainerView.addSubview(garagePreviewLoadingIndicator)

        menuSubtitleLabel.font = UIFont.systemFont(ofSize: 19, weight: .semibold)
        menuSubtitleLabel.textColor = UIColor.white.withAlphaComponent(0.86)
        menuSubtitleLabel.textAlignment = .center
        menuSubtitleLabel.numberOfLines = 0

        homeCategoryStackView.translatesAutoresizingMaskIntoConstraints = false
        homeCategoryStackView.axis = .vertical
        homeCategoryStackView.alignment = .fill
        homeCategoryStackView.distribution = .fillEqually
        homeCategoryStackView.spacing = 12
        homeCategoryStackView.isHidden = true

        configureHomeCategoryButton(
            homeVehiclesCategoryButton,
            title: "VEHICLES",
            subtitle: "Choose your current car",
            systemImageName: "car.fill",
            action: #selector(handleHomeVehiclesCategoryTap)
        )
        configureHomeCategoryButton(
            homeScenesCategoryButton,
            title: "SCENES",
            subtitle: "Pick a location and start",
            systemImageName: "map.fill",
            action: #selector(handleHomeScenesCategoryTap)
        )
        [homeVehiclesCategoryButton, homeScenesCategoryButton].forEach(homeCategoryStackView.addArrangedSubview)

        shopCategoryStackView.translatesAutoresizingMaskIntoConstraints = false
        shopCategoryStackView.axis = .horizontal
        shopCategoryStackView.alignment = .fill
        shopCategoryStackView.distribution = .fillEqually
        shopCategoryStackView.spacing = 12
        shopCategoryStackView.isHidden = true

        configureShopCategoryButton(
            shopCarsCategoryButton,
            title: "CARS",
            subtitle: "Purchase new vehicles",
            systemImageName: "car.2.fill",
            accentColor: UIColor(red: 1.0, green: 0.84, blue: 0.28, alpha: 1),
            action: #selector(handleShopCarsCategoryTap)
        )
        configureShopCategoryButton(
            shopScenesCategoryButton,
            title: "SCENES",
            subtitle: "Purchase new routes",
            systemImageName: "map.fill",
            accentColor: UIColor(red: 0.32, green: 0.78, blue: 1.0, alpha: 1),
            action: #selector(handleShopScenesCategoryTap)
        )
        [shopCarsCategoryButton, shopScenesCategoryButton].forEach(shopCategoryStackView.addArrangedSubview)

        menuDetailLabel.translatesAutoresizingMaskIntoConstraints = false
        menuDetailLabel.font = UIFont.monospacedSystemFont(ofSize: 14, weight: .bold)
        menuDetailLabel.textColor = menuAccentColor
        menuDetailLabel.textAlignment = .left
        menuDetailLabel.numberOfLines = 0
        menuDetailLabel.setContentCompressionResistancePriority(.required, for: .vertical)

        menuDetailContainerView.translatesAutoresizingMaskIntoConstraints = false
        menuDetailContainerView.layer.cornerRadius = 20
        menuDetailContainerView.layer.borderWidth = 1
        menuDetailContainerView.clipsToBounds = true
        menuDetailContainerView.setContentCompressionResistancePriority(.required, for: .vertical)
        menuDetailContainerView.addSubview(menuDetailLabel)

        settingsControlsStackView.translatesAutoresizingMaskIntoConstraints = false
        settingsControlsStackView.axis = .vertical
        settingsControlsStackView.alignment = .fill
        settingsControlsStackView.distribution = .fill
        settingsControlsStackView.spacing = 12
        settingsControlsStackView.isHidden = true

        settingsControlsStackView.addArrangedSubview(
            makeSettingsToggleRow(
                title: "MENU MUSIC",
                subtitle: "Background track while you browse the menu.",
                toggleSwitch: menuMusicSwitch,
                action: #selector(handleMenuMusicSwitchChanged)
            )
        )
        settingsControlsStackView.addArrangedSubview(
            makeSettingsToggleRow(
                title: "GAME MUSIC",
                subtitle: "Race soundtrack during active runs.",
                toggleSwitch: gameMusicSwitch,
                action: #selector(handleGameMusicSwitchChanged)
            )
        )

        shopSectionControl.translatesAutoresizingMaskIntoConstraints = false
        shopSectionControl.selectedSegmentIndex = UISegmentedControl.noSegment
        shopSectionControl.selectedSegmentTintColor = .white
        shopSectionControl.backgroundColor = UIColor.white.withAlphaComponent(0.06)
        shopSectionControl.setTitleTextAttributes(
            [
                .font: UIFont.systemFont(ofSize: 13, weight: .bold),
                .foregroundColor: UIColor.black,
            ],
            for: .selected
        )
        shopSectionControl.setTitleTextAttributes(
            [
                .font: UIFont.systemFont(ofSize: 13, weight: .bold),
                .foregroundColor: UIColor.white,
            ],
            for: .normal
        )
        shopSectionControl.addTarget(self, action: #selector(handleShopSectionChanged), for: .valueChanged)
        shopSectionControl.isHidden = true

        menuFooterLabel.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        menuFooterLabel.textColor = UIColor.white.withAlphaComponent(0.72)
        menuFooterLabel.textAlignment = .center
        menuFooterLabel.numberOfLines = 0

        menuBalanceLabel.font = UIFont.systemFont(ofSize: 24, weight: .black)
        menuBalanceLabel.textColor = .white
        menuBalanceLabel.textAlignment = .center
        menuBalanceLabel.numberOfLines = 1
        menuBalanceLabel.isHidden = true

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

        garageActionRowStackView.translatesAutoresizingMaskIntoConstraints = false
        garageActionRowStackView.axis = .horizontal
        garageActionRowStackView.alignment = .fill
        garageActionRowStackView.distribution = .fill
        garageActionRowStackView.spacing = 10

        configureGarageControlButton(garagePreviousButton, title: "PREV", systemImageName: "chevron.left", filled: false, action: #selector(handleGaragePreviousButtonTap))
        configureGarageControlButton(garageSelectButton, title: "USE", systemImageName: "checkmark", filled: true, action: #selector(handleGarageSelectButtonTap))
        configureGarageAccessoryButton(garageNitroUpgradeButton, systemImageName: "wrench.and.screwdriver.fill", action: #selector(handleGarageNitroUpgradeButtonTap))
        configureGarageControlButton(garageNextButton, title: "NEXT", systemImageName: "chevron.right", filled: false, action: #selector(handleGarageNextButtonTap))
        configureGarageControlButton(garageNitroActionButton, title: "BUY NITRO", systemImageName: "bolt.fill", filled: true, action: #selector(handleGarageNitroActionButtonTap))
        [garagePreviousButton, garageNextButton].forEach(garageNavigationStackView.addArrangedSubview)
        garageControlsStackView.addArrangedSubview(garageNavigationStackView)
        garageActionRowStackView.addArrangedSubview(garageSelectButton)
        garageActionRowStackView.addArrangedSubview(garageNitroUpgradeButton)
        garageControlsStackView.addArrangedSubview(garageActionRowStackView)
        garageNitroUpgradeButton.isHidden = true
        garageNitroDimView.isHidden = true
        garageNitroPanelView.isHidden = true

        garageNitroDimView.translatesAutoresizingMaskIntoConstraints = false
        garageNitroDimView.backgroundColor = UIColor.black.withAlphaComponent(0.82)
        garageNitroDimView.isUserInteractionEnabled = true
        garageNitroDimView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(handleGarageNitroDimTap)))
        menuCardView.addSubview(garageNitroDimView)

        garageNitroPanelView.translatesAutoresizingMaskIntoConstraints = false
        garageNitroPanelView.backgroundColor = UIColor.white.withAlphaComponent(0.04)
        garageNitroPanelView.layer.cornerRadius = 20
        garageNitroPanelView.layer.borderWidth = 1
        garageNitroPanelView.layer.borderColor = UIColor.white.withAlphaComponent(0.10).cgColor
        garageNitroPanelView.layer.shadowColor = UIColor.black.cgColor
        garageNitroPanelView.layer.shadowOpacity = 0.22
        garageNitroPanelView.layer.shadowRadius = 18
        garageNitroPanelView.layer.shadowOffset = CGSize(width: 0, height: 12)
        menuCardView.addSubview(garageNitroPanelView)

        let garageNitroPanelStackView = UIStackView()
        garageNitroPanelStackView.translatesAutoresizingMaskIntoConstraints = false
        garageNitroPanelStackView.axis = .vertical
        garageNitroPanelStackView.alignment = .fill
        garageNitroPanelStackView.spacing = 10
        garageNitroPanelView.addSubview(garageNitroPanelStackView)

        garageNitroPanelTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        garageNitroPanelTitleLabel.font = UIFont.monospacedSystemFont(ofSize: 14, weight: .bold)
        garageNitroPanelTitleLabel.textColor = menuAccentColor
        garageNitroPanelTitleLabel.textAlignment = .center

        garageNitroPanelStatusLabel.translatesAutoresizingMaskIntoConstraints = false
        garageNitroPanelStatusLabel.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        garageNitroPanelStatusLabel.textColor = UIColor.white.withAlphaComponent(0.82)
        garageNitroPanelStatusLabel.textAlignment = .center
        garageNitroPanelStatusLabel.numberOfLines = 0

        garageNitroPanelStackView.addArrangedSubview(garageNitroPanelTitleLabel)
        garageNitroPanelStackView.addArrangedSubview(garageNitroPanelStatusLabel)
        garageNitroPanelStackView.addArrangedSubview(garageNitroActionButton)

        [menuEyebrowLabel, menuTitleLabel, garagePreviewContainerView, menuSubtitleLabel, homeCategoryStackView, shopCategoryStackView, shopSectionControl, menuDetailContainerView, settingsControlsStackView, menuBalanceLabel, menuFooterLabel, garageControlsStackView].forEach {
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
        menuOverlayView.bringSubviewToFront(homeStatusStackView)
        menuCardView.bringSubviewToFront(closeSectionButton)
        menuCardView.bringSubviewToFront(centerStartButton)
        menuCardView.bringSubviewToFront(garageNitroDimView)
        menuCardView.bringSubviewToFront(garageNitroPanelView)

        NSLayoutConstraint.activate([
            scoreLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 14),
            scoreLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),

            runStatusStackView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            runStatusStackView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 28),
            runStatusStackView.widthAnchor.constraint(equalToConstant: 144),
            runStatusStackView.heightAnchor.constraint(equalToConstant: 92),

            coinGainLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            coinGainLabel.topAnchor.constraint(equalTo: runStatusStackView.bottomAnchor, constant: 12),

            speedometerCardView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            speedometerCardView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -28),
            speedometerCardView.widthAnchor.constraint(equalToConstant: 168),
            speedometerCardView.heightAnchor.constraint(equalToConstant: 52),

            nitroButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -22),
            nitroButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -28),
            nitroButton.widthAnchor.constraint(equalToConstant: 92),
            nitroButton.heightAnchor.constraint(equalToConstant: 92),
            nitroProgressContainerView.leadingAnchor.constraint(equalTo: nitroButton.leadingAnchor),
            nitroProgressContainerView.trailingAnchor.constraint(equalTo: nitroButton.trailingAnchor),
            nitroProgressContainerView.topAnchor.constraint(equalTo: nitroButton.topAnchor),
            nitroProgressContainerView.bottomAnchor.constraint(equalTo: nitroButton.bottomAnchor),
            nitroProgressFillView.leadingAnchor.constraint(equalTo: nitroProgressContainerView.leadingAnchor),
            nitroProgressFillView.trailingAnchor.constraint(equalTo: nitroProgressContainerView.trailingAnchor),
            nitroProgressFillView.topAnchor.constraint(equalTo: nitroProgressContainerView.topAnchor),
            nitroProgressFillView.bottomAnchor.constraint(equalTo: nitroProgressContainerView.bottomAnchor),

            menuOverlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            menuOverlayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            menuOverlayView.topAnchor.constraint(equalTo: view.topAnchor),
            menuOverlayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            recordsLoadingOverlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            recordsLoadingOverlayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            recordsLoadingOverlayView.topAnchor.constraint(equalTo: view.topAnchor),
            recordsLoadingOverlayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            recordsLoadingIndicator.centerXAnchor.constraint(equalTo: recordsLoadingOverlayView.centerXAnchor),
            recordsLoadingIndicator.centerYAnchor.constraint(equalTo: recordsLoadingOverlayView.centerYAnchor),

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

            homeStatusStackView.centerXAnchor.constraint(equalTo: menuOverlayView.centerXAnchor),
            homeStatusStackView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 28),
            homeStatusStackView.leadingAnchor.constraint(greaterThanOrEqualTo: settingsButton.trailingAnchor, constant: 12),
            homeStatusStackView.trailingAnchor.constraint(lessThanOrEqualTo: recordsButton.leadingAnchor, constant: -12),
            homeStatusStackView.widthAnchor.constraint(equalToConstant: 144),
            homeStatusStackView.heightAnchor.constraint(equalToConstant: 92),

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

            garageNitroDimView.leadingAnchor.constraint(equalTo: menuCardView.leadingAnchor),
            garageNitroDimView.trailingAnchor.constraint(equalTo: menuCardView.trailingAnchor),
            garageNitroDimView.topAnchor.constraint(equalTo: menuCardView.topAnchor),
            garageNitroDimView.bottomAnchor.constraint(equalTo: menuCardView.bottomAnchor),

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
            garagePreviewLoadingIndicator.centerXAnchor.constraint(equalTo: garagePreviewContainerView.centerXAnchor),
            garagePreviewLoadingIndicator.centerYAnchor.constraint(equalTo: garagePreviewContainerView.centerYAnchor),
            garagePreviewContainerView.heightAnchor.constraint(equalToConstant: 220),

            menuDetailLabel.leadingAnchor.constraint(equalTo: menuDetailContainerView.leadingAnchor, constant: 18),
            menuDetailLabel.trailingAnchor.constraint(equalTo: menuDetailContainerView.trailingAnchor, constant: -18),
            menuDetailLabel.topAnchor.constraint(equalTo: menuDetailContainerView.topAnchor, constant: 16),
            menuDetailLabel.bottomAnchor.constraint(equalTo: menuDetailContainerView.bottomAnchor, constant: -16),
            menuDetailContainerView.heightAnchor.constraint(greaterThanOrEqualToConstant: 168),

            garageControlsStackView.widthAnchor.constraint(equalToConstant: 240),
            garageNavigationStackView.widthAnchor.constraint(equalTo: garageControlsStackView.widthAnchor),
            garageActionRowStackView.widthAnchor.constraint(equalTo: garageControlsStackView.widthAnchor),
            garagePreviousButton.heightAnchor.constraint(equalToConstant: 52),
            garageSelectButton.heightAnchor.constraint(equalToConstant: 52),
            garageNitroUpgradeButton.widthAnchor.constraint(equalTo: garageActionRowStackView.widthAnchor, multiplier: 0.2),
            garageNitroUpgradeButton.heightAnchor.constraint(equalToConstant: 52),
            garageNitroPanelView.centerXAnchor.constraint(equalTo: menuCardView.centerXAnchor),
            garageNitroPanelView.centerYAnchor.constraint(equalTo: menuCardView.centerYAnchor),
            garageNitroPanelView.widthAnchor.constraint(equalToConstant: 280),
            garageNitroPanelView.leadingAnchor.constraint(greaterThanOrEqualTo: menuCardView.safeAreaLayoutGuide.leadingAnchor, constant: 22),
            garageNitroPanelView.trailingAnchor.constraint(lessThanOrEqualTo: menuCardView.safeAreaLayoutGuide.trailingAnchor, constant: -22),
            garageNitroActionButton.heightAnchor.constraint(equalToConstant: 52),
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

            garageNitroPanelStackView.leadingAnchor.constraint(equalTo: garageNitroPanelView.leadingAnchor, constant: 16),
            garageNitroPanelStackView.trailingAnchor.constraint(equalTo: garageNitroPanelView.trailingAnchor, constant: -16),
            garageNitroPanelStackView.topAnchor.constraint(equalTo: garageNitroPanelView.topAnchor, constant: 16),
            garageNitroPanelStackView.bottomAnchor.constraint(equalTo: garageNitroPanelView.bottomAnchor, constant: -16),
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

    private func configureGarageAccessoryButton(_ button: UIButton, systemImageName: String, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false

        var configuration = UIButton.Configuration.filled()
        configuration.image = UIImage(systemName: systemImageName)
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 16, weight: .bold)
        configuration.cornerStyle = .large
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 0, bottom: 14, trailing: 0)
        configuration.baseBackgroundColor = UIColor.white.withAlphaComponent(0.07)
        configuration.baseForegroundColor = .white

        button.configuration = configuration
        button.layer.cornerRadius = 18
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.10
        button.layer.shadowRadius = 12
        button.layer.shadowOffset = CGSize(width: 0, height: 8)
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func configureHomeStatusCard(
        _ cardView: UIView,
        iconView: UIImageView,
        valueLabel: UILabel,
        systemImageName: String,
        iconTintColor: UIColor
    ) {
        cardView.translatesAutoresizingMaskIntoConstraints = false
        cardView.backgroundColor = menuCardColor
        cardView.layer.cornerRadius = 18
        cardView.layer.borderWidth = 1.2
        cardView.layer.borderColor = UIColor.white.withAlphaComponent(0.14).cgColor
        cardView.layer.shadowColor = menuAccentGlowColor.cgColor
        cardView.layer.shadowOpacity = 0.16
        cardView.layer.shadowRadius = 8
        cardView.layer.shadowOffset = CGSize(width: 0, height: 6)

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.image = UIImage(systemName: systemImageName)
        iconView.tintColor = iconTintColor
        iconView.contentMode = .scaleAspectFit
        cardView.addSubview(iconView)

        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        valueLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 15, weight: .black)
        valueLabel.textColor = .white
        valueLabel.textAlignment = .center
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.72
        valueLabel.numberOfLines = 1
        cardView.addSubview(valueLabel)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            iconView.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18),

            valueLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 8),
            valueLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            valueLabel.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
        ])
    }

    private func configureHomeCategoryButton(
        _ button: UIButton,
        title: String,
        subtitle: String,
        systemImageName: String,
        action: Selector
    ) {
        button.translatesAutoresizingMaskIntoConstraints = false

        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.subtitle = subtitle
        configuration.image = UIImage(systemName: systemImageName)
        configuration.imagePlacement = .leading
        configuration.imagePadding = 14
        configuration.cornerStyle = .large
        configuration.baseBackgroundColor = UIColor.white.withAlphaComponent(0.06)
        configuration.baseForegroundColor = .white
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 18, leading: 18, bottom: 18, trailing: 18)

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.systemFont(ofSize: 18, weight: .black)
        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)

        var subtitleAttributes = AttributeContainer()
        subtitleAttributes.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        subtitleAttributes.foregroundColor = UIColor.white.withAlphaComponent(0.72)
        configuration.attributedSubtitle = AttributedString(subtitle, attributes: subtitleAttributes)

        button.configuration = configuration
        button.contentHorizontalAlignment = .leading
        button.layer.cornerRadius = 22
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.14
        button.layer.shadowRadius = 14
        button.layer.shadowOffset = CGSize(width: 0, height: 10)
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func configureShopCategoryButton(
        _ button: UIButton,
        title: String,
        subtitle: String,
        systemImageName: String,
        accentColor: UIColor,
        action: Selector
    ) {
        button.translatesAutoresizingMaskIntoConstraints = false

        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.subtitle = subtitle
        configuration.image = UIImage(systemName: systemImageName)
        configuration.imagePlacement = .top
        configuration.imagePadding = 16
        configuration.cornerStyle = .large
        configuration.baseBackgroundColor = UIColor.white.withAlphaComponent(0.05)
        configuration.baseForegroundColor = .white
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 22, leading: 14, bottom: 22, trailing: 14)

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.systemFont(ofSize: 18, weight: .black)
        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)

        var subtitleAttributes = AttributeContainer()
        subtitleAttributes.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        subtitleAttributes.foregroundColor = UIColor.white.withAlphaComponent(0.72)
        configuration.attributedSubtitle = AttributedString(subtitle, attributes: subtitleAttributes)
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 34, weight: .bold)

        button.configuration = configuration
        button.layer.cornerRadius = 22
        button.layer.borderWidth = 1
        button.layer.borderColor = accentColor.withAlphaComponent(0.30).cgColor
        button.layer.shadowColor = accentColor.withAlphaComponent(0.45).cgColor
        button.layer.shadowOpacity = 0.18
        button.layer.shadowRadius = 18
        button.layer.shadowOffset = CGSize(width: 0, height: 10)
        button.tintColor = accentColor
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func makeSettingsToggleRow(
        title: String,
        subtitle: String,
        toggleSwitch: UISwitch,
        action: Selector
    ) -> UIView {
        let rowView = UIView()
        rowView.translatesAutoresizingMaskIntoConstraints = false
        rowView.backgroundColor = UIColor.white.withAlphaComponent(0.04)
        rowView.layer.cornerRadius = 20
        rowView.layer.borderWidth = 1
        rowView.layer.borderColor = UIColor.white.withAlphaComponent(0.10).cgColor

        let labelsStackView = UIStackView()
        labelsStackView.translatesAutoresizingMaskIntoConstraints = false
        labelsStackView.axis = .vertical
        labelsStackView.alignment = .fill
        labelsStackView.spacing = 4

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = UIFont.monospacedSystemFont(ofSize: 14, weight: .bold)
        titleLabel.textColor = menuAccentColor
        titleLabel.text = title

        let subtitleLabel = UILabel()
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)
        subtitleLabel.textColor = UIColor.white.withAlphaComponent(0.78)
        subtitleLabel.numberOfLines = 0
        subtitleLabel.text = subtitle

        labelsStackView.addArrangedSubview(titleLabel)
        labelsStackView.addArrangedSubview(subtitleLabel)

        toggleSwitch.translatesAutoresizingMaskIntoConstraints = false
        toggleSwitch.onTintColor = UIColor.systemGreen
        toggleSwitch.preferredStyle = .sliding
        toggleSwitch.addTarget(self, action: action, for: .valueChanged)

        rowView.addSubview(labelsStackView)
        rowView.addSubview(toggleSwitch)

        NSLayoutConstraint.activate([
            labelsStackView.leadingAnchor.constraint(equalTo: rowView.leadingAnchor, constant: 18),
            labelsStackView.topAnchor.constraint(equalTo: rowView.topAnchor, constant: 16),
            labelsStackView.bottomAnchor.constraint(equalTo: rowView.bottomAnchor, constant: -16),
            labelsStackView.trailingAnchor.constraint(equalTo: toggleSwitch.leadingAnchor, constant: -14),

            toggleSwitch.trailingAnchor.constraint(equalTo: rowView.trailingAnchor, constant: -18),
            toggleSwitch.centerYAnchor.constraint(equalTo: rowView.centerYAnchor),

            rowView.heightAnchor.constraint(greaterThanOrEqualToConstant: 84),
        ])

        return rowView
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
        if section != .garage {
            isGarageNitroPanelPresented = false
        }
        hideCoinGainPopup()
        runStatusStackView.isHidden = true
        speedometerCardView.isHidden = true
        nitroButton.isHidden = true
        if section == .garage {
            garagePreviewVehicleIndex = ownedGarageVehicleList.contains(selectedGarageVehicleIndex)
                ? selectedGarageVehicleIndex
                : (ownedGarageVehicleList.first ?? 0)
        } else if section == .shop {
            garagePreviewVehicleIndex = selectedGarageVehicleIndex
        }
        scoreLabel.isHidden = true
        centerStartButton.isHidden = section != .home
        garageControlsStackView.isHidden = !(section == .garage || section == .shop || section == .scenes)
        actionButtonStackView.isHidden = true
        setShortcutButtonsHidden(section != .home)
        menuOverlayView.isHidden = false
        applyMenuVisualStyle()
        updateStartMenuContent()
    }

    private func updateStartMenuContent() {
        cancelPendingPreviewUpdate()
        menuDetailLabel.attributedText = nil
        menuTitleLabel.isHidden = false
        if startMenuSection == .home {
            menuEyebrowLabel.isHidden = false
            garagePreviewContainerView.isHidden = true
            menuSubtitleLabel.isHidden = true
            homeCategoryStackView.isHidden = true
            shopCategoryStackView.isHidden = true
            shopSectionControl.isHidden = true
            menuDetailContainerView.isHidden = true
            homeStatusStackView.isHidden = false
            settingsControlsStackView.isHidden = true
            menuBalanceLabel.isHidden = true
            menuFooterLabel.isHidden = true
            garageControlsStackView.isHidden = true
            menuEyebrowLabel.text = "CLICK"
            menuTitleLabel.text = "START"
            menuSubtitleLabel.text = nil
            menuFooterLabel.text = nil
            updateHomeStatusContent()
            updateShortcutButtonStates()
            return
        }

        homeCategoryStackView.isHidden = true
        shopCategoryStackView.isHidden = true
        shopSectionControl.isHidden = true

        if startMenuSection == .scenes {
            updateScenesContent()
            updateShortcutButtonStates()
            return
        }

        if startMenuSection == .settings {
            updateSettingsContent()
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
        menuSubtitleLabel.isHidden = true
        menuDetailContainerView.isHidden = true
        homeStatusStackView.isHidden = true
        settingsControlsStackView.isHidden = true
        menuBalanceLabel.isHidden = true
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = true
        menuEyebrowLabel.text = "CITY RUN / READY"
        menuTitleLabel.text = "LANE RUSH"
        menuSubtitleLabel.text = "Tap the center panel to start.\nUse the side icons for menu slots."
        menuDetailLabel.text = startMenuSection.detailText
        menuFooterLabel.text = startMenuSection.footerText
        updateShortcutButtonStates()
    }

    private func updateHomeStatusContent() {
        homeCurrencyValueLabel.text = formattedCoinAmount(coinBalance)
        homeRecordValueLabel.text = formattedRecordValue(bestScore)
    }

    private func updateScenesContent() {
        let environments = ownedDriveEnvironmentList
        let currentIndex = environments.firstIndex(of: selectedDriveEnvironment) ?? 0

        menuEyebrowLabel.isHidden = false
        garagePreviewContainerView.isHidden = true
        menuSubtitleLabel.isHidden = true
        menuDetailContainerView.isHidden = true
        homeStatusStackView.isHidden = true
        shopCategoryStackView.isHidden = true
        shopSectionControl.isHidden = true
        settingsControlsStackView.isHidden = true
        menuBalanceLabel.isHidden = true
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = false
        garageNitroUpgradeButton.isHidden = true
        garageNitroDimView.isHidden = true
        garageNitroPanelView.isHidden = true

        menuEyebrowLabel.text = "SCENES"
        menuTitleLabel.text = selectedDriveEnvironment.title
        menuSubtitleLabel.text = selectedDriveEnvironment.subtitle
        menuDetailLabel.text = "\(selectedDriveEnvironment.detailText)\nCAR    \(garageVehicles[selectedGarageVehicleIndex].title)"
        menuFooterLabel.text = "Scene \(currentIndex + 1) of \(environments.count) • Tap START to launch the run."

        garagePreviousButton.isEnabled = environments.count > 1
        garageNextButton.isEnabled = environments.count > 1
        updateSceneActionButton()
    }

    private func updateSettingsContent() {
        menuEyebrowLabel.isHidden = false
        garagePreviewContainerView.isHidden = true
        menuSubtitleLabel.isHidden = false
        menuDetailContainerView.isHidden = true
        homeStatusStackView.isHidden = true
        shopCategoryStackView.isHidden = true
        shopSectionControl.isHidden = true
        settingsControlsStackView.isHidden = false
        menuBalanceLabel.isHidden = true
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = true

        menuMusicSwitch.setOn(isMenuMusicEnabled, animated: false)
        gameMusicSwitch.setOn(isGameMusicEnabled, animated: false)

        menuEyebrowLabel.text = "SETTINGS"
        menuTitleLabel.text = "AUDIO"
        menuSubtitleLabel.text = "Control background music separately for menu and gameplay."
        menuFooterLabel.text = audioSettingsStatusText()
    }

    private func updateShopContent() {
        menuEyebrowLabel.isHidden = false
        homeStatusStackView.isHidden = true
        settingsControlsStackView.isHidden = true
        garageNitroUpgradeButton.isHidden = true
        garageNitroDimView.isHidden = true
        garageNitroPanelView.isHidden = true
        shopSectionControl.isHidden = true

        if currentShopSection == .root {
            updateShopRootContent()
            return
        }

        guard !garageVehicles.isEmpty else {
            shopCategoryStackView.isHidden = true
            menuBalanceLabel.isHidden = false
            menuFooterLabel.isHidden = false
            garageControlsStackView.isHidden = false
            menuEyebrowLabel.text = "SHOP"
            menuTitleLabel.text = "UNAVAILABLE"
            menuSubtitleLabel.text = "No vehicles are configured for the shop."
            menuDetailLabel.text = "Add garage vehicle data to populate the catalog."
            menuBalanceLabel.attributedText = nil
            menuBalanceLabel.text = "NO PRICE"
            menuFooterLabel.text = nil
            garagePreviousButton.isEnabled = false
            garageSelectButton.isEnabled = false
            garageNextButton.isEnabled = false
            garagePreviewSceneView.scene = nil
            return
        }

        if currentShopSection == .scenes {
            updateSceneShopContent()
            return
        }

        shopCategoryStackView.isHidden = true
        garagePreviewContainerView.isHidden = false
        menuSubtitleLabel.isHidden = false
        menuDetailContainerView.isHidden = false
        menuBalanceLabel.isHidden = false
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = false
        let clampedPreviewIndex = max(0, min(garageVehicles.count - 1, garagePreviewVehicleIndex))
        garagePreviewVehicleIndex = clampedPreviewIndex
        let vehicle = garageVehicles[clampedPreviewIndex]
        let isOwned = isVehicleOwned(at: clampedPreviewIndex)
        let canBuy = canPurchaseVehicle(at: clampedPreviewIndex)

        menuEyebrowLabel.text = "SHOP"
        menuTitleLabel.isHidden = true
        menuTitleLabel.text = nil
        menuSubtitleLabel.isHidden = true
        menuSubtitleLabel.text = nil
        menuDetailLabel.attributedText = nil
        menuDetailLabel.text = vehicleStatsDetailText(for: clampedPreviewIndex)
        menuBalanceLabel.attributedText = shopPriceText(for: vehicle.price)
        menuFooterLabel.text = "Balance: \(formattedCoinAmount(coinBalance)) coins • Car \(clampedPreviewIndex + 1) of \(garageVehicles.count)"

        garagePreviousButton.isEnabled = garageVehicles.count > 1
        garageNextButton.isEnabled = garageVehicles.count > 1
        updateShopGaragePreview(for: clampedPreviewIndex)
        updateShopActionButton(isOwned: isOwned, canBuy: canBuy, price: vehicle.price)
    }

    private func updateShopRootContent() {
        garagePreviewContainerView.isHidden = true
        menuSubtitleLabel.isHidden = false
        shopCategoryStackView.isHidden = false
        menuDetailContainerView.isHidden = true
        menuBalanceLabel.isHidden = true
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = true

        menuEyebrowLabel.text = "SHOP"
        menuTitleLabel.isHidden = false
        menuTitleLabel.text = "STORE"
        menuSubtitleLabel.text = "Choose a category to open the shop catalog."
        menuFooterLabel.text = "Balance: \(formattedCoinAmount(coinBalance)) coins"
    }

    private func updateSceneShopContent() {
        let environments = sceneStoreItems.map(\.environment)
        let previewEnvironment = environments.contains(shopPreviewDriveEnvironment)
            ? shopPreviewDriveEnvironment
            : (sceneStoreItems.first?.environment ?? .nightHighway)
        shopPreviewDriveEnvironment = previewEnvironment

        guard let item = sceneStoreItem(for: previewEnvironment) else {
            return
        }

        let previewIndex = environments.firstIndex(of: previewEnvironment) ?? 0
        let isOwned = isDriveEnvironmentOwned(previewEnvironment)
        let canBuy = canPurchaseDriveEnvironment(previewEnvironment)
        let isSelected = previewEnvironment == selectedDriveEnvironment

        shopCategoryStackView.isHidden = true
        garagePreviewContainerView.isHidden = false
        menuSubtitleLabel.isHidden = true
        menuDetailContainerView.isHidden = true
        menuBalanceLabel.isHidden = false
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = false
        menuEyebrowLabel.text = "SHOP / SCENES"
        menuTitleLabel.isHidden = false
        menuTitleLabel.text = item.environment.title
        menuSubtitleLabel.isHidden = true
        menuSubtitleLabel.text = nil
        menuDetailLabel.attributedText = nil
        menuDetailLabel.text = nil
        menuBalanceLabel.attributedText = shopPriceText(for: item.price)
        menuFooterLabel.text = "Balance: \(formattedCoinAmount(coinBalance)) coins • Scene \(previewIndex + 1) of \(sceneStoreItems.count)"
        garagePreviousButton.isEnabled = sceneStoreItems.count > 1
        garageNextButton.isEnabled = sceneStoreItems.count > 1
        updateScenePreview(for: previewEnvironment)
        updateSceneShopActionButton(isOwned: isOwned, isSelected: isSelected, canBuy: canBuy, price: item.price)
    }

    private func showGameOverMenu(score: Int) {
        hideCoinGainPopup()
        updateBestScoreIfNeeded(with: score)
        audioManager.playCrashAndTransitionToMenuMusic(menuMusicEnabled: isMenuMusicEnabled)
        menuMode = .gameOver(score: score)
        scoreLabel.isHidden = true
        runStatusStackView.isHidden = true
        speedometerCardView.isHidden = true
        nitroButton.isHidden = true
        centerStartButton.isHidden = true
        closeSectionButton.isHidden = true
        garagePreviewContainerView.isHidden = true
        homeCategoryStackView.isHidden = true
        homeStatusStackView.isHidden = true
        shopCategoryStackView.isHidden = true
        shopSectionControl.isHidden = true
        settingsControlsStackView.isHidden = true
        garageControlsStackView.isHidden = true
        menuBalanceLabel.isHidden = true
        actionButtonStackView.isHidden = false
        menuTitleLabel.isHidden = false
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

        let savedCatalogVersion = UserDefaults.standard.integer(forKey: garageCatalogVersionDefaultsKey)
        let savedIndex = UserDefaults.standard.integer(forKey: garageSelectionDefaultsKey)
        let migratedIndex = migrateGarageIndexIfNeeded(savedIndex, savedCatalogVersion: savedCatalogVersion) ?? 0
        UserDefaults.standard.set(currentGarageCatalogVersion, forKey: garageCatalogVersionDefaultsKey)
        let resolvedIndex = max(0, min(garageVehicles.count - 1, migratedIndex))
        ensureVehicleOwnership(for: resolvedIndex)
        selectedGarageVehicleIndex = resolvedIndex
        garagePreviewVehicleIndex = resolvedIndex
        gameScene.setSelectedGarageVehicle(index: resolvedIndex)
        audioManager.updateEngineProfile(engineSoundProfile(for: resolvedIndex))
    }

    private func restoreDriveEnvironmentSelection() {
        let defaultEnvironment: GameScene.DriveEnvironment = .nightHighway
        let savedEnvironment: GameScene.DriveEnvironment?

        if let savedRawValue = UserDefaults.standard.object(forKey: driveEnvironmentDefaultsKey) as? Int {
            savedEnvironment = GameScene.DriveEnvironment(rawValue: savedRawValue)
        } else {
            savedEnvironment = nil
        }

        let environment: GameScene.DriveEnvironment
        if let savedEnvironment = savedEnvironment,
           ownedDriveEnvironments.contains(savedEnvironment) {
            environment = savedEnvironment
        } else if ownedDriveEnvironments.contains(defaultEnvironment) {
            environment = defaultEnvironment
        } else {
            environment = ownedDriveEnvironmentList.first ?? defaultEnvironment
        }

        selectedDriveEnvironment = environment
        shopPreviewDriveEnvironment = environment
        gameScene.setDriveEnvironment(environment)
    }

    private func cycleDriveEnvironment(direction: Int) {
        let environments = ownedDriveEnvironmentList
        guard !environments.isEmpty,
              let currentIndex = environments.firstIndex(of: selectedDriveEnvironment) else {
            return
        }

        let nextIndex = (currentIndex + direction + environments.count) % environments.count
        setSelectedDriveEnvironment(environments[nextIndex])
    }

    private func cycleShopPreviewDriveEnvironment(direction: Int) {
        let environments = sceneStoreItems.map(\.environment)
        guard !environments.isEmpty,
              let currentIndex = environments.firstIndex(of: shopPreviewDriveEnvironment) else {
            return
        }

        let nextIndex = (currentIndex + direction + environments.count) % environments.count
        shopPreviewDriveEnvironment = environments[nextIndex]
        updateStartMenuContent()
    }

    private func setSelectedDriveEnvironment(_ environment: GameScene.DriveEnvironment) {
        guard ownedDriveEnvironments.contains(environment) else {
            return
        }

        selectedDriveEnvironment = environment
        UserDefaults.standard.set(environment.rawValue, forKey: driveEnvironmentDefaultsKey)
        gameScene.setDriveEnvironment(environment)
        shopPreviewDriveEnvironment = environment

        if menuOverlayView.isHidden == false,
           (startMenuSection == .home || startMenuSection == .scenes),
           case .start = menuMode {
            updateStartMenuContent()
        }
    }

    private func restoreEconomyState() {
        coinBalance = max(0, UserDefaults.standard.integer(forKey: coinBalanceDefaultsKey))
        let savedEconomyVersion = UserDefaults.standard.integer(forKey: economyVersionDefaultsKey)
        if savedEconomyVersion < currentEconomyVersion, coinBalance > 0 {
            coinBalance *= 100
        }

        let savedCatalogVersion = UserDefaults.standard.integer(forKey: garageCatalogVersionDefaultsKey)
        let savedOwnedIndices = (UserDefaults.standard.array(forKey: ownedGarageVehiclesDefaultsKey) as? [Int] ?? [])
            .compactMap { migrateGarageIndexIfNeeded($0, savedCatalogVersion: savedCatalogVersion) }
            .filter { garageVehicles.indices.contains($0) }
        ownedGarageVehicleIndices = Set(savedOwnedIndices)
        ownedGarageVehicleIndices.insert(0)
        saveOwnedGarageVehicles()
        saveCoinBalance()
        UserDefaults.standard.set(currentEconomyVersion, forKey: economyVersionDefaultsKey)
        UserDefaults.standard.set(currentGarageCatalogVersion, forKey: garageCatalogVersionDefaultsKey)
    }

    private func restoreOwnedDriveEnvironments() {
        let savedRawValues = UserDefaults.standard.array(forKey: ownedDriveEnvironmentsDefaultsKey) as? [Int] ?? []
        let restoredEnvironments = savedRawValues.compactMap(GameScene.DriveEnvironment.init(rawValue:))
        ownedDriveEnvironments = Set(restoredEnvironments)
        ownedDriveEnvironments.insert(.nightHighway)
        saveOwnedDriveEnvironments()
    }

    private func saveCoinBalance() {
        UserDefaults.standard.set(coinBalance, forKey: coinBalanceDefaultsKey)
    }

    private func saveOwnedGarageVehicles() {
        UserDefaults.standard.set(Array(ownedGarageVehicleIndices).sorted(), forKey: ownedGarageVehiclesDefaultsKey)
    }

    private func saveOwnedDriveEnvironments() {
        let rawValues = ownedDriveEnvironments
            .map(\.rawValue)
            .sorted()
        UserDefaults.standard.set(rawValues, forKey: ownedDriveEnvironmentsDefaultsKey)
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
        homeCurrencyValueLabel.text = formattedCoinAmount(coinBalance)
    }

    private func isNitroPurchased(for index: Int) -> Bool {
        nitroOwnedVehicleIndices.contains(index)
    }

    private func nitroUpgradeLevel(for index: Int) -> Int {
        max(0, min(maxNitroUpgradeLevel, nitroUpgradeLevelsByVehicleIndex[index] ?? 0))
    }

    private func currentNitroDuration(for index: Int) -> Int {
        guard isNitroPurchased(for: index) else {
            return 0
        }

        return 5 + nitroUpgradeLevel(for: index) * 5
    }

    private func nextNitroUpgradeCost(for index: Int) -> Int? {
        guard isNitroPurchased(for: index) else {
            return nil
        }

        let upgradeLevel = nitroUpgradeLevel(for: index)
        guard upgradeLevel < nitroUpgradeCosts.count else {
            return nil
        }

        return nitroUpgradeCosts[upgradeLevel]
    }

    private func resetNitroRunState() {
        isNitroUsedThisRun = false
        isNitroActive = false
        nitroRemainingSeconds = 0
        updateNitroButton()
    }

    private func updateNitroButton() {
        guard var configuration = nitroButton.configuration else {
            return
        }

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.monospacedSystemFont(ofSize: 13, weight: .black)

        let selectedVehicleHasNitro = isNitroPurchased(for: selectedGarageVehicleIndex)
        let title: String
        let backgroundColor: UIColor
        let foregroundColor: UIColor
        let isInteractive: Bool

        if !selectedVehicleHasNitro {
            title = "LOCKED"
            backgroundColor = UIColor.white.withAlphaComponent(0.10)
            foregroundColor = .white
            isInteractive = false
        } else if isNitroActive {
            title = nitroRemainingSeconds > 0 ? "BOOST\n\(formattedNitroSeconds(nitroRemainingSeconds))" : "BOOST"
            backgroundColor = .clear
            foregroundColor = .white
            isInteractive = false
        } else if isNitroUsedThisRun {
            title = "USED"
            backgroundColor = UIColor.white.withAlphaComponent(0.10)
            foregroundColor = .white
            isInteractive = false
        } else {
            title = "NITRO\n\(formattedNitroSeconds(currentNitroDuration(for: selectedGarageVehicleIndex)))"
            backgroundColor = UIColor(red: 1.0, green: 0.62, blue: 0.16, alpha: 1)
            foregroundColor = UIColor(white: 0.08, alpha: 1)
            isInteractive = true
        }

        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)
        configuration.baseBackgroundColor = backgroundColor
        configuration.baseForegroundColor = foregroundColor
        UIView.performWithoutAnimation {
            self.nitroButton.configuration = configuration
            self.refreshNitroProgressLayering()
            self.nitroButton.layoutIfNeeded()
        }
        nitroButton.isEnabled = true
        nitroButton.isUserInteractionEnabled = isInteractive
        nitroButton.alpha = 1
        nitroButton.layer.borderWidth = isInteractive ? 0 : 1
        nitroButton.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor

        if isNitroActive {
            nitroProgressContainerView.alpha = 1
        } else {
            resetNitroProgress(animated: true)
        }
    }

    private func refreshNitroProgressLayering() {
        nitroButton.bringSubviewToFront(nitroProgressContainerView)
        if let imageView = nitroButton.imageView {
            nitroButton.bringSubviewToFront(imageView)
        }
        if let titleLabel = nitroButton.titleLabel {
            nitroButton.bringSubviewToFront(titleLabel)
        }
    }

    private func formattedNitroSeconds(_ value: Int) -> String {
        String(format: "%02dS", max(0, value))
    }

    private func startNitroProgressAnimation(duration: TimeInterval) {
        nitroProgressContainerView.layer.removeAllAnimations()
        nitroProgressFillView.layer.removeAllAnimations()

        let measuredHeight = max(nitroProgressContainerView.bounds.height, nitroButton.bounds.height)
        let travelDistance = measuredHeight > 0 ? measuredHeight : 92
        nitroProgressFillView.transform = .identity
        nitroProgressContainerView.alpha = 1
        refreshNitroProgressLayering()

        UIView.animate(
            withDuration: max(0.1, duration),
            delay: 0,
            options: [.beginFromCurrentState, .curveLinear, .allowUserInteraction],
            animations: {
                self.nitroProgressFillView.transform = CGAffineTransform(translationX: 0, y: travelDistance)
            }
        )
    }

    private func resetNitroProgress(animated: Bool) {
        let currentTransform = nitroProgressFillView.layer.presentation()?.affineTransform() ?? nitroProgressFillView.transform
        nitroProgressContainerView.layer.removeAllAnimations()
        nitroProgressFillView.layer.removeAllAnimations()
        nitroProgressFillView.transform = currentTransform

        let updates = {
            self.nitroProgressContainerView.alpha = 0
        }

        guard animated else {
            updates()
            nitroProgressFillView.transform = .identity
            return
        }

        UIView.animate(
            withDuration: 0.16,
            delay: 0,
            options: [.beginFromCurrentState, .curveEaseOut],
            animations: updates,
            completion: { _ in
                self.nitroProgressFillView.transform = .identity
            }
        )
    }

    private func updateGarageNitroManageButton(isPresented: Bool) {
        guard var configuration = garageNitroUpgradeButton.configuration else {
            return
        }

        configuration.baseBackgroundColor = isPresented ? UIColor.white.withAlphaComponent(0.14) : UIColor.white.withAlphaComponent(0.07)
        configuration.baseForegroundColor = .white
        garageNitroUpgradeButton.configuration = configuration
        garageNitroUpgradeButton.layer.borderColor = UIColor.white.withAlphaComponent(isPresented ? 0.28 : 0.18).cgColor
    }

    private func updateGarageNitroPanel(for index: Int) {
        guard garageVehicles.indices.contains(index) else {
            garageNitroDimView.isHidden = true
            garageNitroPanelView.isHidden = true
            return
        }

        garageNitroDimView.isHidden = !isGarageNitroPanelPresented
        garageNitroPanelView.isHidden = !isGarageNitroPanelPresented
        guard isGarageNitroPanelPresented,
              var configuration = garageNitroActionButton.configuration else {
            return
        }

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.systemFont(ofSize: 14, weight: .bold)

        let hasNitro = isNitroPurchased(for: index)
        let nextUpgradeCost = nextNitroUpgradeCost(for: index)
        let isMaxed = hasNitro && nextUpgradeCost == nil
        let purchaseEnabled = !hasNitro && coinBalance >= nitroPurchaseCost
        let canUpgrade = hasNitro && (nextUpgradeCost != nil) && coinBalance >= (nextUpgradeCost ?? 0)

        let title: String
        let imageName: String
        let backgroundColor: UIColor
        let foregroundColor: UIColor
        let statusText: NSAttributedString

        if !hasNitro {
            title = purchaseEnabled ? "BUY NITRO" : "NITRO LOCKED"
            imageName = purchaseEnabled ? "bolt.fill" : "lock.fill"
            backgroundColor = purchaseEnabled ? .white : UIColor.white.withAlphaComponent(0.07)
            foregroundColor = purchaseEnabled ? UIColor(white: 0.05, alpha: 1) : .white
            let attributedText = NSMutableAttributedString(
                string: "Install nitro on this car for ",
                attributes: garageNitroStatusTextAttributes()
            )
            attributedText.append(garageNitroCoinAmountText(for: nitroPurchaseCost))
            attributedText.append(NSAttributedString(string: ".\nBase duration: 5 seconds.", attributes: garageNitroStatusTextAttributes()))
            statusText = attributedText
        } else if isMaxed {
            title = "NITRO MAX"
            imageName = "bolt.badge.checkmark.fill"
            backgroundColor = UIColor.systemGreen
            foregroundColor = .white
            statusText = NSAttributedString(
                string: "Current duration: \(currentNitroDuration(for: index)) seconds.\nLevel \(nitroUpgradeLevel(for: index))/\(maxNitroUpgradeLevel).",
                attributes: garageNitroStatusTextAttributes()
            )
        } else if canUpgrade {
            title = "UPGRADE NITRO"
            imageName = "bolt.fill"
            backgroundColor = .white
            foregroundColor = UIColor(white: 0.05, alpha: 1)
            let attributedText = NSMutableAttributedString(
                string: "Current duration: \(currentNitroDuration(for: index)) seconds.\nNext upgrade: ",
                attributes: garageNitroStatusTextAttributes()
            )
            attributedText.append(garageNitroCoinAmountText(for: nextUpgradeCost ?? 0))
            attributedText.append(NSAttributedString(string: ".", attributes: garageNitroStatusTextAttributes()))
            statusText = attributedText
        } else {
            title = "NITRO LOCKED"
            imageName = "lock.fill"
            backgroundColor = UIColor.white.withAlphaComponent(0.07)
            foregroundColor = .white
            if hasNitro {
                let attributedText = NSMutableAttributedString(
                    string: "Current duration: \(currentNitroDuration(for: index)) seconds.\nNeed ",
                    attributes: garageNitroStatusTextAttributes()
                )
                attributedText.append(garageNitroCoinAmountText(for: nextUpgradeCost ?? 0))
                attributedText.append(NSAttributedString(string: " for the next upgrade.", attributes: garageNitroStatusTextAttributes()))
                statusText = attributedText
            } else {
                let attributedText = NSMutableAttributedString(
                    string: "Install nitro on this car for ",
                    attributes: garageNitroStatusTextAttributes()
                )
                attributedText.append(garageNitroCoinAmountText(for: nitroPurchaseCost))
                attributedText.append(NSAttributedString(string: ".\nBase duration: 5 seconds.", attributes: garageNitroStatusTextAttributes()))
                statusText = attributedText
            }
        }

        garageNitroPanelTitleLabel.text = "NITRO SERVICE"
        garageNitroPanelStatusLabel.attributedText = statusText
        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)
        configuration.image = UIImage(systemName: imageName)
        configuration.baseBackgroundColor = backgroundColor
        configuration.baseForegroundColor = foregroundColor
        garageNitroActionButton.configuration = configuration
        garageNitroActionButton.isEnabled = true
        garageNitroActionButton.isUserInteractionEnabled = purchaseEnabled || canUpgrade
        garageNitroActionButton.alpha = 1
        garageNitroActionButton.layer.borderWidth = (isMaxed || purchaseEnabled || canUpgrade) ? 0 : 1
        garageNitroActionButton.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
    }

    private func garageNitroStatusTextAttributes() -> [NSAttributedString.Key: Any] {
        [
            .font: garageNitroPanelStatusLabel.font ?? UIFont.systemFont(ofSize: 14, weight: .semibold),
            .foregroundColor: garageNitroPanelStatusLabel.textColor ?? UIColor.white.withAlphaComponent(0.82),
        ]
    }

    private func garageNitroCoinAmountText(for amount: Int) -> NSAttributedString {
        let font = garageNitroPanelStatusLabel.font ?? UIFont.systemFont(ofSize: 14, weight: .semibold)
        let textColor = garageNitroPanelStatusLabel.textColor ?? UIColor.white.withAlphaComponent(0.82)

        guard let iconImage = UIImage(systemName: "centsign.circle.fill") else {
            return NSAttributedString(
                string: formattedCoinAmount(amount),
                attributes: garageNitroStatusTextAttributes()
            )
        }

        let attachment = NSTextAttachment()
        attachment.image = iconImage.withTintColor(UIColor(red: 1.0, green: 0.84, blue: 0.28, alpha: 1))
        let iconSize = font.pointSize * 0.95
        attachment.bounds = CGRect(x: 0, y: (font.capHeight - iconSize) / 2, width: iconSize, height: iconSize)

        let attributedText = NSMutableAttributedString(attachment: attachment)
        attributedText.append(NSAttributedString(string: " "))
        attributedText.append(
            NSAttributedString(
                string: formattedCoinAmount(amount),
                attributes: [
                    .font: font,
                    .foregroundColor: textColor,
                ]
            )
        )
        return attributedText
    }

    private func updateRunStatusContent() {
        runCoinsValueLabel.text = formattedCoinAmount(currentRunCoins)
        runDistanceValueLabel.text = formattedDistanceAmount(currentRunDistance)
    }

    private func updateSpeedometerContent() {
        speedometerValueLabel.text = formattedSpeedAmount(currentRunSpeed)
    }

    private func vehicleStatsDetailText(for index: Int) -> String {
        guard garageVehicles.indices.contains(index) else {
            return ""
        }

        let vehicle = garageVehicles[index]
        let stats = VehicleCatalog.stats(for: index)
        let statLines = [
            vehicleStatLine(title: "SPEED", value: stats.speed),
            vehicleStatLine(title: "ACCEL", value: stats.acceleration),
            vehicleStatLine(title: "HANDLING", value: stats.handling),
            vehicleStatLine(title: "STABILITY", value: stats.stability)
        ].joined(separator: "\n")

        return """
        \(vehicle.detailText)

        STATS
        \(statLines)
        """
    }

    private func vehicleStatLine(title: String, value: Int) -> String {
        let clampedValue = max(0, min(10, value))
        let paddedTitle = title.padding(toLength: 10, withPad: " ", startingAt: 0)
        let statBar = String(repeating: "#", count: clampedValue) + String(repeating: ".", count: 10 - clampedValue)
        return "\(paddedTitle) [\(statBar)] \(clampedValue)/10"
    }

    private func resetRunStatusContent() {
        currentRunCoins = 0
        currentRunDistance = 0
        currentRunSpeed = 0
        updateRunStatusContent()
        updateSpeedometerContent()
    }

    private func isVehicleOwned(at index: Int) -> Bool {
        ownedGarageVehicleIndices.contains(index)
    }

    private func isDriveEnvironmentOwned(_ environment: GameScene.DriveEnvironment) -> Bool {
        ownedDriveEnvironments.contains(environment)
    }

    private func canPurchaseVehicle(at index: Int) -> Bool {
        guard garageVehicles.indices.contains(index) else {
            return false
        }

        return !isVehicleOwned(at: index) && coinBalance >= garageVehicles[index].price
    }

    private func sceneStoreItem(for environment: GameScene.DriveEnvironment) -> SceneStoreItem? {
        sceneStoreItems.first { $0.environment == environment }
    }

    private func canPurchaseDriveEnvironment(_ environment: GameScene.DriveEnvironment) -> Bool {
        guard let item = sceneStoreItem(for: environment) else {
            return false
        }

        return !isDriveEnvironmentOwned(environment) && coinBalance >= item.price
    }

    private var ownedGarageVehicleList: [Int] {
        ownedGarageVehicleIndices
            .filter { garageVehicles.indices.contains($0) }
            .sorted()
    }

    private var ownedDriveEnvironmentList: [GameScene.DriveEnvironment] {
        ownedDriveEnvironments.sorted { $0.rawValue < $1.rawValue }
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

    @discardableResult
    private func purchaseDriveEnvironment(_ environment: GameScene.DriveEnvironment) -> Bool {
        guard let item = sceneStoreItem(for: environment),
              !isDriveEnvironmentOwned(environment),
              coinBalance >= item.price else {
            return false
        }

        coinBalance -= item.price
        ownedDriveEnvironments.insert(environment)
        saveCoinBalance()
        saveOwnedDriveEnvironments()
        return true
    }

    private func updateGarageContent() {
        menuEyebrowLabel.isHidden = false
        garagePreviewContainerView.isHidden = false
        menuSubtitleLabel.isHidden = false
        menuDetailContainerView.isHidden = false
        homeStatusStackView.isHidden = true
        shopCategoryStackView.isHidden = true
        shopSectionControl.isHidden = true
        settingsControlsStackView.isHidden = true
        menuBalanceLabel.isHidden = true
        menuFooterLabel.isHidden = false
        garageControlsStackView.isHidden = false
        garageNitroUpgradeButton.isHidden = false
        let ownedVehicleIndices = ownedGarageVehicleList

        guard !ownedVehicleIndices.isEmpty else {
            menuEyebrowLabel.text = "GARAGE"
            menuTitleLabel.text = "UNAVAILABLE"
            menuSubtitleLabel.text = "You have not bought any cars yet."
            menuDetailLabel.text = "Buy a car in Shop to add it to your garage."
            menuFooterLabel.text = "Garage is currently empty."
            garageNitroUpgradeButton.isHidden = true
            garageNitroDimView.isHidden = true
            garageNitroPanelView.isHidden = true
            garagePreviousButton.isEnabled = false
            garageSelectButton.isEnabled = false
            garageNextButton.isEnabled = false
            garagePreviewSceneView.scene = nil
            return
        }

        let previewIndex = ownedVehicleIndices.contains(garagePreviewVehicleIndex)
            ? garagePreviewVehicleIndex
            : (ownedVehicleIndices.contains(selectedGarageVehicleIndex) ? selectedGarageVehicleIndex : ownedVehicleIndices[0])
        garagePreviewVehicleIndex = previewIndex
        let ownedPosition = ownedVehicleIndices.firstIndex(of: previewIndex) ?? 0
        let isSelected = previewIndex == selectedGarageVehicleIndex

        menuEyebrowLabel.text = "GARAGE"
        menuTitleLabel.isHidden = true
        menuTitleLabel.text = nil
        menuSubtitleLabel.isHidden = true
        menuSubtitleLabel.text = nil
        menuDetailLabel.attributedText = nil
        menuDetailLabel.text = vehicleStatsDetailText(for: previewIndex)
        let nitroPurchased = isNitroPurchased(for: previewIndex)
        let nitroLevel = nitroUpgradeLevel(for: previewIndex)
        if !nitroPurchased {
            menuFooterLabel.text = "Car \(ownedPosition + 1) of \(ownedVehicleIndices.count) • Nitro locked"
        } else if let nextCost = nextNitroUpgradeCost(for: previewIndex) {
            menuFooterLabel.text = "Car \(ownedPosition + 1) of \(ownedVehicleIndices.count) • Nitro \(currentNitroDuration(for: previewIndex))s • Lv \(nitroLevel)/\(maxNitroUpgradeLevel) • Next \(formattedCoinAmount(nextCost))"
        } else {
            menuFooterLabel.text = "Car \(ownedPosition + 1) of \(ownedVehicleIndices.count) • Nitro \(currentNitroDuration(for: previewIndex))s • MAX"
        }

        garagePreviousButton.isEnabled = ownedVehicleIndices.count > 1
        garageNextButton.isEnabled = ownedVehicleIndices.count > 1
        updateGaragePreview()
        updateGarageSelectButton(isOwned: true, isSelected: isSelected)
        updateGarageNitroManageButton(isPresented: isGarageNitroPanelPresented)
        updateGarageNitroPanel(for: previewIndex)
    }

    private func updateGaragePreview() {
        guard !garageVehicles.isEmpty else {
            garagePreviewSceneView.scene = nil
            return
        }

        garagePreviewLoadingIndicator.stopAnimating()
        garagePreviewSceneView.scene = gameScene.makeGaragePreviewScene(index: garagePreviewVehicleIndex)
        garagePreviewSceneView.pointOfView = garagePreviewSceneView.scene?.rootNode.childNodes.first(where: { $0.camera != nil })
    }

    private func updateShopGaragePreview(for index: Int) {
        guard garageVehicles.indices.contains(index) else {
            garagePreviewSceneView.scene = nil
            garagePreviewSceneView.pointOfView = nil
            return
        }

        showPreviewLoading()
        garagePreviewLoadGeneration += 1
        let loadGeneration = garagePreviewLoadGeneration
        let workItem = DispatchWorkItem { [weak self] in
            guard let self,
                  self.garagePreviewLoadGeneration == loadGeneration,
                  self.startMenuSection == .shop,
                  self.currentShopSection == .cars,
                  self.garagePreviewVehicleIndex == index else {
                return
            }

            let previewScene = self.gameScene.makeGaragePreviewScene(index: index)
            guard self.garagePreviewLoadGeneration == loadGeneration,
                  self.startMenuSection == .shop,
                  self.currentShopSection == .cars,
                  self.garagePreviewVehicleIndex == index else {
                return
            }

            self.garagePreviewSceneView.scene = previewScene
            self.garagePreviewSceneView.pointOfView = previewScene.rootNode.childNodes.first(where: { $0.camera != nil })
            self.garagePreviewLoadingIndicator.stopAnimating()
            self.garagePreviewLoadWorkItem = nil
        }

        garagePreviewLoadWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: workItem)
    }

    private func updateScenePreview(for environment: GameScene.DriveEnvironment) {
        if let cachedScene = scenePreviewScenes[environment] {
            garagePreviewLoadingIndicator.stopAnimating()
            garagePreviewSceneView.scene = cachedScene
            garagePreviewSceneView.pointOfView = cachedScene.rootNode.childNodes.first(where: { $0.camera != nil })
            return
        }

        showPreviewLoading()
        garagePreviewLoadGeneration += 1
        let loadGeneration = garagePreviewLoadGeneration
        let workItem = DispatchWorkItem { [weak self] in
            guard let self,
                  self.garagePreviewLoadGeneration == loadGeneration,
                  self.startMenuSection == .shop,
                  self.currentShopSection == .scenes,
                  self.shopPreviewDriveEnvironment == environment else {
                return
            }

            let previewScene = self.gameScene.makeDriveEnvironmentPreviewScene(environment: environment)
            guard self.garagePreviewLoadGeneration == loadGeneration,
                  self.startMenuSection == .shop,
                  self.currentShopSection == .scenes,
                  self.shopPreviewDriveEnvironment == environment else {
                return
            }

            self.scenePreviewScenes[environment] = previewScene
            self.garagePreviewSceneView.scene = previewScene
            self.garagePreviewSceneView.pointOfView = previewScene.rootNode.childNodes.first(where: { $0.camera != nil })
            self.garagePreviewLoadingIndicator.stopAnimating()
            self.garagePreviewLoadWorkItem = nil
        }

        garagePreviewLoadWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: workItem)
    }

    private func showPreviewLoading() {
        garagePreviewLoadWorkItem?.cancel()
        garagePreviewLoadWorkItem = nil
        garagePreviewSceneView.scene = nil
        garagePreviewSceneView.pointOfView = nil
        garagePreviewLoadingIndicator.startAnimating()
        garagePreviewContainerView.bringSubviewToFront(garagePreviewLoadingIndicator)
    }

    private func cancelPendingPreviewUpdate() {
        garagePreviewLoadWorkItem?.cancel()
        garagePreviewLoadWorkItem = nil
        garagePreviewLoadGeneration += 1
        garagePreviewLoadingIndicator.stopAnimating()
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

    private func updateSceneActionButton() {
        guard var configuration = garageSelectButton.configuration else {
            return
        }

        var titleAttributes = AttributeContainer()
        titleAttributes.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        configuration.attributedTitle = AttributedString("START", attributes: titleAttributes)
        configuration.image = UIImage(systemName: "play.fill")
        configuration.baseBackgroundColor = .white
        configuration.baseForegroundColor = UIColor(white: 0.05, alpha: 1)
        garageSelectButton.configuration = configuration
        garageSelectButton.isEnabled = true
        garageSelectButton.alpha = 1
        garageSelectButton.layer.borderWidth = 0
        garageSelectButton.layer.borderColor = UIColor.clear.cgColor
    }

    private func updateSceneShopActionButton(
        isOwned: Bool,
        isSelected: Bool,
        canBuy: Bool,
        price: Int
    ) {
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

        if isSelected {
            title = "SELECTED"
            imageName = "checkmark.circle.fill"
            backgroundColor = UIColor.systemGreen
            foregroundColor = .white
            isEnabled = true
        } else if isOwned {
            title = "USE"
            imageName = "checkmark"
            backgroundColor = .white
            foregroundColor = UIColor(white: 0.05, alpha: 1)
            isEnabled = true
        } else if canBuy {
            title = "BUY"
            imageName = "cart.fill.badge.plus"
            backgroundColor = .white
            foregroundColor = UIColor(white: 0.05, alpha: 1)
            isEnabled = true
        } else {
            title = price == 0 ? "FREE" : "LOCKED"
            imageName = price == 0 ? "gift.fill" : "lock.fill"
            backgroundColor = UIColor.white.withAlphaComponent(0.07)
            foregroundColor = .white
            isEnabled = price == 0
        }

        configuration.attributedTitle = AttributedString(title, attributes: titleAttributes)
        configuration.image = UIImage(systemName: imageName)
        configuration.baseBackgroundColor = backgroundColor
        configuration.baseForegroundColor = foregroundColor
        garageSelectButton.configuration = configuration
        garageSelectButton.isEnabled = isEnabled
        garageSelectButton.alpha = isEnabled ? 1 : 0.65
        garageSelectButton.layer.borderWidth = isEnabled ? 0 : 1
        garageSelectButton.layer.borderColor = isEnabled ? UIColor.clear.cgColor : UIColor.white.withAlphaComponent(0.18).cgColor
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
            title = "BUY"
            imageName = "cart.fill.badge.plus"
            backgroundColor = .white
            foregroundColor = UIColor(white: 0.05, alpha: 1)
            isEnabled = true
        } else {
            title = "LOCKED"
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
        garageSelectButton.isEnabled = isOwned || isEnabled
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
            let isVehicleSection = startMenuSection == .garage || startMenuSection == .shop || startMenuSection == .scenes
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
            menuBalanceLabel.font = UIFont.systemFont(ofSize: 24, weight: .black)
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
            menuBalanceLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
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
        menuBalanceLabel.textColor = .white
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

    private func formattedCoinAmount(_ amount: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = " "
        return formatter.string(from: NSNumber(value: amount)) ?? "\(amount)"
    }

    private func formattedRecordValue(_ value: Int) -> String {
        formattedCoinAmount(value)
    }

    private func formattedDistanceAmount(_ amount: Int) -> String {
        "\(formattedCoinAmount(amount)) M"
    }

    private func formattedSpeedAmount(_ amount: Int) -> String {
        "\(formattedCoinAmount(amount)) KM/H"
    }

    private func priceText(for price: Int) -> String {
        price == 0 ? "FREE" : "\(formattedCoinAmount(price)) COINS"
    }

    private func shopPriceText(for price: Int) -> NSAttributedString {
        let priceFont = menuBalanceLabel.font ?? UIFont.systemFont(ofSize: 24, weight: .black)
        let textColor = menuBalanceLabel.textColor ?? .white

        guard price > 0, let iconImage = UIImage(systemName: "centsign.circle.fill") else {
            return NSAttributedString(
                string: priceText(for: price),
                attributes: [
                    .font: priceFont,
                    .foregroundColor: textColor,
                ]
            )
        }

        let attachment = NSTextAttachment()
        attachment.image = iconImage.withTintColor(UIColor(red: 1.0, green: 0.84, blue: 0.28, alpha: 1))
        let iconSize = priceFont.pointSize * 0.95
        attachment.bounds = CGRect(x: 0, y: (priceFont.capHeight - iconSize) / 2, width: iconSize, height: iconSize)

        let attributedText = NSMutableAttributedString(attachment: attachment)
        attributedText.append(NSAttributedString(string: " "))
        attributedText.append(
            NSAttributedString(
                string: formattedCoinAmount(price),
                attributes: [
                    .font: priceFont,
                    .foregroundColor: textColor,
                ]
            )
        )
        return attributedText
    }

    private func bindSceneCallbacks() {
        gameScene.onDistanceChange = { [weak self] distance in
            self?.currentRunDistance = distance
            self?.updateRunStatusContent()
        }

        gameScene.onSpeedChange = { [weak self] speed in
            self?.currentRunSpeed = speed
            self?.updateSpeedometerContent()
        }

        gameScene.onNitroStateChange = { [weak self] isActive, remainingSeconds in
            self?.isNitroActive = isActive
            self?.nitroRemainingSeconds = remainingSeconds
            self?.updateNitroButton()
        }

        gameScene.onVehicleOvertake = { [weak self] in
            self?.handleVehicleOvertake()
        }

        gameScene.onGameOver = { [weak self] score in
            self?.showGameOverMenu(score: score)
        }

        gameScene.onRestart = { [weak self] in
            guard let self else {
                return
            }

            self.resetRunStatusContent()
            self.resetNitroRunState()
            self.hideCoinGainPopup()

            switch self.menuMode {
            case .start:
                self.showStartMenu(section: self.startMenuSection)
            case .gameOver:
                self.runStatusStackView.isHidden = false
                self.speedometerCardView.isHidden = false
                self.nitroButton.isHidden = false
                self.menuOverlayView.isHidden = true
            }
        }
    }

    private func configureGestures() {
        let leftSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleLeftSwipe))
        leftSwipe.direction = .left

        let rightSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleRightSwipe))
        rightSwipe.direction = .right

        let menuLeftSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleLeftSwipe))
        menuLeftSwipe.direction = .left

        let menuRightSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleRightSwipe))
        menuRightSwipe.direction = .right

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))

        [leftSwipe, rightSwipe, tapGesture].forEach(sceneView.addGestureRecognizer)
        [menuLeftSwipe, menuRightSwipe].forEach(menuOverlayView.addGestureRecognizer)
    }

    @objc
    private func handleLeftSwipe() {
        if !menuOverlayView.isHidden {
            guard case .start = menuMode, startMenuSection == .scenes else {
                return
            }

            cycleDriveEnvironment(direction: 1)
            return
        }

        gameScene.movePlayerLane(direction: -1)
    }

    @objc
    private func handleRightSwipe() {
        if !menuOverlayView.isHidden {
            guard case .start = menuMode, startMenuSection == .scenes else {
                return
            }

            cycleDriveEnvironment(direction: -1)
            return
        }

        gameScene.movePlayerLane(direction: 1)
    }

    @objc
    private func handleCenterStartTap() {
        guard case .start = menuMode else {
            return
        }

        startRaceFromMenu()
    }

    private func startRaceFromMenu() {
        hideCoinGainPopup()
        resetNitroRunState()
        audioManager.enterRace(
            engineProfile: currentEngineSoundProfile,
            gameMusicEnabled: isGameMusicEnabled
        )
        menuOverlayView.isHidden = true
        runStatusStackView.isHidden = false
        speedometerCardView.isHidden = false
        nitroButton.isHidden = false
        startMenuSection = .home
        gameScene.startGame()
    }

    @objc
    private func handleRestartButtonTap() {
        guard case .gameOver = menuMode else {
            return
        }

        resetNitroRunState()
        audioManager.enterRace(
            engineProfile: currentEngineSoundProfile,
            gameMusicEnabled: isGameMusicEnabled
        )
        menuOverlayView.isHidden = true
        runStatusStackView.isHidden = false
        speedometerCardView.isHidden = false
        nitroButton.isHidden = false
        gameScene.restart()
    }

    @objc
    private func handleReturnToMenuTap() {
        startMenuSection = .home
        hideCoinGainPopup()
        resetNitroRunState()
        audioManager.enterMenu(menuMusicEnabled: isMenuMusicEnabled)
        showStartMenu(section: .home)
        gameScene.returnToMenu()
    }

    private func handleVehicleOvertake() {
        currentRunCoins += 1
        updateRunStatusContent()
        grantCoins(1)
        showCoinGainPopup()
    }

    @objc
    private func handleNitroButtonTap() {
        guard isNitroPurchased(for: selectedGarageVehicleIndex),
              !isNitroUsedThisRun else {
            return
        }

        let nitroDuration = TimeInterval(currentNitroDuration(for: selectedGarageVehicleIndex))
        guard gameScene.activateNitro(duration: nitroDuration) else {
            return
        }

        isNitroUsedThisRun = true
        isNitroActive = true
        nitroRemainingSeconds = Int(nitroDuration)
        startNitroProgressAnimation(duration: nitroDuration)
        updateNitroButton()
    }

    private func showCoinGainPopup() {
        coinGainLabel.layer.removeAllAnimations()
        coinGainLabel.alpha = 0
        coinGainLabel.transform = CGAffineTransform(translationX: 0, y: 12)

        UIView.animate(
            withDuration: 0.14,
            delay: 0,
            options: [.beginFromCurrentState, .curveEaseOut]
        ) {
            self.coinGainLabel.alpha = 1
            self.coinGainLabel.transform = .identity
        } completion: { finished in
            guard finished else {
                return
            }

            UIView.animate(
                withDuration: 0.32,
                delay: 0.26,
                options: [.beginFromCurrentState, .curveEaseIn]
            ) {
                self.coinGainLabel.alpha = 0
                self.coinGainLabel.transform = CGAffineTransform(translationX: 0, y: -16)
            } completion: { finished in
                guard finished else {
                    return
                }

                self.coinGainLabel.transform = .identity
            }
        }
    }

    private func hideCoinGainPopup() {
        coinGainLabel.layer.removeAllAnimations()
        coinGainLabel.alpha = 0
        coinGainLabel.transform = .identity
    }

    @objc
    private func handleCloseSectionButtonTap() {
        if startMenuSection == .shop, currentShopSection != .root {
            currentShopSection = .root
            updateStartMenuContent()
            return
        }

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
    private func handleMenuMusicSwitchChanged() {
        isMenuMusicEnabled = menuMusicSwitch.isOn
        saveAudioSettings()
        audioManager.updateMenuMusicEnabled(
            isMenuMusicEnabled,
            isCurrentlyInMenu: isInMenuAudioContext
        )
        if startMenuSection == .settings {
            updateSettingsContent()
        }
    }

    @objc
    private func handleGameMusicSwitchChanged() {
        isGameMusicEnabled = gameMusicSwitch.isOn
        saveAudioSettings()
        audioManager.updateGameMusicEnabled(
            isGameMusicEnabled,
            isCurrentlyInRace: isInRaceAudioContext
        )
        if startMenuSection == .settings {
            updateSettingsContent()
        }
    }

    @objc
    private func handleShopSectionChanged() {
        currentShopSection = shopSectionControl.selectedSegmentIndex == 1 ? .scenes : .cars
        updateStartMenuContent()
    }

    @objc
    private func handleRecordsButtonTap() {
        guard !isOpeningRecords else {
            return
        }

        showRecordsLoadingOverlay()
        authenticateGameCenterPlayerIfNeeded { [weak self] isAuthenticated in
            guard let self else {
                return
            }

            guard isAuthenticated else {
                self.hideRecordsLoadingOverlay()
                return
            }

            self.presentGameCenterLeaderboards()
        }
    }

    private func showRecordsLoadingOverlay() {
        isOpeningRecords = true
        recordsLoadingOverlayView.isHidden = false
        recordsLoadingIndicator.startAnimating()
        view.bringSubviewToFront(recordsLoadingOverlayView)
    }

    private func hideRecordsLoadingOverlay() {
        isOpeningRecords = false
        recordsLoadingIndicator.stopAnimating()
        recordsLoadingOverlayView.isHidden = true
    }

    @objc
    private func handleGarageButtonTap() {
        showStartMenu(section: startMenuSection == .garage ? .home : .garage)
    }

    @objc
    private func handleHomeVehiclesCategoryTap() {
        showStartMenu(section: .garage)
    }

    @objc
    private func handleHomeScenesCategoryTap() {
        showStartMenu(section: .scenes)
    }

    @objc
    private func handleShopCarsCategoryTap() {
        currentShopSection = .cars
        updateStartMenuContent()
    }

    @objc
    private func handleShopScenesCategoryTap() {
        currentShopSection = .scenes
        updateStartMenuContent()
    }

    private func authenticateGameCenterPlayerIfNeeded(completion: @escaping (Bool) -> Void) {
        let localPlayer = GKLocalPlayer.local
        guard !localPlayer.isAuthenticated else {
            completion(true)
            return
        }

        pendingGameCenterAuthenticationCompletion = completion
        localPlayer.authenticateHandler = { [weak self] viewController, error in
            DispatchQueue.main.async {
                if let viewController {
                    guard let self, self.presentedViewController == nil else {
                        return
                    }

                    self.present(viewController, animated: true)
                    return
                }

                if let error {
                    print("Game Center authentication failed: \(error.localizedDescription)")
                }

                let didAuthenticate = localPlayer.isAuthenticated
                if didAuthenticate {
                    self?.submitBestScoreToGameCenterIfPossible()
                }
                self?.pendingGameCenterAuthenticationCompletion?(didAuthenticate)
                self?.pendingGameCenterAuthenticationCompletion = nil
            }
        }
    }

    private func presentGameCenterLeaderboards() {
        submitBestScoreToGameCenterIfPossible()

        GKAccessPoint.shared.parentWindow = view.window
        GKAccessPoint.shared.trigger(
            leaderboardID: gameCenterLeaderboardID,
            playerScope: .global,
            timeScope: .allTime,
            handler: { [weak self] in
                DispatchQueue.main.async {
                    self?.hideRecordsLoadingOverlay()
                }
            }
        )

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard self?.isOpeningRecords == true else {
                return
            }

            self?.hideRecordsLoadingOverlay()
        }
    }

    private func submitBestScoreToGameCenterIfPossible() {
        guard bestScore > 0, GKLocalPlayer.local.isAuthenticated else {
            return
        }

        GKLeaderboard.submitScore(
            bestScore,
            context: 0,
            player: GKLocalPlayer.local,
            leaderboardIDs: [gameCenterLeaderboardID]
        ) { error in
            if let error {
                print("Game Center score submission failed: \(error.localizedDescription)")
            }
        }
    }

    @objc
    private func handleGarageNitroUpgradeButtonTap() {
        guard startMenuSection == .garage else {
            return
        }

        isGarageNitroPanelPresented.toggle()
        updateGarageNitroManageButton(isPresented: isGarageNitroPanelPresented)
        updateGarageNitroPanel(for: garagePreviewVehicleIndex)
    }

    @objc
    private func handleGarageNitroDimTap() {
        guard startMenuSection == .garage, isGarageNitroPanelPresented else {
            return
        }

        isGarageNitroPanelPresented = false
        updateGarageNitroManageButton(isPresented: false)
        updateGarageNitroPanel(for: garagePreviewVehicleIndex)
    }

    @objc
    private func handleGarageNitroActionButtonTap() {
        let vehicleIndex = garagePreviewVehicleIndex
        guard startMenuSection == .garage,
              garageVehicles.indices.contains(vehicleIndex),
              isVehicleOwned(at: vehicleIndex) else {
            return
        }

        if !isNitroPurchased(for: vehicleIndex) {
            guard coinBalance >= nitroPurchaseCost else {
                return
            }

            coinBalance -= nitroPurchaseCost
            nitroOwnedVehicleIndices.insert(vehicleIndex)
            nitroUpgradeLevelsByVehicleIndex[vehicleIndex] = 0
        } else {
            guard let nextCost = nextNitroUpgradeCost(for: vehicleIndex),
                  coinBalance >= nextCost else {
                return
            }

            coinBalance -= nextCost
            nitroUpgradeLevelsByVehicleIndex[vehicleIndex] = min(
                maxNitroUpgradeLevel,
                nitroUpgradeLevel(for: vehicleIndex) + 1
            )
        }

        saveCoinBalance()
        saveNitroState()
        updateHomeStatusContent()
        updateNitroButton()
        updateGarageContent()
    }

    @objc
    private func handleGaragePreviousButtonTap() {
        if startMenuSection == .scenes {
            cycleDriveEnvironment(direction: 1)
        } else if startMenuSection == .shop, currentShopSection == .scenes {
            cycleShopPreviewDriveEnvironment(direction: 1)
        } else if startMenuSection == .garage {
            let ownedVehicleIndices = ownedGarageVehicleList
            guard !ownedVehicleIndices.isEmpty else {
                return
            }

            let currentPosition = ownedVehicleIndices.firstIndex(of: garagePreviewVehicleIndex)
                ?? ownedVehicleIndices.firstIndex(of: selectedGarageVehicleIndex)
                ?? 0
            let previousPosition = (currentPosition - 1 + ownedVehicleIndices.count) % ownedVehicleIndices.count
            garagePreviewVehicleIndex = ownedVehicleIndices[previousPosition]
        } else {
            guard !garageVehicles.isEmpty else {
                return
            }

            garagePreviewVehicleIndex = (garagePreviewVehicleIndex - 1 + garageVehicles.count) % garageVehicles.count
        }
        updateStartMenuContent()
    }

    @objc
    private func handleGarageSelectButtonTap() {
        if startMenuSection == .scenes {
            startRaceFromMenu()
            return
        }

        if startMenuSection == .shop {
            if currentShopSection == .scenes {
                if isDriveEnvironmentOwned(shopPreviewDriveEnvironment) {
                    setSelectedDriveEnvironment(shopPreviewDriveEnvironment)
                } else {
                    guard purchaseDriveEnvironment(shopPreviewDriveEnvironment) else {
                        return
                    }
                    setSelectedDriveEnvironment(shopPreviewDriveEnvironment)
                    updateHomeStatusContent()
                }

                updateStartMenuContent()
                return
            }

            guard !garageVehicles.isEmpty else {
                return
            }

            guard purchaseVehicle(at: garagePreviewVehicleIndex) else {
                return
            }

            updateStartMenuContent()
            return
        }

        guard !garageVehicles.isEmpty else {
            return
        }

        guard isVehicleOwned(at: garagePreviewVehicleIndex) else {
            return
        }

        selectedGarageVehicleIndex = max(0, min(garageVehicles.count - 1, garagePreviewVehicleIndex))
        UserDefaults.standard.set(selectedGarageVehicleIndex, forKey: garageSelectionDefaultsKey)
        gameScene.setSelectedGarageVehicle(index: selectedGarageVehicleIndex)
        audioManager.updateEngineProfile(currentEngineSoundProfile)
        updateNitroButton()
        updateStartMenuContent()
    }

    @objc
    private func handleGarageNextButtonTap() {
        if startMenuSection == .scenes {
            cycleDriveEnvironment(direction: -1)
        } else if startMenuSection == .shop, currentShopSection == .scenes {
            cycleShopPreviewDriveEnvironment(direction: -1)
        } else if startMenuSection == .garage {
            let ownedVehicleIndices = ownedGarageVehicleList
            guard !ownedVehicleIndices.isEmpty else {
                return
            }

            let currentPosition = ownedVehicleIndices.firstIndex(of: garagePreviewVehicleIndex)
                ?? ownedVehicleIndices.firstIndex(of: selectedGarageVehicleIndex)
                ?? 0
            let nextPosition = (currentPosition + 1) % ownedVehicleIndices.count
            garagePreviewVehicleIndex = ownedVehicleIndices[nextPosition]
        } else {
            guard !garageVehicles.isEmpty else {
                return
            }

            garagePreviewVehicleIndex = (garagePreviewVehicleIndex + 1) % garageVehicles.count
        }
        updateStartMenuContent()
    }

    @objc
    private func handleShopButtonTap() {
        if startMenuSection == .shop {
            showStartMenu(section: .home)
            return
        }

        currentShopSection = .root
        showStartMenu(section: .shop)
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
