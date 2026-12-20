#!/usr/bin/env python3
"""Offline audit of prospective EcoOrd 08A--E calibration outputs (Python 3.9+)."""
import argparse
import csv
import hashlib
import itertools
import json
import math
from pathlib import Path
from collections import defaultdict


def product(*args):
    return set(itertools.product(*args))


INTERVALS = ('percentile', 'basic', 'normal')
METHODS = ('PERMANOVA', 'ANOSIM', 'RDA', 'CCA', 'dbRDA')
DESIGNS = [('independent', 'iid'), ('blocked', 'blocked'), ('blocked', 'row_negative_control'),
           ('clustered', 'cluster'), ('clustered', 'row_negative_control')]
SPECS = {
    '08A': ('pcoa', ('scenario','scheme','axis','interval'),
            {(s,d,a,i) for s,d in [('iid_separated','iid'),('iid_tied','iid'),('clustered_separated','cluster'),('clustered_separated','row_iid_negative_control')] for a in ('1','2','3') for i in INTERVALS}, ('covered',)),
    '08B': ('constrained', ('scenario','scheme','method','axis','interval'),
            {(s,d,m,str(a),i) for s,d in [('iid','iid'),('clustered','cluster'),('clustered','row_iid_negative_control')] for m in ('CA','CCA','RDA','dbRDA') for a in range(1,4 if m=='CA' else 3) for i in INTERVALS}, ('covered',)),
    '08C': ('permutation', ('scenario','scheme','effect','method'),
            {(s,d,e,m) for s,d in DESIGNS for e in ('0','0.025','0.05') for m in METHODS}, ('rejected',)),
    '08D': ('dispersion', ('allocation','shift','ratio','type','bias_adjust'),
            product(('balanced','small_high','large_high'),('0','1'),('1','2'),('centroid','median'),('TRUE','FALSE')), ('location_reject','dispersion_reject')),
    '08E': ('geometry', ('allocation','shift','distance','mode'),
            product(('balanced','imbalanced'),('0','1'),('bray','jaccard'),('raw','sqrt','lingoes','cailliez')), ('permanova_reject','permdisp_reject','dbrda_reject')),
}
DEFAULT_M = {'08A':400,'08B':400,'08C':400,'08D':400,'08E':200}
DEFAULT_B = {'08A':499,'08B':499,'08C':499,'08D':499,'08E':199}


def read_csv(path):
    with path.open(encoding='utf-8-sig', newline='') as f:
        reader = csv.DictReader(f)
        if not reader.fieldnames or len(set(reader.fieldnames)) != len(reader.fieldnames):
            raise ValueError(f'Invalid header: {path.name}')
        for row in reader:
            if None in row or any(v is None for v in row.values()):
                raise ValueError(f'Malformed row: {path.name}')
            yield row


def logical(x):
    if x == 'TRUE': return True
    if x == 'FALSE': return False
    if x == 'NA': return None
    raise ValueError(f'Invalid R logical: {x!r}')


def integer(x):
    v = int(x)
    if v < 0: raise ValueError('Negative count')
    return v


def wilson(k, n):
    z = 1.959963984540054
    p = k/n
    center = (p+z*z/(2*n))/(1+z*z/n)
    radius = z*math.sqrt(p*(1-p)/n+z*z/(4*n*n))/(1+z*z/n)
    return max(0,center-radius), min(1,center+radius)


def target(phase, cell, endpoint):
    if phase in ('08A','08B'):
        return 'negative_control' if 'negative_control' in cell['scheme'] else 'coverage'
    if phase == '08C':
        if 'negative_control' in cell['scheme']: return 'negative_control'
        return 'type_I' if float(cell['effect'])==0 else 'power'
    if phase == '08D':
        if endpoint == 'dispersion_reject': return 'type_I' if cell['ratio']=='1' else 'power'
        if cell['ratio']!='1': return 'distribution_sensitivity'
        return 'type_I' if cell['shift']=='0' else 'power'
    return 'type_I' if cell['shift']=='0' else 'distribution_sensitivity'


