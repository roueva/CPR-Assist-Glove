"""Supervisor summary: one plain table and two before/after figures.

Usage: python -I scripts/study_figures.py [exportDir]
Reads paired_pre_post.csv and questionnaires_combined.csv.
Writes figures/fig1_depth.png, figures/fig2_rate.png, figures/summary_table.csv and supervisor_summary.html.
"""
import base64
import sys
from pathlib import Path

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from scipy import stats

DIR = Path(sys.argv[1] if len(sys.argv) > 1 else 'C:/Users/evaro/cpr_backups/study_export')
OUT = DIR / 'figures'
OUT.mkdir(exist_ok=True)

INK, MUTED = '#0b0b0b', '#52514e'

perf = pd.read_csv(DIR / 'paired_pre_post.csv')
q = pd.read_csv(DIR / 'questionnaires_combined.csv', dtype={'participant': str})
df = perf.merge(q, on='participant', how='left')
for c in ['conf_pre', 'conf_post', 'sus_score']:
    df[c] = pd.to_numeric(df[c], errors='coerce')


def fmt_p(p):
    return '< 0.001' if p < 0.001 else f'{p:.3f}'


def row(label, pre, post, unit, better='up', digits=1):
    pre, post = df[pre].to_numpy(float), df[post].to_numpy(float)
    d = post - pre
    improved = int((d > 0).sum() if better == 'up' else (d < 0).sum()) if better else None
    return {
        'Measure': label,
        'Without feedback (median)': f'{np.median(pre):.{digits}f}{unit}',
        'With feedback (median)': f'{np.median(post):.{digits}f}{unit}',
        'Improved': f'{improved} of {len(d)}' if better else 'n/a',
        'p (Wilcoxon)': fmt_p(stats.wilcoxon(post, pre).pvalue),
    }


table = pd.DataFrame([
    row('Compressions at 5-6 cm depth', 'pre_depth_pct_5_6', 'post_depth_pct_5_6', '%'),
    row('Compressions at 100-120 /min', 'pre_rate_pct_100_120', 'post_rate_pct_100_120', '%'),
    row('Mean depth', 'pre_depth_mean_cm', 'post_depth_mean_cm', ' cm', better=None, digits=2),
    row('Mean rate', 'pre_rate_mean_cpm', 'post_rate_mean_cpm', ' /min', better=None, digits=0),
    row('Confidence (1-5)', 'conf_pre', 'conf_post', '', digits=0),
])
sus = df.sus_score
table.loc[len(table)] = {
    'Measure': 'Usability (SUS, 0-100)', 'Without feedback (median)': '',
    'With feedback (median)': f'{sus.mean():.1f} mean (SD {sus.std():.1f}), "Good"',
    'Improved': f'{(sus > 68).sum()} of {sus.notna().sum()} above average (68)', 'p (Wilcoxon)': '',
}
table.to_csv(OUT / 'summary_table.csv', index=False)


plt.rcParams.update({'font.family': 'Times New Roman', 'font.size': 10})


def panel(ax, key, title):
    pre, post = df[f'pre_{key}'].to_numpy(float), df[f'post_{key}'].to_numpy(float)
    for a, b in zip(pre, post):
        ax.plot([1, 2], [a, b], color='0.8', lw=0.6, zorder=1)
    ax.boxplot([pre, post], widths=0.4, showfliers=False, zorder=2,
               medianprops=dict(color='black'), boxprops=dict(color='black'))
    ax.scatter(np.ones(len(pre)), pre, s=10, color='0.4', zorder=3)
    ax.scatter(np.full(len(post), 2), post, s=10, color='0.4', zorder=3)
    p = stats.wilcoxon(post, pre).pvalue
    ax.plot([1, 1, 2, 2], [101, 104, 104, 101], color='black', lw=0.8)
    ax.text(1.5, 106, f'p {fmt_p(p)}' if p < 0.001 else f'p = {fmt_p(p)}', ha='center')
    ax.set_title(title)
    ax.set_xticks([1, 2], ['No feedback', 'Feedback'])
    ax.set_ylim(-3, 115)


fig, axes = plt.subplots(1, 2, figsize=(7, 3.6), sharey=True)
panel(axes[0], 'depth_pct_5_6', '(a) Depth 5-6 cm')
panel(axes[1], 'rate_pct_100_120', '(b) Rate 100-120 /min')
axes[0].set_ylabel('Compressions in target range (%)')
fig.tight_layout()
fig.savefig(OUT / 'fig_feedback_effect.png', dpi=300, bbox_inches='tight', facecolor='white')
fig.savefig(OUT / 'fig_feedback_effect.pdf', bbox_inches='tight', facecolor='white')
plt.close(fig)


