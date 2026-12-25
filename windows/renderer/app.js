'use strict'

const api = window.toolbox
const $ = id => document.getElementById(id)
const I18N = window.ToolboxI18n
const MacInput = window.ToolboxMacInput
const T = (text, variables) => (I18N ? I18N.t(text, variables) : text)
const plural = (count, singular, pluralForm) => (I18N ? I18N.plural(count, singular, pluralForm) : (count === 1 ? singular : pluralForm))
const localeTag = I18N ? I18N.localeTag : 'en-US'
const language = I18N ? I18N.language : 'en'

const APPLE_EPOCH_OFFSET_SECONDS = 978_307_200
const RING_CIRCUMFERENCE = 2 * Math.PI * 92
const RING_RADIUS = 92

const PAGES = {
  today: { title: 'Wassertracker', subtitle: 'Dein Fortschritt für heute' },
  history: { title: 'Verlauf', subtitle: 'Die letzten 30 Tage im Überblick' },
  units: { title: 'Einheiten', subtitle: 'MB/GB und Mbit/MB umrechnen' },
  counter: { title: 'Zähler', subtitle: 'Manuell oder automatisch zählen' },
  download: { title: 'Downloadzeit', subtitle: 'Dateigröße und Geschwindigkeit' },
  energy: { title: 'Stromverbrauch', subtitle: 'Leistung, Dauer und Kosten' },
  wake: { title: 'Wake-on-LAN', subtitle: 'Geräte im Netzwerk aufwecken' },
}

const TAB_ORDER = ['today', 'history', 'units', 'counter', 'download', 'energy', 'wake']

const SIZE_LIMITS = {
  glass: { min: 50, max: 1000 },
  bottle: { min: 100, max: 3000 },
  goal: { min: 500, max: 6000 },
}

const UNIT_MODES = {
  mbToGB: {
    field: 'Wert in MB',
    suffix: 'MB',
    result: 'GB',
    convert: value => value / 1000,
  },
  gbToMB: {
    field: 'Wert in GB',
    suffix: 'GB',
    result: 'MB',
    convert: value => value * 1000,
  },
  mbitToMB: {
    field: 'Wert in Mbit',
    suffix: 'Mbit',
    result: 'MB',
    convert: value => value / 8,
  },
  mbToMbit: {
    field: 'Wert in MB',
    suffix: 'MB',
    result: 'Mbit',
    convert: value => value * 8,
  },
}

const ICONS = {
  play: '<svg class="i" viewBox="0 0 24 24" fill="currentColor"><path d="M8 5.2 19 12 8 18.8V5.2z"/></svg>',
  stop: '<svg class="i" viewBox="0 0 24 24" fill="currentColor"><rect x="6.5" y="6.5" width="11" height="11" rx="1.6"/></svg>',
  check: '<svg class="i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12.5 9 17.5 20 6.5"/></svg>',
  bookmark: '<svg class="i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M6 3h12v18l-6-4-6 4V3z"/></svg>',
  trash: '<svg class="i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M4 7h16M9 7V4h6v3M6 7l1 14h10l1-14"/></svg>',
  power: '<svg class="i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v9"/><path d="M7.5 6.6a7.5 7.5 0 1 0 9 0"/></svg>',
  gear: '<svg class="i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.9l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.9-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.9.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.9 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.9l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.9.3h.1a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.9-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.9v.1a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"/></svg>',
  cross: '<svg class="i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M6 6l12 12M18 6 6 18"/></svg>',
  info: '<svg class="i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 11v6"/><path d="M12 7.4v.01"/></svg>',
}


let state = null
let activeTab = 'today'
let unitMode = 'mbToGB'
let speedUnit = 'mbit'
let settingsOpen = false
let sizeDraft = {}
let sizeTimer = null
let syncNameTimer = null
let pendingSyncName = null
let toastTimer = null
let amountValue = null
let lastRenderedWater = null
let updateState = null
let promptedUpdateVersion = null
let lastWakeMacValue = ''
let wakeSshDeviceId = null
let shuttingDownId = null

// ------------------------------------------------------------------ Start

document.addEventListener('DOMContentLoaded', init)

async function init() {
  document.body.dataset.platform = 'win32'
  if (I18N) I18N.localizeDom()

  if (!api) {
    toast(T('Toolbox konnte die Windows-Schnittstelle nicht laden.'))
    return
  }

  bindNavigation()
  bindToday()
  bindUnits()
  bindDownload()
  bindEnergy()
  bindCounter()
  bindWake()
  bindSettings()
  bindUpdates()
  bindModals()
  bindKeyboard()
  buildAmountPresets()

  api.onStateChanged(() => refresh())
  api.onCounterTick(payload => {
    if (!state || !payload) return
    state.counter.count = payload.count
    if (activeTab === 'counter') renderCounterValue()
  })
  api.update.onChanged(next => applyUpdateState(next))

  await refresh()
  await refreshUpdate()
  setTab('today')
}

async function refresh() {
  try {
    const next = await api.getState()
    if (next) applyState(next)
  } catch (error) {
    console.error('Zustand konnte nicht geladen werden:', error)
  }
}

function applyState(next) {
  // Do not overwrite amount changes from Settings that are not saved yet.
  if (settingsOpen && Object.keys(sizeDraft).length > 0) {
    Object.assign(next.water, sizeDraft)
  }

  state = next
  document.body.dataset.platform = next.platform || 'win32'

  renderSyncChip()
  renderSettingsValues()

  if (activeTab === 'today') renderToday()
  if (activeTab === 'history') {
    renderHistory()
    requestAnimationFrame(drawChart)
  }
  if (activeTab === 'counter') renderCounter()
  if (activeTab === 'wake') renderWake()
  if (settingsOpen) renderSettings()
}

// --------------------------------------------------------------- Navigation

function bindNavigation() {
  document.querySelectorAll('.nav-row').forEach(button => {
    button.addEventListener('click', () => setTab(button.dataset.tab))
  })
}

function setTab(tab) {
  if (!PAGES[tab]) return
  activeTab = tab

  document.querySelectorAll('.nav-row').forEach(button => {
    button.classList.toggle('active', button.dataset.tab === tab)
  })
  document.querySelectorAll('.page').forEach(page => {
    page.hidden = page.dataset.page !== tab
  })

  $('pageTitle').textContent = T(PAGES[tab].title)
  $('pageSubtitle').textContent = T(PAGES[tab].subtitle)
  $('pageScroll').scrollTop = 0

  if (tab === 'today') renderToday()
  if (tab === 'history') {
    renderHistory()
    requestAnimationFrame(drawChart)
  }
  if (tab === 'counter') renderCounter()
  if (tab === 'wake') renderWake()
}

// -------------------------------------------------------------------- Heute

function bindToday() {
  $('quickGlass').addEventListener('click', () => {
    if (state) run(api.water.add(state.water.glass))
  })
  $('quickBottle').addEventListener('click', () => {
    if (state) run(api.water.add(state.water.bottle))
  })
  $('undoWater').addEventListener('click', () => run(api.water.undo()))
  $('addCustom').addEventListener('click', openAmountModal)
}

