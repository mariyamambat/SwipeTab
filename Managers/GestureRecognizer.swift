//
//  GestureRecognizer.swift
//  SwipeTab
//
//  Created by ABDUL BASITH A on 05/07/26.
//
import Foundation
import CoreGraphics
import AppKit  // needed for NSEvent, which exposes .phase / .momentumPhase

/// The two directions we care about detecting from trackpad scroll events.
enum SwipeDirection {
    case left
    case right
}

/// Watches a stream of CGEvent scroll events and detects deliberate horizontal
/// two-finger swipes, filtering out normal vertical scrolling, noise, and
/// macOS's momentum/inertial scrolling tail that continues firing events
/// after the user's fingers have already left the trackpad.
final class GestureRecognizer {

    // MARK: - Tunable thresholds

    /// Minimum accumulated horizontal pixels required before we consider
    /// this a deliberate swipe rather than an accidental brush.
    private let triggerDistance: CGFloat = 120.0

    /// How many times larger horizontal movement must be than vertical
    /// movement before we treat it as a horizontal swipe.
    private let axisDominanceRatio: CGFloat = 1.5

    /// Minimum time that must pass after firing a swipe before we'll fire
    /// again, as a safety net alongside phase-based resetting.
    private let cooldown: TimeInterval = 0.4

    // MARK: - Running state

    private var accumulatedX: CGFloat = 0
    private var accumulatedY: CGFloat = 0
    private var lastTriggerTime: TimeInterval = 0

    var onSwipe: ((SwipeDirection) -> Void)?

    func process(event: CGEvent) {

        let isContinuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
        guard isContinuous else { return }

        // Bridge to NSEvent purely to read .phase and .momentumPhase — these
        // aren't exposed on CGEvent directly, but NSEvent can wrap a CGEvent
        // and give us Apple's own gesture-phase tracking for free, instead
        // of us trying to reinvent it with timers.
        guard let nsEvent = NSEvent(cgEvent: event) else { return }

        // Momentum events are the inertial "coasting" tail macOS generates
        // automatically after the user's fingers have already lifted off
        // the trackpad. They are NOT real user input — ignore them entirely,
        // otherwise a single physical swipe's momentum keeps feeding fake
        // movement for up to a second or more afterward, causing runaway
        // accumulation like we just saw (-1429px from one swipe).
        guard nsEvent.momentumPhase.isEmpty else { return }

        // A genuine new gesture beginning (fingers just touched down) is a
        // hard, authoritative reset signal — more reliable than guessing
        // from a timing gap, since momentum events could otherwise mask
        // when a real gesture actually starts.
        if nsEvent.phase.contains(.began) {
            accumulatedX = 0
            accumulatedY = 0
        }

        // TEMPORARY DEBUG - remove once thresholds are tuned
        // print("deltaX: \(nsEvent.scrollingDeltaX), deltaY: \(nsEvent.scrollingDeltaY), phase: \(nsEvent.phase), momentum: \(nsEvent.momentumPhase)")

        accumulatedX += nsEvent.scrollingDeltaX
        accumulatedY += nsEvent.scrollingDeltaY

        let now = CFAbsoluteTimeGetCurrent()

        guard now - lastTriggerTime > cooldown else { return }

        let absX = abs(accumulatedX)
        let absY = abs(accumulatedY)

        guard absX > absY * axisDominanceRatio else { return }
        guard absX > triggerDistance else { return }

        // NOTE: confirm this feels right on your machine — depends on your
        // System Settings → Trackpad → "natural scrolling" setting. Flip
        // if left/right feel backwards.
        let direction: SwipeDirection = accumulatedX > 0 ? .right : .left

        lastTriggerTime = now
        accumulatedX = 0
        accumulatedY = 0

        onSwipe?(direction)

        // Once we've fired, also reset immediately rather than waiting for
        // .ended — prevents any residual real (non-momentum) events later
        // in the same gesture from re-triggering before cooldown catches up.
    }
}
