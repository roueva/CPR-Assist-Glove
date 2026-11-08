"""Paired pre/post statistics on the cleaned study data.

Usage: python -I scripts/study_stats.py [exportDir]
Reads paired_pre_post.csv (from clean_study.js) and each session.csv for the raw app values.
Writes paired_stats.csv. Nothing in the export folder is modified.
"""
import sys
from pathlib import Path

import numpy as np
import pandas as pd
from scipy import stats

DIR = Path(sys.argv[1] if len(sys.argv) > 1 else 'C:/Users/evaro/cpr_backups/study_export')
R3_FLAGGED = {'P04', 'P09'}
RATE_TARGET = 110.0
DEPTH_TARGET = 5.5

p = pd.read_csv(DIR / 'paired_pre_post.csv')
for tp in ('pre', 'post'):
    p[f'{tp}_rate_dev'] = (p[f'{tp}_rate_mean_cpm'] - RATE_TARGET).abs()
    p[f'{tp}_depth_dev'] = (p[f'{tp}_depth_mean_cm'] - DEPTH_TARGET).abs()

# Raw app values (no R1/R2), for the with/without comparison.
def app_value(pid, session_id, col):
    for f in (DIR / pid).glob('*/session.csv'):
        s = pd.read_csv(f)
        if int(s['id'][0]) == int(session_id):
            return float(s[col][0])
    raise ValueError(f'{pid} session {session_id} not found')

p['pre_rate_app'] = [app_value(r.participant, r.pre_session, 'average_frequency') for r in p.itertuples()]
p['post_rate_app'] = [app_value(r.participant, r.post_rate_session, 'average_frequency') for r in p.itertuples()]
p['pre_rate_app_dev'] = (p['pre_rate_app'] - RATE_TARGET).abs()
p['post_rate_app_dev'] = (p['post_rate_app'] - RATE_TARGET).abs()

METRICS = [
    ('depth_pct_5_6', '% compressions 5-6 cm', 'primary'),
    ('rate_pct_100_120', '% intervals 100-120 /min (R2)', 'primary'),
    ('depth_dev', '|mean depth - 5.5| cm', 'secondary'),
    ('rate_dev', '|mean rate - 110| /min (R2)', 'secondary'),
    ('depth_mean_cm', 'mean depth cm', 'descriptive'),
    ('rate_mean_cpm', 'mean rate /min (R2)', 'descriptive'),
    ('rate_app_dev', '|mean rate - 110| /min (app, no R1/R2)', 'without rules'),
]


def test(df, key):
    pre, post = df[f'pre_{key}'].to_numpy(float), df[f'post_{key}'].to_numpy(float)
    d = post - pre
    n = len(d)
    t = stats.ttest_rel(post, pre)
    w = stats.wilcoxon(post, pre)
    nz = d[d != 0]
    ranks = stats.rankdata(np.abs(nz))
    rbc = (ranks[nz > 0].sum() - ranks[nz < 0].sum()) / ranks.sum()
    ci = stats.t.interval(0.95, n - 1, loc=d.mean(), scale=stats.sem(d))
    return dict(n=n, pre_median=np.median(pre), post_median=np.median(post),
                pre_mean=pre.mean(), post_mean=post.mean(), mean_diff=d.mean(),
                ci95_low=ci[0], ci95_high=ci[1], increased=int((d > 0).sum()), decreased=int((d < 0).sum()),
                shapiro_p=stats.shapiro(d).pvalue, t_p=t.pvalue, cohen_dz=d.mean() / d.std(ddof=1),
                wilcoxon_p=w.pvalue, rank_biserial=rbc)


rows = []
for label, df in (('all 21', p), ('without R3-flagged (P04, P09)', p[~p.participant.isin(R3_FLAGGED)])):
    res = [dict(analysis=label, metric=name, role=role, **test(df, key)) for key, name, role in METRICS]
    # Holm correction across the two primary outcomes (Wilcoxon).
    prim = [r for r in res if r['role'] == 'primary']
    order = sorted(range(len(prim)), key=lambda i: prim[i]['wilcoxon_p'])
    running = 0.0
    for rank, i in enumerate(order):
        running = max(running, min(1.0, prim[i]['wilcoxon_p'] * (len(prim) - rank)))
        prim[i]['wilcoxon_p_holm'] = running
    rows += res

out = pd.DataFrame(rows)
out.to_csv(DIR / 'paired_stats.csv', index=False, float_format='%.4g')
pd.set_option('display.width', 250)
print(out[['analysis', 'metric', 'n', 'pre_median', 'post_median', 'mean_diff', 'ci95_low', 'ci95_high',
           'increased', 'decreased', 'shapiro_p', 'wilcoxon_p', 'wilcoxon_p_holm', 'rank_biserial', 't_p', 'cohen_dz']]
      .to_string(index=False, float_format=lambda v: f'{v:.3g}'))