function renderToday() {
  if (!state) return
  const water = state.water
  const goal = Math.max(water.goal, 1)
  const progress = Math.min(1, water.today / goal)
  const percent = Math.round(progress * 100)
  const remaining = Math.max(water.goal - water.today, 0)

  const valueElement = $('todayML')
  valueElement.textContent = formatInteger(water.today)
  if (lastRenderedWater !== null && lastRenderedWater !== water.today) {
    valueElement.classList.remove('bump')
    void valueElement.offsetWidth
    valueElement.classList.add('bump')
  }
  lastRenderedWater = water.today

  $('ringPercent').textContent = String(percent)
  $('ringSub').textContent = `${formatInteger(water.today)} / ${formatInteger(water.goal)}`
  $('ringValue').style.strokeDasharray = String(RING_CIRCUMFERENCE)
  $('ringValue').style.strokeDashoffset = String(RING_CIRCUMFERENCE * (1 - progress))
  $('ringValue').setAttribute('r', String(RING_RADIUS))

  $('todaySub').textContent = remaining === 0
    ? T('Tagesziel erreicht – {goal} ml geschafft.', { goal: formatInteger(water.goal) })
    : T('von {goal} ml Ziel · noch {remaining} ml offen', {
      goal: formatInteger(water.goal),
      remaining: formatInteger(remaining),
    })

  $('todayBar').style.width = `${(progress * 100).toFixed(2)}%`

  $('quickGlassSub').textContent = `+${formatInteger(water.glass)} ml`
  $('quickBottleSub').textContent = `+${formatInteger(water.bottle)} ml`

  const undoButton = $('undoWater')
  undoButton.disabled = water.lastAdded === null
  $('undoLabel').textContent = water.lastAdded === null
    ? T('Rückgängig')
    : T('Rückgängig ({amount} ml)', { amount: formatInteger(water.lastAdded) })

  $('tileGlass').textContent = `${formatInteger(water.glass)} ml`
  $('tileBottle').textContent = `${formatInteger(water.bottle)} ml`
  $('tileGoal').textContent = `${formatInteger(water.goal)} ml`

  if (settingsOpen) renderSettingsValues()
}

// ------------------------------------------------------------------ Verlauf

// Days without an entry stay out of every statistic and get no bar in the
// chart: as 0 ml they would drag the average down.
const hasWaterEntry = day => day.ml > 0

function renderHistory() {
  if (!state) return
  const tracked = state.water.days.filter(hasWaterEntry)
  const goal = Math.max(state.water.goal, 1)
  const total = tracked.reduce((sum, day) => sum + day.ml, 0)
  const best = tracked.reduce((value, day) => Math.max(value, day.ml), 0)

  $('histAvg').textContent = `${formatInteger(Math.round(total / Math.max(tracked.length, 1)))} ml`
  $('histReached').textContent = T('{reached} von {total}', {
    reached: tracked.filter(day => day.ml >= goal).length,
    total: tracked.length,
  })
  $('histReachedLabel').textContent = T(plural(tracked.length, 'Tag', 'Tagen'))
  $('histBest').textContent = `${formatInteger(best)} ml`

  renderDayList(tracked, goal)
}

function renderDayList(trackedDays, goal) {
  const list = $('dayList')
  list.replaceChildren()

  if (trackedDays.length === 0) {
    const empty = document.createElement('div')
    empty.className = 'day-empty'
    empty.textContent = T('Noch keine Einträge.')
    list.append(empty)
    return
  }

  for (const day of [...trackedDays].reverse()) {
    const row = document.createElement('div')
    row.className = 'day-row'

    const date = document.createElement('div')
    date.className = 'day-date'
    date.textContent = formatDayLabel(day.date)

    const ml = document.createElement('div')
    ml.className = 'day-ml'
    ml.textContent = `${formatInteger(day.ml)} ml`

    const spacer = document.createElement('div')
    spacer.className = 'day-spacer'

    const check = document.createElement('div')
    check.className = day.ml >= goal ? 'day-check reached' : 'day-check'
    if (day.ml >= goal) check.innerHTML = ICONS.check

    row.append(date, ml, spacer, check)
    list.append(row)
  }
}

function drawChart() {
  if (!state || activeTab !== 'history') return
  const canvas = $('chart')
  const wrap = canvas.parentElement
  const rect = wrap.getBoundingClientRect()
  if (rect.width < 40 || rect.height < 40) return

  const dpr = window.devicePixelRatio || 1
  canvas.width = Math.round(rect.width * dpr)
  canvas.height = Math.round(rect.height * dpr)

  const ctx = canvas.getContext('2d')
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0)

  const style = getComputedStyle(document.documentElement)
  const grid = style.getPropertyValue('--chart-grid').trim() || 'rgba(255,255,255,.1)'
  const label = style.getPropertyValue('--chart-label').trim() || 'rgba(255,255,255,.4)'

  const width = rect.width
  const height = rect.height
  const padding = { top: 16, right: 14, bottom: 28, left: 54 }
  const plotWidth = width - padding.left - padding.right
  const plotHeight = height - padding.top - padding.bottom

  const days = state.water.days
  const goal = Math.max(state.water.goal, 1)
  const highest = Math.max(goal, ...days.map(day => day.ml), 250)
  const maxValue = Math.ceil((highest * 1.12) / 250) * 250

  const yFor = value => padding.top + plotHeight - (value / maxValue) * plotHeight

  ctx.clearRect(0, 0, width, height)
  ctx.font = '11px "Segoe UI", system-ui, sans-serif'
  ctx.textBaseline = 'middle'

  // Grid lines and Y labels
  const gridCount = 4
  for (let index = 0; index <= gridCount; index += 1) {
    const value = (maxValue / gridCount) * index
    const y = yFor(value)

    ctx.beginPath()
    ctx.setLineDash([3, 4])
    ctx.strokeStyle = grid
    ctx.lineWidth = 1
    ctx.moveTo(padding.left, y)
    ctx.lineTo(width - padding.right, y)
    ctx.stroke()

    ctx.setLineDash([])
    ctx.fillStyle = label
    ctx.textAlign = 'right'
    ctx.fillText(formatInteger(Math.round(value)), padding.left - 9, y)
  }

  const slot = plotWidth / Math.max(days.length, 1)
  const barWidth = Math.max(4, Math.min(26, slot * 0.62))
  const baseline = padding.top + plotHeight

  // Balken
  let lastLabeledIndex = -10
  for (let index = 0; index < days.length; index += 1) {
    const day = days[index]
    const x = padding.left + slot * index + (slot - barWidth) / 2

    if (hasWaterEntry(day)) {
      const top = yFor(day.ml)
      const barHeight = Math.max(2, baseline - top)

      const gradient = ctx.createLinearGradient(0, top, 0, baseline)
      if (day.ml >= goal) {
        gradient.addColorStop(0, '#5fe3a8')
        gradient.addColorStop(1, '#33d4ed')
      } else {
        gradient.addColorStop(0, 'rgba(74, 163, 255, 0.95)')
        gradient.addColorStop(1, 'rgba(74, 163, 255, 0.28)')
      }
      ctx.fillStyle = gradient
      ctx.beginPath()
      ctx.roundRect(x, top, barWidth, barHeight, 3)
      ctx.fill()
    }

    if (index % 7 === 0 || (index === days.length - 1 && index - lastLabeledIndex >= 4)) {
      ctx.fillStyle = label
      ctx.textAlign = 'center'
      ctx.fillText(formatShortDate(day.date), x + barWidth / 2, height - 12)
      lastLabeledIndex = index
    }
  }

  // Tagesziel
  const goalY = yFor(goal)
  ctx.beginPath()
  ctx.setLineDash([6, 4])
  ctx.strokeStyle = 'rgba(161, 132, 255, 0.9)'
  ctx.lineWidth = 1.5
  ctx.moveTo(padding.left, goalY)
  ctx.lineTo(width - padding.right, goalY)
  ctx.stroke()
  ctx.setLineDash([])

  ctx.fillStyle = 'rgba(161, 132, 255, 1)'
  ctx.textAlign = 'right'
  ctx.fillText(T('Ziel: {goal} ml', { goal: formatInteger(goal) }), width - padding.right, Math.max(10, goalY - 10))
}

// ----------------------------------------------------------------- Einheiten

function bindUnits() {
  document.querySelectorAll('#unitModes button').forEach(button => {
    button.addEventListener('click', () => {
      unitMode = button.dataset.mode
      document.querySelectorAll('#unitModes button').forEach(item => {
        item.classList.toggle('active', item === button)
      })
      renderUnitMode()
    })
  })

  $('unitInput').addEventListener('input', computeUnits)
  $('unitReset').addEventListener('click', () => {
    $('unitInput').value = ''
    computeUnits()
  })

  renderUnitMode()
}

function renderUnitMode() {
  const mode = UNIT_MODES[unitMode]
  $('unitFieldLabel').textContent = T(mode.field)
  $('unitSuffix').textContent = mode.suffix
  computeUnits()
}

