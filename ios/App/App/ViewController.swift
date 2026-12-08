import UIKit
import Capacitor

/// Bridge view controller for EMS Field Calc. Registers the app-local
/// EmsBridgePlugin plugin before the page loads.
class ViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(EmsBridgePlugin())
    }
}
