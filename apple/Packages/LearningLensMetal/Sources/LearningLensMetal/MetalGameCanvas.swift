import LearningLensCore
import MetalKit
import SwiftUI

#if os(iOS)
import UIKit

public struct MetalGameCanvas: UIViewRepresentable {
    public var scene: any MetalGameScene
    public var hitRadiusScale: Float
    public var onFinished: () -> Void

    public init(scene: any MetalGameScene, hitRadiusScale: Float = 1, onFinished: @escaping () -> Void = {}) {
        self.scene = scene
        self.hitRadiusScale = hitRadiusScale
        self.onFinished = onFinished
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(onFinished: onFinished)
    }

    public func makeUIView(context: Context) -> MTKView {
        let view = TouchMTKView()
        view.isMultipleTouchEnabled = false
        guard let renderer = MetalRenderer(mtkView: view) else { return view }
        renderer.scene = scene
        renderer.hitRadiusScale = hitRadiusScale
        context.coordinator.renderer = renderer
        context.coordinator.scene = scene
        view.onTouch = { [weak coordinator = context.coordinator] point, phase in
            coordinator?.handle(point: point, phase: phase, in: view)
        }
        context.coordinator.startFinishWatch()
        return view
    }

    public func updateUIView(_ uiView: MTKView, context: Context) {
        let sceneChanged = context.coordinator.scene.map { ObjectIdentifier($0) }
            != ObjectIdentifier(scene)
        context.coordinator.renderer?.scene = scene
        context.coordinator.scene = scene
        context.coordinator.onFinished = onFinished
        context.coordinator.hitRadiusScale = hitRadiusScale
        context.coordinator.renderer?.hitRadiusScale = hitRadiusScale
        if sceneChanged {
            context.coordinator.resetFinishWatch()
        }
    }

    @MainActor
    public final class Coordinator {
        var renderer: MetalRenderer?
        var scene: (any MetalGameScene)?
        var onFinished: () -> Void
        var hitRadiusScale: Float = 1
        private var didFinish = false
        private var timer: Timer?

        init(onFinished: @escaping () -> Void) {
            self.onFinished = onFinished
        }

        func startFinishWatch() {
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    self?.checkFinished()
                }
            }
        }

        func resetFinishWatch() {
            didFinish = false
            startFinishWatch()
        }

        func handle(point: CGPoint, phase: TouchPhase, in view: MTKView) {
            guard let renderer else { return }
            let size = view.bounds.size
            guard size.width > 0, size.height > 0 else { return }
            let normalized = SIMD2(Float(point.x / size.width), Float(point.y / size.height))
            let ray = renderer.ray(for: normalized)
            switch phase {
            case .began: scene?.handleTouchBegan(ray: ray)
            case .moved: scene?.handleTouchMoved(ray: ray)
            case .ended: scene?.handleTouchEnded(ray: ray)
            }
            _ = scene?.drainEvents()
            checkFinished()
        }

        private func checkFinished() {
            guard !didFinish, scene?.isFinished == true else { return }
            didFinish = true
            timer?.invalidate()
            onFinished()
        }
    }
}

final class TouchMTKView: MTKView {
    var onTouch: ((CGPoint, TouchPhase) -> Void)?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let touch = touches.first { onTouch?(touch.location(in: self), .began) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let touch = touches.first { onTouch?(touch.location(in: self), .moved) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let touch = touches.first { onTouch?(touch.location(in: self), .ended) }
    }
}

enum TouchPhase {
    case began, moved, ended
}

#elseif os(macOS)
import AppKit

public struct MetalGameCanvas: NSViewRepresentable {
    public var scene: any MetalGameScene
    public var hitRadiusScale: Float
    public var onFinished: () -> Void

    public init(scene: any MetalGameScene, hitRadiusScale: Float = 1, onFinished: @escaping () -> Void = {}) {
        self.scene = scene
        self.hitRadiusScale = hitRadiusScale
        self.onFinished = onFinished
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(onFinished: onFinished)
    }

    public func makeNSView(context: Context) -> MTKView {
        let view = MacTouchMTKView()
        guard let renderer = MetalRenderer(mtkView: view) else { return view }
        renderer.scene = scene
        renderer.hitRadiusScale = hitRadiusScale
        context.coordinator.renderer = renderer
        context.coordinator.scene = scene
        view.onMouse = { [weak coordinator = context.coordinator] point, phase in
            coordinator?.handle(point: point, phase: phase, in: view)
        }
        context.coordinator.startFinishWatch()
        return view
    }

    public func updateNSView(_ nsView: MTKView, context: Context) {
        let sceneChanged = context.coordinator.scene.map { ObjectIdentifier($0) }
            != ObjectIdentifier(scene)
        context.coordinator.renderer?.scene = scene
        context.coordinator.scene = scene
        context.coordinator.onFinished = onFinished
        context.coordinator.hitRadiusScale = hitRadiusScale
        context.coordinator.renderer?.hitRadiusScale = hitRadiusScale
        if sceneChanged {
            context.coordinator.resetFinishWatch()
        }
    }

    @MainActor
    public final class Coordinator {
        var renderer: MetalRenderer?
        var scene: (any MetalGameScene)?
        var onFinished: () -> Void
        var hitRadiusScale: Float = 1
        private var didFinish = false
        private var timer: Timer?

        init(onFinished: @escaping () -> Void) {
            self.onFinished = onFinished
        }

        func startFinishWatch() {
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    self?.checkFinished()
                }
            }
        }

        func resetFinishWatch() {
            didFinish = false
            startFinishWatch()
        }

        func handle(point: CGPoint, phase: TouchPhase, in view: MTKView) {
            guard let renderer else { return }
            let size = view.bounds.size
            guard size.width > 0, size.height > 0 else { return }
            let normalized = SIMD2(Float(point.x / size.width), Float(1 - point.y / size.height))
            let ray = renderer.ray(for: normalized)
            switch phase {
            case .began: scene?.handleTouchBegan(ray: ray)
            case .moved: scene?.handleTouchMoved(ray: ray)
            case .ended: scene?.handleTouchEnded(ray: ray)
            }
            _ = scene?.drainEvents()
            checkFinished()
        }

        private func checkFinished() {
            guard !didFinish, scene?.isFinished == true else { return }
            didFinish = true
            timer?.invalidate()
            onFinished()
        }
    }
}

final class MacTouchMTKView: MTKView {
    var onMouse: ((CGPoint, TouchPhase) -> Void)?

    override func mouseDown(with event: NSEvent) {
        onMouse?(convert(event.locationInWindow, from: nil), .began)
    }

    override func mouseDragged(with event: NSEvent) {
        onMouse?(convert(event.locationInWindow, from: nil), .moved)
    }

    override func mouseUp(with event: NSEvent) {
        onMouse?(convert(event.locationInWindow, from: nil), .ended)
    }
}

enum TouchPhase {
    case began, moved, ended
}
#endif
