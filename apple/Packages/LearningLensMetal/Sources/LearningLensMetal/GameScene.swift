import Foundation
import simd

public struct GameEvent: Equatable, Sendable {
    public enum Kind: String, Sendable {
        case trialStarted
        case trialCompleted
        case sequencePresented
        case responseAppended
        case pathSampled
        case targetHit
        case targetMissed
        case sortDecision
        case beatHit
        case beatMissed
        case sceneFinished
    }

    public let kind: Kind
    public let timestamp: TimeInterval
    public let payload: [String: String]

    public init(kind: Kind, timestamp: TimeInterval = Date().timeIntervalSince1970, payload: [String: String] = [:]) {
        self.kind = kind
        self.timestamp = timestamp
        self.payload = payload
    }
}

public struct TouchRay: Equatable, Sendable {
    public var origin: SIMD3<Float>
    public var direction: SIMD3<Float>

    public init(origin: SIMD3<Float>, direction: SIMD3<Float>) {
        self.origin = origin
        self.direction = simd_normalize(direction)
    }

    public func point(at t: Float) -> SIMD3<Float> {
        origin + direction * t
    }
}

public struct RenderObject: Equatable, Sendable {
    public enum Mesh: String, Sendable {
        case box
        case sphere
        case capsule
    }

    public var id: String
    public var mesh: Mesh
    public var position: SIMD3<Float>
    public var scale: SIMD3<Float>
    public var color: SIMD3<Float>
    public var highlighted: Bool
    public var rotatableY: Float

    public init(
        id: String,
        mesh: Mesh,
        position: SIMD3<Float>,
        scale: SIMD3<Float> = SIMD3(1, 1, 1),
        color: SIMD3<Float>,
        highlighted: Bool = false,
        rotatableY: Float = 0
    ) {
        self.id = id
        self.mesh = mesh
        self.position = position
        self.scale = scale
        self.color = color
        self.highlighted = highlighted
        self.rotatableY = rotatableY
    }

    public var modelMatrix: float4x4 {
        float4x4(translation: position)
            * float4x4(rotationY: rotatableY)
            * float4x4(scaling: scale)
    }

    public func intersects(ray: TouchRay, radiusScale: Float = 1) -> Float? {
        let radius = max(scale.x, max(scale.y, scale.z)) * 0.55 * radiusScale
        let oc = ray.origin - position
        let a = simd_dot(ray.direction, ray.direction)
        let b = 2 * simd_dot(oc, ray.direction)
        let c = simd_dot(oc, oc) - radius * radius
        let disc = b * b - 4 * a * c
        guard disc >= 0 else { return nil }
        let t = (-b - sqrt(disc)) / (2 * a)
        return t > 0.05 ? t : nil
    }
}

@MainActor
public protocol MetalGameScene: AnyObject {
    var title: String { get }
    var instruction: String { get }
    var progress: Double { get }
    var isFinished: Bool { get }
    var objects: [RenderObject] { get }
    var cameraEye: SIMD3<Float> { get }
    var cameraTarget: SIMD3<Float> { get }

    func update(deltaTime: Float)
    func handleTouchBegan(ray: TouchRay)
    func handleTouchMoved(ray: TouchRay)
    func handleTouchEnded(ray: TouchRay)
    func drainEvents() -> [GameEvent]
}

@MainActor
public extension MetalGameScene {
    var cameraEye: SIMD3<Float> { SIMD3(0, 3.2, 7.5) }
    var cameraTarget: SIMD3<Float> { SIMD3(0, 0.4, 0) }

    func handleTouchMoved(ray: TouchRay) {}
    func handleTouchEnded(ray: TouchRay) {}
}
