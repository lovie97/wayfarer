import UIKit

@MainActor enum SessionFeedback {
    static func selection(reduceMotion: Bool) {
        guard !reduceMotion, UIApplication.shared.applicationState == .active else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }
    static func confirmed(reduceMotion: Bool) {
        guard !reduceMotion, UIApplication.shared.applicationState == .active else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
