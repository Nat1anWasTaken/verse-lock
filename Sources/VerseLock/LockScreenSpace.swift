import AppKit

/// Puts a window above the lock screen.
///
/// There is no public API for this. SkyLight's "spaces" have an absolute level,
/// and the lock screen sits at 300; notifications on the lock screen use 400.
/// Everything is looked up at run time, so if a macOS update removes a symbol
/// the overlay stays off instead of the app failing to launch.
@MainActor
final class LockScreenSpace {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias Create = @convention(c) (Int32, Int32, Int32) -> Int32
    private typealias SetLevel = @convention(c) (Int32, Int32, Int32) -> Int32
    private typealias Show = @convention(c) (Int32, CFArray) -> Int32
    private typealias AddWindows = @convention(c) (Int32, Int32, CFArray, Int32) -> Int32

    private let connection: Int32
    private let space: Int32
    private let addWindows: AddWindows

    init?() {
        guard let lib = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW),
              let main = dlsym(lib, "SLSMainConnectionID"),
              let create = dlsym(lib, "SLSSpaceCreate"),
              let setLevel = dlsym(lib, "SLSSpaceSetAbsoluteLevel"),
              let show = dlsym(lib, "SLSShowSpaces"),
              let add = dlsym(lib, "SLSSpaceAddWindowsAndRemoveFromSpaces")
        else { return nil }

        connection = unsafeBitCast(main, to: MainConnection.self)()
        space = unsafeBitCast(create, to: Create.self)(connection, 1, 0)
        guard space != 0 else { return nil }
        addWindows = unsafeBitCast(add, to: AddWindows.self)
        _ = unsafeBitCast(setLevel, to: SetLevel.self)(connection, space, 400)
        _ = unsafeBitCast(show, to: Show.self)(connection, [space] as CFArray)
    }

    func add(_ window: NSWindow) {
        _ = addWindows(connection, space, [window.windowNumber] as CFArray, 7)
    }
}
