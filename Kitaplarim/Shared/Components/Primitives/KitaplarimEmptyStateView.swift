//
//  KitaplarimEmptyStateView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

public struct EmptyStateActionButton: View {
    let title: String
    let systemImage: String?
    let action: () -> Void

    public init(title: String, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(.system(size: 15, weight: .semibold))
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(AppColors.primaryFill)
            .foregroundStyle(AppColors.onPrimaryFill)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.button))
            .appShadow(AppShadow.card)
        }
        .buttonStyle(CardPressButtonStyle())
    }
}

public struct EmptyStateActionLabel: View {
    let title: String
    let systemImage: String?

    public init(title: String, systemImage: String? = nil) {
        self.title = title
        self.systemImage = systemImage
    }

    public var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(AppTypography.headline)
            }
            Text(title)
                .font(AppTypography.headline)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(AppColors.primaryFill)
        .foregroundStyle(AppColors.onPrimaryFill)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.button))
        .appShadow(AppShadow.card)
    }
}

public struct KitaplarimEmptyStateView<Actions: View>: View {
    let title: LocalizedStringKey
    let systemImage: String
    let description: LocalizedStringKey?
    @ViewBuilder let actions: () -> Actions

    public init(
        title: LocalizedStringKey,
        systemImage: String,
        description: LocalizedStringKey? = nil,
        @ViewBuilder actions: @escaping () -> Actions
    ) {
        self.title = title
        self.systemImage = systemImage
        self.description = description
        self.actions = actions
    }

    public init(
        title: String,
        systemImage: String,
        description: String? = nil,
        @ViewBuilder actions: @escaping () -> Actions
    ) {
        self.title = LocalizedStringKey(title)
        self.systemImage = systemImage
        self.description = description.map { LocalizedStringKey($0) }
        self.actions = actions
    }
    public var body: some View {
        ContentUnavailableView {
            Label {
                Text(title)
                    .font(AppTypography.title3)
                    .foregroundStyle(AppColors.textPrimary)
            } icon: {
                Image(systemName: systemImage)
                    .font(.system(size: 52))
                    .foregroundStyle(AppColors.primary.opacity(0.8))
            }
        } description: {
            if let description {
                Text(description)
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        } actions: {
            actions()
        }
    }
}

extension KitaplarimEmptyStateView where Actions == EmptyView {
    public init(
        title: LocalizedStringKey,
        systemImage: String,
        description: LocalizedStringKey? = nil
    ) {
        self.init(title: title, systemImage: systemImage, description: description) {
            EmptyView()
        }
    }

    public init(
        title: String,
        systemImage: String,
        description: String? = nil
    ) {
        self.init(title: LocalizedStringKey(title), systemImage: systemImage, description: description.map { LocalizedStringKey($0) }) {
            EmptyView()
        }
    }
}

extension KitaplarimEmptyStateView where Actions == EmptyStateActionButton {
    public init(
        title: LocalizedStringKey,
        systemImage: String,
        description: LocalizedStringKey? = nil,
        actionTitle: String,
        actionSystemImage: String? = nil,
        action: @escaping () -> Void
    ) {
        self.init(title: title, systemImage: systemImage, description: description) {
            EmptyStateActionButton(title: actionTitle, systemImage: actionSystemImage, action: action)
        }
    }

    public init(
        title: String,
        systemImage: String,
        description: String? = nil,
        actionTitle: String,
        actionSystemImage: String? = nil,
        action: @escaping () -> Void
    ) {
        self.init(title: LocalizedStringKey(title), systemImage: systemImage, description: description.map { LocalizedStringKey($0) }) {
            EmptyStateActionButton(title: actionTitle, systemImage: actionSystemImage, action: action)
        }
    }
}
