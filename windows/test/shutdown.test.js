'use strict'

const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')

const { ToolboxStore } = require('../src/store')
const { SecretStore } = require('../src/secrets')
const {
  SHUTDOWN_COMMANDS,
  shutdownCommand,
  shutdownViaSSH,
} = require('../src/shutdown')

function fakeCrypto() {
  return {
    encrypt: text => Buffer.from(text, 'utf8').reverse(),
    decrypt: buffer => Buffer.from(buffer).reverse().toString('utf8'),
  }
}

function createStore(t) {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'toolbox-shutdown-'))
  const filePath = path.join(directory, 'data.json')
  const secretsPath = path.join(directory, 'wake-secrets.json')
  const { encrypt, decrypt } = fakeCrypto()
  const secretStore = new SecretStore({ filePath: secretsPath, encrypt, decrypt })
  const store = new ToolboxStore({ filePath, secretStore })
  t.after(() => {
    store.dispose()
    fs.rmSync(directory, { recursive: true, force: true })
  })
  return { store, filePath, secretsPath, secretStore }
}

test('Each target system has its shutdown command', () => {
  assert.equal(SHUTDOWN_COMMANDS.windows, 'shutdown /s /t 0')
  assert.match(shutdownCommand('macos'), /osascript/)
  assert.match(shutdownCommand('linux'), /shutdown -h now/)
  assert.equal(shutdownCommand('unknown'), null)
})

test('SSH settings are validated and saved without the secret in data.json', t => {
  const { store, filePath, secretsPath } = createStore(t)
  const { device } = store.addWakeDevice({ name: 'Living room PC', mac: 'AA:BB:CC:DD:EE:FF' })

  assert.deepEqual(
    store.setWakeDeviceSSH(device.id, { host: '', username: 'noah', system: 'windows', auth: 'password', secret: 'x' }),
    { ok: false, error: 'host' }
  )
  assert.deepEqual(
    store.setWakeDeviceSSH(device.id, { host: 'pc.local', port: 70000, username: 'noah', system: 'windows', auth: 'password', secret: 'x' }),
    { ok: false, error: 'port' }
  )
  assert.deepEqual(
    store.setWakeDeviceSSH(device.id, { host: 'pc.local', username: '', system: 'windows', auth: 'password', secret: 'x' }),
    { ok: false, error: 'username' }
  )
  assert.deepEqual(
    store.setWakeDeviceSSH(device.id, { host: 'pc.local', username: 'noah', system: 'beos', auth: 'password', secret: 'x' }),
    { ok: false, error: 'system' }
  )
  assert.deepEqual(
    store.setWakeDeviceSSH(device.id, { host: 'pc.local', username: 'noah', system: 'windows', auth: 'password', secret: '' }),
    { ok: false, error: 'secret' }
  )
  assert.deepEqual(
    store.setWakeDeviceSSH(device.id, { host: 'pc.local', username: 'noah', system: 'windows', auth: 'key', secret: 'not a key' }),
    { ok: false, error: 'key' }
  )

  const result = store.setWakeDeviceSSH(device.id, {
    host: ' 192.168.1.50 ',
    port: 22,
    username: ' noah ',
    system: 'windows',
    auth: 'password',
    secret: 'super-secret-password',
  })
  assert.equal(result.ok, true)
  assert.equal(result.device.ssh.host, '192.168.1.50')
  assert.equal(result.device.ssh.username, 'noah')
  assert.equal(result.device.ssh.hasSecret, true)
  assert.equal(store.wakeSecret(device.id), 'super-secret-password')

  // An empty secret keeps the stored one.
  assert.equal(store.setWakeDeviceSSH(device.id, {
    host: '192.168.1.50', username: 'noah', system: 'windows', auth: 'password', secret: '',
  }).ok, true)
  assert.equal(store.wakeSecret(device.id), 'super-secret-password')

  store.flush()
  const dataText = fs.readFileSync(filePath, 'utf8')
  assert.doesNotMatch(dataText, /super-secret-password/)
  const secretsText = fs.readFileSync(secretsPath, 'utf8')
  assert.doesNotMatch(secretsText, /super-secret-password/)

  const reloaded = new ToolboxStore({
    filePath,
    secretStore: new SecretStore({ filePath: secretsPath, ...fakeCrypto() }),
  })
  t.after(() => reloaded.dispose())
  assert.equal(reloaded.wakeDevices[0].ssh.host, '192.168.1.50')
  assert.equal(reloaded.wakeDevices[0].ssh.hasSecret, true)
  assert.equal(reloaded.wakeSecret(device.id), 'super-secret-password')

  assert.equal(reloaded.deleteWakeDevice(device.id), true)
  assert.equal(reloaded.wakeSecret(device.id), null)
})

test('SSH settings without an encrypting secret store are rejected', t => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'toolbox-shutdown-'))
  const store = new ToolboxStore({ filePath: path.join(directory, 'data.json') })
  t.after(() => {
    store.dispose()
    fs.rmSync(directory, { recursive: true, force: true })
  })
  const { device } = store.addWakeDevice({ name: 'PC', mac: 'AA:BB:CC:DD:EE:FF' })
  assert.deepEqual(
    store.setWakeDeviceSSH(device.id, { host: 'pc', username: 'noah', system: 'windows', auth: 'password', secret: 'pw' }),
    { ok: false, error: 'secrets-unavailable' }
  )
})

test('Shutdown runs the system command with the stored credentials', async () => {
  const calls = []
  const result = await shutdownViaSSH({
    host: 'pc.local',
    port: 2222,
    username: 'noah',
    system: 'windows',
    auth: 'password',
    secret: 'pw',
    runner: async options => {
      calls.push(options)
      return { exitCode: 0, stdout: '', stderr: '' }
    },
  })
  assert.deepEqual(result, { ok: true })
  assert.equal(calls.length, 1)
  assert.deepEqual(calls[0], {
    host: 'pc.local',
    port: 2222,
    username: 'noah',
    command: 'shutdown /s /t 0',
    password: 'pw',
  })
})

test('Shutdown reports authentication, connection and command errors', async () => {
  const base = {
    host: 'mac.local', username: 'noah', system: 'macos', auth: 'key', secret: '-----BEGIN OPENSSH PRIVATE KEY-----',
  }
  const authError = new Error('All configured authentication methods failed')
  authError.level = 'client-authentication'
  assert.deepEqual(
    await shutdownViaSSH({ ...base, runner: async () => { throw authError } }),
    { ok: false, error: 'auth', detail: 'All configured authentication methods failed' }
  )
  const networkError = new Error('connect ECONNREFUSED')
  assert.deepEqual(
    await shutdownViaSSH({ ...base, runner: async () => { throw networkError } }),
    { ok: false, error: 'connect', detail: 'connect ECONNREFUSED' }
  )
  assert.deepEqual(
    await shutdownViaSSH({ ...base, runner: async () => ({ exitCode: 1, stdout: '', stderr: 'shutdown: permission denied' }) }),
    { ok: false, error: 'command', detail: 'shutdown: permission denied' }
  )
  assert.deepEqual(
    await shutdownViaSSH({ ...base, secret: '', runner: async () => ({ exitCode: 0 }) }),
    { ok: false, error: 'missing-secret' }
  )
  assert.deepEqual(
    await shutdownViaSSH({ ...base, system: 'unknown', runner: async () => ({ exitCode: 0 }) }),
    { ok: false, error: 'system' }
  )
})
