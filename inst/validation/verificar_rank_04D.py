#!/usr/bin/env python3
"""Independent specification check for tied ranks and prefilter cumulative shares.
This does not execute the R implementation.
"""
import json
import math
from pathlib import Path
from itertools import groupby, accumulate

def evaluate(rows, top, minimum=0, ties=True):
    rows = sorted((r for r in rows if math.isfinite(r[1])), key=lambda r: (-r[1], r[0]))
    full = {}
    total, rank = 0., 1
    for _, group in groupby(rows, key=lambda r: r[1]):
        g = list(group)
        if ties:
            total += sum(r[1] for r in g)
            for r in g: full[r[0]] = (rank, total)
            rank += len(g)
        else:
            for r in g:
                total += r[1]; full[r[0]] = (rank, total); rank += 1
    eligible = [r for r in rows if r[2] >= minimum]
    result=[]
    for j,r in enumerate(eligible,1):
        er = next(k for k,v in enumerate(eligible,1) if v[1]==r[1]) if ties else j
        if er <= top: result.append(dict(id=r[0],share=r[1],rank_input=full[r[0]][0],rank_eligible=er,cumulative_input=full[r[0]][1]))
    return result

rows=[('b',.4,.2),('a',.4,.8),('c',.2,.9),('d',float('nan'),.0)]
tied=evaluate(rows,1)
filtered=evaluate(rows,1,.85)
first=evaluate(rows,1,.5,False)
assert [r['id'] for r in tied]==['a','b'] and all(math.isclose(r['cumulative_input'],.8) for r in tied)
assert filtered[0]['id']=='c' and filtered[0]['rank_input']==3 and filtered[0]['rank_eligible']==1 and math.isclose(filtered[0]['cumulative_input'],1.) and filtered[0]['share']==.2
assert first[0]['id']=='a' and first[0]['share']==.4 and first[0]['cumulative_input']==.4
out=dict(scope='Independent Python specification check; R not executed',ties_included=tied,filtered=filtered,first=first,status='PASS')
Path(__file__).with_name('verificacao_rank_04D.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
