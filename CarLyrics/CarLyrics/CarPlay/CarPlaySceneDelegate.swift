import CarPlay
import Combine

/// CarPlay scene. Declared in Info.plist under
/// CPTemplateApplicationSceneSessionRoleApplication; UIKit instantiates it
/// when the phone connects to a CarPlay head unit.
///
/// CarPlay only allows template-based UI, so lyrics are rendered as a
/// CPListTemplate whose sections are rebuilt as the current line advances:
/// the active line is marked and kept scrolled into view around a small
/// window of upcoming lines.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var interfaceController: CPInterfaceController?
    private var listTemplate: CPListTemplate?
    private var cancellables: Set<AnyCancellable> = []

    /// How many lines to show around the current one.
    private let windowSize = 8

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController

        let template = CPListTemplate(title: "CarLyrics", sections: [])
        template.emptyViewTitleVariants = ["CarLyrics"]
        template.emptyViewSubtitleVariants = ["Play something in Apple Music"]
        listTemplate = template
        interfaceController.setRootTemplate(template, animated: false, completion: nil)

        Task { @MainActor in
            let engine = AppModel.shared.engine
            engine.objectWillChange
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in
                    // objectWillChange fires before values update; rebuild on
                    // the next runloop tick so we read the new state.
                    DispatchQueue.main.async { self?.rebuild(from: engine) }
                }
                .store(in: &self.cancellables)
            self.rebuild(from: engine)
        }
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController
    ) {
        cancellables.removeAll()
        self.interfaceController = nil
        listTemplate = nil
    }

    @MainActor
    private func rebuild(from engine: LyricsSyncEngine) {
        guard let listTemplate else { return }

        guard let track = engine.monitor.track else {
            listTemplate.updateSections([])
            return
        }

        var items: [CPListItem] = []
        switch engine.state {
        case .synced(let lyrics):
            let current = engine.currentLineIndex ?? 0
            let start = max(0, current - 1)
            let end = min(lyrics.lines.count, start + windowSize)
            for index in start..<end {
                let line = lyrics.lines[index]
                let item = CPListItem(
                    text: line.text.isEmpty ? "♪" : line.text,
                    detailText: index == engine.currentLineIndex ? "▶ Now" : nil
                )
                item.isEnabled = false
                items.append(item)
            }
        case .loading:
            items.append(disabledItem("Looking for lyrics…"))
        case .instrumental:
            items.append(disabledItem("Instrumental track"))
        case .plain:
            items.append(disabledItem("Lyrics found, but not time-synced"))
        case .unavailable, .idle:
            items.append(disabledItem("No lyrics found"))
        }

        let section = CPListSection(
            items: items,
            header: "\(track.title) — \(track.artist)",
            sectionIndexTitle: nil
        )
        listTemplate.updateSections([section])
    }

    private func disabledItem(_ text: String) -> CPListItem {
        let item = CPListItem(text: text, detailText: nil)
        item.isEnabled = false
        return item
    }
}
