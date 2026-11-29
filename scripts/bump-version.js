#!/usr/bin/env node
'use strict'

// Bumps the release version in one place: windows/package.json,
// windows/package-lock.json and Toolbox.xcodeproj/project.xcproj. The AppX
// version, latest.yml and the DMG version all derive from these, so a release
// only has to bump them and tag the result.
//
// The project file is the new Xcode project format: it looks like JSON but
// allows trailing commas, so it is edited as text instead of parsed.

const { spawnSync } = require('child_process')
const fs = require('fs')
const path = require('path')

const root = path.resolve(__dirname, '..')
const packageFile = path.join(root, 'windows', 'package.json')
const lockFile = path.join(root, 'windows', 'package-lock.json')
const projectFile = path.join(root, 'Toolbox.xcodeproj', 'project.xcproj')

const versionPattern = /^\d+\.\d+\.\d+$/
const buildPattern = /^\d+$/
const projectPatterns = [
  { label: 'CURRENT_PROJECT_VERSION', pattern: /("CURRENT_PROJECT_VERSION"\s*:\s*")([^"]*)(")/g },
  { label: 'MARKETING_VERSION', pattern: /("MARKETING_VERSION"\s*:\s*")([^"]*)(")/g }
]

function usage() {
  console.log(`Usage:
  node scripts/bump-version.js <version> [--build <n>] [--dry-run]
  node scripts/bump-version.js --check [--tag v<version>]

Bumps the version in windows/package.json, windows/package-lock.json (both
version fields) and Toolbox.xcodeproj/project.xcproj (MARKETING_VERSION and
CURRENT_PROJECT_VERSION in every configuration). The build number defaults to
the current one plus one.

  --dry-run   Show what would change without writing anything.
  --check     Verify that package.json, the lockfile and the Xcode project
              agree. With --tag, also verify that the tag exists and that the
              versions at that tag match.
  --tag <t>   Release tag to verify, for example v3.7.6.
  --expect-current-tag
              Used by manual release runs: the tag v<version> may not exist
              yet, but if it does it has to point at HEAD.`)
}

function fail(message) {
  console.error(`Error: ${message}`)
  process.exit(1)
}

function parseArgs(argv) {
  const args = { mode: 'bump', version: null, build: null, dryRun: false, tag: null, expectCurrentTag: false }
  const rest = []

  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i]
    if (arg === '--help' || arg === '-h') {
      usage()
      process.exit(0)
    } else if (arg === '--check') {
      args.mode = 'check'
    } else if (arg === '--dry-run') {
      args.dryRun = true
    } else if (arg === '--expect-current-tag') {
      args.expectCurrentTag = true
    } else if (arg === '--build' || arg === '--tag') {
      const value = argv[i + 1]
      if (!value) fail(`${arg} needs a value.`)
      if (arg === '--build') args.build = value
      else args.tag = value
      i += 1
    } else if (arg.startsWith('-')) {
      usage()
      fail(`Unknown option: ${arg}`)
    } else {
      rest.push(arg)
    }
  }

  if (args.mode === 'bump') {
    if (rest.length !== 1) {
      usage()
      fail('Pass exactly one version, for example 3.7.6.')
    }
    args.version = rest[0].replace(/^v/, '')
    if (!versionPattern.test(args.version)) {
      usage()
      fail(`Version is invalid: ${rest[0]}`)
    }
  } else if (rest.length) {
    usage()
    fail('--check does not take a version; pass --tag to verify one.')
  }

  if (args.build !== null && !buildPattern.test(args.build)) {
    fail(`Build number is invalid: ${args.build}`)
  }

  if (args.expectCurrentTag) {
    if (args.mode !== 'check') {
      usage()
      fail('--expect-current-tag only works together with --check.')
    }
    if (args.tag) {
      usage()
      fail('Pass either --tag or --expect-current-tag, not both.')
    }
  }

  return args
}

function read(file, label) {
  try {
    return fs.readFileSync(file, 'utf8')
  } catch (error) {
    fail(`${label} could not be read: ${error.message}`)
  }
}

