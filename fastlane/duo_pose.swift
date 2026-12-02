import Cocoa
import ApplicationServices

let target = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Open"

guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dt.Devices").first
    ?? NSWorkspace.shared.runningApplications.first(where: { $0.executableURL?.lastPathComponent == "DeviceHub" }) else {
    fputs("DeviceHub is not running. Please open iPhone Duo in Xcode Device Hub first.\n", stderr)
    exit(1)
}

let axApp = AXUIElementCreateApplication(app.processIdentifier)

func attr(_ el: AXUIElement, _ key: String) -> AnyObject? {
    var val: AnyObject?
    AXUIElementCopyAttributeValue(el, key as CFString, &val)
    return val
}

func findButton(in el: AXUIElement, matching desc: String, depth: Int = 0) -> AXUIElement? {
    if depth > 6 { return nil }
    let role = attr(el, kAXRoleAttribute) as? String ?? ""
    if role == "AXButton" {
        let d = attr(el, kAXDescriptionAttribute) as? String ?? ""
        let h = attr(el, kAXHelpAttribute) as? String ?? ""
        if d.caseInsensitiveCompare(desc) == .orderedSame || h.caseInsensitiveCompare(desc) == .orderedSame {
            return el
        }
    }
    if let children = attr(el, kAXChildrenAttribute) as? [AXUIElement] {
        for c in children {
            if let found = findButton(in: c, matching: desc, depth: depth + 1) {
                return found
            }
        }
    }
    return nil
}

guard let windows = attr(axApp, kAXWindowsAttribute) as? [AXUIElement] else {
    fputs("No DeviceHub windows found.\n", stderr)
    exit(1)
}

for w in windows {
    let title = attr(w, kAXTitleAttribute) as? String ?? ""
    if title.contains("iPhone Duo") {
        if let btn = findButton(in: w, matching: target) {
            let err = AXUIElementPerformAction(btn, kAXPressAction as CFString)
            if err == .success {
                print("Pressed '\(target)' on '\(title)'")
                exit(0)
            } else {
                fputs("Failed to press '\(target)': \(err.rawValue)\n", stderr)
                exit(1)
            }
        }
    }
}

fputs("Could not find button '\(target)' on any iPhone Duo window.\n", stderr)
exit(1)
