import Flutter
import UIKit
import GoogleMaps // 1. Import GoogleMaps

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // 2. IMPORTANT: Replace this placeholder with YOUR actual key!
    GMSServices.provideAPIKey("AIzaSyACySJ3fHfC23lcy4m7yeEq9GM2aHOC4Ds") 
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

