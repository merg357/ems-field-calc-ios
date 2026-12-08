import Foundation
import UIKit
import WebKit
import Capacitor
import UserNotifications
import AudioToolbox

/// EmsBridgePlugin — iOS counterpart of the Android shell's native surface for
/// EMS Field Calc: `BillingBridge` (Play Billing) + `AndroidBridge` (the
/// MainActivity Bridge: notifyNow / scheduleAlarm / scheduleRepeating /
/// cancelAlarm(s) / vibrate / notifStatus / requestNotifs / setCanBack /
/// keepAwake). A document-start user script defines both objects with the
/// exact JS-facing names/signatures the shipped web core already calls;
/// StoreKit 2 (product pro_unlock, $0.99 non-consumable) backs billing and
/// UNUserNotificationCenter backs the alarm surface, so the core runs
/// unchanged apart from the approved iOS cuts (promo-code entry removed;
/// store wording). Billing state is pushed through `window.__onBilling` as a
/// JSON string, matching the Android push format:
///   {"owned": <bool>, "status": ..., "price": "...", "debug": "..."}
/// Synchronous-return Android methods (notifStatus) are served from a
/// JS-side cache that native seeds at document start and refreshes on every
/// change — the same mirror pattern as the Pocket Rescue port. The core's
/// promo-code entry is cut from the iOS copy (Jim's 2026-12-02 ruling:
/// promo-code entry never ships on iOS), so the promo grant path has no
/// writer on this platform (promoGranted() is pinned false in the core).
@objc(EmsBridgePlugin)
public class EmsBridgePlugin: CAPPlugin, CAPBridgedPlugin,
    UNUserNotificationCenterDelegate {

    public let identifier = "EmsBridgePlugin"
    public let jsName = "EmsBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "billingBuy", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "billingRestore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "billingRefresh", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "notifyNow", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "scheduleAlarm", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "scheduleRepeating", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cancelAlarm", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cancelAlarms", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "vibrate", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestNotifs", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "syncNotifStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setKeepAwake", returnType: CAPPluginReturnPromise)
    ]

    private static let shimJS = #"""
