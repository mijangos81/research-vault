const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const VAULT = path.join(__dirname, '..', 'templates', 'vault');
const parser = require(path.join(VAULT, 'parser.js'));
const sample = fs.readFileSync(path.join(__dirname, 'fixtures', 'projects_sample.md'), 'utf8');

test('parseMarkdown reads a full project block', () => {
  const projects = parser.parseMarkdown(sample);
  assert.strictEqual(projects.length, 1);
  const p = projects[0];
  assert.strictEqual(p.title, 'demo-project');
  assert.strictEqual(p.status, 'Active');
  assert.strictEqual(p.progress, 40);
  assert.ok(p.next.length > 0);
  assert.strictEqual(p.stakeholders[0].email, 'ada@example.org');
});

test('parseMarkdown drops field lines without the bold syntax', () => {
  const block = '# Projects\n\n## loose\n\n- Status: Paused\n- Objective: no asterisks\n';
  const [p] = parser.parseMarkdown(block);
  assert.strictEqual(p.status, 'Active');
  assert.strictEqual(p.objective, '');
});

test('parseQuickTasks reads checkboxes', () => {
  const tasks = parser.parseQuickTasks(sample);
  assert.deepStrictEqual(tasks.map(t => t.done), [false, true]);
});

test('parseHubText reads a hub line', () => {
  const r = parser.parseHubText('- **2026-01-05** [[demo-project]]: Rarefy before comparing. #popgen', 'Learning');
  assert.strictEqual(r.length, 1);
  assert.strictEqual(r[0].project, 'demo-project');
});

test('parseActivityText ignores the offline section', () => {
  const text = '## [[demo-project]]\n- 09:30 — Ran the filter step.\n## offline\n- 10:00 — Seminar.';
  const r = parser.parseActivityText(text, '2026-01-05');
  assert.strictEqual(r.length, 1);
  assert.strictEqual(r[0].project, 'demo-project');
});

test('dashboard sample data uses example domains only', () => {
  const html = fs.readFileSync(path.join(VAULT, 'projects-dashboard.html'), 'utf8');
  const domains = [...html.matchAll(/[A-Za-z0-9._%+-]+@([A-Za-z0-9.-]+\.[A-Za-z]{2,})/g)].map(m => m[1]);
  assert.ok(domains.length > 0, 'sample should contain example contacts');
  for (const d of domains) assert.match(d, /^example\.(org|com)$/);
});

test('dashboard loads parser.js', () => {
  const html = fs.readFileSync(path.join(VAULT, 'projects-dashboard.html'), 'utf8');
  assert.match(html, /<script src="parser\.js"><\/script>/);
  assert.doesNotMatch(html, /function parseMarkdown\(/);
});

test('dashboard text has the same keys in both languages', () => {
  const html = fs.readFileSync(path.join(VAULT, 'projects-dashboard.html'), 'utf8');
  const TEXT = new Function(html.match(/const TEXT = \{[\s\S]*?\n\};/)[0] + ' return TEXT;')();
  const keys = o => Object.entries(o).flatMap(([k, v]) => v && typeof v === 'object' && !Array.isArray(v) ? keys(v).map(s => `${k}.${s}`) : [k]).sort();
  assert.deepStrictEqual(keys(TEXT.es), keys(TEXT.en));
  for (const [, key] of html.matchAll(/data-i18n(?:-html)?="([^"]+)"/g)) assert.ok(TEXT.es[key], `no text for ${key}`);
});

test('deadlineInfo speaks both languages', () => {
  assert.strictEqual(parser.deadlineInfo('—').text, 'no deadline');
  assert.strictEqual(parser.deadlineInfo('—', 'es').text, 'sin fecha límite');
  assert.match(parser.deadlineInfo('2020-01-01', 'es').text, /^VENCIDO HACE \d+ D$/);
});
