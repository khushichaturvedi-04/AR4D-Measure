//
//  MeasurementExporter.swift
//  AR4D Measure
//
//  Composites the AR snapshot with a dimension annotation overlay and saves
//  to the Photos library. Uses UIKit drawing APIs (Core Graphics) for rendering.
//
//  The exported image contains:
//    - Full AR scene screenshot (from ARSCNView.snapshot())
//    - Top banner: app name + timestamp
//    - Bottom panel: all axis measurements + volume (if complete)
//    - Branded footer
//

import UIKit
import Photos

enum MeasurementExporter {

    // MARK: - Public Entry Point

    /// Composites measurements onto the AR snapshot and saves to Photos.
    /// Calls completion on the main thread.
    static func export(
        snapshot: UIImage,
        session: MeasurementSession,
        useImperial: Bool,
        completion: @escaping (Result<UIImage, Error>) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            let composited = composite(snapshot: snapshot, session: session, useImperial: useImperial)

            DispatchQueue.main.async {
                saveToPhotos(image: composited) { result in
                    switch result {
                    case .success:
                        completion(.success(composited))
                    case .failure(let err):
                        completion(.failure(err))
                    }
                }
            }
        }
    }

    // MARK: - Compositing

    private static func composite(
        snapshot: UIImage,
        session: MeasurementSession,
        useImperial: Bool
    ) -> UIImage {
        let size   = snapshot.size
        let scale  = snapshot.scale
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale

        let renderer = UIGraphicsImageRenderer(size: size, format: format)

        return renderer.image { ctx in
            let cgCtx = ctx.cgContext

            // 1. Draw the AR snapshot as background
            snapshot.draw(in: CGRect(origin: .zero, size: size))

            // 2. Top banner — semi-transparent dark strip
            let bannerH: CGFloat = 72
            let bannerRect = CGRect(x: 0, y: 0, width: size.width, height: bannerH)
            cgCtx.setFillColor(UIColor.black.withAlphaComponent(0.65).cgColor)
            cgCtx.fill(bannerRect)

            drawTopBanner(in: ctx, rect: bannerRect, session: session, scale: scale)

            // 3. Bottom panel — measurement summary
            let panelH: CGFloat = session.isComplete ? 160 : 120
            let panelY = size.height - panelH
            let panelRect = CGRect(x: 0, y: panelY, width: size.width, height: panelH)
            cgCtx.setFillColor(UIColor.black.withAlphaComponent(0.72).cgColor)
            cgCtx.fill(panelRect)

            drawMeasurementPanel(in: ctx, rect: panelRect, session: session, useImperial: useImperial, scale: scale)
        }
    }

    // MARK: - Top Banner

    private static func drawTopBanner(
        in ctx: UIGraphicsImageRendererContext,
        rect: CGRect,
        session: MeasurementSession,
        scale: CGFloat
    ) {
        // App name
        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 18, weight: .semibold),
            .foregroundColor: UIColor.white
        ]
        let title = NSAttributedString(string: "AR4D Measure", attributes: titleAttr)
        title.draw(at: CGPoint(x: 20, y: 14))

        // Timestamp
        let tsAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 13, weight: .regular),
            .foregroundColor: UIColor.white.withAlphaComponent(0.7)
        ]
        let ts = NSAttributedString(string: session.timestampString, attributes: tsAttr)
        ts.draw(at: CGPoint(x: 20, y: 38))

        // Right side: axis count badge
        let badgeText = "\(session.axes.count)/3 axes"
        let badgeAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: UIColor.black
        ]
        let badgeStr  = NSAttributedString(string: badgeText, attributes: badgeAttr)
        let badgeSize = badgeStr.size()
        let badgePad: CGFloat = 8
        let badgeRect = CGRect(
            x: rect.width - badgeSize.width - badgePad*2 - 16,
            y: (rect.height - badgeSize.height - badgePad) / 2,
            width: badgeSize.width + badgePad*2,
            height: badgeSize.height + badgePad
        )
        let badgePath = UIBezierPath(roundedRect: badgeRect, cornerRadius: badgeRect.height/2)
        UIColor.systemYellow.setFill()
        badgePath.fill()
        badgeStr.draw(at: CGPoint(x: badgeRect.minX + badgePad, y: badgeRect.minY + badgePad/2))
    }

    // MARK: - Measurement Panel

    private static func drawMeasurementPanel(
        in ctx: UIGraphicsImageRendererContext,
        rect: CGRect,
        session: MeasurementSession,
        useImperial: Bool,
        scale: CGFloat
    ) {
        var yOffset = rect.minY + 16
        let xLeft: CGFloat = 20
        let colW = (rect.width - 40) / 3

        // Axis row
        let labelAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .regular),
            .foregroundColor: UIColor.white.withAlphaComponent(0.6)
        ]
        let valueAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 22, weight: .semibold),
            .foregroundColor: UIColor.white
        ]
        let missingAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 22, weight: .regular),
            .foregroundColor: UIColor.white.withAlphaComponent(0.35)
        ]

        for (i, dim) in MeasureDimension.allCases.enumerated() {
            let x = xLeft + CGFloat(i) * colW

            // Dimension label
            let lbl = NSAttributedString(string: dim.rawValue.uppercased(), attributes: labelAttr)
            lbl.draw(at: CGPoint(x: x, y: yOffset))

            // Value or placeholder
            if let m = session.axes[dim] {
                let val = MeasurementFormatter.format(meters: m.distanceMeters, useImperial: useImperial)
                let valStr = NSAttributedString(string: val, attributes: valueAttr)
                valStr.draw(at: CGPoint(x: x, y: yOffset + 16))
            } else {
                let placeholder = NSAttributedString(string: "—", attributes: missingAttr)
                placeholder.draw(at: CGPoint(x: x, y: yOffset + 16))
            }
        }

        yOffset += 52

        // Divider
        let cgCtx = ctx.cgContext
        cgCtx.setStrokeColor(UIColor.white.withAlphaComponent(0.2).cgColor)
        cgCtx.setLineWidth(0.5)
        cgCtx.move(to: CGPoint(x: xLeft, y: yOffset))
        cgCtx.addLine(to: CGPoint(x: rect.width - xLeft, y: yOffset))
        cgCtx.strokePath()

        yOffset += 12

        // Volume row (if complete)
        if let volStr = session.volumeString {
            let volLabelAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .regular),
                .foregroundColor: UIColor.systemYellow.withAlphaComponent(0.8)
            ]
            let volValueAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 20, weight: .semibold),
                .foregroundColor: UIColor.systemYellow
            ]
            NSAttributedString(string: "VOLUME", attributes: volLabelAttr).draw(at: CGPoint(x: xLeft, y: yOffset))
            NSAttributedString(string: volStr, attributes: volValueAttr).draw(at: CGPoint(x: xLeft, y: yOffset + 16))
        }

        // Watermark bottom-right
        let wmAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .regular),
            .foregroundColor: UIColor.white.withAlphaComponent(0.3)
        ]
        let wm = NSAttributedString(string: "AR4D · github.com/YOUR_USERNAME/AR4D", attributes: wmAttr)
        let wmSize = wm.size()
        wm.draw(at: CGPoint(x: rect.width - wmSize.width - 16, y: rect.maxY - wmSize.height - 10))
    }

    // MARK: - Save to Photos

    private static func saveToPhotos(image: UIImage, completion: @escaping (Result<Void, Error>) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                completion(.failure(ExportError.photoLibraryDenied))
                return
            }
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }) { success, error in
                if let error = error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
        }
    }

    // MARK: - Errors

    enum ExportError: LocalizedError {
        case photoLibraryDenied

        var errorDescription: String? {
            switch self {
            case .photoLibraryDenied:
                return "Photo library access is required to save measurements. Please enable it in Settings."
            }
        }
    }
}
