//
//  HymnsView.swift
//  ChristInSong
//
//  Created by Tinashe  on 2020/07/14.
//

import SwiftUI

struct HymnsView: View {
    @EnvironmentObject var vm: CISAppViewModel
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dsFontDesign) private var fontDesign
    @StateObject private var bannerManager = BannerManager.shared

    @State private var filterQuery: String = ""
    @AppStorage("sort") var sortOption: String = Sort.number.rawValue

    @State private var showingNumberPicker = false
    @State private var hymnToOpen: StoreHymn?

    var navigateToSupport: (() -> Void)? = nil

    var filteredHymns: [StoreHymn] {
        let trimmed = filterQuery.trimmed
        if trimmed.isEmpty {
            return vm.hymnsFromSelectedBook
        } else {
            let normalizedQuery = trimmed.normalizedForSearch
            return vm.hymnsFromSelectedBook.filter { hymn in
                if !normalizedQuery.isEmpty && (hymn.normalizedTitle.contains(normalizedQuery) || hymn.normalizedLyrics.contains(normalizedQuery)) {
                    return true
                }
                return "\(hymn.number) - \(hymn.title)".localizedCaseInsensitiveContains(trimmed) ||
                hymn.lyrics.contains(where: {
                    $0.lines.contains(where: { $0.localizedCaseInsensitiveContains(trimmed) })
                })
            }
        }
    }

    private var books: [StoreBook] {
        vm.allBooks.map {
            StoreBook(
                key: $0.key,
                language: $0.language,
                title: $0.title,
                isSelected: $0.key == vm.selectedBook?.key,
                refrainLabel: $0.refrainLabel
            )
        }
    }

    private var sortButton: some View {
        Button {
            HapticsManager.instance.trigger(.light)
            AnalyticsManager.shared.logEvent("click_sort_hymns")

            withAnimation {
                sortOption = sortOption == Sort.titleStr.rawValue ? Sort.number.rawValue : Sort.titleStr.rawValue
                vm.toggleHymnsSorting(using: Sort(rawValue: sortOption) ?? .titleStr)
            }
        } label: {
            Text(LocalizedStringKey(sortOption == Sort.titleStr.rawValue ? "Sort.Number" : "Sort.Title"))
                .font(DS.Typography.subheadline(fontDesign, weight: .semibold).monospacedDigit())
        }
    }

    var body: some View {
        #if os(iOS)
        NavigationStack {
            iOSContent
        }
        #else
        searchableContent
            .frame(minWidth: 300, idealWidth: 500)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HymnalsPickerUIView(
                        book: vm.selectedBook?.title ?? "Christ In Song",
                        books: books,
                        onSelect: { book in vm.setSelectedBook(to: book) }
                    )
                }
                ToolbarItem(placement: .navigation) {
                    Button {
                        showingNumberPicker.toggle()
                    } label: {
                        Image(systemName: "number.circle")
                    }
                }
            }
        #endif
    }

    private var content: some View {
        List {
            if bannerManager.isBannerVisible {
                Section {
                    SupportBannerView {
                        AnalyticsManager.shared.logEvent("click_support_banner")
                        HapticsManager.instance.trigger(.success)
                        navigateToSupport?()
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 8, trailing: 0))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            }

            Section {
                ForEach(filteredHymns, id: \.id) { hymn in
                    NavigationLink {
                        HymnView(displayedHymn: hymn)
                    } label: {
                        HymnListRow(
                            hymn: hymn,
                            sortByNumber: sortOption == Sort.number.rawValue
                        )
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(
                            sortOption == Sort.number.rawValue
                                ? "\(hymn.number) - \(hymn.title)"
                                : "\(hymn.title) - \(hymn.number)"
                        )
                    }
                    .listRowBackground(DS.Colors.card)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 7, leading: 14, bottom: 7, trailing: 14))
                }
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .padding(.horizontal, sizeClass == .regular ? 44 : 0)
        .dsCanvasBackground()
        .resignKeyboardOnDragGesture()
        .navigationDestination(isPresented: Binding(
            get: { hymnToOpen != nil },
            set: { if !$0 { hymnToOpen = nil } }
        )) {
            if let hymn = hymnToOpen {
                HymnView(displayedHymn: hymn)
            }
        }
        .task {
            AnalyticsManager.shared.logScreen(name: "HymnsView")
            await bannerManager.fetchBannerStatus()
        }
        .modifier(
            NumberPickerPresentation(
                isPresented: $showingNumberPicker,
                maxNumber: vm.hymnsFromSelectedBook.map(\.number).max() ?? vm.hymnsFromSelectedBook.count,
                availableNumbers: Set(vm.hymnsFromSelectedBook.map(\.number)),
                onSelect: { selectedNumber in
                    if let hymn = vm.hymnsFromSelectedBook.first(where: { $0.number == selectedNumber }) {
                        AnalyticsManager.shared.logEvent("click_hymn_number_picker", parameters: ["number": selectedNumber])
                        hymnToOpen = hymn
                    }
                }
            )
        )
    }

    @ViewBuilder
    private var searchableContent: some View {
        if #available(iOS 18.0, *) {
            content
        } else {
            content
                .searchable(text: $filterQuery)
        }
    }

    #if os(iOS)
    private var iOSContent: some View {
        searchableContent
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    sortButton
                }

                ToolbarItem(placement: .principal) {
                    HymnalsPickerUIView(
                        book: vm.selectedBook?.title ?? "Christ In Song",
                        books: books,
                        onSelect: { book in vm.setSelectedBook(to: book) }
                    )
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticsManager.instance.trigger(.light)
                        showingNumberPicker.toggle()
                        AnalyticsManager.shared.logEvent("click_show_number_picker", parameters: ["source": "hymns_view"])
                    } label: {
                        SFSymbol.number
                    }
                    .accessibilityIdentifier("number_picker_button")
                }
            }
    }
    #endif
}

struct HymnListRow: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let hymn: StoreHymn
    var sortByNumber: Bool = true

    var body: some View {
        HStack(spacing: 12) {
            if sortByNumber {
                numberBadge
            }

            Text(hymn.title)
                .font(DS.Typography.rowTitle(fontDesign, weight: .semibold))
                .foregroundStyle(DS.Colors.textPrimary)
                .lineLimit(1)

            Spacer(minLength: 4)

            if !sortByNumber {
                numberBadge
            }
        }
        .padding(.vertical, 3)
    }

    private var numberBadge: some View {
        Text("\(hymn.number)")
            .font(DS.Typography.footnote(fontDesign, weight: .semibold).monospacedDigit())
            .foregroundStyle(DS.Colors.textSecondary)
            .frame(minWidth: 34)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(DS.Colors.cardElevated)
            )
    }
}

#if DEBUG
struct HymnsView_Previews: PreviewProvider {
    static var previews: some View {
        HymnsView()
            .environmentObject(CISAppViewModel.sample)
            .preferredColorScheme(.dark)
    }
}
#endif

typealias Sort = CISAppViewModel.Sort
