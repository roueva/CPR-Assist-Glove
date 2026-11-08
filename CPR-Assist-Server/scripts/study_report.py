"""Full user-study report: sample, CPR performance, confidence, SUS, exploratory links.

Usage: python -I scripts/study_report.py [exportDir]
Inputs (in exportDir): paired_pre_post.csv (clean_study.js), questionnaires_combined.csv.
Outputs: study_report.html and report_tables/*.csv. Inputs are not modified.
"""
import base64
import io
import sys
from pathlib import Path

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from scipy import stats

DIR = Path(sys.argv[1] if len(sys.argv) > 1 else 'C:/Users/evaro/cpr_backups/study_export')
TABLES = DIR / 'report_tables'
TABLES.mkdir(exist_ok=True)

perf = pd.read_csv(DIR / 'paired_pre_post.csv')
q = pd.read_csv(DIR / 'questionnaires_combined.csv', dtype={'participant': str})
for c in ['elig_age', 'conf_pre', 'conf_post', 'sus_score']:
    q[c] = pd.to_numeric(q[c], errors='coerce')
df = perf.merge(q, on='participant', how='left')
df['pilot'] = df['pilot'].fillna('No')
for tp in ('pre', 'post'):
    df[f'{tp}_depth_dev'] = (df[f'{tp}_depth_mean_cm'] - 5.5).abs()
    df[f'{tp}_rate_dev'] = (df[f'{tp}_rate_mean_cpm'] - 110).abs()
df['d_depth_pct'] = df.post_depth_pct_5_6 - df.pre_depth_pct_5_6
df['d_rate_pct'] = df.post_rate_pct_100_120 - df.pre_rate_pct_100_120
df['d_conf'] = df.conf_post - df.conf_pre
df['trained'] = np.where(df.training_status.str.startswith('Trained'), 'Trained', 'Never trained')

MAIN = df
SAMPLES = {'All 21': MAIN, 'Without R3-flagged P04, P09 (sensitivity)': df[~df.participant.isin(['P04', 'P09'])]}

PERF = [
    ('depth_pct_5_6', '% compressions at 5-6 cm', 'Primary'),
    ('rate_pct_100_120', '% rate at 100-120 /min', 'Primary'),
    ('depth_dev', 'Distance from 5.5 cm (cm)', 'Secondary'),
    ('rate_dev', 'Distance from 110 /min', 'Secondary'),
    ('depth_mean_cm', 'Mean depth (cm)', 'Descriptive'),
    ('rate_mean_cpm', 'Mean rate (/min)', 'Descriptive'),
]


def paired(pre, post):
    m = ~(np.isnan(pre) | np.isnan(post))
    pre, post = pre[m], post[m]
    d = post - pre
    nz = d[d != 0]
    ranks = stats.rankdata(np.abs(nz))
    rbc = (ranks[nz > 0].sum() - ranks[nz < 0].sum()) / ranks.sum() if len(nz) else np.nan
    w = stats.wilcoxon(post, pre) if len(nz) else None
    return dict(n=len(d), pre_median=np.median(pre), pre_iqr=f'{np.percentile(pre, 25):.1f}-{np.percentile(pre, 75):.1f}',
                post_median=np.median(post), post_iqr=f'{np.percentile(post, 25):.1f}-{np.percentile(post, 75):.1f}',
                mean_diff=d.mean(), ci=stats.t.interval(0.95, len(d) - 1, loc=d.mean(), scale=stats.sem(d)),
                up=int((d > 0).sum()), same=int((d == 0).sum()), down=int((d < 0).sum()),
                p=w.pvalue if w else np.nan, r=rbc, dz=d.mean() / d.std(ddof=1), t_p=stats.ttest_rel(post, pre).pvalue)


def holm(ps):
    order = np.argsort(ps)
    adj, running = np.empty(len(ps)), 0.0
    for rank, i in enumerate(order):
        running = max(running, min(1.0, ps[i] * (len(ps) - rank)))
        adj[i] = running
    return adj


def fmt_p(p):
    return '' if pd.isna(p) else ('< 0.001' if p < 0.001 else f'{p:.3f}')


