//
//  DS+Appearance.swift
//  ChristInSong
//

import SwiftUI

enum DSThemePreference: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }

    var localizedTitleKey: LocalizedStringKey {
        switch self {
        case .system: return "Appearance.Theme.System"
        case .light: return "Appearance.Theme.Light"
        case .dark: return "Appearance.Theme.Dark"
        }
    }

    var localizedString: String {
        switch self {
        case .system: return NSLocalizedString("Appearance.Theme.System", value: "System", comment: "")
        case .light: return NSLocalizedString("Appearance.Theme.Light", value: "Light", comment: "")
        case .dark: return NSLocalizedString("Appearance.Theme.Dark", value: "Dark", comment: "")
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum DSUIFontPreference: String, CaseIterable, Identifiable {
    case rounded = "rounded"
    case standard = "standard"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .rounded:
            return NSLocalizedString("Appearance.Font.Rounded", value: "SF Pro Rounded", comment: "")
        case .standard:
            return NSLocalizedString("Appearance.Font.Standard", value: "SF Pro", comment: "")
        }
    }

    var fontDesign: Font.Design {
        switch self {
        case .rounded: return .rounded
        case .standard: return .default
        }
    }
}

private struct DSUIFontDesignKey: EnvironmentKey {
    static let defaultValue: Font.Design = .rounded
}

extension EnvironmentValues {
    var dsFontDesign: Font.Design {
        get { self[DSUIFontDesignKey.self] }
        set { self[DSUIFontDesignKey.self] = newValue }
    }
}

struct DSAppearanceModifier: ViewModifier {
    @AppStorage("appThemePreference") private var themeRaw: String = DSThemePreference.system.rawValue
    @AppStorage("appUIFontDesign") private var fontRaw: String = DSUIFontPreference.rounded.rawValue

    private var theme: DSThemePreference {
        DSThemePreference(rawValue: themeRaw) ?? .system
    }

    private var uiFont: DSUIFontPreference {
        DSUIFontPreference(rawValue: fontRaw) ?? .rounded
    }

    func body(content: Content) -> some View {
        content
            .environment(\.dsFontDesign, uiFont.fontDesign)
            .preferredColorScheme(theme.colorScheme)
    }
}

extension View {
    func dsAppearance() -> some View {
        modifier(DSAppearanceModifier())
    }
}
