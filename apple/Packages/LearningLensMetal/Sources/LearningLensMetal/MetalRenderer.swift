import Metal
import MetalKit
import QuartzCore
import simd

struct Vertex {
    var position: SIMD3<Float>
    var normal: SIMD3<Float>
}

struct Uniforms {
    var modelViewProjection: float4x4
    var normalMatrix: float3x3
    var color: SIMD4<Float>
}

@MainActor
public final class MetalRenderer: NSObject, MTKViewDelegate {
    public private(set) var device: MTLDevice
    private var commandQueue: MTLCommandQueue
    private var pipelineState: MTLRenderPipelineState
    private var depthState: MTLDepthStencilState
    private var boxBuffer: MTLBuffer
    private var sphereBuffer: MTLBuffer
    private var capsuleBuffer: MTLBuffer
    private var boxCount: Int
    private var sphereCount: Int
    private var capsuleCount: Int
    private var uniformBuffer: MTLBuffer

    public weak var scene: (any MetalGameScene)?
    public var hitRadiusScale: Float = 1
    private var lastTime: CFTimeInterval = CACurrentMediaTime()
    private var drawnSize: SIMD2<Float> = SIMD2(1, 1)

    public init?(mtkView: MTKView) {
        guard
            let device = mtkView.device ?? MTLCreateSystemDefaultDevice(),
            let queue = device.makeCommandQueue()
        else { return nil }

        self.device = device
        self.commandQueue = queue
        mtkView.device = device
        mtkView.colorPixelFormat = .bgra8Unorm
        mtkView.depthStencilPixelFormat = .depth32Float
        mtkView.clearColor = MTLClearColor(red: 0.07, green: 0.09, blue: 0.14, alpha: 1)
        mtkView.isPaused = false
        mtkView.enableSetNeedsDisplay = false

        let library: MTLLibrary
        do {
            library = try device.makeLibrary(source: Self.shaderSource, options: nil)
        } catch {
            return nil
        }
        guard
            let vertex = library.makeFunction(name: "vertex_main"),
            let fragment = library.makeFunction(name: "fragment_main")
        else { return nil }

        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = mtkView.colorPixelFormat
        descriptor.depthAttachmentPixelFormat = mtkView.depthStencilPixelFormat

        let depth = MTLDepthStencilDescriptor()
        depth.depthCompareFunction = .less
        depth.isDepthWriteEnabled = true

        do {
            self.pipelineState = try device.makeRenderPipelineState(descriptor: descriptor)
            guard let depthState = device.makeDepthStencilState(descriptor: depth) else { return nil }
            self.depthState = depthState
        } catch {
            return nil
        }

        let box = MeshFactory.box()
        let sphere = MeshFactory.sphere(segments: 24)
        let capsule = MeshFactory.capsule(segments: 20)
        self.boxCount = box.count
        self.sphereCount = sphere.count
        self.capsuleCount = capsule.count
        guard
            let boxBuffer = device.makeBuffer(bytes: box, length: MemoryLayout<Vertex>.stride * box.count),
            let sphereBuffer = device.makeBuffer(bytes: sphere, length: MemoryLayout<Vertex>.stride * sphere.count),
            let capsuleBuffer = device.makeBuffer(bytes: capsule, length: MemoryLayout<Vertex>.stride * capsule.count),
            let uniformBuffer = device.makeBuffer(length: MemoryLayout<Uniforms>.stride * 64, options: .storageModeShared)
        else { return nil }
        self.boxBuffer = boxBuffer
        self.sphereBuffer = sphereBuffer
        self.capsuleBuffer = capsuleBuffer
        self.uniformBuffer = uniformBuffer
        super.init()
        mtkView.delegate = self
    }

