import CoreGraphics
import Foundation

/// Where the main window goes when it is opened: the screen the pointer is on, because that is
/// where the user asked for it. AppKit alone restores the last saved frame, on whatever screen
/// that was.
public enum WindowPlacement {
    public struct Screen: Equatable, Sendable {
        public let frame: CGRect
        /// The frame without the menu bar and the Dock.
        public let visibleFrame: CGRect

        public init(frame: CGRect, visibleFrame: CGRect) {
            self.frame = frame
            self.visibleFrame = visibleFrame
        }
    }

    /// The frame to give a window that is about to be shown. A window already on the pointer's
    /// screen keeps its place; otherwise it is centred there, shrunk if that screen is smaller.
    public static func frame(current: CGRect, pointer: CGPoint, screens: [Screen]) -> CGRect {
        guard let target = screens.first(where: { holds(pointer, $0.frame) }) else { return current }
        if screenHolding(current, of: screens) == target { return current }
        let visible = target.visibleFrame
        let size = CGSize(width: min(current.width, visible.width), height: min(current.height, visible.height))
        return CGRect(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2, width: size.width, height: size.height)
    }

    // The pointer is reported on the far edge too (y == maxY on the top row), which CGRect.contains leaves out.
    private static func holds(_ point: CGPoint, _ rect: CGRect) -> Bool {
        point.x >= rect.minX && point.x <= rect.maxX && point.y >= rect.minY && point.y <= rect.maxY
    }

    /// The screen that shows most of the window.
    private static func screenHolding(_ window: CGRect, of screens: [Screen]) -> Screen? {
        func area(_ screen: Screen) -> CGFloat {
            let overlap = screen.frame.intersection(window)
            return overlap.isNull ? 0 : overlap.width * overlap.height
        }
        guard let best = screens.max(by: { area($0) < area($1) }), area(best) > 0 else { return nil }
        return best
    }
}
