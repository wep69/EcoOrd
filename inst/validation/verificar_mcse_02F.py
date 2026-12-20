import json
import numpy as np
from scipy.stats import binom
B=19
p2,p4=.3,.7
k=np.arange(B+1)
grid=(k+1)/(B+1)
cdf=binom.cdf(k,B,p2)*binom.cdf(k,B,p4)
w=np.diff(np.r_[0,cdf]); w=w/w.sum()
sd_cdf=np.sqrt(np.sum(w*(grid-np.sum(w*grid))**2))
w2=np.outer(binom.pmf(k,B,p2),binom.pmf(k,B,p4))
z=(np.maximum.outer(k,k)+1)/(B+1)
sd_joint=np.sqrt(np.sum(w2*(z-np.sum(w2*z))**2))
assert abs(sd_cdf-sd_joint)<1e-12
print(json.dumps(dict(B=B,p2=p2,p4=p4,sd_cdf=float(sd_cdf),sd_joint=float(sd_joint),absolute_difference=float(abs(sd_cdf-sd_joint)),scope='Independent identity only, not R runtime'),indent=2))