function computeUnits() {
  const mode = UNIT_MODES[unitMode]
  const value = parseDecimal($('unitInput').value)
  const result = $('unitResult')

  if (value === null) {
    result.textContent = '—'
    result.classList.add('empty')
    $('unitResultSub').textContent = T('Wert eingeben')
    return
  }

  result.textContent = formatDecimal(mode.convert(value))
  result.classList.remove('empty')
  $('unitResultSub').textContent = T('Ergebnis in {unit}', { unit: mode.result })
}

// -------------------------------------------------------------- Downloadzeit

function bindDownload() {
  document.querySelectorAll('#speedUnits button').forEach(button => {
    button.addEventListener('click', () => {
      speedUnit = button.dataset.unit
      document.querySelectorAll('#speedUnits button').forEach(item => {
        item.classList.toggle('active', item === button)
      })
      $('speedSuffix').textContent = speedUnit === 'mbit' ? 'Mbit/s' : 'MB/s'
      computeDownload()
    })
  })

  $('downloadSize').addEventListener('input', computeDownload)
  $('downloadSpeed').addEventListener('input', computeDownload)
  $('downloadReset').addEventListener('click', () => {
    $('downloadSize').value = ''
    $('downloadSpeed').value = ''
    computeDownload()
  })

  computeDownload()
}

function computeDownload() {
  const size = parseDecimal($('downloadSize').value)
  const speed = parseDecimal($('downloadSpeed').value)
  const result = $('downloadResult')

  if (size === null || speed === null || speed <= 0) {
    result.textContent = '—'
    result.classList.add('empty')
    $('downloadResultSub').textContent = T('Dateigröße und Geschwindigkeit eingeben')
    return
  }

  const sizeInMB = size * 1000
  const speedInMBPerSecond = speed * (speedUnit === 'mbit' ? 1 / 8 : 1)
  const seconds = sizeInMB / speedInMBPerSecond

  result.textContent = formatDuration(seconds)
  result.classList.remove('empty')
  $('downloadResultSub').textContent = T('Berechnet ohne zusätzliche Verzögerungen')
}

// ------------------------------------------------------------ Stromverbrauch

function bindEnergy() {
  for (const id of ['energyPower', 'energyDuration', 'energyPrice']) {
    $(id).addEventListener('input', computeEnergy)
  }
  $('energyReset').addEventListener('click', () => {
    $('energyPower').value = ''
    $('energyDuration').value = ''
    $('energyPrice').value = ''
    computeEnergy()
  })
  computeEnergy()
}

function computeEnergy() {
  const power = parseDecimal($('energyPower').value)
  const hours = parseDecimal($('energyDuration').value)
  const price = parseDecimal($('energyPrice').value)
  const result = $('energyResult')

  if (power === null || hours === null) {
    result.textContent = '—'
    result.classList.add('empty')
    $('energyCost').textContent = T('Kosten: Kein Strompreis angegeben')
    return
  }

  const energy = (power / 1000) * hours
  result.textContent = `${formatDecimal(energy)} kWh`
  result.classList.remove('empty')

  $('energyCost').textContent = price === null
    ? T('Kosten: Kein Strompreis angegeben')
    : T('Kosten: {cost}', { cost: formatCurrency(energy * price) })
}

// ---------------------------------------------------------------- Wake-on-LAN

function normalizeMacInput(text) {
  const raw = String(text || '').trim()
  if (raw === '' || !/^[0-9a-fA-F:.\-]+$/.test(raw)) return null
  const compact = raw.replace(/[:.\-]/g, '')
  if (!/^[0-9a-fA-F]{12}$/.test(compact)) return null
  const hasColon = raw.includes(':')
  const hasDash = raw.includes('-')
  const hasDot = raw.includes('.')
  if ([hasColon, hasDash, hasDot].filter(Boolean).length > 1) return null
  if (hasColon && !/^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$/.test(raw)) return null
  if (hasDash && !/^([0-9a-fA-F]{2}-){5}[0-9a-fA-F]{2}$/.test(raw)) return null
  if (hasDot && !/^([0-9a-fA-F]{4}\.){2}[0-9a-fA-F]{4}$/.test(raw)) return null
  const upper = compact.toUpperCase()
  return upper.match(/../g).join(':')
}

function isValidIpv4Input(text) {
  const raw = String(text || '').trim()
  const parts = raw.split('.')
  if (parts.length !== 4) return false
  return parts.every(part => /^(0|[1-9]\d{0,2})$/.test(part) && Number(part) >= 0 && Number(part) <= 255)
}

function bindWake() {
  $('openWakeAdd').addEventListener('click', openWakeAddModal)
  $('wakeAdd').addEventListener('click', addWakeDevice)
  $('wakeName').addEventListener('keydown', event => {
    if (event.key === 'Enter') addWakeDevice()
  })
  const macField = $('wakeMac')
  macField.addEventListener('input', () => {
    if (!MacInput) return
    const raw = macField.value
    const caret = macField.selectionStart ?? raw.length
    const result = MacInput.applyMacEdit(lastWakeMacValue, raw, caret)
    lastWakeMacValue = result.value
    if (macField.value !== result.value) macField.value = result.value
    macField.setSelectionRange(result.caret, result.caret)
  })
  macField.addEventListener('keydown', event => {
    if (event.key === 'Enter') addWakeDevice()
  })
  $('wakeBroadcast').addEventListener('keydown', event => {
    if (event.key === 'Enter') addWakeDevice()
  })
  $('wakeSshBroadcast').addEventListener('keydown', event => {
    if (event.key === 'Enter') saveWakeSsh()
  })
  $('wakeSshSave').addEventListener('click', saveWakeSsh)
  $('wakeSshAuth').addEventListener('change', updateWakeSshFields)
  $('wakeSshSystem').addEventListener('change', updateWakeSshCommand)
}

function openWakeAddModal() {
  $('wakeName').value = ''
  $('wakeMac').value = ''
  lastWakeMacValue = ''
  $('wakeBroadcast').value = ''
  showWakeError(null)
  openModal('wakeAddModal', $('openWakeAdd'))
}

function showWakeError(message) {
  const element = $('wakeError')
  element.textContent = message || ''
  element.hidden = !message
}

// Help popup for failed wake and shutdown actions.
const WAKE_HELP = {
  connection: {
    title: 'Verbindung fehlgeschlagen',
    body: 'Toolbox konnte das Gerät nicht erreichen.\n\nKurzchecks: Das Gerät ist an und nicht im Stand-by, es ist im selben Netzwerk, prüfe die IP mit ipconfig (Windows) oder ipconfig getifaddr en0 (Mac), und schalte ein VPN aus. Der SSH-Server muss auf dem richtigen Port laufen (meist Port 22).\n\nAuf Windows muss der OpenSSH-Server installiert und gestartet sein – der OpenSSH Authentication Agent oder Client reicht nicht. In PowerShell als Administrator:\nAdd-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0\nStart-Service sshd\nSet-Service -Name sshd -StartupType Automatic\nPrüfe danach in den Diensten, dass „OpenSSH SSH Server“ läuft, und erlaube Port 22 in der Firewall.\n\nAuf einem Mac „Remote Login“ in den Systemeinstellungen einschalten.',
  },
  refused: {
    title: 'Verbindung abgelehnt',
    body: 'Das Gerät hat geantwortet, aber die SSH-Verbindung auf diesem Port abgelehnt. Prüfe den Port (meist 22) und ob der SSH-Server läuft. Auf Windows den Dienst „OpenSSH-Server“ starten, auf einem Mac unter Freigaben „Remote Login“ einschalten.',
  },
  auth: {
    title: 'Anmeldung fehlgeschlagen',
    body: 'Benutzername oder Passwort bzw. Schlüssel sind falsch. Prüfe beides in den SSH-Einstellungen mit dem Zahnrad. Bei einem Schlüssel füge einen unverschlüsselten Ed25519-Schlüssel im OpenSSH-Format ein. Der Benutzer muss sich auf dem Gerät per SSH anmelden dürfen.',
  },
  command: {
    title: 'Befehl fehlgeschlagen',
    body: 'Die Anmeldung hat geklappt, aber der Befehl zum Herunterfahren ist fehlgeschlagen oder nicht erlaubt. Auf Mac und Linux den Befehl ohne Passwort erlauben, zum Beispiel mit einer Regel in /etc/sudoers.d (NOPASSWD). Auf einem Mac prüfen, ob Remote Login diesen Benutzer zulässt. Auf Windows ein Administratorkonto verwenden.',
  },
  general: {
    title: 'Aktion fehlgeschlagen',
    body: 'Prüfe die Geräte-Einstellungen und versuche es erneut. Zum Aufwecken muss das Gerät im selben Netzwerk sein und Wake-on-LAN eingeschaltet haben. Zum Herunterfahren prüfe mit dem Zahnrad die SSH-Einstellungen: Host/IP, Port, Benutzername und Passwort oder Schlüssel.',
  },
}

