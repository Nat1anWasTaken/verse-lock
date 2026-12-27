import AppKit

/// Hides the mouse pointer while Verse is on screen.
///
/// The page can't: the overlay ignores the mouse, and macOS ignores pointer
/// changes from an app that isn't in front. A private SkyLight property lifts
/// that. Without it, the pointer just stays visible.
@MainActor
enum Cursor {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias SetProperty = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32

    /// macOS counts hides, so each one has to be undone exactly once.
    private static var hidden = false

    /// Set up once, the first time Verse is shown.
    private static let worksInBackground: Bool = {
        guard let lib = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW),
              let main = dlsym(lib, "SLSMainConnectionID"),
              let set = dlsym(lib, "SLSSetConnectionProperty")
        else {
            log.notice("Can't hide the pointer: SkyLight has changed")
            return false
        }
        let connection = unsafeBitCast(main, to: MainConnection.self)()
        let error = unsafeBitCast(set, to: SetProperty.self)(connection, connection, "SetsCursorInBackground" as CFString, kCFBooleanTrue)
        if error != 0 { log.notice("Can't hide the pointer: SkyLight error \(error)") }
        return error == 0
    }()

    static func hide() {
        guard !hidden, worksInBackground else { return }
        let error = CGDisplayHideCursor(CGMainDisplayID())
        hidden = error == .success
        if !hidden { log.notice("Can't hide the pointer: error \(error.rawValue)") }
    }

    static func show() {
        guard hidden else { return }
        hidden = false
        CGDisplayShowCursor(CGMainDisplayID())
    }
}
