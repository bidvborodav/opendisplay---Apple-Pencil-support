import CoreGraphics

/// What page 1.1 says about a receiver that is not a Mac. A Mac has none.
struct OtherDevice {
    let name: String
    let store: String
    let needs: String
    let address: String
    /// Nil when the person types the address.
    var code: Code?
    /// What the three touch drawings leave out. Empty for a device without touch controls.
    var hints: [String] = []

    struct Code { let box: CGFloat; let path: String }

    init?(_ kind: DeviceKind) {
        switch kind {
        case .mac: return nil
        case .ipad:
            (name, store, needs) = ("iPad", "App Store", "iPadOS 15 or later")
            (address, code) = (AppStore.webURL.absoluteString, .appStore)
            hints = ["Apple Pencil draws with pressure and tilt.", "there is no right-click.", "shake the iPad for its settings."]
        case .iphone:
            (name, store, needs) = ("iPhone", "App Store", "iOS 15 or later")
            (address, code) = (AppStore.webURL.absoluteString, .appStore)
            hints = ["there is no right-click.", "shake the iPhone for its settings."]
        case .android:
            (name, store, needs) = ("Android device", "Google Play", "Android 7 or later")
            (address, code) = ("https://play.google.com/store/apps/details?id=com.peetzweg.opendisplay", .googlePlay)
            hints = ["a pen draws with pressure and tilt.", "there is no right-click."]
        case .pc:
            (name, store, needs) = ("PC", "opendisplay.app/docs", "Windows 10 or later (beta), or Linux")
            address = "https://opendisplay.app/docs/"
        }
    }
}

