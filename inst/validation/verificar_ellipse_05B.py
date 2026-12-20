"""Independent check of the region formulas; not an execution of R."""
import numpy as np
from scipy.stats import chi2, f
import json
z=np.array([[0.,0.],[1,0],[0,2],[1,2],[2,1]])
n=len(z); S=np.cov(z,rowvar=False); v,U=np.linalg.eigh(S)
angle=np.linspace(0,2*np.pi,121); unit=np.column_stack([np.cos(angle),np.sin(angle)])
results={}
for kind,a in [('dispersion',chi2.ppf(.95,2)),('conditional_mean',2*(n-1)/(n*(n-2))*f.ppf(.95,2,n-2))]:
    pts=unit@np.diag(np.sqrt(a*v))@U.T
    q=np.einsum('ij,jk,ik->i',pts,np.linalg.inv(S),pts)
    err=float(np.max(np.abs(q-a)))
    assert err<1e-10
    results[kind]={'multiplier':float(a),'max_boundary_error':err,'vertices':len(pts)}
print(json.dumps(results,indent=2))
