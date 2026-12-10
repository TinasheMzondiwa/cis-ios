//
//  InfoView.swift
//  ChristInSong
//
//  Created by Tinashe  on 2020/07/14.
//

import SwiftUI
#if canImport(MessageUI)
import MessageUI
#endif
#if os(macOS)
import AppKit
#endif

struct InfoView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dsFontDesign) private var fontDesign

    @AppStorage("appThemePreference") private var themeRaw: String = DSThemePreference.system.rawValue

    @State private var showingAppearanceSheet = false
    @State private var showingShareSheet = false
    @State private var showingEmailSheet = false
    #if canImport(MessageUI)
    @State var result: Result<MFMailComposeResult, Error>? = nil
    #endif

    private var currentTheme: DSThemePreference {
        DSThemePreference(rawValue: themeRaw) ?? .system
    }

    @ViewBuilder
    var body: some View {
        #if os(iOS)
        NavigationStack {
            content
                .navigationTitle(LocalizedStringKey("Info"))
                .navigationBarTitleDisplayMode(.inline)
        }
        #else
        content
            .frame(minWidth: 300, idealWidth: 500)
        #endif
    }

    var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Spacing.xl) {
                // App Identity Card
                AppInfoView()

                // DISPLAY & APPEARANCE
                VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                    DSSectionHeader(title: "Info.Display", style: .overline)

                    DSCard(padding: 4) {
                        Button {
                            HapticsManager.instance.trigger(.light)
                            showingAppearanceSheet = true
                        } label: {
                            DSRow(
                                title: "Appearance.Title",
                                systemImage: "paintpalette.fill",
                                accessory: .value(currentTheme.localizedString)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                // ABOUT
                VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                    DSSectionHeader(title: "Info.About", style: .overline)

                    DSCard(padding: 4) {
                        VStack(spacing: 0) {
                            Button {
                                HapticsManager.instance.trigger(.light)
                                openURL(WebLink.appWebsite.rawValue)
                            } label: {
                                DSRow(
                                    title: "Info.Website",
                                    systemImage: "globe",
                                    accessory: .chevron
                                )
                            }
                            .buttonStyle(.plain)

//                            Button {
//                                HapticsManager.instance.trigger(.light)
//                                openURL(WebLink.github.rawValue)
//                            } label: {
//                                DSRow(
//                                    title: "Info.Github",
//                                    systemImage: "chevron.left.forwardslash.chevron.right",
//                                    accessory: .chevron
//                                )
//                            }
//                            .buttonStyle(.plain)

                            Button {
                                HapticsManager.instance.trigger(.light)
                                openURL(WebLink.threads.rawValue)
                            } label: {
                                DSRow(
                                    title: "Info.Threads",
                                    systemImage: "at",
                                    accessory: .value(WebLink.threadsUsername.rawValue)
                                )
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticsManager.instance.trigger(.light)
                                openURL(WebLink.twitter.rawValue)
                            } label: {
                                DSRow(
                                    title: "Info.Twitter",
                                    systemImage: "bubble.left.fill",
                                    accessory: .value(WebLink.twitterUsername.rawValue)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // MORE
                VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                    DSSectionHeader(title: "Info.More", style: .overline)

                    DSCard(padding: 4) {
                        VStack(spacing: 0) {
                            #if canImport(MessageUI)
                            if MFMailComposeViewController.canSendMail() {
                                Button {
                                    HapticsManager.instance.trigger(.light)
                                    showingEmailSheet.toggle()
                                } label: {
                                    DSRow(
                                        title: "Info.Help",
                                        systemImage: "envelope.fill",
                                        accessory: .chevron
                                    )
                                }
                                .buttonStyle(.plain)
                                .sheet(isPresented: $showingEmailSheet) {
                                    MailView(result: self.$result)
                                }
                            }
                            #endif

                            Button {
                                HapticsManager.instance.trigger(.light)
                                openURL(WebLink.appStore.rawValue)
                            } label: {
                                DSRow(
                                    title: "Info.Review",
                                    systemImage: "star.fill",
                                    accessory: .chevron
                                )
                            }
                            .buttonStyle(.plain)

                            #if os(iOS)
                            Button {
                                HapticsManager.instance.trigger(.light)
                                showingShareSheet.toggle()
                            } label: {
                                DSRow(
                                    title: "Info.Share",
                                    systemImage: "square.and.arrow.up.fill",
                                    accessory: .chevron
                                )
                            }
                            .buttonStyle(.plain)
                            .sheet(isPresented: $showingShareSheet) {
                                let shareData: [Any] = [
                                    NSLocalizedString("Info.Share.Prompt", comment: "Share Prompt"),
                                    URL(string: WebLink.appStoreShort.rawValue)!
                                ]
                                ActivityViewController(items: shareData)
                            }
                            #endif

                            Button {
                                HapticsManager.instance.trigger(.light)
                                openURL(WebLink.policy.rawValue)
                            } label: {
                                DSRow(
                                    title: "Support.Privacy",
                                    systemImage: "shield.fill",
                                    accessory: .chevron
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    DSSectionFooter(text: "Info.About.Description")
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, sizeClass == .regular ? 44 : DS.Spacing.lg)
            .padding(.top, DS.Spacing.sm)
            .padding(.bottom, DS.Spacing.xxl)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .dsCanvasBackground()
        .sheet(isPresented: $showingAppearanceSheet) {
            AppearanceSheetView()
        }
        .task {
            AnalyticsManager.shared.logScreen(name: "InfoView")
        }
    }

    private func openURL(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        #if os(iOS)
        UIApplication.shared.open(url)
        #elseif os(macOS)
        NSWorkspace.shared.open(url)
        #endif
    }
}

struct InfoView_Previews: PreviewProvider {
    static var previews: some View {
        InfoView()
            .preferredColorScheme(.dark)
    }
}

struct AppInfoView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    var body: some View {
        DSCard(padding: DS.Spacing.md) {
            HStack(spacing: 14) {
                Image("logo")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(LocalizedStringKey("Common.App.Name"))
                        .font(DS.Typography.cardTitle(fontDesign))
                        .foregroundStyle(DS.Colors.textPrimary)

                    Text("Faith Unfeigned")
                        .font(DS.Typography.footnote(fontDesign))
                        .foregroundStyle(DS.Colors.textTertiary)
                }

                Spacer()

                DSPill(text: Constants.getAppVersion(), style: .neutral)
            }
        }
    }
}
