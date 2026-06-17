import SwiftUI

enum IMNEXTScreenMode: String, CaseIterable, Identifiable {
    case daytime
    case nighttime

    static let storageKey = "imnextScreenMode"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .daytime:
            return "Light"
        case .nighttime:
            return "Dark"
        }
    }

    var detail: String {
        switch self {
        case .daytime:
            return "Bright Apple-style surfaces for daytime installs."
        case .nighttime:
            return "Dim smart-home surfaces for evening service calls."
        }
    }

    var preferredColorScheme: ColorScheme {
        switch self {
        case .daytime:
            return .light
        case .nighttime:
            return .dark
        }
    }

    static var current: IMNEXTScreenMode {
        let storedValue = UserDefaults.standard.string(forKey: storageKey)
        return IMNEXTScreenMode(rawValue: storedValue ?? "") ?? .daytime
    }
}

extension Color {
    static let imnextBackground = Color(uiColor: UIColor { _ in .imnextBackground })
    static let imnextCardBackground = Color(uiColor: UIColor { _ in .imnextCardBackground })
    static let imnextBorder = Color(uiColor: UIColor { _ in .imnextBorder })
    static let imnextPrimaryText = Color(uiColor: UIColor { _ in .imnextPrimaryText })
    static let imnextSecondaryText = Color(uiColor: UIColor { _ in .imnextSecondaryText })

    static let imnextAccentBackground = Color(uiColor: UIColor { _ in .imnextAccentBackground })

    static let imnextNavigationBackground = Color(uiColor: UIColor { _ in .imnextNavigationBackground })

    static let imnextOnAccent = Color(uiColor: UIColor { _ in .imnextOnAccent })
    static let imnextHomeBlue = Color(uiColor: UIColor { _ in .imnextAccentBlue })
    static let imnextStatusGreen = Color(uiColor: UIColor { _ in .imnextStatusGreen })
    static let imnextWarning = Color(uiColor: UIColor { _ in .imnextWarning })
    static let imnextPurple = Color(uiColor: UIColor { _ in .imnextPurple })
}

extension View {
    func imnextNavigationBar() -> some View {
        modifier(IMNEXTNavigationBarModifier())
    }

    func imnextPrimaryActionButton() -> some View {
        buttonStyle(IMNEXTPrimaryActionButtonStyle())
    }

    func imnextScreenMode(_ mode: IMNEXTScreenMode) -> some View {
        modifier(IMNEXTScreenModeModifier(mode: mode))
    }

    func imnextAppBackground() -> some View {
        background {
            IMNEXTAppBackground()
                .ignoresSafeArea()
        }
    }

    func imnextWhiteScreen() -> some View {
        scrollContentBackground(.hidden)
            .imnextAppBackground()
    }
}

struct IMNEXTAppBackground: View {
    @AppStorage(IMNEXTScreenMode.storageKey) private var modeRawValue = IMNEXTScreenMode.daytime.rawValue

    private var mode: IMNEXTScreenMode {
        IMNEXTScreenMode(rawValue: modeRawValue) ?? .daytime
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.imnextBackground

                Image(decorative: "IMNEXTBackgroundPattern")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .opacity(patternOpacity)
                    .saturation(patternSaturation)
                    .clipped()

                overlayColor
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
    }

    private var patternOpacity: Double {
        switch mode {
        case .daytime:
            return 0.92
        case .nighttime:
            return 0.26
        }
    }

    private var patternSaturation: Double {
        switch mode {
        case .daytime:
            return 1
        case .nighttime:
            return 0.75
        }
    }

    private var overlayColor: Color {
        switch mode {
        case .daytime:
            return Color.brandOrange.opacity(0.08)
        case .nighttime:
            return Color.black.opacity(0.66)
        }
    }
}

private struct IMNEXTNavigationBarModifier: ViewModifier {
    @AppStorage(IMNEXTScreenMode.storageKey) private var modeRawValue = IMNEXTScreenMode.daytime.rawValue

    private var mode: IMNEXTScreenMode {
        IMNEXTScreenMode(rawValue: modeRawValue) ?? .daytime
    }

    func body(content: Content) -> some View {
        content
            .toolbarBackground(Color.imnextNavigationBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(mode.preferredColorScheme, for: .navigationBar)
    }
}

private struct IMNEXTScreenModeModifier: ViewModifier {
    let mode: IMNEXTScreenMode

