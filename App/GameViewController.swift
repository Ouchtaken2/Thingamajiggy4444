import UIKit

final class GameViewController: UIViewController {

    private let gameView = FBGameView()
    private let overlay = TouchOverlayView()
    private let loop = FBGameLoop()
    private var scene: FBScene = FBTitleScene()

    override func viewDidLoad() {
        super.viewDidLoad()
        // SaveData.gml boots by initialising defaults then layering both save
        // files on top. Do that once before any scene reads progression state.
        FBGameState.shared.load()
        view.backgroundColor = .black

        gameView.frame = view.bounds
        gameView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        gameView.onPointer = { [weak self] point, phase in
            self?.scene.perform(.pointer(point, phase))
        }
        view.addSubview(gameView)

        overlay.frame = view.bounds
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.isHidden = !FBSettings.shared.showOverlay
        overlay.onAction = { [weak self] action in self?.handle(action) }
        view.addSubview(overlay)

        // Fallback access when the touch overlay is hidden in settings.
        let menuTap = UITapGestureRecognizer(target: self, action: #selector(doubleTapMenu(_:)))
        menuTap.numberOfTapsRequired = 2
        menuTap.numberOfTouchesRequired = 2
        menuTap.cancelsTouchesInView = false
        view.addGestureRecognizer(menuTap)

        presentTitle()
        scene.viewport = view.bounds

        loop.onStep = { [weak self] dt in self?.scene.update(dt) }
        loop.onRender = { [weak self] in self?.gameView.setNeedsDisplay() }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(willResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        scene.viewport = view.bounds
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        loop.start()
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    private func handle(_ action: FBAction) {
        if case .menu = action {
            showMenu()
            return
        }
        scene.perform(action)
    }

    private func showMenu() {
        FBLog.info("Menu opened", source: "ui")
        let alert = UIAlertController(title: "Frickbear's 3", message: "Native 2.2.2 port", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Night Shift", style: .default) { [weak self] _ in
            self?.presentScene(4)
        })
        alert.addAction(UIAlertAction(title: "Main Menu", style: .default) { [weak self] _ in
            self?.presentScene(-1)
        })
        alert.addAction(UIAlertAction(title: "Error Log", style: .default) { [weak self] _ in
            self?.showErrorLog()
        })
        alert.addAction(UIAlertAction(title: "Mods", style: .default) { [weak self] _ in
            self?.showModManager()
        })
        alert.addAction(UIAlertAction(title: "Close", style: .cancel))
        present(alert, animated: true)
    }

    private func showErrorLog() {
        let viewer = FBErrorLogViewController()
        viewer.modalPresentationStyle = .formSheet
        present(viewer, animated: true)
    }

    private func showModManager() {
        FBLog.info("Mod manager opened", source: "ui")
        let host = UINavigationController(rootViewController: FBModManagerViewController())
        host.modalPresentationStyle = .formSheet
        present(host, animated: true)
    }

    @objc private func doubleTapMenu(_ recognizer: UITapGestureRecognizer) {
        guard recognizer.state == .ended else { return }
        showMenu()
    }

    private func presentScene(_ index: Int) {
        FBLog.info("Presenting scene \(index)", source: "scene")
        switch index {
        case 0: scene = FredsweeperScene(golden: false)
        case 1: scene = FredsweeperScene(golden: true)
        case 2: scene = CupcakeClickerScene()
        case 3: scene = MusicManiacScene()
        case 4: scene = HarePairsScene()
        case 5: scene = ScottsSlotsScene()
        case 6: scene = ChicasFeedingFrenzyScene()
        case 7: scene = CircusSorterScene()
        case 8: scene = AirAdventureScene()
        case 9: scene = PuppetPatrolScene()
        case 10: scene = PiratePlunderScene()
        case 11: scene = MangleTangleManiaScene()
        case 12: scene = TipsyTapperScene()
        case 13: scene = MidnightMotoristScene()
        case 14: scene = DoofPixScene()
        case 15: scene = TrashStackerScene()
        case 16: scene = EndoChaseScene()
        case 17: presentOffice()
        default:
            presentTitle()
            return
        }
        scene.viewport = view.bounds
        gameView.scene = scene
        gameView.setNeedsDisplay()
    }

    private func presentOffice() {
        let office = FBOfficeScene()
        office.onBossMinigame = { [weak self] mode in
            self?.presentBossMinigame(mode, from: office)
        }
        office.onNightEnd = { [weak self] won in
            if won {
                self?.nightCleared()
            } else {
                self?.presentGameOver()
            }
        }
        scene = office
        scene.viewport = view.bounds
        gameView.scene = scene
        gameView.setNeedsDisplay()
    }

    private func presentBossMinigame(_ mode: FBBossMode, from office: FBOfficeScene) {
        let game: FBBossMinigameScene
        switch mode {
        case .happiestDay: game = HappiestDayScene()
        case .salvage: game = SalvageScene()
        case .fredbear: game = FredbearScene()
        case .none: return
        }
        game.onComplete = { [weak self] result in
            office.applyBossResult(result)
            self?.activate(office)
        }
        scene = game
        scene.viewport = view.bounds
        gameView.scene = scene
        gameView.setNeedsDisplay()
    }

    private func activate(_ next: FBScene) {
        scene = next
        scene.viewport = view.bounds
        gameView.scene = scene
        gameView.setNeedsDisplay()
    }

    private func presentTitle() {
        let titleScene = FBTitleScene()
        titleScene.onNewGame = { [weak self] in self?.startNewGame() }
        titleScene.onContinue = { [weak self] in self?.continueGame() }
        titleScene.onMinigames = { [weak self] in self?.presentMinigames() }
        titleScene.onCustomNight = { [weak self] in self?.startCustomNight() }
        titleScene.onEndlessNight = { [weak self] in self?.startEndlessNight() }
        scene = titleScene
        scene.viewport = view.bounds
        gameView.scene = scene
        gameView.setNeedsDisplay()
    }

    private func startNewGame() {
        let state = FBGameState.shared
        state.night = .number(1)
        state.difficulty = 1
        state.guardID = 0
        state.route = 0
        state.tokens = 0
        state.canContinue = true
        state.save()
        presentNightIntro()
    }

    /// GML `oCustomNight_*`: `global.Night = "Custom"`, duration via
    /// `global.NightSpeedup = 6 / arg0`. The default duration maps to a 6-minute
    /// night (NightSpeedup 1); full challenge routing arrives with the custom
    /// night challenge content batch.
    private func startCustomNight() {
        let state = FBGameState.shared
        state.night = .mode("Custom")
        state.nightSpeedup = 1
        state.canContinue = true
        state.save()
        presentNightIntro()
    }

    /// GML `oEndless_NewOrContinue`: `global.Night = "Endless"`,
    /// `global.NightSpeedup = 3`.
    private func startEndlessNight() {
        let state = FBGameState.shared
        state.night = .mode("Endless")
        state.nightSpeedup = 3
        state.canContinue = true
        state.save()
        presentNightIntro()
    }

    private func continueGame() {
        if FBGameState.shared.canContinue {
            presentNightIntro()
        } else {
            presentTitle()
        }
    }

    private func presentMinigames() {
        let introScene = FBIntroScene()
        introScene.onSelect = { [weak self] value in self?.presentScene(value) }
        scene = introScene
        scene.viewport = view.bounds
        gameView.scene = scene
        gameView.setNeedsDisplay()
    }

    private func presentNightIntro() {
        let introScene = FBNightIntroScene(night: FBGameState.shared.night)
        introScene.onComplete = { [weak self] in self?.presentOffice() }
        scene = introScene
        scene.viewport = view.bounds
        gameView.scene = scene
        gameView.setNeedsDisplay()
    }

    private func nightCleared() {
        let state = FBGameState.shared
        let finalNight: Bool
        switch state.night {
        case .number(let value): finalNight = value >= 6
        case .mode: finalNight = false
        }

        if finalNight {
            state.canContinue = false
        }
        switch state.night {
        case .number(let value):
            state.night = .number(value + 1)
        case .mode(let text):
            // Endless repeats its rounds; Custom repeats the selected challenge.
            state.night = .mode(text)
        }
        state.save()

        // 2.2.3 SimpleScripts night_clear(): audio_stop_all(); play sfx6AM; go to NightClear.
        FBAudio.shared.stopAll()
        FBAudio.shared.playSFX("sfx6AM")

        let clearScene = FBNightClearScene(finalNight: finalNight)
        clearScene.onNext = { [weak self] in self?.presentNightIntro() }
        clearScene.onMenu = { [weak self] in self?.presentTitle() }
        scene = clearScene
        scene.viewport = view.bounds
        gameView.scene = scene
        gameView.setNeedsDisplay()
    }

    private func presentGameOver() {
        let gameOverScene = FBGameOverScene()
        gameOverScene.onRetry = { [weak self] in self?.presentNightIntro() }
        gameOverScene.onMenu = { [weak self] in self?.presentTitle() }
        scene = gameOverScene
        scene.viewport = view.bounds
        gameView.scene = scene
        gameView.setNeedsDisplay()
    }

    @objc private func willResignActive() {
        scene.perform(.systemPause)
        FBGameState.shared.save()
        FBLog.info("State saved", source: "save")
    }
}

/// Drawing surface. The scene is drawn into the current CGContext so no
/// Metal/OpenGL setup is required for the 2D pixel-art slices.
final class FBGameView: UIView {
    weak var scene: FBScene?
    var onPointer: ((CGPoint, FBPointerPhase) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        isMultipleTouchEnabled = false
        contentMode = .redraw
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        scene?.draw(in: context, bounds: bounds)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        onPointer?(point, .began)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        onPointer?(point, .moved)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        onPointer?(point, .ended)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        onPointer?(point, .cancelled)
    }
}
