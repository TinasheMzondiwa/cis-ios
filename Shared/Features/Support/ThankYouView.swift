//
//  ThankYouView.swift
//  iOS
//
//  Created by Tinashe Mzondiwa on 2026-04-19.
//

import SwiftUI

struct ThankYouView: View {
    let productID: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsFontDesign) private var fontDesign

    var body: some View {
        VStack(spacing: DS.Spacing.xl) {
            Spacer()

            DSCard(padding: DS.Spacing.xl) {
                VStack(spacing: DS.Spacing.md) {
                    Text("🙏")
                        .font(.system(size: 60))

                    Text(LocalizedStringKey("Support.ThankYou.Title"))
                        .font(DS.Typography.screenTitle(fontDesign))
                        .foregroundStyle(DS.Colors.textPrimary)

                    Text(messageKey)
                        .font(DS.Typography.body(fontDesign))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(DS.Colors.textSecondary)
                        .lineSpacing(3)
                }
                .frame(maxWidth: .infinity)
            }

            DSPrimaryButton(title: "WhatsNew.Continue") {
                dismiss()
            }

            Spacer()
        }
        .padding(DS.Spacing.lg)
        .dsCanvasBackground()
        .presentationDragIndicator(.visible)
        .dsSheetBackground()
    }

    private var messageKey: LocalizedStringKey {
        switch productID {
        case "tip_small":
            return LocalizedStringKey("Support.ThankYou.Message.Small")
        case "tip_medium":
            return LocalizedStringKey("Support.ThankYou.Message.Medium")
        case "tip_large":
            return LocalizedStringKey("Support.ThankYou.Message.Large")
        case "tip_xlarge":
            return LocalizedStringKey("Support.ThankYou.Message.XLarge")
        default:
            return LocalizedStringKey("Support.ThankYou.Message.Default")
        }
    }
}

#Preview {
    ThankYouView(productID: "tip_xlarge")
        .preferredColorScheme(.dark)
}