(function(){
  if (window.BillingBridge) return;
  function plugin(){ return window.Capacitor && window.Capacitor.Plugins && window.Capacitor.Plugins.EmsBridge; }
  function callNative(name, opts){ var p = plugin(); if (p && p[name]) { try { var r = p[name](opts || {}); if (r && r.catch) r.catch(function(){}); } catch(e){} } }
  window.__prBillingState = '';
  window.__emsNotifStatus = 'prompt';
  window.BillingBridge = {
    getState: function(){ callNative('billingRefresh', {}); return window.__prBillingState || ''; },
    refresh: function(){ callNative('billingRefresh', {}); },
    buy: function(){ callNative('billingBuy', {}); },
    restore: function(){ callNative('billingRestore', {}); }
  };
  window.AndroidBridge = {
    notifyNow: function(id, title, body){ callNative('notifyNow', {id: id, title: title || '', body: body || ''}); },
    scheduleAlarm: function(id, delayMs, title, body){ callNative('scheduleAlarm', {id: id, delayMs: delayMs, title: title || '', body: body || ''}); },
    scheduleRepeating: function(id, delayMs, intervalMs, title, body){ callNative('scheduleRepeating', {id: id, delayMs: delayMs, intervalMs: intervalMs, title: title || '', body: body || ''}); },
    cancelAlarm: function(id){ callNative('cancelAlarm', {id: id}); },
    cancelAlarms: function(){ callNative('cancelAlarms', {}); },
    vibrate: function(ms){ callNative('vibrate', {ms: ms || 0}); },
    notifStatus: function(){ callNative('syncNotifStatus', {}); return window.__emsNotifStatus || 'prompt'; },
    requestNotifs: function(){ callNative('requestNotifs', {}); },
    setCanBack: function(can){ window.__emsCanBack = !!can; },
    keepAwake: function(on){ callNative('setKeepAwake', {on: !!on}); }
  };
})();
"""#

    private let store = StoreKitManager()

    override public func load() {
        if let webView = bridge?.webView {
            webView.configuration.userContentController.addUserScript(
                WKUserScript(source: EmsBridgePlugin.shimJS, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        UNUserNotificationCenter.current().delegate = self
        store.onState = { [weak self] json in self?.pushBilling(json) }
        store.onToast = { [weak self] msg in self?.toast(msg) }
        store.refresh()
        refreshNotifCache()
        NotificationCenter.default.addObserver(self, selector: #selector(appDidBecomeActive),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
        for delay in [2.0, 5.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                self.pushBilling(self.store.stateJSON())
                self.refreshNotifCache()
            }
        }
    }

    @objc private func appDidBecomeActive() {
        store.refresh()
        refreshNotifCache()
        eval("window.__onNativeResume&&window.__onNativeResume()")
    }

    private func eval(_ js: String) {
        DispatchQueue.main.async { [weak self] in
            self?.bridge?.webView?.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func jsStringLiteral(_ s: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [s]),
              let arr = String(data: data, encoding: .utf8),
              arr.count >= 2 else { return "\"\"" }
        return String(arr.dropFirst().dropLast())
    }

    private func pushBilling(_ json: String) {
        eval("window.__prBillingState=\(jsStringLiteral(json));window.__onBilling&&window.__onBilling(\(jsStringLiteral(json)))")
    }

    private func pushNotifStatus(_ status: String) {
        eval("window.__emsNotifStatus=\(jsStringLiteral(status))")
    }

    private func toast(_ msg: String) {
        eval("window.toast&&window.toast(\(jsStringLiteral(msg)));window.toastMsg&&window.toastMsg(\(jsStringLiteral(msg)))")
    }

    private func refreshNotifCache() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            let s: String
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral: s = "granted"
            case .denied: s = "denied"
            default: s = "prompt"
            }
            self?.pushNotifStatus(s)
        }
    }

    // MARK: - Billing

    @objc func billingBuy(_ call: CAPPluginCall) { store.buy(); call.resolve() }
    @objc func billingRestore(_ call: CAPPluginCall) { store.restore(); call.resolve() }
    @objc func billingRefresh(_ call: CAPPluginCall) { store.refresh(); call.resolve() }

    // MARK: - Alarms / notifications (AndroidBridge surface)

    private func alarmIdentifier(_ id: Int) -> String { "emsalarm-\(id)" }

    private func makeContent(title: String, body: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title.isEmpty ? "EMS Field Calc" : title
        content.body = body
        content.sound = .default
        return content
    }

    @objc func notifyNow(_ call: CAPPluginCall) {
        let id = call.getInt("id") ?? 0
        let content = makeContent(title: call.getString("title") ?? "",
                                  body: call.getString("body") ?? "")
        let request = UNNotificationRequest(
            identifier: "emsnow-\(id)-\(Int(Date().timeIntervalSince1970 * 1000))",
            content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
        call.resolve()
    }

    @objc func scheduleAlarm(_ call: CAPPluginCall) {
        let id = call.getInt("id") ?? 0
        let delayMs = call.getDouble("delayMs") ?? 0
        let content = makeContent(title: call.getString("title") ?? "",
                                  body: call.getString("body") ?? "")
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(delayMs / 1000.0, 1.0), repeats: false)
        let request = UNNotificationRequest(identifier: alarmIdentifier(id),
                                            content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
        call.resolve()
    }

    @objc func scheduleRepeating(_ call: CAPPluginCall) {
        // Android's receiver re-arms itself after each fire; iOS cannot run
        // code on notification delivery with the app dead, so the repeating
        // backup is emulated with a series of one-shot requests at
        // delay + k*interval (12 cycles). The in-page timer stays primary —
        // the same honest limit the Android build documents for deep Doze.
        let id = call.getInt("id") ?? 0
        let delayMs = call.getDouble("delayMs") ?? 0
        let intervalMs = call.getDouble("intervalMs") ?? 0
        let content = makeContent(title: call.getString("title") ?? "",
                                  body: call.getString("body") ?? "")
        let center = UNUserNotificationCenter.current()
        let base = alarmIdentifier(id)
        for k in 0..<12 {
            let fireMs = delayMs + Double(k) * intervalMs
            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(fireMs / 1000.0, 1.0), repeats: false)
            let request = UNNotificationRequest(identifier: "\(base)-\(k)",
                                                content: content, trigger: trigger)
            center.add(request, withCompletionHandler: nil)
        }
        call.resolve()
    }

    @objc func cancelAlarm(_ call: CAPPluginCall) {
        let id = call.getInt("id") ?? 0
        let base = alarmIdentifier(id)
        var identifiers = [base]
        for k in 0..<12 { identifiers.append("\(base)-\(k)") }
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: identifiers)
        call.resolve()
    }

    @objc func cancelAlarms(_ call: CAPPluginCall) {
        // Android cancels its seven fixed alarm IDs (O2, epi, CPR, custom
        // slots); this app schedules no other notifications, so clearing all
        // pending requests is the matching semantic.
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        call.resolve()
    }

    @objc func vibrate(_ call: CAPPluginCall) {
        // iOS exposes no duration-parameterised vibration; the system
        // vibration is the closest equivalent of Android's vibrate(ms).
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        call.resolve()
    }

    @objc func requestNotifs(_ call: CAPPluginCall) {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] _, _ in
                self?.refreshNotifCache()
            }
        call.resolve()
    }

    @objc func syncNotifStatus(_ call: CAPPluginCall) {
        refreshNotifCache()
        call.resolve()
    }

    @objc func setKeepAwake(_ call: CAPPluginCall) {
        let on = call.getBool("on") ?? false
        DispatchQueue.main.async {
            UIApplication.shared.isIdleTimerDisabled = on
        }
        call.resolve()
    }

    // MARK: - UNUserNotificationCenterDelegate

    public func userNotificationCenter(_ center: UNUserNotificationCenter,
                                       willPresent notification: UNNotification,
                                       withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
