'use strict'

// Hash of the Windows interface that the Store screenshots show. The capture
// script writes it into the manifest and the checker compares it with the
// current files, so a re-rendered image counts as up to date even when it is
// byte-identical to an older commit.
//
// Paths are relative to windows/.

const crypto = require('node:crypto')
const fs = require('node:fs')
const path = require('node:path')

const windowsRoot = path.join(__dirname, '..')

// The renderer, the preload script that supplies its data and the store and
// protocol code that compute the day list the History screenshots show.
const UI_PATHS = Object.freeze(['renderer', 'preload.js', 'src/store.js', 'src/protocol.js'])
const UI_PATHS_REPO = Object.freeze(UI_PATHS.map(uiPath => `windows/${uiPath}`))

function collect(directory, prefix) {
  const files = []
  const entries = fs.readdirSync(directory, { withFileTypes: true })
  entries.sort((a, b) => (a.name < b.name ? -1 : a.name > b.name ? 1 : 0))
  for (const entry of entries) {
    const relative = `${prefix}/${entry.name}`
    if (entry.isDirectory()) files.push(...collect(path.join(directory, entry.name), relative))
    else if (entry.isFile()) files.push(relative)
  }
  return files
}

function uiFiles() {
  const files = []
  for (const uiPath of UI_PATHS) {
    const absolute = path.join(windowsRoot, uiPath)
    const stat = fs.statSync(absolute)
    if (stat.isDirectory()) files.push(...collect(absolute, uiPath))
    else files.push(uiPath)
  }
  return files.sort()
}

function hashFile(file) {
  return crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex')
}

function hashUi() {
  const hash = crypto.createHash('sha256')
  for (const relative of uiFiles()) {
    hash.update(relative)
    hash.update('\u0000')
    hash.update(Buffer.from(hashFile(path.join(windowsRoot, relative)), 'hex'))
  }
  return hash.digest('hex')
}

module.exports = { UI_PATHS_REPO, uiFiles, hashFile, hashUi }
