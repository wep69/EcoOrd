import numpy as np
rng = np.random.default_rng(42)
X = rng.normal(size=(20, 3))
g = np.repeat(np.arange(4), 5)
X[:, 0] += g
Z = X - X.mean(0)
H = np.eye(4)[g]
H = H / np.sqrt(H.sum(0))
Q = np.linalg.qr(Z)[0]
rho = np.linalg.svd(Q.T @ H, compute_uv=False)
B = Z.T @ H @ H.T @ Z
T = Z.T @ Z
E = T - B
pillai = np.trace(np.linalg.solve(T, B))
root = np.linalg.eigvals(np.linalg.solve(E, B)).real
oldroot = root * (20 - 4) / (4 - 1)
print('Trace basis:', sum(rho**2))
print('Pillai trace:', pillai)
print('Corrected roots:', sum(root/(1+root)))
print('Old MASS formula:', sum(oldroot/(1+oldroot)))
assert abs(sum(rho**2) - pillai) < 1e-12
