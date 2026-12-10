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
    @Environment(\.dsFontDesign) private var fontDesign

    let book: StoreBook
    var style: HymnalCardStyle = .horizontalCard
    
    private var baseColor: Color {
        Color(hex: HymnalColors.hex(for: book.key))
    }
    
    private var supportsTunes: Bool {
        TunePlayer.supportsTunes(bookKey: book.key)
    }
    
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
            horizontalCoverView
            
            VStack(alignment: .leading, spacing: 2) {
                Text(book.title)
                    .font(.system(size: 14.5, weight: .semibold, design: fontDesign))
                    .foregroundStyle(DS.Colors.textPrimary)
                    .lineLimit(1)
                
                Text(book.language)
                    .font(.system(size: 13, weight: .regular, design: fontDesign))
                    .foregroundStyle(DS.Colors.textSecondary)
                    .lineLimit(1)
            }
            .frame(width: 124, alignment: .leading)
        }
        .frame(width: 124)
        .contentShape(Rectangle())
    }
    
    // MARK: - List Thumbnail View (Miniature Book matching Mock)
    private var listThumbnailView: some View {
        ZStack {
            // Leather book cover with gradient
            RoundedRectangle(cornerRadius: 5, style: .continuous)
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
            
            // Left Spine Crease
            HStack(spacing: 0) {
                Rectangle()
                    .fill(Color.black.opacity(0.32))
                    .frame(width: 4.5)
                
                Rectangle()
                    .fill(Color.black.opacity(0.20))
                    .frame(width: 0.8)
                
                Spacer()
            }
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            
            
            // Debossed Cover Details
            VStack(spacing: 0) {
                
                Spacer()
                
                // Top double accent rules
                VStack(spacing: 1.5) {
                    Rectangle()
                        .fill(Color.white.opacity(0.45))
                        .frame(width: 20, height: 0.8)
                    Rectangle()
                        .fill(Color.white.opacity(0.20))
                        .frame(width: 14, height: 0.8)
                }
                .padding(.top, 5)
                
                Spacer(minLength: 2)
                
                
                Spacer(minLength: 2)
                
                // Bottom double accent rules
                VStack(spacing: 1.5) {
                    Rectangle()
                        .fill(Color.white.opacity(0.20))
                        .frame(width: 14, height: 0.8)
                    Rectangle()
                        .fill(Color.white.opacity(0.25))
                        .frame(width: 20, height: 0.8)
                }
                .padding(.bottom, 5)
                
                Spacer()
            }
            .padding(.leading, 4.5)
            
            // Subtle Inner Border
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8)
            
            // Selection Badge
            if book.isSelected {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.98, green: 0.84, blue: 0.45))
                                .frame(width: 12, height: 12)
                                .shadow(color: Color.black.opacity(0.35), radius: 1, x: 0, y: 0.5)
                            
                            Image(systemName: "checkmark")
                                .font(.system(size: 6, weight: .bold))
                                .foregroundColor(Color(red: 0.25, green: 0.16, blue: 0.05))
                        }
                        .padding(.trailing, 2.5)
                        .padding(.bottom, 2.5)
                    }
                }
            }
        }
        .frame(width: 40, height: 54)
        .shadow(color: Color.black.opacity(0.28), radius: 2, x: 0, y: 1.5)
    }
    
    // MARK: - Horizontal Cover View
    private var horizontalCoverView: some View {
        ZStack {
            // Book Background with Spine & Page Edges
            ZStack {
                baseColor
                
                // Gilded Page Edges on Right Side
                HStack(spacing: 0) {
                    Spacer()
                    Rectangle()
                        .fill(Color.black.opacity(0.18))
                        .frame(width: 0.5)
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.85, green: 0.78, blue: 0.60),
                                    Color(red: 0.95, green: 0.90, blue: 0.75),
                                    Color(red: 0.75, green: 0.68, blue: 0.50)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 5)
                }
                
                // Spine Crease & Shadow on Left Edge
                HStack {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.black.opacity(0.45),
                                    Color.black.opacity(0.15),
                                    Color.white.opacity(0.08),
                                    Color.black.opacity(0.25)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 12)
                    Spacer()
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            
            // TV Card Content Layout (without hymn count)
            VStack(spacing: 6) {
                VStack(spacing: 6) {
                    // Top Header: Language Tag & Tune Icon
                    HStack(alignment: .top, spacing: 4) {
                        Text(book.language.uppercased())
                            .font(.system(size: 8, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        
                        Spacer(minLength: 2)
                        
                        if supportsTunes {
                            Image(systemName: "music.note")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Color.white.opacity(0.85))
                        }
                    }
                    
                    Spacer(minLength: 4)
                    
                    // Sacred Emblem
                    Image(systemName: supportsTunes ? "music.quarternote.3" : "books.vertical.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(Color.white.opacity(0.85))
                    
                    // Book Title
                    Text(book.title)
                        .font(.system(size: 12, weight: .bold, design: .serif))
                        .foregroundStyle(Color.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .minimumScaleFactor(0.75)
                        .fixedSize(horizontal: false, vertical: true)
                        .shadow(color: Color.black.opacity(0.6), radius: 2, x: 0, y: 1)
                    
                    Spacer(minLength: 4)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 10)
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(Color.white.opacity(0.25), lineWidth: 0.8)
                )
            }
            .padding(.leading, 15)
            .padding(.trailing, 9)
            .padding(.vertical, 9)
            
            // Active Selection Indicator Badge
            if book.isSelected {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.98, green: 0.84, blue: 0.45))
                                .frame(width: 18, height: 18)
                                .shadow(color: Color.black.opacity(0.35), radius: 1.5, x: 0, y: 1)
                            
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(Color(red: 0.25, green: 0.16, blue: 0.05))
                        }
                        .padding(.trailing, 6)
                        .padding(.bottom, 6)
                    }
                }
            }
        }
        .frame(width: 124, height: 170)
        .shadow(color: Color.black.opacity(0.28), radius: 4, x: 0, y: 2.5)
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