def fig_to_img(fig):
    buf = io.BytesIO()
    fig.savefig(buf, format='png', dpi=130, bbox_inches='tight')
    plt.close(fig)
    return f'<img alt="" src="data:image/png;base64,{base64.b64encode(buf.getvalue()).decode()}">'


def slope_plot(data, key, title, target=None):
    fig, ax = plt.subplots(figsize=(3.6, 3.6))
    for _, r in data.iterrows():
        up = r[f'post_{key}'] > r[f'pre_{key}']
        ax.plot([0, 1], [r[f'pre_{key}'], r[f'post_{key}']], color='#2a7ab0' if up else '#c0504d', alpha=0.6, marker='o', ms=3)
    ax.plot([0, 1], [data[f'pre_{key}'].median(), data[f'post_{key}'].median()], color='black', lw=3, label='median')
    if target:
        ax.axhspan(*target, color='#9bd39b', alpha=0.25, lw=0)
    ax.set_xticks([0, 1], ['No feedback', 'Feedback'])
    ax.set_title(title, fontsize=10)
    ax.spines[['top', 'right']].set_visible(False)
    return fig_to_img(fig)


html = []
H = html.append

# ── 1. Sample ──────────────────────────────────────────────────────────────
m = MAIN
sample = pd.DataFrame([
    ('Participants analysed', f'{len(m)} (P01-P21)'),
    ('Age, mean (SD), range', f'{m.elig_age.mean():.1f} ({m.elig_age.std():.1f}), {m.elig_age.min():.0f}-{m.elig_age.max():.0f}'),
    ('Women', f'{(m.gender == "Female").sum()} ({100 * (m.gender == "Female").mean():.0f}%)'),
    ('Right-handed', f'{(m.dominant_hand == "Right").sum()} ({100 * (m.dominant_hand == "Right").mean():.0f}%)'),
    ('Never trained in CPR', f'{(m.training_status == "Never trained").sum()}'),
    ('Trained > 1 year ago', f'{(m.training_status == "Trained >1yr ago").sum()}'),
    ('Trained < 1 year ago', f'{(m.training_status == "Trained <1yr ago").sum()}'),
    ('Healthcare background', f'{(m.healthcare_bg == "Yes").sum()} ({", ".join(m[m.healthcare_bg == "Yes"].healthcare_text.fillna("?"))})'),
    ('Day 8 retention completed', '0'),
], columns=['', 'Value'])
sample.to_csv(TABLES / '1_sample.csv', index=False)
H('<h2>1. Sample</h2>' + sample.to_html(index=False, border=0))

# ── 2. Performance ────────────────────────────────────────────────────────
H('<h2>2. CPR performance, no feedback vs feedback</h2>')
H('<p class="note">Wilcoxon signed-rank. Holm correction across the two primary outcomes. '
  'r = matched-pairs rank-biserial. dz = mean difference / SD of differences. '
  'Rate excludes intervals &lt; 300 ms and &ge; 2 s (rule R2). Setup presses removed (R1).</p>')
all_perf = []
for name, data in SAMPLES.items():
    rows = []
    for key, label, role in PERF:
        res = paired(data[f'pre_{key}'].to_numpy(float), data[f'post_{key}'].to_numpy(float))
        rows.append(dict(sample=name, outcome=label, role=role, **res))
    prim = [i for i, r in enumerate(rows) if r['role'] == 'Primary']
    for i, a in zip(prim, holm(np.array([rows[i]['p'] for i in prim]))):
        rows[i]['p_holm'] = a
    all_perf += rows
    t = pd.DataFrame([{
        'Outcome': r['outcome'], 'Role': r['role'], 'n': r['n'],
        'No feedback median [IQR]': f"{r['pre_median']:.1f} [{r['pre_iqr']}]",
        'Feedback median [IQR]': f"{r['post_median']:.1f} [{r['post_iqr']}]",
        'Mean change [95% CI]': f"{r['mean_diff']:+.1f} [{r['ci'][0]:.1f}, {r['ci'][1]:.1f}]",
        'Up / same / down': f"{r['up']} / {r['same']} / {r['down']}",
        'p': fmt_p(r.get('p_holm', r['p'])) + (' (Holm)' if 'p_holm' in r else ''),
        'r': f"{r['r']:.2f}", 'dz': f"{r['dz']:.2f}",
    } for r in rows])
    H(f'<h3>{name}</h3>' + t.to_html(index=False, border=0))
