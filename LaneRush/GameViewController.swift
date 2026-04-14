import SceneKit
import UIKit

final class GameViewController: UIViewController {
    private let sceneView = SCNView()
    private let scoreLabel = UILabel()
    private let statusLabel = UILabel()
    private let gameScene = GameScene()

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
        statusLabel.text = "Drive through the metro traffic\nSwipe left/right to switch lanes"
        statusLabel.isHidden = false
    }

    private func configureOverlay() {
        [scoreLabel, statusLabel].forEach {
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

        NSLayoutConstraint.activate([
            scoreLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 14),
            scoreLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),

            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.topAnchor.constraint(equalTo: scoreLabel.bottomAnchor, constant: 18),
            statusLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),
        ])

        statusLabel.layoutMargins = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
    }

    private func bindSceneCallbacks() {
        gameScene.onScoreChange = { [weak self] score in
            self?.scoreLabel.text = "Score \(score)"
        }

        gameScene.onGameOver = { [weak self] score in
            self?.statusLabel.text = "Crash in the tunnel\nScore \(score)\nTap to restart"
            self?.statusLabel.isHidden = false
        }

        gameScene.onRestart = { [weak self] in
            self?.scoreLabel.text = "Score 0"
            self?.statusLabel.isHidden = true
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
        statusLabel.isHidden = true
        gameScene.movePlayerLane(direction: -1)
    }

    @objc
    private func handleRightSwipe() {
        statusLabel.isHidden = true
        gameScene.movePlayerLane(direction: 1)
    }

    @objc
    private func handleTap() {
        guard gameScene.canRestart else {
            return
        }

        gameScene.restart()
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
