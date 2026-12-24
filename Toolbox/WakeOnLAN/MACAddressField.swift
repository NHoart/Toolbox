import SwiftUI

#if os(iOS)
import UIKit

/// MAC address field for iPhone and iPad. Formats while typing and keeps the
/// caret stable, including edits in the middle of the address.
struct MACAddressField: UIViewRepresentable {
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.borderStyle = .none
        field.backgroundColor = .clear
        field.font = .preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.autocapitalizationType = .allCharacters
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.keyboardType = .asciiCapable
        field.returnKeyType = .default
        field.placeholder = String(localized: "MAC address")
        field.text = text
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        context.coordinator.parent = self
        if uiView.text != text {
            uiView.text = text
        }
        if isFocused.wrappedValue, !uiView.isFirstResponder {
            uiView.becomeFirstResponder()
        } else if !isFocused.wrappedValue, uiView.isFirstResponder {
            uiView.resignFirstResponder()
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: MACAddressField

        init(_ parent: MACAddressField) {
            self.parent = parent
        }

        func textField(
            _ textField: UITextField,
            shouldChangeCharactersIn range: NSRange,
            replacementString string: String
        ) -> Bool {
            let current = textField.text ?? ""
            let replaced = (current as NSString).replacingCharacters(in: range, with: string)
            let rawCaret = range.location + (string as NSString).length
            let result = MACAddress.applyEdit(previous: current, raw: replaced, rawCaret: rawCaret)

            textField.text = result.text
            if let position = textField.position(from: textField.beginningOfDocument, offset: result.caret) {
                textField.selectedTextRange = textField.textRange(from: position, to: position)
            }
            if parent.text != result.text {
                parent.text = result.text
            }
            return false
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            if !parent.isFocused.wrappedValue {
                parent.isFocused.wrappedValue = true
            }
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            if parent.isFocused.wrappedValue {
                parent.isFocused.wrappedValue = false
            }
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            return true
        }
    }
}
#endif

#if os(macOS)
import AppKit

/// MAC address text field for the Mac app. Formats while typing and keeps the
/// caret stable, including edits in the middle of the address.
struct MacMACAddressTextField: NSViewRepresentable {
    @Binding var text: String
    let placeholder: String
    var onSubmit: (() -> Void)?
    var onFocusChange: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.delegate = context.coordinator
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = Self.font()
        field.placeholderString = placeholder
        field.stringValue = text
        field.lineBreakMode = .byClipping
        field.cell?.isScrollable = true
        field.cell?.wraps = false
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        context.coordinator.parent = self
        nsView.placeholderString = placeholder
        if nsView.stringValue != text {
            nsView.stringValue = text
            if let editor = nsView.currentEditor() as? NSTextView, editor.string != text {
                editor.string = text
            }
        }
    }

    private static func font() -> NSFont {
        let base = NSFont.systemFont(ofSize: 17, weight: .medium)
        guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
        return NSFont(descriptor: descriptor, size: 17) ?? base
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: MacMACAddressTextField
        private var isFormatting = false

        init(_ parent: MacMACAddressTextField) {
            self.parent = parent
        }

        func controlTextDidBeginEditing(_ obj: Notification) {
            parent.onFocusChange(true)
        }

        func controlTextDidEndEditing(_ obj: Notification) {
            parent.onFocusChange(false)
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)) {
                parent.onSubmit?()
                return true
            }
            return false
        }

        func controlTextDidChange(_ obj: Notification) {
            guard !isFormatting, let field = obj.object as? NSTextField else { return }
            let editor = field.currentEditor() as? NSTextView
            let raw = editor?.string ?? field.stringValue
            let rawCaret = editor?.selectedRange().location ?? (raw as NSString).length
            let result = MACAddress.applyEdit(previous: parent.text, raw: raw, rawCaret: rawCaret)

            isFormatting = true
            editor?.string = result.text
            editor?.setSelectedRange(NSRange(location: result.caret, length: 0))
            field.stringValue = result.text
            isFormatting = false

            if parent.text != result.text {
                parent.text = result.text
            }
        }
    }
}
#endif