pd.DataFrame(all_perf).drop(columns='ci').to_csv(TABLES / '2_performance.csv', index=False)
H('<div class="figs">'
  + slope_plot(MAIN, 'depth_pct_5_6', '% compressions at 5-6 cm')
  + slope_plot(MAIN, 'rate_pct_100_120', '% rate at 100-120 /min')
  + slope_plot(MAIN, 'depth_mean_cm', 'Mean depth (cm)', target=(5, 6))
  + slope_plot(MAIN, 'rate_mean_cpm', 'Mean rate (/min)', target=(100, 120))
  + '</div><p class="note">Main sample. Blue = increased, red = decreased. Green band = guideline target.</p>')

# ── 3. Confidence ─────────────────────────────────────────────────────────
H('<h2>3. Self-rated confidence (1-5)</h2>')
c = m.dropna(subset=['conf_pre', 'conf_post'])
res = paired(c.conf_pre.to_numpy(float), c.conf_post.to_numpy(float))
conf = pd.DataFrame([{
    'n': res['n'], 'Before median [IQR]': f"{res['pre_median']:.0f} [{res['pre_iqr']}]",
    'After median [IQR]': f"{res['post_median']:.0f} [{res['post_iqr']}]",
    'Mean change [95% CI]': f"{res['mean_diff']:+.2f} [{res['ci'][0]:.2f}, {res['ci'][1]:.2f}]",
    'Up / same / down': f"{res['up']} / {res['same']} / {res['down']}", 'p': fmt_p(res['p']), 'r': f"{res['r']:.2f}",
}])
conf.to_csv(TABLES / '3_confidence.csv', index=False)
H(conf.to_html(index=False, border=0))
H(f'<p class="note">P04 and P06 have no post-session form, so n = {res["n"]}.</p>')

# ── 4. SUS ────────────────────────────────────────────────────────────────
H('<h2>4. Usability (SUS, 0-100)</h2>')
s = m.sus_score.dropna()
adj = lambda v: 'Excellent' if v >= 80.3 else 'Good' if v >= 68 else 'OK' if v >= 51 else 'Poor'
sus = pd.DataFrame([{
    'n': len(s), 'Mean (SD)': f'{s.mean():.1f} ({s.std():.1f})',
    '95% CI': '{:.1f}-{:.1f}'.format(*stats.t.interval(0.95, len(s) - 1, loc=s.mean(), scale=stats.sem(s))),
    'Median [IQR]': f'{s.median():.1f} [{s.quantile(.25):.1f}-{s.quantile(.75):.1f}]', 'Range': f'{s.min():.1f}-{s.max():.1f}',
    'Above 68 (average)': f'{(s > 68).sum()} of {len(s)}', 'Rating (Bangor)': adj(s.mean()),
}])
sus.to_csv(TABLES / '4_sus.csv', index=False)
H(sus.to_html(index=False, border=0))
items = m[[f'sus{i}' for i in range(1, 11)]].apply(pd.to_numeric, errors='coerce')
labels = ['Use frequently', 'Unnecessarily complex*', 'Easy to use', 'Need technical support*', 'Well integrated',
          'Inconsistent*', 'Quick to learn', 'Cumbersome*', 'Felt confident', 'Needed to learn a lot*']
it = pd.DataFrame({'Item': [f'{i + 1}. {l}' for i, l in enumerate(labels)],
                   'Median': items.median().values, 'Mean': items.mean().round(2).values})
it.to_csv(TABLES / '4_sus_items.csv', index=False)
H('<details><summary>SUS items (1-5 as ticked, * = negative item, lower is better)</summary>'
  + it.to_html(index=False, border=0) + '</details>')

