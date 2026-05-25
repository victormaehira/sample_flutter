import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let channel = FlutterMethodChannel(
      name: "com.example.sample_flutter/bearer_key",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )

    channel.setMethodCallHandler { (call, result) in
      switch call.method {
      case "generateBearerKey":
        self.handleGenerateBearerKey(call: call, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    super.awakeFromNib()
  }

  private func handleGenerateBearerKey(call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    let keyLabel = args?["keyLabel"] as? String ?? "sample-bearer-key"
    let applicationTag = args?["applicationTag"] as? String ?? BearerKeyGenerator.defaultApplicationTag

    do {
      let pem = try BearerKeyGenerator.generate(
        keyLabel: keyLabel,
        applicationTag: applicationTag
      )
      result(pem)
    } catch {
      result(FlutterError(
        code: "GENERATE_BEARER_KEY_FAILED",
        message: error.localizedDescription,
        details: nil
      ))
    }
  }
}