/// The rows of public/app-store-qr.svg and public/android-play-qr.svg.
extension OtherDevice.Code {
    static let appStore = Self(box: 37, path: "M4 4.5h7m5 0h1m1 0h1m1 0h4m2 0h7M4 5.5h1m5 0h1m1 0h1m1 0h1m2 0h1m1 0h3m2 0h1m1 0h1m5 0h1M4 6.5h1m1 0h3m1 0h1m5 0h1m1 0h2m4 0h1m1 0h1m1 0h3m1 0h1M4 7.5h1m1 0h3m1 0h1m1 0h3m2 0h2m2 0h1m1 0h1m2 0h1m1 0h3m1 0h1M4 8.5h1m1 0h3m1 0h1m2 0h1m2 0h1m1 0h1m1 0h1m2 0h2m1 0h1m1 0h3m1 0h1M4 9.5h1m5 0h1m1 0h2m1 0h2m2 0h1m4 0h1m1 0h1m5 0h1M4 10.5h7m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h7M13 11.5h3m3 0h2m2 0h2M4 12.5h5m1 0h4m1 0h1m1 0h3m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1m1 0h1M4 13.5h5m5 0h1m1 0h2m2 0h1m2 0h4m1 0h1m3 0h1M6 14.5h1m3 0h3m1 0h3m1 0h2m1 0h2m1 0h1m1 0h2M6 15.5h1m1 0h1m2 0h2m2 0h1m4 0h1m2 0h1m1 0h2m1 0h2m1 0h1M8 16.5h3m2 0h2m1 0h3m2 0h2m4 0h1m1 0h2M4 17.5h1m3 0h1m2 0h1m1 0h1m2 0h1m3 0h9m3 0h1M4 18.5h4m1 0h2m2 0h2m1 0h1m2 0h3m3 0h1m2 0h3M4 19.5h1m1 0h4m1 0h2m1 0h2m2 0h3m2 0h2m3 0h1m2 0h1M4 20.5h2m1 0h6m1 0h1m1 0h4m1 0h1m1 0h1m3 0h1m1 0h2M4 21.5h1m6 0h8m1 0h1m1 0h2m2 0h3m1 0h1m1 0h1M4 22.5h1m1 0h6m2 0h3m2 0h1m2 0h1m1 0h2m2 0h1m1 0h1M4 23.5h1m2 0h3m2 0h1m2 0h2m1 0h2m4 0h2m2 0h1m2 0h1M4 24.5h1m1 0h3m1 0h3m1 0h4m1 0h3m2 0h5m1 0h3M12 25.5h1m1 0h4m2 0h1m3 0h1m3 0h5M4 26.5h7m1 0h1m1 0h1m1 0h5m1 0h3m1 0h1m1 0h3M4 27.5h1m5 0h1m2 0h2m1 0h1m1 0h1m1 0h1m1 0h3m3 0h1m2 0h1M4 28.5h1m1 0h3m1 0h1m1 0h1m4 0h2m2 0h1m2 0h5m1 0h1m1 0h1M4 29.5h1m1 0h3m1 0h1m1 0h2m2 0h2m2 0h1m6 0h1m1 0h4M4 30.5h1m1 0h3m1 0h1m1 0h1m3 0h1m2 0h2m1 0h3m1 0h6M4 31.5h1m5 0h1m1 0h2m4 0h1m1 0h1m1 0h1m1 0h2m1 0h3m1 0h1M4 32.5h7m1 0h1m1 0h1m1 0h3m2 0h3m1 0h1m2 0h1m1 0h1")
    static let googlePlay = Self(box: 47, path: "M5 5.5h7M14 5.5h4M20 5.5h2M26 5.5h1M28 5.5h1M30 5.5h1M35 5.5h7M5 6.5h1M11 6.5h1M17 6.5h2M22 6.5h2M25 6.5h1M29 6.5h5M35 6.5h1M41 6.5h1M5 7.5h1M7 7.5h3M11 7.5h1M13 7.5h1M19 7.5h3M26 7.5h2M29 7.5h1M31 7.5h1M33 7.5h1M35 7.5h1M37 7.5h3M41 7.5h1M5 8.5h1M7 8.5h3M11 8.5h1M13 8.5h2M17 8.5h1M21 8.5h3M25 8.5h1M27 8.5h1M30 8.5h3M35 8.5h1M37 8.5h3M41 8.5h1M5 9.5h1M7 9.5h3M11 9.5h1M13 9.5h1M17 9.5h1M22 9.5h4M27 9.5h2M30 9.5h1M33 9.5h1M35 9.5h1M37 9.5h3M41 9.5h1M5 10.5h1M11 10.5h1M13 10.5h1M16 10.5h1M18 10.5h5M26 10.5h2M30 10.5h4M35 10.5h1M41 10.5h1M5 11.5h7M13 11.5h1M15 11.5h1M17 11.5h1M19 11.5h1M21 11.5h1M23 11.5h1M25 11.5h1M27 11.5h1M29 11.5h1M31 11.5h1M33 11.5h1M35 11.5h7M13 12.5h2M16 12.5h8M26 12.5h1M28 12.5h1M33 12.5h1M5 13.5h1M7 13.5h5M14 13.5h1M16 13.5h1M19 13.5h1M21 13.5h1M27 13.5h2M30 13.5h2M35 13.5h5M7 14.5h4M18 14.5h1M20 14.5h1M22 14.5h2M25 14.5h2M28 14.5h1M33 14.5h1M36 14.5h1M40 14.5h1M6 15.5h1M10 15.5h4M18 15.5h1M20 15.5h3M24 15.5h1M26 15.5h2M30 15.5h4M35 15.5h1M38 15.5h1M40 15.5h2M6 16.5h2M9 16.5h2M14 16.5h3M18 16.5h3M24 16.5h3M28 16.5h2M31 16.5h3M35 16.5h1M38 16.5h1M41 16.5h1M6 17.5h3M10 17.5h3M14 17.5h2M17 17.5h1M19 17.5h4M24 17.5h2M27 17.5h1M29 17.5h4M34 17.5h4M39 17.5h3M5 18.5h1M10 18.5h1M12 18.5h1M15 18.5h2M19 18.5h1M21 18.5h1M23 18.5h4M28 18.5h3M33 18.5h1M36 18.5h1M5 19.5h1M8 19.5h1M11 19.5h1M13 19.5h5M20 19.5h1M23 19.5h1M26 19.5h1M30 19.5h9M40 19.5h2M8 20.5h3M12 20.5h1M15 20.5h1M17 20.5h5M26 20.5h2M31 20.5h1M33 20.5h5M40 20.5h2M5 21.5h3M9 21.5h1M11 21.5h2M16 21.5h2M23 21.5h1M25 21.5h1M27 21.5h2M30 21.5h3M34 21.5h4M39 21.5h1M7 22.5h1M12 22.5h1M14 22.5h1M19 22.5h3M27 22.5h2M30 22.5h2M33 22.5h1M36 22.5h1M39 22.5h2M6 23.5h4M11 23.5h2M14 23.5h1M17 23.5h2M25 23.5h1M27 23.5h1M31 23.5h4M37 23.5h1M40 23.5h2M6 24.5h3M10 24.5h1M12 24.5h3M16 24.5h2M21 24.5h1M23 24.5h1M26 24.5h2M29 24.5h1M33 24.5h1M35 24.5h3M41 24.5h1M6 25.5h1M8 25.5h1M10 25.5h2M13 25.5h1M15 25.5h1M17 25.5h1M19 25.5h1M22 25.5h1M25 25.5h1M27 25.5h6M34 25.5h2M37 25.5h3M9 26.5h1M13 26.5h1M18 26.5h2M21 26.5h5M27 26.5h2M33 26.5h1M38 26.5h1M7 27.5h7M15 27.5h1M17 27.5h1M19 27.5h4M25 27.5h2M32 27.5h1M34 27.5h5M40 27.5h2M6 28.5h1M9 28.5h2M18 28.5h1M20 28.5h1M22 28.5h2M26 28.5h3M33 28.5h5M40 28.5h1M6 29.5h1M11 29.5h2M15 29.5h1M17 29.5h1M21 29.5h1M26 29.5h1M28 29.5h4M33 29.5h3M37 29.5h1M39 29.5h2M5 30.5h1M7 30.5h1M10 30.5h1M13 30.5h3M17 30.5h1M20 30.5h1M23 30.5h1M25 30.5h2M28 30.5h1M33 30.5h2M38 30.5h1M5 31.5h1M7 31.5h1M11 31.5h3M16 31.5h3M20 31.5h2M24 31.5h1M29 31.5h1M31 31.5h2M35 31.5h2M39 31.5h3M5 32.5h1M8 32.5h1M10 32.5h1M13 32.5h2M17 32.5h2M20 32.5h1M24 32.5h3M31 32.5h1M34 32.5h4M5 33.5h1M10 33.5h7M18 33.5h1M20 33.5h1M22 33.5h1M24 33.5h1M27 33.5h1M29 33.5h2M33 33.5h9M13 34.5h1M18 34.5h1M21 34.5h1M24 34.5h2M28 34.5h1M32 34.5h2M37 34.5h2M40 34.5h1M5 35.5h7M17 35.5h2M20 35.5h2M23 35.5h1M25 35.5h1M27 35.5h1M31 35.5h1M33 35.5h1M35 35.5h1M37 35.5h1M39 35.5h1M41 35.5h1M5 36.5h1M11 36.5h1M13 36.5h3M18 36.5h1M20 36.5h1M24 36.5h2M28 36.5h2M31 36.5h3M37 36.5h2M40 36.5h1M5 37.5h1M7 37.5h3M11 37.5h1M13 37.5h1M16 37.5h2M19 37.5h2M23 37.5h5M29 37.5h9M39 37.5h1M41 37.5h1M5 38.5h1M7 38.5h3M11 38.5h1M13 38.5h2M17 38.5h5M26 38.5h1M28 38.5h1M30 38.5h1M34 38.5h2M37 38.5h1M39 38.5h1M41 38.5h1M5 39.5h1M7 39.5h3M11 39.5h1M13 39.5h2M25 39.5h3M29 39.5h6M39 39.5h3M5 40.5h1M11 40.5h1M14 40.5h4M19 40.5h1M21 40.5h1M23 40.5h1M26 40.5h3M33 40.5h3M37 40.5h1M41 40.5h1M5 41.5h7M13 41.5h2M16 41.5h4M22 41.5h1M28 41.5h4M35 41.5h1M37 41.5h5")
}
