import ActivityKit
import Foundation

/// Starts, updates, and ends the lyrics Live Activity (Lock Screen and
/// Dynamic Island). This is the "real-time widget": Live Activities are
/// the only widget surface iOS allows to update continuously.
@MainActor
final class LiveActivityManager {
    private var activity: Activity<LyricsActivityAttributes>?
    private var pendingState: LyricsActivityAttributes.ContentState?

    func startIfNeeded() {
        guard activity == nil else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard let state = pendingState else { return }

        activity = try? Activity.request(
            attributes: LyricsActivityAttributes(startedAt: Date()),
            content: ActivityContent(state: state, staleDate: nil)
        )
    }

    func update(_ state: LyricsActivityAttributes.ContentState) {
        pendingState = state
        guard let activity else { return }
        Task {
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    func end() {
        guard let activity else { return }
        self.activity = nil
        pendingState = nil
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