def triage(kind, k, n, u, nominal, min_m=1000):
    lo, hi = wilson(k,n)[0], wilson(k+u,n)[1]
    if kind not in ('coverage','type_I'): status = 'DESCRIPTIVE'
    elif n < min_m: status = 'INSUFFICIENT_M'
    elif u/n > .01: status = 'REVIEW_UNRESOLVED'
    else:
        margin = .03 if kind=='coverage' else .02
        low, high = nominal-margin, nominal+margin
        if lo >= low and hi <= high: status = 'WITHIN_SCREEN'
        elif hi < low or lo > high: status = 'OUTSIDE_SCREEN'
        else: status = 'INCONCLUSIVE'
    return status,lo,hi


def equal_number(a,b):
    return math.isclose(float(a), b, rel_tol=1e-10, abs_tol=1e-12)


def audit_phase(root, phase, M, B, nominal):
    name, keys, expected, endpoints = SPECS[phase]
    folder = root / f'calibration-{name}-{phase}'
    if not folder.is_dir(): raise FileNotFoundError(folder.name)
    groups = defaultdict(dict)
    for row in read_csv(folder/'attempts.csv'):
        key = tuple(row[k] for k in keys)
        outer = integer(row['outer'])
        if key not in expected or not 1<=outer<=M or outer in groups[key]:
            raise ValueError(f'Unexpected or duplicate cell/replicate: {key}/{outer}')
        if integer(row['B' if phase in ('08A','08B') else 'B_requested']) != B:
            raise ValueError('Inconsistent inner replication count')
        for ep in endpoints:
            value = logical(row[ep])
            if value is not None:
                if phase in ('08A','08B'):
                    a,b,t = (float(row[x]) for x in ('lower','upper','truth'))
                    if not all(map(math.isfinite,(a,b,t))) or a>b or value != (a<=t<=b) or row['status']!='ok':
                        raise ValueError('Invalid coverage outcome')
                    if phase=='08B' and not logical(row['reference_check']): raise ValueError('Unverified spectrum')
                else:
                    flag,pfield = {'08C':('reference_ok','p_value'),'08D':('location_ok','permanova_p') if ep=='location_reject' else ('dispersion_ok','permdisp_p'),'08E':(ep.replace('_reject','_ok'),ep.replace('_reject','_p'))}[phase]
                    p = float(row[pfield])
                    if not 0<=p<=1 or not logical(row[flag]) or value != (p<=nominal):
                        raise ValueError('Invalid or unverified rejection outcome')
        groups[key][outer] = row
    if set(groups)!=expected or any(len(g)!=M for g in groups.values()):
        raise ValueError('Incomplete configuration or replicate inventory')
    summaries = {}
    for row in read_csv(folder/('marginal.csv' if phase=='08D' else 'summary.csv')):
        key = tuple(row[k] for k in keys)
        ep = row['endpoint'] if phase=='08D' else row['endpoint']+'_reject' if phase=='08E' else endpoints[0]
        if (key,ep) in summaries: raise ValueError('Duplicate summary')
        summaries[key,ep] = row
    if set(summaries)!={(k,e) for k in expected for e in endpoints}: raise ValueError('Incorrect summary inventory')
    results=[]
    for key, group in sorted(groups.items()):
        cell=dict(zip(keys,key)); data=list(group.values())
        for ep in endpoints:
            values=[logical(r[ep]) for r in data]; n=M; u=values.count(None); k=values.count(True); v=n-u
            s=summaries[key,ep]; coverage=phase in ('08A','08B')
            count_fields=('evaluable','covered') if coverage else ('valid','rejections')
            for field,value in [('attempts',n),('unresolved',u),(count_fields[0],v),(count_fields[1],k)]:
                if integer(s[field])!=value: raise ValueError(f'Summary count mismatch: {field}')
            lower,upper=('coverage_attempt_lower','coverage_attempt_upper') if coverage else ('all_attempt_lower','all_attempt_upper')
            if not equal_number(s[lower],k/n) or not equal_number(s[upper],(k+u)/n): raise ValueError('Summary bound mismatch')
            if not equal_number(s['nominal' if coverage else 'alpha'],nominal): raise ValueError('Nominal setting mismatch')
            rate_field={'08A':'coverage_conditional','08B':'coverage_conditional','08C':'rate_conditional','08D':'conditional_rate','08E':'rate'}[phase]
            if (v and not equal_number(s[rate_field],k/v)) or (not v and s[rate_field]!='NA'): raise ValueError('Summary rate mismatch')
            kind=target(phase,cell,ep); status,lo,hi=triage(kind,k,n,u,nominal)
            # PCoA geometry/reference checks are separate from inferential endpoints.
            reference_review=sum(r.get('reference_ok','TRUE')!='TRUE' or r.get('pcoa_ok','TRUE')!='TRUE' or r.get('reference_check','TRUE')!='TRUE' for r in data)
            results.append(dict(phase=phase,cell=json.dumps(cell,sort_keys=True),endpoint=ep,target=kind,attempts=n,valid=v,events=k,unresolved=u,conditional_rate=k/v if v else None,attempt_lower=k/n,attempt_upper=(k+u)/n,wilson_envelope_lower=lo,wilson_envelope_upper=hi,reference_review=reference_review,warning_rows=sum(bool(r['warnings']) for r in data),triage=status))
    if phase=='08D':
        joint={}
        for row in read_csv(folder/'joint.csv'):
            key=tuple(row[k] for k in keys)
            if key in joint: raise ValueError('Duplicate joint row')
            joint[key]=row
        if set(joint)!=expected: raise ValueError('Incorrect joint inventory')
        for key, group in groups.items():
            pairs=[(logical(r['location_reject']),logical(r['dispersion_reject'])) for r in group.values()]
            c=sum(None not in p for p in pairs)
            for field,value in [('attempts',M),('complete',c),('unresolved',M-c),('neither',pairs.count((False,False))),('permanova_only',pairs.count((True,False))),('permdisp_only',pairs.count((False,True))),('both',pairs.count((True,True)))]:
                if integer(joint[key][field])!=value: raise ValueError('Joint count mismatch')
    return results


