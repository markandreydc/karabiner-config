import AppKit
import Foundation

// Read-only geometry helper for Karabiner's AppleScript window actions.
// Input: window x y width height (top-left macOS accessibility coordinates), margin.
// Output: target x y width height, one line; failure leaves the window untouched.
let args = CommandLine.arguments
func fail(_ message: String) -> Never {
    fputs("window_geometry: \(message)\n", stderr)
    exit(1)
}

guard args.count == 6,
      let x = Double(args[1]), let y = Double(args[2]),
      let width = Double(args[3]), let height = Double(args[4]),
      let margin = Double(args[5]),
      [x, y, width, height, margin].allSatisfy({ $0.isFinite }),
      width > 0, height > 0, margin >= 0 else {
    fail("expected finite x y width height margin; positive size and nonnegative margin")
}

guard let primary = NSScreen.screens.first, !NSScreen.screens.isEmpty else {
    fail("no displays")
}

// AppKit's origin is bottom-left of the primary display; System Events' is top-left.
let top = primary.frame.maxY
let window = CGRect(x: x, y: y, width: width, height: height)
var best: (screen: NSScreen, area: CGFloat)?
for screen in NSScreen.screens {
    let frame = screen.frame
    let axFrame = CGRect(x: frame.minX, y: top - frame.maxY,
                         width: frame.width, height: frame.height)
    let overlap = window.intersection(axFrame)
    let area = overlap.isNull ? 0 : overlap.width * overlap.height
    if area > 0 && area > (best?.area ?? 0) {
        best = (screen, area)
    }
}
guard let screen = best?.screen else {
    fail("window is not on a connected display")
}

let visible = screen.visibleFrame
let output = CGRect(x: visible.minX + margin,
                    y: top - visible.maxY + margin,
                    width: visible.width - 2 * margin,
                    height: visible.height - 2 * margin)
guard output.width > 0, output.height > 0 else {
    fail("margin is too large for display")
}
print("\(Int(output.minX.rounded())) \(Int(output.minY.rounded())) \(Int(output.width.rounded())) \(Int(output.height.rounded()))")
