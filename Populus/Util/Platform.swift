import SwiftUI

#if os(macOS)
import AppKit
typealias PlatformColor = NSColor
typealias MapInsets = NSEdgeInsets
typealias MapRepresentable = NSViewRepresentable
#else
import UIKit
typealias PlatformColor = UIColor
typealias MapInsets = UIEdgeInsets
typealias MapRepresentable = UIViewRepresentable
#endif

enum Palette {
    #if os(macOS)
    static let shape = NSColor(calibratedRed: 1, green: 0.82, blue: 0.32, alpha: 1)
    #else
    static let shape = UIColor(red: 1, green: 0.82, blue: 0.32, alpha: 1)
    #endif
    static let color = Color(red: 1, green: 0.82, blue: 0.32)
}