def sha(path):
    h=hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda:f.read(1024*1024),b''): h.update(block)
    return h.hexdigest()


def review(root, output, M=None, B=None):
    if output.exists(): raise ValueError('Review output must be new')
    output.mkdir(parents=True)
    rows=[]; phases=[]; hashes=[]
    for phase,(name,_,_,_) in SPECS.items():
        folder=root/f'calibration-{name}-{phase}'
        try:
            r=audit_phase(root,phase,M if M is not None else DEFAULT_M[phase],B if B is not None else DEFAULT_B[phase],.95 if phase in ('08A','08B') else .05)
            rows.extend(r); phases.append(dict(phase=phase,status='PASS_INTEGRITY',cells=len(r)))
        except FileNotFoundError as e:
            phases.append(dict(phase=phase,status='MISSING',detail=str(e)))
        except (ValueError,KeyError,TypeError,OverflowError,csv.Error) as e:
            phases.append(dict(phase=phase,status='FAIL_INTEGRITY',detail=str(e)))
        if folder.is_dir():
            for p in sorted(folder.glob('*')):
                if p.is_file(): hashes.append(dict(path=p.relative_to(root).as_posix(),sha256=sha(p),bytes=p.stat().st_size))
    if rows:
        with (output/'endpoints.csv').open('w',encoding='utf-8',newline='') as f:
            w=csv.DictWriter(f,fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
    result=dict(phases=phases,endpoint_count=len(rows),release_verdict='PENDING_REVIEW',evidence=hashes,policy=dict(min_outer=1000,max_unresolved=.01,coverage_margin=.03,size_margin=.02,interval='pointwise 95% Wilson worst-case envelope; not simultaneous'))
    if any(p['status']=='FAIL_INTEGRITY' for p in phases): result['release_verdict']='NO_GO_INTEGRITY'
    (output/'review.json').write_text(json.dumps(result,indent=2,allow_nan=False),encoding='utf-8')
    return 1 if result['release_verdict']=='NO_GO_INTEGRITY' else 2 if any(p['status']=='MISSING' for p in phases) else 0


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('run_root',type=Path); p.add_argument('output',type=Path); p.add_argument('--M',type=int); p.add_argument('--B',type=int)
    a=p.parse_args()
    if (a.M is not None and a.M<1) or (a.B is not None and a.B<20): p.error('Invalid M or B')
    raise SystemExit(review(a.run_root.resolve(),a.output.resolve(),a.M,a.B))
