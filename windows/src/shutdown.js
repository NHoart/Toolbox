'use strict'

const SHUTDOWN_COMMANDS = {
  macos: "osascript -e 'tell application \"System Events\" to shut down' || /usr/bin/sudo -n shutdown -h now",
  windows: 'shutdown /s /t 0',
  linux: '/usr/bin/sudo -n shutdown -h now || shutdown -h now',
}

const SHUTDOWN_SYSTEMS = Object.keys(SHUTDOWN_COMMANDS)
const AUTH_METHODS = ['password', 'key']

/** Command that runs on the target over SSH; null for an unknown system. */
function shutdownCommand(system) {
  return Object.prototype.hasOwnProperty.call(SHUTDOWN_COMMANDS, system)
    ? SHUTDOWN_COMMANDS[system]
    : null
}

/**
 * Runs one command over SSH with the ssh2 library.
 * Resolves with { exitCode, stdout, stderr } when the command finished.
 */
function runSSHCommand({ host, port, username, password, privateKey, command, timeoutMs = 20000 }) {
  const { Client } = require('ssh2')
  return new Promise((resolve, reject) => {
    const client = new Client()
    let settled = false
    let timer = null

    const finish = (error, result) => {
      if (settled) return
      settled = true
      if (timer) clearTimeout(timer)
      try {
        client.end()
      } catch {
        // Connection already closed.
      }
      if (error) reject(error)
      else resolve(result)
    }

    timer = setTimeout(() => {
      const error = new Error('Connection timed out')
      error.code = 'ETIMEDOUT'
      finish(error)
    }, timeoutMs)

    client.on('ready', () => {
      client.exec(command, (error, stream) => {
        if (error) {
          finish(error)
          return
        }
        let stdout = ''
        let stderr = ''
        stream.on('data', chunk => { stdout += chunk.toString() })
        stream.stderr.on('data', chunk => { stderr += chunk.toString() })
        stream.on('error', streamError => finish(streamError))
        stream.on('close', code => {
          finish(null, { exitCode: code === undefined || code === null ? 255 : code, stdout, stderr })
        })
      })
    })
    client.on('error', error => finish(error))

    const options = {
      host,
      port,
      username,
      readyTimeout: timeoutMs,
      tryKeyboard: false,
    }
    if (typeof privateKey === 'string' && privateKey.length > 0) options.privateKey = privateKey
    else options.password = password
    client.connect(options)
  })
}

/**
 * Validates the SSH settings and runs the shutdown command on the device.
 * Returns { ok: true } or { ok: false, error, detail }.
 * `runner` can be injected for tests.
 */
async function shutdownViaSSH({
  host,
  port = 22,
  username,
  system,
  auth,
  secret,
  runner = runSSHCommand,
} = {}) {
  const command = shutdownCommand(system)
  if (!command) return { ok: false, error: 'system' }
  if (typeof host !== 'string' || host.trim().length === 0) return { ok: false, error: 'host' }
  if (typeof username !== 'string' || username.trim().length === 0) return { ok: false, error: 'username' }
  if (typeof secret !== 'string' || secret.length === 0) return { ok: false, error: 'missing-secret' }

  const options = {
    host: host.trim(),
    port,
    username: username.trim(),
    command,
  }
  if (auth === 'key') options.privateKey = secret
  else options.password = secret

  try {
    const result = await runner(options)
    if (result.exitCode !== 0) {
      const detail = (result.stderr || '').trim()
        || `exit code ${result.exitCode}`
      return { ok: false, error: 'command', detail }
    }
    return { ok: true }
  } catch (error) {
    const detail = String(error && error.message ? error.message : error)
    if (error && (error.level === 'client-authentication' || error.code === 'AUTHENTICATION_FAILED')) {
      return { ok: false, error: 'auth', detail }
    }
    return { ok: false, error: 'connect', detail }
  }
}

module.exports = {
  SHUTDOWN_COMMANDS,
  SHUTDOWN_SYSTEMS,
  AUTH_METHODS,
  shutdownCommand,
  runSSHCommand,
  shutdownViaSSH,
}
