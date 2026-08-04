import simd

extension float4x4 {
    init(translation t: SIMD3<Float>) {
        self = matrix_identity_float4x4
        columns.3 = SIMD4(t.x, t.y, t.z, 1)
    }

    init(scaling s: SIMD3<Float>) {
        self = float4x4(diagonal: SIMD4(s.x, s.y, s.z, 1))
    }

    init(rotationY angle: Float) {
        let c = cos(angle)
        let s = sin(angle)
        self = float4x4(
            SIMD4(c, 0, -s, 0),
            SIMD4(0, 1, 0, 0),
            SIMD4(s, 0, c, 0),
            SIMD4(0, 0, 0, 1)
        )
    }

    init(perspectiveFovY fovy: Float, aspect: Float, nearZ: Float, farZ: Float) {
        let y = 1 / tan(fovy * 0.5)
        let x = y / aspect
        let z = farZ / (nearZ - farZ)
        self = float4x4(
            SIMD4(x, 0, 0, 0),
            SIMD4(0, y, 0, 0),
            SIMD4(0, 0, z, -1),
            SIMD4(0, 0, z * nearZ, 0)
        )
    }

    static func lookAt(eye: SIMD3<Float>, target: SIMD3<Float>, up: SIMD3<Float>) -> float4x4 {
        let z = simd_normalize(eye - target)
        let x = simd_normalize(simd_cross(up, z))
        let y = simd_cross(z, x)
        let t = SIMD3(-simd_dot(x, eye), -simd_dot(y, eye), -simd_dot(z, eye))
        return float4x4(
            SIMD4(x.x, y.x, z.x, 0),
            SIMD4(x.y, y.y, z.y, 0),
            SIMD4(x.z, y.z, z.z, 0),
            SIMD4(t.x, t.y, t.z, 1)
        )
    }
}

public enum TouchRaycaster {
    public static func makeRay(
        normalizedPoint: SIMD2<Float>,
        viewSize: SIMD2<Float>,
        eye: SIMD3<Float>,
        target: SIMD3<Float>,
        fovy: Float = .pi / 3.5
    ) -> TouchRay {
        let aspect = max(viewSize.x / max(viewSize.y, 1), 0.1)
        let projection = float4x4(perspectiveFovY: fovy, aspect: aspect, nearZ: 0.1, farZ: 100)
        let view = float4x4.lookAt(eye: eye, target: target, up: SIMD3(0, 1, 0))
        let inv = (projection * view).inverse

        let ndc = SIMD4(
            normalizedPoint.x * 2 - 1,
            1 - normalizedPoint.y * 2,
            1,
            1
        )
        var world = inv * ndc
        world /= world.w
        let direction = SIMD3(world.x, world.y, world.z) - eye
        return TouchRay(origin: eye, direction: direction)
    }

    public static func closestHit(ray: TouchRay, objects: [RenderObject], radiusScale: Float = 1) -> RenderObject? {
        var best: (RenderObject, Float)?
        for object in objects {
            guard let t = object.intersects(ray: ray, radiusScale: radiusScale) else { continue }
            if best == nil || t < best!.1 {
                best = (object, t)
            }
        }
        return best?.0
    }
}
