// Pure parsing helpers for projects-dashboard.html (no DOM access).
// Loaded by the page with <script src="parser.js"></script> and by the
// tests through require().

function parseQuickTasks(text) {
  const lines = text.split('\n');
  const tasks = [];
  let inSection = false;
  for (const line of lines) {
    if (/^#\s+Quick tasks\b/i.test(line)) {
      inSection = true;
      continue;
    }
    if (inSection && /^#(?!#)\s+\S/.test(line)) {
      inSection = false;
    }
    if (inSection) {
      const m = line.match(/^-\s+\[([ xX])\]\s+(.+)$/);
      if (m) tasks.push({ done: m[1].toLowerCase() === 'x', text: m[2].trim() });
    }
  }
  return tasks;
}

function parseMarkdown(text) {
  const blocks = text.split(/^##\s+/m).slice(1);
  return blocks.map(block => {
    const lines = block.split('\n');
    const title = lines[0].trim();
    const get = (key) => {
      const re = new RegExp(`\\*\\*${key}:\\*\\*\\s*(.+)`, 'i');
      for (const line of lines) {
        const m = line.match(re);
        if (m) return m[1].trim();
      }
      return '';
    };

    const progressRaw = get('Progress');
    const progressMatch = progressRaw.match(/(\d+)/);
    const progress = progressMatch ? Math.min(100, Math.max(0, parseInt(progressMatch[1]))) : null;

    const stakeholders = get('Stakeholders')
      .split(',')
      .map(s => s.trim())
      .filter(s => s && s !== '—' && s !== '-')
      .map(s => {
        const m = s.match(/^(.+?)\s*<(.+?)>\s*$/);
        if (m) return { name: m[1].trim(), email: m[2].trim() };
        return { name: s, email: null };
      });

    const tags = get('Tags')
      .split(',')
      .map(s => s.trim().toLowerCase().replace(/^#/, ''))
      .filter(s => s && s !== '—' && s !== '-');

    const links = get('Links')
      .split(/[,\s]+/)
      .map(s => s.trim())
      .filter(s => s && /^https?:\/\//.test(s));

    return {
      title,
      objective: get('Objective'),
      status: get('Status') || 'Active',
      priority: get('Priority') || 'P2',
      progress,
      deadline: get('Deadline'),
      stakeholders,
      tags,
      left: get('Where I left off'),
      next: get('Next step'),
      links,
      notes: get('Notes'),
    };
  }).filter(p => p.title && !p.title.startsWith('<!--'));
}

const DEADLINE_TEXT = {
  en: { none: 'no deadline', overdue: n => `OVERDUE ${n}d`, today: 'DUE TODAY', left: n => `${n}d left`, locale: 'en-AU' },
  es: { none: 'sin fecha límite', overdue: n => `VENCIDO HACE ${n} D`, today: 'VENCE HOY', left: n => n === 1 ? 'queda 1 d' : `quedan ${n} d`, locale: 'es' },
};

function deadlineInfo(deadline, lang = 'en') {
  const t = DEADLINE_TEXT[lang] || DEADLINE_TEXT.en;
  if (!deadline || deadline === '—' || deadline === '-') return { text: t.none, class: '' };
  const d = new Date(deadline);
  if (isNaN(d)) return { text: deadline, class: '' };
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  const diff = Math.round((d - today) / (1000 * 60 * 60 * 24));
  if (diff < 0) return { text: t.overdue(Math.abs(diff)), class: 'overdue' };
  if (diff === 0) return { text: t.today, class: 'urgent' };
  if (diff <= 7) return { text: t.left(diff), class: 'urgent' };
  if (diff <= 30) return { text: t.left(diff), class: 'soon' };
  return { text: d.toLocaleDateString(t.locale, { day: 'numeric', month: 'short', year: 'numeric' }), class: '' };
}

function progressColor(pct) {
  if (pct >= 75) return 'var(--green-bright)';
  if (pct >= 40) return 'var(--amber)';
  return 'var(--red-pill)';
}

function shortLink(url) {
  try {
    const u = new URL(url);
    const path = u.pathname.replace(/\/$/, '');
    return u.hostname.replace(/^www\./, '') + path;
  } catch { return url; }
}

function escapeHtml(s) {
  return (s || '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
}

function parseHubText(text, type) {
  const out = [];
  const re = /^-\s+(?:\[[ xX]\]\s+)?\*\*(.+?)\*\*\s+\[\[(.+?)\]\]:\s*(.+)$/;
  for (const line of text.split('\n')) {
    const m = line.match(re);
    if (m) out.push({ date: m[1].trim(), project: m[2].trim(), text: m[3].trim(), type });
  }
  return out;
}

function parseActivityText(text, date) {
  const out = [];
  let current = null;
  for (const line of text.split('\n')) {
    const h = line.match(/^##\s+\[\[(.+?)\]\]/);
    if (h) { current = h[1].trim(); continue; }
    if (/^##\s+/.test(line)) { current = null; continue; } // e.g. "## offline"
    const b = line.match(/^-\s+(\d\d:\d\d)\s+—\s+(.+)$/);
    if (b && current) out.push({ date, project: current, text: b[2].trim(), type: 'activity' });
  }
  return out;
}

function parseActivityIndex(html) {
  const out = [];
  const re = /href="([0-9]{4}-[0-9]{2}-[0-9]{2}\.md)"/g;
  let m;
  while ((m = re.exec(html)) !== null) out.push(m[1]);
  return [...new Set(out)];
}

function indexBacklinks(records, projectTitles) {
  const titleSet = new Set(projectTitles);
  const byProject = new Map();
  const orphans = new Map();
  for (const r of records) {
    const bucket = titleSet.has(r.project) ? byProject : orphans;
    if (!bucket.has(r.project)) bucket.set(r.project, []);
    bucket.get(r.project).push(r);
  }
  for (const arr of byProject.values()) arr.sort((a, b) => b.date.localeCompare(a.date));
  for (const arr of orphans.values()) arr.sort((a, b) => b.date.localeCompare(a.date));
  return { byProject, orphans };
}

if (typeof module !== 'undefined') {
  module.exports = { parseQuickTasks, parseMarkdown, deadlineInfo, progressColor, shortLink, escapeHtml, parseHubText, parseActivityText, parseActivityIndex, indexBacklinks };
}
