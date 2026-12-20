"""Independent Euclidean identities, not an EcoOrd runtime test."""
import json
from pathlib import Path
import numpy as np
from scipy.spatial.distance import pdist, squareform

rng = np.random.default_rng(20261217)
g = np.repeat([0, 1], [24, 12]); n = len(g)
z = rng.normal(size=(n, 3)); z[g == 1] *= 2

def f(x):
    x = np.asarray(x).reshape(n, -1)
    means = np.stack([x[g == k].mean(0) for k in (0, 1)])
    ssb = sum((g == k).sum()*np.sum((means[k]-x.mean(0))**2) for k in (0, 1))
    ssw = np.sum((x-means[g])**2)
    return ssb/(ssw/(n-2))

def centroid(x):
    return np.linalg.norm(x-np.stack([x[g == k].mean(0) for k in (0,1)])[g], axis=1)

def f_projection(x):
    x = np.asarray(x).reshape(n,-1)
    a = np.column_stack([np.ones(n),g]); q = np.linalg.qr(a)[0]; pred = q@(q.T@x)
    return np.sum((pred-x.mean(0))**2)/(np.sum((x-pred)**2)/(n-2))

checks = {}
def check(name, condition):
    checks[name] = bool(condition)
    assert condition, name
v = centroid(z)
shifted = z.copy(); shifted[g==1] += [5,2,1]
check('group_translation_invariance', np.allclose(v,centroid(shifted)))
scaled = z.copy(); scaled[g==1] *= 3
check('group_scaling', np.allclose(centroid(scaled),v*np.where(g==1,3,1)))
D2 = squareform(pdist(z))**2; total = D2.sum()/(2*n)
within = sum(D2[np.ix_(g==k,g==k)].sum()/(2*(g==k).sum()) for k in (0,1))
check('distance_pseudo_F', np.isclose(f(z),(total-within)/(within/(n-2))))
check('centroid_distances_from_pairwise', all(np.allclose(v[g==k]**2, D2[np.ix_(g==k,g==k)].mean(1)-D2[np.ix_(g==k,g==k)].mean()/2) for k in (0,1)))
check('observed_ANOVA_QR', np.isclose(f(v), f_projection(v)))
res = v-np.array([v[g==k].mean() for k in (0,1)])[g]
indices = [rng.permutation(n) for _ in range(39)]
null = np.array([f(res[i]) for i in indices]); null_qr = np.array([f_projection(res[i]) for i in indices])
check('permuted_residual_ANOVA_QR',np.allclose(null,null_qr))
check('plus_one_p', np.isclose((1+np.sum(null>=f(v)-np.sqrt(np.finfo(float).eps)))/40, (1+np.sum(null_qr>=f_projection(v)-np.sqrt(np.finfo(float).eps)))/40))
# Gaussian sample-centre variance: Var(X_i - Xbar) = (1 - 1/n) Sigma.
check('gaussian_bias_scale_identity', all(np.isclose((1-1/m)*m/(m-1),1) for m in [12,18,24]))
check('allocation_correction_differs', np.sqrt(12/11)>np.sqrt(24/23))
loc = [True,False,True,None,None]; disp = [True,True,False,True,None]
complete = [(a,b) for a,b in zip(loc,disp) if a is not None and b is not None]
check('joint_state_accounting',len(complete)==3 and len(loc)-len(complete)==2 and sum(complete.count(x) for x in [(False,False),(True,False),(False,True),(True,True)])==3)
check('all_attempt_bounds', sum(x is True for x in loc)/5==.4 and (sum(x is True for x in loc)+loc.count(None))/5==.8)
check('cell_counts',3*2*2*2*2==48 and 2*48==96)
result={'checks':checks,'passed':sum(checks.values()),'total':len(checks),'native_R':'NOT_RUN'}
print(json.dumps(result,indent=2)); Path(__file__).with_name('verificacao_calibracao_08D.json').write_text(json.dumps(result,indent=2)+'\n')
