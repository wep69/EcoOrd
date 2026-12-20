import numpy as np, json
from pathlib import Path
from scipy.spatial.distance import pdist, squareform
X=np.array([[-2,1],[0,3],[1,-1],[4,2],[6,0]],float)
Y=X+np.array([[1,0],[-1,2],[0,-1],[0,0],[1,-1]],float)
def metric(x,y):
    x=x-x.mean(0);y=y-y.mean(0)
    u,s,vh=np.linalg.svd(x.T@y)
    rot=vh.T@u.T
    a=s.sum()/np.sum(y*y)
    ss=np.sum((x-a*y@rot)**2)
    r=s.sum()/np.linalg.norm(x)/np.linalg.norm(y)
    return float(ss),float(r)
ss,r=metric(X,Y); ss2,r2=metric(100*X,Y/100+np.array([50,20]));_,r3=metric(Y,X)
rows=[0,1,1,3,4];target=X[rows];rep=3*target[:,::-1]+[40,-20]
x=target-target.mean(0);y=rep-rep.mean(0);u,s,vh=np.linalg.svd(x.T@y);a=s.sum()/np.sum(y*y);aligned=a*y@vh.T@u.T+target.mean(0)
# Non-Euclidean dissimilarity, deliberately violates triangle inequality.
D=np.array([[0,1,1,3],[1,0,1,1],[1,1,0,1],[3,1,1,0]],float)
J=np.eye(4)-np.ones((4,4))/4
G=lambda d: -0.5*J@(d*d)@J
E=np.linalg.eigvalsh(G(D));c=-E.min();L=np.sqrt(D*D+2*c);np.fill_diagonal(L,0)
Ec,V=np.linalg.eigh(G(L));pos=Ec>1e-10; coords=V[:,pos]*np.sqrt(Ec[pos]);err=np.max(np.abs(squareform(pdist(coords))-L))
assert abs(r-r2)<1e-12 and abs(r-r3)<1e-12 and np.max(np.abs(aligned-target))<1e-12 and err<1e-12
result={'scope':'Independent Python algebra only, not R package execution','raw_ss':ss,'legacy_correlation':float(np.sqrt(max(0,1-ss))),'symmetric_correlation':r,'scaled_raw_ss':ss2,'scaled_symmetric_correlation':r2,'swapped_symmetric_correlation':r3,'centroid_restoration_max_error':float(np.max(np.abs(aligned-target))),'lingoes_constant':float(c),'minimum_eigenvalue_before':float(E.min()),'minimum_eigenvalue_after':float(Ec.min()),'lingoes_reconstruction_max_error':float(err)}
print(json.dumps(result,indent=2));Path(__file__).with_name('verificacao_geometria_python.json').write_text(json.dumps(result,indent=2)+'\n')
