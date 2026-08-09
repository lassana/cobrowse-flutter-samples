import Foundation
import Flutter
import UIKit
import CobrowseSDK
import Flutter
import ObjectiveC.runtime
import CoreGraphics

private var cobrowseChannelKey: UInt8 = 0
private let cobrowseChannelName = "dev.flutter.example/cobrowse"

private var lastTouchEvent: CBIOTouchEvent? = nil

@objc public extension FlutterViewController {

    @objc(cobrowseTouchesBegan:withEvent:)
    func cobrowseTouchesBegan(_ touches: NSSet, withEvent event: CBIOTouchEvent?) {
        if let event = event {
            let dict = touchToDictionary(event, self)
            lastTouchEvent = event
            invokeFlutter(method: "ios_simulateTouch", args: dict)
        }
    }

    @objc(cobrowseTouchesMoved:withEvent:)
    func cobrowseTouchesMoved(_ touches: NSSet, withEvent event: CBIOTouchEvent?) {
        if let event = event {
            // Don't simulate meaningless moving event if there is no 'touchstart' event
            if (lastTouchEvent == nil) {
                return
            } else if (event.state == "touchend") {
                return
            } else if (lastTouchEvent != nil && CGPointEqualToPoint(event.position, lastTouchEvent!.position)) {
                // Also don't simulate 'touchmove' event with no position change
                // because doing so breaks clicks in Flutter.
                return
            }
            let dict = touchToDictionary(event, self)
            lastTouchEvent = event
            invokeFlutter(method: "ios_simulateTouch", args: dict)
        }
    }

    @objc(cobrowseTouchesEnded:withEvent:)
    func cobrowseTouchesEnded(_ touches: NSSet, withEvent event: CBIOTouchEvent?) {
        if let event = event {
            let dict = touchToDictionary(event, self)
            lastTouchEvent = event
            invokeFlutter(method: "ios_simulateTouch", args: dict)
        }
    }

    @objc(cobrowseKeyDown:)
    func cobrowseKeyDown(_ keyEvent: CBIOKeyPress) {
        guard let flutterInput = findFlutterTextInputView(self.view) else {
            return
        }

        if keyEvent.state == "keydown" {
            // Insert/delete via UIKeyInput if available
            if keyEvent.key.count == 1 {
                (flutterInput as? UIKeyInput)?.insertText(keyEvent.key)
            } else if keyEvent.code == "Backspace" {
                (flutterInput as? UIKeyInput)?.deleteBackward()
            } else if keyEvent.code == "ArrowLeft" {
                if let input = flutterInput as? (UIView & UITextInput) {
                    cobrowseMoveCarat(input, by: -1)
                }
            } else if keyEvent.code == "ArrowRight" {
                if let input = flutterInput as? (UIView & UITextInput) {
                    cobrowseMoveCarat(input, by: 1)
                }
            }
            return
        }

        return
    }

    func cobrowseMoveCarat(_ input: UIView & UITextInput, by places: Int) {
        guard let start = input.selectedTextRange?.start,
              let newPosition = input.position(from: start, offset: places),
              let newRange = input.textRange(from: newPosition, to: newPosition) else {
            return
        }

        input.selectedTextRange = newRange
    }

    /// Converts a CBIOTouchEvent into an NSDictionary suitable for sending over a Flutter channel.
    func touchToDictionary(_ touch: CBIOTouchEvent, _ owner: FlutterViewController) -> NSDictionary {
        let dict = NSMutableDictionary()
        dict["id"] = touch.id
        dict["state"] = touch.state
        dict["positionX"] = Double(touch.position.x)
        dict["positionY"] = Double(touch.position.y)
        dict["timestamp"] = toIso8601String(touch.timestamp)
        // Pass the global coordinates of the host FlutterViewController
        // as it doesn't necessarily fills up the whole screen.
        let globalPoint: CGPoint = owner.view.convert(owner.view.frame.origin, to: nil)
        dict["ownerX"] = globalPoint.x
        dict["ownerY"] = globalPoint.y
        return dict.copy() as! NSDictionary
    }

    /// Converts a Date to an ISO8601 string.
    func toIso8601String(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        return formatter.string(from: date)
    }

    func findFlutterTextInputView(_ view: UIView) -> UIView? {
        if let flutterClass = NSClassFromString("FlutterTextInputView"),
           view.isKind(of: flutterClass),
           let _ = view as? (UIView & UITextInput),
           view.isFirstResponder {
            return view
        }

        for subview in view.subviews {
            if let found = findFlutterTextInputView(subview) {
                return found
            }
        }

        return nil
    }

    // MARK: - Flutter channel management

    private func cobrowseChannel() -> FlutterMethodChannel {
        if let existing = objc_getAssociatedObject(self, &cobrowseChannelKey) as? FlutterMethodChannel {
            return existing
        }
        let channel = FlutterMethodChannel(name: cobrowseChannelName, binaryMessenger: self.binaryMessenger)
        objc_setAssociatedObject(self, &cobrowseChannelKey, channel, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return channel
    }

    private func invokeFlutter(method: String, args: NSDictionary) {
        // Send serialized touch data to Dart
        let channel = cobrowseChannel()
        channel.invokeMethod(method, arguments: args)
    }
}
