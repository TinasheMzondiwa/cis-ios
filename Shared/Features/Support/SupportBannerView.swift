//
//  SupportBannerView.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-06-04.
//

import SwiftUI

struct SupportBannerView: View {
    let action: () -> Void
    
    private let preciseMessageKeys = [
        "Support.Banner.1",
        "Support.Banner.2",
        "Support.Banner.3",
        "Support.Banner.4"
    ]
    
    // Changes the text subtly based on the day of the year to prevent daily visual stagnation
    private var timedMessageKey: LocalizedStringKey {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        let index = dayOfYear % preciseMessageKeys.count
        return LocalizedStringKey(preciseMessageKeys[index])
    }
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            //            Image(systemName: "heart.circle.fill")
            //                .font(.system(size: 24))
            //                .foregroundColor(.accentColor)
            
            ZStack {
                Circle()
                    .fill(Color.teal.opacity(0.15)) // Light green background circle tint
                    .frame(width: 30, height: 30)
                
                Image(systemName: "heart.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.teal) // Matches your custom heart icon design
            }
            
            Text(timedMessageKey)
                .font(.footnote)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color(.systemGray3))
        }
        .onTapGesture {
            action()
        }
    }
}

#Preview {
    SupportBannerView(action: {})
}
