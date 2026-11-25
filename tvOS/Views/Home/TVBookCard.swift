//
//  TVBookCard.swift
//  tvOS
//

import SwiftUI

struct TVBookCard: View {
    let book: StoreBook
    let hymnCount: Int
    var isSelected: Bool = false
    let action: () -> Void
    
    @FocusState private var isFocused: Bool
    
    private var supportsTunes: Bool {
        TunePlayer.supportsTunes(bookKey: book.key)
    }
    
    // Distinct sacred cover color per hymnal
    private var coverColor: Color {
        Color(hex: HymnalColors.hex(for: book.key))
    }
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // Book Background with Spine & Page Edges
                ZStack {
                    coverColor
                    
                    // Gilded Page Edges on Right Side
                    HStack(spacing: 0) {
                        Spacer()
                        Rectangle()
                            .fill(Color.black.opacity(0.18))
                            .frame(width: 1)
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
                            .frame(width: 8)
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
                            .frame(width: 18)
                        Spacer()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                
                // Silver Foil Embossed Frame & Cover Content with generous interior padding
                VStack(spacing: 12) {
                    VStack(spacing: 12) {
                        // Top Header: Language Tag & Tune Icon
                        HStack(alignment: .top, spacing: 6) {
                            Text(book.language.uppercased())
                                .font(TVStyle.uiFont(size: 12, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(Color.white.opacity(0.85))
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                            
                            Spacer(minLength: 4)
                            
                            if supportsTunes {
                                Image(systemName: "music.note")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Color.white.opacity(0.85))
                            }
                        }
                        
                        Spacer(minLength: 6)
                        
                        // Sacred Emblem
                        Image(systemName: supportsTunes ? "music.quarternote.3" : "books.vertical.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(Color.white.opacity(0.85))
                        
                        // Book Title
                        Text(book.title)
                            .font(TVStyle.titleFont(size: 22))
                            .foregroundStyle(Color.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                            .minimumScaleFactor(0.75)
                            .fixedSize(horizontal: false, vertical: true)
                            .layoutPriority(1)
                            .shadow(color: Color.black.opacity(0.6), radius: 4, x: 0, y: 2)
                        
                        Spacer(minLength: 6)
                        
                        // Bottom: Hymn Count Stamp
                        Text(String(format: NSLocalizedString("Collections.HymnsCount", comment: ""), hymnCount))
                            .font(TVStyle.uiFont(size: 14, weight: .semibold))
                            .tracking(1)
                            .foregroundStyle(Color.white.opacity(0.85))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                    )
                }
                .padding(.leading, 22)
                .padding(.trailing, 14)
                .padding(.vertical, 14)
                
                // Active Selection Indicator Badge
                if isSelected {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            ZStack {
                                Circle()
                                    .fill(Color(red: 0.98, green: 0.84, blue: 0.45))
                                    .frame(width: 32, height: 32)
                                    .shadow(color: Color.black.opacity(0.45), radius: 3, x: 0, y: 1.5)
                                
                                Image(systemName: "checkmark")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(Color(red: 0.25, green: 0.16, blue: 0.05))
                            }
                            .padding(.trailing, 10)
                            .padding(.bottom, 10)
                        }
                    }
                }
            }
            .frame(width: 220, height: 310)
        }
        .buttonStyle(.card)
        .focused($isFocused)
    }
}

#Preview {
    let sampleBook = StoreBook(
        key: "sdah",
        language: "English",
        title: "The Seventh-day Adventist Hymnal",
        isSelected: true,
        refrainLabel: "Chorus"
    )
    return TVBookCard(book: sampleBook, hymnCount: 695) {
        print("Book selected")
    }
    .padding(50)
    .background(Color.black)
}
