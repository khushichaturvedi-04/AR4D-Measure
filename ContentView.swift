//
//  ContentView.swift
//  AR4D Measure
//
//  Root view. Composes the AR layer with a complete 4D measurement UI:
//    - Axis progress bar (W / H / D)
//    - Live distance pill
//    - Save & Export buttons
//    - Color picker and history sheets
//

import SwiftUI
import ARKit

struct ContentView: View {
    @StateObject private var model = MeasurementModel()
    @State private var coordinator: ARMeasureCoordinator?
    @State private var showSaveConfirm = false

    var body: some View {
        ZStack {

            // AR View
            ARMeasureView(model: model) { coord in
                coordinator = coord
            }
            .ignoresSafeArea()

            // Tracking banner
            if !model.trackingReady {
                VStack {
                    trackingBanner
                    Spacer()
                }
                .padding(.top, 56)
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.easeInOut(duration: 0.3), value: model.trackingReady)
            }

            // Live distance pill
            if let dist = model.formattedLiveDistance {
                VStack {
                    liveDistancePill(text: dist)
                    Spacer()
                }
                .padding(.top, model.trackingReady ? 56 : 110)
                .animation(.spring(response: 0.3), value: model.liveDistance)
                .transition(.scale.combined(with: .opacity))
            }

            // Crosshair
            crosshair

            // Axis progress — top right
            VStack {
                HStack {
                    Spacer()
                    axisProgressBadge
                }
                .padding(.top, 56)
                .padding(.trailing, 20)
                Spacer()
            }

            // Bottom controls
            VStack {
                Spacer()
                bottomControls
            }
            .padding(.bottom, 44)
        }
        .sheet(isPresented: $model.showHistory) {
            MeasurementHistoryView(model: model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $model.showColorPicker) {
            ColorPickerView(model: model)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $model.showExportSheet) {
            if let img = model.exportImage {
                ShareSheetView(image: img)
            }
        }
        .alert("Save Session", isPresented: $showSaveConfirm) {
            Button("Save & Export") {
                coordinator?.exportCurrentSession()
                model.finalizeSession()
            }
            Button("Save Only") {
                model.finalizeSession()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let vol = model.currentSession.volumeString {
                Text("All three axes measured.\nVolume: \(vol)\n\nSave this 4D measurement?")
            } else {
                Text("Save this measurement session?")
            }
        }
    }

    // MARK: - Subviews

    private var trackingBanner: some View {
        HStack(spacing: 8) {
            ProgressView().tint(.white).scaleEffect(0.8)
            Text(model.trackingStatus)
                .font(.subheadline)
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: Capsule())
        .padding(.horizontal, 24)
    }

    private func liveDistancePill(text: String) -> some View {
        VStack(spacing: 2) {
            Text(model.activeDimension.rawValue.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
                .tracking(2)

            Text(text)
                .font(.system(size: 32, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private var crosshair: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(model.state == .placingEnd ? 0.7 : 0.3), lineWidth: 1)
                .frame(width: 40, height: 40)

            Image(systemName: "plus")
                .font(.system(size: 18, weight: .ultraLight))
                .foregroundStyle(.white)
        }
        .shadow(color: .black.opacity(0.3), radius: 2)
    }

    /// Shows three axis dots with checkmarks — gives user a clear 4D workflow progress
    private var axisProgressBadge: some View {
        VStack(alignment: .trailing, spacing: 6) {
            ForEach(MeasureDimension.allCases) { dim in
                let isDone   = model.currentSession.axes[dim] != nil
                let isActive = model.activeDimension == dim && !isDone

                HStack(spacing: 6) {
                    Text(dim.rawValue)
                        .font(.system(size: 12, weight: isActive ? .semibold : .regular, design: .rounded))
                        .foregroundStyle(isDone ? .white : isActive ? .white : .white.opacity(0.4))

                    ZStack {
                        Circle()
                            .fill(isDone
                                  ? Color(uiColor: model.colorTheme.lineColor)
                                  : isActive
                                    ? Color(uiColor: model.colorTheme.lineColor).opacity(0.4)
                                    : Color.white.opacity(0.15))
                            .frame(width: 20, height: 20)

                        if isDone {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.black)
                        } else if isActive {
                            Circle()
                                .fill(.white)
                                .frame(width: 6, height: 6)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private var bottomControls: some View {
        VStack(spacing: 12) {
            // Status label
            Text(model.statusLabel)
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
                .multilineTextAlignment(.center)

            HStack(spacing: 20) {

                // History
                controlButton(icon: "list.bullet", badge: model.savedSessions.count) {
                    model.showHistory = true
                }
                .accessibilityLabel("Measurement history")

                // Color picker
                controlButton(icon: "paintpalette") {
                    model.showColorPicker = true
                }
                .accessibilityLabel("Color theme")

                Spacer()

                // Save / Export (active once session complete)
                if model.currentSession.isComplete {
                    Button {
                        showSaveConfirm = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.down")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Save 4D")
                                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 13)
                        .background(Color(uiColor: model.colorTheme.lineColor), in: Capsule())
                    }
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityLabel("Save 4D measurement")
                }

                Spacer()

                // Clear
                controlButton(icon: "trash",
                              disabled: model.currentSession.axes.isEmpty && model.state == .idle) {
                    coordinator?.clearAll()
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                }
                .accessibilityLabel("Clear current measurement")

                // Export snapshot only (available any time)
                controlButton(icon: "camera") {
                    coordinator?.exportCurrentSession()
                }
                .accessibilityLabel("Export AR snapshot")
            }
            .padding(.horizontal, 24)
            .animation(.spring(response: 0.35), value: model.currentSession.isComplete)
        }
    }

    @ViewBuilder
    private func controlButton(
        icon: String,
        badge: Int = 0,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 52, height: 52)
                    .overlay {
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(disabled ? .white.opacity(0.25) : .white)
                    }

                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 18, height: 18)
                        .background(.yellow, in: Circle())
                        .offset(x: 4, y: -4)
                }
            }
        }
        .disabled(disabled)
    }
}

// MARK: - Share Sheet

struct ShareSheetView: UIViewControllerRepresentable {
    let image: UIImage

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [image], applicationActivities: nil)
    }

    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
