import CoreGraphics
import Foundation
let down = CommandLine.arguments[1] == "down"
let e = CGEvent(keyboardEventSource: nil, virtualKey: 63, keyDown: down)!
e.type = .flagsChanged
e.flags = down ? .maskSecondaryFn : []
e.post(tap: .cghidEventTap)
usleep(50000)
