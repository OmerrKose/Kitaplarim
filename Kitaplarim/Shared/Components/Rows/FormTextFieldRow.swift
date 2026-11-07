//
//  FormTextFieldRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 24.04.2026.
//

import SwiftUI

/// Sabit etiketli, ikonlu ve textField bulunduran form satırı.
struct FormTextFieldRow: View {
    let icon: String
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboardType: UIKeyboardType = .default
    var axis: Axis = .horizontal

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(AppColors.accent)
                .frame(width: 22)
            
            Text(LocalizedStringKey(label))
                .foregroundStyle(.primary)
            
            Spacer(minLength: 8)
            
            if axis == .vertical {
                TextField(LocalizedStringKey(placeholder), text: $text, axis: .vertical)
                    .keyboardType(keyboardType)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.secondary)
                    .lineLimit(1...5)
                    .textInputAutocapitalization(.never)
            } else {
                TextField(LocalizedStringKey(placeholder), text: $text)
                    .keyboardType(keyboardType)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.secondary)
                    .textInputAutocapitalization(.never)
            }
        }
    }
}