    public func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        drawnSize = SIMD2(Float(size.width), Float(size.height))
    }

    public func draw(in view: MTKView) {
        let now = CACurrentMediaTime()
        let dt = Float(min(now - lastTime, 1.0 / 15.0))
        lastTime = now
        scene?.update(deltaTime: dt)

        guard
            let scene,
            let drawable = view.currentDrawable,
            let descriptor = view.currentRenderPassDescriptor,
            let commandBuffer = commandQueue.makeCommandBuffer(),
            let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor)
        else { return }

        let aspect = max(drawnSize.x / max(drawnSize.y, 1), 0.1)
        let projection = float4x4(perspectiveFovY: .pi / 3.5, aspect: aspect, nearZ: 0.1, farZ: 100)
        let viewMatrix = float4x4.lookAt(eye: scene.cameraEye, target: scene.cameraTarget, up: SIMD3(0, 1, 0))

        encoder.setRenderPipelineState(pipelineState)
        encoder.setDepthStencilState(depthState)

        let objects = scene.objects
        let ptr = uniformBuffer.contents().bindMemory(to: Uniforms.self, capacity: max(objects.count, 1))
        for (index, object) in objects.enumerated() where index < 64 {
            let model = object.modelMatrix
            let mvp = projection * viewMatrix * model
            let upper = float3x3(
                SIMD3(model.columns.0.x, model.columns.0.y, model.columns.0.z),
                SIMD3(model.columns.1.x, model.columns.1.y, model.columns.1.z),
                SIMD3(model.columns.2.x, model.columns.2.y, model.columns.2.z)
            )
            let boost: Float = object.highlighted ? 1.2 : 1
            let emissive: Float = object.highlighted ? 0.42 : 0
            ptr[index] = Uniforms(
                modelViewProjection: mvp,
                normalMatrix: upper.inverse.transpose,
                color: SIMD4(object.color.x * boost, object.color.y * boost, object.color.z * boost, emissive)
            )

            encoder.setVertexBuffer(uniformBuffer, offset: MemoryLayout<Uniforms>.stride * index, index: 1)
            encoder.setFragmentBuffer(uniformBuffer, offset: MemoryLayout<Uniforms>.stride * index, index: 1)

            let (meshBuffer, count): (MTLBuffer, Int) = switch object.mesh {
            case .box: (boxBuffer, boxCount)
            case .sphere: (sphereBuffer, sphereCount)
            case .capsule: (capsuleBuffer, capsuleCount)
            }
            encoder.setVertexBuffer(meshBuffer, offset: 0, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: count)
        }

        encoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }

    public func ray(for normalizedPoint: SIMD2<Float>) -> TouchRay {
        let eye = scene?.cameraEye ?? SIMD3(0, 3.2, 7.5)
        let target = scene?.cameraTarget ?? SIMD3(0, 0.4, 0)
        return TouchRaycaster.makeRay(
            normalizedPoint: normalizedPoint,
            viewSize: drawnSize,
            eye: eye,
            target: target
        )
    }

    private static let shaderSource = """
    #include <metal_stdlib>
    using namespace metal;

    struct VertexIn {
        float3 position [[attribute(0)]];
        float3 normal [[attribute(1)]];
    };

    struct VertexOut {
        float4 position [[position]];
        float3 normal;
        float3 color;
    };

    struct Uniforms {
        float4x4 modelViewProjection;
        float3x3 normalMatrix;
        float4 color;
    };

    struct VertexPacked {
        float3 position;
        float3 normal;
    };

    vertex VertexOut vertex_main(uint vid [[vertex_id]],
                                 const device VertexPacked *vertices [[buffer(0)]],
                                 constant Uniforms &uniforms [[buffer(1)]]) {
        VertexPacked vin = vertices[vid];
        VertexOut out;
        out.position = uniforms.modelViewProjection * float4(vin.position, 1.0);
        out.normal = normalize(uniforms.normalMatrix * vin.normal);
        out.color = uniforms.color.xyz;
        return out;
    }

    fragment float4 fragment_main(VertexOut in [[stage_in]],
                                  constant Uniforms &uniforms [[buffer(1)]]) {
        float3 lightDir = normalize(float3(0.35, 0.9, 0.25));
        float3 n = normalize(in.normal);
        float ndotl = saturate(dot(n, lightDir));
        float rim = pow(1.0 - saturate(dot(n, float3(0.0, 0.0, 1.0))), 2.0);
        float emissive = uniforms.color.w;
        float3 lit = in.color * (0.26 + 0.70 * ndotl)
            + in.color * emissive
            + in.color * rim * emissive * 0.35;
        return float4(lit, 1.0);
    }
    """
}

