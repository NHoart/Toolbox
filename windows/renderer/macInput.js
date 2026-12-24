(function (root, factory) {
  const api = factory()
  if (typeof module === 'object' && module.exports) module.exports = api
  root.ToolboxMacInput = api
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  const MAX_HEX_DIGITS = 12
  const HEX_CHARACTER = /[0-9a-fA-F]/

  function hexDigits(text) {
    return String(text || '').toUpperCase().replace(/[^0-9A-F]/g, '').slice(0, MAX_HEX_DIGITS)
  }

  /** Format while typing: hex digits only, uppercase, pairs joined with "-". */
  function formatMacInput(text) {
    const hex = hexDigits(text)
    const parts = []
    for (let index = 0; index < hex.length; index += 2) {
      parts.push(hex.slice(index, index + 2))
    }
    return parts.join('-')
  }

  function countHexBefore(text, caret) {
    let count = 0
    const limit = Math.min(Math.max(0, caret), text.length)
    for (let index = 0; index < limit; index += 1) {
      if (HEX_CHARACTER.test(text[index])) count += 1
    }
    return count
  }

  function caretIndex(formatted, afterHex) {
    if (afterHex <= 0) return 0
    let seen = 0
    for (let index = 0; index < formatted.length; index += 1) {
      if (HEX_CHARACTER.test(formatted[index])) {
        seen += 1
        if (seen === afterHex) return index + 1
      }
    }
    return formatted.length
  }

  /**
   * Applies one edit to a field that shows the dashed format.
   * previous: formatted value before the edit
   * raw: field value after the edit, not yet formatted
   * rawCaret: caret offset in raw
   */
  function applyMacEdit(previous, raw, rawCaret) {
    const oldHex = hexDigits(previous)
    const newHex = hexDigits(raw)

    // Deleting a separator removes the hex digit before it, so backspace
    // over a hyphen feels like deleting a normal character.
    if (raw.length < previous.length && newHex.length === oldHex.length) {
      let index = 0
      while (index < previous.length && index < raw.length && previous[index] === raw[index]) {
        index += 1
      }
      if (previous[index] === '-') {
        const before = countHexBefore(previous, index)
        if (before > 0 && before <= newHex.length) {
          const trimmed = newHex.slice(0, before - 1) + newHex.slice(before)
          const formatted = formatMacInput(trimmed)
          return { value: formatted, caret: caretIndex(formatted, before - 1) }
        }
      }
    }

    const formatted = formatMacInput(raw)
    const hexBefore = countHexBefore(raw, rawCaret)
    return { value: formatted, caret: caretIndex(formatted, hexBefore) }
  }

  return { MAX_HEX_DIGITS, formatMacInput, applyMacEdit }
})
