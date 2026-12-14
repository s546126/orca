import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { readFileSync, readdirSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = join(dirname(fileURLToPath(import.meta.url)), '..')
const repo = join(root, '..', '..')

function readJson(relative) {
  return JSON.parse(readFileSync(join(root, relative), 'utf8'))
}

function clamp(value, lower, upper) {
  return Math.min(upper, Math.max(lower, value))
}

function shellFrames(input, metrics) {
  const width = Math.max(0, input.width)
  const height = Math.max(0, input.height)
  const titlebarHeight = Math.min(metrics.titlebarHeight, height)
  const statusHeight = input.statusBar
    ? Math.min(metrics.statusBarHeight, Math.max(0, height - titlebarHeight))
    : 0
  const bodyY = titlebarHeight
  const bodyHeight = Math.max(0, height - titlebarHeight - statusHeight)
  const railWidth = input.appRailWidth > 0 ? metrics.appRailWidth : 0
  const sidebarWidth = input.sidebarOpen
    ? clamp(input.sidebarWidth, metrics.sidebarMinWidth, metrics.sidebarMaxWidth)
    : 0
  const left = railWidth + sidebarWidth
  const requestedRight = input.rightOpen
    ? clamp(input.rightWidth, metrics.rightSidebarMinWidth, metrics.rightSidebarMaxWidth)
    : 0
  const maxRight = Math.max(0, width - left - metrics.minNonSidebarArea)
  let rightWidth = Math.min(requestedRight, maxRight)
  if (rightWidth < metrics.rightSidebarMinWidth) {
    rightWidth = 0
  }
  const mainWidth = Math.max(0, width - left - rightWidth)
  const inset = metrics.shellCardInset
  const cardWidth = Math.max(0, mainWidth - inset * 2)
  const cardHeight = Math.max(0, bodyHeight - inset * 2)
  const cardX = left + (cardWidth === 0 ? 0 : inset)
  const cardY = bodyY + (cardHeight === 0 ? 0 : inset)
  const tabHeight = Math.min(metrics.tabRowHeight, cardHeight)
  const composerHeight = Math.min(metrics.composerHeight, Math.max(0, cardHeight - tabHeight))
  let terminalHeight = input.terminalOpen
    ? clamp(input.terminalHeight, metrics.terminalMinHeight, metrics.terminalMaxHeight)
    : 0
  let transcriptHeight = cardHeight - tabHeight - composerHeight - terminalHeight
  if (transcriptHeight < metrics.transcriptMinHeight && terminalHeight > 0) {
    const give = Math.min(metrics.transcriptMinHeight - transcriptHeight, terminalHeight)
    terminalHeight -= give
    transcriptHeight += give
  }
  if (transcriptHeight < 0) {
    transcriptHeight = 0
  }
  const transcriptY = cardY + tabHeight
  const composerY = transcriptY + transcriptHeight
  const terminalY = composerY + composerHeight
  return {
    titlebar: { x: 0, y: 0, width, height: titlebarHeight },
    rail: { x: 0, y: bodyY, width: railWidth, height: bodyHeight },
    sidebar: { x: railWidth, y: bodyY, width: sidebarWidth, height: bodyHeight },
    main: { x: left, y: bodyY, width: mainWidth, height: bodyHeight },
    card: { x: cardX, y: cardY, width: cardWidth, height: cardHeight },
    tabStrip: { x: cardX, y: cardY, width: cardWidth, height: tabHeight },
    transcript: { x: cardX, y: transcriptY, width: cardWidth, height: transcriptHeight },
    composer: { x: cardX, y: composerY, width: cardWidth, height: composerHeight },
    terminal: { x: cardX, y: terminalY, width: cardWidth, height: terminalHeight },
    rightSidebar: { x: width - rightWidth, y: bodyY, width: rightWidth, height: bodyHeight },
    statusBar: { x: 0, y: height - statusHeight, width, height: statusHeight }
  }
}

function braceBalance(source, label) {
  let depth = 0
  let line = 1
  let index = 0
  while (index < source.length) {
    const character = source[index]
    if (character === '\n') {
      line += 1
      index += 1
      continue
    }
    if (character === '/' && source[index + 1] === '/') {
      while (index < source.length && source[index] !== '\n') {
        index += 1
      }
      continue
    }
    if (character === '"') {
      index += 1
      while (index < source.length && source[index] !== '"') {
        if (source[index] === '\\') {
          index += 1
        }
        if (source[index] === '\n') {
          line += 1
        }
        index += 1
      }
      index += 1
      continue
    }
    if (character === '{') {
      depth += 1
    }
    if (character === '}') {
      depth -= 1
    }
    if (depth < 0) {
      throw new Error(`${label}:${line} has an extra closing brace`)
    }
    index += 1
  }
  if (depth !== 0) {
    throw new Error(`${label} brace depth is ${depth}`)
  }
}

function stateSlots(source) {
  return [...source.matchAll(/^state ([A-Za-z][A-Za-z0-9]*) =/gm)].map((match) => match[1])
}

function ids(records) {
  return records.map((record) => record.id)
}

const metrics = readJson('protocol/chrome-metrics.json').values
const chromeSwift = readFileSync(join(root, 'Sources/OrcaLoomCore/ChromeMetrics.swift'), 'utf8')
for (const [name, value] of Object.entries(metrics)) {
  assert.match(chromeSwift, new RegExp(`static let ${name} = ${value}\\b`), name)
}

const golden = readJson('protocol/layout-golden.json')
for (const item of golden.cases) {
  assert.deepEqual(shellFrames(item.input, metrics), item.frames, item.name)
}

const slots = readJson('protocol/loom-slots.json')
const shell = readFileSync(join(root, 'Documents/shell.loom'), 'utf8')
const shellTest = readFileSync(join(root, 'Documents/shell.test.loom'), 'utf8')
braceBalance(shell, 'shell.loom')
braceBalance(shellTest, 'shell.test.loom')
assert.deepEqual(stateSlots(shell), slots)
assert.doesNotMatch(shell, /#[0-9A-Fa-f]{3,8}\b/)
assert.doesNotMatch(shell, /\brgb\(/)
for (const id of [
  'titlebar',
  'toggle-sidebar',
  'composer',
  'send',
  'worktree-list',
  'terminal-pane',
  'diff-pane',
  'settings-sheet',
  'status-bar',
  'ptyInput',
  'selectWorktree'
]) {
  assert.ok(shell.includes(id), id)
}
assert.ok(shellTest.match(/^test "/gm).length >= 6)

const mock = readJson('Documents/shell.mock.json')
assert.deepEqual(Object.keys(mock.state), slots)
const fixture = readJson('fixtures/desktop-snapshot.json')
assert.deepEqual(ids(fixture.projects), ids(mock.state.projects))
assert.deepEqual(ids(fixture.worktrees), ids(mock.state.worktrees))
assert.deepEqual(ids(fixture.agents), ids(mock.state.agents))
assert.deepEqual(ids(fixture.messages), ids(mock.state.messages))
for (const status of fixture.worktrees.map((row) => row.status)) {
  assert.ok(['live', 'unverifiable', 'exited'].includes(status), status)
}

const boundary = readJson('protocol/ipc-boundary.json')
const channelPattern = /^[A-Za-z][A-Za-z0-9]*:[A-Za-z][A-Za-z0-9]*$/
for (const group of boundary.groups) {
  assert.ok(['electron', 'daemon', 'shared'].includes(group.binding), group.id)
  for (const channel of group.channels) {
    assert.match(channel, channelPattern, channel)
  }
}

const session = readFileSync(join(root, 'Sources/OrcaLoomCore/DesktopSession.swift'), 'utf8')
for (const channel of ['pty:write', 'nativeChat:send', 'worktrees:create']) {
  assert.ok(session.includes(channel), channel)
}

const swiftFiles = []
function walkSwift(directory) {
  for (const entry of readdirSync(directory, { withFileTypes: true })) {
    const path = join(directory, entry.name)
    if (entry.isDirectory()) {
      walkSwift(path)
    } else if (entry.name.endsWith('.swift')) {
      swiftFiles.push(path)
    }
  }
}
walkSwift(join(root, 'Sources'))
walkSwift(join(root, 'Tests'))
walkSwift(join(root, 'host/Sources'))
for (const path of swiftFiles) {
  const source = readFileSync(path, 'utf8')
  assert.doesNotMatch(source, /Unsafe(?:Mutable)?(?:Raw)?(?:Buffer)?Pointer|unsafeBitCast|withUnsafe/)
}

const report = readFileSync(join(repo, 'docs/loom-parity-report.md'), 'utf8')
const matrix = readJson('protocol/parity-matrix.json')
for (const row of matrix.rows) {
  assert.ok(report.includes(row.id), row.id)
  assert.ok(report.includes(row.module), row.module)
  const statusWord = { 'layout-parity': '布局 1:1', approximate: '近似', blocked: '受限' }[row.status]
  assert.ok(statusWord, row.status)
  assert.ok(report.includes(statusWord), statusWord)
}

const untouched = [
  'src/main',
  'src/preload',
  'src/renderer',
  'src/shared',
  'package.json',
  'electron.vite.config.ts',
  'config/vite.web.config.ts'
]
const diff = execFileSync(
  'git',
  ['diff', '--name-only', 'main', '--', ...untouched],
  { cwd: repo, encoding: 'utf8' }
).trim()
assert.equal(diff, '')

console.log(`orca loom contract ok (${golden.cases.length} layouts, ${matrix.rows.length} parity rows)`)