function wakeHelpTopic(error, detail) {
  if (error === 'auth' || error === 'missing-secret') return 'auth'
  if (error === 'command') return 'command'
  if (error === 'connect') {
    return /refused|econnrefused/i.test(String(detail || '')) ? 'refused' : 'connection'
  }
  return 'general'
}

function openWakeHelp(topic) {
  const help = WAKE_HELP[topic] || WAKE_HELP.general
  $('wakeHelpTitle').textContent = T(help.title)
  $('wakeHelpBody').textContent = T(help.body)
  openModal('wakeHelpModal', document.activeElement && document.activeElement.id ? document.activeElement : null)
}

function wakeErrorMessage(code) {
  if (code === 'name') return T('Gib einen Namen ein.')
  if (code === 'mac') return T('Gib eine gültige MAC-Adresse ein.')
  if (code === 'broadcast') return T('Gib eine gültige IPv4-Adresse als Broadcast-Adresse ein.')
  if (code === 'missing') return T('Gerät nicht gefunden.')
  return T('Magic Packet konnte nicht gesendet werden: {error}', { error: code || '' })
}

async function addWakeDevice() {
  const name = $('wakeName').value.trim()
  const macInput = $('wakeMac').value.trim()
  const broadcast = $('wakeBroadcast').value.trim()
  const mac = normalizeMacInput(macInput)

  if (name === '') return showWakeError(T('Gib einen Namen ein.'))
  if (!mac) return showWakeError(T('Gib eine gültige MAC-Adresse ein.'))
  if (broadcast !== '' && !isValidIpv4Input(broadcast)) {
    return showWakeError(T('Gib eine gültige IPv4-Adresse als Broadcast-Adresse ein.'))
  }

  try {
    const result = await api.wake.add({ name, mac, broadcast })
    if (!result || !result.ok) {
      showWakeError(wakeErrorMessage(result && result.error))
      return
    }
    $('wakeName').value = ''
    $('wakeMac').value = ''
    lastWakeMacValue = ''
    $('wakeBroadcast').value = ''
    showWakeError(null)
    closeModal('wakeAddModal')
    if (result.state) applyState(result.state)
  } catch (error) {
    console.error('Gerät konnte nicht gespeichert werden:', error)
    toast(T('Aktion fehlgeschlagen'))
  }
}

function actionButton(labelText, className, onClick) {
  const button = document.createElement('button')
  button.className = `btn wake-action ${className}`

  const label = document.createElement('span')
  label.className = 'wake-action-label'
  const labelText_ = document.createElement('span')
  labelText_.className = 'wake-action-label-text'
  labelText_.textContent = labelText
  label.append(labelText_)

  const spinner = document.createElement('span')
  spinner.className = 'wake-action-spinner'
  spinner.setAttribute('aria-hidden', 'true')

  const icon = document.createElement('span')
  icon.className = 'wake-action-icon'
  icon.setAttribute('aria-hidden', 'true')
  icon.innerHTML = ICONS.check

  button.append(label, spinner, icon)
  button.addEventListener('click', () => onClick(button))
  return button
}

function wakeActionButton(device) {
  return actionButton(T('Aufwecken'), 'primary', button => wakeDevice(device, button))
}

function shutdownActionButton(device, configured) {
  let confirmTimer = null
  let labelText = null
  let button = null

  const resetConfirm = () => {
    if (confirmTimer !== null) {
      clearTimeout(confirmTimer)
      confirmTimer = null
    }
    if (button && button.classList.contains('is-confirming')) {
      button.classList.remove('is-confirming')
      if (labelText) labelText.textContent = T('Herunterfahren')
    }
  }

  button = actionButton(T('Herunterfahren'), 'danger wake-shutdown', () => {
    if (!configured || shuttingDownId !== null) return
    if (button.classList.contains('is-confirming')) {
      resetConfirm()
      shutdownDevice(device, button)
      return
    }
    button.classList.add('is-confirming')
    if (labelText) labelText.textContent = T('Bestätigen')
    confirmTimer = setTimeout(resetConfirm, 2000)
  })
  labelText = button.querySelector('.wake-action-label-text')
  button._cancelConfirm = resetConfirm
  button.disabled = !configured
  button.title = configured
    ? T('Herunterfahren über SSH')
    : T('Für dieses Gerät zuerst den SSH-Zugang einrichten.')
  return button
}

function playActionWorking(button) {
  if (!button) return
  button.classList.remove('is-success', 'is-error')
  void button.offsetWidth
  button.classList.add('is-animating', 'is-working')
  button.setAttribute('aria-busy', 'true')
}

function playWakeAction(button, outcome) {
  if (!button) return

  const icon = button.querySelector('.wake-action-icon')
  if (icon) icon.innerHTML = outcome === 'success' ? ICONS.check : ICONS.cross

  button.classList.remove('is-working')
  button.classList.add('is-animating', outcome === 'success' ? 'is-success' : 'is-error')
  button.setAttribute('aria-busy', 'true')
  const duration = outcome === 'success' ? 1450 : 1000
  setTimeout(() => {
    button.classList.remove('is-animating', 'is-working', 'is-success', 'is-error')
    button.removeAttribute('aria-busy')
  }, duration)
}

async function wakeDevice(device, button) {
  try {
    const result = await api.wake.wake(device.id)
    if (result && result.ok) {
      playWakeAction(button, 'success')
      return
    }
    playWakeAction(button, 'error')
    toast(wakeErrorMessage(result && result.error), 'general')
  } catch (error) {
    console.error('Magic Packet konnte nicht gesendet werden:', error)
    playWakeAction(button, 'error')
    toast(T('Magic Packet konnte nicht gesendet werden: {error}', { error: String(error?.message || error) }), 'general')
  }
}

function wakeSshErrorMessage(code) {
  if (code === 'missing') return T('Gerät nicht gefunden.')
  if (code === 'host') return T('Gib einen Hostnamen oder eine IP-Adresse für SSH ein.')
  if (code === 'port') return T('Gib einen gültigen SSH-Port ein (1–65535).')
  if (code === 'username') return T('Gib einen Benutzernamen für SSH ein.')
  if (code === 'secret') return T('Gib ein Passwort oder einen SSH-Schlüssel ein.')
  if (code === 'key') return T('Füge einen unverschlüsselten Ed25519-Schlüssel im OpenSSH-Format ein (BEGIN OPENSSH PRIVATE KEY).')
  if (code === 'secrets-unavailable') return T('Das Passwort oder der Schlüssel konnte nicht verschlüsselt gespeichert werden.')
  return T('Aktion fehlgeschlagen')
}

function updateWakeSshFields() {
  const auth = $('wakeSshAuth').value
  $('wakeSshPasswordField').hidden = auth !== 'password'
  $('wakeSshKeyField').hidden = auth !== 'key'
  const device = state ? state.wakeDevices.find(item => item.id === wakeSshDeviceId) : null
  const saved = device && device.ssh && device.ssh.hasSecret && device.ssh.auth === auth
  const hint = $('wakeSshSecretHint')
  hint.hidden = !saved
  hint.textContent = saved ? T('Passwort oder Schlüssel ist bereits gespeichert. Feld leer lassen, um es zu behalten.') : ''
}

