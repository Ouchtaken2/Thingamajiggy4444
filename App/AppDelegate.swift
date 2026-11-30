import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        FBLog.installCrashHandlers()
        FBLog.info("App launched", source: "app")
        let window = UIWindow(frame: UIScreen.main.bounds)
        let host = GameViewController()
        window.rootViewController = host
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
