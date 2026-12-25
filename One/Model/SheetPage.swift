/// The pages of a sheet in the order of their tabs. A number is also the key that turns to its page.
protocol SheetPage: CaseIterable, RawRepresentable where RawValue == Int {}

extension SheetPage {
    static var names: [String] { allCases.map { "\($0)" } }
}

enum TransmitterPage: Int, SheetPage { case connect = 1, picture, permissions, app }
enum ReceiverPage: Int, SheetPage { case receive = 1, control, app }