function readJson(file, label) {
  const text = read(file, label)
  try {
    return JSON.parse(text)
  } catch (error) {
    fail(`${label} is not valid JSON: ${error.message}`)
  }
}

function projectValues(text) {
  const values = {}
  for (const { label, pattern } of projectPatterns) {
    const matches = [...text.matchAll(pattern)].map(match => match[2])
    if (!matches.length) fail(`project.xcproj has no ${label}.`)
    const unique = [...new Set(matches)]
    if (unique.length > 1) {
      fail(`project.xcproj has different ${label} values: ${unique.join(', ')}`)
    }
    values[label] = { value: unique[0], count: matches.length }
  }
  return values
}

function readState(source) {
  // source is 'worktree' or a tag name; a tag is read from its committed tree.
  const text = (file, label) => {
    if (source === 'worktree') return read(file, label)
    const relative = path.relative(root, file).split(path.sep).join('/')
    const result = spawnSync('git', ['show', `${source}:${relative}`], { cwd: root, encoding: 'utf8' })
    if (result.status !== 0) fail(`${label} could not be read at ${source}: ${result.stderr.trim()}`)
    return result.stdout
  }

  let pkg
  try {
    pkg = JSON.parse(text(packageFile, 'windows/package.json'))
  } catch (error) {
    fail(`windows/package.json is not valid JSON: ${error.message}`)
  }

  let lock
  try {
    lock = JSON.parse(text(lockFile, 'windows/package-lock.json'))
  } catch (error) {
    fail(`windows/package-lock.json is not valid JSON: ${error.message}`)
  }

  const project = projectValues(text(projectFile, 'project.xcproj'))
  return {
    packageVersion: pkg.version,
    lockVersion: lock.version,
    lockPackageVersion: lock.packages && lock.packages[''] ? lock.packages[''].version : undefined,
    marketing: project.MARKETING_VERSION,
    build: project.CURRENT_PROJECT_VERSION
  }
}

function versionsOf(state) {
  return [state.packageVersion, state.lockVersion, state.lockPackageVersion, state.marketing.value]
}

function describe(state) {
  return [
    `  windows/package.json               ${state.packageVersion}`,
    `  windows/package-lock.json          ${state.lockVersion} (root), ${state.lockPackageVersion} (packages[""])`,
    `  project.xcproj MARKETING_VERSION   ${state.marketing.value} (${state.marketing.count} configurations)`,
    `  project.xcproj CURRENT_PROJECT_VERSION ${state.build.value} (${state.build.count} configurations)`
  ].join('\n')
}

function check(args) {
  const state = readState('worktree')
  const unique = [...new Set(versionsOf(state))]
  if (unique.length !== 1) {
    console.error('Current state:')
    console.error(describe(state))
    fail(`The versions disagree: ${unique.map(value => String(value)).join(', ')}`)
  }
  if (!versionPattern.test(unique[0])) fail(`Version is invalid: ${unique[0]}`)

  const build = state.build.value
  if (!buildPattern.test(build)) fail(`CURRENT_PROJECT_VERSION is invalid: ${build}`)

  console.log(`Version ${unique[0]}, build ${build} – consistent in all four places.`)

  if (args.tag) {
    const tag = args.tag.startsWith('v') ? args.tag : `v${args.tag}`
    if (!/^v\d+\.\d+\.\d+$/.test(tag)) fail(`Tag is invalid: ${args.tag}`)

    const exists = spawnSync('git', ['rev-parse', '--verify', '--quiet', `refs/tags/${tag}`], { cwd: root })
    if (exists.status !== 0) fail(`Tag ${tag} does not exist.`)

    const inHistory = spawnSync('git', ['merge-base', '--is-ancestor', `refs/tags/${tag}`, 'HEAD'], { cwd: root })
    if (inHistory.status !== 0) fail(`Tag ${tag} is not in the history of HEAD.`)

    if (tag !== `v${unique[0]}`) {
      fail(`Tag ${tag} does not match the version ${unique[0]} (expected v${unique[0]}).`)
    }

    const tagged = readState(tag)
    const taggedUnique = [...new Set(versionsOf(tagged))]
    if (taggedUnique.length !== 1 || taggedUnique[0] !== unique[0]) {
      console.error(`At ${tag}:`)
      console.error(describe(tagged))
      fail(`Tag ${tag} carries different versions than the working tree.`)
    }
    if (tagged.build.value !== build) {
      fail(`Tag ${tag} has build ${tagged.build.value}, the working tree has ${build}.`)
    }

    console.log(`Tag ${tag} exists and carries the same version ${unique[0]} and build ${build}.`)
  }

  if (args.expectCurrentTag) {
    const tag = `v${unique[0]}`
    const exists = spawnSync('git', ['rev-parse', '--verify', '--quiet', `refs/tags/${tag}`], { cwd: root })
    if (exists.status !== 0) {
      console.log(`Tag ${tag} does not exist yet; a manual run would create it at HEAD.`)
      return
    }

    const head = spawnSync('git', ['rev-parse', 'HEAD'], { cwd: root, encoding: 'utf8' }).stdout.trim()
    const tagged = spawnSync('git', ['rev-parse', `refs/tags/${tag}^{commit}`], { cwd: root, encoding: 'utf8' }).stdout.trim()
    if (tagged !== head) {
      fail(`Tag ${tag} points at ${tagged.slice(0, 7)}, not at HEAD (${head.slice(0, 7)}); a manual release would publish artifacts that do not match the tag. Bump the version or push a new tag first.`)
    }
    console.log(`Tag ${tag} already points at HEAD.`)
  }
}

