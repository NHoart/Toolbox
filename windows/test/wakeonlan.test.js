'use strict'

const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')

const {
  DEFAULT_BROADCAST,
  normalizeMac,
  isValidIpv4,
  buildMagicPacket,
  sendMagicPacket,
} = require('../src/wakeonlan')
const { ToolboxStore } = require('../src/store')

test('MAC addresses are normalized to uppercase colons', () => {
  assert.equal(normalizeMac('aa:bb:cc:dd:ee:ff'), 'AA:BB:CC:DD:EE:FF')
  assert.equal(normalizeMac('AA-BB-CC-DD-EE-FF'), 'AA:BB:CC:DD:EE:FF')
  assert.equal(normalizeMac('aabb.ccdd.eeff'), 'AA:BB:CC:DD:EE:FF')
  assert.equal(normalizeMac('aabbccddeeff'), 'AA:BB:CC:DD:EE:FF')
  assert.equal(normalizeMac('  AA:BB:CC:DD:EE:FF  '), 'AA:BB:CC:DD:EE:FF')
})

test('Invalid MAC addresses are rejected', () => {
  assert.equal(normalizeMac(''), null)
  assert.equal(normalizeMac('AA:BB:CC:DD:EE'), null)
  assert.equal(normalizeMac('AA:BB:CC:DD:EE:FG'), null)
  assert.equal(normalizeMac('AA:BB-CC:DD:EE:FF'), null)
  assert.equal(normalizeMac('AA:BB:CC:DD:EE:FF:00'), null)
  assert.equal(normalizeMac('AA BB CC DD EE FF'), null)
})

test('IPv4 validation accepts 0-255 octets and rejects the rest', () => {
  assert.equal(isValidIpv4('255.255.255.255'), true)
  assert.equal(isValidIpv4('192.168.1.255'), true)
  assert.equal(isValidIpv4(' 10.0.0.1 '), true)
  assert.equal(isValidIpv4('256.0.0.1'), false)
  assert.equal(isValidIpv4('192.168.1'), false)
  assert.equal(isValidIpv4('192.168.1.1.1'), false)
  assert.equal(isValidIpv4('01.2.3.4'), false)
  assert.equal(isValidIpv4('host.local'), false)
  assert.equal(isValidIpv4(''), false)
})

test('Magic packet is 102 bytes: six 0xFF then the MAC 16 times', () => {
  const packet = buildMagicPacket('aa-bb-cc-dd-ee-ff')
  assert.equal(packet.length, 102)
  assert.deepEqual([...packet.subarray(0, 6)], [0xff, 0xff, 0xff, 0xff, 0xff, 0xff])
  for (let repeat = 0; repeat < 16; repeat += 1) {
    assert.deepEqual(
      [...packet.subarray(6 + repeat * 6, 12 + repeat * 6)],
      [0xaa, 0xbb, 0xcc, 0xdd, 0xee, 0xff]
    )
  }
  assert.equal(buildMagicPacket('not-a-mac'), null)
})

function fakeSocketFactory({ failPorts = [], failError = 'network unreachable' } = {}) {
  const sent = []
  const createSocket = () => {
    let port = null
    return {
      on() {},
      once() {},
      bind(callback) { callback() },
      setBroadcast(value) { this.broadcast = value },
      send(packet, offset, length, targetPort, address, callback) {
        port = targetPort
        if (failPorts.includes(targetPort)) {
          callback(new Error(failError))
          return
        }
        sent.push({ port, address, length })
        callback(null)
      },
      close() {},
      _port() { return port },
    }
  }
  return { createSocket, sent }
}

test('The packet is sent to port 9 and stops on success', async () => {
  const fake = fakeSocketFactory()
  const result = await sendMagicPacket({
    mac: 'AA:BB:CC:DD:EE:FF',
    broadcast: '192.168.1.255',
    createSocket: fake.createSocket,
  })
  assert.deepEqual(result, { ok: true, address: '192.168.1.255' })
  assert.deepEqual(fake.sent, [{ port: 9, address: '192.168.1.255', length: 102 }])
})

