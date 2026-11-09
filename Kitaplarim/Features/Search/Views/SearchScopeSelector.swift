//
//  SearchScopeSelector.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

struct SearchScopeSelector: View {
    @Binding var selectedScope: SearchScope
    var onSelect: (() -> Void)? = nil
    @Namespace private var scopeNamespace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(SearchScope.allCases) { scope in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedScope = scope
                    }
                    onSelect?()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: scope == .online ? "globe" : "books.vertical")
                            .font(AppTypography.captionBold)
                        Text(scope.rawValue)
                            .font(AppTypography.subheadlineBold)
                    }
                    .foregroundStyle(selectedScope == scope ? .white : AppColors.primaryText)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background {
                        if selectedScope == scope {
                            Capsule()
                                .fill(AppColors.primaryFill)
                                .matchedGeometryEffect(id: "scopeBackground", in: scopeNamespace)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
    }
}
