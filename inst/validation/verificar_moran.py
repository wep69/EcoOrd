"""Independent algebraic check, not execution of the R package."""
import numpy as np
import json
from pathlib import Path
from scipy.spatial.distance import cdist
from scipy.sparse.csgraph import minimum_spanning_tree
xy=np.array([[0,0],[1,.1],[2,0],[3,.2],[.2,1],[1.2,1.3],[2.1,1.1],[3.3,1],[0,2.2],[1,2],[2.2,2.3],[3.1,2.1]])
d=cdist(xy,xy); t=minimum_spanning_tree(d).data.max()
w=np.where((d>0)&(d<=t*(1+1e-6)),1-(d/(4*t))**2,0)
z=np.sin(np.arange(1,13)); z-=z.mean(); n=len(z)
i_dense=n/w.sum()*z@w@z/(z@z)
lag=np.array([sum(w[i,j]*z[j] for j in np.flatnonzero(w[i])) for i in range(n)])
i_sparse=n/w.sum()*sum(z*lag)/(z@z)
i_scaled=n/w.sum()*(-3*z)@w@(-3*z)/((-3*z)@(-3*z))
assert abs(i_sparse-i_dense)<1e-12 and abs(i_scaled-i_dense)<1e-12
out=dict(threshold=float(t),moran_dense=float(i_dense),moran_neighbor_sum=float(i_sparse),moran_rescaled=float(i_scaled),absolute_difference=float(abs(i_dense-i_sparse)),scope='Independent Python illustration; not R or adespatial execution')
Path(__file__).with_name('verificacao_moran_python.json').write_text(json.dumps(out,indent=2)+'\n')
print(out)
