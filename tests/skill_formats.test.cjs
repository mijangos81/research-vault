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

// Each skill exists in English and Spanish; both must write parseable formats.
const LANGS = [
  { lang: 'en', file: 'SKILL.md', hub: '### Hub entry format', daily: '### Daily file format', project: '### Project template' },
  { lang: 'es', file: 'SKILL.es.md', hub: '### Formato de la entrada compartida', daily: '### Formato del archivo diario', project: '### Plantilla de proyecto' },
];

function skill(name, file = 'SKILL.md') {
  return fs.readFileSync(path.join(ROOT, 'skills', name, file), 'utf8');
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

for (const L of LANGS) test(`capture-knowledge hub examples parse as hub entries (${L.lang})`, () => {
  const md = skill('capture-knowledge', L.file);
  const lines = fenceUnder(md, L.hub).split('\n').filter(l => l.startsWith('- '));
  assert.ok(lines.length >= 5, 'one example per item type');
  for (const line of lines) {
    const r = parser.parseHubText(line, 'Learning');
    assert.strictEqual(r.length, 1, `not parsed: ${line}`);
  }
  assertNoPersonalStrings(md, 'capture-knowledge');
});

for (const L of LANGS) test(`log-activity daily file example parses as activity records (${L.lang})`, () => {
  const md = skill('log-activity', L.file);
  const block = fenceUnder(md, L.daily);
  const bullets = block.split('\n').filter(l => /^- \d\d:\d\d — /.test(l));
  const offline = block.split('\n').slice(block.split('\n').findIndex(l => l === '## offline'));
  const offlineBullets = offline.filter(l => /^- \d\d:\d\d — /.test(l)).length;
  assert.ok(offlineBullets >= 1, 'example has an offline entry');
  const records = parser.parseActivityText(block, '2026-01-05');
  assert.strictEqual(records.length, bullets.length - offlineBullets);
  assert.ok(records.length >= 2, 'example has project entries');
  assertNoPersonalStrings(md, 'log-activity');
});

for (const L of LANGS) test(`projects-tracker template parses with all eleven fields (${L.lang})`, () => {
  const md = skill('projects-tracker', L.file);
  const block = fenceUnder(md, L.project).replace(/<[^>]+>/g, 'sample');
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
  for (const file of ['README.md', 'README.es.md', path.join('skills', 'zotero-import', 'SKILL.md'), path.join('skills', 'zotero-import', 'SKILL.es.md')]) {
    const md = fs.readFileSync(path.join(ROOT, file), 'utf8');
    const lines = md.split('\n').filter(l => /contact email|correo de contacto/i.test(l));
    assert.ok(lines.length > 0, `${file} mentions the contact email`);
    for (const l of lines) {
      assert.match(l, /OpenAlex/, `${file}: ${l}`);
      assert.match(l, /doi\.org/, `${file}: ${l}`);
    }
  }
});

test('every skill, guide and vault template has a Spanish version', () => {
  for (const name of fs.readdirSync(path.join(ROOT, 'skills')).filter(n => !n.startsWith('.'))) {
    assert.match(skill(name), /SKILL\.es\.md/, `${name} points to its Spanish version`);
    assert.ok(skill(name, 'SKILL.es.md').length > 0);
    assertNoPersonalStrings(skill(name, 'SKILL.es.md'), `${name} (es)`);
    const refs = path.join(ROOT, 'skills', name, 'references');
    if (!fs.existsSync(refs)) continue;
    for (const g of fs.readdirSync(refs).filter(g => g.endsWith('.md') && !g.endsWith('.es.md'))) {
      assert.ok(fs.existsSync(path.join(refs, g.replace(/\.md$/, '.es.md'))), `${name}/${g}`);
    }
  }
  const md = dir => fs.readdirSync(path.join(ROOT, 'templates', dir), { recursive: true }).filter(f => f.endsWith('.md')).sort();
  assert.deepStrictEqual(md('vault-es'), md('vault'));
});

test('skill descriptions are valid plain YAML and within the length limit', () => {
  for (const name of fs.readdirSync(path.join(ROOT, 'skills')).filter(n => !n.startsWith('.'))) {
    const d = skill(name).match(/^description: (.+)$/m)[1];
    assert.ok(!/: | #/.test(d), `${name}: ": " or " #" breaks an unquoted YAML value`);
    assert.ok(d.length <= 1024, `${name}: ${d.length} characters`);
  }
});
