/// Which phone-controlled mouse buttons are currently held on the Mac.
public struct ButtonState: Sendable {
    private var left = false
    private var right = false

    public init() {}

    /// Records a press/release; returns true if it changes state and an event should be posted.
    public mutating func press(_ b: MouseButton, down: Bool) -> Bool {
        switch b {
        case .left: defer { left = down }; return left != down
        case .right: defer { right = down }; return right != down
        }
    }

    /// A full click ends with mouse-up, which releases that button system-wide.
    public mutating func clicked(_ b: MouseButton) {
        _ = press(b, down: false)
    }

    /// The button a pointer move should drag with, if any (left wins).
    public var dragButton: MouseButton? { left ? .left : right ? .right : nil }
}
