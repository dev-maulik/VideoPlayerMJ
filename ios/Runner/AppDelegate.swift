import AVFoundation
import AVKit
import Flutter
import LocalAuthentication
import MediaPlayer
import Photos
import PhotosUI
import UIKit
import UniformTypeIdentifiers
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, PHPickerViewControllerDelegate {
  private var toolsChannel: FlutterMethodChannel?
  private var remoteCommandsConfigured = false
  private var photoPickerResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    configureAudioSession()
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func configureAudioSession() {
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(
        .playback,
        mode: .moviePlayback,
        options: [.allowAirPlay, .allowBluetoothA2DP]
      )
      try session.setActive(true)
    } catch {
      NSLog("PlayAll AVAudioSession error: \(error.localizedDescription)")
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "IosToolsPlugin") {
      let channel = FlutterMethodChannel(
        name: "com.playall.videoplayer/ios_tools",
        binaryMessenger: registrar.messenger()
      )
      self.toolsChannel = channel
      setupRemoteCommands()

      channel.setMethodCallHandler { [weak self] call, result in
        switch call.method {
        case "showAirPlayPicker":
          DispatchQueue.main.async {
            self?.presentAirPlayPicker()
            result(true)
          }
        case "extractAudio":
          guard let args = call.arguments as? [String: Any],
                let inputPath = args["inputPath"] as? String,
                let outputPath = args["outputPath"] as? String else {
            result(FlutterError(code: "INVALID_ARGS", message: "Missing inputPath/outputPath", details: nil))
            return
          }
          self?.extractAudio(inputPath: inputPath, outputPath: outputPath, result: result)
        case "requestNotificationPermission":
          self?.requestNotificationPermission(result: result)
        case "scheduleAutomatedNotifications":
          self?.scheduleAutomatedNotifications(result: result)
        case "cancelAutomatedNotifications":
          UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
          result(true)
        case "authenticateBiometrics":
          let reason = (call.arguments as? [String: Any])?["reason"] as? String ?? "Unlock PlayAll Private Vault"
          self?.authenticateBiometrics(reason: reason, result: result)
        case "fetchPhotosVideos":
          self?.fetchPhotosVideos(result: result)
        case "pickFromPhotos":
          DispatchQueue.main.async {
            self?.presentPhotosPicker(result: result)
          }
        case "extractVideoMetadata":
          guard let args = call.arguments as? [String: Any],
                let path = args["path"] as? String else {
            result(FlutterError(code: "INVALID_ARGS", message: "Missing path", details: nil))
            return
          }
          self?.extractVideoMetadata(path: path, result: result)
        case "resolvePhotoVideoPath":
          guard let args = call.arguments as? [String: Any],
                let assetId = args["assetId"] as? String else {
            result(FlutterError(code: "INVALID_ARGS", message: "Missing assetId", details: nil))
            return
          }
          self?.resolvePhotoVideoPath(assetId: assetId, result: result)
        case "updateNowPlaying":
          guard let args = call.arguments as? [String: Any] else {
            result(false)
            return
          }
          self?.updateNowPlaying(args: args)
          result(true)
        case "clearNowPlaying":
          DispatchQueue.main.async {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
          }
          result(true)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

  // MARK: - Lock Screen & Control Center Now Playing

  private func setupRemoteCommands() {
    if remoteCommandsConfigured { return }
    remoteCommandsConfigured = true

    DispatchQueue.main.async {
      UIApplication.shared.beginReceivingRemoteControlEvents()
    }

    let center = MPRemoteCommandCenter.shared()
    center.playCommand.isEnabled = true
    center.playCommand.addTarget { [weak self] _ in
      self?.toolsChannel?.invokeMethod("remoteCommand", arguments: ["action": "play"])
      return .success
    }

    center.pauseCommand.isEnabled = true
    center.pauseCommand.addTarget { [weak self] _ in
      self?.toolsChannel?.invokeMethod("remoteCommand", arguments: ["action": "pause"])
      return .success
    }

    center.togglePlayPauseCommand.isEnabled = true
    center.togglePlayPauseCommand.addTarget { [weak self] _ in
      self?.toolsChannel?.invokeMethod("remoteCommand", arguments: ["action": "toggle"])
      return .success
    }

    center.nextTrackCommand.isEnabled = true
    center.nextTrackCommand.addTarget { [weak self] _ in
      self?.toolsChannel?.invokeMethod("remoteCommand", arguments: ["action": "next"])
      return .success
    }

    center.previousTrackCommand.isEnabled = true
    center.previousTrackCommand.addTarget { [weak self] _ in
      self?.toolsChannel?.invokeMethod("remoteCommand", arguments: ["action": "previous"])
      return .success
    }

    center.changePlaybackPositionCommand.isEnabled = true
    center.changePlaybackPositionCommand.addTarget { [weak self] event in
      guard let posEvent = event as? MPChangePlaybackPositionCommandEvent else {
        return .commandFailed
      }
      self?.toolsChannel?.invokeMethod(
        "remoteCommand",
        arguments: [
          "action": "seek",
          "positionMs": Int(posEvent.positionTime * 1000),
        ]
      )
      return .success
    }
  }

  private func updateNowPlaying(args: [String: Any]) {
    configureAudioSession()
    let title = args["title"] as? String ?? "PlayAll"
    let artist = args["artist"] as? String ?? "PlayAll Player"
    let album = args["album"] as? String ?? ""
    let durationSec = args["durationSec"] as? Double ?? 0.0
    let positionSec = args["positionSec"] as? Double ?? 0.0
    let rate = args["rate"] as? Double ?? 1.0
    let isPlaying = args["isPlaying"] as? Bool ?? false

    var info: [String: Any] = [
      MPMediaItemPropertyTitle: title,
      MPMediaItemPropertyArtist: artist,
      MPNowPlayingInfoPropertyElapsedPlaybackTime: max(0.0, positionSec),
      MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? rate : 0.0,
      MPNowPlayingInfoPropertyDefaultPlaybackRate: rate,
    ]
    if !album.isEmpty {
      info[MPMediaItemPropertyAlbumTitle] = album
    }
    if durationSec > 0 {
      info[MPMediaItemPropertyPlaybackDuration] = durationSec
    }

    DispatchQueue.main.async {
      MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
  }

  // MARK: - Photos Library Video Scanner

  private func fetchPhotosVideos(result: @escaping FlutterResult) {
    let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    if status == .notDetermined {
      PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] newStatus in
        self?.loadPhotosAssets(status: newStatus, result: result)
      }
    } else {
      loadPhotosAssets(status: status, result: result)
    }
  }

  private func loadPhotosAssets(status: PHAuthorizationStatus, result: @escaping FlutterResult) {
    let statusName: String
    switch status {
    case .authorized:
      statusName = "authorized"
    case .limited:
      statusName = "limited"
    case .denied, .restricted:
      statusName = "denied"
      DispatchQueue.main.async {
        result(["status": statusName, "videos": []])
      }
      return
    default:
      statusName = "unknown"
      DispatchQueue.main.async {
        result(["status": statusName, "videos": []])
      }
      return
    }

    DispatchQueue.global(qos: .userInitiated).async {
      let options = PHFetchOptions()
      options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
      let assets = PHAsset.fetchAssets(with: .video, options: options)

      let thumbDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        .first!
        .appendingPathComponent("PlayAllThumbs", isDirectory: true)
      try? FileManager.default.createDirectory(at: thumbDir, withIntermediateDirectories: true)

      let imageManager = PHImageManager.default()
      let reqOptions = PHImageRequestOptions()
      reqOptions.isSynchronous = true
      reqOptions.deliveryMode = .fastFormat
      reqOptions.resizeMode = .fast
      reqOptions.isNetworkAccessAllowed = false

      var items: [[String: Any]] = []
      let isoFormatter = ISO8601DateFormatter()

      assets.enumerateObjects { asset, _, _ in
        let resources = PHAssetResource.assetResources(for: asset)
        let originalName = resources.first?.originalFilename ?? "Video.mp4"
        let title = (originalName as NSString).deletingPathExtension
        let fileSize = (resources.first?.value(forKey: "fileSize") as? Int64) ?? 0
        let safeId = asset.localIdentifier.replacingOccurrences(of: "/", with: "_")
        let thumbUrl = thumbDir.appendingPathComponent("\(safeId).jpg")

        if !FileManager.default.fileExists(atPath: thumbUrl.path) {
          imageManager.requestImage(
            for: asset,
            targetSize: CGSize(width: 320, height: 240),
            contentMode: .aspectFill,
            options: reqOptions
          ) { image, _ in
            if let img = image, let data = img.jpegData(compressionQuality: 0.75) {
              try? data.write(to: thumbUrl)
            }
          }
        }

        items.append([
          "id": asset.localIdentifier,
          "title": title.isEmpty ? "Video" : title,
          "durationMs": Int(asset.duration * 1000),
          "sizeBytes": Int(fileSize),
          "createdAt": isoFormatter.string(from: asset.creationDate ?? Date()),
          "thumbnailPath": FileManager.default.fileExists(atPath: thumbUrl.path) ? thumbUrl.path : "",
          "extension": (originalName as NSString).pathExtension.uppercased(),
        ])
      }

      DispatchQueue.main.async {
        result([
          "status": statusName,
          "videos": items,
        ])
      }
    }
  }

  private func resolvePhotoVideoPath(assetId: String, result: @escaping FlutterResult) {
    let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [assetId], options: nil)
    guard let asset = fetch.firstObject else {
      result(FlutterError(code: "NOT_FOUND", message: "Video asset not found in Photos.", details: nil))
      return
    }

    let options = PHVideoRequestOptions()
    options.version = .current
    options.deliveryMode = .highQualityFormat
    options.isNetworkAccessAllowed = true

    PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { avAsset, _, info in
      if let urlAsset = avAsset as? AVURLAsset {
        DispatchQueue.main.async {
          result(urlAsset.url.path)
        }
        return
      }

      if let avAsset = avAsset {
        let safeId = assetId.replacingOccurrences(of: "/", with: "_")
        let outUrl = FileManager.default.temporaryDirectory.appendingPathComponent("playall_\(safeId).mp4")
        try? FileManager.default.removeItem(at: outUrl)
        guard let exporter = AVAssetExportSession(asset: avAsset, presetName: AVAssetExportPresetHighestQuality) else {
          DispatchQueue.main.async {
            result(FlutterError(code: "EXPORT_ERROR", message: "Could not export Photos video.", details: nil))
          }
          return
        }
        exporter.outputURL = outUrl
        exporter.outputFileType = .mp4
        exporter.exportAsynchronously {
          DispatchQueue.main.async {
            if exporter.status == .completed {
              result(outUrl.path)
            } else {
              result(FlutterError(
                code: "EXPORT_FAILED",
                message: exporter.error?.localizedDescription ?? "Failed to load Photos video.",
                details: nil
              ))
            }
          }
        }
        return
      }

      let errMsg = (info?[PHImageErrorKey] as? NSError)?.localizedDescription ?? "Video is stored in iCloud or unavailable."
      DispatchQueue.main.async {
        result(FlutterError(code: "UNAVAILABLE", message: errMsg, details: nil))
      }
    }
  }

  // MARK: - Notifications & Biometrics

  private func requestNotificationPermission(result: @escaping FlutterResult) {
    UNUserNotificationCenter.current().requestAuthorization(
      options: [.alert, .badge, .sound]
    ) { granted, _ in
      DispatchQueue.main.async {
        result(granted)
      }
    }
  }

  private func scheduleAutomatedNotifications(result: @escaping FlutterResult) {
    let center = UNUserNotificationCenter.current()
    center.removeAllPendingNotificationRequests()

    let welcomeContent = UNMutableNotificationContent()
    welcomeContent.title = "PlayAll — Ready to Watch"
    welcomeContent.body = "Import your videos, music, or M3U playlists and enjoy smooth HD playback."
    welcomeContent.sound = .default
    let welcomeTrigger = UNTimeIntervalNotificationTrigger(timeInterval: 7200, repeats: false)
    center.add(UNNotificationRequest(
      identifier: "playall_welcome_reminder",
      content: welcomeContent,
      trigger: welcomeTrigger
    ))

    var dailyDate = DateComponents()
    dailyDate.hour = 20
    dailyDate.minute = 0
    let dailyContent = UNMutableNotificationContent()
    dailyContent.title = "Movie & Music Time"
    dailyContent.body = "Pick up right where you left off in PlayAll."
    dailyContent.sound = .default
    let dailyTrigger = UNCalendarNotificationTrigger(dateMatching: dailyDate, repeats: true)
    center.add(UNNotificationRequest(
      identifier: "playall_daily_evening",
      content: dailyContent,
      trigger: dailyTrigger
    ))

    result(true)
  }

  private func authenticateBiometrics(reason: String, result: @escaping FlutterResult) {
    let context = LAContext()
    var error: NSError?
    if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
      context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, _ in
        DispatchQueue.main.async {
          result(success)
        }
      }
    } else {
      result(false)
    }
  }

  // MARK: - Native iOS Photos Picker (PHPickerViewController)

  private func presentPhotosPicker(result: @escaping FlutterResult) {
    if photoPickerResult != nil {
      result(FlutterError(code: "IN_PROGRESS", message: "Photos picker already open.", details: nil))
      return
    }
    guard let windowScene = UIApplication.shared.connectedScenes
      .compactMap({ $0 as? UIWindowScene })
      .first,
      let rootVC = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
      result([])
      return
    }

    var config = PHPickerConfiguration(photoLibrary: .shared())
    config.filter = .videos
    config.selectionLimit = 0
    config.preferredAssetRepresentationMode = .current

    let picker = PHPickerViewController(configuration: config)
    picker.delegate = self
    self.photoPickerResult = result

    var topVC = rootVC
    while let presented = topVC.presentedViewController {
      topVC = presented
    }
    topVC.present(picker, animated: true)
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let pendingResult = self.photoPickerResult else { return }
    self.photoPickerResult = nil

    if results.isEmpty {
      pendingResult([])
      return
    }

    let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    let mediaDir = docsDir.appendingPathComponent("PlayAllMedia", isDirectory: true)
    try? FileManager.default.createDirectory(at: mediaDir, withIntermediateDirectories: true)

    let thumbDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
      .first!
      .appendingPathComponent("PlayAllThumbs", isDirectory: true)
    try? FileManager.default.createDirectory(at: thumbDir, withIntermediateDirectories: true)

    let group = DispatchGroup()
    let lock = NSLock()
    var savedItems: [[String: Any]] = []

    for item in results {
      let provider = item.itemProvider
      let typeId: String
      if provider.hasItemConformingToTypeIdentifier(UTType.movie.identifier) {
        typeId = UTType.movie.identifier
      } else if provider.hasItemConformingToTypeIdentifier(UTType.video.identifier) {
        typeId = UTType.video.identifier
      } else {
        continue
      }

      group.enter()
      provider.loadFileRepresentation(forTypeIdentifier: typeId) { url, _ in
        defer { group.leave() }
        guard let srcUrl = url else { return }
        let ext = srcUrl.pathExtension.isEmpty ? "mov" : srcUrl.pathExtension
        let base = provider.suggestedName ?? srcUrl.deletingPathExtension().lastPathComponent
        let safeBase = (base.isEmpty ? "video" : base)
          .replacingOccurrences(of: "/", with: "_")
          .replacingOccurrences(of: ":", with: "_")
        let stamp = Int(Date().timeIntervalSince1970 * 1000)
        let destName = "\(stamp)_\(safeBase).\(ext)"
        let destUrl = mediaDir.appendingPathComponent(destName)
        try? FileManager.default.removeItem(at: destUrl)

        do {
          try FileManager.default.copyItem(at: srcUrl, to: destUrl)

          let avAsset = AVURLAsset(url: destUrl)
          let sec = CMTimeGetSeconds(avAsset.duration)
          let durationMs = (sec.isFinite && sec > 0) ? Int(sec * 1000) : 0
          let attrs = try? FileManager.default.attributesOfItem(atPath: destUrl.path)
          let sizeBytes = (attrs?[.size] as? NSNumber)?.intValue ?? 0

          let thumbUrl = thumbDir.appendingPathComponent("\(stamp)_\(safeBase).jpg")
          let generator = AVAssetImageGenerator(asset: avAsset)
          generator.appliesPreferredTrackTransform = true
          generator.maximumSize = CGSize(width: 400, height: 300)
          if let cgImg = try? generator.copyCGImage(at: CMTime(seconds: 0.5, preferredTimescale: 600), actualTime: nil) {
            let uiImg = UIImage(cgImage: cgImg)
            if let jpg = uiImg.jpegData(compressionQuality: 0.78) {
              try? jpg.write(to: thumbUrl)
            }
          }

          lock.lock()
          savedItems.append([
            "path": destUrl.path,
            "title": safeBase,
            "durationMs": durationMs,
            "sizeBytes": sizeBytes,
            "thumbnailPath": FileManager.default.fileExists(atPath: thumbUrl.path) ? thumbUrl.path : "",
          ])
          lock.unlock()
        } catch {
          NSLog("PlayAll PHPicker copy error: \(error.localizedDescription)")
        }
      }
    }

    group.notify(queue: .main) {
      pendingResult(savedItems)
    }
  }

  private func extractVideoMetadata(path: String, result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .userInitiated).async {
      let url = URL(fileURLWithPath: path)
      let avAsset = AVURLAsset(url: url)
      let sec = CMTimeGetSeconds(avAsset.duration)
      let durationMs = (sec.isFinite && sec > 0) ? Int(sec * 1000) : 0
      let attrs = try? FileManager.default.attributesOfItem(atPath: path)
      let sizeBytes = (attrs?[.size] as? NSNumber)?.intValue ?? 0

      let thumbDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        .first!
        .appendingPathComponent("PlayAllThumbs", isDirectory: true)
      try? FileManager.default.createDirectory(at: thumbDir, withIntermediateDirectories: true)

      let thumbName = "\(path.hashValue.magnitude).jpg"
      let thumbUrl = thumbDir.appendingPathComponent(thumbName)
      if !FileManager.default.fileExists(atPath: thumbUrl.path) {
        let generator = AVAssetImageGenerator(asset: avAsset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 400, height: 300)
        if let cgImg = try? generator.copyCGImage(at: CMTime(seconds: 0.5, preferredTimescale: 600), actualTime: nil) {
          let uiImg = UIImage(cgImage: cgImg)
          if let jpg = uiImg.jpegData(compressionQuality: 0.78) {
            try? jpg.write(to: thumbUrl)
          }
        }
      }

      DispatchQueue.main.async {
        result([
          "durationMs": durationMs,
          "sizeBytes": sizeBytes,
          "thumbnailPath": FileManager.default.fileExists(atPath: thumbUrl.path) ? thumbUrl.path : "",
        ])
      }
    }
  }

  // MARK: - AirPlay & Audio Extraction

  private func presentAirPlayPicker() {
    guard let windowScene = UIApplication.shared.connectedScenes
      .compactMap({ $0 as? UIWindowScene })
      .first,
      let rootView = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController?.view else {
      return
    }
    let picker = AVRoutePickerView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
    picker.isHidden = true
    rootView.addSubview(picker)
    for subview in picker.subviews {
      if let button = subview as? UIButton {
        button.sendActions(for: .touchUpInside)
        break
      }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
      picker.removeFromSuperview()
    }
  }

  private func extractAudio(inputPath: String, outputPath: String, result: @escaping FlutterResult) {
    let inputURL = URL(fileURLWithPath: inputPath)
    let outputURL = URL(fileURLWithPath: outputPath)
    try? FileManager.default.removeItem(at: outputURL)

    let asset = AVURLAsset(url: inputURL)
    guard let exportSession = AVAssetExportSession(
      asset: asset,
      presetName: AVAssetExportPresetAppleM4A
    ) else {
      result(FlutterError(
        code: "UNSUPPORTED_FORMAT",
        message: "iOS AVAssetExportSession supports MP4/MOV/M4V containers natively.",
        details: nil
      ))
      return
    }

    exportSession.outputURL = outputURL
    exportSession.outputFileType = .m4a
    exportSession.exportAsynchronously {
      DispatchQueue.main.async {
        switch exportSession.status {
        case .completed:
          result(outputPath)
        case .failed:
          result(FlutterError(
            code: "EXPORT_FAILED",
            message: exportSession.error?.localizedDescription ?? "Audio extraction failed.",
            details: nil
          ))
        case .cancelled:
          result(FlutterError(code: "CANCELLED", message: "Audio extraction cancelled.", details: nil))
        default:
          result(FlutterError(code: "UNKNOWN", message: "Unexpected export status.", details: nil))
        }
      }
    }
  }
}
