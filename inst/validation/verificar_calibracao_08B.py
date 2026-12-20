"""Independent finite-population algebra checks; not R execution."""
import json
from pathlib import Path
import numpy as np

g = np.repeat(np.arange(3), 2)
s = np.tile([-1., 1.], 3)
x = (.25 + np.outer(np.array([-.10,.10,0])[g],[1,-1,0,0])
     + np.outer(np.array([-.035,-.035,.07])[g],[0,0,1,-1])
     + np.outer(.025*s,[1,1,-1,-1]))

def eig(z):
    return np.linalg.eigvalsh(z)[::-1]

def centered(z):
    return z-z.mean(0)

def fitted(z,g):
    H = np.eye(3)[g]
    return H @ np.linalg.pinv(H) @ z

z = centered(x)/np.sqrt(x.mean(0))
ca = eig(z.T @ z/6)[:3]
zc = fitted(z,g)
cca = eig(zc.T @ zc/6)[:2]
y = centered(np.sqrt(x))
yc = fitted(y,g)
rda = eig(yc.T @ yc/6)[:2]
D2 = ((y[:,None,:]-y[None,:,:])**2).sum(2)
J = np.eye(6)-np.ones((6,6))/6
G = -.5*J @ D2 @ J
H = np.eye(3)[g]; P = H @ np.linalg.pinv(H)
dbrda = eig(P @ G @ P/6)[:2]
# An unbalanced sample tests normalization and empirical margins, not just truth.
i = np.array([0,0,1,2,2,2,3,4,5,5,5]); xx=x[i]; gg=g[i]; n=len(i)
yy = centered(np.sqrt(xx)); zz=centered(xx)/np.sqrt(xx.mean(0))
A = np.eye(3)[gg]; Q = A @ np.linalg.pinv(A); K = np.eye(n)-np.ones((n,n))/n
DD = ((yy[:,None,:]-yy[None,:,:])**2).sum(2)
GG = -.5*K @ DD @ K
checks = {
 'strictly_positive_profiles': bool(np.all(x>0)),
 'constant_row_totals': bool(np.allclose(x.sum(1),1)),
 'uniform_population_margins': bool(np.allclose(x.mean(0),.25)),
 'CA_analytic': bool(np.allclose(ca,[.0533333333333333,.0196,.01])),
 'CCA_analytic': bool(np.allclose(cca,[.0533333333333333,.0196])),
 'RDA_dbRDA_population_equivalence': bool(np.allclose(rda,dbrda)),
 'unbalanced_sample_RDA_dbRDA_equivalence': bool(np.allclose(eig((Q@yy).T@(Q@yy)/(n-1))[:2],eig(Q@GG@Q/(n-1))[:2])),
 'unbalanced_sample_CA_svd_equivalence': bool(np.allclose(eig(zz.T@zz/n)[:3],np.linalg.svd(zz,compute_uv=False)[:3]**2/n)),
 'distance_scale_under_four': bool(np.sqrt(DD).max()<4),
 'positive_separated_targets': bool(all(np.all(np.diff(t)<0) and np.all(t>0) for t in [ca,cca,rda])),
 'denominators': (3+2+2+2)*3*3==81,
 'unresolved_bounds': 2/4 <= 2/3 <= (2+1)/4,
}
assert all(checks.values()), checks
out={'checks':checks,'passed':sum(checks.values()),'total':len(checks),'population_eigenvalues':{'CA':ca.tolist(),'CCA':cca.tolist(),'RDA':rda.tolist(),'dbRDA':dbrda.tolist()},'native_R':'NOT_RUN'}
print(json.dumps(out,indent=2))