# Academic table: median (IQR), Wilcoxon p, rank-biserial r. Horizontal rules only.
def acad_row(label, key, digits=1):
    pre, post = df[f'pre_{key}'].to_numpy(float), df[f'post_{key}'].to_numpy(float)
    d = (post - pre)[post != pre]
    ranks = stats.rankdata(np.abs(d))
    r = (ranks[d > 0].sum() - ranks[d < 0].sum()) / ranks.sum()
    mi = lambda v: f'{np.median(v):.{digits}f} ({np.percentile(v, 25):.{digits}f}-{np.percentile(v, 75):.{digits}f})'
    return [label, mi(pre), mi(post), fmt_p(stats.wilcoxon(post, pre).pvalue), f'{r:.2f}']


df['pre_conf'], df['post_conf'] = df.conf_pre, df.conf_post
acad = [
    acad_row('Depth in 5-6 cm (%)', 'depth_pct_5_6'),
    acad_row('Rate in 100-120 /min (%)', 'rate_pct_100_120'),
    acad_row('Mean depth (cm)', 'depth_mean_cm', 2),
    acad_row('Mean rate (/min)', 'rate_mean_cpm', 0),
    acad_row('Confidence (1-5)', 'conf', 0),
]
head = ['Measure', 'No feedback', 'Feedback', 'p', 'r']
xs, aligns = [0.0, 0.40, 0.62, 0.84, 0.95], ['left', 'center', 'center', 'center', 'center']
fig, ax = plt.subplots(figsize=(6.8, 2.4))
ax.axis('off')
n_rows = len(acad) + 1
y = lambda i: 1 - (i + 0.5) / (n_rows + 0.2)
for x, h, a in zip(xs, head, aligns):
    ax.text(x, y(0), h, ha=a, va='center', fontweight='bold')
for i, rowv in enumerate(acad, 1):
    for x, v, a in zip(xs, rowv, aligns):
        ax.text(x, y(i), v, ha=a, va='center')
for yy, lw in ((1.0, 1.2), (y(0) - 0.5 / (n_rows + 0.2), 0.6), (y(n_rows - 1) - 0.5 / (n_rows + 0.2), 1.2)):
    ax.plot([0, 1], [yy, yy], color='black', lw=lw, clip_on=False)
ax.text(0, -0.08, f'Values are median (IQR), n = {len(df)}. p: Wilcoxon signed-rank. r: matched-pairs rank-biserial correlation.\n'
        f'SUS (feedback session): mean {sus.mean():.1f} (SD {sus.std():.1f}).', va='top', fontsize=8.5)
ax.set_xlim(0, 1)
ax.set_ylim(0, 1)
fig.savefig(OUT / 'table_results.png', dpi=300, bbox_inches='tight', facecolor='white')
fig.savefig(OUT / 'table_results.pdf', bbox_inches='tight', facecolor='white')
plt.close(fig)


def img(name):
    return f'<img alt="{name}" src="data:image/png;base64,{base64.b64encode((OUT / name).read_bytes()).decode()}">'


html = f'''<!doctype html><html><head><meta charset="utf-8"><title>CPR Assist study summary</title>
<style>
body{{font-family:Segoe UI,Arial,sans-serif;color:{INK};background:#fff;max-width:900px;margin:32px auto;padding:0 16px}}
h1{{font-size:20px;margin-bottom:4px}} p{{color:{MUTED};font-size:13px;margin-top:0}}
table{{border-collapse:collapse;width:100%;font-size:13px;margin:16px 0 24px}}
th,td{{text-align:left;padding:8px 10px;border-bottom:1px solid #e5e5e2}} th{{color:{MUTED};font-weight:600}}
.figs{{display:flex;flex-wrap:wrap;gap:24px}} .figs img{{width:100%;max-width:860px}}
</style></head><body>
<h1>CPR Assist glove: effect of real-time feedback</h1>
<p>{len(df)} participants (P01-P21). Each did about 1 minute of CPR on a manikin without feedback, then with feedback, on the same day.
Wilcoxon signed-rank test, paired. Setup presses (R1) and double counts / pauses (R2) removed before analysis.</p>
{table.to_html(index=False, border=0)}
<div class="figs">{img('fig_feedback_effect.png')}</div>
<p>Box: median and interquartile range. Dots: individual participants, with faint lines joining each person's two sessions.
p: Wilcoxon signed-rank test.</p>
</body></html>'''
(DIR / 'supervisor_summary.html').write_text(html, encoding='utf-8')
print(table.to_string(index=False))
