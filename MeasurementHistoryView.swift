//
//  MeasurementHistoryView.swift
//  AR4D Measure
//

import SwiftUI

struct MeasurementHistoryView: View {
    @ObservedObject var model: MeasurementModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if model.savedSessions.isEmpty {
                    emptyState
                } else {
                    sessionList
                }
            }
            .navigationTitle("Saved Sessions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(model.useImperial ? "Metric" : "Imperial") {
                        model.useImperial.toggle()
                    }
                    .font(.subheadline)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private var sessionList: some View {
        List {
            ForEach(model.savedSessions.reversed()) { session in
                sessionRow(session: session)
            }
            .onDelete { offsets in
                model.deleteSession(at: offsets)
            }
        }
        .listStyle(.insetGrouped)
    }

    private func sessionRow(_ session: MeasurementSession) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Timestamp header
            Text(session.timestampString)
                .font(.caption)
                .foregroundStyle(.secondary)

            // Three axis values in a row
            HStack(spacing: 0) {
                ForEach(MeasureDimension.allCases) { dim in
                    VStack(alignment: .leading, spacing: 2) {
                        Label(dim.rawValue, systemImage: dim.icon)
                            .font(.caption2)
                            .foregroundStyle(.secondary)

                        if let m = session.axes[dim] {
                            Text(MeasurementFormatter.format(
                                meters: m.distanceMeters,
                                useImperial: model.useImperial))
                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        } else {
                            Text("—")
                                .font(.subheadline)
                                .foregroundStyle(.quaternary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            // Volume (if available)
            if let vol = session.volumeString {
                Divider()
                HStack {
                    Image(systemName: "cube")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Volume: \(vol)")
                        .font(.system(.subheadline, design: .rounded, weight: .medium))
                        .foregroundStyle(.yellow)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "cube.transparent")
                .font(.system(size: 48))
                .foregroundStyle(.quaternary)

            Text("No Saved Sessions")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text("Complete all three axes and tap Save to record a 4D measurement")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }
}