enum MeshFactory {
    static func box() -> [Vertex] {
        let positions: [(SIMD3<Float>, SIMD3<Float>)] = [
            // +Z
            (SIMD3(-0.5, -0.5, 0.5), SIMD3(0, 0, 1)), (SIMD3(0.5, -0.5, 0.5), SIMD3(0, 0, 1)),
            (SIMD3(0.5, 0.5, 0.5), SIMD3(0, 0, 1)), (SIMD3(-0.5, -0.5, 0.5), SIMD3(0, 0, 1)),
            (SIMD3(0.5, 0.5, 0.5), SIMD3(0, 0, 1)), (SIMD3(-0.5, 0.5, 0.5), SIMD3(0, 0, 1)),
            // -Z
            (SIMD3(0.5, -0.5, -0.5), SIMD3(0, 0, -1)), (SIMD3(-0.5, -0.5, -0.5), SIMD3(0, 0, -1)),
            (SIMD3(-0.5, 0.5, -0.5), SIMD3(0, 0, -1)), (SIMD3(0.5, -0.5, -0.5), SIMD3(0, 0, -1)),
            (SIMD3(-0.5, 0.5, -0.5), SIMD3(0, 0, -1)), (SIMD3(0.5, 0.5, -0.5), SIMD3(0, 0, -1)),
            // +Y
            (SIMD3(-0.5, 0.5, 0.5), SIMD3(0, 1, 0)), (SIMD3(0.5, 0.5, 0.5), SIMD3(0, 1, 0)),
            (SIMD3(0.5, 0.5, -0.5), SIMD3(0, 1, 0)), (SIMD3(-0.5, 0.5, 0.5), SIMD3(0, 1, 0)),
            (SIMD3(0.5, 0.5, -0.5), SIMD3(0, 1, 0)), (SIMD3(-0.5, 0.5, -0.5), SIMD3(0, 1, 0)),
            // -Y
            (SIMD3(-0.5, -0.5, -0.5), SIMD3(0, -1, 0)), (SIMD3(0.5, -0.5, -0.5), SIMD3(0, -1, 0)),
            (SIMD3(0.5, -0.5, 0.5), SIMD3(0, -1, 0)), (SIMD3(-0.5, -0.5, -0.5), SIMD3(0, -1, 0)),
            (SIMD3(0.5, -0.5, 0.5), SIMD3(0, -1, 0)), (SIMD3(-0.5, -0.5, 0.5), SIMD3(0, -1, 0)),
            // +X
            (SIMD3(0.5, -0.5, 0.5), SIMD3(1, 0, 0)), (SIMD3(0.5, -0.5, -0.5), SIMD3(1, 0, 0)),
            (SIMD3(0.5, 0.5, -0.5), SIMD3(1, 0, 0)), (SIMD3(0.5, -0.5, 0.5), SIMD3(1, 0, 0)),
            (SIMD3(0.5, 0.5, -0.5), SIMD3(1, 0, 0)), (SIMD3(0.5, 0.5, 0.5), SIMD3(1, 0, 0)),
            // -X
            (SIMD3(-0.5, -0.5, -0.5), SIMD3(-1, 0, 0)), (SIMD3(-0.5, -0.5, 0.5), SIMD3(-1, 0, 0)),
            (SIMD3(-0.5, 0.5, 0.5), SIMD3(-1, 0, 0)), (SIMD3(-0.5, -0.5, -0.5), SIMD3(-1, 0, 0)),
            (SIMD3(-0.5, 0.5, 0.5), SIMD3(-1, 0, 0)), (SIMD3(-0.5, 0.5, -0.5), SIMD3(-1, 0, 0))
        ]
        return positions.map { Vertex(position: $0.0, normal: $0.1) }
    }

    static func sphere(segments: Int) -> [Vertex] {
        var verts: [Vertex] = []
        for lat in 0..<segments {
            let a1 = Float.pi * Float(lat) / Float(segments)
            let a2 = Float.pi * Float(lat + 1) / Float(segments)
            for lon in 0..<segments {
                let b1 = 2 * Float.pi * Float(lon) / Float(segments)
                let b2 = 2 * Float.pi * Float(lon + 1) / Float(segments)
                let p1 = spherical(a1, b1)
                let p2 = spherical(a1, b2)
                let p3 = spherical(a2, b1)
                let p4 = spherical(a2, b2)
                verts.append(contentsOf: [
                    Vertex(position: p1, normal: p1), Vertex(position: p3, normal: p3), Vertex(position: p2, normal: p2),
                    Vertex(position: p2, normal: p2), Vertex(position: p3, normal: p3), Vertex(position: p4, normal: p4)
                ])
            }
        }
        return verts
    }

    static func capsule(segments: Int) -> [Vertex] {
        // Approximate capsule as elongated sphere.
        sphere(segments: segments).map { vertex in
            var p = vertex.position
            p.y *= 1.6
            var n = vertex.normal
            n.y *= 1.6
            return Vertex(position: p, normal: simd_normalize(n))
        }
    }

    private static func spherical(_ lat: Float, _ lon: Float) -> SIMD3<Float> {
        SIMD3(sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon)) * 0.5
    }
}
