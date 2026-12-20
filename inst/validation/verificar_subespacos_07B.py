"""Independent mathematical check, not execution of R code."""
import json
from pathlib import Path
import numpy as np
from scipy.linalg import subspace_angles
rng = np.random.default_rng(2026)
x = rng.normal(size=(50,3)); x -= x.mean(0)
q = np.linalg.qr(rng.normal(size=(3,3)))[0]
y = x @ q * 2.3 + 5
Y = y-y.mean(0)
Qx = np.linalg.qr(x)[0]; Qy = np.linalg.qr(Y)[0]
cos = np.linalg.svd(Qx.T@Qy, compute_uv=False)
angles = np.degrees(np.arccos(np.clip(cos,0,1)))
s = np.linalg.svd(Y.T@x,compute_uv=False)
sim = s.sum()/np.sqrt((x*x).sum()*(Y*Y).sum())
small=Qx[:,:2]; cs=np.linalg.svd(Qx.T@small,compute_uv=False)
d=np.sqrt(max(0,3+2-2*np.sum(cs**2)))
Z = rng.normal(size=x.shape); Z-=Z.mean(0)
Qz=np.linalg.qr(Z)[0]; cv=np.linalg.svd(Qx.T@Qz,compute_uv=False)
angles2=np.sort(np.arccos(np.clip(cv,0,1)))
err=np.max(np.abs(angles2-np.sort(subspace_angles(x,Z))))
a = np.array([[-1,-1],[-1,1],[1,-1],[1,1.]])
c = np.corrcoef(a.T,a[:,::-1].T)[:2,2:]
assert np.array_equal(np.argmax(abs(c),axis=1),[1,0])
assert abs(sim-1)<1e-12 and angles.max()<1e-5 and abs(d-1)<1e-12 and err<1e-12
out={'independent_python_not_R':True,'rotation_max_angle_deg':float(angles.max()),'similarity_error':float(abs(sim-1)),'rank_loss_projection_distance':float(d),'scipy_angle_error_rad':float(err),'swap_detected':True}
Path(__file__).with_name('verificacao_subespacos_07B.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
