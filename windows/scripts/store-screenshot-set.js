'use strict'

// The screenshot set of the Microsoft Store listing: one image per tab and
// language. Rendered from the Windows interface by
// scripts/capture-store-screenshots.js and checked by
// scripts/check-store-screenshots.js.

const { APPX_LANGUAGES } = require('./appx-languages')

// The Store listing folders use the primary language subtag: de, en, es, fr.
const SCREENSHOT_LANGUAGES = Object.freeze(
  APPX_LANGUAGES.map(language => language.split('-')[0].toLowerCase())
)

// The six motifs in listing order. The file name is <language>-<name>.png.
const SCREENSHOT_TABS = Object.freeze([
  { id: 'today', name: '01-today' },
  { id: 'history', name: '02-history' },
  { id: 'units', name: '03-units' },
  { id: 'counter', name: '04-counter' },
  { id: 'download', name: '05-download' },
  { id: 'energy', name: '06-energy' },
])

// The capture window is rendered at 2x, so the PNGs have exactly this size.
const SCREENSHOT_VIEWPORT = Object.freeze({ width: 2464, height: 1648 })

// All screenshots of the set as POSIX paths, language by language.
function screenshotFiles() {
  const files = []
  for (const language of SCREENSHOT_LANGUAGES) {
    for (const tab of SCREENSHOT_TABS) {
      files.push(`${language}/${language}-${tab.name}.png`)
    }
  }
  return files
}

module.exports = {
  SCREENSHOT_LANGUAGES,
  SCREENSHOT_TABS,
  SCREENSHOT_VIEWPORT,
  screenshotFiles,
}
