import Foundation

/// Turns key events into start / stop / cancel.
public struct HoldToTalk {
    public enum Event { case fnDown, fnUp, otherKey, interrupted }
    public enum Action: Equatable, Sendable { case start, stop, cancel }

    /// Shorter presses are taps (emoji picker, input source switch), not dictation.
    static let minimumHold: TimeInterval = 0.25

    private var pressedAt: TimeInterval?

    public init() {}

    public mutating func handle(_ event: Event, at time: TimeInterval) -> Action? {
        switch event {
        case .fnDown:
            guard pressedAt == nil else { return nil }
            pressedAt = time
            return .start
        case .fnUp, .interrupted:
            guard let start = pressedAt else { return nil }
            pressedAt = nil
            return time - start < Self.minimumHold ? .cancel : .stop
        case .otherKey:
            // fn+F5, fn+arrow, fn+Delete or Esc: the user wants a shortcut, not dictation.
            guard pressedAt != nil else { return nil }
            pressedAt = nil
            return .cancel
        }
    }
}