function updateWakeSshCommand() {
  const system = $('wakeSshSystem').value
  const commands = {
    macos: "osascript -e 'tell application \"System Events\" to shut down' || /usr/bin/sudo -n shutdown -h now",
    windows: 'shutdown /s /t 0',
    linux: '/usr/bin/sudo -n shutdown -h now || shutdown -h now',
  }
  $('wakeSshCommand').textContent = T('Befehl: {command}', { command: commands[system] || '' })
  const sudoers = T('Beispiel für eine Regel ohne Passwort in /etc/sudoers.d/toolbox: %admin ALL=(ALL) NOPASSWD: /usr/bin/shutdown -h now')
  const hints = {
    windows: T('Windows: Einstellungen → System → Optionale Features → Optionales Feature hinzufügen → OpenSSH-Server. Danach den Dienst in PowerShell (als Administrator) starten: Start-Service sshd'),
    macos: `${T('Mac: Systemeinstellungen → Allgemein → Freigaben → Remote Login. Erlaube in /etc/sudoers.d den Befehl zum Herunterfahren ohne Passwort, damit er ohne Abfrage läuft.')} ${sudoers}`,
    linux: `${T('Linux: SSH-Server installieren und starten (zum Beispiel: sudo apt install openssh-server). Erlaube in /etc/sudoers.d den Befehl zum Herunterfahren ohne Passwort.')} ${sudoers}`,
  }
  const hint = $('wakeSshSystemHint')
  if (hint) hint.textContent = hints[system] || hints.windows
}

function openWakeSshModal(device, opener) {
  wakeSshDeviceId = device.id
  const ssh = device.ssh || {}
  $('wakeSshSubtitle').textContent = device.name
  $('wakeSshBroadcast').value = device.broadcastAddress || '255.255.255.255'
  $('wakeSshSystem').value = ssh.system || 'windows'
  $('wakeSshHost').value = ssh.host || ''
  $('wakeSshPort').value = String(ssh.port || 22)
  $('wakeSshUser').value = ssh.username || ''
  $('wakeSshAuth').value = ssh.auth || 'password'
  $('wakeSshPassword').value = ''
  $('wakeSshKey').value = ''
  $('wakeSshError').hidden = true
  updateWakeSshFields()
  updateWakeSshCommand()
  openModal('wakeSshModal', opener || null)
  if (ssh.host) {
    requestAnimationFrame(() => {
      const target = ssh.auth === 'key' ? $('wakeSshKey') : $('wakeSshPassword')
      target.focus()
    })
  }
}

async function saveWakeSsh() {
  if (!wakeSshDeviceId) return
  const broadcast = $('wakeSshBroadcast').value.trim()
  if (broadcast !== '' && !isValidIpv4Input(broadcast)) {
    showWakeSshError(T('Gib eine gültige IPv4-Adresse als Broadcast-Adresse ein.'))
    return
  }
  const auth = $('wakeSshAuth').value
  const host = $('wakeSshHost').value.trim()
  const username = $('wakeSshUser').value.trim()
  const secret = auth === 'key' ? $('wakeSshKey').value : $('wakeSshPassword').value
  const device = state ? state.wakeDevices.find(item => item.id === wakeSshDeviceId) : null
  const hasSshInput = Boolean(device && device.ssh) || host !== '' || username !== '' || secret.trim() !== ''
  const config = {
    host,
    port: Number($('wakeSshPort').value.trim() || 22),
    username,
    system: $('wakeSshSystem').value,
    auth,
    secret,
  }
  try {
    const broadcastResult = await api.wake.setBroadcast(wakeSshDeviceId, broadcast)
    if (!broadcastResult || !broadcastResult.ok) {
      showWakeSshError(wakeErrorMessage(broadcastResult && broadcastResult.error))
      return
    }
    if (hasSshInput) {
      const result = await api.wake.setSsh(wakeSshDeviceId, config)
      if (!result || !result.ok) {
        showWakeSshError(wakeSshErrorMessage(result && result.error))
        return
      }
    }
    closeModal('wakeSshModal')
    await refresh()
  } catch (error) {
    console.error('Geräte-Einstellungen konnten nicht gespeichert werden:', error)
    showWakeSshError(T('Aktion fehlgeschlagen'))
  }
}

function showWakeSshError(message) {
  const element = $('wakeSshError')
  element.textContent = message || ''
  element.hidden = !message
}

function shutdownErrorMessage(result, error) {
  const code = result && result.error
  const detail = (result && result.detail) || String(error?.message || error || '')
  if (code === 'not-configured') return T('Für dieses Gerät ist kein SSH-Zugang eingerichtet.')
  if (code === 'missing-secret') return T('Das gespeicherte Passwort oder der Schlüssel fehlt. Gib es in den SSH-Einstellungen erneut ein.')
  if (code === 'missing') return T('Gerät nicht gefunden.')
  if (code === 'auth') return T('SSH-Login auf {host} fehlgeschlagen: {detail}', { host: result.host || '', detail })
  if (code === 'command') return T('Der Befehl zum Herunterfahren auf {host} ist fehlgeschlagen: {detail}', { host: result.host || '', detail })
  return T('Verbindung zu {host} über Port {port} fehlgeschlagen: {detail}', {
    host: (result && result.host) || '',
    port: (result && result.port) || '',
    detail: detail || T('Unbekannter Fehler'),
  })
}

async function shutdownDevice(device, button) {
  if (shuttingDownId !== null) return
  shuttingDownId = device.id
  playActionWorking(button)
  try {
    const result = await api.wake.shutdown(device.id)
    if (result && result.ok) {
      playWakeAction(button, 'success')
    } else {
      if (result && result.error === 'auth') result.host = device.ssh?.host || ''
      if (result && result.error === 'command') result.host = device.ssh?.host || ''
      if (result && result.error === 'connect') {
        result.host = device.ssh?.host || ''
        result.port = device.ssh?.port || ''
      }
      playWakeAction(button, 'error')
      toast(shutdownErrorMessage(result), wakeHelpTopic(result && result.error, result && result.detail))
    }
  } catch (error) {
    console.error('Gerät konnte nicht heruntergefahren werden:', error)
    playWakeAction(button, 'error')
    toast(shutdownErrorMessage(null, error), 'connection')
  }
  shuttingDownId = null
}

function renderWake() {
  if (!state) return
  const devices = Array.isArray(state.wakeDevices) ? state.wakeDevices : []
  const list = $('wakeList')
  for (const old of list.querySelectorAll('.wake-shutdown')) old._cancelConfirm?.()
  list.replaceChildren()

  if (devices.length === 0) {
    const empty = document.createElement('div')
    empty.className = 'saved-empty'
    const icon = document.createElement('span')
    icon.innerHTML = ICONS.power
    const title = document.createElement('strong')
    title.textContent = T('Noch keine Geräte')
    const hint = document.createElement('small')
    hint.textContent = T('Füge ein Gerät mit seiner MAC-Adresse hinzu, um es aufzuwecken.')
    empty.append(icon, title, hint)
    list.append(empty)
    return
  }

  for (const device of devices) {
    const row = document.createElement('div')
    row.className = 'saved-row wake-row'

    const copy = document.createElement('div')
    copy.className = 'saved-copy'

    const name = document.createElement('span')
    name.className = 'saved-name'
    name.textContent = device.name

    const meta = document.createElement('span')
    meta.className = 'wake-meta'
    meta.textContent = `${device.macAddress} · ${device.broadcastAddress}`

    copy.append(name, meta)

    const wake = wakeActionButton(device)

    const configured = Boolean(device.ssh && device.ssh.hasSecret)
    const shutdown = shutdownActionButton(device, configured)

    const ssh = document.createElement('button')
    ssh.className = 'saved-delete wake-ssh-button'
    ssh.title = T('SSH-Zugang')
    ssh.setAttribute('aria-label', T('SSH-Zugang'))
    ssh.innerHTML = ICONS.gear
    ssh.addEventListener('click', event => {
      event.stopPropagation()
      openWakeSshModal(device, ssh)
    })

    const remove = document.createElement('button')
    remove.className = 'saved-delete'
    remove.title = T('Löschen')
    remove.setAttribute('aria-label', T('Löschen'))
    remove.innerHTML = ICONS.trash
    remove.addEventListener('click', event => {
      event.stopPropagation()
      run(api.wake.remove(device.id))
    })

    row.append(copy, wake, shutdown, ssh, remove)
    list.append(row)
  }
}

