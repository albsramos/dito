/// What to call the device Dito runs on, in text people read.
public enum Device {
    #if os(macOS)
    public static let name = "Mac"
    static let copiedMessage = "Copied. Press ⌘V to paste"
    #else
    public static let name = "iPhone"
    static let copiedMessage = "Copied"
    #endif
}
