#!/usr/bin/env node
'use strict'

// Checks whether the Microsoft Store screenshots match the current Windows UI
// and, with --live, what the Store catalog currently serves. Run from anywhere
// in the repository:
//
//   node windows/scripts/check-store-screenshots.js
//   node windows/scripts/check-store-screenshots.js --live
//
// Exits with 1 when files are missing or the UI changed after the capture, so
// the check can gate a Store submission. The capture script writes a manifest
// with a hash of the interface and of every image; that separates a
// re-rendered set from a stale one even when images are byte-identical to an
// older commit. Without a manifest the checker falls back to git history.
// The Store re-encodes uploaded images, so the live check compares count and
// dimensions, not image bytes.

const fs = require('node:fs')
const path = require('node:path')
const { spawnSync } = require('node:child_process')

const { APPX_LANGUAGES } = require('./appx-languages')
const {
  SCREENSHOT_LANGUAGES,
  SCREENSHOT_TABS,
  SCREENSHOT_VIEWPORT,
  screenshotFiles,
} = require('./store-screenshot-set')
const { UI_PATHS_REPO, uiFiles, hashFile, hashUi } = require('./ui-hash')

const windowsRoot = path.join(__dirname, '..')
const repoRoot = path.join(windowsRoot, '..')
const screenshotRoot = path.join(windowsRoot, 'store', 'screenshots')
const manifestFile = path.join(screenshotRoot, 'manifest.json')
const store = readJson(path.join(windowsRoot, 'store', 'store.config.json'))
const packageJson = readJson(path.join(windowsRoot, 'package.json'))

const UI_PATHS = UI_PATHS_REPO
const SCREENSHOT_PATH = 'windows/store/screenshots'
const MARKET_BY_LOCALE = { 'en-US': 'US', 'de-DE': 'DE', 'es-ES': 'ES', 'fr-FR': 'FR' }
const PNG_SIGNATURE = '89504e470d0a1a0a'
const CATALOG_URL = 'https://displaycatalog.mp.microsoft.com/v7.0/products'

function readJson(file) {
  try {
    return JSON.parse(fs.readFileSync(file, 'utf8'))
  } catch (error) {
    console.error(`Could not read ${path.relative(repoRoot, file)}: ${error.message}`)
    process.exit(1)
  }
}

function git(args, { raw = false } = {}) {
  const result = spawnSync('git', args, {
    cwd: repoRoot,
    encoding: 'utf8',
    maxBuffer: 8 * 1024 * 1024,
  })
  if (result.error || result.status !== 0) return null
  return raw ? result.stdout : result.stdout.trim()
}

function pngSize(file) {
  const header = Buffer.alloc(24)
  const handle = fs.openSync(file, 'r')
  try {
    fs.readSync(handle, header, 0, header.length, 0)
  } finally {
    fs.closeSync(handle)
  }
  if (header.subarray(0, 8).toString('hex') !== PNG_SIGNATURE) return null
  if (header.subarray(12, 16).toString('ascii') !== 'IHDR') return null
  return { width: header.readUInt32BE(16), height: header.readUInt32BE(20) }
}

