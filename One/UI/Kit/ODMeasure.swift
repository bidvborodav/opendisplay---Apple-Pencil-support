import CoreGraphics

// The measures of the manual (`tokens.json`), by the same names. A view uses these and no number of its own;
// only the coordinates inside a drawing are numbers.

enum ODSpace {
    static let s1: CGFloat = 4
    /// Between the parts of one label. Not in the manual's scale, but in its styles.
    static let label: CGFloat = 6
    static let s2: CGFloat = 8
    static let s3: CGFloat = 12
    static let s4: CGFloat = 16
    static let s6: CGFloat = 24
    static let s8: CGFloat = 32
}

enum ODRadius {
    static let none: CGFloat = 0
    static let key: CGFloat = 4
}

enum ODStroke {
    static let hair: CGFloat = 1
    static let figure: CGFloat = 1.5
    static let ring: CGFloat = 2
    static let mark: CGFloat = 3
    /// The outline of a part that is not there.
    static let absentDash: [CGFloat] = [4, 4]
    /// The border of a key that is off.
    static let offDash: [CGFloat] = [3, 3]
}

enum ODSize {
    static let sheetWidth: CGFloat = 440
    /// Inside the margins: the width of a figure and of a row.
    static let pageWidth = sheetWidth - 2 * ODSpace.s4
    static let sheetHeight: CGFloat = 680
    /// The top strip, with the mode plate.
    static let strip: CGFloat = 52
    /// The three title bar buttons, after the margin.
    static let windowButtons: CGFloat = 68
    /// At least, also on a short page.
    static let pageHeight: CGFloat = 430
    static let tabs: CGFloat = 44
    static let key: CGFloat = 28
    /// Inside its border.
    static let keyFace = key - 2 * ODStroke.hair
    static let callout: CGFloat = 20
    /// A row with a label and a note.
    static let row: CGFloat = 61
    /// Two lines of body text, so that a shorter sentence moves nothing below it.
    static let sentence: CGFloat = 44
    /// The figure of two macs, and the panel of the same height on "not on mac?".
    static let figure: CGFloat = 190
    static let map: CGFloat = 316
    static let tick: CGFloat = 18
    /// The mark of a state, and the one under a device on the map.
    static let stateMark: CGFloat = 14
    static let smallStateMark: CGFloat = 11
    /// The small drawing of two macs: one step, or one mode.
    static let scene = CGSize(width: 180, height: 104)
    /// The map with a row below this mac.
    static let tallMap: CGFloat = 436
}
