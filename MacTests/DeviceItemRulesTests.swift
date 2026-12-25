import XCTest

final class DeviceItemRulesTests: XCTestCase {
    func testTheDeviceSaysItsKind() {
        for (word, kind) in [("Mac", DeviceKind.mac), ("iPad", .ipad), ("iPhone", .iphone), ("Android tablet", .android),
                             ("Android phone", .android), ("Windows", .pc), ("Linux", .pc)] {
            XCTAssertEqual(DeviceKind(hello: word, udid: nil, name: "x"), kind, word)
        }
        XCTAssertEqual(DeviceKind(hello: "Mac", udid: nil, name: "my iPad"), .mac, "what it says beats its name")
    }

    func testBeforeItSpeaksTheCableOrTheNameTells() {
        XCTAssertEqual(DeviceKind(hello: nil, udid: "aoa:123", name: "Android device"), .android)
        XCTAssertEqual(DeviceKind(hello: nil, udid: "0000", name: "Kim's iPhone"), .iphone)
        XCTAssertEqual(DeviceKind(hello: nil, udid: "0000", name: "Studio"), .ipad)
        XCTAssertEqual(DeviceKind(hello: nil, udid: nil, name: "Studio iPad"), .ipad)
        XCTAssertEqual(DeviceKind(hello: nil, udid: nil, name: "Studio"), .mac)
    }

    func testAnIDSurvivesAChangeOfCable() {
        var ids = DeviceIDs()
        XCTAssertEqual(ids.id(for: ["wifi:Studio"]), "wifi:Studio")
        // The hello brings the install id, then the cable brings a new entry.
        XCTAssertEqual(ids.id(for: ["wifi:Studio", "install"]), "wifi:Studio")
        XCTAssertEqual(ids.id(for: ["usb:1", "install"]), "wifi:Studio")
        XCTAssertEqual(ids.id(for: ["usb:1"]), "wifi:Studio")
        XCTAssertEqual(ids.id(for: ["usb:2"]), "usb:2")
    }

    func testThePressedDeviceConnectsOnceAfterReopening() {
        var pressed = PressedDevice(names: ["wifi:Studio", "install"])
        XCTAssertFalse(pressed.takes(["usb:2"], hasSession: false), "another device")
        XCTAssertTrue(pressed.takes(["usb:1", "install"], hasSession: false), "a cable came in between")
        XCTAssertFalse(pressed.takes(["usb:1", "install"], hasSession: false), "only once")
    }

    func testThePressedDeviceLeavesARunningSessionAlone() {
        var pressed = PressedDevice(names: ["install"])
        XCTAssertFalse(pressed.takes(["install"], hasSession: true))
        XCTAssertFalse(pressed.takes(["install"], hasSession: false), "it had its turn")
    }

    func testTheOldestComesFirst() {
        var ids = DeviceIDs()
        for name in ["b", "a", "c"] { _ = ids.id(for: [name]) }
        XCTAssertEqual(["a", "c", "b"].sorted { ids.isOlder($0, than: $1) }, ["b", "a", "c"])
    }

    func testWhatAModeChangeEnds() {
        let ends = TransmitterState.allCases.filter(\.holdsASession)
        XCTAssertEqual(ends, [.starting, .extending, .mirroring, .asleep, .sharing, .lost, .silent, .recovering, .checkDevice])
    }

    func testAnswers() {
        XCTAssertEqual(PermissionAnswer(foundReceiver: true, networkDenied: false), .allowed)
        XCTAssertEqual(PermissionAnswer(foundReceiver: false, networkDenied: true), .missing)
        XCTAssertEqual(PermissionAnswer(foundReceiver: false, networkDenied: false), .unknown)
    }

    func testTheLinkOfTheReceiver() {
        XCTAssertEqual(ReceiverFacts().link, .cable, "the switch can be set before")
        XCTAssertEqual(ReceiverFacts(connected: true).link, .wifi)
        XCTAssertEqual(ReceiverFacts(connected: true, onCable: true).link, .cable)
    }

    func testTheSentenceForAnOldVersion() {
        let mine = ReceiverFacts(outdated: .thisMac), other = ReceiverFacts(outdated: .otherMac)
        XCTAssertEqual(ReceiverState(mine).say("the other mac", otherIsOld: false),
                       "the two macs run versions that do not match. check for updates.")
        XCTAssertEqual(ReceiverState(other).say("the other mac", otherIsOld: true), "update OpenDisplay on the other mac.")
    }
}
