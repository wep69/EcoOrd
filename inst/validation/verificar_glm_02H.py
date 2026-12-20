"""Independent Poisson GLM reference, not an R or EcoOrd test."""
import json
from pathlib import Path
import numpy as np
from scipy.optimize import minimize
x = np.array([[2,4,6,3,5,8],[5,6,2,7,8,9]], dtype=float).T
D = np.column_stack([np.ones(6), [0,0,0,1,1,1]])
analytic = np.vstack([np.log(x[:3].mean(axis=0)), np.log(x[3:].mean(axis=0)/x[:3].mean(axis=0))])
def fit(y):
    def obj(b):
        eta = D @ b
        return np.sum(np.exp(eta)-y*eta)
    def jac(b): return D.T @ (np.exp(D @ b)-y)
    return minimize(obj, np.zeros(2), jac=jac, method='BFGS', options={'gtol':1e-8})
results = [fit(y) for y in x.T]
numeric = np.column_stack([r.x for r in results])
err = float(np.max(np.abs(analytic-numeric)))
assert err < 1e-7
out = {'analytic_coefficients':analytic.tolist(),'numerical_coefficients':numeric.tolist(), 'max_abs_difference':err, 'optimizer_success':[bool(r.success) for r in results], 'max_gradient':[float(np.max(np.abs(r.jac))) for r in results], 'R_executed':False}
Path(__file__).with_name('verificacao_glm_02H.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