function bump(args) {
  const current = readState('worktree')
  const currentBuild = Number(current.build.value)
  if (!Number.isInteger(currentBuild)) fail(`CURRENT_PROJECT_VERSION is not a number: ${current.build.value}`)

  const build = args.build === null ? String(currentBuild + 1) : String(Number(args.build))
  const projectText = read(projectFile, 'project.xcproj')

  const pkg = readJson(packageFile, 'windows/package.json')
  const lock = readJson(lockFile, 'windows/package-lock.json')

  pkg.version = args.version
  if (lock.packages && lock.packages['']) lock.packages[''].version = args.version
  lock.version = args.version

  let updatedProject = projectText
  for (const { pattern, label } of projectPatterns) {
    const value = label === 'MARKETING_VERSION' ? args.version : build
    let count = 0
    updatedProject = updatedProject.replace(pattern, (_match, before, _old, after) => {
      count += 1
      return `${before}${value}${after}`
    })
    if (count !== 2) {
      fail(`project.xcproj: found ${count} ${label} entries, expected 2.`)
    }
  }

  const nextPkg = `${JSON.stringify(pkg, null, 2)}\n`
  const nextLock = `${JSON.stringify(lock, null, 2)}\n`

  console.log(args.dryRun ? 'Dry run – nothing is written.' : 'Bumping the release version.')
  console.log(`  windows/package.json                  ${current.packageVersion} -> ${args.version}`)
  console.log(`  windows/package-lock.json             ${current.lockVersion} -> ${args.version} (root and packages[""])`)
  console.log(`  project.xcproj MARKETING_VERSION      ${current.marketing.value} -> ${args.version} (${current.marketing.count} configurations)`)
  console.log(`  project.xcproj CURRENT_PROJECT_VERSION ${current.build.value} -> ${build} (${current.build.count} configurations)`)

  if (args.dryRun) {
    console.log(`\nNext: node scripts/bump-version.js ${args.version}, then commit and tag v${args.version}.`)
    return
  }

  fs.writeFileSync(packageFile, nextPkg, 'utf8')
  fs.writeFileSync(lockFile, nextLock, 'utf8')
  fs.writeFileSync(projectFile, updatedProject, 'utf8')

  check({ tag: null })

  console.log(`\nVersion ${args.version} and build ${build} are set.`)
  console.log(`Next:
  git add windows/package.json windows/package-lock.json Toolbox.xcodeproj/project.xcproj
  git commit -m "Release ${args.version}"
  node scripts/bump-version.js --check --tag v${args.version}   # after tagging
  git tag v${args.version} && git push origin v${args.version}`)
}

const args = parseArgs(process.argv.slice(2))
if (args.mode === 'check') check(args)
else bump(args)