// ------------------------------------------------------------------ Counter

function bindCounter() {
  $('counterPlus').addEventListener('click', () => run(api.counter.increment()))
  $('counterMinus').addEventListener('click', () => run(api.counter.decrement()))
  $('counterReset').addEventListener('click', () => run(api.counter.reset()))
  $('counterUndo').addEventListener('click', () => run(api.counter.undo()))
  $('rateDown').addEventListener('click', () => {
    if (state) run(api.counter.setRate(state.counter.rate - 1))
  })
  $('rateUp').addEventListener('click', () => {
    if (state) run(api.counter.setRate(state.counter.rate + 1))
  })
  $('autoToggle').addEventListener('click', () => run(api.counter.toggleAuto()))
  $('saveCounter').addEventListener('click', openSaveModal)
}

function renderCounter() {
  if (!state) return
  const counter = state.counter

  renderCounterValue()
  $('autoBadge').hidden = !counter.autoRunning
  $('autoRate').textContent = T('{rate}× pro Sekunde', { rate: counter.rate })
  $('rateDown').disabled = counter.rate <= 1
  $('rateUp').disabled = counter.rate >= 100

  const toggle = $('autoToggle')
  toggle.className = counter.autoRunning ? 'btn danger' : 'btn primary'
  toggle.innerHTML = `${counter.autoRunning ? ICONS.stop : ICONS.play}${counter.autoRunning ? T('Stopp') : T('Start')}`

  renderSavedCounters(counter.savedCounters)
}

function renderCounterValue() {
  if (!state) return
  $('counterValue').textContent = formatInteger(state.counter.count)
}

function renderSavedCounters(counters) {
  const list = $('savedList')
  list.replaceChildren()

  if (counters.length === 0) {
    const empty = document.createElement('div')
    empty.className = 'saved-empty'
    empty.innerHTML = `${ICONS.bookmark}<strong>${T('Noch nichts gespeichert')}</strong><small>${T('Speichere den aktuellen Stand über das Lesezeichen oben.')}</small>`
    list.append(empty)
    return
  }

  for (const item of counters) {
    const row = document.createElement('div')
    row.className = 'saved-row'
    row.title = T('Stand laden')

    const copy = document.createElement('div')
    copy.className = 'saved-copy'

    const name = document.createElement('span')
    name.className = 'saved-name'
    name.textContent = item.name

    const date = document.createElement('span')
    date.className = 'saved-date'
    date.textContent = formatSavedDate(item.date)

    copy.append(name, date)

    const value = document.createElement('span')
    value.className = 'saved-value'
    value.textContent = formatInteger(item.value)

    const remove = document.createElement('button')
    remove.className = 'saved-delete'
    remove.title = T('Stand löschen')
    remove.setAttribute('aria-label', T('Stand löschen'))
    remove.innerHTML = ICONS.trash
    remove.addEventListener('click', event => {
      event.stopPropagation()
      run(api.counter.remove(item.id))
    })

    row.append(copy, value, remove)
    row.addEventListener('click', () => run(api.counter.load(item.id)))
    list.append(row)
  }
}

// ------------------------------------------------------------------ Einstellungen

function bindSettings() {
  $('languageSelect').addEventListener('change', event => {
    const value = event.target.value
    if (!I18N || !I18N.setLocalePreference(value)) {
      event.target.value = I18N ? I18N.preference : 'system'
      toast(T('Sprache konnte nicht gespeichert werden.'))
      return
    }

    if (api && typeof api.reload === 'function') {
      api.reload()
    } else {
      window.location.reload()
    }
  })

  $('openSettings').addEventListener('click', openSettings)
  $('syncChip').addEventListener('click', openSettings)
  $('settingsDone').addEventListener('click', () => closeModal('settingsModal'))

  document.querySelectorAll('.stepper button').forEach(button => {
    button.addEventListener('click', () => {
      changeSize(button.dataset.size, Number(button.dataset.step))
    })
  })

  $('syncToggle').addEventListener('change', async event => {
    const enabled = event.target.checked
    await run(api.sync.setEnabled(enabled))
    toast(enabled ? T('Sync im WLAN eingeschaltet') : T('Sync im WLAN ausgeschaltet'))
  })

  $('syncName').addEventListener('input', event => scheduleSyncName(event.target.value))
  $('syncName').addEventListener('change', event => scheduleSyncName(event.target.value, 0))

  $('syncNow').addEventListener('click', async () => {
    await run(api.sync.syncNow())
    toast(T('Suche nach Geräten im WLAN…'))
  })

  $('resetWater').addEventListener('click', async () => {
    await run(api.water.reset())
    toast(T('Heutige Trinkmenge zurückgesetzt'))
  })
}

function bindUpdates() {
  $('autoUpdateToggle').addEventListener('change', event => {
    const enabled = event.target.checked
    runUpdate(api.update.setAutomatic(enabled))
    toast(enabled ? T('Automatische Update-Prüfung eingeschaltet') : T('Automatische Update-Prüfung ausgeschaltet'))
  })

  $('checkUpdates').addEventListener('click', () => {
    if (updateState && updateState.update) {
      openModal('updateModal', $('checkUpdates'))
      return
    }
    runUpdate(api.update.check())
  })

  $('updateLater').addEventListener('click', () => closeModal('updateModal'))
  $('updateInstall').addEventListener('click', () => runUpdate(api.update.install()))
}

function openSettings() {
  settingsOpen = true
  renderSettings()
  openModal('settingsModal', $('openSettings'))
}

function renderSettings() {
  if (!state) return
  renderSettingsValues()
  if (I18N) $('languageSelect').value = I18N.preference
  $('settingsSubtitle').textContent = T(
    updateState && updateState.storeManaged
      ? 'Wasser, Netzwerk und Anzeige'
      : 'Wasser, Netzwerk, Updates und Anzeige'
  )

  const sync = state.sync
  $('syncToggle').checked = Boolean(sync.enabled)

  // Do not overwrite while typing; the name is saved debounced.
  const nameInput = $('syncName')
  if (document.activeElement !== nameInput) nameInput.value = sync.syncName || ''

  $('syncStatus').textContent = syncStatusText(sync)
  $('syncDeviceName').textContent = sync.deviceName || T('Windows-PC')
  $('syncNow').disabled = !sync.enabled || !String(sync.syncName || '').trim()

  const error = $('syncError')
  error.hidden = !sync.discoveryError
  error.textContent = translateBackendMessage(sync.discoveryError)

  const peers = $('peerList')
  peers.replaceChildren()
  if (!sync.enabled) {
    const hint = document.createElement('div')
    hint.className = 'hint'
    hint.textContent = T('Der Abgleich ist ausgeschaltet.')
    peers.append(hint)
  } else if (sync.peers.length === 0) {
    const hint = document.createElement('div')
    hint.className = 'hint'
    hint.textContent = T('Noch kein Gerät verbunden. Öffne Toolbox auf einem Gerät mit demselben Namen im selben WLAN.')
    peers.append(hint)
  } else {
    for (const peer of sync.peers) {
      const row = document.createElement('div')
      row.className = 'peer'
      const dot = document.createElement('span')
      dot.className = 'peer-dot'
      const name = document.createElement('span')
      name.textContent = peer.name || T('Device')
      row.append(dot, name)
      peers.append(row)
    }
  }

  $('versionText').textContent = T('Version {version}', { version: state.version || '' })
  renderUpdateSection()
}

function renderSettingsValues() {
  if (!state) return
  $('settingGlass').textContent = `${formatInteger(state.water.glass)} ml`
  $('settingBottle').textContent = `${formatInteger(state.water.bottle)} ml`
  $('settingGoal').textContent = `${formatInteger(state.water.goal)} ml`
}

