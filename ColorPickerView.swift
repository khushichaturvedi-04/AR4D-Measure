//
//  ColorPickerView.swift
//  AR4D Measure
//
//  HIG-compliant color theme picker sheet.
//  Displays all preset themes with a live preview swatch.
//

import SwiftUI

struct ColorPickerView: View {
    @ObservedObject var model: MeasurementModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(MeasureColorTheme.allPresets, id: \.name) { preset in
                        themeRow(name: preset.name, theme: preset.theme)
                    }
                }
                .padding()
            }
            .navigationTitle("Color Theme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func themeRow(name: String, theme: MeasureColorTheme) -> some View {
        let isSelected = model.colorTheme == theme

        return Button {
            withAnimation(.spring(response: 0.3)) {
                model.colorTheme = theme
            }
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()
        } label: {
            HStack(spacing: 16) {
                // Color swatch
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color(uiColor: theme.dotColor))
                        .frame(width: 20, height: 20)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color(uiColor: theme.lineColor))
                        .frame(width: 32, height: 4)
                    Circle()
                        .fill(Color(uiColor: theme.dotColor))
                        .frame(width: 20, height: 20)
                }
                .frame(width: 80)

                Text(name)
                    .font(.system(.body, design: .rounded, weight: .medium))
                    .foregroundStyle(.primary)

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.primary)
                        .font(.system(size: 20))
                }
            }
            .padding()
            .background {
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected
                          ? Color(uiColor: theme.lineColor).opacity(0.15)
                          : Color(UIColor.secondarySystemBackground))
                    .overlay {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color(uiColor: theme.lineColor), lineWidth: 1.5)
                        }
                    }
            }
        }
        .buttonStyle(.plain)
    }
}
