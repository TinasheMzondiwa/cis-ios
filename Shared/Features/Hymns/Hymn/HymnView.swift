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
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass: UserInterfaceSizeClass?
    
    @State private var displayedBook: StoreBook?
    @State var displayedHymn: StoreHymn
    @State private var currState: (message: String, state: AlertState)? = nil
    @State private var showingHUD = false
    @State private var showingTextSettings = false
    @State private var showingNumberPicker = false
    @State private var showingShareSheet = false
    @State private var showingPresentation = false
    @State private var readingStartedAt: Date? = nil
    @State private var didAddHymnInCollectionSheet = false
    
    private var activeBook: StoreBook? {
        vm.allBooks.first(where: { $0.key == displayedHymn.book }) ?? displayedBook ?? vm.selectedBook
    }
    
    private var hymnsInDisplayedBook: [StoreHymn] {
        if vm.selectedBook?.key == displayedHymn.book, !vm.hymnsFromSelectedBook.isEmpty {
            return vm.hymnsFromSelectedBook
        }
        return vm.fetchHymns(from: displayedHymn.book) ?? vm.hymnsFromSelectedBook
    }
    
    private var maxHymnNumberInDisplayedBook: Int {
        hymnsInDisplayedBook.map(\.number).max() ?? hymnsInDisplayedBook.count
    }
    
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
            displayedBook = activeBook
            // Hymn not found
            currState = (String(format: NSLocalizedString("Hymn.NotAvailableInBook", comment: ""), displayedHymn.number, book.title), .warning)
            showingHUD = true
        }
    }
    
    private struct RefreshTrigger: Equatable {
        let hymnID: UUID
        let isPresenting: Bool
    }
    
    private func refreshDisplayedHymn() async {
        // Slides would shift if the lyrics changed mid-presentation. Closing it triggers another refresh.
        guard !showingPresentation else { return }
        
        // Let the reader settle first, so swiping past hymns doesn't fetch each one.
        try? await Task.sleep(for: .milliseconds(500))
        guard !Task.isCancelled else { return }
        
        guard let latest = await vm.refreshHymn(displayedHymn), !Task.isCancelled,
              latest.id == displayedHymn.id, latest != displayedHymn else { return }
        displayedHymn = latest
    }
    
    var body: some View {
        ZStack {
            HymnColors(scheme: colorScheme).background
                .ignoresSafeArea()

            HymnContainerView(
                previousHymn: displayedHymn.number > 1 ? displayedHymn.number - 1 : nil,
                nextHymn: displayedHymn.number < maxHymnNumberInDisplayedBook ? displayedHymn.number + 1 : nil,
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
                            bookTitle: activeBook?.title
                        )
                        
                        VStack(alignment: .center, spacing: 20) {
                            ForEach(Array(displayedHymn.lyrics.enumerated()), id: \.offset) { _, lyric in
                                if lyric.type == "refrain" {
                                    ChorusUiView(
                                        lines: lyric.lines,
                                        refrainLabel: activeBook?.refrainLabel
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
                    book: activeBook?.title ?? defaultTitle(),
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
                        maxNumber: maxHymnNumberInDisplayedBook,
                        availableNumbers: Set(hymnsInDisplayedBook.map(\.number)),
                        onSelect: { selectedNumber in
                            if let hymn = hymnsInDisplayedBook.first(where: { $0.number == selectedNumber }) {
                                displayedHymn = hymn
                                displayedBook = activeBook
                            }
                        }
                    )
                )
                
                Menu {
                    Button(action: {
                        HapticsManager.instance.trigger(.buttonPress)
                        showingPresentation = true
                        AnalyticsManager.shared.logEvent("click_present_hymn", parameters: ["number": displayedHymn.number])
                    }) {
                        Label(LocalizedStringKey("Hymn.Present"), systemImage: "play.rectangle")
                    }
                    .accessibilityIdentifier("present_hymn_button")
                    
                    Divider()
                    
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
                .accessibilityIdentifier("hymn_more_menu")
                .modifier(
                    TextSettingsPresentation(
                        isPresented: $showingTextSettings,
                        isCompact: horizontalSizeClass == .compact,
                    )
                )
            }
        }
        .onAppear {
            if readingStartedAt == nil {
                readingStartedAt = Date()
            }
            ReviewPromptManager.shared.recordHymnOpened(hymnID: displayedHymn.id)
        }
        .onChange(of: displayedHymn.id) { _, newID in
            ReviewPromptManager.shared.recordHymnOpened(hymnID: newID)
        }
        .task(id: RefreshTrigger(hymnID: displayedHymn.id, isPresenting: showingPresentation)) {
            await refreshDisplayedHymn()
        }
        .onDisappear {
            let isPresentingModalChild = showingPresentation
                || showingShareSheet
                || vm.collectionsSheetShown
                || showingNumberPicker
                || showingTextSettings
            guard !isPresentingModalChild, let readingStartedAt else { return }
            let elapsed = Date().timeIntervalSince(readingStartedAt)
            if elapsed >= ReviewPromptManager.minimumReadingDuration {
                ReviewPromptManager.shared.requestReviewIfEligible(
                    trigger: .hymnReadComplete,
                    isAudioPlaying: { tunePlayer.isPlaying }
                )
            }
        }
        .sheet(isPresented: $vm.collectionsSheetShown, onDismiss: {
            guard didAddHymnInCollectionSheet else { return }
            didAddHymnInCollectionSheet = false
            ReviewPromptManager.shared.requestReviewIfEligible(
                trigger: .addedToCollection,
                isAudioPlaying: { tunePlayer.isPlaying }
            )
        }) {
            AddToCollectionView(hymn: displayedHymn) {
                didAddHymnInCollectionSheet = true
            }
        }
        .sheet(isPresented: $showingShareSheet) {
            ActivityViewController(items: [displayedHymn.shareText(refrainLabel: activeBook?.refrainLabel)])
        }
        #if os(iOS)
        .fullScreenCover(isPresented: $showingPresentation, onDismiss: {
            ReviewPromptManager.shared.requestReviewIfEligible(
                trigger: .presentationCompleted,
                isAudioPlaying: { tunePlayer.isPlaying }
            )
        }) {
            HymnPresentationView(hymn: $displayedHymn)
        }
        #else
        .sheet(isPresented: $showingPresentation, onDismiss: {
            ReviewPromptManager.shared.requestReviewIfEligible(
                trigger: .presentationCompleted,
                isAudioPlaying: { tunePlayer.isPlaying }
            )
        }) {
            HymnPresentationView(hymn: $displayedHymn)
                .frame(minWidth: 640, minHeight: 520)
        }
        #endif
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
