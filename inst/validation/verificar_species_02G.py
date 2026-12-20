"""Independent exact-enumeration reference. Does not execute R or EcoOrd."""
import itertools
import json
from fractions import Fraction as F
from pathlib import Path
x = [(9,1),(8,2),(1,9),(2,8)]
g = (0,0,1,1)
def simper(group):
    pairs = [(i,j) for i in range(4) for j in range(i+1,4) if group[i]!=group[j]]
    return [sum(F(abs(x[i][k]-x[j][k]),sum(x[i])+sum(x[j])) for i,j in pairs)/len(pairs) for k in range(2)]
def indval(group):
    # Both groups have two members and every species occurs everywhere.
    return [max(F(sum(x[i][k] for i in range(4) if group[i]==j),sum(r[k] for r in x)) for j in range(2)) for k in range(2)]
res = {"label_permutations_including_observed":24, "nonobserved_permutations":23, "R_executed":False}
for name,fun in [("simper",simper),("indval",indval)]:
    observed=fun(g)
    null=[fun(tuple(g[i] for i in p)) for p in itertools.permutations(range(4))]
    b=[sum(row[j]>=observed[j] for row in null) for j in range(2)]
    p=[F(v,24) for v in b]
    assert p==[F(1,3),F(1,3)]
    res[name]={"observed":[str(v) for v in observed],"extreme_including_observed":b,"exact_p":[str(v) for v in p],"mc_se":[0,0]}
assert res['simper']['observed']==['7/20','7/20']
assert res['indval']['observed']==['17/20','17/20']
Path(__file__).with_name('verificacao_species_02G.json').write_text(json.dumps(res,indent=2)+'\n')
print(json.dumps(res,indent=2))
