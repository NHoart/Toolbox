'use strict'

const dgram = require('node:dgram')

const DEFAULT_BROADCAST = '255.255.255.255'
const WAKE_PORTS = [9, 7]

/**
 * Reads a MAC address in common notations:
 * AA:BB:CC:DD:EE:FF, AA-BB-CC-DD-EE-FF, AABB.CCDD.EEFF or plain 12 hex digits.
 * Returns the normalized uppercase form with colons, or null.
 */
function normalizeMac(input) {
  if (typeof input !== 'string') return null
  const raw = input.trim()
  if (raw.length === 0) return null

  // Only allow hex digits and the known separators.
  if (!/^[0-9a-fA-F:.\-]+$/.test(raw)) return null

  const compact = raw.replace(/[:.\-]/g, '')
  if (!/^[0-9a-fA-F]{12}$/.test(compact)) return null

  // Separators must be consistent when present: either all colons, all
  // dashes, or dots every four digits (AABB.CCDD.EEFF).
  const hasColon = raw.includes(':')
  const hasDash = raw.includes('-')
  const hasDot = raw.includes('.')
  const styles = [hasColon, hasDash, hasDot].filter(Boolean).length
  if (styles > 1) return null
  if (hasColon && !/^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$/.test(raw)) return null
  if (hasDash && !/^([0-9a-fA-F]{2}-){5}[0-9a-fA-F]{2}$/.test(raw)) return null
  if (hasDot && !/^([0-9a-fA-F]{4}\.){2}[0-9a-fA-F]{4}$/.test(raw)) return null

  const upper = compact.toUpperCase()
  const parts = []
  for (let index = 0; index < 12; index += 2) {
    parts.push(upper.slice(index, index + 2))
  }
  return parts.join(':')
}

/** IPv4 check: four octets 0-255, no leading zeros except for "0" itself. */
function isValidIpv4(input) {
  if (typeof input !== 'string') return false
  const raw = input.trim()
  const parts = raw.split('.')
  if (parts.length !== 4) return false
  for (const part of parts) {
    if (!/^(0|[1-9]\d{0,2})$/.test(part)) return false
    const value = Number(part)
    if (value < 0 || value > 255) return false
  }
  return true
}

/** 6 bytes 0xFF followed by the MAC address 16 times (102 bytes). */
function buildMagicPacket(mac) {
  const normalized = normalizeMac(mac)
  if (!normalized) return null
  const packet = Buffer.alloc(102, 0xff)
  const bytes = normalized.split(':').map(part => parseInt(part, 16))
  for (let repeat = 0; repeat < 16; repeat += 1) {
    for (let i = 0; i < 6; i += 1) {
      packet[6 + repeat * 6 + i] = bytes[i]
    }
  }
  return packet
}

function sendOnPort(packet, address, port, createSocket) {
  return new Promise(resolve => {
    let socket
    let settled = false
    const finish = error => {
      if (settled) return
      settled = true
      try {
        socket?.close()
      } catch {
        // Socket already closed.
      }
      resolve(error ? { ok: false, error } : { ok: true })
    }

    try {
      socket = createSocket({ type: 'udp4' })
      socket.once('error', error => finish(error?.message || 'Socket error'))
      socket.bind(() => {
        try {
          socket.setBroadcast(true)
          socket.send(packet, 0, packet.length, port, address, error => {
            finish(error ? (error.message || String(error)) : null)
          })
        } catch (error) {
          finish(error?.message || String(error))
        }
      })
    } catch (error) {
      finish(error?.message || String(error))
    }
  })
}

/**
 * Sends the magic packet to the given broadcast address on port 9 and 7.
 * Succeeds when at least one port accepted the packet.
 * `createSocket` can be injected for tests.
 */
async function sendMagicPacket({
  mac,
  broadcast,
  ports = WAKE_PORTS,
  createSocket = options => dgram.createSocket(options),
} = {}) {
  const packet = buildMagicPacket(mac)
  if (!packet) return { ok: false, error: 'mac' }

  const address = typeof broadcast === 'string' && broadcast.trim().length > 0
    ? broadcast.trim()
    : DEFAULT_BROADCAST
  if (!isValidIpv4(address)) return { ok: false, error: 'broadcast' }

  let firstError = null
  for (const port of ports) {
    const result = await sendOnPort(packet, address, port, createSocket)
    if (result.ok) return { ok: true, address }
    if (firstError === null) firstError = result.error
  }
  return { ok: false, error: firstError || 'send' }
}

module.exports = {
  DEFAULT_BROADCAST,
  WAKE_PORTS,
  normalizeMac,
  isValidIpv4,
  buildMagicPacket,
  sendMagicPacket,
}
