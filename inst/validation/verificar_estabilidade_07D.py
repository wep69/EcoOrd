"""Independent numeric fixtures; does not execute or certify the R implementation."""
import json
from pathlib import Path
import numpy as np
from scipy.stats import rankdata, spearmanr, kendalltau

ref = np.array([3., 2., 1.])
v = np.array([[3.,2.,1.],[1.,2.,3.],[3.,3.,1.],[np.nan,2.,1.],[np.nan]*3])
valid = v[np.isfinite(v).all(axis=1)]
ranks = np.array([rankdata(-x,method='min') for x in valid])
p = (ranks<=1).mean(axis=0)
rho = np.array([spearmanr(ref,x).statistic for x in valid])
tau = np.array([kendalltau(ref,x).statistic for x in valid])
def angle(u,v,tol=0):
    u,v = np.array(u,dtype=float),np.array(v,dtype=float)
    if not np.isfinite(u).all() or not np.isfinite(v).all(): return None
    if min(np.linalg.norm(u),np.linalg.norm(v))<=tol: return None
    u,v = u/np.linalg.norm(u),v/np.linalg.norm(v)
    return float(np.degrees(2*np.arctan2(np.linalg.norm(u-v),np.linalg.norm(u+v))))
checks = {
    'complete_rank_draws':len(valid)==3,
    'metric_counts':np.isfinite(v).sum(axis=0).tolist()==[3,4,4],
    'competition_tie':ranks[2].tolist()==[1,1,3],
    'top_frequency':bool(np.allclose(p,[2/3,1/3,1/3])),
    'spearman_extremes':bool(np.allclose(rho[:2],[1,-1])),
    'kendall_extremes':bool(np.allclose(tau[:2],[1,-1])),
    'zero_direction':angle([1,0],[0,0]) is None,
    'orthogonal_direction':angle([1,0],[0,1])==90,
    'opposed_direction':angle([1,0],[-1,0])==180,
    'missing_direction':angle([1,0],[np.nan,1]) is None,
    'sign_partition':bool(np.isclose(sum(np.mean(np.array([-1,0,1])==x) for x in [-1,0,1]),1)),
    'frequency_mcse':bool(np.isclose(np.sqrt(p[0]*(1-p[0])/len(valid)),np.sqrt(2/27))),
}
checks = {k:bool(x) for k,x in checks.items()}
result = dict(scope='Independent Python numeric fixtures, not R execution',checks=checks,passed=sum(checks.values()),total=len(checks),top_frequency=p.tolist(),spearman=rho.tolist(),kendall=tau.tolist())
Path(__file__).with_name('verificacao_estabilidade_07D.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,indent=2)); assert all(checks.values())
