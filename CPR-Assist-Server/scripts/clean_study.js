// Applies the approved QC rules to the exported study data. Raw CSVs are never modified.
// Usage: node scripts/clean_study.js [exportDir]
// Rules (approved 2026-11-08):
//   R1  Drop compressions before the first gap >= 10 s when that gap starts within the first 15 s.
//   R2  Rate uses only intervals of 300-2000 ms. < 300 ms = double detection, >= 2000 ms = pause.
//   R3  Not applied. Sessions are flagged only (depth-force r < 0.2, or a gap > 30 s after CPR start).
//   R4  No depth rule. Depth is reported as recorded.
const fs = require('fs');
const path = require('path');

const R1_GAP_MS = 10000;
const R1_WINDOW_MS = 15000;
const R2_MIN_MS = 300;
const R2_MAX_MS = 2000;
const R3_MIN_CORR = 0.2;
const R3_MAX_GAP_MS = 30000;

// P21 post: rate from post_1, depth from post_2 (researcher decision).
const METRIC_SOURCE = { P21: { rate: 'post_1', depth: 'post_2' } };

function readCsv(file) {
  const [header, ...lines] = fs.readFileSync(file, 'utf8').trim().split('\n');
  const keys = header.split(',');
  return lines.map(l => Object.fromEntries(l.split(',').map((v, i) => [keys[i], v])));
}

function toCsv(rows) {
  const keys = Object.keys(rows[0]);
  const cell = v => (v === null || v === undefined || Number.isNaN(v) ? '' : String(v));
  return [keys.join(','), ...rows.map(r => keys.map(k => cell(r[k])).join(','))].join('\n') + '\n';
}

const mean = a => (a.length ? a.reduce((x, y) => x + y, 0) / a.length : NaN);
const pct = (a, ok) => (a.length ? (100 * a.filter(ok).length) / a.length : NaN);
const round = (v, d) => (Number.isNaN(v) ? NaN : Number(v.toFixed(d)));
function corr(a, b) {
  const ma = mean(a), mb = mean(b);
  let n = 0, da = 0, db = 0;
  for (let i = 0; i < a.length; i++) { n += (a[i] - ma) * (b[i] - mb); da += (a[i] - ma) ** 2; db += (b[i] - mb) ** 2; }
  return n / Math.sqrt(da * db);
}

function cleanSession(pid, timepoint, rows, log) {
  const sessionId = rows[0].session_id;
  const ts = rows.map(r => Number(r.timestamp_ms));

  // R1
  let start = 0;
  for (let i = 1; i < ts.length; i++) {
    if (ts[i - 1] - ts[0] > R1_WINDOW_MS) break;
    if (ts[i] - ts[i - 1] >= R1_GAP_MS) { start = i; break; }
  }
  for (let i = 0; i < start; i++) {
    log.push({ participant: pid, timepoint, session_id: sessionId, compression_id: rows[i].id,
      timestamp_ms: ts[i], rule: 'R1', reason: `press before ${((ts[start] - ts[start - 1]) / 1000).toFixed(1)} s gap at session start` });
  }
  const kept = rows.slice(start);
  const kts = ts.slice(start);

  // R2
  const intervals = [];
  for (let i = 1; i < kts.length; i++) {
    const iv = kts[i] - kts[i - 1];
    if (iv >= R2_MIN_MS && iv < R2_MAX_MS) intervals.push(iv);
    else log.push({ participant: pid, timepoint, session_id: sessionId, compression_id: kept[i].id,
      timestamp_ms: kts[i], rule: 'R2', reason: iv < R2_MIN_MS ? `interval ${iv} ms excluded from rate (double detection)` : `interval ${iv} ms excluded from rate (pause)` });
  }
  const rates = intervals.map(iv => 60000 / iv);

  const depth = kept.map(r => Number(r.depth));
  const force = kept.map(r => Number(r.peak_force));
  const gaps = kts.slice(1).map((t, i) => t - kts[i]);
  const r = corr(depth, force);
  const maxGap = gaps.length ? Math.max(...gaps) : 0;
  const r3 = [r < R3_MIN_CORR ? `depth-force r=${r.toFixed(2)}` : '', maxGap > R3_MAX_GAP_MS ? `gap ${(maxGap / 1000).toFixed(1)} s` : '']
    .filter(Boolean).join('; ');

  return {
    participant: pid, timepoint, session_id: sessionId,
    compressions_raw: rows.length, compressions_kept: kept.length, r1_dropped: start,
    depth_mean_cm: round(mean(depth), 2), depth_pct_5_6: round(pct(depth, d => d >= 5 && d <= 6), 1),
    depth_pct_over_6: round(pct(depth, d => d > 6), 1), depth_pct_under_5: round(pct(depth, d => d < 5), 1),
    rate_mean_cpm: round(mean(rates), 1), rate_pct_100_120: round(pct(rates, v => v >= 100 && v <= 120), 1),
    rate_intervals_used: intervals.length, rate_intervals_double: gaps.filter(g => g < R2_MIN_MS).length,
    rate_intervals_pause: gaps.filter(g => g >= R2_MAX_MS).length,
    pause_time_s: round(gaps.filter(g => g >= R2_MAX_MS).reduce((a, b) => a + b, 0) / 1000, 1),
    force_median: round([...force].sort((a, b) => a - b)[Math.floor(force.length / 2)], 1),
    depth_force_r: round(r, 2), r3_flag: r3,
  };
}

