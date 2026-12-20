"""Independent mathematical check, not execution of the R package."""
import json
import numpy as np
from pathlib import Path
rng = np.random.default_rng(20261215)
x = rng.normal(size=(20,3))
q, _ = np.linalg.qr(rng.normal(size=(3,3)))
y = 7.5*x@q + np.array([3,-4,7])
def normalize(a):
    a = a-a.mean(axis=0)
    return a/np.linalg.norm(a)
def compare(x,y):
    a,b = normalize(x),normalize(y)
    u,s,vt = np.linalg.svd(b.T@a)
    rot = u@vt
    r=s.sum()
    ss=np.sum((a-b@rot)**2)
    return r,ss,np.max(np.abs(rot.T@rot-np.eye(rot.shape[0])))
r,ss,err=compare(x,y)
y[2,0]+=2
r2,ss2,err2=compare(x,y)
result={'seed':20261215,'n':20,'dimension':3,'invariant_similarity_error':float(abs(1-r)),
        'invariant_aligned_ss':float(ss),'perturbed_similarity':float(r2),
        'residual_identity_error':float(abs(ss2-2*(1-r2))),
        'orthogonality_error':float(max(err,err2)), 'runtime':'Python/NumPy only'}
assert max(result['invariant_similarity_error'],ss,result['residual_identity_error'],result['orthogonality_error'])<1e-12
assert 0<r2<1
out=Path(__file__).with_name('verificacao_procrustes_05F.json')
out.write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,indent=2))
