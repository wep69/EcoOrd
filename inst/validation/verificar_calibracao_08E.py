#!/usr/bin/env python3
"""Independent algebraic fixtures; not an execution of R or EcoOrd."""
import json
from pathlib import Path
import numpy as np
from scipy.linalg import null_space

def gram(d):
    j=np.eye(len(d))-np.ones_like(d)/len(d)
    return -j@(d*d)@j/2

def cailliez(d):
    q=null_space(np.ones((1,len(d)))); b=q.T@gram(d)@q; a=-q.T@d@q; k=len(b)
    roots=np.linalg.eigvals(np.block([[np.zeros_like(b),np.eye(k)],[-2*b,-2*a]]))
    return max(0, max(roots.real[np.abs(roots.imag)<1e-7]))

def correct(d,c,mode):
    x=np.sqrt(d*d+2*c) if mode=='lingoes' else d+c
    np.fill_diagonal(x,0); return x

def pseudo(g,labels):
    h=np.column_stack([np.ones(len(g)),labels]); q=np.linalg.qr(h)[0]; ss=np.trace(q.T@g@q); tot=np.trace(g)
    return ss/(tot-ss)*(len(g)-2)

d=np.array([[0,1,2,1],[1,0,1,2],[2,1,0,1],[1,2,1,0]],float)
g=gram(d); v=np.linalg.eigvalsh(g); l=-v.min(); c=cailliez(d)
dl=correct(d,l,'lingoes'); dc=correct(d,c,'cailliez'); j=np.eye(4)-np.ones((4,4))/4
labels=np.array([0,0,1,1]); q=np.linalg.qr(np.column_stack([np.ones(4),labels]))[0]; m=np.eye(4)-q@q.T
rng=np.random.default_rng(815); x=rng.normal(size=(12,3)); z=np.linalg.norm(x[:,None]-x[None,:],axis=2); gr=gram(z); lab=np.repeat([0,1],6)
q2=np.linalg.qr(np.column_stack([np.ones(12),lab]))[0]; m2=np.eye(12)-q2@q2.T
b=np.array([[0,1,9],[1,0,1],[9,1,0]],float)
checks={
 'raw_negative': np.isclose(v.min(),-1),
 'centering':np.allclose(g@np.ones(4),0),
 'lingoes_constant':np.isclose(l,1),
 'lingoes_identity':np.allclose(gram(dl),g+l*j),
 'lingoes_psd':np.linalg.eigvalsh(gram(dl)).min()>-1e-10,
 'cailliez_constant':np.isclose(c,np.sqrt(2)),
 'cailliez_psd':np.linalg.eigvalsh(gram(dc)).min()>-1e-10,
 'cailliez_minimal':np.linalg.eigvalsh(gram(correct(d,c-1e-4,'cailliez'))).min()<-1e-6,
 'sqrt_cycle_psd':np.linalg.eigvalsh(gram(np.sqrt(d))).min()>-1e-10,
 'sqrt_not_universal':np.linalg.eigvalsh(gram(np.sqrt(b))).min()<-1e-6,
 'cailliez_scale':np.isclose(cailliez(d*3),3*c),
 'signed_centroid':np.allclose(np.diag(m@g@m),[.25]*4),
 'euclidean_centroid':np.allclose(np.diag(m2@gr@m2),np.sum((m2@x)**2,axis=1)),
 'pseudo_F_euclidean':np.isclose(pseudo(gr,lab),np.sum((x-x.mean(0))**2-np.square(m2@x))/np.sum(np.square(m2@x))*10),
 'pseudo_F_invariant_scale':np.isclose(pseudo(gr*7,lab),pseudo(gr,lab))}
result={k:bool(v) for k,v in checks.items()}; print(json.dumps(result,indent=2)); assert all(result.values())
