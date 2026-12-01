import UIKit

final class GameViewController: UIViewController {

    private let gameView = FBGameView()
    private let overlay = TouchOverlayView()
    private let loop = FBGameLoop()
    private var scene: FBScene = FBIntroScene()
    private var intro: FBIntroScene { scene as! FBIntroScene }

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

        intro.onSelect = { [weak self] index in self?.presentScene(index) }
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
        case 4: presentOffice()
        default:
            scene = FBIntroScene()
            (scene as! FBIntroScene).onSelect = { [weak self] value in self?.presentScene(value) }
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
