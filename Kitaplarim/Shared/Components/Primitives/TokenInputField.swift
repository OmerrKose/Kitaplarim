//
//  TokenInputField.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.03.2026.
//

import SwiftUI

struct TokenInputField: View {
    let title: String
    let placeholder: String
    @Binding var tokens: [String]
    let suggestions: [String]
    var icon: String? = nil   // optional SF Symbol shown before the title
    var maxSuggestions: Int = 10

    @State private var inputText = ""
    @State private var filteredSuggestions: [String] = []
    @State private var debounceTask: Task<Void, Never>? = nil
    @FocusState private var isFocused: Bool

    private func updateFilteredSuggestions(for query: String) {
        debounceTask?.cancel()
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            filteredSuggestions = []
            return
        }

        debounceTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 150_000_000)
            guard !Task.isCancelled else { return }
            let lowerInput = trimmed.lowercased()
            let tokenSet = Set(tokens)
            let matched = suggestions.lazy
                .filter { $0.lowercased().contains(lowerInput) && !tokenSet.contains($0) }
                .prefix(maxSuggestions)
            filteredSuggestions = Array(matched)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Title row (with optional icon)
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .foregroundStyle(AppColors.accent)
                        .frame(width: 22, alignment: .center)
                }
                Text(LocalizedStringKey(title))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // Tokens Display
            if !tokens.isEmpty {
                wrappingTokensView
            }

            // Input Field
            VStack(alignment: .leading, spacing: 0) {
                TextField(LocalizedStringKey(placeholder), text: $inputText)
                    .focused($isFocused)
                    .textInputAutocapitalization(.words)
                    .disableAutocorrection(true)
                    .onSubmit {
                        addToken(inputText)
                    }
                    .onChange(of: inputText) { _, newValue in
                        // Auto-commit on comma
                        if newValue.hasSuffix(",") {
                            let clean = String(newValue.dropLast())
                            addToken(clean)
                            updateFilteredSuggestions(for: "")
                            return
                        }
                        updateFilteredSuggestions(for: newValue)
                    }
                    .onChange(of: tokens) { _, _ in
                        updateFilteredSuggestions(for: inputText)
                    }
                    .onChange(of: suggestions) { _, _ in
                        updateFilteredSuggestions(for: inputText)
                    }
                    .onChange(of: isFocused) { _, focused in
                        if focused {
                            updateFilteredSuggestions(for: inputText)
                        }
                    }

                // Suggestions Dropdown (appears when typing)
                if isFocused && !filteredSuggestions.isEmpty {
                    Divider().padding(.vertical, 8)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(filteredSuggestions, id: \.self) { suggestion in
                                Button {
                                    addToken(suggestion)
                                } label: {
                                    Text(suggestion)
                                        .font(.subheadline)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color(uiColor: .tertiarySystemFill))
                                        .clipShape(Capsule())
                                        .foregroundStyle(.primary)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 4)
                }
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Token Wrapping View

    @ViewBuilder
    private var wrappingTokensView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(tokens, id: \.self) { token in
                    HStack(spacing: 4) {
                        Text(token)
                            .lineLimit(1)
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(AppColors.accent.opacity(0.12))
                    .foregroundStyle(AppColors.accent)
                    .clipShape(Capsule())
                    .onTapGesture {
                        removeToken(token)
                    }
                }
            }
        }
    }

    private func addToken(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !clean.isEmpty && !tokens.contains(clean) {
            withAnimation(AppAnimation.press) {
                tokens.append(clean)
            }
        }
        inputText = ""
        filteredSuggestions = []
    }

    private func removeToken(_ token: String) {
        withAnimation(AppAnimation.press) {
            tokens.removeAll(where: { $0 == token })
        }
    }
}
