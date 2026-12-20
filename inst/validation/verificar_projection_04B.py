"""Independent algebraic reference, not execution of EcoOrd in R."""
import json
import numpy as np
z=np.array([[-2,2],[-1,0],[0,1],[1,3],[2,2],[3,5]],float)
y=np.array([1,0,3,2,4,5],float)
centroid=y@z/y.sum()
centroid_ref=np.array([sum(y*z[:,j])/sum(y) for j in range(z.shape[1])])
Z=z-z.mean(axis=0); Y=y-y.mean()
Q,_=np.linalg.qr(Z)
r2_qr=np.sum((Q.T@Y)**2)/np.sum(Y**2)
a=np.column_stack((np.ones(len(y)),z))
b=np.linalg.lstsq(a,y,rcond=None)[0]
r2_lm=1-np.sum((y-a@b)**2)/np.sum(Y**2)
r=np.corrcoef(np.column_stack((z,y)).T)[-1,:2]
share=(centroid-z.mean(axis=0))**2
share=share/share.sum()
assert abs(r2_qr-r2_lm)<1e-12
assert np.max(np.abs(centroid-centroid_ref))<1e-12
assert r2_lm<=1 and sum(r**2)>1
print(json.dumps(dict(weighted_centroid=centroid.tolist(), centroid_max_error=float(np.max(np.abs(centroid-centroid_ref))), r2_qr=float(r2_qr),r2_lstsq=float(r2_lm),r2_absolute_error=float(abs(r2_qr-r2_lm)),sum_squared_correlations=float(sum(r**2)),centroid_directional_share=share.tolist(),r_executed=False),indent=2))
