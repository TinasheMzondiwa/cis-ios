//
//  NumberPickerView.swift
//  ChristInSong
//
//  Created by Tinashe  on 2026/04/25.
//

import SwiftUI

struct NumberPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsFontDesign) private var fontDesign

    let maxNumber: Int
    var availableNumbers: Set<Int>? = nil
    let onSelect: (Int) -> Void

    @State private var enteredString: String = ""

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    private var isValid: Bool {
        guard let num = Int(enteredString), num >= 1 && num <= maxNumber else { return false }
        if let availableNumbers {
            return availableNumbers.contains(num)
        }
        return true
    }

    var body: some View {
        VStack(spacing: 18) {
            // Sheet Header
            ZStack {
                HStack {
                    Button(LocalizedStringKey("Common.Cancel")) {
                        HapticsManager.instance.trigger(.light)
                        dismiss()
                    }
                    .font(DS.Typography.subheadline(fontDesign, weight: .medium))
                    .foregroundStyle(DS.Colors.textSecondary)

                    Spacer()

                    Button {
                        if let num = Int(enteredString), isValid {
                            HapticsManager.instance.trigger(.success)
                            onSelect(num)
                            dismiss()
                        }
                    } label: {
                        Text(LocalizedStringKey("Common.Go"))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 4)
                            .font(DS.Typography.subheadline(fontDesign, weight: .bold))
                    }
                    .accessibilityIdentifier("go_to_hymn_button")
                    .buttonStyle(.glassProminent)
                    .disabled(!isValid)
                }

                Text(LocalizedStringKey("NumberPicker.Title"))
                    .font(DS.Typography.cardTitle(fontDesign))
                    .foregroundStyle(DS.Colors.textPrimary)
            }
            .padding(.horizontal, DS.Spacing.lg)
            .padding(.top, 26)

            // Typed Number Display
            VStack(spacing: 4) {
                Text(enteredString.isEmpty ? " " : enteredString)
                    .font(DS.Typography.metric(fontDesign, size: 42))
                    .frame(height: 50)
                    .foregroundStyle(isValid || enteredString.isEmpty ? DS.Colors.textPrimary : DS.Colors.danger)

                if !enteredString.isEmpty && !isValid {
                    Text(String(format: NSLocalizedString("NumberPicker.RangePrompt", comment: ""), maxNumber))
                        .font(DS.Typography.footnote(fontDesign, weight: .medium))
                        .foregroundStyle(DS.Colors.danger)
                } else {
                    Text(" ")
                        .font(DS.Typography.footnote(fontDesign))
                }
            }

            // Dial Pad
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(1...9, id: \.self) { digit in
                    DialButton(text: "\(digit)") {
                        append(digit: "\(digit)")
                    }
                }

                Color.clear

                DialButton(text: "0") {
                    append(digit: "0")
                }

                Button {
                    if !enteredString.isEmpty {
                        enteredString.removeLast()
                    }
                    HapticsManager.instance.trigger(.heavy)
                } label: {
                    Image(systemName: "delete.left.fill")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(enteredString.isEmpty ? DS.Colors.textTertiary : DS.Colors.textSecondary)
                        .frame(width: 74, height: 74)
                        .background(
                            Circle()
                                .fill(DS.Colors.card)
                        )
                        .overlay(
                            Circle()
                                .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
                        )
                }
                .buttonStyle(DSPressableButtonStyle())
                .disabled(enteredString.isEmpty)
            }
            .padding(.horizontal, 36)
            .padding(.bottom, DS.Spacing.lg)
            .onChange(of: isValid) { _, new in
                if !new, !enteredString.isEmpty {
                    HapticsManager.instance.trigger(.error)
                }
            }
        }
        .dsSheetBackground()
    }

    private func append(digit: String) {
        if enteredString.count < 3 {
            enteredString.append(digit)
            HapticsManager.instance.trigger(.light)
        } else {
            HapticsManager.instance.trigger(.error)
        }
    }
}

struct DialButton: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let text: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 30, weight: .medium, design: fontDesign).monospacedDigit())
                .foregroundStyle(DS.Colors.textPrimary)
                .frame(width: 74, height: 74)
                .background(
                    Circle()
                        .fill(DS.Colors.cardElevated)
                )
                .overlay(
                    Circle()
                        .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
                )
        }
        .buttonStyle(DSPressableButtonStyle())
    }
}

#Preview {
    NumberPickerView(maxNumber: 300) { _ in }
        .preferredColorScheme(.dark)
}
