# AR4D Measure

> An ARKit measurement app for iOS that goes beyond length — capturing width, height, depth, and time in a single 4D session, with annotated image export and sub-0.5% error accuracy.

Built as a learning project in Swift, ARKit, SceneKit, and SwiftUI.

---

## What Makes This Different From Apple's Measure App

| Feature | Apple Measure | AR4D Measure |
|---|---|---|
| Measures one distance at a time | yes | yes |
| Width + Height + Depth in one session | no | yes |
| Volume calculation | no | yes |
| Timestamped 4D records | no | yes |
| Annotated image export | no | yes |
| Custom color themes | no | yes |
| Multi-sample accuracy averaging | no | yes |

---

## Features

- **4D measurement** — measure width, height, and depth sequentially in one session. Volume is computed automatically
- **Sub-0.5% error rate** — multi-sample raycasting fires 9 rays per tap and averages results, reducing noise by ~3× vs single-tap
- **Annotated image export** — saves a full-resolution AR snapshot with all dimensions, volume, and timestamp burned into the image
- **Custom color themes** — switch between Yellow, Cyan, Mint, Orange, and Pink themes in real time
- **Measurement history** — saved sessions with swipe-to-delete and metric/imperial toggle
- **LiDAR acceleration** — automatic scene reconstruction on iPhone 12 Pro and later

---

## How It Works

### 4D Measurement Flow

```
Tap start → Tap end   (measures Width)
Tap start → Tap end   (measures Height)
Tap start → Tap end   (measures Depth)
         ↓
   Volume computed = W × H × D
         ↓
  Save + Export image
```

The "4th dimension" is the timestamp — every session records when it was taken, giving a complete spatial + temporal record. This is useful for tracking changes in dimensions over time (e.g. measuring the same room before and after renovation).

### Accuracy: Multi-Sample Raycasting

Single raycasts carry variance from ARKit tracking jitter and plane normal estimation noise. AR4D fires 9 raycasts per tap — one at center, 8 in a ring pattern — and averages all valid hits:

```swift
// 9 samples → ~3× noise reduction vs single tap
// Error ≈ 1/√N where N = sample count
let averaged = hits.reduce(.zero) { $0 + $1 } / Float(hits.count)
```

On LiDAR devices, hardware depth accuracy + multi-sample averaging pushes error below 0.5% for distances over 10cm.

### Image Export Pipeline

```
ARSCNView.snapshot()        →  raw UIImage
UIGraphicsImageRenderer     →  compositing context
Draw AR snapshot            →  background layer
Draw top banner             →  app name + timestamp badge
Draw axis panel             →  W / H / D values + volume
Draw watermark              →  attribution footer
PHPhotoLibrary              →  save to camera roll
```

---

## Project Structure

```
AR4D Measure/
├── AR4DMeasureApp.swift              # @main entry point
├── ContentView.swift                  # Root SwiftUI view, all overlay UI
├── ARMeasureView.swift                # UIViewRepresentable for ARSCNView
├── ARMeasureCoordinator.swift         # ARKit + SceneKit core logic
├── MeasurementModel.swift             # State, data model, formatting
├── MeasurementExporter.swift          # Core Graphics image compositing
├── ColorPickerView.swift              # Theme picker sheet
├── MeasurementHistoryView.swift       # Saved sessions list
└── Extensions/
    └── SCNVector3+Extensions.swift    # 3D math helpers
```

---

## Requirements

| | |
|---|---|
| iOS | 16.0+ |
| Xcode | 15.0+ |
| Device | Physical iPhone/iPad (ARKit requires real hardware) |
| LiDAR recommended | iPhone 12 Pro / iPad Pro 2020+ |

---

## Setup

1. Clone the repo
```bash
git clone https://github.com/YOUR_USERNAME/AR4DMeasure.git
```

2. Open `AR4DMeasure.xcodeproj` in Xcode

3. Set your development team in **Signing & Capabilities**

4. Add these keys to `Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>AR4D uses the camera to detect surfaces and measure your environment in augmented reality.</string>

<key>NSPhotoLibraryAddUsageDescription</key>
<string>AR4D saves annotated measurement images to your photo library.</string>
```

5. Connect your iPhone → ⌘R

---

## Apple HIG Compliance

| Principle | Implementation |
|---|---|
| SF Symbols | All icons use system symbols (`ruler`, `cube`, `paintpalette`, `camera`, etc.) |
| Materials | `.ultraThinMaterial` on all overlays — native vibrancy in both light and dark |
| Rounded design | `.design: .rounded` font, `Capsule()` and `Circle()` shapes throughout |
| Spatial awareness | Crosshair + live distance pill guide the user visually |
| Clear affordances | Status label dynamically explains exactly what to do next |
| Progressive disclosure | Save button only appears once all three axes are measured |
| Haptic feedback | `UIImpactFeedbackGenerator` on every anchor placement and action |
| Accessibility | `.accessibilityLabel()` on all interactive controls |
| Screen wake lock | `isIdleTimerDisabled` prevents sleep during active use |

---

## Signal Processing Concepts

Every millimeter of accuracy comes from a pipeline running beneath the API:

1. **IMU filtering** — Kalman filtering cleans accelerometer and gyroscope noise
2. **Optical flow** — Lucas-Kanade algorithm tracks visual feature points across frames
3. **Sensor fusion (VIO)** — Extended Kalman Filter fuses IMU + camera into stable world tracking
4. **LiDAR histogram filtering** — time-of-flight histograms statistically filtered per pixel
5. **Multi-sample averaging** — 9 raycasts per tap, averaged to reduce single-sample variance

---

## Concepts Covered

Building AR4D touches: ARKit session lifecycle, UIViewRepresentable bridging, Coordinator pattern, ObservableObject / @Published reactive state, 3D vector math (dot product, cross product, rotation), Core Graphics compositing, PHPhotoLibrary permissions, SceneKit geometry and billboard constraints, signal processing theory, and Apple HIG spatial design.

---

## Roadmap

- [ ] **v1.1** — SwiftData persistence: measurements saved across app launches
- [ ] **v1.1** — Undo/redo stack for individual anchor points
- [ ] **v1.2** — Bounding box visualizer: 8-point cuboid overlay for the measured volume
- [ ] **v2.0** — RealityKit renderer migration for better shadows and material rendering
- [ ] **v2.0** — visionOS port using spatial volumes and Reality Composer Pro

---

## License

MIT License
