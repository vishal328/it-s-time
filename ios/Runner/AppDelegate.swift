import AVFoundation
import Flutter
import MediaPlayer
import UIKit
// Alarms: background tasks that keep alarms armed.
import alarm
// For setPluginRegistrantCallback: plugins in the notification action isolate.
import flutter_local_notifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Show reminders and alarms while the app is open, and route taps to Flutter.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    SwiftAlarmPlugin.registerBackgroundTasks()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    // Mark done / Snooze run in a background isolate: give it the plugins.
    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Live Activity buttons and itstime:// links.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ItsTimeLiveBridge") {
      LiveBridge.shared.attach(registrar.messenger())
    }
    // "Start from the best part" for alarm songs.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ItsTimeTrimAudio") {
      AudioTrimmer.attach(registrar.messenger())
    }
    // "Choose from your music": the phone's songs, listed in the app.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ItsTimeDeviceMusic") {
      DeviceMusic.attach(registrar.messenger())
    }
  }
}

/// The alarm plugin plays a file from its start, so for a chosen start
/// point the app makes an .m4a copy that begins there.
enum AudioTrimmer {
  static func attach(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "its_time/trim_audio", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "trim",
            let args = call.arguments as? [String: Any],
            let input = args["input"] as? String,
            let output = args["output"] as? String
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      let startMs = (args["startMs"] as? NSNumber)?.int64Value ?? 0
      trim(input: input, outputBase: output, startMs: startMs) { path in
        DispatchQueue.main.async { result(path) }
      }
    }
  }

  /// Re-encodes from [startMs] to the end as AAC, so MP3, M4A, WAV and
  /// AAC all work. Calls back with the path written, or nil.
  static func trim(input: String, outputBase: String, startMs: Int64, done: @escaping (String?) -> Void) {
    let asset = AVURLAsset(url: URL(fileURLWithPath: input))
    guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
      done(nil)
      return
    }
    let outPath = outputBase + ".m4a"
    let outURL = URL(fileURLWithPath: outPath)
    try? FileManager.default.createDirectory(
      at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? FileManager.default.removeItem(at: outURL)
    let start = CMTime(value: startMs, timescale: 1000)
    export.outputURL = outURL
    export.outputFileType = .m4a
    export.timeRange = CMTimeRange(start: start, duration: .positiveInfinity)
    export.exportAsynchronously {
      done(export.status == .completed ? outPath : nil)
    }
  }
}

/// Songs in the Music library that can be read: downloaded and DRM-free
/// (Apple Music streams and protected songs have no readable file).
enum DeviceMusic {
  static func attach(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "its_time/device_music", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "songs":
        DispatchQueue.global(qos: .userInitiated).async {
          let list = songs()
          DispatchQueue.main.async { result(list) }
        }
      case "copy":
        guard let args = call.arguments as? [String: Any],
              let uri = args["uri"] as? String,
              let output = args["output"] as? String,
              let url = URL(string: uri)
        else {
          result(nil)
          return
        }
        copy(url: url, outputBase: output) { path in
          DispatchQueue.main.async { result(path) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  static func songs() -> [[String: Any]] {
    guard MPMediaLibrary.authorizationStatus() == .authorized else { return [] }
    let items = MPMediaQuery.songs().items ?? []
    return items.compactMap { item in
      guard let url = item.assetURL, !item.hasProtectedAsset, !item.isCloudItem else {
        return nil
      }
      var song: [String: Any] = [
        "id": String(item.persistentID),
        "title": item.title ?? "",
        "durationMs": Int(item.playbackDuration * 1000),
        "uri": url.absoluteString,
      ]
      if let artist = item.artist { song["artist"] = artist }
      return song
    }
    .sorted {
      ($0["title"] as? String ?? "").localizedCaseInsensitiveCompare($1["title"] as? String ?? "")
        == .orderedAscending
    }
  }

  /// Exports the song as .m4a (the library has no plain file to copy).
  static func copy(url: URL, outputBase: String, done: @escaping (String?) -> Void) {
    let asset = AVURLAsset(url: url)
    guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
      done(nil)
      return
    }
    let outPath = outputBase + ".m4a"
    let outURL = URL(fileURLWithPath: outPath)
    try? FileManager.default.createDirectory(
      at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? FileManager.default.removeItem(at: outURL)
    export.outputURL = outURL
    export.outputFileType = .m4a
    export.exportAsynchronously {
      done(export.status == .completed ? outPath : nil)
    }
  }
}
