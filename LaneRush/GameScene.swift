import SceneKit
import UIKit

struct VehicleStats {
    let speed: Int
    let acceleration: Int
    let handling: Int
    let stability: Int
    let size: Int
}

struct VehicleGameplayTuning {
    let baseForwardSpeed: Float
    let maxForwardSpeed: Float
    let speedGrowthRate: Float
    let accelerationRate: Float
    let decelerationRate: Float
    let handlingSpring: Float
    let handlingDamping: Float
    let maxLateralSpeed: Float
    let steerRecovery: Float
    let highSpeedGrip: Float
    let bodyYawFactor: Float
    let bodyRollFactor: Float
    let collisionHalfWidth: Float
}

enum VehicleCatalog {
    private static let allStats: [VehicleStats] = [
        VehicleStats(speed: 5, acceleration: 8, handling: 9, stability: 4, size: 3),
        VehicleStats(speed: 6, acceleration: 6, handling: 6, stability: 6, size: 5),
        VehicleStats(speed: 9, acceleration: 8, handling: 8, stability: 5, size: 4),
        VehicleStats(speed: 10, acceleration: 8, handling: 7, stability: 4, size: 4),
        VehicleStats(speed: 8, acceleration: 6, handling: 5, stability: 7, size: 6),
        VehicleStats(speed: 8, acceleration: 7, handling: 5, stability: 6, size: 6),
        VehicleStats(speed: 6, acceleration: 5, handling: 4, stability: 8, size: 7),
        VehicleStats(speed: 6, acceleration: 4, handling: 4, stability: 9, size: 7),
        VehicleStats(speed: 6, acceleration: 6, handling: 6, stability: 5, size: 5),
        VehicleStats(speed: 8, acceleration: 7, handling: 7, stability: 7, size: 5),
        VehicleStats(speed: 9, acceleration: 9, handling: 8, stability: 5, size: 4),
        VehicleStats(speed: 4, acceleration: 3, handling: 2, stability: 10, size: 10),
    ]

    static func stats(for index: Int) -> VehicleStats {
        let clampedIndex = max(0, min(allStats.count - 1, index))
        return allStats[clampedIndex]
    }

    static func tuning(for index: Int) -> VehicleGameplayTuning {
        let stats = stats(for: index)
        let speedNorm = normalized(stats.speed)
        let accelerationNorm = normalized(stats.acceleration)
        let handlingNorm = normalized(stats.handling)
        let stabilityNorm = normalized(stats.stability)
        let sizeNorm = normalized(stats.size)

        return VehicleGameplayTuning(
            baseForwardSpeed: 14.6 + accelerationNorm * 1.0 + speedNorm * 1.8,
            maxForwardSpeed: 17.2 + (speedNorm * speedNorm) * 14.8,
            speedGrowthRate: 0.018 + speedNorm * 0.028,
            accelerationRate: 3.6 + accelerationNorm * 7.2,
            decelerationRate: 3.4 + stabilityNorm * 2.8,
            handlingSpring: 16 + handlingNorm * 28,
            handlingDamping: 6.2 + stabilityNorm * 6.4,
            maxLateralSpeed: 4.6 + handlingNorm * 4.8,
            steerRecovery: 3.0 + handlingNorm * 5.4,
            highSpeedGrip: 0.46 + stabilityNorm * 0.46,
            bodyYawFactor: 0.040 + (1 - stabilityNorm) * 0.030 + (1 - handlingNorm) * 0.010,
            bodyRollFactor: 0.028 + (1 - stabilityNorm) * 0.020 + (1 - handlingNorm) * 0.008,
            collisionHalfWidth: 1.08 + sizeNorm * 0.62
        )
    }

    private static func normalized(_ value: Int) -> Float {
        Float(max(1, min(10, value)) - 1) / 9
    }
}

final class GameScene: SCNScene, SCNSceneRendererDelegate {
    enum DriveEnvironment: Int, CaseIterable {
        case metro
        case nightHighway
        case industrialZone
        case neonTunnel

        var title: String {
            switch self {
            case .metro:
                return "METRO LINE"
            case .nightHighway:
                return "AUTOBAHN"
            case .industrialZone:
                return "INDUSTRIAL ZONE"
            case .neonTunnel:
                return "NEON TUNNEL"
            }
        }

        var subtitle: String {
            switch self {
            case .metro:
                return "Abandoned tunnel traffic with dim utility lights and cold concrete."
            case .nightHighway:
                return "Fast multilane autobahn with forest edges, reflector posts and wide open road."
            case .industrialZone:
                return "Construction corridor lined with containers, fences and work lights."
            case .neonTunnel:
                return "Futuristic tunnel full of glow rails, hologram panels and saturated color."
            }
        }

        var detailText: String {
            switch self {
            case .metro:
                return "SCENE  Current underground route\nMOOD   Dark tunnel / abandoned station"
            case .nightHighway:
                return "SCENE  German autobahn\nMOOD   Open speed run / roadside forest"
            case .industrialZone:
                return "SCENE  Factory approach\nMOOD   Heavy concrete / warning beacons"
            case .neonTunnel:
                return "SCENE  Synth corridor\nMOOD   Cyan-magenta glow / future grid"
            }
        }
    }

    var onDistanceChange: ((Int) -> Void)?
    var onScoreChange: ((Int) -> Void)?
    var onSpeedChange: ((Int) -> Void)?
    var onNitroStateChange: ((Bool, Int) -> Void)?
    var onGameOver: ((Int) -> Void)?
    var onVehicleOvertake: (() -> Void)?
    var onRestart: (() -> Void)?

    var cameraPointOfView: SCNNode {
        cameraNode
    }

    var canRestart: Bool {
        isGameOver
    }

    private struct ActiveObstacle {
        let node: SCNNode
        let laneIndex: Int
        let collisionHalfWidth: Float
        let collisionDistance: Float
        var hasRegisteredOvertake: Bool
    }

    private struct TrafficVehicleTemplate {
        let node: SCNNode
        let collisionHalfWidth: Float
        let collisionDistance: Float
    }

    private enum GarageVehicleSource {
        case imported(Int)
        case primitiveSport
        case primitiveTruck
    }

    private struct GarageVehicleAppearance {
        let source: GarageVehicleSource
        let primaryColor: UIColor
        let secondaryColor: UIColor
        let glowColor: UIColor
    }

    private enum RoadsideTreeStyle {
        case pine
        case cypress
        case broadleaf
    }

    private enum AutobahnSignStyle {
        case direction
        case exit
        case serviceArea
    }

    private let cameraNode = SCNNode()
    private let lightRigNode = SCNNode()
    private let worldNode = SCNNode()
    private let trackNode = SCNNode()
    private let sidePropsNode = SCNNode()
    private let playerRootNode = SCNNode()
    private let playerBodyNode = SCNNode()
    private let playerHeadNode = SCNNode()
    private lazy var exhaustSmokeParticleImage = makeExhaustSmokeParticleImage()
    private lazy var autobahnSkyImage = makeAutobahnSkyImage()
    private lazy var autobahnDirectionSignImage = makeAutobahnSignFaceImage(style: .direction)
    private lazy var autobahnExitSignImage = makeAutobahnSignFaceImage(style: .exit)
    private lazy var autobahnServiceAreaSignImage = makeAutobahnSignFaceImage(style: .serviceArea)
    private lazy var emergencyPhoneMarkerImage = makeEmergencyPhoneMarkerImage()
    private lazy var autobahnPineTreeTemplate: SCNNode? = {
        guard let node = loadImportedNode(
            resource: "autobahn_pine_tree",
            subdirectory: "GameAssets/AutobahnTrees"
        ) else {
            return nil
        }
        configureImportedRoadsideTreeMaterials(node)
        return node
    }()
    private lazy var autobahnBroadleafTreeTemplate: SCNNode? = {
        guard let node = loadImportedNode(
            resource: "autobahn_broadleaf_tree",
            subdirectory: "GameAssets/AutobahnTrees"
        ) else {
            return nil
        }
        configureImportedRoadsideTreeMaterials(node)
        return node
    }()

    private lazy var corridorWallTemplate = loadImportedNode(
        resource: "Enviro_corridor_wall1",
        subdirectory: "MetroAssets/Corridor"
    )
    private lazy var atmTemplate = loadImportedNode(
        resource: "ATM_WALL_BIG",
        subdirectory: "MetroAssets/ATMs"
    )
    private lazy var lightFixtureTemplate = loadImportedNode(
        resource: "detail-light-single",
        subdirectory: "MetroAssets/RetroUrban/Models/OBJ format"
    )
    private lazy var barrierTemplate = loadImportedNode(
        resource: "detail-barrier-strong-damaged",
        subdirectory: "MetroAssets/RetroUrban/Models/OBJ format"
    )
    private lazy var dumpsterTemplate = loadImportedNode(
        resource: "detail-dumpster-closed",
        subdirectory: "MetroAssets/RetroUrban/Models/OBJ format"
    )
    private lazy var legacyPlayerTemplate = loadImportedNode(
        resource: "character-male-c",
        subdirectory: "MetroAssets/Character"
    )
    private lazy var hatchbackTemplate = loadImportedVehicleNode(
        resource: "rgs-hatchback",
        subdirectory: "MetroAssets/RGSVehicles/hatchback"
    )
    private lazy var sedanTemplate = loadImportedVehicleNode(
        resource: "rgs-sedan",
        subdirectory: "MetroAssets/RGSVehicles/sedan"
    )
    private lazy var sportsTemplate = loadImportedVehicleNode(
        resource: "rgs-sports",
        subdirectory: "MetroAssets/RGSVehicles/sports"
    )
    private lazy var roadsterTemplate = loadImportedVehicleNode(
        resource: "rgs-roadster",
        subdirectory: "MetroAssets/RGSVehicles/roadster"
    )
    private lazy var muscleTemplate = loadImportedVehicleNode(
        resource: "rgs-muscle",
        subdirectory: "MetroAssets/RGSVehicles/muscle"
    )
    private lazy var muscleTwoTemplate = loadImportedVehicleNode(
        resource: "rgs-muscle-2",
        subdirectory: "MetroAssets/RGSVehicles/muscle-2"
    )
    private lazy var suvTemplate = loadImportedVehicleNode(
        resource: "rgs-suv",
        subdirectory: "MetroAssets/RGSVehicles/suv"
    )
    private lazy var pickupTemplate = loadImportedVehicleNode(
        resource: "rgs-pickup",
        subdirectory: "MetroAssets/RGSVehicles/pickup"
    )
    private lazy var taxiTemplate = loadImportedVehicleNode(
        resource: "rgs-taxi",
        subdirectory: "MetroAssets/RGSVehicles/taxi"
    )
    private lazy var policeSedanTemplate = loadImportedVehicleNode(
        resource: "rgs-police-sedan",
        subdirectory: "MetroAssets/RGSVehicles/police-sedan"
    )
    private lazy var limousineTemplate = loadImportedVehicleNode(
        resource: "rgs-limousine",
        subdirectory: "MetroAssets/RGSVehicles/limousine"
    )
    private lazy var policeSportsTemplate = loadImportedVehicleNode(
        resource: "rgs-police-sports",
        subdirectory: "MetroAssets/RGSVehicles/police-sports"
    )
    private lazy var monsterTruckTemplate = loadImportedVehicleNode(
        resource: "rgs-monster-truck",
        subdirectory: "MetroAssets/RGSVehicles/monster-truck"
    )
    private lazy var ambulanceTemplate = loadImportedVehicleNode(
        resource: "rgs-ambulance",
        subdirectory: "MetroAssets/RGSVehicles/ambulance"
    )
    private lazy var busTemplate = loadImportedVehicleNode(
        resource: "rgs-bus",
        subdirectory: "MetroAssets/RGSVehicles/bus"
    )
    private lazy var firetruckTemplate = loadImportedVehicleNode(
        resource: "rgs-firetruck",
        subdirectory: "MetroAssets/RGSVehicles/firetruck"
    )
    private lazy var policeMuscleTemplate = loadImportedVehicleNode(
        resource: "rgs-police-muscle",
        subdirectory: "MetroAssets/RGSVehicles/police-muscle"
    )
    private lazy var policeSUVTemplate = loadImportedVehicleNode(
        resource: "rgs-police-suv",
        subdirectory: "MetroAssets/RGSVehicles/police-suv"
    )
    private lazy var truckTemplate = loadImportedVehicleNode(
        resource: "rgs-truck",
        subdirectory: "MetroAssets/RGSVehicles/truck"
    )
    private lazy var truckWithTrailerTemplate = loadImportedVehicleNode(
        resource: "rgs-truck-with-trailer",
        subdirectory: "MetroAssets/RGSVehicles/truck-with-trailer"
    )
    private lazy var vanTemplate = loadImportedVehicleNode(
        resource: "rgs-van",
        subdirectory: "MetroAssets/RGSVehicles/van"
    )

    private var floorSegmentNodes: [SCNNode] = []
    private var laneSegmentNodes: [SCNNode] = []
    private var laneMarkerNodes: [SCNNode] = []
    private var sidePropNodes: [SCNNode] = []
    private var sidePropSequenceIndices: [Int] = []
    private var activeObstacles: [ActiveObstacle] = []

    private var currentLaneIndex = 1
    private var isJumping = false
    private var isGameOver = false
    private var isAwaitingStart = true
    private var lastUpdateTime: TimeInterval = 0
    private var spawnAccumulator: TimeInterval = 0
    private var nextSpawnInterval: TimeInterval = 1.0
    private var distanceTravelled: Float = 0
    private var displayedDistanceTravelled: Float = 0
    private var currentDistance = 0
    private var currentScore = 0
    private var currentReportedSpeed = 0
    private var nitroRemainingTime: TimeInterval = 0
    private var currentNitroReportedSeconds = 0
    private var currentForwardSpeed: Float = 16
    private var targetForwardSpeed: Float = 16
    private var usesVehiclePlayer = false
    private var selectedGarageVehicleIndex = 0
    private var playerBodyRestY: Float = 0.95
    private var playerTargetLaneX: Float = 0
    private var playerLateralVelocity: Float = 0
    private var playerSteerInput: Float = 0
    private var vehicleBodyYaw: Float = 0
    private var vehicleBodyRoll: Float = 0
    private var exhaustSmokeSystem: SCNParticleSystem?
    private var exhaustSmokeNode: SCNNode?
    private var currentDriveEnvironment: DriveEnvironment = .nightHighway
    private var currentTrackFloorY: Float = -0.02
    private var currentTrackLaneY: Float = 0.05
    private var currentTrackSurfaceY: Float = 0.10
    private var currentTrackMarkerY: Float = 0.12
    private var currentTrackMarkerZOffset: Float = 0
    private var nextAutobahnGantryDistance = 400

