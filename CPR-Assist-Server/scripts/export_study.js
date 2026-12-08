// Read-only export of the user-study sessions from the hosted database.
// Usage: node scripts/export_study.js [outDir]
// Needs CPR-Assist-Server/.env.study with DATABASE_URL (gitignored).
// Raw DB rows only. Nothing is edited, filtered or recomputed here.
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
require('dotenv').config({ path: path.join(__dirname, '..', '.env.study') });
const { Pool } = require('pg');

// Session ids per participant, confirmed by the researcher on 2026-11-08.
// Notes that differ from "Pxx pre"/"Pxx post" are explained in `remark`.
const STUDY = [
  ['P01', 546, 547, ''],
  ['P02', 516, 517, 'pre note is "P02" (no "pre"); confirmed as pre'],
  ['P03', 548, 550, ''],
  ['P04', 551, 552, 'pre note is "P04" (no "pre"); confirmed as pre'],
  ['P05', 554, 556, ''],
  ['P06', 559, 565, ''],
  ['P07', 580, 581, ''],
  ['P08', 582, 583, ''],
  ['P09', 584, 586, ''],
  ['P10', 587, 588, ''],
  ['P11', 589, 590, ''],
  ['P12', 594, 596, 'post = 596 (app #353). Other post attempts 595 (akyro), 597, 600 not used'],
  ['P13', 601, 602, ''],
  ['P14', 603, 604, ''],
  ['P15', 605, 607, ''],
  ['P16', 608, 609, ''],
  ['P17', 610, 611, ''],
  ['P18', 612, 613, ''],
  ['P19', 614, 615, ''],
  ['P20', 622, 624, ''],
  ['P21', 626, [627, 628], 'two post attempts: 627 (post 1) for rate, 628 (post 2) for depth'],
];

const CHILD_TABLES = [
  ['compressions', 'session_compressions'],
  ['rescuer_vitals', 'session_rescuer_vitals'],
  ['ventilations', 'session_ventilations'],
  ['pulse_checks', 'session_pulse_checks'],
];

function cell(v) {
  if (v === null || v === undefined) return '';
  if (v instanceof Date) v = v.toISOString();
  else if (typeof v === 'object') v = JSON.stringify(v);
  v = String(v);
  return /[",\n]/.test(v) ? `"${v.replace(/"/g, '""')}"` : v;
}

function toCsv(rows, fields) {
  return [fields.join(','), ...rows.map(r => fields.map(f => cell(r[f])).join(','))].join('\n') + '\n';
}

async function main() {
  const outDir = path.resolve(process.argv[2] || 'C:/Users/evaro/cpr_backups/study_export');
  const pool = new Pool({ connectionString: process.env.DATABASE_URL, ssl: { rejectUnauthorized: false } });
  const client = await pool.connect();
  const manifest = [];
  try {
    await client.query('BEGIN READ ONLY');
    for (const [pid, pre, post, remark] of STUDY) {
      const posts = Array.isArray(post) ? post : [post];
      const slots = [['pre', pre], ...posts.map((id, i) => [posts.length > 1 ? `post_${i + 1}` : 'post', id])];
      for (const [timepoint, id] of slots) {
        const s = await client.query('SELECT * FROM cpr_sessions WHERE id = $1', [id]);
        if (s.rowCount !== 1) throw new Error(`${pid} ${timepoint}: session ${id} not found`);
        const session = s.rows[0];
        const dir = path.join(outDir, pid, timepoint);
        fs.mkdirSync(dir, { recursive: true });
        fs.writeFileSync(path.join(dir, 'session.csv'), toCsv([session], Object.keys(session)));
        const counts = {};
        for (const [name, table] of CHILD_TABLES) {
          const r = await client.query(`SELECT * FROM ${table} WHERE session_id = $1 ORDER BY timestamp_ms, id`, [id]);
          counts[name] = r.rowCount;
          if (r.rowCount > 0) fs.writeFileSync(path.join(dir, `${name}.csv`), toCsv(r.rows, r.fields.map(f => f.name)));
        }
        manifest.push({
          participant: pid, timepoint, session_id: id, note: session.note, mode: session.mode,
          session_start: session.session_start, duration_s: session.session_duration,
          compression_count: session.compression_count, compression_rows: counts.compressions,
          rescuer_vital_rows: counts.rescuer_vitals, remark,
        });
      }
      execFileSync('C:/Windows/System32/tar.exe', ['-a', '-c', '-f', path.join(outDir, `${pid}.zip`), '-C', outDir, pid]);
    }
    await client.query('ROLLBACK');
  } finally {
    client.release();
    await pool.end();
  }
  fs.writeFileSync(path.join(outDir, 'manifest.csv'), toCsv(manifest, Object.keys(manifest[0])));
  console.log(`Exported ${manifest.length} sessions for ${STUDY.length} participants to ${outDir}`);
}

main().catch(e => { console.error(e.message); process.exit(1); });
