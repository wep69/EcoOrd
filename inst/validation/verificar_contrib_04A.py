"""Independent CA geometry reference, not execution of EcoOrd."""
import json
import numpy as np
x = np.array([[5,4,6],[1,2,2],[2,1,1],[3,3,4]], dtype=float)
p = x/x.sum(); r=p.sum(axis=1); c=p.sum(axis=0)
u,s,vt=np.linalg.svd((p-np.outer(r,c))/np.sqrt(np.outer(r,c)), full_matrices=False)
k=min(x.shape)-1
u=u[:,:k]; v=vt[:k,:].T; eig=s[:k]**2
out={}
for label, basis, w in [('sites',u,r),('species',v,c)]:
    z=basis*s[:k]/np.sqrt(w[:,None]); a=w[:,None]*z*z
    rel=a/a.sum(axis=0); cos=z*z/(z*z).sum(axis=1,keepdims=True)
    z2=z*17; a2=w[:,None]*z2*z2
    out[label]={'absolute_sum_error':float(np.max(np.abs(a.sum(axis=0)-eig))), 'relative_sum_error':float(np.max(np.abs(rel.sum(axis=0)-1))), 'cos2_sum_error':float(np.max(np.abs(cos.sum(axis=1)-1))), 'scale_invariance_error':float(np.max(np.abs(rel-a2/a2.sum(axis=0)))), 'svd_relative_error':float(np.max(np.abs(rel-basis*basis)))}
assert max(v for row in out.values() for v in row.values())<1e-12
print(json.dumps({'eigenvalues':eig.tolist(),'errors':out,'scope':'Independent Python SVD, not R execution'},indent=2))
