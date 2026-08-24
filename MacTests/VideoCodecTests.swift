import XCTest

// No `@testable import`: OpenSidecarMacTests is a hostless bundle and the
// sources under test compile straight into it (see project.yml), which is why
// LogPoliciesTests.swift imports nothing but XCTest either.
final class VideoCodecTests: XCTestCase {
    func testH264NALUKinds() {
        XCTAssertEqual(VideoCodec.h264.kind(ofNALUHeader: 0x67), .sps)    // type 7
        XCTAssertEqual(VideoCodec.h264.kind(ofNALUHeader: 0x68), .pps)    // type 8
        XCTAssertEqual(VideoCodec.h264.kind(ofNALUHeader: 0x06), .sei)    // type 6
        XCTAssertEqual(VideoCodec.h264.kind(ofNALUHeader: 0x65), .slice)  // type 5, IDR
        XCTAssertEqual(VideoCodec.h264.kind(ofNALUHeader: 0x41), .slice)  // type 1, non-IDR
    }

    func testHEVCNALUKinds() {
        // HEVC type = (byte >> 1) & 0x3F
        XCTAssertEqual(VideoCodec.hevc.kind(ofNALUHeader: 0x40), .vps)    // type 32
        XCTAssertEqual(VideoCodec.hevc.kind(ofNALUHeader: 0x42), .sps)    // type 33
        XCTAssertEqual(VideoCodec.hevc.kind(ofNALUHeader: 0x44), .pps)    // type 34
        XCTAssertEqual(VideoCodec.hevc.kind(ofNALUHeader: 0x4E), .sei)    // type 39
        XCTAssertEqual(VideoCodec.hevc.kind(ofNALUHeader: 0x50), .sei)    // type 40
        XCTAssertEqual(VideoCodec.hevc.kind(ofNALUHeader: 0x26), .slice)  // type 19, IDR_W_RADL
        XCTAssertEqual(VideoCodec.hevc.kind(ofNALUHeader: 0x02), .slice)  // type 1, TRAIL_R
    }

    func testDetectsHEVCFromAVPSNALU() {
        let vps = Data([0x40, 0x01, 0x0C])
        XCTAssertEqual(VideoCodec.detect(inNALUs: [vps], current: .h264), .hevc)
    }

    // Non-keyframes carry no parameter sets, so detection must be sticky.
    func testKeepsCurrentCodecWhenNoVPSPresent() {
        let slice = Data([0x02, 0x01])
        XCTAssertEqual(VideoCodec.detect(inNALUs: [slice], current: .hevc), .hevc)
        XCTAssertEqual(VideoCodec.detect(inNALUs: [slice], current: .h264), .h264)
    }

    func testEmptyNALUsDoNotCrashOrChangeCodec() {
        XCTAssertEqual(VideoCodec.detect(inNALUs: [Data()], current: .h264), .h264)
        XCTAssertEqual(VideoCodec.detect(inNALUs: [], current: .hevc), .hevc)
    }

    // A live-connection rebuild (rotation, or HEVC-session failure) can drop
    // the sender back to H.264 without a reconnect, so detection must recover
    // from .hevc, not just latch onto it.
    func testH264SPSSwitchesCurrentHEVCBackToH264() {
        let sps = Data([0x67, 0x42, 0x00])
        XCTAssertEqual(VideoCodec.detect(inNALUs: [sps], current: .hevc), .h264)
    }

    func testH264PPSSwitchesCurrentHEVCBackToH264() {
        let pps = Data([0x68, 0xCE])
        XCTAssertEqual(VideoCodec.detect(inNALUs: [pps], current: .hevc), .h264)
    }

    func testVPSStillSwitchesH264ToHEVC() {
        let vps = Data([0x40, 0x01, 0x0C])
        XCTAssertEqual(VideoCodec.detect(inNALUs: [vps], current: .h264), .hevc)
    }

    // Sticky case, both directions: a bare slice with no parameter sets must
    // never change the codec, whichever codec is currently latched.
    func testBareSliceStaysStickyForBothCodecsCurrent() {
        let h264Slice = Data([0x65, 0x88])       // H.264 IDR slice, type 5
        let hevcSlice = Data([0x26, 0x01])       // HEVC IDR_W_RADL slice, type 19
        XCTAssertEqual(VideoCodec.detect(inNALUs: [h264Slice], current: .h264), .h264)
        XCTAssertEqual(VideoCodec.detect(inNALUs: [h264Slice], current: .hevc), .hevc)
        XCTAssertEqual(VideoCodec.detect(inNALUs: [hevcSlice], current: .h264), .h264)
        XCTAssertEqual(VideoCodec.detect(inNALUs: [hevcSlice], current: .hevc), .hevc)
    }
}
