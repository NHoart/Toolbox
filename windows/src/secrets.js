'use strict'

const fs = require('node:fs')
const path = require('node:path')

/**
 * Stores SSH passwords and private keys encrypted in a separate file.
 * `encrypt` and `decrypt` are injected: on Windows they use Electron's
 * safeStorage (DPAPI), so data.json never contains a plaintext secret.
 */
class SecretStore {
  constructor({ filePath, encrypt, decrypt } = {}) {
    this.filePath = filePath
    this.encrypt = encrypt
    this.decrypt = decrypt
    this.values = {}
    this.load()
  }

  available() {
    return typeof this.encrypt === 'function' && typeof this.decrypt === 'function'
  }

  load() {
    if (!this.filePath) return
    let raw
    try {
      raw = fs.readFileSync(this.filePath, 'utf8')
    } catch {
      return
    }
    try {
      const parsed = JSON.parse(raw)
      if (parsed && typeof parsed === 'object' && parsed.secrets && typeof parsed.secrets === 'object') {
        this.values = { ...parsed.secrets }
      }
    } catch {
      this.values = {}
    }
  }

  persist() {
    if (!this.filePath) return
    try {
      fs.mkdirSync(path.dirname(this.filePath), { recursive: true })
      const temporary = `${this.filePath}.tmp`
      fs.writeFileSync(temporary, `${JSON.stringify({ version: 1, secrets: this.values }, null, 2)}\n`, 'utf8')
      fs.renameSync(temporary, this.filePath)
    } catch {
      // Without a writable file the secret only stays in memory.
    }
  }

  has(id) {
    return typeof id === 'string' && typeof this.values[id] === 'string' && this.values[id].length > 0
  }

  get(id) {
    if (!this.has(id) || !this.available()) return null
    try {
      const buffer = Buffer.from(this.values[id], 'base64')
      const value = this.decrypt(buffer)
      return typeof value === 'string' ? value : null
    } catch {
      return null
    }
  }

  set(id, secret) {
    if (!this.available()) {
      const error = new Error('Secret encryption is not available')
      error.code = 'SECRETS_UNAVAILABLE'
      throw error
    }
    const encrypted = this.encrypt(secret)
    this.values[id] = Buffer.from(encrypted).toString('base64')
    this.persist()
  }

  delete(id) {
    if (!Object.prototype.hasOwnProperty.call(this.values, id)) return
    delete this.values[id]
    this.persist()
  }
}

module.exports = { SecretStore }
