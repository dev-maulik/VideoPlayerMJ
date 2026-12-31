import AVFoundation
import AVKit
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    configureAudioSession()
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
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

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
