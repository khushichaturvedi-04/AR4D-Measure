//
//  ARMeasureView.swift
//  AR4D Measure
//

import SwiftUI
import ARKit
import SceneKit

struct ARMeasureView: UIViewRepresentable {
    @ObservedObject var model: MeasurementModel
    var onCoordinator: (ARMeasureCoordinator) -> Void

    func makeCoordinator() -> ARMeasureCoordinator {
        let c   = ARMeasureCoordinator()
        c.model = model
        return c
    }

    func makeUIView(context: Context) -> ARSCNView {
        let sv         = ARSCNView(frame: .zero)
        sv.delegate    = context.coordinator
        sv.scene       = SCNScene()
        sv.autoenablesDefaultLighting = true
        sv.antialiasingMode = .multisampling4X
        sv.debugOptions    = [.showFeaturePoints]

        context.coordinator.sceneView = sv
        onCoordinator(context.coordinator)

        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        config.environmentTexturing = .automatic

        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = .mesh
        }

        sv.session.run(config, options: [.resetTracking, .removeExistingAnchors])

        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(ARMeasureCoordinator.onTap(_:))
        )
        sv.addGestureRecognizer(tap)

        UIImpactFeedbackGenerator(style: .medium).prepare()
        return sv
    }

    func updateUIView(_ uiView: ARSCNView, context: Context) {
        if model.trackingReady { uiView.debugOptions = [] }
    }

    static func dismantleUIView(_ uiView: ARSCNView, coordinator: ARMeasureCoordinator) {
        uiView.session.pause()
    }
}