function main() {
  const dir = path.resolve(process.argv[2] || 'C:/Users/evaro/cpr_backups/study_export');
  const log = [];
  const sessions = [];
  for (const pid of fs.readdirSync(dir).filter(d => /^P\d\d$/.test(d)).sort()) {
    for (const timepoint of fs.readdirSync(path.join(dir, pid)).sort()) {
      const rows = readCsv(path.join(dir, pid, timepoint, 'compressions.csv'));
      sessions.push(cleanSession(pid, timepoint, rows, log));
    }
  }

  const paired = [];
  for (const pid of [...new Set(sessions.map(s => s.participant))]) {
    const get = tp => sessions.find(s => s.participant === pid && s.timepoint === tp);
    const src = METRIC_SOURCE[pid] || { rate: 'post', depth: 'post' };
    const pre = get('pre'), postRate = get(src.rate), postDepth = get(src.depth);
    paired.push({
      participant: pid,
      pre_session: pre.session_id, post_rate_session: postRate.session_id, post_depth_session: postDepth.session_id,
      pre_depth_mean_cm: pre.depth_mean_cm, post_depth_mean_cm: postDepth.depth_mean_cm,
      pre_depth_pct_5_6: pre.depth_pct_5_6, post_depth_pct_5_6: postDepth.depth_pct_5_6,
      pre_rate_mean_cpm: pre.rate_mean_cpm, post_rate_mean_cpm: postRate.rate_mean_cpm,
      pre_rate_pct_100_120: pre.rate_pct_100_120, post_rate_pct_100_120: postRate.rate_pct_100_120,
      r3_flag: [pre.r3_flag && `pre: ${pre.r3_flag}`, postRate.r3_flag && `post: ${postRate.r3_flag}`,
        postDepth !== postRate && postDepth.r3_flag && `post depth: ${postDepth.r3_flag}`].filter(Boolean).join('; '),
    });
  }

  fs.writeFileSync(path.join(dir, 'exclusions_log.csv'), toCsv(log));
  fs.writeFileSync(path.join(dir, 'session_metrics.csv'), toCsv(sessions));
  fs.writeFileSync(path.join(dir, 'paired_pre_post.csv'), toCsv(paired));
  const r1 = log.filter(l => l.rule === 'R1').length;
  console.log(`${sessions.length} sessions, ${paired.length} pairs. R1 dropped ${r1} presses, R2 excluded ${log.length - r1} intervals.`);
}

main();
