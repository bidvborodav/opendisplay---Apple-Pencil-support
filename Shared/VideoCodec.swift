import Foundation

/// The wire video codec, and the only place that knows either codec's NALU
/// bit layout.
///
/// Why HEVC exists on this wire: Apple's *hardware* H.264 encoder tops out at
/// 4096 samples wide. Above that `VTCompressionSessionCreate` and
/// `VTCompressionSessionPrepareToEncodeFrames` both still succeed, and then
/// every frame is rejected with -12915 (`kVTVideoEncoderNotAvailableNowErr`) —
/// the session looks healthy while the receiver gets nothing. Measured:
/// 3360x1890 encodes, 4480x2520 does not. HEVC's hardware ceiling is
/// 8192x4320, so a 5K panel fits.
enum VideoCodec: String {
    case h264
    case hevc

    /// Widest capture the hardware H.264 encoder accepts.
    static let h264MaxWidth = 4096

    /// What one NALU carries. `vps` is HEVC-only.
    enum NALUKind {
        case vps, sps, pps, sei, slice
    }

    /// Classify a NALU from its first header byte. The codecs put the type in
    /// different bits: H.264 in the low 5, HEVC in bits 1-6.
    func kind(ofNALUHeader byte: UInt8) -> NALUKind {
        switch self {
        case .h264:
            switch byte & 0x1F {
            case 7: return .sps
            case 8: return .pps
            case 6: return .sei
            default: return .slice
            }
        case .hevc:
            switch (byte >> 1) & 0x3F {
            case 32: return .vps
            case 33: return .sps
            case 34: return .pps
            case 39, 40: return .sei
            default: return .slice
            }
        }
    }

    /// Identify the stream's codec from its bytes rather than the handshake.
    ///
    /// Detection must work in both directions: a rotation rebuild or a
    /// stream-death fallback can flip the sender's codec mid-session
    /// (`startCapture` re-evaluates it every time), on a connection that
    /// stays live, so the receiver never gets a fresh `resetStreamState()`
    /// to re-arm detection — it must recover on its own from the bitstream.
    ///
    /// A VPS NALU's first byte is 0x40, which in H.264 bit layout is type 0 —
    /// "unspecified", which no encoder emits. So its presence is an
    /// unambiguous HEVC marker. Conversely, an H.264 SPS/PPS first byte is
    /// 0x67/0x68, which in HEVC bit layout is type 51/52 — reserved
    /// (`RSV_IRAP_VCL`-adjacent range), never emitted by any encoder — so
    /// their presence is an unambiguous H.264 marker. Detecting from the
    /// bitstream (rather than trusting the negotiated value) is what lets a
    /// rotation rebuild change codec mid-session without a control message,
    /// and matches how `pr-198`'s receiver behaves.
    ///
    /// Sticky: non-keyframes carry no parameter sets, so a frame with no VPS
    /// and no H.264 SPS/PPS keeps whatever the last keyframe established.
    static func detect(inNALUs nalus: [Data], current: VideoCodec) -> VideoCodec {
        if nalus.contains(where: { $0.first == 0x40 }) { return .hevc }
        if nalus.contains(where: { $0.first == 0x67 || $0.first == 0x68 }) { return .h264 }
        return current
    }
}
