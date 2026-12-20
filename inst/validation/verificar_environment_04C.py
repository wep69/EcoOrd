"""Independent weighted correlation and partial projection identity check."""
import numpy as np
import json
from pathlib import Path
w=np.array([1,2,3,4,5,6],float); w/=w.sum()
x=np.array([2,4,3,9,5,7],float); y=np.array([1,3,4,6,4,8],float); z=np.array([0,1,0,1,1,2],float)
def center(a): return np.sqrt(w)*(a-w@a)
def cor(a,b): return float(a@b/np.linalg.norm(a)/np.linalg.norm(b))
r=cor(center(x),center(y)); cov=np.cov(np.stack([x,y]),aweights=w,ddof=0); ref=cov[0,1]/np.sqrt(cov[0,0]*cov[1,1])
q=center(z); q/=np.linalg.norm(q)
res=lambda a: center(a)-q*(q@center(a))
p=cor(res(x),res(y)); rxz=cor(center(x),center(z)); ryz=cor(center(y),center(z)); p_ref=(r-rxz*ryz)/np.sqrt((1-rxz**2)*(1-ryz**2))
out={'weighted_correlation':r,'weighted_covariance_reference':float(ref),'absolute_error':float(abs(r-ref)),'partial_qr':p,'partial_formula_reference':float(p_ref),'partial_absolute_error':float(abs(p-p_ref)),'residual_orthogonality_max':float(max(abs(q@res(x)),abs(q@res(y))))}
assert max(out['absolute_error'],out['partial_absolute_error'],out['residual_orthogonality_max'])<1e-12
Path(__file__).with_name('verificacao_environment_04C.json').write_text(json.dumps(out,indent=2)+'\n'); print(json.dumps(out,indent=2))
