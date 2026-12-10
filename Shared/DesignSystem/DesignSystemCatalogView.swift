//
//  DesignSystemCatalogView.swift
//  ChristInSong
//

#if DEBUG
import SwiftUI

struct DesignSystemCatalogView: View {
    private enum DemoTab: String, CaseIterable, Identifiable {
        case theme = "Theme"
        case font = "Font"
        var id: String { rawValue }
    }

    @State private var selectedTab: DemoTab = .theme
    @State private var sampleToggle: Bool = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Spacing.xl) {
                    // Summary Card Demo
                    DSCard {
                        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                            DSPill(text: "Summary", systemImage: "sparkles", style: .filled)

                            Text("Over 25 multi-language hymnals available offline with crisp rounded typography.")
                                .font(DS.Typography.body())
                                .foregroundStyle(DS.Colors.textPrimary)
                        }
                    }

                    // Prominent Section Header + Segmented Control
                    VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                        DSSectionHeader(title: "Appearance", style: .prominent, trailing: "Preview")

                        DSSegmentedControl(options: DemoTab.allCases, selection: $selectedTab) { tab, isSelected in
                            Text(tab.rawValue)
                                .font(DS.Typography.subheadline(weight: isSelected ? .semibold : .medium))
                        }
                    }

                    // Overline Section + Divider-Free Grouped Card + Footer
                    VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                        DSSectionHeader(title: "Display & Worship", style: .overline)

                        DSCard(padding: 4) {
                            VStack(spacing: 0) {
                                DSRow(
                                    title: "Appearance",
                                    systemImage: "paintpalette.fill",
                                    accessory: .value("Dark")
                                )

                                DSRow(
                                    title: "Collections",
                                    subtitle: "Organize hymns for Sabbath & family worship",
                                    systemImage: "music.note.list",
                                    iconStyle: .tinted(),
                                    accessory: .pill("12")
                                )

                                HStack {
                                    DSIconBadge(systemName: "bell.fill")
                                    Text("Keep Screen Awake")
                                        .font(DS.Typography.rowTitle())
                                        .foregroundStyle(DS.Colors.textPrimary)
                                    Spacer()
                                    Toggle("", isOn: $sampleToggle)
                                        .labelsHidden()
                                        .tint(DS.Colors.accent)
                                }
                                .padding(.vertical, 10)
                                .padding(.horizontal, DS.Spacing.md)
                            }
                        }

                        DSSectionFooter(
                            text: "Cards sit on pure black in Dark mode and cool soft gray in Light mode without noisy row dividers."
                        )
                    }

                    DSPrimaryButton(title: "WhatsNew.Continue") {}
                }
                .padding(DS.Spacing.lg)
            }
            .dsCanvasBackground()
            .navigationTitle("Design System")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
    }
}

#Preview("Dark Mode") {
    DesignSystemCatalogView()
        .preferredColorScheme(.dark)
}

#Preview("Light Mode") {
    DesignSystemCatalogView()
        .preferredColorScheme(.light)
}
#endif
