"""Independent mathematical check and scalar simulation; not an R execution."""
import json
from pathlib import Path
import numpy as np
from scipy.stats import norm, binom
rng=np.random.default_rng(20261215)
S,B,n=600,999,30
results={}
for model in ('normal','exponential'):
    count=np.zeros(4,dtype=int)
    for _ in range(S):
        x=rng.normal(size=n) if model=='normal' else rng.exponential(size=n)
        truth=0 if model=='normal' else 1
        t=x.mean(); y=x[rng.integers(n,size=(B,n))].mean(axis=1)
        p=np.array([.025,.975]); q=np.quantile(y,p); se=y.std(ddof=1)
        jk=(x.sum()-x)/(n-1); u=jk.mean()-jk; a=(u**3).sum()/(6*(u@u)**1.5)
        z0=norm.ppf(np.mean(y<t)); z=z0+norm.ppf(p); pp=norm.cdf(z0+z/(1-a*z))
        ci=np.array([q,2*t-q[::-1],2*t-y.mean()+norm.ppf(p)*se,np.quantile(y,pp)])
        count+=((ci[:,0]<=truth)&(truth<=ci[:,1]))
    results[model]={k:{'covered':int(c),'coverage':float(c/S),'simulation_mcse':float(np.sqrt((c/S)*(1-c/S)/S))} for k,c in zip(('percentile','basic','normal_bias_corrected','bca'),count)}
rank_checks={}
for N in (20,999,2000):
    p=.025; lo=int(binom.ppf(.025,N,p)); hi=int(binom.ppf(.975,N,p))+1
    coverage=binom.cdf(hi-1,N,p)-binom.cdf(lo-1,N,p)
    assert coverage>=.95-1e-12
    rank_checks[str(N)]={'lower_rank':lo,'upper_rank':hi,'continuous_exact_coverage':float(coverage)}
output={'seed':20261215,'datasets_per_model':S,'draws_per_dataset':B,'n':n,'nominal_level':.95,'coverage':results,'quantile_rank_checks':rank_checks,'scope':'Independent Python scalar mean simulation, not EcoOrd R runtime or ordination coverage.'}
Path(__file__).with_name('verificacao_intervalos_07C.json').write_text(json.dumps(output,indent=2)+'\n')
print(json.dumps(output,indent=2))
