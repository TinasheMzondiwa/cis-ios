//
//  HymnalBookCardView.swift
//  ChristInSong
//
//  Created by Tinashe on 2026-11-25.
//

import SwiftUI

enum HymnalCardStyle {
    case horizontalCard
    case listThumbnail
}

struct HymnalBookCardView: View {
    let book: StoreBook
    var style: HymnalCardStyle = .horizontalCard
    
    private var baseColor: Color {
        Color(hex: HymnalColors.hex(for: book.key))
    }
    
    private let foilColor: Color = Color(red: 0.96, green: 0.91, blue: 0.80)
    
    var body: some View {
        switch style {
        case .horizontalCard:
            horizontalCardView
        case .listThumbnail:
            listThumbnailView
        }
    }
    
    // MARK: - Horizontal Card View
    private var horizontalCardView: some View {
        VStack(alignment: .leading, spacing: 8) {
            bookCover(width: 124, height: 170, isMini: false)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(book.title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(book.language)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            .frame(width: 124, alignment: .leading)
        }
        .frame(width: 124)
        .contentShape(Rectangle())
    }
    
    // MARK: - List Thumbnail View
    private var listThumbnailView: some View {
        bookCover(width: 40, height: 54, isMini: true)
    }
    
    // MARK: - Reusable Book Cover
    @ViewBuilder
    private func bookCover(width: CGFloat, height: CGFloat, isMini: Bool) -> some View {
        ZStack {
            // Main Cover Color with Leather Texture Gradient
            RoundedRectangle(cornerRadius: isMini ? 4 : 6, style: .continuous)
                .fill(baseColor)
                .overlay(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.14),
                            Color.clear,
                            Color.black.opacity(0.24)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            // Left Spine Band
            HStack(spacing: 0) {
                Rectangle()
                    .fill(Color.black.opacity(0.32))
                    .frame(width: isMini ? 4.5 : 12)
                
                // Crease Highlight / Divider
                Rectangle()
                    .fill(Color.black.opacity(0.22))
                    .frame(width: isMini ? 0.8 : 1.2)
                
                Spacer()
            }
            .clipShape(RoundedRectangle(cornerRadius: isMini ? 4 : 6, style: .continuous))
            
            // Debossed Cover Details
            if isMini {
                // Mini Cover Details: subtle accent lines & miniature debossed bars
                VStack(spacing: 3) {
                    // Top Accent Rule
                    Rectangle()
                        .fill(foilColor.opacity(0.45))
                        .frame(width: 18, height: 0.8)
                    
                    Spacer()
                    
                    // Center Mini Title Bars
                    VStack(spacing: 2) {
                        Rectangle()
                            .fill(foilColor.opacity(0.6))
                            .frame(width: 20, height: 1)
                        Rectangle()
                            .fill(foilColor.opacity(0.4))
                            .frame(width: 14, height: 1)
                    }
                    
                    Spacer()
                    
                    // Bottom Accent Rule
                    Rectangle()
                        .fill(foilColor.opacity(0.45))
                        .frame(width: 18, height: 0.8)
                }
                .padding(.vertical, 7)
                .padding(.leading, 4.5)
            } else {
                // Full Cover Details (matching mock)
                VStack(spacing: 0) {
                    // Top Accent Double Rules
                    VStack(spacing: 2.5) {
                        Rectangle()
                            .fill(foilColor.opacity(0.65))
                            .frame(width: 62, height: 1)
                        Rectangle()
                            .fill(foilColor.opacity(0.45))
                            .frame(width: 46, height: 1)
                    }
                    .padding(.top, 16)
                    
                    Spacer()
                    
                    // Centered Debossed Title
                    Text(book.title.uppercased())
                        .font(.system(size: 10.5, weight: .bold, design: .serif))
                        .foregroundColor(foilColor)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                        .tracking(0.7)
                        .lineLimit(3)
                        .padding(.horizontal, 10)
                        .shadow(color: Color.black.opacity(0.45), radius: 0.5, x: 0, y: 0.5)
                    
                    Spacer()
                    
                    // Bottom Accent Double Rules
                    VStack(spacing: 2.5) {
                        Rectangle()
                            .fill(foilColor.opacity(0.45))
                            .frame(width: 46, height: 1)
                        Rectangle()
                            .fill(foilColor.opacity(0.65))
                            .frame(width: 62, height: 1)
                    }
                    .padding(.bottom, 16)
                }
                .padding(.leading, 7)
            }
            
            // Subtle Inner Border
            RoundedRectangle(cornerRadius: isMini ? 4 : 6, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
            
            // Active Selection Indicator Badge
            if book.isSelected {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.98, green: 0.84, blue: 0.45))
                                .frame(width: isMini ? 12 : 18, height: isMini ? 12 : 18)
                                .shadow(color: Color.black.opacity(0.35), radius: 1.5, x: 0, y: 1)
                            
                            Image(systemName: "checkmark")
                                .font(.system(size: isMini ? 6 : 9, weight: .bold))
                                .foregroundColor(Color(red: 0.25, green: 0.16, blue: 0.05))
                        }
                        .padding(.trailing, isMini ? 3 : 6)
                        .padding(.bottom, isMini ? 3 : 6)
                    }
                }
            }
        }
        .frame(width: width, height: height)
        .shadow(color: Color.black.opacity(0.28), radius: isMini ? 2 : 4, x: 0, y: isMini ? 1.5 : 2.5)
    }
}

#Preview {
    HStack(spacing: 20) {
        HymnalBookCardView(
            book: StoreBook(key: "english", language: "English", title: "Christ In Song", isSelected: true),
            style: .horizontalCard
        )
        
        HymnalBookCardView(
            book: StoreBook(key: "tswana", language: "Tswana", title: "Keresete Mo Kopelong", isSelected: false),
            style: .horizontalCard
        )
        
        HymnalBookCardView(
            book: StoreBook(key: "shona", language: "Shona", title: "Kristu MuNzwiyo", isSelected: false),
            style: .listThumbnail
        )
    }
    .padding()
    .preferredColorScheme(.dark)
}
