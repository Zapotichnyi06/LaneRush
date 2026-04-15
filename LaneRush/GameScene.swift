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

    private enum PlayerPose: CaseIterable {
        case idle
        case runA
        case runB
        case jump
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

    private let cameraNode = SCNNode()
    private let worldNode = SCNNode()
    private let trackNode = SCNNode()
    private let sidePropsNode = SCNNode()
    private let playerRootNode = SCNNode()
    private let playerBodyNode = SCNNode()
    private let playerHeadNode = SCNNode()
    private let playerPoseContainerNode = SCNNode()
    private lazy var exhaustSmokeParticleImage = makeExhaustSmokeParticleImage()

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
    private lazy var horrorPlayerIdleTemplate = loadImportedNode(
        resource: "zombie_idle",
        subdirectory: "MetroAssets/HorrorCharacter"
    )
    private lazy var horrorPlayerRunATemplate = loadImportedNode(
        resource: "zombie_run_a",
        subdirectory: "MetroAssets/HorrorCharacter"
    )
    private lazy var horrorPlayerRunBTemplate = loadImportedNode(
        resource: "zombie_run_b",
        subdirectory: "MetroAssets/HorrorCharacter"
    )
    private lazy var horrorPlayerJumpTemplate = loadImportedNode(
        resource: "zombie_jump",
        subdirectory: "MetroAssets/HorrorCharacter"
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
    private var activeObstacles: [ActiveObstacle] = []
    private var playerPoseNodes: [PlayerPose: SCNNode] = [:]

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
    private var currentPlayerPose: PlayerPose = .idle
    private var usesPoseDrivenPlayer = false
    private var usesVehiclePlayer = false
    private var selectedGarageVehicleIndex = 0
    private var playerBodyRestY: Float = 0.95
    private var playerBodyRunLowY: Float = 0.90
    private var playerBodyRunHighY: Float = 0.98
    private var playerTargetLaneX: Float = 0
    private var playerLateralVelocity: Float = 0
    private var playerSteerInput: Float = 0
    private var vehicleBodyYaw: Float = 0
    private var vehicleBodyRoll: Float = 0
    private var exhaustSmokeSystem: SCNParticleSystem?
    private var exhaustSmokeNode: SCNNode?

    private let lanePositions: [Float] = [-2.8, 0, 2.8]
    private let roadSegmentLength: Float = 18
    private let roadSegmentCount = 7
    private let tunnelModuleCount = 10
    private let tunnelModuleSpacing: Float = 14
    private let tunnelLeadOffset: Float = 5.6
    private let tunnelSideX: Float = 6.1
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
    private let playerPoseBlendDuration: TimeInterval = 0.10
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
        if usesPoseDrivenPlayer {
            setPlayerPose(.jump)
        }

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

    func restart() {
        activeObstacles.forEach { $0.node.removeFromParentNode() }
        activeObstacles.removeAll()

        currentLaneIndex = 1
        isJumping = false
        isGameOver = false
        isAwaitingStart = false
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

    func returnToMenu() {
        restart()
        isAwaitingStart = true
        lastUpdateTime = 0
    }

    private func buildScene() {
        let tunnelFog = UIColor(red: 0.03, green: 0.04, blue: 0.05, alpha: 1)
        background.contents = tunnelFog
        fogStartDistance = 10
        fogEndDistance = 46
        fogColor = tunnelFog

        rootNode.addChildNode(worldNode)
        worldNode.addChildNode(trackNode)
        worldNode.addChildNode(sidePropsNode)

        buildCamera()
        buildLights()
        buildTrack()
        buildSideProps()
        buildPlayer()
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

    private func buildLights() {
        let ambientLightNode = SCNNode()
        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.intensity = 105
        ambientLight.color = UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1)
        ambientLightNode.light = ambientLight
        rootNode.addChildNode(ambientLightNode)

        let keyLightNode = SCNNode()
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.intensity = 420
        keyLight.color = UIColor(red: 0.42, green: 0.48, blue: 0.60, alpha: 1)
        keyLightNode.light = keyLight
        keyLightNode.position = SCNVector3(0, 12, 8)
        keyLightNode.eulerAngles = SCNVector3(-0.95, 0, 0)
        rootNode.addChildNode(keyLightNode)

        let emergencyGlowNode = SCNNode()
        let emergencyGlow = SCNLight()
        emergencyGlow.type = .omni
        emergencyGlow.intensity = 150
        emergencyGlow.color = UIColor(red: 0.55, green: 0.12, blue: 0.12, alpha: 1)
        emergencyGlowNode.light = emergencyGlow
        emergencyGlowNode.position = SCNVector3(0, 5.4, -16)
        rootNode.addChildNode(emergencyGlowNode)
    }

    private func buildTrack() {
        let tunnelFloorGeometry = SCNBox(
            width: 11.4,
            height: 0.16,
            length: CGFloat(roadSegmentLength + 0.4),
            chamferRadius: 0.06
        )
        tunnelFloorGeometry.firstMaterial?.lightingModel = .physicallyBased
        tunnelFloorGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.06, green: 0.07, blue: 0.09, alpha: 1)
        tunnelFloorGeometry.firstMaterial?.roughness.contents = 0.98
        tunnelFloorGeometry.firstMaterial?.metalness.contents = 0.02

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

        for segmentIndex in 0..<roadSegmentCount {
            let floorNode = SCNNode(geometry: tunnelFloorGeometry.copy() as? SCNGeometry)
            floorNode.position = SCNVector3(0, -0.02, -Float(segmentIndex) * roadSegmentLength)
            trackNode.addChildNode(floorNode)
            floorSegmentNodes.append(floorNode)

            for laneIndex in 0..<lanePositions.count {
                let laneNode = SCNNode(geometry: laneGeometry.copy() as? SCNGeometry)
                laneNode.position = SCNVector3(
                    lanePositions[laneIndex],
                    0.05,
                    -Float(segmentIndex) * roadSegmentLength
                )
                trackNode.addChildNode(laneNode)
                laneSegmentNodes.append(laneNode)

                let cableNode = SCNNode(geometry: cableGeometry.copy() as? SCNGeometry)
                cableNode.position = SCNVector3(
                    lanePositions[laneIndex],
                    0.12,
                    laneNode.position.z
                )
                trackNode.addChildNode(cableNode)
                laneMarkerNodes.append(cableNode)
            }
        }
    }

    private func buildSideProps() {
        let ceilingGeometry = SCNBox(width: 13.6, height: 0.42, length: CGFloat(tunnelModuleSpacing - 5.2), chamferRadius: 0.06)
        ceilingGeometry.firstMaterial?.lightingModel = .physicallyBased
        ceilingGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.05, green: 0.06, blue: 0.08, alpha: 1)
        ceilingGeometry.firstMaterial?.roughness.contents = 1.0

        let warningStripGeometry = SCNBox(width: 13.4, height: 0.05, length: 0.22, chamferRadius: 0.02)
        warningStripGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.45, green: 0.10, blue: 0.10, alpha: 1)
        warningStripGeometry.firstMaterial?.emission.contents = UIColor(red: 0.20, green: 0.04, blue: 0.04, alpha: 0.38)

        for index in 0..<tunnelModuleCount {
            let moduleNode = SCNNode()
            moduleNode.position = SCNVector3(0, 0, -tunnelLeadOffset - Float(index) * tunnelModuleSpacing)

            let leftWall = makeTunnelWallNode(mirrored: false)
            leftWall.position = SCNVector3(-tunnelSideX, 0, 0)
            moduleNode.addChildNode(leftWall)

            let rightWall = makeTunnelWallNode(mirrored: true)
            rightWall.position = SCNVector3(tunnelSideX, 0, 0)
            moduleNode.addChildNode(rightWall)

            let ceilingNode = SCNNode(geometry: ceilingGeometry.copy() as? SCNGeometry)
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

            sidePropsNode.addChildNode(moduleNode)
            sidePropNodes.append(moduleNode)
        }
    }

    private func buildPlayer() {
        exhaustSmokeNode?.removeFromParentNode()
        exhaustSmokeNode = nil
        exhaustSmokeSystem = nil
        playerPoseContainerNode.removeFromParentNode()
        for childNode in playerPoseContainerNode.childNodes {
            childNode.removeFromParentNode()
        }
        playerPoseNodes.removeAll()
        usesPoseDrivenPlayer = false
        usesVehiclePlayer = false
        playerBodyRestY = 0.28
        playerBodyRunLowY = 0.26
        playerBodyRunHighY = 0.30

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
            }
        }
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
            trafficNode.position = SCNVector3(0, 0.28, 0)
            trafficNode.eulerAngles = SCNVector3(0, Float.pi, 0)
            return (
                trafficNode,
                vehicleTemplate.collisionHalfWidth,
                vehicleTemplate.collisionDistance
            )
        }

        let fallbackNode = makePrimitiveCarNode(color: UIColor(red: 0.18, green: 0.22, blue: 0.28, alpha: 1))
        fallbackNode.position = SCNVector3(0, 0.28, 0)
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
        let resourceURL =
            Bundle.main.url(forResource: resource, withExtension: "obj", subdirectory: subdirectory) ??
            Bundle.main.url(forResource: resource, withExtension: "obj")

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

    private func configureHorrorPlayerPoses() -> Bool {
        guard let idleTemplate = horrorPlayerIdleTemplate,
              let runATemplate = horrorPlayerRunATemplate,
              let runBTemplate = horrorPlayerRunBTemplate,
              let jumpTemplate = horrorPlayerJumpTemplate else {
            return false
        }

        usesPoseDrivenPlayer = true
        playerBodyRestY = -playerBaseY + 0.02
        playerBodyRunLowY = playerBodyRestY - 0.05
        playerBodyRunHighY = playerBodyRestY + 0.03
        playerBodyNode.position = SCNVector3(0, playerBodyRestY, 0)
        playerHeadNode.position = SCNVector3Zero

        let poseTemplates: [(PlayerPose, SCNNode)] = [
            (.idle, idleTemplate),
            (.runA, runATemplate),
            (.runB, runBTemplate),
            (.jump, jumpTemplate),
        ]

        for (pose, template) in poseTemplates {
            let poseNode = template.clone()
            styleHorrorPlayerNode(poseNode)
            poseNode.scale = SCNVector3(0.023, 0.023, 0.023)
            poseNode.eulerAngles = SCNVector3(0, Float.pi, 0)
            poseNode.isHidden = true
            poseNode.opacity = 0
            playerPoseContainerNode.addChildNode(poseNode)
            playerPoseNodes[pose] = poseNode
        }

        playerBodyNode.addChildNode(playerPoseContainerNode)
        setPlayerPose(.idle)
        return true
    }

    private func setPlayerPose(_ pose: PlayerPose) {
        guard let nextNode = playerPoseNodes[pose] else {
            return
        }

        if currentPlayerPose == pose, nextNode.isHidden == false, nextNode.opacity > 0.99 {
            return
        }

        let previousNode = playerPoseNodes[currentPlayerPose]
        currentPlayerPose = pose

        if previousNode == nil || previousNode === nextNode || previousNode?.isHidden == true {
            for (storedPose, node) in playerPoseNodes {
                node.removeAllActions()
                node.isHidden = storedPose != pose
                node.opacity = storedPose == pose ? 1 : 0
            }
            return
        }

        let fadeIn = SCNAction.fadeOpacity(to: 1, duration: playerPoseBlendDuration)
        fadeIn.timingMode = .easeInEaseOut
        let fadeOut = SCNAction.fadeOpacity(to: 0, duration: playerPoseBlendDuration)
        fadeOut.timingMode = .easeInEaseOut
        let hide = SCNAction.run { node in
            node.isHidden = true
        }

        nextNode.removeAllActions()
        nextNode.opacity = 0
        nextNode.isHidden = false
        nextNode.runAction(fadeIn)

        previousNode?.removeAllActions()
        previousNode?.isHidden = false
        previousNode?.runAction(.sequence([fadeOut, hide]))

        for (storedPose, node) in playerPoseNodes where storedPose != pose && node !== previousNode {
            node.removeAllActions()
            node.isHidden = true
            node.opacity = 0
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

    private func styleHorrorPlayerNode(_ node: SCNNode) {
        visit(node: node) { currentNode in
            guard let geometry = currentNode.geometry else {
                return
            }

            for material in geometry.materials {
                material.lightingModel = .physicallyBased
                material.diffuse.contents = UIColor(red: 0.46, green: 0.54, blue: 0.44, alpha: 1)
                material.multiply.contents = UIColor(red: 0.48, green: 0.52, blue: 0.46, alpha: 1)
                material.roughness.contents = 0.98
                material.metalness.contents = 0.0
                material.emission.contents = UIColor(red: 0.02, green: 0.03, blue: 0.02, alpha: 0.10)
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

        if usesPoseDrivenPlayer {
            let showRunA = SCNAction.run { [weak self] _ in
                self?.setPlayerPose(.runA)
            }
            let showRunB = SCNAction.run { [weak self] _ in
                self?.setPlayerPose(.runB)
            }
            let bodyDown = SCNAction.move(to: SCNVector3(0, playerBodyRunLowY, 0), duration: 0.16)
            bodyDown.timingMode = .easeInEaseOut
            let bodyUp = SCNAction.move(to: SCNVector3(0, playerBodyRunHighY, 0), duration: 0.16)
            bodyUp.timingMode = .easeInEaseOut
            let bodyLoop = SCNAction.repeatForever(.sequence([showRunA, bodyDown, showRunB, bodyUp]))
            playerBodyNode.runAction(bodyLoop, forKey: "runBounce")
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

    private func resetTrack() {
        for depthIndex in 0..<roadSegmentCount {
            floorSegmentNodes[depthIndex].position = SCNVector3(
                0,
                -0.02,
                -Float(depthIndex) * roadSegmentLength
            )
        }

        var laneNodeIndex = 0
        for laneIndex in 0..<lanePositions.count {
            for depthIndex in 0..<roadSegmentCount {
                let depthPosition = -Float(depthIndex) * roadSegmentLength
                laneSegmentNodes[laneNodeIndex].position = SCNVector3(
                    lanePositions[laneIndex],
                    0.05,
                    depthPosition
                )
                laneMarkerNodes[laneNodeIndex].position = SCNVector3(
                    lanePositions[laneIndex],
                    0.12,
                    depthPosition
                )
                laneNodeIndex += 1
            }
        }
    }

    private func resetSideProps() {
        for depthIndex in 0..<sidePropNodes.count {
            sidePropNodes[depthIndex].position = SCNVector3(
                0,
                0,
                -tunnelLeadOffset - Float(depthIndex) * tunnelModuleSpacing
            )
        }
    }
}
