import Flutter
import ImageIO
import UIKit
import UniformTypeIdentifiers
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // vibra/device: the phone's IANA time zone (e.g. Asia/Kolkata) for local-time pushes.
    if let device = engineBridge.pluginRegistry.registrar(forPlugin: "VibraDevice") {
      FlutterMethodChannel(name: "vibra/device", binaryMessenger: device.messenger()).setMethodCallHandler {
        call, result in
        call.method == "timezone" ? result(TimeZone.current.identifier) : result(FlutterMethodNotImplemented)
      }
    }
    // vibra/live: Live Activities (AN-01).
    if let live = engineBridge.pluginRegistry.registrar(forPlugin: "VibraLive") {
      LiveActivityBridge.register(live.messenger())
    }
    // vibra/notify: a chat read in the app takes its notifications away (AN-03).
    if let notify = engineBridge.pluginRegistry.registrar(forPlugin: "VibraNotify") {
      FlutterMethodChannel(name: "vibra/notify", binaryMessenger: notify.messenger()).setMethodCallHandler {
        call, result in
        guard call.method == "clearChat", let chatId = (call.arguments as? [String: Any])?["chatId"] as? String
        else { return result(FlutterMethodNotImplemented) }
        let center = UNUserNotificationCenter.current()
        center.getDeliveredNotifications { delivered in
          let ids = delivered.filter { $0.request.content.threadIdentifier == "chat-\(chatId)" }.map(\.request.identifier)
          center.removeDeliveredNotifications(withIdentifiers: ids)
        }
        result(nil)
      }
    }
    // vibra/widgets: home-screen widgets (AN-02).
    if let widgets = engineBridge.pluginRegistry.registrar(forPlugin: "VibraWidgets") {
      HomeWidgetsBridge.register(widgets.messenger())
    }
    // vibra/image: resize a photo and encode it as WebP under a size limit (lib/core/media).
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VibraImage") else { return }
    let channel = FlutterMethodChannel(name: "vibra/image", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "encodeWebp", let args = call.arguments as? [String: Any],
        let path = args["path"] as? String, let maxSide = args["maxSide"] as? Int,
        let maxBytes = args["maxBytes"] as? Int
      else { return result(FlutterMethodNotImplemented) }
      DispatchQueue.global(qos: .userInitiated).async {
        let outcome = WebpEncoder.encode(path: path, maxSide: maxSide, maxBytes: maxBytes)
        DispatchQueue.main.async {
          switch outcome {
          case .success(let map): result(map)
          case .failure(let e): result(FlutterError(code: e.code, message: e.message, details: nil))
          }
        }
      }
    }
  }
}

/// Mirrors the Android encoder. ImageIO can only write WebP where the OS ships a WebP encoder;
/// elsewhere this returns WEBP_UNSUPPORTED (to be settled with the iOS checks in F-10).
enum WebpEncoder {
  struct Failure: Error {
    let code: String
    let message: String
  }

  static func encode(path: String, maxSide: Int, maxBytes: Int) -> Result<[String: Any], Failure> {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else {
      return .failure(Failure(code: "NOT_AN_IMAGE", message: "Not an image"))
    }
    let webp = UTType.webP.identifier as CFString
    guard let supported = CGImageDestinationCopyTypeIdentifiers() as? [String], supported.contains(webp as String) else {
      return .failure(Failure(code: "WEBP_UNSUPPORTED", message: "This iOS version cannot encode WebP"))
    }
    var side = maxSide
    while side >= 320 {
      // Thumbnail from the source applies the EXIF orientation and scales the longest side.
      let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: side,
      ]
      guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
        return .failure(Failure(code: "NOT_AN_IMAGE", message: "Could not decode the image"))
      }
      for quality in [0.85, 0.75, 0.65, 0.55, 0.45, 0.35] {
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, webp, 1, nil) else { break }
        CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        if CGImageDestinationFinalize(dest), data.length <= maxBytes {
          return .success([
            "bytes": FlutterStandardTypedData(bytes: data as Data), "width": image.width, "height": image.height,
            "quality": Int(quality * 100),
          ])
        }
      }
      side = Int(Double(side) * 0.8)
    }
    return .failure(Failure(code: "TOO_LARGE", message: "Could not make the image small enough"))
  }
}