test('The packet falls back to port 7 and defaults the broadcast address', async () => {
  const fake = fakeSocketFactory({ failPorts: [9] })
  const result = await sendMagicPacket({
    mac: 'AA:BB:CC:DD:EE:FF',
    broadcast: '',
    createSocket: fake.createSocket,
  })
  assert.deepEqual(result, { ok: true, address: DEFAULT_BROADCAST })
  assert.deepEqual(fake.sent, [{ port: 7, address: DEFAULT_BROADCAST, length: 102 }])
})

test('A failed send on both ports reports an error', async () => {
  const fake = fakeSocketFactory({ failPorts: [9, 7] })
  const result = await sendMagicPacket({
    mac: 'AA:BB:CC:DD:EE:FF',
    createSocket: fake.createSocket,
  })
  assert.equal(result.ok, false)
  assert.equal(result.error, 'network unreachable')
})

test('Invalid input is rejected before any socket is opened', async () => {
  let opened = false
  const createSocket = () => { opened = true; throw new Error('should not open') }
  assert.deepEqual(await sendMagicPacket({ mac: 'bad', createSocket }), { ok: false, error: 'mac' })
  assert.deepEqual(
    await sendMagicPacket({ mac: 'AA:BB:CC:DD:EE:FF', broadcast: '999.1.1.1', createSocket }),
    { ok: false, error: 'broadcast' }
  )
  assert.equal(opened, false)
})

test('Wake devices are validated, persisted and deleted', t => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'toolbox-wake-'))
  const filePath = path.join(directory, 'data.json')
  const store = new ToolboxStore({ filePath })
  t.after(() => {
    store.dispose()
    fs.rmSync(directory, { recursive: true, force: true })
  })

  assert.deepEqual(store.wakeDevices, [])
  assert.deepEqual(store.addWakeDevice({ name: '', mac: 'AA:BB:CC:DD:EE:FF' }), { ok: false, error: 'name' })
  assert.deepEqual(store.addWakeDevice({ name: 'PC', mac: 'nope' }), { ok: false, error: 'mac' })
  assert.deepEqual(
    store.addWakeDevice({ name: 'PC', mac: 'AA:BB:CC:DD:EE:FF', broadcast: '300.1.1.1' }),
    { ok: false, error: 'broadcast' }
  )

  const first = store.addWakeDevice({ name: 'Living room PC', mac: 'aa-bb-cc-dd-ee-ff' })
  assert.equal(first.ok, true)
  assert.equal(first.device.macAddress, 'AA:BB:CC:DD:EE:FF')
  assert.equal(first.device.broadcastAddress, DEFAULT_BROADCAST)

  const second = store.addWakeDevice({
    name: 'Office PC',
    mac: '11:22:33:44:55:66',
    broadcast: '192.168.1.255',
  })
  assert.equal(second.ok, true)
  assert.equal(second.device.broadcastAddress, '192.168.1.255')
  store.flush()

  const reloaded = new ToolboxStore({ filePath })
  t.after(() => reloaded.dispose())
  assert.equal(reloaded.wakeDevices.length, 2)
  assert.equal(reloaded.wakeDevices[0].name, 'Living room PC')
  assert.equal(reloaded.wakeDevices[1].macAddress, '11:22:33:44:55:66')
  assert.equal(reloaded.getState().wakeDevices.length, 2)
  assert.ok(reloaded.findWakeDevice(first.device.id))

  assert.deepEqual(reloaded.setWakeDeviceBroadcast('missing', '192.168.1.255'), { ok: false, error: 'missing' })
  assert.deepEqual(
    reloaded.setWakeDeviceBroadcast(first.device.id, '300.1.1.1'),
    { ok: false, error: 'broadcast' }
  )
  assert.equal(reloaded.setWakeDeviceBroadcast(first.device.id, '192.168.1.255').device.broadcastAddress, '192.168.1.255')
  assert.equal(reloaded.setWakeDeviceBroadcast(first.device.id, '').device.broadcastAddress, DEFAULT_BROADCAST)
  reloaded.flush()

  assert.equal(reloaded.deleteWakeDevice(first.device.id), true)
  assert.equal(reloaded.wakeDevices.length, 1)
  assert.equal(reloaded.deleteWakeDevice('missing'), false)
  reloaded.flush()

  const finalStore = new ToolboxStore({ filePath })
  t.after(() => finalStore.dispose())
  assert.equal(finalStore.wakeDevices.length, 1)
  assert.equal(finalStore.wakeDevices[0].name, 'Office PC')
})