    func body(content: Content) -> some View {
        content
            .preferredColorScheme(mode.preferredColorScheme)
            .foregroundStyle(Color.imnextPrimaryText)
            .tint(Color.brandOrange)
    }
}

private struct IMNEXTPrimaryActionButtonStyle: ButtonStyle {
    @AppStorage(IMNEXTScreenMode.storageKey) private var modeRawValue = IMNEXTScreenMode.daytime.rawValue

    private var mode: IMNEXTScreenMode {
        IMNEXTScreenMode(rawValue: modeRawValue) ?? .daytime
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(foregroundColor)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(backgroundColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            }
            .opacity(configuration.isPressed ? 0.82 : 1)
            .scaleEffect(configuration.isPressed ? 0.99 : 1)
    }

    private var backgroundColor: Color {
        switch mode {
        case .daytime:
            return Color.brandOrange
        case .nighttime:
            return Color.black
        }
    }

    private var foregroundColor: Color {
        switch mode {
        case .daytime:
            return Color.black
        case .nighttime:
            return Color.brandOrange
        }
    }

    private var borderColor: Color {
        switch mode {
        case .daytime:
            return Color.black.opacity(0.18)
        case .nighttime:
            return Color.brandOrange.opacity(0.72)
        }
    }
}

private extension UIColor {
    static let imnextDayOrange = UIColor(red: 1.00, green: 0.48, blue: 0.00, alpha: 1)
    static let imnextDayOrangePanel = UIColor(red: 1.00, green: 0.61, blue: 0.18, alpha: 1)
    static let imnextNightBlack = UIColor(red: 0.02, green: 0.02, blue: 0.02, alpha: 1)
    static let imnextNightPanel = UIColor(red: 0.06, green: 0.05, blue: 0.04, alpha: 1)
    static let imnextNightOrange = UIColor(red: 1.00, green: 0.64, blue: 0.30, alpha: 1)

    static let imnextAccentBlue = UIColor(red: 0.00, green: 0.48, blue: 1.00, alpha: 1)
    static let imnextStatusGreen = UIColor(red: 0.12, green: 0.66, blue: 0.38, alpha: 1)
    static let imnextWarning = UIColor(red: 0.96, green: 0.58, blue: 0.18, alpha: 1)
    static let imnextPurple = UIColor(red: 0.39, green: 0.34, blue: 0.86, alpha: 1)

    static var imnextBackground: UIColor {
        switch IMNEXTScreenMode.current {
        case .daytime:
            return .imnextDayOrange
        case .nighttime:
            return .imnextNightBlack
        }
    }

    static var imnextCardBackground: UIColor {
        switch IMNEXTScreenMode.current {
        case .daytime:
            return .imnextDayOrangePanel
        case .nighttime:
            return .imnextNightPanel
        }
    }

    static var imnextAccentBackground: UIColor {
        switch IMNEXTScreenMode.current {
        case .daytime:
            return UIColor(red: 1.00, green: 0.72, blue: 0.36, alpha: 1)
        case .nighttime:
            return UIColor(red: 0.13, green: 0.09, blue: 0.04, alpha: 1)
        }
    }

    static var imnextNavigationBackground: UIColor {
        switch IMNEXTScreenMode.current {
        case .daytime:
            return .imnextDayOrange
        case .nighttime:
            return .imnextNightBlack
        }
    }

    static var imnextBorder: UIColor {
        switch IMNEXTScreenMode.current {
        case .daytime:
            return UIColor(red: 0.10, green: 0.08, blue: 0.05, alpha: 0.38)
        case .nighttime:
            return UIColor(red: 1.00, green: 0.48, blue: 0.00, alpha: 0.45)
        }
    }

    static var imnextPrimaryText: UIColor {
        switch IMNEXTScreenMode.current {
        case .daytime:
            return .black
        case .nighttime:
            return .imnextNightOrange
        }
    }

    static var imnextSecondaryText: UIColor {
        switch IMNEXTScreenMode.current {
        case .daytime:
            return UIColor(red: 0.04, green: 0.03, blue: 0.02, alpha: 0.72)
        case .nighttime:
            return UIColor(red: 1.00, green: 0.64, blue: 0.30, alpha: 0.76)
        }
    }

    static var imnextOnAccent: UIColor {
        switch IMNEXTScreenMode.current {
        case .daytime:
            return .black
        case .nighttime:
            return .imnextNightBlack
        }
    }
}
