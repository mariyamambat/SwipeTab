//
//  KeyCodeHelper.swift
//  SwipeTab
//
//  Created by ABDUL BASITH A on 05/07/26.
//

import Carbon
import Foundation

/// Translates a character to the virtual keycode that produces it under the
/// user's *current* keyboard layout, so synthetic keystrokes work correctly
/// even on non-US layouts (where '[' and ']' may live on different physical
/// keys than they do on a US keyboard).
enum KeyCodeHelper {

    static func virtualKeyCode(for character: Character) -> CGKeyCode? {
        guard let inputSource = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue() else {
            return nil
        }

        guard let layoutDataPointer = TISGetInputSourceProperty(inputSource, kTISPropertyUnicodeKeyLayoutData) else {
            return nil
        }

        let layoutData = Unmanaged<CFData>.fromOpaque(layoutDataPointer).takeUnretainedValue() as Data

        return layoutData.withUnsafeBytes { rawBufferPointer -> CGKeyCode? in
            guard let keyLayoutPtr = rawBufferPointer.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else {
                return nil
            }

            var deadKeyState: UInt32 = 0
            var chars = [UniChar](repeating: 0, count: 4)
            var length = 0

            // Try every plausible keycode (0-127) and see which one produces
            // the character we're looking for under the current layout.
            for keyCode in 0..<128 {
                let status = UCKeyTranslate(
                    keyLayoutPtr,
                    UInt16(keyCode),
                    UInt16(kUCKeyActionDown),
                    0, // no modifiers
                    UInt32(LMGetKbdType()),
                    OptionBits(kUCKeyTranslateNoDeadKeysBit),
                    &deadKeyState,
                    chars.count,
                    &length,
                    &chars
                )

                if status == noErr, length > 0, let scalar = Unicode.Scalar(chars[0]) {
                    if Character(scalar) == character {
                        return CGKeyCode(keyCode)
                    }
                }
            }

            return nil
        }
    }
} 
