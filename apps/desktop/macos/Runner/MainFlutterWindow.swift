import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    // Room for the side navigation and a full table; remembered between runs.
    self.setContentSize(NSSize(width: 1280, height: 820))
    self.contentMinSize = NSSize(width: 900, height: 600)
    self.center()
    // The saved frame below is the only memory; the system's own would win over it.
    self.isRestorable = false
    self.setFrameAutosaveName("KhazantiMain")

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
