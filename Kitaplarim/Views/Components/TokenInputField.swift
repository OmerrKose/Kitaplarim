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
    
    @State private var inputText = ""
    @FocusState private var isFocused: Bool
    
    var filteredSuggestions: [String] {
        guard !inputText.isEmpty else { return [] }
        let lowerInput = inputText.lowercased()
        return suggestions.filter { $0.lowercased().contains(lowerInput) && !tokens.contains($0) }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Title
            Text(LocalizedStringKey(title))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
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
        // A simple wrapping flow layout using iOS 16 FlowLayout strategy via GeometryReader is complex.
        // We'll use a horizontal scroll view for simplicity and reliability inside a Form.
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
                    .background(Color.indigo.opacity(0.15))
                    .foregroundStyle(.indigo)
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
            withAnimation(.spring) {
                tokens.append(clean)
            }
        }
        inputText = ""
    }
    
    private func removeToken(_ token: String) {
        withAnimation(.spring) {
            tokens.removeAll(where: { $0 == token })
        }
    }
}
