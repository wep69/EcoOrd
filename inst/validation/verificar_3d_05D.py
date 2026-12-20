"""Independent numerical checks, not execution of the R package."""
import numpy as np
from scipy.stats import chi2, f
import json
rng=np.random.default_rng(2026)
z=rng.normal(size=(30,3)) @ np.array([[2,.4,.1],[0,1,.3],[0,0,.5]])
S=np.cov(z,rowvar=False); center=z.mean(axis=0); vals,V=np.linalg.eigh(S)
t=np.linspace(0,2*np.pi,81)
res={"scope":"independent numerical identities; not R execution"}
for kind,h in [("dispersion",chi2.ppf(.95,3)),("confidence",3*29/(30*27)*f.ppf(.95,3,27))]:
    A=V@np.diag(np.sqrt(h*vals)); errs=[]; perr=[]
    for k in range(3):
        U=np.zeros((len(t),3)); U[:,[j for j in range(3) if j!=k]]=np.c_[np.cos(t),np.sin(t)]
        W=U@A.T; errs.append(np.max(np.abs(np.einsum('ij,jk,ik->i',W,np.linalg.inv(S),W)-h)))
    for j in [[0,1],[0,2],[1,2]]:
        C=S[np.ix_(j,j)]; e,Q=np.linalg.eigh(C); W=np.c_[np.cos(t),np.sin(t)]@np.diag(np.sqrt(e*h))@Q.T
        perr.append(np.max(np.abs(np.einsum('ij,jk,ik->i',W,np.linalg.inv(C),W)-h)))
    res[kind]={"boundary_max_error":float(max(errs)),"projected_boundary_max_error":float(max(perr)),"multiplier":float(h)}
assert max(r[k] for r in [res['dispersion'],res['confidence']] for k in ['boundary_max_error','projected_boundary_max_error']) < 1e-10
print(json.dumps(res,indent=2))