function changeSize(field, delta) {
  if (!state || !SIZE_LIMITS[field]) return
  const limits = SIZE_LIMITS[field]
  const current = sizeDraft[field] ?? state.water[field]
  const next = Math.min(limits.max, Math.max(limits.min, current + delta))

  sizeDraft[field] = next
  state.water[field] = next
  renderSettingsValues()
  if (activeTab === 'today') renderToday()

  clearTimeout(sizeTimer)
  sizeTimer = setTimeout(flushSizeDraft, 220)
}

function flushSizeDraft() {
  clearTimeout(sizeTimer)
  sizeTimer = null
  if (!state || Object.keys(sizeDraft).length === 0) return

  const sizes = {
    glass: state.water.glass,
    bottle: state.water.bottle,
    goal: state.water.goal,
  }
  sizeDraft = {}
  run(api.water.setSizes(sizes))
}

function scheduleSyncName(value, delay = 400) {
  pendingSyncName = value
  clearTimeout(syncNameTimer)
  syncNameTimer = setTimeout(flushSyncName, delay)
}

function flushSyncName() {
  clearTimeout(syncNameTimer)
  syncNameTimer = null
  if (pendingSyncName === null) return
  const name = pendingSyncName
  pendingSyncName = null
  run(api.sync.setName(name))
}

function syncStatusText(sync) {
  if (!sync.enabled) return T('Aus')
  if (!String(sync.syncName || '').trim()) return T('Name fehlt')
  if (sync.peerCount === 1) return T('Verbunden mit 1 Gerät')
  if (sync.peerCount > 1) return T('Verbunden mit {count} Geräten', { count: sync.peerCount })
  if (sync.discoveryError) return T('Netzwerk-Problem')
  if (sync.lastSync) return T('Zuletzt {time}', { time: formatTime(sync.lastSync) })
  return sync.isSearching ? T('Suche im WLAN…') : T('Kein Gerät gefunden')
}

function translateBackendMessage(message) {
  if (!message) return ''
  const prefixes = [
    'Netzwerk-Port:',
    'Bonjour:',
    'Bonjour konnte nicht gestartet werden:',
    'Suche im WLAN fehlgeschlagen:',
    'Ankündigung im WLAN:',
    'Ankündigung im WLAN fehlgeschlagen:',
    'Die Update-Prüfung ist nur in der installierten App verfügbar.',
    'Das Update kann nur in der installierten App installiert werden.',
    'Die Update-Prüfung ist fehlgeschlagen. Bitte später erneut versuchen.',
    'Das Update konnte nicht installiert werden. Bitte später erneut versuchen.',
  ]
  for (const prefix of prefixes) {
    if (message.startsWith(prefix)) {
      return T(prefix) + message.slice(prefix.length)
    }
  }
  return message
}

function renderSyncChip() {
  if (!state) return
  const sync = state.sync

  $('syncChipTitle').textContent = sync.enabled ? T('Sync im WLAN') : T('Sync aus')
  $('syncChipSub').textContent = syncStatusText(sync)

  const dot = $('syncDot')
  dot.classList.toggle('online', sync.enabled && sync.peerCount > 0)
  dot.classList.toggle('searching', sync.enabled && sync.peerCount === 0)
  dot.classList.toggle('off', !sync.enabled)
}

// -------------------------------------------------------------------- Modals

function bindModals() {
  document.querySelectorAll('[data-close]').forEach(button => {
    button.addEventListener('click', () => closeModal(button.dataset.close))
  })

  document.querySelectorAll('.overlay').forEach(overlay => {
    overlay.addEventListener('mousedown', event => {
      if (event.target === overlay) closeModal(overlay.id)
    })
  })

  $('amountInput').addEventListener('input', validateAmount)
  $('amountInput').addEventListener('keydown', event => {
    if (event.key === 'Enter') {
      event.preventDefault()
      saveAmount()
    }
  })
  $('amountSave').addEventListener('click', saveAmount)

  $('saveNameInput').addEventListener('keydown', event => {
    if (event.key === 'Enter') {
      event.preventDefault()
      saveCounterStand()
    }
  })
  $('saveConfirm').addEventListener('click', saveCounterStand)
}

function openModal(id, opener = null) {
  const overlay = $(id)
  if (!overlay) return
  overlay.hidden = false
  overlay.dataset.opener = opener && opener.id ? opener.id : ''

  const focusTarget = overlay.querySelector('input:not([type="checkbox"]):not([type="radio"])')
    || overlay.querySelector('.modal-foot .btn.primary')
    || overlay.querySelector('button')
  if (focusTarget) {
    requestAnimationFrame(() => {
      focusTarget.focus()
      if (typeof focusTarget.select === 'function') focusTarget.select()
    })
  }
}

function closeModal(id) {
  const overlay = $(id)
  if (!overlay || overlay.hidden) return
  overlay.hidden = true

  if (id === 'settingsModal') {
    settingsOpen = false
    flushSizeDraft()
    flushSyncName()
  }

  if (id === 'amountModal') {
    $('amountInput').value = ''
    amountValue = null
  }
  if (id === 'saveModal') $('saveNameInput').value = ''
  if (id === 'wakeAddModal') {
    $('wakeName').value = ''
    $('wakeMac').value = ''
    lastWakeMacValue = ''
    $('wakeBroadcast').value = ''
    showWakeError(null)
  }

  const opener = overlay.dataset.opener ? $(overlay.dataset.opener) : null
  if (opener) opener.focus()
}

function closeTopModal() {
  const ids = ['settingsModal', 'amountModal', 'saveModal', 'updateModal', 'wakeAddModal', 'wakeSshModal', 'wakeHelpModal']
  for (const id of [...ids].reverse()) {
    if (!$(id).hidden) {
      closeModal(id)
      return true
    }
  }
  return false
}

// Eigene Menge

function buildAmountPresets() {
  const grid = $('amountPresets')
  const presets = [100, 150, 200, 250, 330, 500, 750, 1000]

  for (const preset of presets) {
    const button = document.createElement('button')
    button.type = 'button'
    button.textContent = `${preset} ml`
    button.addEventListener('click', () => {
      $('amountInput').value = String(preset)
      validateAmount()
      $('amountSave').disabled = false
    })
    grid.append(button)
  }
}

function openAmountModal() {
  amountValue = null
  $('amountInput').value = ''
  $('amountError').hidden = true
  $('amountInput').classList.remove('invalid')
  $('amountSave').disabled = true
  openModal('amountModal', $('addCustom'))
}

function validateAmount() {
  const value = parseInteger($('amountInput').value)
  const valid = value !== null && value >= 1 && value <= 10000

  amountValue = valid ? value : null
  $('amountSave').disabled = !valid
  $('amountError').hidden = valid || $('amountInput').value.trim() === ''
  $('amountInput').classList.toggle('invalid', !valid && $('amountInput').value.trim() !== '')
}

function saveAmount() {
  if (amountValue === null) {
    validateAmount()
    return
  }
  closeModal('amountModal')
  run(api.water.add(amountValue))
}

// Stand speichern

function openSaveModal() {
  if (!state) return
  $('saveSubtitle').textContent = T('Aktueller Stand: {count}', {
    count: formatInteger(state.counter.count),
  })
  $('saveNameInput').value = ''
  openModal('saveModal', $('saveCounter'))
}

function saveCounterStand() {
  const name = $('saveNameInput').value
  closeModal('saveModal')
  run(api.counter.save(name))
}

// ---------------------------------------------------------------- Tastatur

function bindKeyboard() {
  document.addEventListener('keydown', event => {
    if (event.key === 'Escape') {
      if (closeTopModal()) event.preventDefault()
      return
    }

    if (!event.ctrlKey || event.shiftKey || event.altKey || event.metaKey) return

    if (event.key >= '1' && event.key <= '7') {
      const tab = TAB_ORDER[Number(event.key) - 1]
      if (tab) {
        event.preventDefault()
        setTab(tab)
      }
    }

    if (event.key === ',') {
      event.preventDefault()
      if (!settingsOpen) openSettings()
    }
  })
}

