//
//  MeasurementModel.swift
//  AR4D Measure
//
//  Observable state model. Now supports:
//    - 4D measurement mode (width + height + depth + timestamp)
//    - Custom color themes for lines, dots, and labels
//    - Volume computation from a bounding box
//    - Export state management
//

import Foundation
import SceneKit
import SwiftUI

// MARK: - Color Theme

struct MeasureColorTheme: Equatable {
    var dotColor:   UIColor
    var lineColor:  UIColor
    var labelColor: UIColor

    static let yellow = MeasureColorTheme(
        dotColor:   .systemYellow,
        lineColor:  .systemYellow,
        labelColor: .white
    )
    static let cyan = MeasureColorTheme(
        dotColor:   .systemCyan,
        lineColor:  .systemCyan,
        labelColor: .white
    )
    static let mint = MeasureColorTheme(
        dotColor:   .systemMint,
        lineColor:  .systemMint,
        labelColor: .white
    )
    static let orange = MeasureColorTheme(
        dotColor:   .systemOrange,
        lineColor:  .systemOrange,
        labelColor: .white
    )
    static let pink = MeasureColorTheme(
        dotColor:   .systemPink,
        lineColor:  .systemPink,
        labelColor: .white
    )

    static let allPresets: [(name: String, theme: MeasureColorTheme)] = [
        ("Yellow",  .yellow),
        ("Cyan",    .cyan),
        ("Mint",    .mint),
        ("Orange",  .orange),
        ("Pink",    .pink),
    ]
}

// MARK: - 4D Measurement Mode

/// The four dimensions we support.
/// "4D" here means: Width (X), Height (Y), Depth (Z), and Time (timestamp).
/// In practice the user places anchors to measure all three spatial axes,
/// and each measurement is time-stamped — giving a complete 4D record.
enum MeasureDimension: String, CaseIterable, Identifiable {
    case width  = "Width"
    case height = "Height"
    case depth  = "Depth"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .width:  return "arrow.left.and.right"
        case .height: return "arrow.up.and.down"
        case .depth:  return "arrow.forward.and.backward"
        }
    }

    var hint: String {
        switch self {
        case .width:  return "Tap left edge, then right edge"
        case .height: return "Tap bottom edge, then top edge"
        case .depth:  return "Tap near edge, then far edge"
        }
    }
}

// MARK: - Single Measurement Entry (one axis)

struct AxisMeasurement: Identifiable {
    let id        = UUID()
    let dimension : MeasureDimension
    let start     : SCNVector3
    let end       : SCNVector3
    let timestamp : Date

    init(dimension: MeasureDimension, start: SCNVector3, end: SCNVector3) {
        self.dimension = dimension
        self.start     = start
        self.end       = end
        self.timestamp = Date()
    }

    var distanceMeters: Float {
        let d = end - start
        return sqrt(d.x*d.x + d.y*d.y + d.z*d.z)
    }

    var displayString: String {
        MeasurementFormatter.format(meters: distanceMeters)
    }
}

// MARK: - 4D Session (groups three axis measurements + volume)

struct MeasurementSession: Identifiable {
    let id        = UUID()
    let timestamp : Date
    var axes      : [MeasureDimension: AxisMeasurement] = [:]

    init() { self.timestamp = Date() }

    var width:  Float? { axes[.width]?.distanceMeters  }
    var height: Float? { axes[.height]?.distanceMeters }
    var depth:  Float? { axes[.depth]?.distanceMeters  }

    /// Volume in cubic metres — only available once all three axes are measured
    var volume: Float? {
        guard let w = width, let h = height, let d = depth else { return nil }
        return w * h * d
    }

    var isComplete: Bool { axes.count == 3 }

    var summaryString: String {
        let parts = MeasureDimension.allCases.compactMap { dim -> String? in
            guard let m = axes[dim] else { return nil }
            return "\(dim.rawValue.prefix(1)): \(m.displayString)"
        }
        return parts.joined(separator: "  ·  ")
    }

