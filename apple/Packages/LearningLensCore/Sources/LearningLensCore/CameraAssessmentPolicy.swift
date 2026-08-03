public enum CameraFeatureState: String, Codable, Sendable {
    case disabled
    case enabled
}

public enum RawMediaHandling: String, Codable, Sendable {
    case forbidden
}

public enum CameraAssessmentPolicy {
    public static let isIncludedInValidatedMVP = false
    public static let defaultState: CameraFeatureState = .disabled
    public static let rawMediaHandling: RawMediaHandling = .forbidden
    public static let mayInferEmotion = false
    public static let mayDiagnose = false
    public static let mayUploadRawVideo = false
}