// -------------------------------------------------------------------- Updates

async function refreshUpdate() {
  try {
    const next = await api.update.getState()
    if (next) applyUpdateState(next)
  } catch (error) {
    console.error('Update-Status konnte nicht geladen werden:', error)
  }
}

function applyUpdateState(next) {
  updateState = next
  renderUpdateSection()
  renderUpdateModal()

  if (!next.update) {
    if (!$('updateModal').hidden) closeModal('updateModal')
    return
  }

  // Open automatically only once per found version; "Later" stays effective that way.
  if (next.update.version !== promptedUpdateVersion) {
    promptedUpdateVersion = next.update.version
    if ($('updateModal').hidden) openModal('updateModal', $('checkUpdates'))
  }
}

function renderUpdateSection() {
  if (!updateState) return

  const card = $('updateCard')

  // In the Store build the Microsoft Store updates the app, so the whole
  // Updates section is removed from Settings instead of only being hidden.
  if (updateState.storeManaged) {
    if (card) card.remove()
    return
  }

  // The markup starts hidden so the card never flashes before the update
  // state is known; the regular build shows it here.
  if (card) card.hidden = false

  const toggle = $('autoUpdateToggle')
  toggle.checked = Boolean(updateState.automaticChecks)
  toggle.disabled = Boolean(updateState.installing)

  $('updateStatus').textContent = updateStatusText()

  const error = $('updateError')
  error.hidden = !updateState.error
  error.textContent = translateBackendMessage(updateState.error)

  const button = $('checkUpdates')
  button.textContent = updateState.update
    ? T('Update {version} installieren', { version: updateState.update.version })
    : T('Jetzt nach Updates suchen')
  button.disabled = Boolean(updateState.checking || updateState.installing)
}

function updateStatusText() {
  if (updateState.installing) {
    return typeof updateState.progress === 'number'
      ? T('Wird geladen … {percent} %', { percent: Math.round(updateState.progress * 100) })
      : T('Wird installiert…')
  }
  if (updateState.checking) return T('Suche nach Updates…')
  if (updateState.update) return T('Version {version} verfügbar', { version: updateState.update.version })
  if (updateState.error) return T('Prüfung fehlgeschlagen')
  if (updateState.upToDate) return T('Aktuell (Version {version})', { version: updateState.currentVersion })
  return T('Version {version}', { version: updateState.currentVersion })
}

function renderUpdateModal() {
  const update = updateState && updateState.update
  if (!update) return

  $('updateSubtitle').textContent = T('Version {version} ist verfügbar – du benutzt {current}.', {
    version: update.version,
    current: updateState.currentVersion,
  })
  $('updateNotes').textContent = (update.notes || '').trim() || T('Keine Versionshinweise angegeben.')

  const error = $('updateInstallError')
  error.hidden = !updateState.error
  error.textContent = translateBackendMessage(updateState.error)

  const installing = Boolean(updateState.installing)
  $('updateLater').disabled = installing
  $('updateInstall').hidden = installing
  $('updateProgress').hidden = !installing

  if (!installing) return

  const percent = typeof updateState.progress === 'number'
    ? Math.round(updateState.progress * 100)
    : 100
  $('updateProgressBar').style.width = `${percent}%`
  $('updateProgressText').textContent = percent < 100
    ? T('Wird geladen … {percent} %', { percent })
    : T('Wird installiert…')
}

async function runUpdate(promise) {
  try {
    const next = await promise
    if (next) applyUpdateState(next)
  } catch (error) {
    console.error('Update-Aktion fehlgeschlagen:', error)
    toast(T('Update-Aktion fehlgeschlagen'))
  }
}

// ------------------------------------------------------------------ Helfer

async function run(promise) {
  try {
    const payload = await promise
    if (payload) applyState(payload)
  } catch (error) {
    console.error('Aktion fehlgeschlagen:', error)
    toast(T('Aktion fehlgeschlagen'))
  }
}

function toast(message, helpTopic = null) {
  const element = $('toast')
  if (!element) return
  element.replaceChildren()

  const text = document.createElement('span')
  text.textContent = message
  element.append(text)

  if (helpTopic) {
    const info = document.createElement('button')
    info.type = 'button'
    info.className = 'toast-info'
    info.title = T('Info')
    info.setAttribute('aria-label', T('Info'))
    info.innerHTML = ICONS.info
    info.addEventListener('click', () => {
      element.hidden = true
      openWakeHelp(helpTopic)
    })
    element.append(info)
  }

  element.hidden = false
  clearTimeout(toastTimer)
  toastTimer = setTimeout(() => {
    element.hidden = true
  }, helpTopic ? 9000 : 2800)
}

function parseDecimal(text) {
  let cleaned = String(text).trim().replace(/\s/g, '')
  if (cleaned === '') return null
  const lastComma = cleaned.lastIndexOf(',')
  const lastDot = cleaned.lastIndexOf('.')
  if (lastComma >= 0 && lastDot >= 0) {
    const decimal = lastComma > lastDot ? ',' : '.'
    const group = decimal === ',' ? '.' : ','
    cleaned = cleaned.split(group).join('').replace(decimal, '.')
  } else if (lastComma >= 0) {
    if (language === 'en' && /^\d{1,3}(,\d{3})+$/.test(cleaned)) {
      cleaned = cleaned.replace(/,/g, '')
    } else {
      cleaned = cleaned.replace(/,/g, '.')
    }
  } else if (lastDot >= 0 && language === 'de' && /^\d{1,3}(\.\d{3})+$/.test(cleaned)) {
    // Deutsche Tausendertrennung: 1.000 = eintausend.
    cleaned = cleaned.replace(/\./g, '')
  }
  const value = Number(cleaned)
  return Number.isFinite(value) ? value : null
}

function parseInteger(text) {
  const value = parseDecimal(text)
  if (value === null || !Number.isInteger(value)) return null
  return value
}

function formatInteger(value) {
  return Math.round(Number(value) || 0).toLocaleString(localeTag)
}

function formatDecimal(value) {
  if (!Number.isFinite(value)) return '—'
  return new Intl.NumberFormat(localeTag, { maximumFractionDigits: 3 }).format(value)
}

function formatCurrency(value) {
  return new Intl.NumberFormat(localeTag, { style: 'currency', currency: 'EUR' }).format(value)
}

function formatTime(timestamp) {
  return new Date(timestamp).toLocaleTimeString(localeTag, { hour: '2-digit', minute: '2-digit' })
}

function formatDayLabel(day) {
  const date = new Date(`${day}T12:00:00`)
  if (Number.isNaN(date.getTime())) return day
  return date.toLocaleDateString(localeTag, { weekday: 'short', day: '2-digit', month: 'short' })
}

function formatShortDate(day) {
  const date = new Date(`${day}T12:00:00`)
  if (Number.isNaN(date.getTime())) return day
  return new Intl.DateTimeFormat(localeTag, { day: '2-digit', month: '2-digit' }).format(date)
}

function formatSavedDate(appleSeconds) {
  const date = new Date((Number(appleSeconds) + APPLE_EPOCH_OFFSET_SECONDS) * 1000)
  if (Number.isNaN(date.getTime())) return ''
  return date.toLocaleString(localeTag, {
    day: '2-digit',
    month: '2-digit',
    year: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
  })
}

function formatDuration(seconds) {
  const total = Math.max(0, Math.round(seconds))
  const hours = Math.floor(total / 3600)
  const minutes = Math.floor((total % 3600) / 60)
  const remaining = total % 60

  if (hours > 0) return `${hours} ${T('Std.')} ${minutes} ${T('Min.')} ${remaining} ${T('Sek.')}`
  if (minutes > 0) return `${minutes} ${T('Min.')} ${remaining} ${T('Sek.')}`
  return `${remaining} ${T('Sek.')}`
}

// Refresh the canvas colors when switching light/dark.
window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => {
  if (activeTab === 'history') drawChart()
})

window.addEventListener('resize', () => {
  if (activeTab === 'history') drawChart()
})
