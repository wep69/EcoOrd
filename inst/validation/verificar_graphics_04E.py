"""Independent mathematical specification, not a test of R or ggplot2."""
from pathlib import Path
import json
import numpy as np

rng = np.random.default_rng(20261215)
w = np.array([1, 2, 3, 4, 5, 6], dtype=float)
w /= w.sum()
raw = rng.normal(size=(6, 2))
x = rng.normal(size=(6, 5))
center = lambda a: np.sqrt(w[:, None]) * (a - w @ a)
u, _ = np.linalg.qr(center(raw))
xc = center(x)
xnorm = xc / np.linalg.norm(xc, axis=0)
r = xnorm.T @ u
norm2 = np.sum(r*r, axis=1)
err = float(np.max(np.abs(u.T @ u - np.eye(2))))
assert err < 1e-12 and np.max(norm2) <= 1 + 1e-12
shares = np.array([.4, .4, .2])
assert np.isclose(shares.sum(), 1)
ordinary = np.cumsum(shares)
tie_end = np.array([ordinary[1], ordinary[1], ordinary[2]])
assert np.allclose(tie_end[:2], [.8, .8])
assert not np.isclose(shares[1:].sum(), 1)
abs_contribution = np.array([3., 2., 1.])
assert np.allclose(np.cumsum(abs_contribution)[:2], [3., 5.])
out = dict(scope='Independent Python mathematical specification; no R or plot rendering',
           weighted_axis_orthogonality_error=err, max_squared_correlation_radius=float(max(norm2)),
           pareto_tie_end=tie_end.tolist(), incomplete_shares_sum=float(shares[1:].sum()),
           absolute_cumulative_top2=np.cumsum(abs_contribution)[:2].tolist(), status='PASS')
p = Path(__file__).with_name('verificacao_graphics_04E.json')
p.write_text(json.dumps(out, indent=2)+'\n', encoding='utf-8')
print(json.dumps(out, indent=2))
