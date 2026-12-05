import SwiftUI
import UIKit

/// Shared surfaces keep map controls readable over every map style.
enum WayfarerStyle {
    static let accent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.42, green: 0.91, blue: 0.80, alpha: 1)
            : UIColor(red: 0.01, green: 0.39, blue: 0.35, alpha: 1)
    })
    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.09, green: 0.13, blue: 0.14, alpha: 0.97)
            : UIColor(red: 0.98, green: 0.98, blue: 0.95, alpha: 0.97)
    })
}

private struct WayfarerPanel: ViewModifier {
    var radius: CGFloat
    func body(content: Content) -> some View {
        content
            .background(WayfarerStyle.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(.primary.opacity(0.08), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(0.12), radius: 12, y: 5)
    }
}

extension View {
    func wayfarerPanel(radius: CGFloat = 26) -> some View {
        modifier(WayfarerPanel(radius: radius))
    }
}