    private let lanePositions: [Float] = [-2.8, 0, 2.8]
    private let roadSegmentLength: Float = 18
    private let roadSegmentCount = 7
    private let tunnelModuleCount = 10
    private let tunnelModuleSpacing: Float = 14
    private let tunnelLeadOffset: Float = 5.6
    private let tunnelSideX: Float = 6.1
    private let autobahnGantryIntervalMeters = 400
    private let autobahnGantryLocalZ: Float = -2.8
    private let playerBaseY: Float = 1.15
    private let playerZ: Float = 1.4
    private let jumpHeight: Float = 2.6
    private let obstacleSpawnZ: Float = -88
    private let obstacleRemoveZ: Float = 14
    private let collisionThresholdZ: Float = 1.55
    private let nitroSpeedMultiplier: Float = 1.34
    private let nitroFlatSpeedBonus: Float = 8.2
    private let laneMoveDuration: TimeInterval = 0.12
    private let jumpUpDuration: TimeInterval = 0.22
    private let jumpDownDuration: TimeInterval = 0.30
    private let defaultTrafficCollisionDistance: Float = 2.05
    private let busTrafficCollisionHalfWidth: Float = 0.90
    private let busTrafficCollisionDistance: Float = 3.55
    private let playerCarScale = SCNVector3(1.18, 1.18, 1.18)
    private let trafficCarScale = SCNVector3(1.12, 1.12, 1.12)
    private let importedVehicleTemplateScale: Float = 0.005
    private let garageVehicleAppearances: [GarageVehicleAppearance] = [
        GarageVehicleAppearance(source: .imported(0), primaryColor: UIColor(red: 0.16, green: 0.18, blue: 0.22, alpha: 1), secondaryColor: UIColor(red: 0.20, green: 0.22, blue: 0.26, alpha: 1), glowColor: UIColor(red: 0.78, green: 0.80, blue: 0.86, alpha: 1)),
        GarageVehicleAppearance(source: .imported(1), primaryColor: UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1), secondaryColor: UIColor(red: 0.28, green: 0.30, blue: 0.34, alpha: 1), glowColor: UIColor(red: 0.84, green: 0.74, blue: 0.48, alpha: 1)),
        GarageVehicleAppearance(source: .imported(2), primaryColor: UIColor(red: 0.06, green: 0.18, blue: 0.30, alpha: 1), secondaryColor: UIColor(red: 0.20, green: 0.28, blue: 0.36, alpha: 1), glowColor: UIColor(red: 0.24, green: 0.72, blue: 1.0, alpha: 1)),
        GarageVehicleAppearance(source: .imported(3), primaryColor: UIColor(red: 0.88, green: 0.42, blue: 0.18, alpha: 1), secondaryColor: UIColor(red: 0.18, green: 0.18, blue: 0.20, alpha: 1), glowColor: UIColor(red: 1.0, green: 0.84, blue: 0.34, alpha: 1)),
        GarageVehicleAppearance(source: .imported(4), primaryColor: UIColor(red: 0.22, green: 0.16, blue: 0.16, alpha: 1), secondaryColor: UIColor(red: 0.94, green: 0.94, blue: 0.96, alpha: 1), glowColor: UIColor(red: 0.34, green: 0.54, blue: 1.0, alpha: 1)),
        GarageVehicleAppearance(source: .imported(5), primaryColor: UIColor(red: 0.40, green: 0.12, blue: 0.10, alpha: 1), secondaryColor: UIColor(red: 0.20, green: 0.20, blue: 0.22, alpha: 1), glowColor: UIColor(red: 0.94, green: 0.28, blue: 0.24, alpha: 1)),
        GarageVehicleAppearance(source: .imported(6), primaryColor: UIColor(red: 0.30, green: 0.34, blue: 0.38, alpha: 1), secondaryColor: UIColor(red: 0.18, green: 0.18, blue: 0.20, alpha: 1), glowColor: UIColor(red: 0.70, green: 0.76, blue: 0.86, alpha: 1)),
        GarageVehicleAppearance(source: .imported(7), primaryColor: UIColor(red: 0.54, green: 0.28, blue: 0.14, alpha: 1), secondaryColor: UIColor(red: 0.24, green: 0.24, blue: 0.26, alpha: 1), glowColor: UIColor(red: 0.96, green: 0.76, blue: 0.34, alpha: 1)),
        GarageVehicleAppearance(source: .imported(8), primaryColor: UIColor(red: 0.90, green: 0.70, blue: 0.16, alpha: 1), secondaryColor: UIColor(red: 0.18, green: 0.18, blue: 0.22, alpha: 1), glowColor: UIColor(red: 0.98, green: 0.86, blue: 0.46, alpha: 1)),
        GarageVehicleAppearance(source: .imported(9), primaryColor: UIColor(red: 0.12, green: 0.12, blue: 0.16, alpha: 1), secondaryColor: UIColor(red: 0.92, green: 0.94, blue: 0.98, alpha: 1), glowColor: UIColor(red: 0.42, green: 0.56, blue: 1.0, alpha: 1)),
        GarageVehicleAppearance(source: .imported(10), primaryColor: UIColor(red: 0.10, green: 0.10, blue: 0.14, alpha: 1), secondaryColor: UIColor(red: 0.92, green: 0.94, blue: 1.0, alpha: 1), glowColor: UIColor(red: 0.30, green: 0.54, blue: 1.0, alpha: 1)),
        GarageVehicleAppearance(source: .imported(11), primaryColor: UIColor(red: 0.16, green: 0.18, blue: 0.12, alpha: 1), secondaryColor: UIColor(red: 0.26, green: 0.28, blue: 0.22, alpha: 1), glowColor: UIColor(red: 1.0, green: 0.70, blue: 0.22, alpha: 1)),
    ]

    private var playerGroundY: Float {
        usesVehiclePlayer ? 0 : playerBaseY
    }

    private var vehicleRoadRestY: Float {
        currentTrackSurfaceY + 0.01
    }

    private var laneDividerPositions: [Float] {
        zip(lanePositions, lanePositions.dropFirst()).map { ($0.0 + $0.1) * 0.5 }
    }

    private var currentVehicleTuning: VehicleGameplayTuning {
        VehicleCatalog.tuning(for: selectedGarageVehicleIndex)
    }

    override init() {
        super.init()
        buildScene()
        restart()
        isAwaitingStart = true
    }

    required init?(coder: NSCoder) {
        nil
    }

    func renderer(_ renderer: any SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = time
            return
        }

        let deltaTime = min(time - lastUpdateTime, 1.0 / 20.0)
        lastUpdateTime = time

        guard !isAwaitingStart, !isGameOver else {
            updateCamera()
            return
        }

        let vehicleTuning = currentVehicleTuning
        let speedCurveTarget = min(
            vehicleTuning.maxForwardSpeed,
            vehicleTuning.baseForwardSpeed + distanceTravelled * vehicleTuning.speedGrowthRate
        )
        let nitroWasActive = nitroRemainingTime > 0
        if nitroWasActive {
            nitroRemainingTime = max(0, nitroRemainingTime - deltaTime)
        }
        let nitroTargetSpeed = max(
            speedCurveTarget + nitroFlatSpeedBonus,
            speedCurveTarget * nitroSpeedMultiplier
        )
        let activeSpeedTarget = nitroWasActive ? nitroTargetSpeed : speedCurveTarget
        if usesVehiclePlayer {
            targetForwardSpeed = activeSpeedTarget
            let accelerationRate = targetForwardSpeed > currentForwardSpeed
                ? vehicleTuning.accelerationRate
                : vehicleTuning.decelerationRate
            let maxDelta = accelerationRate * Float(deltaTime)
            let speedDelta = targetForwardSpeed - currentForwardSpeed
            currentForwardSpeed += max(-maxDelta, min(maxDelta, speedDelta))
        } else {
            currentForwardSpeed = activeSpeedTarget
        }
        let worldMotionSpeed = effectiveWorldMotionSpeed(for: currentForwardSpeed)
        distanceTravelled += worldMotionSpeed * Float(deltaTime)
        let speedProgressMultiplier = max(0.70, min(worldMotionSpeed / 18.0, 1.85))
        displayedDistanceTravelled += worldMotionSpeed * speedProgressMultiplier * Float(deltaTime)
        updateVehicleHandling(deltaTime: deltaTime)

        let nextNitroSeconds = nitroRemainingTime > 0 ? Int(ceil(nitroRemainingTime)) : 0
        if nextNitroSeconds != currentNitroReportedSeconds {
            currentNitroReportedSeconds = nextNitroSeconds
            notifyNitroStateChange(
                isActive: nextNitroSeconds > 0,
                remainingSeconds: nextNitroSeconds
            )
        }

        let nextSpeed = speedDisplayValue(for: currentForwardSpeed)
        let nextDistance = Int(displayedDistanceTravelled)
        let nextScore = Int(displayedDistanceTravelled * 1.8)
        let didSpeedChange = nextSpeed != currentReportedSpeed
        let didDistanceChange = nextDistance != currentDistance
        let didScoreChange = nextScore != currentScore
        if didSpeedChange || didDistanceChange || didScoreChange {
            if didSpeedChange {
                currentReportedSpeed = nextSpeed
            }
            if didDistanceChange {
                currentDistance = nextDistance
            }
            if didScoreChange {
                currentScore = nextScore
            }

            DispatchQueue.main.async { [weak self] in
                if didSpeedChange {
                    self?.onSpeedChange?(nextSpeed)
                }
                if didDistanceChange {
                    self?.onDistanceChange?(nextDistance)
                }
                if didScoreChange {
                    self?.onScoreChange?(nextScore)
                }
            }
        }

        updateTrack(deltaTime: deltaTime)
        updateSideProps(deltaTime: deltaTime)
        updateObstacles(deltaTime: deltaTime)
        updateCamera()

        spawnAccumulator += deltaTime
        if spawnAccumulator >= nextSpawnInterval {
            spawnAccumulator = 0
            spawnObstacle()
            scheduleNextSpawn()
        }

        detectCollisions()
    }

    func movePlayerLane(direction: Int) {
        guard !isAwaitingStart, !isGameOver else {
            return
        }

        let nextLaneIndex = max(0, min(lanePositions.count - 1, currentLaneIndex + direction))
        guard nextLaneIndex != currentLaneIndex else {
            return
        }

        currentLaneIndex = nextLaneIndex

        if usesVehiclePlayer {
            let stats = VehicleCatalog.stats(for: selectedGarageVehicleIndex)
            let handlingStat = Float(stats.handling - 1) / 9
            let stabilityStat = Float(stats.stability - 1) / 9
            let twitchFactor = 1 + (1 - stabilityStat) * 0.35
            playerTargetLaneX = lanePositions[nextLaneIndex]
            playerLateralVelocity += Float(direction) * (3.6 + handlingStat * 4.6)
            playerSteerInput = max(-1, min(1, playerSteerInput + Float(direction) * (0.40 + handlingStat * 0.85) * twitchFactor))
            return
        }

        let currentPosition = playerRootNode.presentation.position
        let move = SCNAction.move(
            to: SCNVector3(lanePositions[nextLaneIndex], currentPosition.y, currentPosition.z),
            duration: laneMoveDuration
        )
        move.timingMode = .easeOut

        let tiltDirection: CGFloat = direction > 0 ? -0.22 : 0.22
        let tiltOut = SCNAction.rotateTo(x: 0, y: 0, z: tiltDirection, duration: 0.08, usesShortestUnitArc: true)
        tiltOut.timingMode = .easeOut
        let tiltBack = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.10, usesShortestUnitArc: true)
        tiltBack.timingMode = .easeIn

        playerRootNode.removeAction(forKey: "laneMove")
        playerRootNode.runAction(move, forKey: "laneMove")

        playerBodyNode.removeAction(forKey: "lean")
        playerBodyNode.runAction(.sequence([tiltOut, tiltBack]), forKey: "lean")
    }

    func jump() {
        guard !usesVehiclePlayer else {
            return
        }

        guard !isAwaitingStart, !isGameOver, !isJumping else {
            return
        }

        isJumping = true
        playerBodyNode.removeAction(forKey: "runBounce")
        playerHeadNode.removeAction(forKey: "runBounce")
        playerBodyNode.position.y = playerBodyRestY

        let currentPosition = playerRootNode.presentation.position
        let moveUp = SCNAction.move(
            to: SCNVector3(currentPosition.x, playerBaseY + jumpHeight, currentPosition.z),
            duration: jumpUpDuration
        )
        moveUp.timingMode = .easeOut

        let moveDown = SCNAction.move(
            to: SCNVector3(currentPosition.x, playerBaseY, currentPosition.z),
            duration: jumpDownDuration
        )
        moveDown.timingMode = .easeIn

        let finish = SCNAction.run { [weak self] _ in
            self?.isJumping = false
            self?.startPlayerRunLoop()
        }

        playerRootNode.removeAction(forKey: "jump")
        playerRootNode.runAction(.sequence([moveUp, moveDown, finish]), forKey: "jump")
    }

    func startGame() {
        guard isAwaitingStart else {
            return
        }

        isAwaitingStart = false
        lastUpdateTime = 0
    }

    @discardableResult
    func activateNitro(duration: TimeInterval) -> Bool {
        guard !isAwaitingStart,
              !isGameOver,
              duration > 0,
              nitroRemainingTime <= 0 else {
            return false
        }

        nitroRemainingTime = duration
        currentNitroReportedSeconds = Int(ceil(duration))
        notifyNitroStateChange(isActive: true, remainingSeconds: currentNitroReportedSeconds)
        return true
    }

    func setSelectedGarageVehicle(index: Int) {
        guard !garageVehicleAppearances.isEmpty else {
            return
        }

        let clampedIndex = max(0, min(garageVehicleAppearances.count - 1, index))
        guard clampedIndex != selectedGarageVehicleIndex else {
            return
        }

        selectedGarageVehicleIndex = clampedIndex
        currentForwardSpeed = currentVehicleTuning.baseForwardSpeed
        targetForwardSpeed = currentVehicleTuning.baseForwardSpeed
        buildPlayer()
    }

    func setDriveEnvironment(_ environment: DriveEnvironment) {
        guard environment != currentDriveEnvironment else {
            return
        }

        currentDriveEnvironment = environment
        applyDriveEnvironment()
        resetWorld(awaitingStart: true)
    }

    func makeGaragePreviewScene(index: Int) -> SCNScene {
        let previewScene = SCNScene()

        let ambientLightNode = SCNNode()
        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.intensity = 220
        ambientLight.color = UIColor(white: 0.82, alpha: 1)
        ambientLightNode.light = ambientLight
        previewScene.rootNode.addChildNode(ambientLightNode)

        let keyLightNode = SCNNode()
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.intensity = 760
        keyLight.color = UIColor(white: 0.96, alpha: 1)
        keyLightNode.light = keyLight
        keyLightNode.eulerAngles = SCNVector3(-0.75, 0.55, 0)
        previewScene.rootNode.addChildNode(keyLightNode)

        let rimLightNode = SCNNode()
        let rimLight = SCNLight()
        rimLight.type = .omni
        rimLight.intensity = 280
        rimLight.color = UIColor(red: 0.72, green: 0.76, blue: 0.84, alpha: 1)
        rimLightNode.light = rimLight
        rimLightNode.position = SCNVector3(-3.4, 2.4, 2.6)
        previewScene.rootNode.addChildNode(rimLightNode)

        let cameraNode = SCNNode()
        let camera = SCNCamera()
        camera.fieldOfView = 36
        camera.wantsHDR = true
        camera.zFar = 80
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 1.8, 8.2)
        cameraNode.eulerAngles = SCNVector3(-0.18, 0, 0)
        previewScene.rootNode.addChildNode(cameraNode)

        let previewNode = makeGaragePreviewVehicleNode(index: index)
        previewNode.position = SCNVector3(0, -0.55, 0)
        previewNode.eulerAngles = SCNVector3(0, Float.pi * 0.82, 0)
        let spinAction = SCNAction.rotateBy(x: 0, y: CGFloat(Float.pi * 2), z: 0, duration: 6.0)
        spinAction.timingMode = .linear
        previewNode.runAction(.repeatForever(spinAction))
        previewScene.rootNode.addChildNode(previewNode)

        return previewScene
    }

    func makeDriveEnvironmentPreviewScene(environment: DriveEnvironment) -> SCNScene {
        let previewScene = GameScene()
        previewScene.setDriveEnvironment(environment)
        previewScene.playerRootNode.removeFromParentNode()

        if let camera = previewScene.cameraNode.camera {
            camera.fieldOfView = 52
            camera.zFar = 260
        }

        switch environment {
        case .metro:
            previewScene.cameraNode.position = SCNVector3(0, 6.4, 17.8)
            previewScene.cameraNode.eulerAngles = SCNVector3(-0.30, 0, 0)
        case .nightHighway:
            previewScene.cameraNode.position = SCNVector3(0, 7.2, 21.5)
            previewScene.cameraNode.eulerAngles = SCNVector3(-0.27, 0, 0)
        case .industrialZone:
            previewScene.cameraNode.position = SCNVector3(0, 6.6, 18.8)
            previewScene.cameraNode.eulerAngles = SCNVector3(-0.30, 0, 0)
        case .neonTunnel:
            previewScene.cameraNode.position = SCNVector3(0, 6.2, 17.6)
            previewScene.cameraNode.eulerAngles = SCNVector3(-0.31, 0, 0)
        }

        return previewScene
    }

    func restart() {
        resetWorld(awaitingStart: false)
    }

    func returnToMenu() {
        resetWorld(awaitingStart: true)
    }

    private func buildScene() {
        rootNode.addChildNode(lightRigNode)
        rootNode.addChildNode(worldNode)
        worldNode.addChildNode(trackNode)
        worldNode.addChildNode(sidePropsNode)

        buildCamera()
        buildPlayer()
        applyDriveEnvironment()
    }

    private func buildCamera() {
        let camera = SCNCamera()
        camera.fieldOfView = 62
        camera.zFar = 220
        camera.wantsHDR = true
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 4.8, 11.8)
        cameraNode.eulerAngles = SCNVector3(-0.27, 0, 0)
        rootNode.addChildNode(cameraNode)
    }

    private func applyDriveEnvironment() {
        let fogColor: UIColor

        switch currentDriveEnvironment {
        case .metro:
            fogColor = UIColor(red: 0.03, green: 0.04, blue: 0.05, alpha: 1)
            fogStartDistance = 10
            fogEndDistance = 46
            cameraNode.position = SCNVector3(0, 4.8, 11.8)
            cameraNode.eulerAngles = SCNVector3(-0.27, 0, 0)
        case .nightHighway:
            fogColor = UIColor(red: 0.74, green: 0.80, blue: 0.76, alpha: 1)
            fogStartDistance = 24
            fogEndDistance = 126
            cameraNode.position = SCNVector3(0, 5.0, 13.1)
            cameraNode.eulerAngles = SCNVector3(-0.21, 0, 0)
        case .industrialZone:
            fogColor = UIColor(red: 0.10, green: 0.10, blue: 0.09, alpha: 1)
            fogStartDistance = 12
            fogEndDistance = 58
            cameraNode.position = SCNVector3(0, 4.8, 12.0)
            cameraNode.eulerAngles = SCNVector3(-0.26, 0, 0)
        case .neonTunnel:
            fogColor = UIColor(red: 0.03, green: 0.02, blue: 0.06, alpha: 1)
            fogStartDistance = 8
            fogEndDistance = 48
            cameraNode.position = SCNVector3(0, 4.7, 11.7)
            cameraNode.eulerAngles = SCNVector3(-0.27, 0, 0)
        }

        if currentDriveEnvironment == .nightHighway {
            background.contents = autobahnSkyImage
        } else {
            background.contents = fogColor
        }
        self.fogColor = fogColor

        buildLights()
        buildTrack()
        if usesVehiclePlayer {
            playerBodyRestY = vehicleRoadRestY
            playerBodyNode.position.y = playerBodyRestY
        }
        buildSideProps()
    }

    private func buildLights() {
        lightRigNode.childNodes.forEach { $0.removeFromParentNode() }

        switch currentDriveEnvironment {
        case .metro:
            lightRigNode.addChildNode(
                makeAmbientLightNode(
                    intensity: 105,
                    color: UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1)
                )
            )
            lightRigNode.addChildNode(
                makeDirectionalLightNode(
                    intensity: 420,
                    color: UIColor(red: 0.42, green: 0.48, blue: 0.60, alpha: 1),
                    position: SCNVector3(0, 12, 8),
                    eulerAngles: SCNVector3(-0.95, 0, 0)
                )
            )
            lightRigNode.addChildNode(
                makeOmniLightNode(
                    intensity: 150,
                    color: UIColor(red: 0.55, green: 0.12, blue: 0.12, alpha: 1),
                    position: SCNVector3(0, 5.4, -16)
                )
            )
        case .nightHighway:
            lightRigNode.addChildNode(
                makeAmbientLightNode(
                    intensity: 250,
                    color: UIColor(red: 0.70, green: 0.78, blue: 0.82, alpha: 1)
                )
            )
            lightRigNode.addChildNode(
                makeDirectionalLightNode(
                    intensity: 980,
                    color: UIColor(red: 1.0, green: 0.95, blue: 0.86, alpha: 1),
                    position: SCNVector3(-6, 20, 12),
                    eulerAngles: SCNVector3(-1.04, -0.40, 0)
                )
            )
            lightRigNode.addChildNode(
                makeDirectionalLightNode(
                    intensity: 280,
                    color: UIColor(red: 0.60, green: 0.74, blue: 0.92, alpha: 1),
                    position: SCNVector3(10, 16, 4),
                    eulerAngles: SCNVector3(-0.82, 0.50, 0)
                )
            )
            lightRigNode.addChildNode(
                makeOmniLightNode(
                    intensity: 130,
                    color: UIColor(red: 1.0, green: 0.84, blue: 0.58, alpha: 1),
                    position: SCNVector3(-2.0, 4.6, -9.0)
                )
            )
        case .industrialZone:
            lightRigNode.addChildNode(
                makeAmbientLightNode(
                    intensity: 128,
                    color: UIColor(red: 0.24, green: 0.22, blue: 0.18, alpha: 1)
                )
            )
            lightRigNode.addChildNode(
                makeDirectionalLightNode(
                    intensity: 470,
                    color: UIColor(red: 0.76, green: 0.68, blue: 0.56, alpha: 1),
                    position: SCNVector3(0, 13, 9),
                    eulerAngles: SCNVector3(-0.92, -0.14, 0)
                )
            )
            lightRigNode.addChildNode(
                makeOmniLightNode(
                    intensity: 220,
                    color: UIColor(red: 1.0, green: 0.56, blue: 0.18, alpha: 1),
                    position: SCNVector3(0, 6.2, -12)
                )
            )
        case .neonTunnel:
            lightRigNode.addChildNode(
                makeAmbientLightNode(
                    intensity: 92,
                    color: UIColor(red: 0.16, green: 0.14, blue: 0.30, alpha: 1)
                )
            )
            lightRigNode.addChildNode(
                makeDirectionalLightNode(
                    intensity: 320,
                    color: UIColor(red: 0.38, green: 0.70, blue: 1.0, alpha: 1),
                    position: SCNVector3(0, 10, 8),
                    eulerAngles: SCNVector3(-0.96, 0, 0)
                )
            )
            lightRigNode.addChildNode(
                makeOmniLightNode(
                    intensity: 180,
                    color: UIColor(red: 1.0, green: 0.20, blue: 0.78, alpha: 1),
                    position: SCNVector3(0, 5.2, -14)
                )
            )
            lightRigNode.addChildNode(
                makeOmniLightNode(
                    intensity: 180,
                    color: UIColor(red: 0.18, green: 0.86, blue: 1.0, alpha: 1),
                    position: SCNVector3(0, 4.4, -4)
                )
            )
        }
    }

    private func buildTrack() {
        trackNode.childNodes.forEach { $0.removeFromParentNode() }
        floorSegmentNodes.removeAll(keepingCapacity: true)
        laneSegmentNodes.removeAll(keepingCapacity: true)
        laneMarkerNodes.removeAll(keepingCapacity: true)

        switch currentDriveEnvironment {
        case .metro:
            buildMetroTrack()
        case .nightHighway:
            buildNightHighwayTrack()
        case .industrialZone:
            buildIndustrialTrack()
        case .neonTunnel:
            buildNeonTrack()
        }
    }

    private func buildSideProps() {
        sidePropsNode.childNodes.forEach { $0.removeFromParentNode() }
        sidePropNodes.removeAll(keepingCapacity: true)
        sidePropSequenceIndices.removeAll(keepingCapacity: true)
        nextAutobahnGantryDistance = autobahnGantryIntervalMeters

        switch currentDriveEnvironment {
        case .metro:
            populateSideProps(with: makeMetroModule)
        case .nightHighway:
            populateSideProps(with: makeNightHighwayModule)
        case .industrialZone:
            populateSideProps(with: makeIndustrialModule)
        case .neonTunnel:
            populateSideProps(with: makeNeonModule)
        }
    }

    private func buildMetroTrack() {
        let floorGeometry = SCNBox(
            width: 11.4,
            height: 0.16,
            length: CGFloat(roadSegmentLength + 0.4),
            chamferRadius: 0.06
        )
        floorGeometry.firstMaterial?.lightingModel = .physicallyBased
        floorGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.06, green: 0.07, blue: 0.09, alpha: 1)
        floorGeometry.firstMaterial?.roughness.contents = 0.98
        floorGeometry.firstMaterial?.metalness.contents = 0.02

        let laneGeometry = SCNBox(
            width: 2.18,
            height: 0.1,
            length: CGFloat(roadSegmentLength + 0.2),
            chamferRadius: 0.04
        )
        laneGeometry.firstMaterial?.lightingModel = .physicallyBased
        laneGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.11, green: 0.12, blue: 0.14, alpha: 1)
        laneGeometry.firstMaterial?.roughness.contents = 0.9
        laneGeometry.firstMaterial?.metalness.contents = 0.04

        let cableGeometry = SCNBox(width: 0.12, height: 0.03, length: 6.2, chamferRadius: 0.01)
        cableGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.46, green: 0.10, blue: 0.10, alpha: 1)
        cableGeometry.firstMaterial?.emission.contents = UIColor(red: 0.22, green: 0.04, blue: 0.04, alpha: 0.5)
        cableGeometry.firstMaterial?.roughness.contents = 0.6

        populateTrack(
            floorGeometry: floorGeometry,
            floorY: -0.02,
            laneGeometry: laneGeometry,
            laneY: 0.05,
            markerY: 0.12,
            markerZOffset: 0
        ) { _, depthPosition in
            let markerNode = SCNNode(geometry: cableGeometry.copy() as? SCNGeometry)
            markerNode.position = SCNVector3(0, 0.12, depthPosition)
            return markerNode
        }
    }

    private func buildNightHighwayTrack() {
        let floorGeometry = SCNBox(
            width: 15.4,
            height: 0.18,
            length: CGFloat(roadSegmentLength + 0.8),
            chamferRadius: 0.03
        )
        floorGeometry.firstMaterial?.lightingModel = .physicallyBased
        floorGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.18, green: 0.19, blue: 0.20, alpha: 1)
        floorGeometry.firstMaterial?.roughness.contents = 0.96
        floorGeometry.firstMaterial?.metalness.contents = 0.02
        floorGeometry.firstMaterial?.emission.contents = UIColor(red: 0.02, green: 0.03, blue: 0.04, alpha: 0.10)

        let laneGeometry = SCNBox(
            width: 3.18,
            height: 0.02,
            length: CGFloat(roadSegmentLength + 0.5),
            chamferRadius: 0.02
        )
        laneGeometry.firstMaterial?.lightingModel = .physicallyBased
        laneGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.13, blue: 0.14, alpha: 1)
        laneGeometry.firstMaterial?.roughness.contents = 0.94
        laneGeometry.firstMaterial?.metalness.contents = 0.02

        let markerGeometry = SCNBox(width: 0.16, height: 0.02, length: 3.8, chamferRadius: 0.01)
        markerGeometry.firstMaterial?.lightingModel = .physicallyBased
        markerGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.96, green: 0.97, blue: 0.95, alpha: 1)
        markerGeometry.firstMaterial?.emission.contents = UIColor(red: 0.18, green: 0.18, blue: 0.14, alpha: 0.18)
        markerGeometry.firstMaterial?.roughness.contents = 0.42

        populateTrack(
            floorGeometry: floorGeometry,
            floorY: -0.04,
            laneGeometry: laneGeometry,
            laneY: 0.02,
            markerY: 0.05,
            markerZOffset: -1.2
        ) { _, depthPosition in
            let markerNode = SCNNode(geometry: markerGeometry.copy() as? SCNGeometry)
            markerNode.position = SCNVector3(0, 0.05, depthPosition - 1.2)
            return markerNode
        }

        let grassGeometry = SCNBox(
            width: 8.9,
            height: 0.12,
            length: CGFloat(roadSegmentLength + 0.8),
            chamferRadius: 0.02
        )
        grassGeometry.firstMaterial?.lightingModel = .physicallyBased
        grassGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.30, green: 0.40, blue: 0.22, alpha: 1)
        grassGeometry.firstMaterial?.roughness.contents = 1.0
        grassGeometry.firstMaterial?.metalness.contents = 0.01

        let standstreifenGeometry = SCNBox(
            width: 1.42,
            height: 0.03,
            length: CGFloat(roadSegmentLength + 0.6),
            chamferRadius: 0.02
        )
        standstreifenGeometry.firstMaterial?.lightingModel = .physicallyBased
        standstreifenGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.34, green: 0.35, blue: 0.34, alpha: 1)
        standstreifenGeometry.firstMaterial?.roughness.contents = 0.92
        standstreifenGeometry.firstMaterial?.metalness.contents = 0.03

        let drainageGeometry = SCNBox(width: 0.22, height: 0.02, length: CGFloat(roadSegmentLength + 0.4), chamferRadius: 0.01)
        drainageGeometry.firstMaterial?.lightingModel = .physicallyBased
        drainageGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.24, green: 0.25, blue: 0.24, alpha: 1)
        drainageGeometry.firstMaterial?.roughness.contents = 0.96
        drainageGeometry.firstMaterial?.metalness.contents = 0.02

        let rumbleGeometry = SCNBox(width: 0.10, height: 0.02, length: CGFloat(roadSegmentLength + 0.4), chamferRadius: 0.01)
        rumbleGeometry.firstMaterial?.lightingModel = .physicallyBased
        rumbleGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.82, green: 0.84, blue: 0.80, alpha: 1)
        rumbleGeometry.firstMaterial?.emission.contents = UIColor(red: 0.04, green: 0.04, blue: 0.03, alpha: 0.08)
        rumbleGeometry.firstMaterial?.roughness.contents = 0.58

        let shoulderLineGeometry = SCNBox(width: 0.14, height: 0.02, length: CGFloat(roadSegmentLength + 0.4), chamferRadius: 0.01)
        shoulderLineGeometry.firstMaterial?.lightingModel = .physicallyBased
        shoulderLineGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.98, green: 0.98, blue: 0.95, alpha: 1)
        shoulderLineGeometry.firstMaterial?.roughness.contents = 0.40

        let edgeLineGeometry = SCNBox(width: 0.08, height: 0.02, length: CGFloat(roadSegmentLength + 0.5), chamferRadius: 0.01)
        edgeLineGeometry.firstMaterial?.lightingModel = .physicallyBased
        edgeLineGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.98, green: 0.98, blue: 0.95, alpha: 1)
        edgeLineGeometry.firstMaterial?.emission.contents = UIColor(red: 0.16, green: 0.16, blue: 0.14, alpha: 0.08)
        edgeLineGeometry.firstMaterial?.roughness.contents = 0.44

        let catEyeGeometry = SCNBox(width: 0.10, height: 0.03, length: 0.18, chamferRadius: 0.01)
        catEyeGeometry.firstMaterial?.lightingModel = .physicallyBased
        catEyeGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.92, green: 0.96, blue: 0.98, alpha: 1)
        catEyeGeometry.firstMaterial?.emission.contents = UIColor(red: 0.22, green: 0.24, blue: 0.26, alpha: 0.18)
        catEyeGeometry.firstMaterial?.roughness.contents = 0.36

        for segmentIndex in 0..<roadSegmentCount {
            let depthPosition = -Float(segmentIndex) * roadSegmentLength
            for xOffset in [-12.0, 12.0] {
                let grassNode = SCNNode(geometry: grassGeometry.copy() as? SCNGeometry)
                grassNode.position = SCNVector3(Float(xOffset), -0.06, depthPosition)
                trackNode.addChildNode(grassNode)
                floorSegmentNodes.append(grassNode)
            }

            for xOffset in [-5.20, 5.20] {
                let shoulderNode = SCNNode(geometry: standstreifenGeometry.copy() as? SCNGeometry)
                shoulderNode.position = SCNVector3(Float(xOffset), -0.005, depthPosition)
                trackNode.addChildNode(shoulderNode)
                laneSegmentNodes.append(shoulderNode)

                let drainageNode = SCNNode(geometry: drainageGeometry.copy() as? SCNGeometry)
                drainageNode.position = SCNVector3(Float(xOffset) + (xOffset < 0 ? -0.86 : 0.86), 0.0, depthPosition)
                trackNode.addChildNode(drainageNode)
                laneMarkerNodes.append(drainageNode)
            }

            for xOffset in [-4.44, 4.44] {
                let rumbleNode = SCNNode(geometry: rumbleGeometry.copy() as? SCNGeometry)
                rumbleNode.position = SCNVector3(Float(xOffset), 0.025, depthPosition)
                trackNode.addChildNode(rumbleNode)
                laneMarkerNodes.append(rumbleNode)

                let shoulderLineNode = SCNNode(geometry: shoulderLineGeometry.copy() as? SCNGeometry)
                shoulderLineNode.position = SCNVector3(Float(xOffset), 0.045, depthPosition)
                trackNode.addChildNode(shoulderLineNode)
                laneMarkerNodes.append(shoulderLineNode)
            }

            for xOffset in [-5.84, 5.84] {
                let edgeLineNode = SCNNode(geometry: edgeLineGeometry.copy() as? SCNGeometry)
                edgeLineNode.position = SCNVector3(Float(xOffset), 0.05, depthPosition)
                trackNode.addChildNode(edgeLineNode)
                laneMarkerNodes.append(edgeLineNode)
            }

            for xOffset in [-5.74, 5.74] {
                for zOffset in [5.8, 1.2, -3.4, -8.0] {
                    let catEyeNode = SCNNode(geometry: catEyeGeometry.copy() as? SCNGeometry)
                    catEyeNode.position = SCNVector3(Float(xOffset), 0.06, depthPosition + Float(zOffset))
                    trackNode.addChildNode(catEyeNode)
                    laneMarkerNodes.append(catEyeNode)
                }
            }
        }
    }

    private func buildIndustrialTrack() {
        let floorGeometry = SCNBox(
            width: 13.2,
            height: 0.18,
            length: CGFloat(roadSegmentLength + 0.4),
            chamferRadius: 0.03
        )
        floorGeometry.firstMaterial?.lightingModel = .physicallyBased
        floorGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.16, green: 0.16, blue: 0.15, alpha: 1)
        floorGeometry.firstMaterial?.roughness.contents = 0.98
        floorGeometry.firstMaterial?.metalness.contents = 0.01

        let laneGeometry = SCNBox(
            width: 2.20,
            height: 0.06,
            length: CGFloat(roadSegmentLength + 0.2),
            chamferRadius: 0.02
        )
        laneGeometry.firstMaterial?.lightingModel = .physicallyBased
        laneGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.22, green: 0.20, blue: 0.17, alpha: 1)
        laneGeometry.firstMaterial?.roughness.contents = 0.94
        laneGeometry.firstMaterial?.metalness.contents = 0.02

        let markerGeometry = SCNBox(width: 0.18, height: 0.03, length: 3.2, chamferRadius: 0.01)
        markerGeometry.firstMaterial?.lightingModel = .physicallyBased
        markerGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.92, green: 0.66, blue: 0.18, alpha: 1)
        markerGeometry.firstMaterial?.emission.contents = UIColor(red: 0.36, green: 0.16, blue: 0.04, alpha: 0.42)
        markerGeometry.firstMaterial?.roughness.contents = 0.44

        populateTrack(
            floorGeometry: floorGeometry,
            floorY: -0.03,
            laneGeometry: laneGeometry,
            laneY: 0.03,
            markerY: 0.06,
            markerZOffset: 0
        ) { _, depthPosition in
            let markerNode = SCNNode(geometry: markerGeometry.copy() as? SCNGeometry)
            markerNode.position = SCNVector3(0, 0.06, depthPosition)
            return markerNode
        }
    }

    private func buildNeonTrack() {
        let floorGeometry = SCNBox(
            width: 12.0,
            height: 0.16,
            length: CGFloat(roadSegmentLength + 0.3),
            chamferRadius: 0.06
        )
        floorGeometry.firstMaterial?.lightingModel = .physicallyBased
        floorGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.05, green: 0.04, blue: 0.10, alpha: 1)
        floorGeometry.firstMaterial?.roughness.contents = 0.82
        floorGeometry.firstMaterial?.metalness.contents = 0.12
        floorGeometry.firstMaterial?.emission.contents = UIColor(red: 0.02, green: 0.04, blue: 0.10, alpha: 0.22)

        let laneGeometry = SCNBox(
            width: 2.16,
            height: 0.08,
            length: CGFloat(roadSegmentLength + 0.2),
            chamferRadius: 0.04
        )
        laneGeometry.firstMaterial?.lightingModel = .physicallyBased
        laneGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.10, green: 0.06, blue: 0.18, alpha: 1)
        laneGeometry.firstMaterial?.roughness.contents = 0.70
        laneGeometry.firstMaterial?.metalness.contents = 0.18

        let markerGeometry = SCNBox(width: 0.10, height: 0.03, length: 5.8, chamferRadius: 0.01)
        markerGeometry.firstMaterial?.lightingModel = .physicallyBased
        markerGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.20, green: 0.92, blue: 1.0, alpha: 1)
        markerGeometry.firstMaterial?.emission.contents = UIColor(red: 0.12, green: 0.62, blue: 1.0, alpha: 0.88)
        markerGeometry.firstMaterial?.roughness.contents = 0.24
        markerGeometry.firstMaterial?.metalness.contents = 0.08

        populateTrack(
            floorGeometry: floorGeometry,
            floorY: -0.02,
            laneGeometry: laneGeometry,
            laneY: 0.04,
            markerY: 0.10,
            markerZOffset: 0
        ) { _, depthPosition in
            let markerNode = SCNNode(geometry: markerGeometry.copy() as? SCNGeometry)
            markerNode.position = SCNVector3(0, 0.10, depthPosition)
            return markerNode
        }
    }

    private func populateTrack(
        floorGeometry: SCNGeometry,
        floorY: Float,
        laneGeometry: SCNGeometry,
        laneY: Float,
        markerY: Float,
        markerZOffset: Float,
        markerFactory: (_ laneX: Float, _ depthPosition: Float) -> SCNNode
    ) {
        currentTrackFloorY = floorY
        currentTrackLaneY = laneY
        currentTrackSurfaceY = laneY + laneGeometry.boundingBox.max.y
        currentTrackMarkerY = markerY
        currentTrackMarkerZOffset = markerZOffset

        for segmentIndex in 0..<roadSegmentCount {
            let depthPosition = -Float(segmentIndex) * roadSegmentLength

            let floorNode = SCNNode(geometry: floorGeometry.copy() as? SCNGeometry)
            floorNode.position = SCNVector3(0, floorY, depthPosition)
            trackNode.addChildNode(floorNode)
            floorSegmentNodes.append(floorNode)

            for laneX in lanePositions {
                let laneNode = SCNNode(geometry: laneGeometry.copy() as? SCNGeometry)
                laneNode.position = SCNVector3(laneX, laneY, depthPosition)
                trackNode.addChildNode(laneNode)
                laneSegmentNodes.append(laneNode)
            }

            for dividerX in laneDividerPositions {
                let markerNode = markerFactory(dividerX, depthPosition)
                markerNode.position.x = dividerX
                markerNode.position.y = markerY
                trackNode.addChildNode(markerNode)
                laneMarkerNodes.append(markerNode)
            }
        }
    }

    private func populateSideProps(with moduleFactory: (Int) -> SCNNode) {
        for index in 0..<tunnelModuleCount {
            let moduleNode = moduleFactory(index)
            moduleNode.position = SCNVector3(0, 0, -tunnelLeadOffset - Float(index) * tunnelModuleSpacing)
            sidePropsNode.addChildNode(moduleNode)
            sidePropNodes.append(moduleNode)
            sidePropSequenceIndices.append(index)
        }
    }

    private func makeMetroModule(index: Int) -> SCNNode {
        let moduleNode = SCNNode()

        let ceilingGeometry = SCNBox(
            width: 13.6,
            height: 0.42,
            length: CGFloat(tunnelModuleSpacing - 5.2),
            chamferRadius: 0.06
        )
        ceilingGeometry.firstMaterial?.lightingModel = .physicallyBased
        ceilingGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.05, green: 0.06, blue: 0.08, alpha: 1)
        ceilingGeometry.firstMaterial?.roughness.contents = 1.0

        let warningStripGeometry = SCNBox(width: 13.4, height: 0.05, length: 0.22, chamferRadius: 0.02)
        warningStripGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.45, green: 0.10, blue: 0.10, alpha: 1)
        warningStripGeometry.firstMaterial?.emission.contents = UIColor(red: 0.20, green: 0.04, blue: 0.04, alpha: 0.38)

        let leftWall = makeTunnelWallNode(mirrored: false)
        leftWall.position = SCNVector3(-tunnelSideX, 0, 0)
        moduleNode.addChildNode(leftWall)

        let rightWall = makeTunnelWallNode(mirrored: true)
        rightWall.position = SCNVector3(tunnelSideX, 0, 0)
        moduleNode.addChildNode(rightWall)

        let ceilingNode = SCNNode(geometry: ceilingGeometry)
        ceilingNode.position = SCNVector3(0, 8.4, -2.4)
        moduleNode.addChildNode(ceilingNode)

        let warningFrontNode = SCNNode(geometry: warningStripGeometry.copy() as? SCNGeometry)
        warningFrontNode.position = SCNVector3(0, 8.08, 0.8)
        moduleNode.addChildNode(warningFrontNode)

        let warningBackNode = SCNNode(geometry: warningStripGeometry.copy() as? SCNGeometry)
        warningBackNode.position = SCNVector3(0, 8.08, -5.0)
        moduleNode.addChildNode(warningBackNode)

        let leftLight = makeTunnelLightNode()
        leftLight.position = SCNVector3(-4.2, 6.4, -2.0)
        moduleNode.addChildNode(leftLight)

        let rightLight = makeTunnelLightNode()
        rightLight.position = SCNVector3(4.2, 6.4, -2.0)
        moduleNode.addChildNode(rightLight)

        if index % 3 == 0 {
            let atmNode = makeATMNode()
            atmNode.position = SCNVector3(-5.15, 0, -2.3)
            moduleNode.addChildNode(atmNode)
        } else if index % 3 == 1 {
            let clutterNode = makeDecorDumpsterNode()
            clutterNode.position = SCNVector3(5.25, 0, 2.4)
            moduleNode.addChildNode(clutterNode)
        }

        return moduleNode
    }

    private func makeNightHighwayModule(index: Int) -> SCNNode {
        let moduleNode = SCNNode()
        configureNightHighwayModule(moduleNode, sequenceIndex: index)
        return moduleNode
    }

    private func configureNightHighwayModule(
        _ moduleNode: SCNNode,
        sequenceIndex: Int,
        forceGantry: Bool = false
    ) {
        moduleNode.childNodes.forEach { $0.removeFromParentNode() }

        let variant = sequenceIndex % 4

        let leftGrassStrip = makeRoadsideGrassStripNode(length: tunnelModuleSpacing)
        leftGrassStrip.position = SCNVector3(-12.0, 0, -tunnelModuleSpacing * 0.5)
        moduleNode.addChildNode(leftGrassStrip)

        let rightGrassStrip = makeRoadsideGrassStripNode(length: tunnelModuleSpacing)
        rightGrassStrip.position = SCNVector3(12.0, 0, -tunnelModuleSpacing * 0.5)
        moduleNode.addChildNode(rightGrassStrip)

        let leftBarrier = makeHighwayBarrierNode()
        leftBarrier.position = SCNVector3(-6.45, 0.5, -3.6)
        moduleNode.addChildNode(leftBarrier)

        let rightBarrier = makeHighwayBarrierNode()
        rightBarrier.position = SCNVector3(6.45, 0.5, -3.6)
        moduleNode.addChildNode(rightBarrier)

        let leftTreeCluster = makeRoadsideTreeClusterNode(seed: sequenceIndex * 2)
        leftTreeCluster.position = SCNVector3(-12.1, 0, -1.6)
        moduleNode.addChildNode(leftTreeCluster)

        let rightTreeCluster = makeRoadsideTreeClusterNode(seed: sequenceIndex * 2 + 1)
        rightTreeCluster.position = SCNVector3(12.3, 0, -4.2)
        moduleNode.addChildNode(rightTreeCluster)

        let gantryNode = makeAutobahnGantryNode()
        gantryNode.name = "autobahnGantry"
        gantryNode.position = SCNVector3(0, 0, autobahnGantryLocalZ)
        gantryNode.isHidden = !(forceGantry || sequenceIndex == 0)
        moduleNode.addChildNode(gantryNode)

        switch variant {
        case 0:
            break
        case 1:
            let lightNode = makeStreetLightNode(
                poleColor: UIColor(red: 0.38, green: 0.40, blue: 0.42, alpha: 1),
                glowColor: UIColor(red: 0.98, green: 0.92, blue: 0.80, alpha: 1)
            )
            lightNode.position = SCNVector3(7.3, 0, -2.8)
            lightNode.eulerAngles = SCNVector3(0, Float.pi / 2, 0)
            moduleNode.addChildNode(lightNode)
        case 2:
            break
        case 3:
            let lightNode = makeStreetLightNode(
                poleColor: UIColor(red: 0.36, green: 0.38, blue: 0.40, alpha: 1),
                glowColor: UIColor(red: 0.97, green: 0.90, blue: 0.76, alpha: 1)
            )
            lightNode.position = SCNVector3(-7.2, 0, -1.8)
            lightNode.eulerAngles = SCNVector3(0, -Float.pi / 2, 0)
            moduleNode.addChildNode(lightNode)
        default:
            break
        }
    }

    private func makeIndustrialModule(index: Int) -> SCNNode {
        let moduleNode = SCNNode()

        let leftFence = makeFencePanelNode()
        leftFence.position = SCNVector3(-5.9, 1.3, -1.8)
        moduleNode.addChildNode(leftFence)

        let rightFence = makeFencePanelNode()
        rightFence.position = SCNVector3(5.9, 1.3, -1.8)
        rightFence.eulerAngles = SCNVector3(0, Float.pi, 0)
        moduleNode.addChildNode(rightFence)

        let leftContainer = makeShippingContainerNode(
            color: UIColor(red: 0.54, green: 0.28, blue: 0.12, alpha: 1),
            accentColor: UIColor(red: 0.18, green: 0.16, blue: 0.14, alpha: 1)
        )
        leftContainer.position = SCNVector3(-9.0, 0.85, -3.2)
        moduleNode.addChildNode(leftContainer)

        let rightContainer = makeShippingContainerNode(
            color: UIColor(red: 0.34, green: 0.38, blue: 0.24, alpha: 1),
            accentColor: UIColor(red: 0.16, green: 0.18, blue: 0.14, alpha: 1)
        )
        rightContainer.position = SCNVector3(9.0, 0.85, -4.4)
        moduleNode.addChildNode(rightContainer)

        let beaconNode = makeHazardBeaconNode()
        beaconNode.position = SCNVector3(index % 2 == 0 ? -4.8 : 4.8, 0, 1.4)
        moduleNode.addChildNode(beaconNode)

        if index % 2 == 0 {
            let barrierNode = makeBarrierClusterNode()
            barrierNode.position = SCNVector3(-5.2, 0, 1.8)
            moduleNode.addChildNode(barrierNode)
        } else {
            let clutterNode = makeDecorDumpsterNode()
            clutterNode.position = SCNVector3(5.1, 0, 2.2)
            moduleNode.addChildNode(clutterNode)
        }

        return moduleNode
    }

    private func makeNeonModule(index: Int) -> SCNNode {
        let moduleNode = SCNNode()

        let archNode = makeNeonArchNode()
        archNode.position = SCNVector3(0, 0, -2.0)
        moduleNode.addChildNode(archNode)

        let leftPillar = makeNeonPillarNode(
            frameColor: UIColor(red: 0.16, green: 0.14, blue: 0.24, alpha: 1),
            glowColor: UIColor(red: 0.18, green: 0.86, blue: 1.0, alpha: 1)
        )
        leftPillar.position = SCNVector3(-5.6, 0, -2.1)
        moduleNode.addChildNode(leftPillar)

        let rightPillar = makeNeonPillarNode(
            frameColor: UIColor(red: 0.16, green: 0.14, blue: 0.24, alpha: 1),
            glowColor: UIColor(red: 1.0, green: 0.18, blue: 0.72, alpha: 1)
        )
        rightPillar.position = SCNVector3(5.6, 0, -2.1)
        moduleNode.addChildNode(rightPillar)

        let leftPanel = makeBillboardNode(
            frameColor: UIColor(red: 0.18, green: 0.18, blue: 0.26, alpha: 1),
            panelColor: UIColor(red: 0.10, green: 0.12, blue: 0.20, alpha: 1),
            glowColor: index % 2 == 0
                ? UIColor(red: 0.18, green: 0.86, blue: 1.0, alpha: 0.76)
                : UIColor(red: 1.0, green: 0.22, blue: 0.74, alpha: 0.76)
        )
        leftPanel.position = SCNVector3(-8.6, 0, 1.2)
        moduleNode.addChildNode(leftPanel)

        let rightPanel = makeBillboardNode(
            frameColor: UIColor(red: 0.18, green: 0.18, blue: 0.26, alpha: 1),
            panelColor: UIColor(red: 0.10, green: 0.12, blue: 0.20, alpha: 1),
            glowColor: index % 2 == 0
                ? UIColor(red: 1.0, green: 0.22, blue: 0.74, alpha: 0.76)
                : UIColor(red: 0.18, green: 0.86, blue: 1.0, alpha: 0.76)
        )
        rightPanel.position = SCNVector3(8.6, 0, -5.0)
        moduleNode.addChildNode(rightPanel)

        return moduleNode
    }

    private func makeAmbientLightNode(intensity: CGFloat, color: UIColor) -> SCNNode {
        let lightNode = SCNNode()
        let light = SCNLight()
        light.type = .ambient
        light.intensity = intensity
        light.color = color
        lightNode.light = light
        return lightNode
    }

    private func makeDirectionalLightNode(
        intensity: CGFloat,
        color: UIColor,
        position: SCNVector3,
        eulerAngles: SCNVector3
    ) -> SCNNode {
        let lightNode = SCNNode()
        let light = SCNLight()
        light.type = .directional
        light.intensity = intensity
        light.color = color
        lightNode.light = light
        lightNode.position = position
        lightNode.eulerAngles = eulerAngles
        return lightNode
    }

    private func makeOmniLightNode(intensity: CGFloat, color: UIColor, position: SCNVector3) -> SCNNode {
        let lightNode = SCNNode()
        let light = SCNLight()
        light.type = .omni
        light.intensity = intensity
        light.color = color
        lightNode.light = light
        lightNode.position = position
        return lightNode
    }

    private func buildPlayer() {
        exhaustSmokeNode?.removeFromParentNode()
        exhaustSmokeNode = nil
        exhaustSmokeSystem = nil
        usesVehiclePlayer = false
        playerBodyRestY = 0.28

        playerBodyNode.position = SCNVector3(0, playerBodyRestY, 0)
        playerHeadNode.position = SCNVector3Zero

        playerBodyNode.geometry = nil
        playerHeadNode.geometry = nil

        for childNode in playerBodyNode.childNodes {
            childNode.removeFromParentNode()
        }
        for childNode in playerHeadNode.childNodes {
            childNode.removeFromParentNode()
        }

        if configureVehiclePlayer() {
            playerBodyRestY = vehicleRoadRestY
            playerBodyNode.position.y = playerBodyRestY
        } else {
            let fallbackCarNode = makePrimitiveCarNode(color: UIColor(red: 0.58, green: 0.08, blue: 0.08, alpha: 1))
            fallbackCarNode.position = SCNVector3Zero
            playerBodyNode.addChildNode(fallbackCarNode)
        }

        playerRootNode.addChildNode(playerBodyNode)
        playerRootNode.addChildNode(playerHeadNode)
        if usesVehiclePlayer {
            addExhaustSmoke()
        }
        playerRootNode.position = SCNVector3(lanePositions[currentLaneIndex], playerGroundY, playerZ)
        worldNode.addChildNode(playerRootNode)
    }

    private func updateTrack(deltaTime: TimeInterval) {
        let movement = effectiveWorldMotionSpeed(for: currentForwardSpeed) * Float(deltaTime)
        let totalTrackLength = roadSegmentLength * Float(roadSegmentCount)

        for node in floorSegmentNodes {
            node.position.z += movement
            if node.position.z > roadSegmentLength {
                node.position.z -= totalTrackLength
            }
        }

        for node in laneSegmentNodes {
            node.position.z += movement
            if node.position.z > roadSegmentLength {
                node.position.z -= totalTrackLength
            }
        }

        for node in laneMarkerNodes {
            node.position.z += movement * 1.02
            if node.position.z > roadSegmentLength {
                node.position.z -= totalTrackLength
            }
        }
    }

    private func updateSideProps(deltaTime: TimeInterval) {
        let movement = effectiveWorldMotionSpeed(for: currentForwardSpeed) * Float(deltaTime) * 0.94
        let totalDepth = tunnelModuleSpacing * Float(max(sidePropNodes.count, 1))

        for node in sidePropNodes {
            node.position.z += movement
            if node.position.z > tunnelModuleSpacing - tunnelLeadOffset {
                node.position.z -= totalDepth

                guard currentDriveEnvironment == .nightHighway else {
                    continue
                }

                setAutobahnGantryVisibility(node, isVisible: shouldAssignAutobahnGantry(to: node))
            }
        }
    }

    private func setAutobahnGantryVisibility(_ moduleNode: SCNNode, isVisible: Bool) {
        moduleNode.childNode(withName: "autobahnGantry", recursively: false)?.isHidden = !isVisible
    }

    private func shouldAssignAutobahnGantry(to moduleNode: SCNNode) -> Bool {
        let predictedDistance = currentDistance + estimatedDisplayedMetersUntilSidePropFeatureReachesPlayer(
            moduleNode,
            featureLocalZ: autobahnGantryLocalZ
        )

        guard predictedDistance >= nextAutobahnGantryDistance else {
            return false
        }

        nextAutobahnGantryDistance += autobahnGantryIntervalMeters
        return true
    }

    private func estimatedDisplayedMetersUntilSidePropFeatureReachesPlayer(
        _ moduleNode: SCNNode,
        featureLocalZ: Float
    ) -> Int {
        let worldMotionSpeed = effectiveWorldMotionSpeed(for: currentForwardSpeed)
        let speedProgressMultiplier = max(0.70, min(worldMotionSpeed / 18.0, 1.85))
        let displayedMetersPerSidePropUnit = speedProgressMultiplier / 0.94
        let remainingUnits = max(0, -(moduleNode.position.z + featureLocalZ))
        return Int(round(remainingUnits * displayedMetersPerSidePropUnit))
    }

    private func updateObstacles(deltaTime: TimeInterval) {
        let movement = effectiveWorldMotionSpeed(for: currentForwardSpeed) * Float(deltaTime)
        var remainingObstacles: [ActiveObstacle] = []
        let playerZ = playerRootNode.presentation.position.z

        for var obstacle in activeObstacles {
            obstacle.node.position.z += movement

            if !obstacle.hasRegisteredOvertake,
               obstacle.node.position.z > playerZ + obstacle.collisionDistance {
                obstacle.hasRegisteredOvertake = true
                DispatchQueue.main.async { [weak self] in
                    self?.onVehicleOvertake?()
                }
            }

            if obstacle.node.position.z <= obstacleRemoveZ {
                remainingObstacles.append(obstacle)
            } else {
                obstacle.node.removeFromParentNode()
            }
        }

        activeObstacles = remainingObstacles
    }

    private func updateCamera() {
        let playerX = playerRootNode.presentation.position.x
        let desiredCameraX = playerX * 0.24
        cameraNode.position.x += (desiredCameraX - cameraNode.position.x) * 0.08
    }

    private func detectCollisions() {
        let playerPosition = playerRootNode.presentation.position
        let playerCollisionHalfWidth = currentVehicleTuning.collisionHalfWidth

        for obstacle in activeObstacles {
            let obstaclePosition = obstacle.node.presentation.position
            if abs(obstaclePosition.z - playerPosition.z) < obstacle.collisionDistance,
               abs(obstaclePosition.x - playerPosition.x) < playerCollisionHalfWidth + obstacle.collisionHalfWidth {
                triggerGameOver()
                return
            }
        }
    }

    private func updateVehicleHandling(deltaTime: TimeInterval) {
        guard usesVehiclePlayer else {
            return
        }

        let dt = Float(deltaTime)
        let tuning = currentVehicleTuning
        let speedRange = max(tuning.maxForwardSpeed - tuning.baseForwardSpeed, 0.01)
        let speedRatio = min(max((currentForwardSpeed - tuning.baseForwardSpeed) / speedRange, 0), 1)
        let gripPenalty = 0.12 + (1 - tuning.highSpeedGrip) * 0.85
        let responsiveness = max(0.30, 1 - speedRatio * gripPenalty)
        let springStrength = tuning.handlingSpring * responsiveness
        let damping = tuning.handlingDamping
        let maxLateralSpeed = max(
            3.1,
            tuning.maxLateralSpeed - speedRatio * (1.2 + (1 - tuning.highSpeedGrip) * 2.4)
        )

        let laneError = playerTargetLaneX - playerRootNode.position.x
        let lateralAcceleration = laneError * springStrength - playerLateralVelocity * damping
        playerLateralVelocity += lateralAcceleration * dt
        playerLateralVelocity = max(-maxLateralSpeed, min(maxLateralSpeed, playerLateralVelocity))

        playerRootNode.position.x += playerLateralVelocity * dt
        if abs(laneError) < 0.02, abs(playerLateralVelocity) < 0.03 {
            playerRootNode.position.x = playerTargetLaneX
            playerLateralVelocity = 0
        }

        let steerRecovery = min(dt * tuning.steerRecovery, 1)
        playerSteerInput += (0 - playerSteerInput) * steerRecovery

        let targetYaw = max(
            -0.24,
            min(0.24, -playerLateralVelocity * tuning.bodyYawFactor - playerSteerInput * (tuning.bodyYawFactor * 2.3))
        )
        let targetRoll = max(
            -0.18,
            min(0.18, playerLateralVelocity * tuning.bodyRollFactor + playerSteerInput * (tuning.bodyRollFactor * 2.3))
        )
        let bodyBlend = min(dt * (4.6 + tuning.highSpeedGrip * 4.8), 1)
        vehicleBodyYaw += (targetYaw - vehicleBodyYaw) * bodyBlend
        vehicleBodyRoll += (targetRoll - vehicleBodyRoll) * bodyBlend

        let suspensionBob = sin(distanceTravelled * 0.48) * (0.010 + speedRatio * (0.010 + (1 - tuning.highSpeedGrip) * 0.016))
        let lateralLoad = min(abs(playerLateralVelocity) * (0.010 + (1 - tuning.highSpeedGrip) * 0.008), 0.07)
        playerBodyNode.position.y = playerBodyRestY + suspensionBob - lateralLoad
        playerBodyNode.eulerAngles = SCNVector3(-0.02 - speedRatio * 0.01, vehicleBodyYaw, vehicleBodyRoll)

        let maneuverIntensity = min(abs(playerLateralVelocity) / max(maxLateralSpeed, 0.01), 1)
        updateExhaustSmoke(maneuverIntensity: maneuverIntensity)
    }

    private func effectiveWorldMotionSpeed(for forwardSpeed: Float) -> Float {
        let globalSpeedRatio = min(max((forwardSpeed - 14.0) / 18.0, 0), 1)
        let motionMultiplier = 0.78 + globalSpeedRatio * 0.38
        return forwardSpeed * motionMultiplier
    }

    private func speedDisplayValue(for forwardSpeed: Float) -> Int {
        Int((effectiveWorldMotionSpeed(for: forwardSpeed) * 5.25).rounded())
    }

    private func resetNitroState(notify: Bool) {
        nitroRemainingTime = 0
        currentNitroReportedSeconds = 0

        guard notify else {
            return
        }

        notifyNitroStateChange(isActive: false, remainingSeconds: 0)
    }

    private func notifyNitroStateChange(isActive: Bool, remainingSeconds: Int) {
        DispatchQueue.main.async { [weak self] in
            self?.onNitroStateChange?(isActive, remainingSeconds)
        }
    }

    private func spawnObstacle() {
        let laneIndex = Int.random(in: 0..<lanePositions.count)
        let obstacle = makeObstacleNode()
        obstacle.node.position = SCNVector3(lanePositions[laneIndex], 0, obstacleSpawnZ)
        worldNode.addChildNode(obstacle.node)
        activeObstacles.append(
            ActiveObstacle(
                node: obstacle.node,
                laneIndex: laneIndex,
                collisionHalfWidth: obstacle.collisionHalfWidth,
                collisionDistance: obstacle.collisionDistance,
                hasRegisteredOvertake: false
            )
        )
    }

    private func scheduleNextSpawn() {
        nextSpawnInterval = Double.random(in: 0.82...1.20)
    }

    private func makeObstacleNode() -> (node: SCNNode, collisionHalfWidth: Float, collisionDistance: Float) {
        if let vehicleTemplate = trafficVehicleTemplates.randomElement() {
            let trafficNode = vehicleTemplate.node.clone()
            styleVehicleNode(trafficNode, isPlayer: false)
            trafficNode.scale = trafficCarScale
            trafficNode.position = SCNVector3(0, vehicleRoadRestY, 0)
            trafficNode.eulerAngles = SCNVector3(0, Float.pi, 0)
            return (
                trafficNode,
                vehicleTemplate.collisionHalfWidth,
                vehicleTemplate.collisionDistance
            )
        }

        let fallbackNode = makePrimitiveCarNode(color: UIColor(red: 0.18, green: 0.22, blue: 0.28, alpha: 1))
        fallbackNode.position = SCNVector3(0, vehicleRoadRestY, 0)
        return (fallbackNode, 0, 1.95)
    }

    private func makeTunnelWallNode(mirrored: Bool) -> SCNNode {
        if let corridorWallTemplate {
            let wallNode = corridorWallTemplate.clone()
            wallNode.scale = SCNVector3(0.56, 0.56, 1.02)
            if mirrored {
                wallNode.eulerAngles = SCNVector3(0, Float.pi, 0)
            }
            styleTunnelSurfaceNode(wallNode)
            return wallNode
        }

        let fallbackGeometry = SCNBox(width: 2.1, height: 6.1, length: 12.2, chamferRadius: 0.08)
        fallbackGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.13, blue: 0.15, alpha: 1)
        fallbackGeometry.firstMaterial?.roughness.contents = 1.0
        let fallbackNode = SCNNode(geometry: fallbackGeometry)
        if mirrored {
            fallbackNode.eulerAngles = SCNVector3(0, Float.pi, 0)
        }
        return fallbackNode
    }

    private func makeATMNode() -> SCNNode {
        if let atmTemplate {
            let containerNode = SCNNode()
            let atmNode = atmTemplate.clone()
            atmNode.scale = SCNVector3(1.28, 1.28, 1.28)
            atmNode.position = SCNVector3(0, 1.16, 0)
            styleATMNode(atmNode)
            containerNode.addChildNode(atmNode)
            return containerNode
        }

        let fallbackGeometry = SCNBox(width: 0.9, height: 2.8, length: 1.1, chamferRadius: 0.08)
        fallbackGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.16, green: 0.16, blue: 0.18, alpha: 1)
        let fallbackNode = SCNNode(geometry: fallbackGeometry)
        fallbackNode.position = SCNVector3(0, 1.4, 0)
        return fallbackNode
    }

    private func makeDecorDumpsterNode() -> SCNNode {
        if let dumpsterTemplate {
            let dumpsterNode = dumpsterTemplate.clone()
            styleClutterNode(dumpsterNode, emissionBoost: nil)
            dumpsterNode.scale = SCNVector3(1.95, 1.95, 1.95)
            dumpsterNode.eulerAngles = SCNVector3(0, -Float.pi / 3, 0)
            return dumpsterNode
        }

        let fallbackGeometry = SCNBox(width: 1.2, height: 0.85, length: 0.8, chamferRadius: 0.08)
        fallbackGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.18, green: 0.20, blue: 0.18, alpha: 1)
        let fallbackNode = SCNNode(geometry: fallbackGeometry)
        fallbackNode.position = SCNVector3(0, 0.42, 0)
        return fallbackNode
    }

    private func makeTunnelLightNode() -> SCNNode {
        let containerNode = SCNNode()

        if let lightFixtureTemplate {
            let fixtureNode = lightFixtureTemplate.clone()
            fixtureNode.scale = SCNVector3(2.15, 2.15, 2.15)
            styleLightFixtureNode(fixtureNode)
            containerNode.addChildNode(fixtureNode)
        } else {
            let fallbackGeometry = SCNCylinder(radius: 0.1, height: 1.3)
            fallbackGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.18, green: 0.18, blue: 0.20, alpha: 1)
            let fallbackNode = SCNNode(geometry: fallbackGeometry)
            fallbackNode.position = SCNVector3(0, 0.65, 0)
            containerNode.addChildNode(fallbackNode)
        }

        let glowNode = SCNNode(geometry: SCNSphere(radius: 0.12))
        glowNode.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.92, green: 0.86, blue: 0.72, alpha: 1)
        glowNode.geometry?.firstMaterial?.emission.contents = UIColor(red: 0.72, green: 0.62, blue: 0.44, alpha: 0.8)
        glowNode.position = SCNVector3(0, 0.22, -0.1)
        containerNode.addChildNode(glowNode)

        let lightNode = SCNNode()
        let light = SCNLight()
        light.type = .omni
        light.intensity = 240
        light.color = UIColor(red: 1.0, green: 0.93, blue: 0.76, alpha: 1)
        light.attenuationStartDistance = 2
        light.attenuationEndDistance = 13
        lightNode.light = light
        lightNode.position = SCNVector3(0, 0.22, -0.1)
        containerNode.addChildNode(lightNode)

        return containerNode
    }

    private func loadImportedNode(resource: String, subdirectory: String) -> SCNNode? {
        let supportedExtensions = ["obj", "dae"]
        let resourceURL = supportedExtensions.lazy.compactMap { fileExtension in
            Bundle.main.url(forResource: resource, withExtension: fileExtension, subdirectory: subdirectory) ??
            Bundle.main.url(forResource: resource, withExtension: fileExtension)
        }.first

        guard let url = resourceURL,
              let scene = try? SCNScene(url: url, options: nil) else {
            return nil
        }

        let containerNode = SCNNode()
        for childNode in scene.rootNode.childNodes {
            containerNode.addChildNode(childNode.clone())
        }

        return containerNode
    }

    private func loadImportedVehicleNode(resource: String, subdirectory: String) -> SCNNode? {
        guard let importedNode = loadImportedNode(resource: resource, subdirectory: subdirectory) else {
            return nil
        }

        let wrapperNode = SCNNode()
        importedNode.scale = SCNVector3(
            importedVehicleTemplateScale,
            importedVehicleTemplateScale,
            importedVehicleTemplateScale
        )
        wrapperNode.addChildNode(importedNode)
        return wrapperNode
    }

    private func configureImportedRoadsideTreeMaterials(_ node: SCNNode) {
        node.enumerateChildNodes { childNode, _ in
            guard let geometry = childNode.geometry else {
                return
            }

            for material in geometry.materials {
                let materialName = material.name?.lowercased() ?? ""
                let isFoliageMaterial =
                    materialName.contains("leaf") ||
                    materialName.contains("green") ||
                    materialName == "mat11"

                material.lightingModel = .physicallyBased
                material.metalness.contents = 0.0
                material.roughness.contents = isFoliageMaterial ? 0.9 : 0.97
                material.isDoubleSided = isFoliageMaterial
            }
        }
    }

    private func makeImportedRoadsideTreeNode(template: SCNNode, targetHeight: Float) -> SCNNode {
        let containerNode = SCNNode()
        let importedNode = template.clone()
        let (minimumBounds, maximumBounds) = template.boundingBox
        let height = max(maximumBounds.y - minimumBounds.y, 0.001)
        let uniformScale = targetHeight / height
        let centerX = (minimumBounds.x + maximumBounds.x) * 0.5
        let centerZ = (minimumBounds.z + maximumBounds.z) * 0.5

        importedNode.scale = SCNVector3(uniformScale, uniformScale, uniformScale)
        importedNode.position = SCNVector3(
            -centerX * uniformScale,
            -minimumBounds.y * uniformScale,
            -centerZ * uniformScale
        )
        containerNode.addChildNode(importedNode)
        return containerNode
    }

    private func makeHighwayBarrierNode() -> SCNNode {
        let containerNode = SCNNode()

        let railGeometry = SCNBox(width: 0.14, height: 0.14, length: CGFloat(tunnelModuleSpacing + 0.4), chamferRadius: 0.01)
        railGeometry.firstMaterial?.lightingModel = .physicallyBased
        railGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.68, green: 0.72, blue: 0.78, alpha: 1)
        railGeometry.firstMaterial?.roughness.contents = 0.42
        railGeometry.firstMaterial?.metalness.contents = 0.42

        let postGeometry = SCNBox(width: 0.10, height: 0.90, length: 0.10, chamferRadius: 0.01)
        postGeometry.firstMaterial?.lightingModel = .physicallyBased
        postGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.42, green: 0.44, blue: 0.48, alpha: 1)
        postGeometry.firstMaterial?.roughness.contents = 0.68
        postGeometry.firstMaterial?.metalness.contents = 0.26

        for yOffset in [0.22, 0.46] {
            let railNode = SCNNode(geometry: railGeometry.copy() as? SCNGeometry)
            railNode.position = SCNVector3(0, Float(yOffset), -2.0)
            containerNode.addChildNode(railNode)
        }

        for index in 0..<4 {
            let postNode = SCNNode(geometry: postGeometry.copy() as? SCNGeometry)
            postNode.position = SCNVector3(0, 0.42, Float(index) * -3.2 + 2.8)
            containerNode.addChildNode(postNode)
        }

        let reflectorGeometry = SCNBox(width: 0.06, height: 0.10, length: 0.14, chamferRadius: 0.01)
        reflectorGeometry.firstMaterial?.lightingModel = .physicallyBased
        reflectorGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.96, green: 0.88, blue: 0.26, alpha: 1)
        reflectorGeometry.firstMaterial?.emission.contents = UIColor(red: 0.34, green: 0.18, blue: 0.02, alpha: 0.32)

        for zOffset in [2.2, -1.2, -4.6] {
            let reflectorNode = SCNNode(geometry: reflectorGeometry.copy() as? SCNGeometry)
            reflectorNode.position = SCNVector3(0.09, 0.52, Float(zOffset))
            containerNode.addChildNode(reflectorNode)
        }

        return containerNode
    }

    private func makeStreetLightNode(poleColor: UIColor, glowColor: UIColor) -> SCNNode {
        let containerNode = SCNNode()

        let baseGeometry = SCNCylinder(radius: 0.16, height: 0.16)
        baseGeometry.firstMaterial?.lightingModel = .physicallyBased
        baseGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.30, green: 0.31, blue: 0.32, alpha: 1)
        baseGeometry.firstMaterial?.roughness.contents = 0.92
        let baseNode = SCNNode(geometry: baseGeometry)
        baseNode.position = SCNVector3(0, 0.08, 0)
        containerNode.addChildNode(baseNode)

        let poleGeometry = SCNCylinder(radius: 0.07, height: 6.6)
        poleGeometry.firstMaterial?.lightingModel = .physicallyBased
        poleGeometry.firstMaterial?.diffuse.contents = poleColor
        poleGeometry.firstMaterial?.roughness.contents = 0.82
        poleGeometry.firstMaterial?.metalness.contents = 0.22
        let poleNode = SCNNode(geometry: poleGeometry)
        poleNode.position = SCNVector3(0, 3.38, 0)
        containerNode.addChildNode(poleNode)

        let neckGeometry = SCNCylinder(radius: 0.045, height: 0.82)
        neckGeometry.firstMaterial?.lightingModel = .physicallyBased
        neckGeometry.firstMaterial?.diffuse.contents = poleColor
        neckGeometry.firstMaterial?.roughness.contents = 0.76
        neckGeometry.firstMaterial?.metalness.contents = 0.20
        let neckNode = SCNNode(geometry: neckGeometry)
        neckNode.position = SCNVector3(0, 6.34, -0.18)
        neckNode.eulerAngles = SCNVector3(-0.30, 0, 0)
        containerNode.addChildNode(neckNode)

        let armGeometry = SCNCylinder(radius: 0.04, height: 1.42)
        armGeometry.firstMaterial?.lightingModel = .physicallyBased
        armGeometry.firstMaterial?.diffuse.contents = poleColor
        armGeometry.firstMaterial?.roughness.contents = 0.76
        armGeometry.firstMaterial?.metalness.contents = 0.20
        let armNode = SCNNode(geometry: armGeometry)
        armNode.position = SCNVector3(0, 6.48, -0.92)
        armNode.eulerAngles = SCNVector3(Float.pi / 2 - 0.08, 0, 0)
        containerNode.addChildNode(armNode)

        let lampBodyGeometry = SCNBox(width: 0.20, height: 0.11, length: 0.72, chamferRadius: 0.03)
        lampBodyGeometry.firstMaterial?.lightingModel = .physicallyBased
        lampBodyGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.28, green: 0.30, blue: 0.31, alpha: 1)
        lampBodyGeometry.firstMaterial?.roughness.contents = 0.56
        lampBodyGeometry.firstMaterial?.metalness.contents = 0.18
        let lampBodyNode = SCNNode(geometry: lampBodyGeometry)
        lampBodyNode.position = SCNVector3(0, 6.28, -1.62)
        containerNode.addChildNode(lampBodyNode)

        let lensGeometry = SCNBox(width: 0.14, height: 0.02, length: 0.48, chamferRadius: 0.01)
        lensGeometry.firstMaterial?.lightingModel = .physicallyBased
        lensGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.98, green: 0.98, blue: 0.94, alpha: 1)
        lensGeometry.firstMaterial?.emission.contents = glowColor.withAlphaComponent(0.28)
        lensGeometry.firstMaterial?.roughness.contents = 0.08
        let lensNode = SCNNode(geometry: lensGeometry)
        lensNode.position = SCNVector3(0, 6.215, -1.62)
        containerNode.addChildNode(lensNode)

        let lightNode = SCNNode()
        let light = SCNLight()
        light.type = .omni
        light.intensity = 110
        light.color = glowColor
        light.attenuationStartDistance = 1.5
        light.attenuationEndDistance = 10
        lightNode.light = light
        lightNode.position = SCNVector3(0, 6.10, -1.62)
        containerNode.addChildNode(lightNode)

        return containerNode
    }

    private func makeRoadsideGrassStripNode(length: Float) -> SCNNode {
        let stripGeometry = SCNBox(width: 6.4, height: 0.12, length: CGFloat(length), chamferRadius: 0)
        stripGeometry.firstMaterial?.lightingModel = .physicallyBased
        stripGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.28, green: 0.38, blue: 0.20, alpha: 1)
        stripGeometry.firstMaterial?.roughness.contents = 1.0
        stripGeometry.firstMaterial?.metalness.contents = 0.01
        stripGeometry.firstMaterial?.emission.contents = UIColor(red: 0.02, green: 0.04, blue: 0.02, alpha: 0.08)

        let stripNode = SCNNode(geometry: stripGeometry)
        stripNode.position = SCNVector3(0, 0, 0)
        return stripNode
    }

    private func makeWildlifeFenceNode(length: Float) -> SCNNode {
        let containerNode = SCNNode()

        let meshGeometry = SCNPlane(width: CGFloat(length), height: 1.8)
        let meshMaterial = SCNMaterial()
        meshMaterial.lightingModel = .physicallyBased
        meshMaterial.diffuse.contents = UIColor(red: 0.48, green: 0.52, blue: 0.48, alpha: 0.36)
        meshMaterial.emission.contents = UIColor(red: 0.04, green: 0.06, blue: 0.04, alpha: 0.04)
        meshMaterial.isDoubleSided = true
        meshGeometry.materials = [meshMaterial]

        let meshNode = SCNNode(geometry: meshGeometry)
        meshNode.position = SCNVector3(0, 0.9, 0)
        meshNode.eulerAngles = SCNVector3(0, Float.pi / 2, 0)
        containerNode.addChildNode(meshNode)

        let postGeometry = SCNCylinder(radius: 0.04, height: 2.1)
        postGeometry.firstMaterial?.lightingModel = .physicallyBased
        postGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.38, green: 0.42, blue: 0.38, alpha: 1)
        postGeometry.firstMaterial?.roughness.contents = 0.84
        postGeometry.firstMaterial?.metalness.contents = 0.12

        for zOffset in stride(from: -length * 0.42, through: length * 0.42, by: 1.6) {
            let postNode = SCNNode(geometry: postGeometry.copy() as? SCNGeometry)
            postNode.position = SCNVector3(0, 1.05, zOffset)
            containerNode.addChildNode(postNode)
        }

        return containerNode
    }

    private func makeKilometerMarkerNode(label: String) -> SCNNode {
        let containerNode = SCNNode()

        let postGeometry = SCNBox(width: 0.12, height: 0.92, length: 0.10, chamferRadius: 0.02)
        postGeometry.firstMaterial?.lightingModel = .physicallyBased
        postGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.88, green: 0.90, blue: 0.86, alpha: 1)
        postGeometry.firstMaterial?.roughness.contents = 0.70
        let postNode = SCNNode(geometry: postGeometry)
        postNode.position = SCNVector3(0, 0.46, 0)
        containerNode.addChildNode(postNode)

        let plateGeometry = SCNPlane(width: 0.58, height: 0.24)
        let plateMaterial = SCNMaterial()
        plateMaterial.lightingModel = .physicallyBased
        plateMaterial.diffuse.contents = makeKilometerMarkerImage(label: label)
        plateMaterial.isDoubleSided = true
        plateGeometry.materials = [plateMaterial]

        let plateNode = SCNNode(geometry: plateGeometry)
        plateNode.position = SCNVector3(0.18, 0.78, 0.06)
        containerNode.addChildNode(plateNode)

        return containerNode
    }

    private func makeGuidePostNode(hasEmergencyArrow: Bool = false) -> SCNNode {
        let containerNode = SCNNode()

        let postGeometry = SCNBox(width: 0.14, height: 1.08, length: 0.08, chamferRadius: 0.02)
        postGeometry.firstMaterial?.lightingModel = .physicallyBased
        postGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.92, green: 0.93, blue: 0.90, alpha: 1)
        postGeometry.firstMaterial?.roughness.contents = 0.62
        let postNode = SCNNode(geometry: postGeometry)
        postNode.position = SCNVector3(0, 0.54, 0)
        postNode.eulerAngles = SCNVector3(0, 0, 0.05)
        containerNode.addChildNode(postNode)

        let insertGeometry = SCNBox(width: 0.07, height: 0.46, length: 0.02, chamferRadius: 0.01)
        insertGeometry.firstMaterial?.lightingModel = .physicallyBased
        insertGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.08, green: 0.08, blue: 0.10, alpha: 1)
        insertGeometry.firstMaterial?.roughness.contents = 0.48
        let insertNode = SCNNode(geometry: insertGeometry)
        insertNode.position = SCNVector3(0.04, 0.64, 0.04)
        containerNode.addChildNode(insertNode)

        let upperReflectorGeometry = SCNBox(width: 0.05, height: 0.10, length: 0.03, chamferRadius: 0.01)
        upperReflectorGeometry.firstMaterial?.lightingModel = .physicallyBased
        upperReflectorGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.94, green: 0.96, blue: 0.98, alpha: 1)
        upperReflectorGeometry.firstMaterial?.emission.contents = UIColor(red: 0.22, green: 0.22, blue: 0.20, alpha: 0.22)
        let upperReflectorNode = SCNNode(geometry: upperReflectorGeometry)
        upperReflectorNode.position = SCNVector3(0.04, 0.77, 0.05)
        containerNode.addChildNode(upperReflectorNode)

        let lowerReflectorGeometry = SCNBox(width: 0.05, height: 0.08, length: 0.03, chamferRadius: 0.01)
        lowerReflectorGeometry.firstMaterial?.lightingModel = .physicallyBased
        lowerReflectorGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.84, green: 0.16, blue: 0.12, alpha: 1)
        lowerReflectorGeometry.firstMaterial?.emission.contents = UIColor(red: 0.26, green: 0.04, blue: 0.02, alpha: 0.34)
        let lowerReflectorNode = SCNNode(geometry: lowerReflectorGeometry)
        lowerReflectorNode.position = SCNVector3(0.04, 0.56, 0.05)
        containerNode.addChildNode(lowerReflectorNode)

        if hasEmergencyArrow {
            let markerGeometry = SCNPlane(width: 0.30, height: 0.14)
            let markerMaterial = SCNMaterial()
            markerMaterial.diffuse.contents = emergencyPhoneMarkerImage
            markerMaterial.isDoubleSided = true
            markerMaterial.lightingModel = .physicallyBased
            markerGeometry.materials = [markerMaterial]

            let markerNode = SCNNode(geometry: markerGeometry)
            markerNode.position = SCNVector3(0.22, 0.90, 0.05)
            containerNode.addChildNode(markerNode)
        }

        return containerNode
    }

    private func makeRoadsideTreeClusterNode(seed: Int) -> SCNNode {
        let clusterNode = SCNNode()
        let variant = seed % 3
        let foliageBaseColor: UIColor

        switch variant {
        case 0:
            foliageBaseColor = UIColor(red: 0.18, green: 0.34, blue: 0.18, alpha: 1)
        case 1:
            foliageBaseColor = UIColor(red: 0.22, green: 0.38, blue: 0.20, alpha: 1)
        default:
            foliageBaseColor = UIColor(red: 0.16, green: 0.30, blue: 0.16, alpha: 1)
        }

        let layout: [(Float, Float, Float, RoadsideTreeStyle, Float)] = {
            switch seed % 4 {
            case 0:
                return [
                    (0.0, 1.16, 0.0, .broadleaf, -0.20),
                    (2.4, 1.00, -2.0, .broadleaf, 0.26)
                ]
            case 1:
                return [
                    (0.2, 1.08, -0.3, .broadleaf, 0.18),
                    (-2.3, 0.98, -2.2, .broadleaf, -0.32)
                ]
            case 2:
                return [
                    (0.0, 1.22, 0.0, .broadleaf, 0.14),
                    (2.6, 0.96, -2.6, .broadleaf, -0.10)
                ]
            default:
                return [
                    (0.0, 1.10, 0.0, .broadleaf, -0.16),
                    (-2.4, 1.00, -2.1, .broadleaf, 0.22)
                ]
            }
        }()

        for (xOffset, scale, zOffset, style, yaw) in layout {
            let treeNode = makeRoadsideTreeNode(style: style, scale: scale, foliageColor: foliageBaseColor)
            treeNode.position = SCNVector3(xOffset, 0, zOffset)
            treeNode.eulerAngles = SCNVector3(0, yaw, 0)
            clusterNode.addChildNode(treeNode)
        }

        return clusterNode
    }

    private func makeRoadsideTreeNode(style: RoadsideTreeStyle, scale: Float, foliageColor: UIColor) -> SCNNode {
        switch style {
        case .pine:
            if let template = autobahnPineTreeTemplate {
                return makeImportedRoadsideTreeNode(template: template, targetHeight: 7.2 * scale)
            }
            return makePineTreeNode(scale: scale, foliageColor: foliageColor)
        case .cypress:
            return makeCypressTreeNode(scale: scale, foliageColor: foliageColor)
        case .broadleaf:
            if let template = autobahnBroadleafTreeTemplate {
                return makeImportedRoadsideTreeNode(template: template, targetHeight: 8.4 * scale)
            }
            return makeBroadleafTreeNode(scale: scale, foliageColor: foliageColor)
        }
    }

    private func makePineTreeNode(scale: Float, foliageColor: UIColor) -> SCNNode {
        let treeNode = SCNNode()

        let trunkGeometry = SCNCylinder(radius: CGFloat(0.18 * scale), height: CGFloat(2.8 * scale))
        trunkGeometry.firstMaterial?.lightingModel = .physicallyBased
        trunkGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.34, green: 0.24, blue: 0.12, alpha: 1)
        trunkGeometry.firstMaterial?.roughness.contents = 0.96
        let trunkNode = SCNNode(geometry: trunkGeometry)
        trunkNode.position = SCNVector3(0, 1.4 * scale, 0)
        treeNode.addChildNode(trunkNode)

        let foliageGeometry = SCNCone(topRadius: 0.2 * CGFloat(scale), bottomRadius: 1.45 * CGFloat(scale), height: 3.9 * CGFloat(scale))
        foliageGeometry.firstMaterial?.lightingModel = .physicallyBased
        foliageGeometry.firstMaterial?.diffuse.contents = foliageColor
        foliageGeometry.firstMaterial?.roughness.contents = 0.94
        foliageGeometry.firstMaterial?.metalness.contents = 0.01
        let foliageNode = SCNNode(geometry: foliageGeometry)
        foliageNode.position = SCNVector3(0, 3.9 * scale, 0)
        treeNode.addChildNode(foliageNode)

        return treeNode
    }

    private func makeCypressTreeNode(scale: Float, foliageColor: UIColor) -> SCNNode {
        let treeNode = SCNNode()

        let trunkGeometry = SCNCylinder(radius: CGFloat(0.14 * scale), height: CGFloat(2.5 * scale))
        trunkGeometry.firstMaterial?.lightingModel = .physicallyBased
        trunkGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.30, green: 0.22, blue: 0.12, alpha: 1)
        trunkGeometry.firstMaterial?.roughness.contents = 0.96
        let trunkNode = SCNNode(geometry: trunkGeometry)
        trunkNode.position = SCNVector3(0, 1.2 * scale, 0)
        treeNode.addChildNode(trunkNode)

        let foliageGeometry = SCNCylinder(radius: CGFloat(0.62 * scale), height: CGFloat(4.6 * scale))
        foliageGeometry.firstMaterial?.lightingModel = .physicallyBased
        foliageGeometry.firstMaterial?.diffuse.contents = foliageColor.withAlphaComponent(0.98)
        foliageGeometry.firstMaterial?.roughness.contents = 0.96
        let foliageNode = SCNNode(geometry: foliageGeometry)
        foliageNode.position = SCNVector3(0, 3.5 * scale, 0)
        treeNode.addChildNode(foliageNode)

        return treeNode
    }

    private func makeBroadleafTreeNode(scale: Float, foliageColor: UIColor) -> SCNNode {
        let treeNode = SCNNode()

        let trunkGeometry = SCNCylinder(radius: CGFloat(0.17 * scale), height: CGFloat(2.4 * scale))
        trunkGeometry.firstMaterial?.lightingModel = .physicallyBased
        trunkGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.36, green: 0.24, blue: 0.14, alpha: 1)
        trunkGeometry.firstMaterial?.roughness.contents = 0.95
        let trunkNode = SCNNode(geometry: trunkGeometry)
        trunkNode.position = SCNVector3(0, 1.2 * scale, 0)
        treeNode.addChildNode(trunkNode)

        let canopyGeometry = SCNSphere(radius: CGFloat(1.08 * scale))
        canopyGeometry.firstMaterial?.lightingModel = .physicallyBased
        canopyGeometry.firstMaterial?.diffuse.contents = foliageColor.withAlphaComponent(0.98)
        canopyGeometry.firstMaterial?.roughness.contents = 0.92
        let canopyNode = SCNNode(geometry: canopyGeometry)
        canopyNode.position = SCNVector3(0, 3.1 * scale, 0)
        canopyNode.scale = SCNVector3(1.0, 1.16, 0.92)
        treeNode.addChildNode(canopyNode)

        return treeNode
    }

    private func makeDistantForestLineNode(seed: Int) -> SCNNode {
        let forestNode = SCNNode()
        let baseTint = UIColor(red: 0.20, green: 0.30, blue: 0.20, alpha: 1)
        let layout: [(Float, Float, Float, RoadsideTreeStyle)] = [
            (-2.6, 0.78, 1.0, .broadleaf),
            (0.1, 0.88, -1.5, .broadleaf),
            (2.9, 0.80, -3.8, .broadleaf)
        ]

        for (xOffset, scale, zOffset, style) in layout {
            let treeNode = makeRoadsideTreeNode(style: style, scale: scale, foliageColor: baseTint)
            treeNode.position = SCNVector3(xOffset, 0, zOffset)
            treeNode.opacity = 0.56
            forestNode.addChildNode(treeNode)
        }

        return forestNode
    }

    private func makeAutobahnSignNode(style: AutobahnSignStyle = .direction) -> SCNNode {
        let containerNode = SCNNode()

        let postGeometry = SCNBox(width: 0.14, height: 3.2, length: 0.14, chamferRadius: 0.01)
        postGeometry.firstMaterial?.lightingModel = .physicallyBased
        postGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.54, green: 0.58, blue: 0.60, alpha: 1)
        postGeometry.firstMaterial?.roughness.contents = 0.72
        postGeometry.firstMaterial?.metalness.contents = 0.22

        for xOffset in [-0.9, 0.9] {
            let postNode = SCNNode(geometry: postGeometry.copy() as? SCNGeometry)
            postNode.position = SCNVector3(Float(xOffset), 1.6, 0)
            containerNode.addChildNode(postNode)
        }

        let panelGeometry = SCNBox(width: 3.6, height: 1.8, length: 0.12, chamferRadius: 0.04)
        let panelMaterial = SCNMaterial()
        panelMaterial.lightingModel = .physicallyBased
        panelMaterial.diffuse.contents = signImage(for: style)
        panelMaterial.emission.contents = UIColor(red: 0.08, green: 0.14, blue: 0.22, alpha: 0.16)
        panelMaterial.roughness.contents = 0.34

        let sideMaterial = SCNMaterial()
        sideMaterial.lightingModel = .physicallyBased
        sideMaterial.diffuse.contents = UIColor(red: 0.08, green: 0.26, blue: 0.56, alpha: 1)
        sideMaterial.roughness.contents = 0.50

        panelGeometry.materials = [panelMaterial, sideMaterial, sideMaterial, sideMaterial, sideMaterial, sideMaterial]
        let panelNode = SCNNode(geometry: panelGeometry)
        panelNode.position = SCNVector3(0, 3.3, 0)
        containerNode.addChildNode(panelNode)

        return containerNode
    }

    private func makeAutobahnGantryNode() -> SCNNode {
        let containerNode = SCNNode()

        let postGeometry = SCNBox(width: 0.20, height: 6.4, length: 0.20, chamferRadius: 0.02)
        postGeometry.firstMaterial?.lightingModel = .physicallyBased
        postGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.48, green: 0.50, blue: 0.54, alpha: 1)
        postGeometry.firstMaterial?.roughness.contents = 0.74
        postGeometry.firstMaterial?.metalness.contents = 0.24

        for xOffset in [-5.3, 5.3] {
            let postNode = SCNNode(geometry: postGeometry.copy() as? SCNGeometry)
            postNode.position = SCNVector3(Float(xOffset), 3.2, 0)
            containerNode.addChildNode(postNode)

            let footingGeometry = SCNBox(width: 0.50, height: 0.14, length: 0.50, chamferRadius: 0.03)
            footingGeometry.firstMaterial?.lightingModel = .physicallyBased
            footingGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.42, green: 0.44, blue: 0.46, alpha: 1)
            footingGeometry.firstMaterial?.roughness.contents = 0.94
            let footingNode = SCNNode(geometry: footingGeometry.copy() as? SCNGeometry)
            footingNode.position = SCNVector3(Float(xOffset), 0.07, 0)
            containerNode.addChildNode(footingNode)
        }

        let chordMaterial = SCNMaterial()
        chordMaterial.lightingModel = .physicallyBased
        chordMaterial.diffuse.contents = UIColor(red: 0.54, green: 0.56, blue: 0.60, alpha: 1)
        chordMaterial.roughness.contents = 0.68
        chordMaterial.metalness.contents = 0.20

        let topChordGeometry = SCNBox(width: 11.2, height: 0.10, length: 0.20, chamferRadius: 0.01)
        topChordGeometry.materials = [chordMaterial]
        let topChordNode = SCNNode(geometry: topChordGeometry)
        topChordNode.position = SCNVector3(0, 6.42, 0)
        containerNode.addChildNode(topChordNode)

        let bottomChordGeometry = SCNBox(width: 11.2, height: 0.10, length: 0.20, chamferRadius: 0.01)
        bottomChordGeometry.materials = [chordMaterial]
        let bottomChordNode = SCNNode(geometry: bottomChordGeometry)
        bottomChordNode.position = SCNVector3(0, 6.02, 0)
        containerNode.addChildNode(bottomChordNode)

        let verticalGeometry = SCNBox(width: 0.08, height: 0.40, length: 0.12, chamferRadius: 0.01)
        verticalGeometry.materials = [chordMaterial]
        for xOffset in stride(from: -4.8, through: 4.8, by: 1.6) {
            let verticalNode = SCNNode(geometry: verticalGeometry.copy() as? SCNGeometry)
            verticalNode.position = SCNVector3(Float(xOffset), 6.22, 0)
            containerNode.addChildNode(verticalNode)
        }

        let diagonalGeometry = SCNBox(width: 0.06, height: 0.06, length: 1.74, chamferRadius: 0.01)
        diagonalGeometry.materials = [chordMaterial]
        for xOffset in stride(from: -4.0, through: 4.0, by: 1.6) {
            let risingDiagonal = SCNNode(geometry: diagonalGeometry.copy() as? SCNGeometry)
            risingDiagonal.position = SCNVector3(Float(xOffset), 6.22, 0)
            risingDiagonal.eulerAngles = SCNVector3(0, 0, 0.36)
            containerNode.addChildNode(risingDiagonal)

            let fallingDiagonal = SCNNode(geometry: diagonalGeometry.copy() as? SCNGeometry)
            fallingDiagonal.position = SCNVector3(Float(xOffset), 6.22, 0)
            fallingDiagonal.eulerAngles = SCNVector3(0, 0, -0.36)
            containerNode.addChildNode(fallingDiagonal)
        }

        let supportBraceGeometry = SCNBox(width: 0.08, height: 0.08, length: 1.9, chamferRadius: 0.01)
        supportBraceGeometry.materials = [chordMaterial]
        for xOffset in [-4.6, 4.6] {
            let braceNode = SCNNode(geometry: supportBraceGeometry.copy() as? SCNGeometry)
            braceNode.position = SCNVector3(Float(xOffset), 5.72, 0)
            braceNode.eulerAngles = SCNVector3(0, 0, Float(xOffset < 0 ? -0.64 : 0.64))
            containerNode.addChildNode(braceNode)
        }

        let signStyles: [AutobahnSignStyle] = [.direction, .exit]
        let xOffsets: [Float] = [-2.35, 2.35]
        for (index, xOffset) in xOffsets.enumerated() {
            let signNode = makeOverheadAutobahnSignNode(style: signStyles[index])
            signNode.position = SCNVector3(Float(xOffset), 5.96, 0.14)
            containerNode.addChildNode(signNode)
        }

        return containerNode
    }

    private func makeOverheadAutobahnSignNode(style: AutobahnSignStyle) -> SCNNode {
        let containerNode = SCNNode()

        let panelGeometry = SCNBox(width: 2.55, height: 1.22, length: 0.10, chamferRadius: 0.04)
        let frontMaterial = SCNMaterial()
        frontMaterial.lightingModel = .physicallyBased
        frontMaterial.diffuse.contents = signImage(for: style)
        frontMaterial.emission.contents = UIColor(red: 0.06, green: 0.12, blue: 0.18, alpha: 0.12)
        frontMaterial.roughness.contents = 0.38

        let frameMaterial = SCNMaterial()
        frameMaterial.lightingModel = .physicallyBased
        frameMaterial.diffuse.contents = UIColor(red: 0.10, green: 0.24, blue: 0.52, alpha: 1)
        frameMaterial.roughness.contents = 0.56

        panelGeometry.materials = [frontMaterial, frameMaterial, frameMaterial, frameMaterial, frameMaterial, frameMaterial]
        let panelNode = SCNNode(geometry: panelGeometry)
        panelNode.position = SCNVector3(0, -0.64, 0)
        containerNode.addChildNode(panelNode)

        let hangerGeometry = SCNCylinder(radius: 0.022, height: 0.58)
        hangerGeometry.firstMaterial?.lightingModel = .physicallyBased
        hangerGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.62, green: 0.64, blue: 0.68, alpha: 1)
        hangerGeometry.firstMaterial?.roughness.contents = 0.56
        hangerGeometry.firstMaterial?.metalness.contents = 0.20

        for xOffset in [-0.76, 0.76] {
            let hangerNode = SCNNode(geometry: hangerGeometry.copy() as? SCNGeometry)
            hangerNode.position = SCNVector3(Float(xOffset), -0.20, 0)
            containerNode.addChildNode(hangerNode)
        }

        return containerNode
    }

    private func makeSoundBarrierNode(length: Float, height: Float) -> SCNNode {
        let containerNode = SCNNode()

        let panelGeometry = SCNBox(width: 0.16, height: CGFloat(height), length: CGFloat(length), chamferRadius: 0.02)
        panelGeometry.firstMaterial?.lightingModel = .physicallyBased
        panelGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.40, green: 0.46, blue: 0.40, alpha: 1)
        panelGeometry.firstMaterial?.roughness.contents = 0.92
        panelGeometry.firstMaterial?.metalness.contents = 0.04
        let panelNode = SCNNode(geometry: panelGeometry)
        panelNode.position = SCNVector3(0, height * 0.5, 0)
        containerNode.addChildNode(panelNode)

        let accentGeometry = SCNBox(width: 0.03, height: CGFloat(height - 0.5), length: CGFloat(length - 0.4), chamferRadius: 0.01)
        accentGeometry.firstMaterial?.lightingModel = .physicallyBased
        accentGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.64, green: 0.74, blue: 0.68, alpha: 1)
        accentGeometry.firstMaterial?.emission.contents = UIColor(red: 0.06, green: 0.10, blue: 0.08, alpha: 0.10)

        for xOffset in [-0.10, 0.10] {
            let accentNode = SCNNode(geometry: accentGeometry.copy() as? SCNGeometry)
            accentNode.position = SCNVector3(Float(xOffset), height * 0.5 + 0.1, 0)
            containerNode.addChildNode(accentNode)
        }

        return containerNode
    }

    private func makeEmergencyCallBoxNode() -> SCNNode {
        let containerNode = SCNNode()

        let baseGeometry = SCNBox(width: 0.42, height: 0.12, length: 0.42, chamferRadius: 0.02)
        baseGeometry.firstMaterial?.lightingModel = .physicallyBased
        baseGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.18, green: 0.20, blue: 0.20, alpha: 1)
        baseGeometry.firstMaterial?.roughness.contents = 0.94
        let baseNode = SCNNode(geometry: baseGeometry)
        baseNode.position = SCNVector3(0, 0.06, 0)
        containerNode.addChildNode(baseNode)

        let pillarGeometry = SCNBox(width: 0.18, height: 1.82, length: 0.18, chamferRadius: 0.03)
        pillarGeometry.firstMaterial?.lightingModel = .physicallyBased
        pillarGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.98, green: 0.54, blue: 0.12, alpha: 1)
        pillarGeometry.firstMaterial?.emission.contents = UIColor(red: 0.16, green: 0.08, blue: 0.02, alpha: 0.12)
        pillarGeometry.firstMaterial?.roughness.contents = 0.42
        let pillarNode = SCNNode(geometry: pillarGeometry)
        pillarNode.position = SCNVector3(0, 1.03, 0)
        containerNode.addChildNode(pillarNode)

        let capGeometry = SCNBox(width: 0.24, height: 0.14, length: 0.24, chamferRadius: 0.03)
        capGeometry.firstMaterial?.lightingModel = .physicallyBased
        capGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.18, green: 0.20, blue: 0.22, alpha: 1)
        capGeometry.firstMaterial?.roughness.contents = 0.66
        let capNode = SCNNode(geometry: capGeometry)
        capNode.position = SCNVector3(0, 1.98, 0)
        containerNode.addChildNode(capNode)

        return containerNode
    }

    private func makeServiceAreaClusterNode() -> SCNNode {
        let containerNode = SCNNode()

        let asphaltGeometry = SCNBox(width: 4.8, height: 0.06, length: 7.6, chamferRadius: 0.02)
        asphaltGeometry.firstMaterial?.lightingModel = .physicallyBased
        asphaltGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.22, green: 0.23, blue: 0.24, alpha: 1)
        asphaltGeometry.firstMaterial?.roughness.contents = 0.94
        let asphaltNode = SCNNode(geometry: asphaltGeometry)
        asphaltNode.position = SCNVector3(0, 0.03, 0)
        containerNode.addChildNode(asphaltNode)

        let bayMarkGeometry = SCNBox(width: 0.10, height: 0.03, length: 1.9, chamferRadius: 0.01)
        bayMarkGeometry.firstMaterial?.lightingModel = .physicallyBased
        bayMarkGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.95, green: 0.95, blue: 0.94, alpha: 1)
        bayMarkGeometry.firstMaterial?.roughness.contents = 0.42

        for xOffset in [-1.2, 1.2] {
            let bayMarkNode = SCNNode(geometry: bayMarkGeometry.copy() as? SCNGeometry)
            bayMarkNode.position = SCNVector3(Float(xOffset), 0.06, -0.8)
            containerNode.addChildNode(bayMarkNode)
        }

        for xOffset in [-1.1, 1.1] {
            let chargerNode = makeChargingPylonNode()
            chargerNode.position = SCNVector3(Float(xOffset), 0, 1.8)
            containerNode.addChildNode(chargerNode)
        }

        return containerNode
    }

    private func makeChargingPylonNode() -> SCNNode {
        let containerNode = SCNNode()

        let bodyGeometry = SCNBox(width: 0.30, height: 1.24, length: 0.24, chamferRadius: 0.04)
        bodyGeometry.firstMaterial?.lightingModel = .physicallyBased
        bodyGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.86, green: 0.90, blue: 0.92, alpha: 1)
        bodyGeometry.firstMaterial?.roughness.contents = 0.34
        let bodyNode = SCNNode(geometry: bodyGeometry)
        bodyNode.position = SCNVector3(0, 0.62, 0)
        containerNode.addChildNode(bodyNode)

        let screenGeometry = SCNBox(width: 0.14, height: 0.24, length: 0.02, chamferRadius: 0.01)
        screenGeometry.firstMaterial?.lightingModel = .physicallyBased
        screenGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.08, green: 0.20, blue: 0.32, alpha: 1)
        screenGeometry.firstMaterial?.emission.contents = UIColor(red: 0.10, green: 0.52, blue: 0.90, alpha: 0.42)
        let screenNode = SCNNode(geometry: screenGeometry)
        screenNode.position = SCNVector3(0, 0.76, 0.13)
        containerNode.addChildNode(screenNode)

        return containerNode
    }

    private func signImage(for style: AutobahnSignStyle) -> UIImage {
        switch style {
        case .direction:
            return autobahnDirectionSignImage
        case .exit:
            return autobahnExitSignImage
        case .serviceArea:
            return autobahnServiceAreaSignImage
        }
    }

    private func makeKilometerMarkerImage(label: String) -> UIImage {
        let size = CGSize(width: 220, height: 92)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { _ in
            let bounds = CGRect(origin: .zero, size: size)
            UIColor(red: 0.96, green: 0.98, blue: 0.95, alpha: 1).setFill()
            UIBezierPath(roundedRect: bounds, cornerRadius: 12).fill()

            let borderPath = UIBezierPath(roundedRect: bounds.insetBy(dx: 4, dy: 4), cornerRadius: 10)
            UIColor(red: 0.10, green: 0.22, blue: 0.10, alpha: 1).setStroke()
            borderPath.lineWidth = 4
            borderPath.stroke()

            let attributes: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor(red: 0.10, green: 0.22, blue: 0.10, alpha: 1),
                .font: UIFont.systemFont(ofSize: 28, weight: .semibold)
            ]
            NSString(string: label).draw(at: CGPoint(x: 18, y: 28), withAttributes: attributes)
        }
    }

    private func makeAutobahnSignFaceImage(style: AutobahnSignStyle) -> UIImage {
        let size = CGSize(width: 720, height: 360)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { _ in
            let brandText = "Manques.app"
            let bounds = CGRect(origin: .zero, size: size)
            UIColor(red: 0.08, green: 0.30, blue: 0.66, alpha: 1).setFill()
            UIBezierPath(roundedRect: bounds, cornerRadius: 18).fill()

            let topBand = CGRect(x: 26, y: 26, width: size.width - 52, height: 46)
            UIColor(red: 0.94, green: 0.96, blue: 0.98, alpha: 1).setFill()
            UIBezierPath(roundedRect: topBand, cornerRadius: 10).fill()

            let centeredParagraph = NSMutableParagraphStyle()
            centeredParagraph.alignment = .center

            let topBandAttributes: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor(red: 0.08, green: 0.30, blue: 0.66, alpha: 1),
                .font: UIFont.boldSystemFont(ofSize: 28),
                .paragraphStyle: centeredParagraph
            ]

            let textAttributes: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor.white,
                .font: UIFont.boldSystemFont(ofSize: 54),
                .paragraphStyle: centeredParagraph
            ]

            let secondaryAttributes: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor(red: 0.94, green: 0.96, blue: 0.98, alpha: 1),
                .font: UIFont.systemFont(ofSize: 34, weight: .medium),
                .paragraphStyle: centeredParagraph
            ]

            NSString(string: brandText).draw(
                in: CGRect(x: 38, y: 34, width: size.width - 76, height: 34),
                withAttributes: topBandAttributes
            )

            switch style {
            case .direction:
                NSString(string: brandText).draw(
                    in: CGRect(x: 40, y: 118, width: 360, height: 58),
                    withAttributes: textAttributes
                )
                NSString(string: brandText).draw(
                    in: CGRect(x: 40, y: 190, width: 360, height: 40),
                    withAttributes: secondaryAttributes
                )

                let arrowPath = UIBezierPath()
                arrowPath.move(to: CGPoint(x: 510, y: 178))
                arrowPath.addLine(to: CGPoint(x: 635, y: 178))
                arrowPath.move(to: CGPoint(x: 595, y: 138))
                arrowPath.addLine(to: CGPoint(x: 635, y: 178))
                arrowPath.addLine(to: CGPoint(x: 595, y: 218))
                arrowPath.lineWidth = 20
                UIColor.white.setStroke()
                arrowPath.lineCapStyle = .round
                arrowPath.lineJoinStyle = .round
                arrowPath.stroke()
            case .exit:
                let exitPanel = CGRect(x: size.width - 214, y: 26, width: 188, height: 72)
                UIColor.white.setFill()
                UIBezierPath(roundedRect: exitPanel, cornerRadius: 12).fill()
                NSString(string: brandText).draw(
                    in: CGRect(x: 42, y: 118, width: 360, height: 58),
                    withAttributes: textAttributes
                )
                NSString(string: brandText).draw(
                    in: CGRect(x: 42, y: 190, width: 360, height: 40),
                    withAttributes: secondaryAttributes
                )
                NSString(string: brandText).draw(
                    in: CGRect(x: size.width - 206, y: 44, width: 172, height: 32),
                    withAttributes: topBandAttributes
                )

                let downArrow = UIBezierPath()
                downArrow.move(to: CGPoint(x: 582, y: 130))
                downArrow.addLine(to: CGPoint(x: 582, y: 238))
                downArrow.move(to: CGPoint(x: 540, y: 196))
                downArrow.addLine(to: CGPoint(x: 582, y: 238))
                downArrow.addLine(to: CGPoint(x: 624, y: 196))
                downArrow.lineWidth = 20
                UIColor.white.setStroke()
                downArrow.lineCapStyle = .round
                downArrow.lineJoinStyle = .round
                downArrow.stroke()
            case .serviceArea:
                NSString(string: brandText).draw(
                    in: CGRect(x: 42, y: 118, width: 360, height: 58),
                    withAttributes: textAttributes
                )
                NSString(string: brandText).draw(
                    in: CGRect(x: 42, y: 190, width: 360, height: 40),
                    withAttributes: secondaryAttributes
                )

                let serviceRect = CGRect(x: size.width - 196, y: 116, width: 128, height: 128)
                UIColor.white.setStroke()
                let roundedRect = UIBezierPath(roundedRect: serviceRect, cornerRadius: 18)
                roundedRect.lineWidth = 16
                roundedRect.stroke()

                let boltPath = UIBezierPath()
                boltPath.move(to: CGPoint(x: 574, y: 126))
                boltPath.addLine(to: CGPoint(x: 534, y: 190))
                boltPath.addLine(to: CGPoint(x: 572, y: 190))
                boltPath.addLine(to: CGPoint(x: 530, y: 250))
                boltPath.lineWidth = 20
                UIColor.white.setStroke()
                boltPath.lineJoinStyle = .round
                boltPath.lineCapStyle = .round
                boltPath.stroke()
            }
        }
    }

    private func makeEmergencyPhoneMarkerImage() -> UIImage {
        let size = CGSize(width: 240, height: 110)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { _ in
            let bounds = CGRect(origin: .zero, size: size)
            UIColor.white.setFill()
            UIBezierPath(roundedRect: bounds, cornerRadius: 16).fill()

            let arrowPath = UIBezierPath()
            arrowPath.move(to: CGPoint(x: 42, y: 55))
            arrowPath.addLine(to: CGPoint(x: 150, y: 55))
            arrowPath.move(to: CGPoint(x: 112, y: 24))
            arrowPath.addLine(to: CGPoint(x: 150, y: 55))
            arrowPath.addLine(to: CGPoint(x: 112, y: 86))
            arrowPath.lineWidth = 14
            UIColor.black.setStroke()
            arrowPath.lineCapStyle = .round
            arrowPath.lineJoinStyle = .round
            arrowPath.stroke()

            let phoneRect = CGRect(x: 168, y: 22, width: 48, height: 66)
            UIColor(red: 0.98, green: 0.56, blue: 0.10, alpha: 1).setFill()
            UIBezierPath(roundedRect: phoneRect, cornerRadius: 12).fill()

            let handsetPath = UIBezierPath()
            handsetPath.move(to: CGPoint(x: 184, y: 42))
            handsetPath.addLine(to: CGPoint(x: 198, y: 34))
            handsetPath.move(to: CGPoint(x: 198, y: 76))
            handsetPath.addLine(to: CGPoint(x: 184, y: 68))
            handsetPath.move(to: CGPoint(x: 186, y: 42))
            handsetPath.addCurve(
                to: CGPoint(x: 196, y: 68),
                controlPoint1: CGPoint(x: 174, y: 54),
                controlPoint2: CGPoint(x: 208, y: 56)
            )
            handsetPath.lineWidth = 8
            UIColor.white.setStroke()
            handsetPath.lineCapStyle = .round
            handsetPath.lineJoinStyle = .round
            handsetPath.stroke()
        }
    }

    private func makeAutobahnSkyImage() -> UIImage {
        let size = CGSize(width: 1200, height: 900)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { context in
            let cgContext = context.cgContext
            let colors = [
                UIColor(red: 0.58, green: 0.72, blue: 0.92, alpha: 1).cgColor,
                UIColor(red: 0.76, green: 0.84, blue: 0.94, alpha: 1).cgColor,
                UIColor(red: 0.96, green: 0.88, blue: 0.70, alpha: 1).cgColor,
                UIColor(red: 0.90, green: 0.84, blue: 0.72, alpha: 1).cgColor,
            ] as CFArray
            let locations: [CGFloat] = [0.0, 0.42, 0.76, 1.0]
            let colorSpace = CGColorSpaceCreateDeviceRGB()

            if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: locations) {
                cgContext.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: size.width * 0.5, y: 0),
                    end: CGPoint(x: size.width * 0.5, y: size.height),
                    options: []
                )
            }

            cgContext.setFillColor(UIColor(red: 1.0, green: 0.82, blue: 0.48, alpha: 0.24).cgColor)
            cgContext.fillEllipse(in: CGRect(x: 160, y: 520, width: 880, height: 180))

            cgContext.setFillColor(UIColor(red: 0.44, green: 0.54, blue: 0.38, alpha: 0.18).cgColor)
            cgContext.fill(CGRect(x: 0, y: 690, width: size.width, height: 90))
        }
    }

    private func makeBuildingNode(size: CGSize, length: CGFloat, baseColor: UIColor, glowColor: UIColor) -> SCNNode {
        let containerNode = SCNNode()

        let bodyGeometry = SCNBox(width: size.width, height: size.height, length: length, chamferRadius: 0.06)
        bodyGeometry.firstMaterial?.lightingModel = .physicallyBased
        bodyGeometry.firstMaterial?.diffuse.contents = baseColor
        bodyGeometry.firstMaterial?.roughness.contents = 0.92
        bodyGeometry.firstMaterial?.metalness.contents = 0.08
        let bodyNode = SCNNode(geometry: bodyGeometry)
        bodyNode.position = SCNVector3(0, Float(size.height) * 0.5, 0)
        containerNode.addChildNode(bodyNode)

        let windowGeometry = SCNPlane(width: size.width * 0.72, height: size.height * 0.58)
        windowGeometry.firstMaterial?.lightingModel = .physicallyBased
        windowGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1)
        windowGeometry.firstMaterial?.emission.contents = glowColor
        windowGeometry.firstMaterial?.isDoubleSided = true
        let windowNode = SCNNode(geometry: windowGeometry)
        windowNode.position = SCNVector3(0, Float(size.height) * 0.58, Float(length) * 0.51)
        containerNode.addChildNode(windowNode)

        return containerNode
    }

    private func makeBillboardNode(frameColor: UIColor, panelColor: UIColor, glowColor: UIColor) -> SCNNode {
        let containerNode = SCNNode()

        let poleGeometry = SCNBox(width: 0.16, height: 3.6, length: 0.16, chamferRadius: 0.01)
        poleGeometry.firstMaterial?.lightingModel = .physicallyBased
        poleGeometry.firstMaterial?.diffuse.contents = frameColor
        poleGeometry.firstMaterial?.roughness.contents = 0.74
        poleGeometry.firstMaterial?.metalness.contents = 0.20
        let poleNode = SCNNode(geometry: poleGeometry)
        poleNode.position = SCNVector3(0, 1.8, 0)
        containerNode.addChildNode(poleNode)

        let panelGeometry = SCNBox(width: 3.0, height: 1.6, length: 0.12, chamferRadius: 0.04)
        panelGeometry.firstMaterial?.lightingModel = .physicallyBased
        panelGeometry.firstMaterial?.diffuse.contents = panelColor
        panelGeometry.firstMaterial?.emission.contents = glowColor
        panelGeometry.firstMaterial?.roughness.contents = 0.24
        panelGeometry.firstMaterial?.metalness.contents = 0.06
        let panelNode = SCNNode(geometry: panelGeometry)
        panelNode.position = SCNVector3(0, 4.1, 0)
        containerNode.addChildNode(panelNode)

        return containerNode
    }

    private func makeFencePanelNode() -> SCNNode {
        let containerNode = SCNNode()

        let postGeometry = SCNBox(width: 0.12, height: 2.8, length: 0.12, chamferRadius: 0.01)
        postGeometry.firstMaterial?.lightingModel = .physicallyBased
        postGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.38, green: 0.40, blue: 0.42, alpha: 1)
        postGeometry.firstMaterial?.roughness.contents = 0.82
        postGeometry.firstMaterial?.metalness.contents = 0.18

        let meshGeometry = SCNPlane(width: 4.8, height: 2.1)
        meshGeometry.firstMaterial?.lightingModel = .physicallyBased
        meshGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.28, green: 0.30, blue: 0.32, alpha: 1)
        meshGeometry.firstMaterial?.emission.contents = UIColor(red: 0.04, green: 0.04, blue: 0.04, alpha: 0.12)
        meshGeometry.firstMaterial?.isDoubleSided = true

        for xOffset in [-2.4, 2.4] {
            let postNode = SCNNode(geometry: postGeometry.copy() as? SCNGeometry)
            postNode.position = SCNVector3(Float(xOffset), 1.4, 0)
            containerNode.addChildNode(postNode)
        }

        let meshNode = SCNNode(geometry: meshGeometry)
        meshNode.position = SCNVector3(0, 1.45, 0)
        containerNode.addChildNode(meshNode)

        return containerNode
    }

    private func makeShippingContainerNode(color: UIColor, accentColor: UIColor) -> SCNNode {
        let containerNode = SCNNode()

        let bodyGeometry = SCNBox(width: 4.6, height: 1.7, length: 2.2, chamferRadius: 0.04)
        bodyGeometry.firstMaterial?.lightingModel = .physicallyBased
        bodyGeometry.firstMaterial?.diffuse.contents = color
        bodyGeometry.firstMaterial?.roughness.contents = 0.86
        bodyGeometry.firstMaterial?.metalness.contents = 0.22
        let bodyNode = SCNNode(geometry: bodyGeometry)
        containerNode.addChildNode(bodyNode)

        let doorGeometry = SCNPlane(width: 1.8, height: 1.2)
        doorGeometry.firstMaterial?.lightingModel = .physicallyBased
        doorGeometry.firstMaterial?.diffuse.contents = accentColor
        doorGeometry.firstMaterial?.roughness.contents = 0.88
        let leftDoor = SCNNode(geometry: doorGeometry)
        leftDoor.position = SCNVector3(-0.95, 0, 1.12)
        containerNode.addChildNode(leftDoor)

        let rightDoor = SCNNode(geometry: doorGeometry.copy() as? SCNGeometry)
        rightDoor.position = SCNVector3(0.95, 0, 1.12)
        containerNode.addChildNode(rightDoor)

        return containerNode
    }

    private func makeHazardBeaconNode() -> SCNNode {
        let containerNode = SCNNode()

        let baseGeometry = SCNCylinder(radius: 0.18, height: 1.4)
        baseGeometry.firstMaterial?.lightingModel = .physicallyBased
        baseGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.30, green: 0.30, blue: 0.28, alpha: 1)
        baseGeometry.firstMaterial?.roughness.contents = 0.84
        let baseNode = SCNNode(geometry: baseGeometry)
        baseNode.position = SCNVector3(0, 0.7, 0)
        containerNode.addChildNode(baseNode)

        let lightGeometry = SCNSphere(radius: 0.16)
        lightGeometry.firstMaterial?.lightingModel = .physicallyBased
        lightGeometry.firstMaterial?.diffuse.contents = UIColor(red: 1.0, green: 0.58, blue: 0.16, alpha: 1)
        lightGeometry.firstMaterial?.emission.contents = UIColor(red: 0.98, green: 0.42, blue: 0.10, alpha: 0.90)
        let glowNode = SCNNode(geometry: lightGeometry)
        glowNode.position = SCNVector3(0, 1.52, 0)
        containerNode.addChildNode(glowNode)

        let omniNode = SCNNode()
        let light = SCNLight()
        light.type = .omni
        light.intensity = 180
        light.color = UIColor(red: 1.0, green: 0.58, blue: 0.16, alpha: 1)
        omniNode.light = light
        omniNode.position = glowNode.position
        containerNode.addChildNode(omniNode)

        return containerNode
    }

    private func makeBarrierClusterNode() -> SCNNode {
        let containerNode = SCNNode()

        if let barrierTemplate {
            for (index, xOffset) in [-0.9, 0.9].enumerated() {
                let barrierNode = barrierTemplate.clone()
                styleClutterNode(barrierNode, emissionBoost: index == 0 ? UIColor(red: 0.10, green: 0.04, blue: 0.02, alpha: 0.16) : nil)
                barrierNode.scale = SCNVector3(1.52, 1.52, 1.52)
                barrierNode.position = SCNVector3(Float(xOffset), 0, -0.2)
                barrierNode.eulerAngles = SCNVector3(0, index == 0 ? 0.18 : -0.16, 0)
                containerNode.addChildNode(barrierNode)
            }
            return containerNode
        }

        let fallbackGeometry = SCNBox(width: 1.6, height: 1.0, length: 0.5, chamferRadius: 0.04)
        fallbackGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.72, green: 0.42, blue: 0.16, alpha: 1)
        for xOffset in [-0.9, 0.9] {
            let fallbackNode = SCNNode(geometry: fallbackGeometry.copy() as? SCNGeometry)
            fallbackNode.position = SCNVector3(Float(xOffset), 0.5, 0)
            containerNode.addChildNode(fallbackNode)
        }
        return containerNode
    }

    private func makeNeonArchNode() -> SCNNode {
        let containerNode = SCNNode()

        let pillarGeometry = SCNBox(width: 0.24, height: 6.2, length: 0.28, chamferRadius: 0.02)
        pillarGeometry.firstMaterial?.lightingModel = .physicallyBased
        pillarGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.16, green: 0.14, blue: 0.24, alpha: 1)
        pillarGeometry.firstMaterial?.emission.contents = UIColor(red: 0.08, green: 0.10, blue: 0.18, alpha: 0.22)
        pillarGeometry.firstMaterial?.roughness.contents = 0.44

        let beamGeometry = SCNBox(width: 11.8, height: 0.24, length: 0.28, chamferRadius: 0.02)
        beamGeometry.firstMaterial?.lightingModel = .physicallyBased
        beamGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.14, green: 0.14, blue: 0.24, alpha: 1)
        beamGeometry.firstMaterial?.emission.contents = UIColor(red: 0.10, green: 0.12, blue: 0.22, alpha: 0.26)
        beamGeometry.firstMaterial?.roughness.contents = 0.42

        let glowGeometry = SCNBox(width: 11.2, height: 0.06, length: 0.08, chamferRadius: 0.01)
        glowGeometry.firstMaterial?.lightingModel = .physicallyBased
        glowGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.18, green: 0.86, blue: 1.0, alpha: 1)
        glowGeometry.firstMaterial?.emission.contents = UIColor(red: 0.18, green: 0.86, blue: 1.0, alpha: 0.90)
        glowGeometry.firstMaterial?.roughness.contents = 0.16

        for xOffset in [-5.6, 5.6] {
            let pillarNode = SCNNode(geometry: pillarGeometry.copy() as? SCNGeometry)
            pillarNode.position = SCNVector3(Float(xOffset), 3.1, 0)
            containerNode.addChildNode(pillarNode)
        }

        let beamNode = SCNNode(geometry: beamGeometry)
        beamNode.position = SCNVector3(0, 6.2, 0)
        containerNode.addChildNode(beamNode)

        let glowNode = SCNNode(geometry: glowGeometry)
        glowNode.position = SCNVector3(0, 6.2, 0.11)
        containerNode.addChildNode(glowNode)

        return containerNode
    }

    private func makeNeonPillarNode(frameColor: UIColor, glowColor: UIColor) -> SCNNode {
        let containerNode = SCNNode()

        let frameGeometry = SCNBox(width: 0.42, height: 5.2, length: 0.42, chamferRadius: 0.04)
        frameGeometry.firstMaterial?.lightingModel = .physicallyBased
        frameGeometry.firstMaterial?.diffuse.contents = frameColor
        frameGeometry.firstMaterial?.roughness.contents = 0.54
        frameGeometry.firstMaterial?.metalness.contents = 0.22
        let frameNode = SCNNode(geometry: frameGeometry)
        frameNode.position = SCNVector3(0, 2.6, 0)
        containerNode.addChildNode(frameNode)

        let stripGeometry = SCNBox(width: 0.08, height: 4.6, length: 0.08, chamferRadius: 0.02)
        stripGeometry.firstMaterial?.lightingModel = .physicallyBased
        stripGeometry.firstMaterial?.diffuse.contents = glowColor
        stripGeometry.firstMaterial?.emission.contents = glowColor.withAlphaComponent(0.94)
        stripGeometry.firstMaterial?.roughness.contents = 0.14

        let stripNode = SCNNode(geometry: stripGeometry)
        stripNode.position = SCNVector3(0.18, 2.6, 0.18)
        containerNode.addChildNode(stripNode)

        return containerNode
    }

    private func styleTunnelSurfaceNode(_ node: SCNNode) {
        visit(node: node) { currentNode in
            guard let geometry = currentNode.geometry else {
                return
            }

            for material in geometry.materials {
                material.lightingModel = .physicallyBased
                material.diffuse.contents = UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1)
                material.emission.contents = UIColor(red: 0.01, green: 0.02, blue: 0.03, alpha: 0.22)
                material.roughness.contents = 1.0
                material.metalness.contents = 0.06
            }
        }
    }

    private func styleATMNode(_ node: SCNNode) {
        visit(node: node) { currentNode in
            guard let geometry = currentNode.geometry else {
                return
            }

            for material in geometry.materials {
                material.lightingModel = .physicallyBased
                material.roughness.contents = 0.88
                material.metalness.contents = 0.22

                let materialName = material.name?.lowercased() ?? ""
                if materialName.contains("screen") || materialName.contains("light") {
                    material.emission.contents = UIColor(red: 0.24, green: 0.40, blue: 0.58, alpha: 0.85)
                    material.diffuse.contents = UIColor(red: 0.56, green: 0.76, blue: 0.92, alpha: 1)
                } else if materialName.contains("accept") {
                    material.emission.contents = UIColor(red: 0.06, green: 0.18, blue: 0.06, alpha: 0.35)
                } else if materialName.contains("decline") || materialName.contains("cancel") {
                    material.emission.contents = UIColor(red: 0.22, green: 0.04, blue: 0.04, alpha: 0.28)
                }
            }
        }
    }

    private func styleLightFixtureNode(_ node: SCNNode) {
        visit(node: node) { currentNode in
            guard let geometry = currentNode.geometry else {
                return
            }

            for material in geometry.materials {
                material.lightingModel = .physicallyBased
                material.emission.contents = UIColor(red: 0.08, green: 0.08, blue: 0.06, alpha: 0.25)
                material.roughness.contents = 0.92
                material.metalness.contents = 0.2
            }
        }
    }

    private func styleClutterNode(_ node: SCNNode, emissionBoost: UIColor?) {
        visit(node: node) { currentNode in
            guard let geometry = currentNode.geometry else {
                return
            }

            for material in geometry.materials {
                material.lightingModel = .physicallyBased
                material.roughness.contents = 0.95
                material.metalness.contents = 0.12
                if let emissionBoost {
                    material.emission.contents = emissionBoost
                }
            }
        }
    }

    private var garageVehicleTemplates: [SCNNode] {
        [
            hatchbackTemplate,
            sedanTemplate,
            sportsTemplate,
            roadsterTemplate,
            muscleTemplate,
            muscleTwoTemplate,
            suvTemplate,
            pickupTemplate,
            taxiTemplate,
            policeSedanTemplate,
            policeSportsTemplate,
            monsterTruckTemplate,
        ]
        .compactMap { $0 }
    }

    private var trafficVehicleTemplates: [TrafficVehicleTemplate] {
        let garageTemplates = garageVehicleTemplates.map {
            TrafficVehicleTemplate(
                node: $0,
                collisionHalfWidth: 0,
                collisionDistance: defaultTrafficCollisionDistance
            )
        }

        let roadOnlyTemplates: [TrafficVehicleTemplate?] = [
            makeTrafficVehicleTemplate(from: limousineTemplate),
            makeTrafficVehicleTemplate(from: ambulanceTemplate),
            makeTrafficVehicleTemplate(
                from: busTemplate,
                collisionHalfWidth: busTrafficCollisionHalfWidth,
                collisionDistance: busTrafficCollisionDistance
            ),
            makeTrafficVehicleTemplate(
                from: busTemplate,
                collisionHalfWidth: busTrafficCollisionHalfWidth,
                collisionDistance: busTrafficCollisionDistance
            ),
            makeTrafficVehicleTemplate(from: firetruckTemplate),
            makeTrafficVehicleTemplate(from: policeMuscleTemplate),
            makeTrafficVehicleTemplate(from: policeSUVTemplate),
            makeTrafficVehicleTemplate(from: truckTemplate),
            makeTrafficVehicleTemplate(from: truckWithTrailerTemplate),
            makeTrafficVehicleTemplate(from: vanTemplate),
            makeTrafficVehicleTemplate(
                from: busTemplate,
                collisionHalfWidth: busTrafficCollisionHalfWidth,
                collisionDistance: busTrafficCollisionDistance
            ),
        ]

        return garageTemplates + roadOnlyTemplates.compactMap { $0 }
    }

    private func makeTrafficVehicleTemplate(
        from node: SCNNode?,
        collisionHalfWidth: Float = 0,
        collisionDistance: Float? = nil
    ) -> TrafficVehicleTemplate? {
        guard let node else {
            return nil
        }

        return TrafficVehicleTemplate(
            node: node,
            collisionHalfWidth: collisionHalfWidth,
            collisionDistance: collisionDistance ?? defaultTrafficCollisionDistance
        )
    }

    private func garageVehicleAppearance(at index: Int) -> GarageVehicleAppearance {
        let clampedIndex = max(0, min(garageVehicleAppearances.count - 1, index))
        return garageVehicleAppearances[clampedIndex]
    }

    private func makeGarageVehicleNode(for index: Int, scale: SCNVector3, isPlayer: Bool) -> SCNNode {
        let appearance = garageVehicleAppearance(at: index)

        switch appearance.source {
        case .imported(let templateIndex):
            let templates = garageVehicleTemplates
            guard !templates.isEmpty else {
                return makePrimitiveCarNode(color: appearance.primaryColor)
            }

            let resolvedTemplateIndex = max(0, min(templates.count - 1, templateIndex))
            let node = templates[resolvedTemplateIndex].clone()
            styleVehicleNode(node, isPlayer: isPlayer, appearance: appearance)
            node.scale = scale
            return node
        case .primitiveSport:
            let node = makePrimitiveCarNode(color: appearance.primaryColor)
            node.scale = scale
            return node
        case .primitiveTruck:
            let node = makePrimitiveTruckNode(color: appearance.primaryColor)
            node.scale = scale
            return node
        }
    }

    private func makeGaragePreviewVehicleNode(index: Int) -> SCNNode {
        makeGarageVehicleNode(
            for: index,
            scale: SCNVector3(playerCarScale.x * 1.34, playerCarScale.y * 1.34, playerCarScale.z * 1.34),
            isPlayer: true
        )
    }

    private func configureVehiclePlayer() -> Bool {
        usesVehiclePlayer = true
        let playerCarNode = makeGarageVehicleNode(for: selectedGarageVehicleIndex, scale: playerCarScale, isPlayer: true)
        playerCarNode.position = SCNVector3Zero
        playerCarNode.eulerAngles = SCNVector3(0, Float.pi, 0)
        playerBodyNode.addChildNode(playerCarNode)
        return true
    }

    private func makePrimitiveCarNode(color: UIColor) -> SCNNode {
        let containerNode = SCNNode()

        let bodyGeometry = SCNBox(width: 1.7, height: 0.52, length: 3.1, chamferRadius: 0.14)
        bodyGeometry.firstMaterial?.lightingModel = .physicallyBased
        bodyGeometry.firstMaterial?.diffuse.contents = color
        bodyGeometry.firstMaterial?.roughness.contents = 0.72
        bodyGeometry.firstMaterial?.metalness.contents = 0.18
        let bodyNode = SCNNode(geometry: bodyGeometry)
        bodyNode.position = SCNVector3(0, 0.30, 0)
        containerNode.addChildNode(bodyNode)

        let cabinGeometry = SCNBox(width: 1.34, height: 0.46, length: 1.35, chamferRadius: 0.12)
        cabinGeometry.firstMaterial?.lightingModel = .physicallyBased
        cabinGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1)
        cabinGeometry.firstMaterial?.roughness.contents = 0.42
        let cabinNode = SCNNode(geometry: cabinGeometry)
        cabinNode.position = SCNVector3(0, 0.71, -0.08)
        containerNode.addChildNode(cabinNode)

        let wheelGeometry = SCNCylinder(radius: 0.23, height: 0.22)
        wheelGeometry.firstMaterial?.lightingModel = .physicallyBased
        wheelGeometry.firstMaterial?.diffuse.contents = UIColor(white: 0.07, alpha: 1)
        wheelGeometry.firstMaterial?.roughness.contents = 0.94
        let wheelOffsets: [SCNVector3] = [
            SCNVector3(-0.88, 0.20, 0.90),
            SCNVector3(0.88, 0.20, 0.90),
            SCNVector3(-0.88, 0.20, -0.92),
            SCNVector3(0.88, 0.20, -0.92),
        ]
        for offset in wheelOffsets {
            let wheelNode = SCNNode(geometry: wheelGeometry.copy() as? SCNGeometry)
            wheelNode.position = offset
            wheelNode.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
            containerNode.addChildNode(wheelNode)
        }

        return containerNode
    }

    private func makePrimitiveTruckNode(color: UIColor) -> SCNNode {
        let containerNode = SCNNode()

        let chassisGeometry = SCNBox(width: 1.9, height: 0.42, length: 3.8, chamferRadius: 0.10)
        chassisGeometry.firstMaterial?.lightingModel = .physicallyBased
        chassisGeometry.firstMaterial?.diffuse.contents = color
        chassisGeometry.firstMaterial?.roughness.contents = 0.78
        chassisGeometry.firstMaterial?.metalness.contents = 0.14
        let chassisNode = SCNNode(geometry: chassisGeometry)
        chassisNode.position = SCNVector3(0, 0.30, 0.08)
        containerNode.addChildNode(chassisNode)

        let cabinGeometry = SCNBox(width: 1.34, height: 0.86, length: 1.1, chamferRadius: 0.08)
        cabinGeometry.firstMaterial?.lightingModel = .physicallyBased
        cabinGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.20, green: 0.22, blue: 0.26, alpha: 1)
        cabinGeometry.firstMaterial?.roughness.contents = 0.40
        let cabinNode = SCNNode(geometry: cabinGeometry)
        cabinNode.position = SCNVector3(0, 0.76, 0.92)
        containerNode.addChildNode(cabinNode)

        let cargoGeometry = SCNBox(width: 1.62, height: 0.92, length: 1.78, chamferRadius: 0.06)
        cargoGeometry.firstMaterial?.lightingModel = .physicallyBased
        cargoGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.84, green: 0.86, blue: 0.90, alpha: 1)
        cargoGeometry.firstMaterial?.roughness.contents = 0.88
        let cargoNode = SCNNode(geometry: cargoGeometry)
        cargoNode.position = SCNVector3(0, 0.78, -0.66)
        containerNode.addChildNode(cargoNode)

        let wheelGeometry = SCNCylinder(radius: 0.25, height: 0.24)
        wheelGeometry.firstMaterial?.lightingModel = .physicallyBased
        wheelGeometry.firstMaterial?.diffuse.contents = UIColor(white: 0.07, alpha: 1)
        wheelGeometry.firstMaterial?.roughness.contents = 0.96
        let wheelOffsets: [SCNVector3] = [
            SCNVector3(-0.98, 0.18, 1.12),
            SCNVector3(0.98, 0.18, 1.12),
            SCNVector3(-0.98, 0.18, 0.10),
            SCNVector3(0.98, 0.18, 0.10),
            SCNVector3(-0.98, 0.18, -1.18),
            SCNVector3(0.98, 0.18, -1.18),
        ]
        for offset in wheelOffsets {
            let wheelNode = SCNNode(geometry: wheelGeometry.copy() as? SCNGeometry)
            wheelNode.position = offset
            wheelNode.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
            containerNode.addChildNode(wheelNode)
        }

        return containerNode
    }

    private func styleVehicleNode(_ node: SCNNode, isPlayer: Bool, appearance: GarageVehicleAppearance? = nil) {
        let shouldForceOpaqueTraffic = !isPlayer && appearance == nil

        visit(node: node) { currentNode in
            guard let geometry = currentNode.geometry else {
                return
            }

            let usesImportedTexture: Bool
            if let appearance {
                switch appearance.source {
                case .imported:
                    usesImportedTexture = true
                case .primitiveSport, .primitiveTruck:
                    usesImportedTexture = false
                }
            } else {
                usesImportedTexture = false
            }

            for material in geometry.materials {
                let materialName = material.name?.lowercased() ?? ""
                let isWheelMaterial = materialName.contains("wheel")
                    || materialName.contains("tire")
                    || materialName.contains("rim")
                    || materialName.contains("rubber")
                let isGlassMaterial = materialName.contains("glass")
                    || materialName.contains("window")
                    || materialName.contains("windscreen")
                let isLightMaterial = materialName.contains("light")
                    || materialName.contains("lamp")
                    || materialName.contains("head")
                    || materialName.contains("tail")

                material.lightingModel = .physicallyBased
                material.roughness.contents = isPlayer ? 0.52 : 0.62
                material.metalness.contents = isPlayer ? 0.22 : 0.14
                material.transparency = shouldForceOpaqueTraffic ? 1.0 : material.transparency
                material.transparent.contents = UIColor.white
                material.transparencyMode = .aOne
                material.blendMode = .alpha
                material.writesToDepthBuffer = true
                material.readsFromDepthBuffer = true

                if let appearance {
                    if usesImportedTexture {
                        material.emission.contents = isPlayer
                            ? UIColor(white: 0.02, alpha: 0.03)
                            : UIColor(white: 0.01, alpha: 0.02)
                        continue
                    }

                    if isWheelMaterial {
                        material.diffuse.contents = UIColor(white: 0.08, alpha: 1)
                        material.emission.contents = UIColor.clear
                    } else if isGlassMaterial {
                        material.diffuse.contents = appearance.secondaryColor
                        material.emission.contents = UIColor.clear
                        material.roughness.contents = 0.36
                        material.metalness.contents = 0.10
                    } else {
                        material.diffuse.contents = appearance.primaryColor
                        material.emission.contents = isLightMaterial
                            ? appearance.glowColor.withAlphaComponent(isPlayer ? 0.72 : 0.36)
                            : appearance.glowColor.withAlphaComponent(isPlayer ? 0.10 : 0.04)
                    }
                } else {
                    material.emission.contents = isPlayer
                        ? UIColor(red: 0.05, green: 0.02, blue: 0.02, alpha: 0.06)
                        : UIColor(red: 0.01, green: 0.01, blue: 0.01, alpha: 0.02)
                }
            }
        }
    }

    private func addExhaustSmoke() {
        let exhaustNode = SCNNode()
        exhaustNode.position = SCNVector3(0, 0.40, 1.24)
        let smokeSystem = makeExhaustSmokeSystem()
        exhaustNode.addParticleSystem(smokeSystem)
        exhaustSmokeSystem = smokeSystem
        exhaustSmokeNode = exhaustNode
        playerRootNode.addChildNode(exhaustNode)
    }

    private func stopExhaustSmoke() {
        guard let exhaustSmokeNode, let exhaustSmokeSystem else {
            return
        }

        exhaustSmokeNode.removeParticleSystem(exhaustSmokeSystem)
        self.exhaustSmokeSystem = nil
    }

    private func restoreExhaustSmokeIfNeeded() {
        guard usesVehiclePlayer else {
            return
        }

        if exhaustSmokeNode == nil {
            addExhaustSmoke()
            return
        }

        guard exhaustSmokeSystem == nil else {
            return
        }

        let smokeSystem = makeExhaustSmokeSystem()
        exhaustSmokeNode?.addParticleSystem(smokeSystem)
        exhaustSmokeSystem = smokeSystem
    }

    private func makeExhaustSmokeSystem() -> SCNParticleSystem {
        let smoke = SCNParticleSystem()
        smoke.loops = true
        smoke.birthRate = 4.6
        smoke.particleLifeSpan = 0.46
        smoke.particleLifeSpanVariation = 0.10
        smoke.emissionDuration = 0
        smoke.birthDirection = .constant
        smoke.spreadingAngle = 0
        smoke.emittingDirection = SCNVector3(0, 0, 1)
        smoke.particleVelocity = 0.96
        smoke.particleVelocityVariation = 0.16
        // Keep the exhaust trail locked to the same height and push it straight behind the car.
        smoke.acceleration = SCNVector3(0, 0, 2.15)
        smoke.particleSize = 0.10
        smoke.particleSizeVariation = 0.035
        smoke.particleColor = UIColor(white: 0.68, alpha: 0.08)
        smoke.particleColorVariation = SCNVector4(0.03, 0.03, 0.03, 0.025)
        smoke.particleIntensity = 0.52
        smoke.blendMode = .alpha
        smoke.isAffectedByGravity = false
        smoke.isLocal = false
        smoke.dampingFactor = 0.12
        smoke.warmupDuration = 0.4
        smoke.emitterShape = nil
        smoke.particleImage = exhaustSmokeParticleImage
        smoke.orientationMode = .billboardScreenAligned
        smoke.sortingMode = .distance
        return smoke
    }

    private func updateExhaustSmoke(maneuverIntensity: Float) {
        guard let exhaustSmokeSystem else {
            return
        }

        exhaustSmokeSystem.birthRate = CGFloat(4.6 - maneuverIntensity * 1.1)
        exhaustSmokeSystem.particleLifeSpan = CGFloat(0.46 - maneuverIntensity * 0.14)
        exhaustSmokeSystem.particleLifeSpanVariation = CGFloat(0.10 - maneuverIntensity * 0.03)
        exhaustSmokeSystem.dampingFactor = CGFloat(0.12 + maneuverIntensity * 0.18)
    }

    private func makeExhaustSmokeParticleImage() -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64))
        return renderer.image { context in
            let cgContext = context.cgContext
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            let colors = [
                UIColor(white: 1, alpha: 0.78).cgColor,
                UIColor(white: 1, alpha: 0.34).cgColor,
                UIColor(white: 1, alpha: 0).cgColor,
            ] as CFArray
            let locations: [CGFloat] = [0, 0.42, 1]

            guard let gradient = CGGradient(
                colorsSpace: colorSpace,
                colors: colors,
                locations: locations
            ) else {
                return
            }

            let center = CGPoint(x: 32, y: 32)
            cgContext.drawRadialGradient(
                gradient,
                startCenter: center,
                startRadius: 0,
                endCenter: center,
                endRadius: 32,
                options: [.drawsAfterEndLocation]
            )
        }
    }

    private func styleLegacyPlayerNode(_ node: SCNNode) {
        visit(node: node) { currentNode in
            guard let geometry = currentNode.geometry else {
                return
            }

            for material in geometry.materials {
                material.lightingModel = .physicallyBased
                material.multiply.contents = UIColor(red: 0.62, green: 0.66, blue: 0.74, alpha: 1)
                material.roughness.contents = 0.96
                material.metalness.contents = 0.02
                material.emission.contents = UIColor(red: 0.01, green: 0.01, blue: 0.02, alpha: 0.08)
            }
        }
    }

    private func visit(node: SCNNode, body: (SCNNode) -> Void) {
        body(node)
        for childNode in node.childNodes {
            visit(node: childNode, body: body)
        }
    }

    private func startPlayerRunLoop() {
        if usesVehiclePlayer {
            playerBodyNode.removeAction(forKey: "runBounce")
            return
        }

        let bodyDown = SCNAction.move(to: SCNVector3(0, 0.90, 0), duration: 0.12)
        bodyDown.timingMode = .easeInEaseOut
        let bodyUp = SCNAction.move(to: SCNVector3(0, 0.98, 0), duration: 0.12)
        bodyUp.timingMode = .easeInEaseOut
        let bodyLoop = SCNAction.repeatForever(.sequence([bodyDown, bodyUp]))
        playerBodyNode.runAction(bodyLoop, forKey: "runBounce")

        let headDown = SCNAction.move(to: SCNVector3(0, 2.10, 0), duration: 0.12)
        headDown.timingMode = .easeInEaseOut
        let headUp = SCNAction.move(to: SCNVector3(0, 2.18, 0), duration: 0.12)
        headUp.timingMode = .easeInEaseOut
        let headLoop = SCNAction.repeatForever(.sequence([headDown, headUp]))
        playerHeadNode.runAction(headLoop, forKey: "runBounce")
    }

    private func triggerGameOver() {
        guard !isGameOver else {
            return
        }

        isGameOver = true
        resetNitroState(notify: true)
        stopExhaustSmoke()
        playerRootNode.removeAction(forKey: "jump")
        playerBodyNode.removeAction(forKey: "runBounce")
        playerHeadNode.removeAction(forKey: "runBounce")

        let crashSpin: CGFloat = playerLateralVelocity == 0 ? 1 : (playerLateralVelocity > 0 ? 1 : -1)
        let pitchForward = SCNAction.rotateTo(
            x: usesVehiclePlayer ? -0.18 : -0.78,
            y: usesVehiclePlayer ? crashSpin * 0.12 : 0,
            z: usesVehiclePlayer ? crashSpin * -0.22 : -0.16,
            duration: 0.22,
            usesShortestUnitArc: true
        )
        pitchForward.timingMode = .easeIn
        playerBodyNode.runAction(pitchForward)

        DispatchQueue.main.async { [weak self] in
            guard let self else {
                return
            }
            self.onGameOver?(self.currentScore)
        }
    }

    private func resetWorld(awaitingStart: Bool) {
        activeObstacles.forEach { $0.node.removeFromParentNode() }
        activeObstacles.removeAll()

        currentLaneIndex = 1
        isJumping = false
        isGameOver = false
        isAwaitingStart = awaitingStart
        lastUpdateTime = 0
        spawnAccumulator = 0
        distanceTravelled = 0
        displayedDistanceTravelled = 0
        currentDistance = 0
        currentScore = 0
        resetNitroState(notify: true)
        currentForwardSpeed = currentVehicleTuning.baseForwardSpeed
        targetForwardSpeed = currentVehicleTuning.baseForwardSpeed
        currentReportedSpeed = speedDisplayValue(for: currentVehicleTuning.baseForwardSpeed)
        playerTargetLaneX = lanePositions[currentLaneIndex]
        playerLateralVelocity = 0
        playerSteerInput = 0
        vehicleBodyYaw = 0
        vehicleBodyRoll = 0
        scheduleNextSpawn()

        playerRootNode.removeAllActions()
        playerBodyNode.removeAllActions()
        playerHeadNode.removeAllActions()
        playerBodyNode.eulerAngles = SCNVector3Zero
        playerHeadNode.eulerAngles = SCNVector3Zero
        playerBodyNode.position.y = playerBodyRestY
        playerRootNode.position = SCNVector3(lanePositions[currentLaneIndex], playerGroundY, playerZ)

        resetTrack()
        resetSideProps()
        restoreExhaustSmokeIfNeeded()
        startPlayerRunLoop()

        DispatchQueue.main.async { [weak self] in
            self?.onSpeedChange?(self?.currentReportedSpeed ?? 0)
            self?.onDistanceChange?(0)
            self?.onScoreChange?(0)
            self?.onRestart?()
        }
    }

    private func resetTrack() {
        for depthIndex in 0..<roadSegmentCount {
            floorSegmentNodes[depthIndex].position = SCNVector3(
                0,
                currentTrackFloorY,
                -Float(depthIndex) * roadSegmentLength
            )
        }

        var laneNodeIndex = 0
        for depthIndex in 0..<roadSegmentCount {
            let depthPosition = -Float(depthIndex) * roadSegmentLength
            for laneX in lanePositions {
                laneSegmentNodes[laneNodeIndex].position = SCNVector3(
                    laneX,
                    currentTrackLaneY,
                    depthPosition
                )
                laneNodeIndex += 1
            }
        }

        var markerNodeIndex = 0
        for depthIndex in 0..<roadSegmentCount {
            let depthPosition = -Float(depthIndex) * roadSegmentLength
            for dividerX in laneDividerPositions {
                laneMarkerNodes[markerNodeIndex].position = SCNVector3(
                    dividerX,
                    currentTrackMarkerY,
                    depthPosition + currentTrackMarkerZOffset
                )
                markerNodeIndex += 1
            }
        }
    }

    private func resetSideProps() {
        nextAutobahnGantryDistance = autobahnGantryIntervalMeters

        for depthIndex in 0..<sidePropNodes.count {
            if depthIndex >= sidePropSequenceIndices.count {
                sidePropSequenceIndices.append(depthIndex)
            } else {
                sidePropSequenceIndices[depthIndex] = depthIndex
            }
            sidePropNodes[depthIndex].position = SCNVector3(
                0,
                0,
                -tunnelLeadOffset - Float(depthIndex) * tunnelModuleSpacing
            )

            guard currentDriveEnvironment == .nightHighway else {
                continue
            }

            configureNightHighwayModule(sidePropNodes[depthIndex], sequenceIndex: depthIndex)
        }
    }
}
