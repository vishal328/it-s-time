import Flutter
import Photos
import UIKit

/// Chat photos (lib/core/media/photo_actions.dart): Save adds the photo to Photos (add-only access),
/// Share opens the system share sheet. Errors: NO_ACCESS, FAILED.
enum PhotoActions {
  static func register(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "vibra/photo", binaryMessenger: messenger).setMethodCallHandler { call, result in
      guard let path = (call.arguments as? [String: Any])?["path"] as? String,
        let image = UIImage(contentsOfFile: path)
      else { return result(FlutterError(code: "FAILED", message: "not an image", details: nil)) }
      switch call.method {
      case "save": save(image, result)
      case "share": share(image, result)
      default: result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func save(_ image: UIImage, _ result: @escaping FlutterResult) {
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      guard status == .authorized || status == .limited else {
        return DispatchQueue.main.async {
          result(FlutterError(code: "NO_ACCESS", message: "Photos access refused", details: nil))
        }
      }
      // As a JPEG image: Photos takes it everywhere (a WebP file is not accepted on every iOS).
      PHPhotoLibrary.shared().performChanges({
        PHAssetChangeRequest.creationRequestForAsset(from: image)
      }) { ok, error in
        DispatchQueue.main.async {
          ok ? result(nil) : result(FlutterError(code: "FAILED", message: error?.localizedDescription, details: nil))
        }
      }
    }
  }

  private static func share(_ image: UIImage, _ result: @escaping FlutterResult) {
    guard let top = topController() else {
      return result(FlutterError(code: "FAILED", message: "no screen", details: nil))
    }
    let sheet = UIActivityViewController(activityItems: [image], applicationActivities: nil)
    // iPad shows it as a popover from the middle of the screen.
    sheet.popoverPresentationController?.sourceView = top.view
    sheet.popoverPresentationController?.sourceRect = CGRect(
      x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
    sheet.popoverPresentationController?.permittedArrowDirections = []
    top.present(sheet, animated: true)
    result(nil)
  }

  private static func topController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    var top = window?.rootViewController
    while let next = top?.presentedViewController { top = next }
    return top
  }
}
