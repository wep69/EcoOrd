"""Independent numerical examples of the formulas; not an R execution."""
import json
from pathlib import Path
import numpy as np
from scipy.linalg import subspace_angles
from itertools import combinations
checks = {}
def check(name, ok):
    checks[name] = bool(ok)
    assert ok, name
rng = np.random.default_rng(2026)
x = rng.normal(size=(40, 3)); x -= x.mean(0)
q = np.linalg.qr(rng.normal(size=(3,3)))[0]
def geometry(x,y):
    x=x-x.mean(0); y=y-y.mean(0)
    u,s,_=np.linalg.svd(x,full_matrices=False)
    v,t,_=np.linalg.svd(y,full_matrices=False)
    a=u[:,s>s[0]*1e-8]; b=v[:,t>t[0]*1e-8]
    c=np.linalg.svd(a.T@b,compute_uv=False)
    angle=np.degrees(np.arccos(np.clip(c,0,1)))
    dist=np.linalg.norm(a@a.T-b@b.T)
    sim=np.linalg.svd(x.T@y,compute_uv=False).sum()/np.linalg.norm(x)/np.linalg.norm(y)
    return sim,angle,dist,a.shape[1],b.shape[1]
r,ang,d,_,_=geometry(x,3*x@q+5)
check('rotation_scale_translation_similarity',abs(r-1)<1e-12)
check('rotation_angles',max(ang)<1e-5)
check('rotation_projector_distance',d<1e-12)
z=rng.normal(size=x.shape)
_,ang,dist,_,_=geometry(x,z)
check('angles_external_scipy',np.max(abs(np.sort(ang)-np.sort(np.degrees(subspace_angles(x,z-z.mean(0)) ))))<1e-10)
check('projector_identity',abs(dist-np.sqrt(6-2*np.sum(np.cos(np.radians(ang))**2)))<1e-12)
_,ang,d,r1,r2=geometry(x,x[:,:2])
check('rank_loss_not_zero_distance',r1==3 and r2==2 and abs(d-1)<1e-12)
check('rank_loss_common_angles_near_zero',max(ang)<1e-5)
# Joint criterion: valid, partial, rank loss, failed, nonconverged, missing geometry.
rank=np.array([1,1,0,np.nan,np.nan,1]); joint=np.array([1,0,0,np.nan,np.nan,np.nan]); B=len(joint)
check('rank_frequency',np.nansum(rank)/np.isfinite(rank).sum()==.75)
check('rank_support_attempted',np.nansum(rank)/B==.5)
check('joint_conditional',np.nansum(joint)/np.isfinite(joint).sum()==1/3)
check('joint_attempted',np.nansum(joint)/B==1/6)
check('unknowns_retained',np.isnan(joint).sum()==3)
check('third_axis_insufficient_attempted_support',np.nansum(joint)/B<.8)
check('all_pairs',len(list(combinations(range(5),2)))==10)
check('validity_min_count',np.isfinite(joint).sum()<4)
out={'independent_python_not_R':True,'checks':checks,'passed':sum(checks.values()),'total':len(checks)}
Path(__file__).with_name('verificacao_estabilidade_07E.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
