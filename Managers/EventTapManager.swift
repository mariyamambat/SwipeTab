import Foundation
import ApplicationServices

/// Creates a system-wide CGEvent tap that listens for scroll/trackpad events,
/// regardless of which app is currently frontmost (e.g. Chrome). Raw events
/// are handed off to a GestureRecognizer, which decides whether they add up
/// to a deliberate horizontal swipe.
///
/// This class only knows about "listening" — it has no concept of what a
/// swipe is or what should happen when one occurs. That logic lives in
/// GestureRecognizer and ChromeController respectively, keeping this class
/// focused purely on plumbing.
final class EventTapManager {

    static let shared = EventTapManager()

    /// The low-level system handle for the event tap itself. Held as a
    /// property (not a local variable) so it isn't deallocated and torn
    /// down after start() returns.
    private var eventTap: CFMachPort?

    /// Connects the event tap to the run loop so callbacks actually fire.
    /// Also held as a property to prevent premature deallocation.
    private var runLoopSource: CFRunLoopSource?

    /// The gesture-detection brain. Owned here so EventTapManager can feed
    /// it raw events and react when it detects a swipe.
    private let gestureRecognizer = GestureRecognizer()

    private init() {
        // Wire up what should happen when GestureRecognizer detects a swipe.
        // GestureRecognizer itself doesn't know about ChromeController —
        // this closure is the glue between "a swipe happened" and "do
        // something about it."
        gestureRecognizer.onSwipe = { direction in
            switch direction {
            case .left:
                print("Swipe LEFT detected")
                ChromeController.shared.switchTab(direction: .left)
            case .right:
                print("Swipe RIGHT detected")
                ChromeController.shared.switchTab(direction: .right)
            }
        }
    }

    /// Creates and enables the system-wide event tap. Should only be called
    /// after confirming Accessibility permission is granted (see
    /// PermissionManager) — without it, tapCreate will fail to produce a
    /// working tap.
    func start() {

        // Bitmask saying we only want scrollWheel events, not clicks,
        // keystrokes, or anything else flowing through the system.
        let eventMask = CGEventMask(1 << CGEventType.scrollWheel.rawValue)

        eventTap = CGEvent.tapCreate(
            // .cgSessionEventTap: observe events across the whole user
            // session, not just events destined for our own app. Necessary
            // because the swipe might happen while Chrome (not us) is
            // frontmost.
            tap: .cgSessionEventTap,

            // Where in the event delivery pipeline to insert ourselves.
            // headInsertEventTap puts us first in line.
            place: .headInsertEventTap,

            // .listenOnly: we're only observing events, not modifying or
            // blocking them. Lighter weight than .defaultTap since we don't
            // need to intercept/consume anything (yet — if we later want to
            // swallow the sideways scroll during a detected swipe so Chrome
            // doesn't also scroll horizontally, this would need to change).
            options: .listenOnly,

            eventsOfInterest: eventMask,

            // This closure fires once per matching event, system-wide. It's
            // a C-style callback (not a Swift closure capturing self
            // directly), which is why we pass `self` through userInfo below
            // and manually unwrap it here via Unmanaged.
            callback: { _, type, event, refcon in

                guard type == .scrollWheel, let refcon else {
                    return Unmanaged.passUnretained(event)
                }

                // Recover the EventTapManager instance from the opaque
                // pointer we stored in userInfo, so we can call back into
                // its (non-static) gestureRecognizer.
                let manager = Unmanaged<EventTapManager>.fromOpaque(refcon).takeUnretainedValue()
                manager.gestureRecognizer.process(event: event)

                // Always return the event unchanged — we're only observing,
                // not consuming or altering it.
                return Unmanaged.passUnretained(event)
            },

            // Pass `self` as an opaque pointer so the C callback above can
            // reach this specific instance rather than assuming a global
            // singleton — slightly safer if multiple instances ever exist
            // during testing.
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )

        guard let eventTap else {
            // This typically fails silently if Accessibility permission
            // isn't actually granted, even if PermissionManager reported
            // isTrusted == true moments earlier — worth re-checking
            // permission state if this ever fires unexpectedly.
            print("Failed to create event tap")
            return
        }

        // Tap is created disabled by default — must explicitly enable it.
        CGEvent.tapEnable(tap: eventTap, enable: true)

        // Event taps don't deliver callbacks on their own — they need to be
        // attached to a run loop, which is what actually pumps the callback.
        runLoopSource = CFMachPortCreateRunLoopSource(
            kCFAllocatorDefault,
            eventTap,
            0
        )

        guard let runLoopSource else {
            print("Failed to create run loop source")
            return
        }

        // .commonModes ensures the tap keeps receiving events even while
        // the run loop is in other modes (e.g. during UI tracking/scrolling
        // elsewhere), not just the default mode.
        CFRunLoopAddSource(
            CFRunLoopGetCurrent(),
            runLoopSource,
            .commonModes
        )
    }
}