    var volumeString: String? {
        guard let v = volume else { return nil }
        if v < 0.001 {
            return String(format: "%.0f cm³", v * 1_000_000)
        } else {
            return String(format: "%.4f m³", v)
        }
    }

    /// Formatted timestamp for export overlay
    var timestampString: String {
        let f = DateFormatter()
        f.dateStyle  = .medium
        f.timeStyle  = .short
        return f.string(from: timestamp)
    }
}

// MARK: - Measurement Formatter (shared)

enum MeasurementFormatter {
    static func format(meters: Float, useImperial: Bool = false) -> String {
        if useImperial {
            let inches = meters * 39.3701
            if inches < 12 {
                return String(format: "%.1f in", inches)
            } else {
                let feet = floor(inches / 12)
                let rem  = inches.truncatingRemainder(dividingBy: 12)
                return String(format: "%.0f' %.1f\"", feet, rem)
            }
        } else {
            let cm = meters * 100
            return cm < 100
                ? String(format: "%.1f cm", cm)
                : String(format: "%.2f m", meters)
        }
    }
}

// MARK: - App State

enum MeasureState {
    case idle           // Waiting for first tap on current axis
    case placingEnd     // First point placed, waiting for second tap
}

// MARK: - Main Model

class MeasurementModel: ObservableObject {

    // MARK: Session state
    @Published var currentSession : MeasurementSession  = MeasurementSession()
    @Published var savedSessions  : [MeasurementSession] = []

    // MARK: Dimension flow
    /// Which axis the user is currently measuring
    @Published var activeDimension: MeasureDimension = .width

    /// Whether we're waiting for point 1 or point 2
    @Published var state: MeasureState = .idle

    // MARK: Live feedback
    @Published var liveDistance   : Float?  = nil
    @Published var trackingReady  : Bool    = false
    @Published var trackingStatus : String  = "Move your phone slowly to initialize"

    // MARK: UI toggles
    @Published var useImperial    : Bool    = false
    @Published var showHistory    : Bool    = false
    @Published var showColorPicker: Bool    = false

    // MARK: Appearance
    @Published var colorTheme     : MeasureColorTheme = .yellow

    // MARK: Export
    /// Set to a UIImage when the export is ready — triggers the share sheet
    @Published var exportImage    : UIImage? = nil
    @Published var showExportSheet: Bool     = false

    // MARK: - Computed

    var isPlacingFirstPoint: Bool { state == .idle }

    var statusLabel: String {
        if !trackingReady { return trackingStatus }
        let dimName = activeDimension.rawValue
        switch state {
        case .idle:       return "Measure \(dimName): \(activeDimension.hint)"
        case .placingEnd: return "Tap end point for \(dimName)"
        }
    }

    var formattedLiveDistance: String? {
        guard let d = liveDistance else { return nil }
        return MeasurementFormatter.format(meters: d, useImperial: useImperial)
    }

    /// Progress label e.g. "2 / 3 axes"
    var progressLabel: String {
        "\(currentSession.axes.count) / 3 axes"
    }

    // MARK: - Actions

    /// Called by coordinator after a full axis is measured
    func recordAxis(dimension: MeasureDimension, start: SCNVector3, end: SCNVector3) {
        let entry = AxisMeasurement(dimension: dimension, start: start, end: end)
        currentSession.axes[dimension] = entry
        liveDistance = nil
        state        = .idle

        // Advance to next unmeasured dimension automatically
        if !currentSession.isComplete {
            let remaining = MeasureDimension.allCases.filter {
                currentSession.axes[$0] == nil
            }
            activeDimension = remaining.first ?? .width
        }
    }

    /// Save the current session and begin a new one
    func finalizeSession() {
        guard currentSession.isComplete else { return }
        savedSessions.append(currentSession)
        currentSession  = MeasurementSession()
        activeDimension = .width
        state           = .idle
        liveDistance    = nil
    }

    func clearCurrent() {
        currentSession  = MeasurementSession()
        activeDimension = .width
        state           = .idle
        liveDistance    = nil
    }

    func deleteSession(at offsets: IndexSet) {
        savedSessions.remove(atOffsets: offsets)
    }
}
