// The skills tell Claude which line formats to write. These tests run each
// skill's own examples through the dashboard parser, so a skill cannot drift
// into a format the dashboard silently drops.
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const ROOT = path.join(__dirname, '..');
const parser = require(path.join(ROOT, 'templates', 'vault', 'parser.js'));
const FORBIDDEN = ['~/projects', 'Luis', 'dartR', '/Users/'];

function skill(name) {
  return fs.readFileSync(path.join(ROOT, 'skills', name, 'SKILL.md'), 'utf8');
}

// Content of the first fenced block after the given heading line.
function fenceUnder(md, heading) {
  const at = md.split('\n').findIndex(l => l.trim() === heading);
  assert.ok(at >= 0, `heading not found: ${heading}`);
  const rest = md.split('\n').slice(at + 1);
  const open = rest.findIndex(l => l.startsWith('```'));
  assert.ok(open >= 0, `no fence under ${heading}`);
  const close = rest.slice(open + 1).findIndex(l => l.startsWith('```'));
  return rest.slice(open + 1, open + 1 + close).join('\n');
}

function assertNoPersonalStrings(md, name) {
  for (const s of FORBIDDEN) assert.ok(!md.includes(s), `${name} contains ${s}`);
}

test('capture-knowledge hub examples parse as hub entries', () => {
  const md = skill('capture-knowledge');
  const lines = fenceUnder(md, '### Hub entry format').split('\n').filter(l => l.startsWith('- '));
  assert.ok(lines.length >= 5, 'one example per item type');
  for (const line of lines) {
    const r = parser.parseHubText(line, 'Learning');
    assert.strictEqual(r.length, 1, `not parsed: ${line}`);
  }
  assertNoPersonalStrings(md, 'capture-knowledge');
});

test('log-activity daily file example parses as activity records', () => {
  const md = skill('log-activity');
  const block = fenceUnder(md, '### Daily file format');
  const bullets = block.split('\n').filter(l => /^- \d\d:\d\d — /.test(l));
  const offline = block.split('\n').slice(block.split('\n').findIndex(l => l === '## offline'));
  const offlineBullets = offline.filter(l => /^- \d\d:\d\d — /.test(l)).length;
  assert.ok(offlineBullets >= 1, 'example has an offline entry');
  const records = parser.parseActivityText(block, '2026-01-05');
  assert.strictEqual(records.length, bullets.length - offlineBullets);
  assert.ok(records.length >= 2, 'example has project entries');
  assertNoPersonalStrings(md, 'log-activity');
});

test('projects-tracker template parses with all eleven fields', () => {
  const md = skill('projects-tracker');
  const block = fenceUnder(md, '### Project template').replace(/<[^>]+>/g, 'sample');
  const [p] = parser.parseMarkdown('# Projects\n\n' + block.replace(/Status:\*\* sample/, 'Status:** Active'));
  assert.ok(p, 'template parsed to a project');
  for (const k of ['objective', 'status', 'priority', 'deadline', 'left', 'next', 'notes']) {
    assert.ok(p[k] && p[k].length > 0, `field empty: ${k}`);
  }
  assert.ok(p.stakeholders.length > 0, 'stakeholders');
  assert.ok(p.tags.length > 0, 'tags');
  assertNoPersonalStrings(md, 'projects-tracker');
});

test('docs name every service that receives the contact email', () => {
  for (const file of ['README.md', 'README.es.md', path.join('skills', 'zotero-import', 'SKILL.md')]) {
    const md = fs.readFileSync(path.join(ROOT, file), 'utf8');
    const lines = md.split('\n').filter(l => /contact email|correo de contacto/i.test(l));
    assert.ok(lines.length > 0, `${file} mentions the contact email`);
    for (const l of lines) {
      assert.match(l, /OpenAlex/, `${file}: ${l}`);
      assert.match(l, /doi\.org/, `${file}: ${l}`);
    }
  }
});
