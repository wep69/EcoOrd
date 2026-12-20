"""Independent algebra checks, not execution of EcoOrd R code."""
import json
from pathlib import Path
import numpy as np

z = np.array([[-2.,1.],[-1.,-1.],[0.,2.],[1.,0.],[2.,-2.]])
x = np.array([[3.,0.],[1.,1.],[0.,2.],[4.,3.],[2.,1.]])
a = np.array([[.3,-.4],[-.8,.2],[.2,.7]])
m = 2.7
norm = lambda x: np.linalg.norm(x,axis=1)
angles = lambda x: (x @ x.T)/np.outer(norm(x),norm(x))
weighted = x.T @ z / x.sum(axis=0)[:,None]
reference = np.array([np.average(z,axis=0,weights=w) for w in x.T])
eigen = np.array([.8,.25]); lc2 = z; lc1 = lc2*np.sqrt(eigen)
res = {'scope':'Independent numerical identities; not R package execution',
       'arrow_length_ratio_error':float(np.max(np.abs(norm(m*a)/norm(a)-m))),
       'arrow_angle_cosine_error':float(np.max(np.abs(angles(m*a)-angles(a)))),
       'supplementary_centroid_error':float(np.max(np.abs(weighted-reference))),
       'ncca_lc_scaling_error':float(np.max(np.abs(lc1/np.sqrt(eigen)-lc2)))}
assert max(v for v in res.values() if isinstance(v,float)) < 1e-12
Path(__file__).with_name('verificacao_constrained_05C.json').write_text(json.dumps(res,indent=2)+'\n',encoding='utf-8')
print(json.dumps(res,indent=2))
