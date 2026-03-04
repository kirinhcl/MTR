import AppKit
import Combine

final class SubtitleOverlayWindow {
    private var window: NSPanel?
    private var originalLabel: NSTextField!
    private var translatedLabel: NSTextField!
    private var cancellables = Set<AnyCancellable>()

    func show() {
        guard window == nil else {
            window?.orderFront(nil)
            return
        }

        let screen = NSScreen.main ?? NSScreen.screens[0]
        let screenFrame = screen.visibleFrame
        let windowWidth: CGFloat = 700
        let windowHeight: CGFloat = 100
        let x = screenFrame.midX - windowWidth / 2
        let y = screenFrame.minY + 60

        let panel = NSPanel(
            contentRect: NSRect(x: x, y: y, width: windowWidth, height: windowHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.backgroundColor = NSColor.black.withAlphaComponent(0.8)
        panel.isOpaque = false
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let contentView = NSView(frame: panel.contentView!.bounds)
        contentView.wantsLayer = true
        contentView.layer?.cornerRadius = 12

        originalLabel = createLabel(
            frame: NSRect(x: 16, y: windowHeight - 35, width: windowWidth - 32, height: 24),
            fontSize: 13,
            color: NSColor.lightGray
        )

        translatedLabel = createLabel(
            frame: NSRect(x: 16, y: 8, width: windowWidth - 32, height: windowHeight - 45),
            fontSize: 18,
            color: NSColor.white
        )
        translatedLabel.font = NSFont.boldSystemFont(ofSize: 18)

        contentView.addSubview(originalLabel)
        contentView.addSubview(translatedLabel)
        panel.contentView = contentView

        panel.orderFront(nil)
        window = panel

        bindToState()
    }

    func hide() {
        cancellables.removeAll()
        window?.orderOut(nil)
        window = nil
    }

    func toggle() {
        if window?.isVisible == true {
            hide()
        } else {
            show()
        }
    }

    private func createLabel(frame: NSRect, fontSize: CGFloat, color: NSColor) -> NSTextField {
        let label = NSTextField(frame: frame)
        label.isEditable = false
        label.isSelectable = false
        label.isBordered = false
        label.drawsBackground = false
        label.textColor = color
        label.font = NSFont.systemFont(ofSize: fontSize)
        label.alignment = .center
        label.lineBreakMode = .byWordWrapping
        label.maximumNumberOfLines = 2
        label.cell?.truncatesLastVisibleLine = true
        label.autoresizingMask = [.width]
        return label
    }

    private func bindToState() {
        let state = AppState.shared

        state.$currentOriginalText
            .receive(on: DispatchQueue.main)
            .sink { [weak self] text in
                self?.originalLabel?.stringValue = text
            }
            .store(in: &cancellables)

        state.$currentTranslatedText
            .receive(on: DispatchQueue.main)
            .sink { [weak self] text in
                self?.translatedLabel?.stringValue = text
            }
            .store(in: &cancellables)
    }
}
