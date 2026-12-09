import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/// UIScene lifecycle adoption (required on iOS 27+).
/// The window and FlutterViewController are created from Main.storyboard via
/// `UISceneStoryboardFile` in Info.plist; this delegate just holds the window.
class SceneDelegate: UIResponder, UIWindowSceneDelegate {
  var window: UIWindow?

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    // Expose the scene's window to FlutterAppDelegate so plugins that read
    // `UIApplication.shared.delegate?.window` keep working.
    if let appDelegate = UIApplication.shared.delegate as? FlutterAppDelegate {
      appDelegate.window = window
    }
  }
}
