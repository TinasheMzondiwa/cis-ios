//
//  HymnView.swift
//  ChristInSong
//
//  Created by Tinashe  on 2020/07/18.
//

import SwiftUI

struct HymnView: View {
    @EnvironmentObject var vm: CISAppViewModel
    @EnvironmentObject var tunePlayer: TunePlayer
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass: UserInterfaceSizeClass?
    
    @State private var displayedBook: StoreBook?
    @State var displayedHymn: StoreHymn
    @State private var currState: (message: String, state: AlertState)? = nil
    @State private var showingHUD = false
    @State private var showingTextSettings = false
    @State private var showingNumberPicker = false
    @State private var showingShareSheet = false
    
    private var books: [StoreBook] {
        return vm.allBooks.map {
            StoreBook(
                key: $0.key,
                language: $0.language,
                title: $0.title,
                isSelected: $0.key == displayedHymn.book,
                refrainLabel: $0.refrainLabel
            )
        }
    }
    
    private func swipeTo(direction: CISAppViewModel.SwipeDirection) {
        var newHymn: StoreHymn?
        switch direction {
            
        case .forward:
            newHymn = vm.getNextOrPreviousHymn(to: displayedHymn, swipeDirection: .forward)
        case .backward:
            newHymn = vm.getNextOrPreviousHymn(to: displayedHymn, swipeDirection: .backward)
        }
        
        if let newHymn {
            displayedHymn = newHymn
        } else {
            currState = (NSLocalizedString("Hymn.NoMore", comment: ""), .warning)
        }
    }
    
    private func setSelectedBook(to book: StoreBook) {
        if let newHymn = vm.get(similarHymnTo: displayedHymn, from: book) {
            displayedBook = book
            displayedHymn = newHymn
        } else {
            displayedBook = vm.selectedBook
            // Hymn not found
            currState = (String(format: NSLocalizedString("Hymn.NotAvailableInBook", comment: ""), displayedHymn.number, book.title), .warning)
            showingHUD = true
        }
    }
    
    var body: some View {
        ZStack {
            HymnContainerView(
                previousHymn: displayedHymn.number > 1 ? displayedHymn.number - 1 : nil,
                nextHymn: displayedHymn.number < vm.hymnsFromSelectedBook.count ? displayedHymn.number + 1 : nil,
                enabled: true,
                onPreviousHymn: { swipeTo(direction: .backward) },
                onNextHymn: { swipeTo(direction: .forward) },
            ) {
                ScrollView {
                    VStack(alignment: .center, spacing: 20) {
                        
                        HymnInfoUIView(
                            title: displayedHymn.title,
                            hymnNumber: displayedHymn.number,
                            titleEnglish: displayedHymn.titleEnglish,
                            hymnalReferences: displayedHymn.hymnalReferences,
                            bookKey: displayedHymn.book,
                            bookTitle: vm.allBooks.first(where: { $0.key == displayedHymn.book })?.title ?? vm.selectedBook?.title
                        )
                        
                        VStack(alignment: .center, spacing: 20) {
                            ForEach(Array(displayedHymn.lyrics.enumerated()), id: \.offset) { _, lyric in
                                if lyric.type == "refrain" {
                                    ChorusUiView(
                                        lines: lyric.lines,
                                        refrainLabel: vm.selectedBook?.refrainLabel
                                    )
                                } else {
                                    VerseUIView(
                                        index: lyric.index ?? 0,
                                        lines: lyric.lines
                                    )
                                }
                            }
                        }
                        .textSelectionAffinity(.upstream)
                        
                        if tunePlayer.hasTrack {
                            Spacer()
                                .frame(height: 80)
                        }
                    }
                    .padding()
                    .frame(maxWidth: 700)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
            }
        }
        .toolbar {
            
            ToolbarItem(placement: .principal) {
                HymnalsPickerUIView(
                    book: displayedBook?.title ?? defaultTitle(),
                    books: books,
                    onSelect: { book in setSelectedBook(to: book) }
                )
            }
            
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button {
                    HapticsManager.instance.trigger(.buttonPress)
                    showingNumberPicker.toggle()
                    AnalyticsManager.shared.logEvent("click_show_number_picker", parameters: ["source": "hymn_view"])
                } label: {
                    SFSymbol.number
                }
                .modifier(
                    NumberPickerPresentation(
                        isPresented: $showingNumberPicker,
                        maxNumber: vm.hymnsFromSelectedBook.count,
                        onSelect: { selectedNumber in
                            if let hymn = vm.hymnsFromSelectedBook.first(where: { $0.number == selectedNumber }) {
                                displayedHymn = hymn
                            }
                        }
                    )
                )
                
                Menu {
                    Button(action: {
                        HapticsManager.instance.trigger(.buttonPress)
                        vm.toggleCollectionSheetVisibility()
                        AnalyticsManager.shared.logEvent("click_add_hymn_to_collection")
                    }) {
                        Label(LocalizedStringKey("Collections.Add"), systemImage: "text.badge.plus")
                    }
                    
                    Button(action: {
                        HapticsManager.instance.trigger(.buttonPress)
                        AnalyticsManager.shared.logEvent("click_hymn_text_options")
                        
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                            showingTextSettings.toggle()
                        }
                    }) {
                        Label(LocalizedStringKey("Text.Format"), systemImage: SFSymbol.textFormat.rawValue)
                    }
                    
                    Divider()
                    
                    Button(action: {
                        HapticsManager.instance.trigger(.buttonPress)
                        showingShareSheet = true
                        AnalyticsManager.shared.logEvent("click_share_hymn_text")
                    }) {
                        Label(LocalizedStringKey("Hymn.ShareText"), systemImage: "square.and.arrow.up")
                    }
                    
                    Divider()
                    
                    Button(action: {
                        HapticsManager.instance.trigger(.buttonPress)
                        UIApplication.shared.open(URL(string: WebLink.userJot.rawValue)!)
                    }) {
                        Label(LocalizedStringKey("Hymn.ReportIssue"), systemImage: "exclamationmark.bubble")
                    }
                    
                } label: {
                    SFSymbol.ellipsis
                }
                .modifier(
                    TextSettingsPresentation(
                        isPresented: $showingTextSettings,
                        isCompact: horizontalSizeClass == .compact,
                    )
                )
            }
        }
        .sheet(isPresented: $vm.collectionsSheetShown) {
            AddToCollectionView(hymn: displayedHymn)
        }
        .sheet(isPresented: $showingShareSheet) {
            ActivityViewController(items: [displayedHymn.shareText(refrainLabel: vm.selectedBook?.refrainLabel)])
        }
        .hud(state: currState?.state, isPresented: $showingHUD) {
            if let data = currState {
                Label(
                    data.message,
                    systemImage: data.state.rawValue
                )
                .font(.body.weight(.bold))
                .foregroundColor(data.state == .info ? Color.primary : .white)
            }
        }
    }
    
    func defaultTitle() -> String {
        vm.allBooks.first { $0.key == displayedHymn.book }?.title ?? ""
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        HymnView(displayedHymn: CISAppViewModel.sample.hymnsFromSelectedBook.first!)
    }
    .environmentObject(CISAppViewModel.sample)
    .environmentObject(TunePlayer())
}
#endif
