//
//  HUD.swift
//  iOS
//
//  Created by Tinashe  on 2021/03/13.
//

import SwiftUI

struct HUD<Content: View>: View {
    private let state: AlertState?
    private let content: Content

    init(state: AlertState?, content: Content) {
        self.state = state
        self.content = content
    }

    var body: some View {
        content
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(getColor())
            )
            .overlay(
                Capsule()
                    .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.22), radius: 14, x: 0, y: 6)
            .padding(.top, 8)
    }

    private func getColor() -> Color {
        switch state {
        case .success:
            return DS.Colors.success
        case .error:
            return DS.Colors.danger
        case .warning:
            return DS.Colors.warning
        default:
            return DS.Colors.cardElevated
        }
    }
}

extension View {
    func hud<Content: View>(
        state: AlertState?,
        isPresented: Binding<Bool>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        ZStack(alignment: .top) {
            self

            if isPresented.wrappedValue {
                HUD(state: state, content: content())
                    .transition(AnyTransition.move(edge: .top).combined(with: .opacity))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                            withAnimation {
                                isPresented.wrappedValue = false
                            }
                        }
                    }
                    .zIndex(1)
            }
        }
    }
}