function megabytes(bytes) {
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`
}

function capturedAt(value) {
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return String(value || 'unknown date')
  return `${date.toISOString().replace('T', ' ').slice(0, 16)} UTC`
}

async function liveListings() {
  const entries = []
  for (const locale of APPX_LANGUAGES) {
    const market = MARKET_BY_LOCALE[locale] || 'US'
    const url = `${CATALOG_URL}?bigIds=${encodeURIComponent(store.storeId)}`
      + `&market=${market}&languages=${locale.toLowerCase()}`
    try {
      const response = await fetch(url, {
        headers: { 'User-Agent': 'toolbox-store-screenshot-check' },
        signal: AbortSignal.timeout(15000),
      })
      if (!response.ok) throw new Error(`HTTP ${response.status}`)
      const data = await response.json()
      const product = data.Products && data.Products[0]
      if (!product) throw new Error('no product in the response')
      const localized = (product.LocalizedProperties && product.LocalizedProperties[0]) || {}
      const screenshots = (localized.Images || []).filter(image => image.ImagePurpose === 'Screenshot')
      const packages = (product.DisplaySkuAvailabilities || [])
        .flatMap(entry => (entry.Sku && entry.Sku.Properties && entry.Sku.Properties.Packages) || [])
      entries.push({
        locale,
        count: screenshots.length,
        sizes: [...new Set(screenshots.map(image => `${image.Width} × ${image.Height}`))],
        packageFullName: packages[0] ? packages[0].PackageFullName : null,
      })
    } catch (error) {
      entries.push({ locale, error: error.message })
    }
  }
  return entries
}

async function main() {
  const live = process.argv.includes('--live')
  if (!store.storeId) {
    console.error('windows/store/store.config.json has no storeId; the Store page cannot be checked.')
    process.exit(1)
  }

  const expected = screenshotFiles().map(file => ({
    relative: path.join(...file.split('/')),
  }))

  const problems = []
  const reviews = []
  const notes = []
  let bytes = 0
  let present = 0

  for (const item of expected) {
    const file = path.join(screenshotRoot, item.relative)
    if (!fs.existsSync(file)) {
      problems.push(`missing: ${path.join(SCREENSHOT_PATH, item.relative)}`)
      continue
    }
    const size = pngSize(file)
    if (!size) {
      problems.push(`not a readable PNG: ${path.join(SCREENSHOT_PATH, item.relative)}`)
      continue
    }
    present += 1
    bytes += fs.statSync(file).size
    if (size.width !== SCREENSHOT_VIEWPORT.width || size.height !== SCREENSHOT_VIEWPORT.height) {
      problems.push(
        `${path.join(SCREENSHOT_PATH, item.relative)} is ${size.width} × ${size.height}, `
        + `expected ${SCREENSHOT_VIEWPORT.width} × ${SCREENSHOT_VIEWPORT.height}`
      )
    }
  }

  const expectedFiles = new Set(expected.map(item => item.relative))
  if (fs.existsSync(screenshotRoot)) {
    for (const entry of fs.readdirSync(screenshotRoot, { withFileTypes: true })) {
      if (!entry.isDirectory()) {
        if (entry.name === 'manifest.json') continue
        problems.push(`unexpected file: ${path.join(SCREENSHOT_PATH, entry.name)}`)
        continue
      }
      for (const name of fs.readdirSync(path.join(screenshotRoot, entry.name))) {
        const relative = path.join(entry.name, name)
        if (!expectedFiles.has(relative)) {
          problems.push(`unexpected file: ${path.join(SCREENSHOT_PATH, relative)}`)
        }
      }
    }
  }

  // The manifest ties the images to the interface they were rendered from.
  // Without it, fall back to the commit history of the image files.
  let manifest = null
  if (fs.existsSync(manifestFile)) {
    try {
      manifest = JSON.parse(fs.readFileSync(manifestFile, 'utf8'))
    } catch (error) {
      reviews.push(`the capture manifest is not valid JSON: ${error.message}`)
    }
  }

  let manifestUiMatches = false
  if (manifest) {
    const recordedHash = manifest.ui && manifest.ui.sha256
    const uiFileCount = uiFiles().length
    manifestUiMatches = recordedHash === hashUi()
    if (!manifestUiMatches) {
      reviews.push(`the UI changed since the screenshots were captured (${capturedAt(manifest.capturedAt)})`)
    }
    if (!manifest.ui
        || !Number.isInteger(manifest.ui.fileCount)
        || manifest.ui.fileCount !== uiFileCount) {
      const recordedCount = manifest.ui && manifest.ui.fileCount !== undefined
        ? manifest.ui.fileCount
        : 'an unknown number of'
      reviews.push(`the capture manifest covers ${recordedCount} UI files, expected ${uiFileCount}`)
    }
    if (!manifest.viewport
        || manifest.viewport.width !== SCREENSHOT_VIEWPORT.width
        || manifest.viewport.height !== SCREENSHOT_VIEWPORT.height) {
      const recorded = manifest.viewport
        ? `${manifest.viewport.width} × ${manifest.viewport.height}`
        : 'no viewport'
      reviews.push(
        `the capture manifest records ${recorded}, `
        + `expected ${SCREENSHOT_VIEWPORT.width} × ${SCREENSHOT_VIEWPORT.height}`
      )
    }

    const recordedFiles = manifest.screenshots || {}
    const recordedKeys = new Set()
    for (const item of expected) {
      const key = item.relative.split(path.sep).join('/')
      recordedKeys.add(key)
      const file = path.join(screenshotRoot, item.relative)
      if (!fs.existsSync(file)) continue
      if (!recordedFiles[key]) {
        reviews.push(`${path.join(SCREENSHOT_PATH, item.relative)} is missing from the capture manifest`)
      } else if (recordedFiles[key] !== hashFile(file)) {
        reviews.push(`${path.join(SCREENSHOT_PATH, item.relative)} differs from the capture manifest`)
      }
    }
    for (const key of Object.keys(recordedFiles)) {
      if (!recordedKeys.has(key)) {
        reviews.push(`the capture manifest lists an unknown screenshot: ${key}`)
      }
    }
  } else if (fs.existsSync(screenshotRoot)) {
    notes.push('no capture manifest; comparing with the committed screenshots')
  }

  const gitAvailable = git(['rev-parse', '--is-inside-work-tree']) === 'true'
  const commits = []
  if (gitAvailable && !manifest) {
    for (const item of expected) {
      const file = path.join(screenshotRoot, item.relative)
      if (!fs.existsSync(file)) continue
      const output = git([
        'log', '-1', '--format=%h%x00%ct%x00%ad', '--date=short', '--',
        path.relative(repoRoot, file),
      ])
      if (!output) {
        notes.push(`not tracked by git: ${path.join(SCREENSHOT_PATH, item.relative)}`)
        continue
      }
      const [hash, timestamp, date] = output.split('\u0000')
      commits.push({ hash, timestamp: Number(timestamp), date })
    }
  } else if (!gitAvailable) {
    notes.push('git is not available; the UI comparison was skipped')
  }

  commits.sort((a, b) => a.timestamp - b.timestamp)
  const oldest = commits[0]
  const hashes = [...new Set(commits.map(commit => commit.hash))]

  let uiChanges = []
  let uiSummary = ''
  let uncommitted = []
  if (gitAvailable) {
    // Compare trees instead of listing commits: a merge or a same-day commit
    // that does not change the UI would otherwise look like a stale capture.
    if (oldest && !manifest) {
      const diff = git([
        'diff', '--stat', oldest.hash, 'HEAD', '--',
        ...UI_PATHS.filter(uiPath => fs.existsSync(path.join(repoRoot, uiPath))),
      ])
      if (diff) {
        const lines = diff.split('\n').filter(Boolean).map(line => line.trim())
        uiChanges = lines.filter(line => line.includes('|'))
        uiSummary = lines.find(line => /\bfiles? changed\b/.test(line)) || ''
      }
    }

    // -z keeps the two-character status prefix intact; trimming the output
    // would remove the leading space of the first entry.
    const status = git(['status', '--porcelain', '-z', '--', ...UI_PATHS, SCREENSHOT_PATH], { raw: true })
    if (status) {
      uncommitted = status.split('\u0000').filter(Boolean).map(entry => entry.slice(3))
    }
  }

  const dirtyUi = uncommitted.filter(entry => !entry.startsWith(SCREENSHOT_PATH))
  const dirtyScreenshots = uncommitted.filter(entry => entry.startsWith(SCREENSHOT_PATH))
  if (uiChanges.length) {
    reviews.push(`UI files changed since the screenshots were captured (${oldest.hash})`)
  }
  if (dirtyUi.length) reviews.push('uncommitted UI changes')
  if (dirtyScreenshots.length) {
    reviews.push(`${dirtyScreenshots.length} screenshot file(s) differ from the committed set`)
  }

  let listings = []
  if (live) {
    listings = await liveListings()
    for (const entry of listings) {
      if (entry.error) continue
      const expectedSize = `${SCREENSHOT_VIEWPORT.width} × ${SCREENSHOT_VIEWPORT.height}`
      if (entry.count !== expected.length / SCREENSHOT_LANGUAGES.length) {
        reviews.push(`${entry.locale} lists ${entry.count} screenshots, expected ${SCREENSHOT_TABS.length}`)
      } else if (entry.sizes.length !== 1 || entry.sizes[0] !== expectedSize) {
        reviews.push(`${entry.locale} screenshots are ${entry.sizes.join(', ')}, expected ${expectedSize}`)
      }
    }
    if (listings.some(entry => entry.error)) {
      notes.push('some live listings could not be read; see the lines above')
    }
  }

  console.log('Microsoft Store screenshots')
  console.log(`  Store:    ${store.storeId} – ${store.displayName || packageJson.productName}`)
  console.log(`  Folder:   ${SCREENSHOT_PATH}`)
  console.log(
    `  Expected: ${SCREENSHOT_LANGUAGES.length} languages (${SCREENSHOT_LANGUAGES.join(', ')}) `
    + `× ${SCREENSHOT_TABS.length} motifs at ${SCREENSHOT_VIEWPORT.width} × ${SCREENSHOT_VIEWPORT.height}`
  )
  console.log('')
  console.log('Local set')
  console.log(`  Files:    ${present}/${expected.length} present, ${megabytes(bytes)}${present === expected.length ? ', sizes OK' : ''}`)

  if (manifest) {
    console.log(`  Manifest: ${manifest.version || 'unknown version'}, captured ${capturedAt(manifest.capturedAt)}`)
    if (manifestUiMatches) {
      console.log(`  UI diff:  none since the capture in ${UI_PATHS.join(', ')}`)
    } else {
      console.log(`  UI diff:  changed since the capture in ${UI_PATHS.join(', ')}`)
    }
  } else if (oldest) {
    console.log(`  Oldest:   ${oldest.hash} ${oldest.date}`)
    if (hashes.length > 1) {
      console.log(`  Mixed:    ${hashes.length} commits; ${hashes.join(', ')}`)
    } else {
      console.log(`  Source:   all files from this commit`)
    }

    if (uiChanges.length) {
      console.log(`  UI diff:  ${uiChanges.length} file(s) changed since ${oldest.hash}`)
      for (const line of uiChanges) console.log(`              ${line}`)
      if (uiSummary) console.log(`              ${uiSummary}`)
    } else {
      console.log(`  UI diff:  none since ${oldest.hash} in ${UI_PATHS.join(', ')}`)
    }
  }
  if (dirtyUi.length) {
    console.log(`  Uncommitted UI changes:`)
    for (const entry of dirtyUi) console.log(`              ${entry}`)
  }
  if (dirtyScreenshots.length) {
    console.log(`  Modified screenshots: ${dirtyScreenshots.length} path(s) differ from the committed set`)
    for (const entry of dirtyScreenshots) console.log(`              ${entry}`)
  }
  for (const note of notes) console.log(`  Note:     ${note}`)

  if (live) {
    console.log('')
    console.log('Live Store catalog')
    for (const entry of listings) {
      if (entry.error) {
        console.log(`  ${entry.locale.padEnd(6)} could not be read: ${entry.error}`)
      } else {
        console.log(`  ${entry.locale.padEnd(6)} ${entry.count} screenshots at ${entry.sizes.join(', ') || 'unknown size'}`)
      }
    }
    const packageFullName = listings.map(entry => entry.packageFullName).find(Boolean)
    if (packageFullName) {
      console.log(`  Package: ${packageFullName} (repository: ${packageJson.version})`)
    }
    console.log('  Note:    the Store re-encodes uploads; this checks count and size, not the motifs.')
  }

  console.log('')
  if (problems.length) {
    console.log(`Verdict: FAIL – ${problems.length} problem(s)`)
    for (const problem of problems) console.log(`  ${problem}`)
  } else if (reviews.length) {
    console.log(`Verdict: REVIEW – re-render the set and compare the motifs before submitting`)
    for (const review of reviews) console.log(`  ${review}`)
  } else {
    console.log('Verdict: UP TO DATE – the local set matches the current UI and its size requirements')
  }
  console.log('')
  console.log('Re-render on Windows: cd windows && node_modules/.bin/electron scripts/capture-store-screenshots.js')

  process.exitCode = problems.length || reviews.length ? 1 : 0
}

main().catch(error => {
  console.error(`Error: ${error.message}`)
  process.exit(1)
})
