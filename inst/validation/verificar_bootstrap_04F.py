"""Independent mathematical examples, not execution of EcoOrd R code."""
import json
from pathlib import Path
import numpy as np
rng = np.random.default_rng(20261215)
groups = [np.arange(2), np.arange(2,5), np.arange(5,9)]
whole_ok = True
block_ok = True
for _ in range(1000):
    chosen = rng.integers(0, len(groups), len(groups))
    draw = np.concatenate([groups[j] for j in chosen])
    counts = np.bincount(draw, minlength=9)
    whole_ok &= all(np.all(counts[g] == np.sum(chosen == j)) for j,g in enumerate(groups))
    within = np.concatenate([rng.choice(g, len(g), replace=True) for g in groups])
    block_ok &= all(np.isin(within,g).sum() == len(g) for g in groups)
x = np.array([[-3,1],[-1,-1],[1,-1],[3,1]],float)
q = np.array([[0,1],[-1,0]])
y = 2*x@q + np.array([4,5]); y -= y.mean(axis=0)
u,s,vt = np.linalg.svd(y.T@x); rot = u@vt
aligned = y@rot
sim = s.sum() / (np.linalg.norm(x)*np.linalg.norm(y))
v = np.array([[.2,.8],[.4,.6],[np.nan,.5],[.6,.4]])
inclusion = np.array([[0,1],[0,1],[np.nan,np.nan],[1,0]])
counts = np.isfinite(v).sum(axis=0); rank_n = np.isfinite(inclusion).sum(axis=0)
coverage = .95
valid = (counts >= 2) & (counts/4 >= .8)
interval = [np.quantile(v[np.isfinite(v[:,j]),j],[(1-coverage)/2,(1+coverage)/2]).tolist() if valid[j] else None for j in range(2)]
result = dict(scope="independent Python examples; R execution and coverage calibration pending",draws_checked=1000,whole_cluster_ok=bool(whole_ok),fixed_block_ok=bool(block_ok),orthogonality_error=float(np.max(np.abs(rot.T@rot-np.eye(2)))),alignment_error_no_dilation=float(np.max(np.abs(aligned-2*x))),procrustes_similarity=float(sim),valid_counts=counts.tolist(),rank_counts=rank_n.tolist(),top_frequency=(np.nansum(inclusion,axis=0)/rank_n).tolist(),interval=interval)
assert whole_ok and block_ok and result['alignment_error_no_dilation'] < 1e-12
assert counts.tolist()==[3,4] and rank_n.tolist()==[3,3] and interval[0] is None
out = Path(__file__).with_name('verificacao_bootstrap_04F.json')
out.write_text(json.dumps(result,indent=2)+'\n',encoding='utf8')
print(json.dumps(result,indent=2))
