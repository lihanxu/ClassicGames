import UIKit

/// 首页和其他游戏竖屏；功夫学家进局后横屏。
enum OrientationLock {
    static var mask: UIInterfaceOrientationMask = .portrait

    static func set(_ mask: UIInterfaceOrientationMask) {
        Self.mask = mask
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        else { return }
        let prefs: UIWindowScene.GeometryPreferences.iOS
        switch mask {
        case .landscape, .landscapeLeft, .landscapeRight:
            prefs = UIWindowScene.GeometryPreferences.iOS(interfaceOrientations: .landscape)
        default:
            prefs = UIWindowScene.GeometryPreferences.iOS(interfaceOrientations: .portrait)
        }
        scene.requestGeometryUpdate(prefs) { _ in }
        UIViewController.attemptRotationToDeviceOrientation()
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        OrientationLock.mask
    }
}
