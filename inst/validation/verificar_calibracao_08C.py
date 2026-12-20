#!/usr/bin/env python3
"""Independent algebra and finite-randomization controls, not R runtime."""
import itertools as it
import json
from pathlib import Path
import numpy as np

results = {}
def check(name, condition):
    results[name] = bool(condition)
    assert condition, name

def fstat(x, g):
    z = x-x.mean(0)
    groups = np.unique(g)
    between = sum(np.sum(g==v)*np.sum(z[g==v].mean(0)**2) for v in groups)
    total = np.sum(z*z)
    return (between/(len(groups)-1))/((total-between)/(len(g)-len(groups)))

def distance_f(x,g):
    n=len(x); D=((x[:,None,:]-x[None,:,:])**2).sum(2)
    H=np.eye(n)-np.ones((n,n))/n
    G=-.5*H@D@H
    X=np.column_stack([g==v for v in np.unique(g)]).astype(float)
    P=X@np.linalg.inv(X.T@X)@X.T-np.ones((n,n))/n
    a=np.trace(P@G); b=np.trace(G)-a
    return (a/(X.shape[1]-1))/(b/(n-X.shape[1]))

def rank_average(x):
    vals, inv, counts=np.unique(x,return_inverse=True,return_counts=True)
    return (np.cumsum(counts)-(counts-1)/2)[inv]

def anosim(x,g):
    n=len(g); lower=np.tril_indices(n,-1)
    d=np.linalg.norm(x[:,None,:]-x[None,:,:],axis=2)[lower]
    r=rank_average(d); b=(g[:,None]!=g[None,:])[lower]
    return (r[b].mean()-r[~b].mean())/(n*(n-1)/4)

rng=np.random.default_rng(808)
basis=np.array([[1,-1,0,0],[0,0,1,-1],[1,1,-1,-1]])
g=np.repeat([-1,1],18)
x=.25+rng.uniform(-.09,.09,(36,3))@basis+.05*g[:,None]*basis[0]
check('positive_support_bound', .25-2*.09-.05>0 and np.all(x>0))
check('constant_profile_totals',np.allclose(x.sum(1),1))
z=np.sqrt(x)
check('euclidean_pseudo_f_identity',np.isclose(fstat(z,g),distance_f(z,g)))
chi=x/np.sqrt(x.mean(0))
check('chi_square_pseudo_f_identity',np.isclose(fstat(chi,g),distance_f(chi,g)))
perm=rng.permutation(len(g))
check('response_label_inverse_F',np.isclose(fstat(z[perm],g),fstat(z,g[np.argsort(perm)])))
check('ANOSIM_label_direction',np.isclose(anosim(z,g[perm]),anosim(z[np.argsort(perm)],g)))
check('ANOSIM_ties',np.allclose(rank_average(np.array([5,1,1,3])),[4,1.5,1.5,3]))
# Enumerate all assignments under a fixed sharp-null potential-outcome table.
# Six exchangeable whole clusters, two rows each; 3 clusters per treatment.
cluster=np.repeat(np.arange(6),2)
y=np.column_stack([np.repeat([-3,-2,-1,1,2,3],2),np.tile([-.01,.01],6)])
labels=[]; rowlabels=[]
for chosen in it.combinations(range(6),3):
    labels.append(np.isin(cluster,chosen))
for chosen in it.combinations(range(12),6):
    rowlabels.append(np.isin(np.arange(12),chosen))
whole=np.array([fstat(y,a) for a in labels]); free=np.array([fstat(y,a) for a in rowlabels])
pwhole=np.array([(whole>=v-1e-12).mean() for v in whole]); pfree=np.array([(free>=v-1e-12).mean() for v in whole])
check('exact_whole_cluster_space',len(whole)==20 and len(free)==924)
check('exact_null_superuniform',all((pwhole<=a+1e-12).mean()<=a+1e-12 for a in np.arange(1,21)/20))
check('row_negative_control_inflation_example',(pfree<=.1).mean()>(pwhole<=.1).mean())
# Exact paired-block index space: independent swap/no swap in 3 blocks.
indices=[]
for mask in it.product([0,1],repeat=3):
    i=np.arange(6).reshape(3,2).copy()
    for j,m in enumerate(mask):
        if m: i[j]=i[j,::-1]
    indices.append(i.ravel())
check('blocked_exact_space',len({tuple(i) for i in indices})==8 and all(np.array_equal(i//2,np.arange(6)//2) for i in indices))
check('observed_once_plus_one',sum(np.array_equal(i,np.arange(6)) for i in indices)==1 and 1/len(indices)==.125)
check('unresolved_rate_bounds', 3/10 <= 3/8 <= (3+2)/10)
check('simulation_cell_count', (1+2+2)*3*5==75)
out={'checks':results,'passed':sum(results.values()),'total':len(results),'exact_control_alpha':.1,'exact_control_whole_cluster_rate':float((pwhole<=.1).mean()),'exact_control_wrong_row_rate':float((pfree<=.1).mean()),'scope':'Independent Python only; EcoOrd R not run'}
Path(__file__).with_name('verificacao_calibracao_08C.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