# ── 5. Exploratory ────────────────────────────────────────────────────────
H('<h2>5. Exploratory (not corrected, hypothesis-generating)</h2>')
ex = []
for key, label in [('d_depth_pct', 'Change in % depth 5-6 cm'), ('d_rate_pct', 'Change in % rate 100-120')]:
    a, b = m[m.trained == 'Never trained'][key], m[m.trained == 'Trained'][key]
    u = stats.mannwhitneyu(a, b)
    ex.append({'Test': f'{label}: never trained vs trained', 'Result':
               f'median {a.median():+.1f} (n={len(a)}) vs {b.median():+.1f} (n={len(b)})', 'p': fmt_p(u.pvalue)})
for x, y, label in [('sus_score', 'd_depth_pct', 'SUS vs change in % depth'),
                    ('d_conf', 'd_depth_pct', 'Confidence change vs change in % depth'),
                    ('conf_pre', 'pre_depth_pct_5_6', 'Pre confidence vs no-feedback % depth')]:
    d2 = m[[x, y]].dropna()
    rho = stats.spearmanr(d2[x], d2[y])
    ex.append({'Test': label, 'Result': f'Spearman rho = {rho.statistic:.2f} (n={len(d2)})', 'p': fmt_p(rho.pvalue)})
ex = pd.DataFrame(ex)
ex.to_csv(TABLES / '5_exploratory.csv', index=False)
H(ex.to_html(index=False, border=0))

# ── 6. Per participant ────────────────────────────────────────────────────
pp = df[['participant', 'pilot', 'gender', 'elig_age', 'training_status', 'pre_session', 'post_rate_session', 'post_depth_session',
         'pre_depth_pct_5_6', 'post_depth_pct_5_6', 'pre_rate_pct_100_120', 'post_rate_pct_100_120',
         'pre_depth_mean_cm', 'post_depth_mean_cm', 'pre_rate_mean_cpm', 'post_rate_mean_cpm',
         'conf_pre', 'conf_post', 'sus_score', 'r3_flag']]
pp.to_csv(TABLES / '6_per_participant.csv', index=False)
H('<h2>6. Per participant</h2><div class="wide">' + pp.to_html(index=False, border=0, na_rep='', float_format=lambda v: f'{v:.1f}') + '</div>')

page = f"""<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>CPR Assist Study Report</title><style>
:root{{--bg:#fff;--fg:#1d1d1f;--muted:#666;--line:#ddd;--head:#f3f5f8}}
@media (prefers-color-scheme:dark){{:root{{--bg:#16181c;--fg:#e8e8e8;--muted:#a0a0a0;--line:#333;--head:#22262c}} img{{background:#fff;border-radius:6px}}}}
body{{background:var(--bg);color:var(--fg);font:15px/1.5 system-ui,sans-serif;max-width:1100px;margin:0 auto;padding:24px 16px}}
h1{{font-size:24px;margin:0 0 4px}} h2{{margin-top:36px;border-bottom:1px solid var(--line);padding-bottom:4px}} h3{{font-size:15px}}
table{{border-collapse:collapse;font-size:13px;margin:8px 0}} th,td{{padding:5px 9px;border-bottom:1px solid var(--line);text-align:left;vertical-align:top}}
th{{background:var(--head)}} .note{{color:var(--muted);font-size:13px}} .figs{{display:flex;flex-wrap:wrap;gap:8px}} .figs img{{width:250px}}
.wide{{overflow-x:auto}} details{{margin:8px 0}}</style></head><body>
<h1>CPR Assist Glove: user study results</h1>
<p class="note">Day 1, within-subject: 2 trials, no feedback then feedback. Generated by scripts/study_report.py from the raw database export.
P20 and P21 questionnaires are a draft transcription awaiting a second check.</p>
{''.join(html)}</body></html>"""
(DIR / 'study_report.html').write_text(page, encoding='utf-8')
print(pd.DataFrame(all_perf)[['sample', 'outcome', 'n', 'pre_median', 'post_median', 'mean_diff', 'up', 'down', 'p', 'p_holm', 'r', 'dz']]
      .to_string(index=False, float_format=lambda v: f'{v:.3g}'))
print(); print(conf.to_string(index=False)); print(); print(sus.to_string(index=False)); print(); print(ex.to_string(index=False))
print(); print(sample.to_string(index=False))
