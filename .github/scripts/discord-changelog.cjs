// Posts one version's section of CHANGELOG.md to a Discord channel.
//
//   node .github/scripts/discord-changelog.cjs            post
//   node .github/scripts/discord-changelog.cjs --dry-run  print the messages
//
// Environment: WEBHOOK (required to post), ROLE_ID (optional ping), NAME (the
// addon), ICON (optional, picture shown beside the post), TAG (v1.2.3; empty =
// the newest version), CHANGELOG (default CHANGELOG.md), GITHUB_REPOSITORY
// (set by Actions).
//
// Reads two styles: categories with "- **Module** - text" bullets, and
// "- feat(scope): summary (F-123)" with an indented paragraph. Of the second
// only the summaries are posted, sorted into New / Changed / Fixed; the
// paragraphs are one click away on the release page.
'use strict';
const fs = require('fs');

const LIMIT = 1990;                     // Discord refuses more than 2000
const KINDS = { feat: 'New', fix: 'Fixed' };

// A note starts with a capital letter; commands (/x), `code` and names such as
// iLvl stay as written.
const capital = (t) => t.replace(/^([*_"'“„(]*)(\p{Ll})(?!\p{Lu})/u, (_, lead, c) => lead + c.toUpperCase());

// The lines under the heading of `version`, or of the newest version.
function section(text, version) {
  const lines = text.replace(/<!--[\s\S]*?-->/g, '').split(/\r?\n/);
  const isHead = (l) => /^## /.test(l);
  const versionOf = (l) => (l.match(/^## \[?v?(\d+\.\d+[\w.-]*)/) || [])[1];
  const at = lines.findIndex((l) => isHead(l) && versionOf(l) && (!version || versionOf(l) === version));
  if (at < 0) return null;
  let end = lines.findIndex((l, i) => i > at && isHead(l));
  if (end < 0) end = lines.length;
  return { version: versionOf(lines[at]), lines: lines.slice(at + 1, end) };
}

// [{ title, items: [text] }]; hard-wrapped lines are joined, Discord would
// show every line break.
function groups(lines) {
  const out = [];
  const group = (title) => {
    let g = out.find((x) => x.title === title);
    if (!g) out.push(g = { title, items: [] });
    return g;
  };
  let title = '', open = null, conventional = false;
  for (const raw of lines) {
    const line = raw.trim();
    const cat = line.match(/^(?:###\s+(.+)|\*\*([^*]+)\*\*:?)$/);
    if (!line) {
      if (conventional) open = null;     // what follows is the paragraph
      continue;
    }
    if (/^\[Full Changelog\]/.test(line)) continue;
    if (cat && !/^\s/.test(raw)) {
      title = (cat[1] || cat[2]).replace(/:$/, '');
      open = null;
      continue;
    }
    if (/^- /.test(raw)) {
      const c = line.match(/^- (\w+)(?:\([^)]*\))?!?: (.+)$/);
      conventional = !!c;
      open = group(c ? KINDS[c[1]] || 'Changed' : title);
      open.items.push(c ? c[2] : line.slice(2));
    } else if (open) {
      open.items[open.items.length - 1] += ' ' + line;
    } else if (!conventional) {
      open = group(title);
      open.items.push(line);
    }
  }
  for (const g of out) {
    g.items = g.items.map((t) => capital(t.replace(/\s*\((?:[FD]-\d+(?:,\s*)?)+\)$/, '')));
  }
  const order = ['New', 'Changed', 'Fixed'];
  if (conventional) out.sort((a, b) => order.indexOf(a.title) - order.indexOf(b.title));
  return out;
}

// Whole bullets only; a category that goes on in the next message repeats its
// title. `room` is kept free in every message for the head and the tail.
function messages(gs, room) {
  const max = LIMIT - room;
  const msgs = [];
  let cur = '';
  for (const g of gs) {
    const head = g.title ? `**${g.title}**\n` : '';
    let first = true;
    for (const item of g.items) {
      let bullet = `- ${item}`;
      if (head.length + bullet.length > max) bullet = bullet.slice(0, max - head.length - 1) + '…';
      const add = first ? (cur ? '\n\n' : '') + head + bullet : '\n' + bullet;
      if (cur && cur.length + add.length > max) {
        msgs.push(cur);
        cur = head + bullet;
      } else {
        cur += add;
      }
      first = false;
    }
  }
  if (cur) msgs.push(cur);
  return msgs;
}

function build(text, { name, tag, repo, role }) {
  const s = section(text, tag ? tag.replace(/^v/, '') : '');
  if (!s) return null;
  const head = `## 🟣 ${name} ${s.version}\n\n`;
  const tail = `\n\n[Full notes and download](<https://github.com/${repo}/releases/tag/v${s.version}>)`
    + (role ? `\n<@&${role}>` : '');
  const parts = messages(groups(s.lines), head.length + tail.length);
  return parts.map((p, i) => (i === 0 ? head : '') + p + (i === parts.length - 1 ? tail : ''));
}

async function post(webhook, content, role, icon) {
  const body = JSON.stringify({
    content,
    avatar_url: icon || undefined,
    allowed_mentions: role ? { roles: [role] } : { parse: [] },
  });
  for (let attempt = 1; ; attempt++) {
    const r = await fetch(webhook, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body });
    if (r.ok) return;
    if (r.status !== 429 || attempt === 5) throw new Error(`Discord answered ${r.status}: ${await r.text()}`);
    const wait = Number(r.headers.get('retry-after')) || 2;
    await new Promise((done) => setTimeout(done, wait * 1000));
  }
}

async function main() {
  const e = process.env;
  const dry = process.argv.includes('--dry-run');
  if (!e.WEBHOOK && !dry) {
    console.log('DISCORD_CHANGELOG_WEBHOOK is not set - skipping.');
    return;
  }
  const msgs = build(fs.readFileSync(e.CHANGELOG || 'CHANGELOG.md', 'utf8'),
    { name: e.NAME, tag: e.TAG, repo: e.GITHUB_REPOSITORY, role: e.ROLE_ID });
  if (!msgs || !msgs.length) throw new Error(`CHANGELOG.md has no notes for ${e.TAG || 'any version'}`);
  for (const [i, m] of msgs.entries()) {
    if (dry) { console.log(`--- message ${i + 1}/${msgs.length}, ${m.length} characters\n${m}`); continue; }
    if (i) await new Promise((done) => setTimeout(done, 1000));
    await post(e.WEBHOOK, m, e.ROLE_ID, e.ICON);
  }
  if (!dry) console.log(`Posted ${msgs.length} message(s).`);
}

module.exports = { build };
if (require.main === module) main().catch((err) => { console.error(err.message); process.exit(1); });
