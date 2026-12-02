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

    var body: some View {
        VStack(spacing: 24) {
            
            Spacer()
            
            // Icon
            Text("🙏")
                .font(.system(size: 64))
            
            // Title
            Text(LocalizedStringKey("Support.ThankYou.Title"))
                .font(.title.bold())
            
            // Message
            Text(messageKey)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            // Button
            Button(LocalizedStringKey("WhatsNew.Continue")) {
                dismiss()
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.accentColor)
            .foregroundColor(.white)
            .cornerRadius(14)
            .padding(.horizontal)
            
            Spacer()
        }
        .padding()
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
}
