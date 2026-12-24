'use strict'

const test = require('node:test')
const assert = require('node:assert/strict')

const { formatMacInput, applyMacEdit } = require('../renderer/macInput')

test('MAC input is formatted with hyphens while typing', () => {
  assert.equal(formatMacInput(''), '')
  assert.equal(formatMacInput('a'), 'A')
  assert.equal(formatMacInput('aa'), 'AA')
  assert.equal(formatMacInput('aab'), 'AA-B')
  assert.equal(formatMacInput('aabbccddeeff'), 'AA-BB-CC-DD-EE-FF')
  assert.equal(formatMacInput('aa:bb:cc:dd:ee:ff'), 'AA-BB-CC-DD-EE-FF')
  assert.equal(formatMacInput('AABB.CCDD.EEFF'), 'AA-BB-CC-DD-EE-FF')
  assert.equal(formatMacInput('AABBCCDDEEFF0011'), 'AA-BB-CC-DD-EE-FF')
})

test('Typing in the middle keeps the caret after the typed digit', () => {
  // "AA-BB", caret after the first pair, type "C" -> "AA-CB-B", caret after C.
  const typed = applyMacEdit('AA-BB', 'AAC-BB', 3)
  assert.deepEqual(typed, { value: 'AA-CB-B', caret: 4 })

  // "AA-BB", caret between hyphen and "B", type "C" -> "AA-CB-B", caret after C.
  const afterDash = applyMacEdit('AA-BB', 'AA-CBB', 4)
  assert.deepEqual(afterDash, { value: 'AA-CB-B', caret: 4 })
})

test('Typing a new character appends it and inserts the hyphen', () => {
  assert.deepEqual(applyMacEdit('AA-B', 'AA-BC', 5), { value: 'AA-BC', caret: 5 })
  assert.deepEqual(applyMacEdit('AA-BC', 'AA-BCD', 6), { value: 'AA-BC-D', caret: 7 })
})

test('Backspace over a hyphen removes the hyphen and the digit before it', () => {
  // "AA-BB", caret right after the hyphen, backspace -> "AB-B", caret after A.
  assert.deepEqual(applyMacEdit('AA-BB', 'AABB', 2), { value: 'AB-B', caret: 1 })
  // Normal backspace at the end deletes the last digit.
  assert.deepEqual(applyMacEdit('AA-BB', 'AA-B', 4), { value: 'AA-B', caret: 4 })
  assert.deepEqual(applyMacEdit('AA-B', 'AA-', 3), { value: 'AA', caret: 2 })
})

test('Pasted MAC addresses in other formats are converted cleanly', () => {
  assert.deepEqual(
    applyMacEdit('', 'aa:bb:cc:dd:ee:ff', 17),
    { value: 'AA-BB-CC-DD-EE-FF', caret: 17 }
  )
  assert.deepEqual(
    applyMacEdit('', 'AABB.CCDD.EEFF', 14),
    { value: 'AA-BB-CC-DD-EE-FF', caret: 17 }
  )
  assert.deepEqual(
    applyMacEdit('', 'aabbccddeeff', 12),
    { value: 'AA-BB-CC-DD-EE-FF', caret: 17 }
  )
})
