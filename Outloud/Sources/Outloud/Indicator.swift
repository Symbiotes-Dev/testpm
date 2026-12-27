import AppKit
import SwiftUI

/// The small pill in the bottom-right corner.
@MainActor
final class Indicator: ObservableObject {
    enum Phase: Equatable { case hidden, listening, working, message(String) }

    static let barCount = 24

    @Published private(set) var phase = Phase.hidden
    @Published private(set) var levels = [Float](repeating: 0, count: barCount)

    private lazy var panel: NSPanel = {
        // Non-activating, so the user's text field keeps the cursor.
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 420, height: 72),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.contentView = NSHostingView(rootView: IndicatorView(indicator: self))
        return panel
    }()
    private var hideTask: Task<Void, Never>?

    func show(_ phase: Phase) {
        hideTask?.cancel()
        if phase == .listening { levels = Array(repeating: 0, count: Self.barCount) }
        self.phase = phase
        guard phase != .hidden else { return panel.orderOut(nil) }
        if let area = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: area.maxX - panel.frame.width, y: area.minY))
        }
        panel.orderFrontRegardless()
        if case .message = phase {
            hideTask = Task {
                try? await Task.sleep(nanoseconds: 3_500_000_000)
                if !Task.isCancelled { show(.hidden) }
            }
        }
    }

    func add(level: Float) {
        guard phase == .listening else { return }
        levels.removeFirst()
        levels.append(level)
    }
}

struct IndicatorView: View {
    @ObservedObject var indicator: Indicator

    var body: some View {
        Group {
            switch indicator.phase {
            case .hidden:
                EmptyView()
            case .listening:
                pill {
                    Circle().fill(.red).frame(width: 8, height: 8)
                    HStack(spacing: 2.5) {
                        ForEach(indicator.levels.indices, id: \.self) { index in
                            Capsule().fill(.white).frame(width: 3, height: 3 + CGFloat(indicator.levels[index]) * 21)
                        }
                    }
                    .frame(height: 24)
                    .animation(.linear(duration: 0.05), value: indicator.levels)
                }
                .accessibilityLabel("Outloud is listening")
            case .working:
                pill {
                    ProgressView().controlSize(.small).colorScheme(.dark)
                    Text("Writing…")
                }
            case .message(let text):
                pill {
                    Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.yellow)
                    Text(text).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }

    private func pill(@ViewBuilder _ content: () -> some View) -> some View {
        HStack(spacing: 9, content: content)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.85)))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.15)))
    }
}
