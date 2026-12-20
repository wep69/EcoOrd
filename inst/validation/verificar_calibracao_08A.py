#!/usr/bin/env python3
"""Independent algebra and simulator reference checks; does not execute R."""
import json
from pathlib import Path
import numpy as np

rng = np.random.default_rng(20261215)
checks = {}
x = rng.lognormal(size=(48,3))
d2 = np.sum((x[:,None,:]-x[None,:,:])**2,axis=2)
h = np.eye(len(x))-np.ones((len(x),len(x)))/len(x)
gram = -.5*h@d2@h
xc = x-x.mean(axis=0)
checks['double_centering'] = bool(np.allclose(gram,xc@xc.T))
checks['covariance_spectrum'] = bool(np.allclose(np.linalg.eigvalsh(gram)[-3:]/47,np.linalg.eigvalsh(np.cov(x,rowvar=False))))
# Marginal variance for independent features, not inferred from finite-sample eigenvalues.
lam = np.array([4.,2.,1.]); sigma=.55; rho=.65
scale=np.sqrt(lam/np.expm1(sigma*sigma))
checks['analytic_variance'] = bool(np.allclose(scale**2*np.expm1(sigma*sigma),lam))
u=rng.normal(size=(100000,1,3)); e=rng.normal(size=(100000,4,3))
z=np.sqrt(rho)*u+np.sqrt(1-rho)*e
X=np.exp(sigma*z-sigma*sigma/2)*scale
flat=X.reshape(-1,3)
checks['positive_features'] = bool(np.all(flat>0))
checks['simulated_marginal_variance_within_3pct'] = bool(np.all(np.abs(flat.var(axis=0)/lam-1)<.03))
observed_rho=np.expm1(rho*sigma*sigma)/np.expm1(sigma*sigma)
corr=[np.corrcoef(X[:,0,j],X[:,1,j])[0,1] for j in range(3)]
checks['observed_not_latent_correlation'] = bool(np.max(np.abs(np.array(corr)-observed_rho))<.02 and observed_rho<rho)
indices=np.repeat(np.arange(12),4)
chosen=rng.integers(0,12,12)
rows=np.concatenate([np.flatnonzero(indices==g) for g in chosen])
checks['equal_cluster_draw_size'] = len(rows)==48
checks['whole_cluster_draw'] = bool(np.all(np.ptp(np.bincount(rows,minlength=48).reshape(12,4),axis=1)==0))
covered=[True,False,None,True]; k=covered.count(True); v=len(covered)-covered.count(None); M=len(covered)
checks['coverage_denominators'] = bool(k/v==2/3 and k/M==.5 and (k+M-v)/M==.75)
report={'scope':'Independent Python reference only, not EcoOrd coverage or R execution','checks':checks,'passed':sum(checks.values()),'total':len(checks),'observed_rho_theoretical':float(observed_rho),'observed_rho_simulated':corr,'marginal_variances_simulated':flat.var(axis=0).tolist()}
Path(__file__).with_name('verificacao_calibracao_08A.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report,indent=2))
assert all(checks.values())
