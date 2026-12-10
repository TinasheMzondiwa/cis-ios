import SwiftUI

struct WhatsNewView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    @Binding var isPresented: Bool
    var navigateToSupport: () -> Void

    let items: [WhatsNewItem]

    @State private var isVisible = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: DS.Spacing.xl) {
                    VStack(spacing: DS.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(DS.Colors.accentSoft)
                                .frame(width: 64, height: 64)

                            Image(systemName: "sparkles")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(DS.Colors.accent)
                        }
                        .padding(.top, DS.Spacing.xxl)

                        Text(LocalizedStringKey("WhatsNew.Title"))
                            .font(DS.Typography.screenTitle(fontDesign))
                            .foregroundStyle(DS.Colors.textPrimary)

                        Text(LocalizedStringKey("WhatsNew.Desc"))
                            .font(DS.Typography.body(fontDesign))
                            .foregroundStyle(DS.Colors.textSecondary)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DS.Spacing.lg)

                    DSCard(padding: DS.Spacing.md) {
                        VStack(alignment: .leading, spacing: DS.Spacing.lg) {
                            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                                HStack(alignment: .top, spacing: 14) {
                                    DSIconBadge(systemName: item.iconName, style: .tinted())

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.title)
                                            .font(DS.Typography.rowTitle(fontDesign, weight: .semibold))
                                            .foregroundStyle(DS.Colors.textPrimary)

                                        Text(item.description)
                                            .font(DS.Typography.subheadline(fontDesign))
                                            .foregroundStyle(DS.Colors.textSecondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                .opacity(isVisible ? 1 : 0)
                                .offset(y: isVisible ? 0 : 16)
                                .animation(
                                    .easeOut(duration: 0.45).delay(Double(index) * 0.08),
                                    value: isVisible
                                )
                            }
                        }
                    }
                    .padding(.horizontal, DS.Spacing.lg)
                    .padding(.bottom, DS.Spacing.xl)
                    .onAppear {
                        isVisible = true
                    }
                }
            }

            VStack(spacing: DS.Spacing.md) {
                DSPrimaryButton(title: "WhatsNew.Continue") {
                    isPresented = false
                }

                Button {
                    isPresented = false
                    navigateToSupport()
                } label: {
                    Text(LocalizedStringKey("Support.Promo.Title"))
                        .font(DS.Typography.subheadline(fontDesign, weight: .semibold))
                        .foregroundStyle(DS.Colors.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, DS.Spacing.lg)
            .padding(.top, DS.Spacing.md)
            .padding(.bottom, DS.Spacing.xl)
            .background(DS.Colors.canvas)
        }
        .dsCanvasBackground()
        .dsSheetBackground()
    }
}

typealias PressableButtonStyle = DSPressableButtonStyle

struct WhatsNewView_Previews: PreviewProvider {
    static var previews: some View {
        WhatsNewView(isPresented: .constant(true), navigateToSupport: {}, items: [
            WhatsNewItem(title: "Redesigned UI", description: "We've updated the look and feel of the app to be more modern and intuitive.", iconName: "sparkles"),
            WhatsNewItem(title: "Support This App", description: "You can now support the development of Christ In Song directly from the new Support tab!", iconName: "heart.fill")
        ])
        .preferredColorScheme(.dark)
    }
}
