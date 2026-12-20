#!/usr/bin/env python3
"""Audit fixed reference fixtures and compare independent local validation runs.
No dependency installation; no automatic release decision."""
import argparse
import csv
import hashlib
import itertools
import json
import math
from pathlib import Path

CASES = ('positive','sparse')
def spec(prefix):
    return {prefix+'_'+x for x in ('rank','first','sum','max_error')}
METHODS = {f'pcoa_{c}': spec('positive') | {'reconstruction_max_error'} |
           ({'correction_constant'} if c!='none' else set()) for c in ('none','lingoes','cailliez')}
METHODS['ca'] = spec('positive') | {'total_inertia','vegan_max_error'}
for m in ('rda','cca','dbrda'):
    METHODS[m] = spec('constrained') | spec('residual') | {'total_inertia','r_squared','global_F','global_p','nperm'}
METHODS['rda'] |= {'independent_constrained_inertia','independent_total_inertia'}
for m in ('permanova','anosim','permdisp','mantel'):
    METHODS[m] = {'statistic','p_value','nperm'}
METHODS['permanova'].add('r_squared')
METHODS['permdisp'] |= {'centroid_max_error','mean_dispersion'}
EXPECTED = {(c,m,e) for c in CASES for m,es in METHODS.items() for e in es}
EXPECTED_CASES = {(c,m) for c in CASES for m in METHODS}
REQUIRED = {'R','EcoOrd','ape','vegan','permute','ggplot2','glmnet','MASS','stats','tools','grDevices','grid','utils'}

def records(path):
    with path.open(encoding='utf-8-sig',newline='') as f:
        return list(csv.DictReader(f))

def indexed(rows, fields):
    result = {}
    for r in rows:
        k = tuple(r[f] for f in fields)
        if k in result: raise ValueError(f'duplicate key {k}')
        result[k] = r
    return result

def tolerances(endpoint):
    if endpoint.endswith('_rank') or endpoint=='nperm': return (0.,0.)
    if endpoint in ('global_p','p_value'): return (1e-12,0.)
    if endpoint=='reconstruction_max_error': return (2e-4,0.)
    return (1e-8,1e-7)

def close(a,b,endpoint):
    at,rt=tolerances(endpoint)
    return math.isfinite(a) and math.isfinite(b) and abs(a-b)<=at+rt*max(abs(a),abs(b))

def value_valid(x,e):
    if not math.isfinite(x): return False
    if e in ('p_value','global_p'):
        return 0<x<=1 and abs(x*64-round(x*64))<1e-9
    if e=='nperm': return x==63
    if e.endswith('_rank'): return x>=1 and x==int(x)
    if e.endswith('_max_error'): return x>=0
    return True

def check_fixture(folder, case):
    f=records(folder/(case+'-fixture.csv'))
    if len(f)!=12: raise ValueError('wrong fixture count')
    j=1+CASES.index(case)
    for i,r in enumerate(f,1):
        if r['site']!=f'S{i}' or r['g']!=('A' if i%2 else 'B') or int(r['block'])!=(i+1)//2 or not math.isclose(float(r['z']),(i*7%13)/13,abs_tol=1e-14):
            raise ValueError('fixture metadata mismatch')
        for k in range(1,6):
            expected=(i*i+3*i*k+7*k*k+j*i+2*j*k)%17+1
            if j==2 and (i+2*k)%4==0: expected=0
            if int(r[f'T{k}'])!=expected: raise ValueError('fixture counts mismatch')
    with (folder/(case+'-permutations.csv')).open(encoding='utf-8-sig',newline='') as f:
        reader=csv.reader(f); header=next(reader); actual=[tuple(map(int,r)) for r in reader]
    expected=set()
    for mask in range(1,64):
        v=list(range(1,13))
        for b in range(6):
            if mask & (1<<b): v[2*b],v[2*b+1]=v[2*b+1],v[2*b]
        expected.add(tuple(v))
    if len(header)!=12 or len(actual)!=63 or set(actual)!=expected or actual!=sorted(actual,key=lambda r:','.join(map(str,r))):
        raise ValueError('permutation membership or canonical ordering mismatch')

def audit(folder, expected_version):
    issues=[]; endpoints={}; versions={}
    def attempt(fn):
        try: return fn()
        except (OSError,ValueError,KeyError,StopIteration,TypeError) as e: issues.append(str(e)); return None
    for c in CASES: attempt(lambda:check_fixture(folder,c))
    cases=attempt(lambda:indexed(records(folder/'cases.csv'),('case','method')))
    if cases is not None:
        if set(cases)!=EXPECTED_CASES: issues.append('missing or unexpected case/method')
        for k,r in cases.items():
            if r.get('status')!='completed' or r.get('error'): issues.append(f'case error {k}: {r.get("error")}')
    raw=attempt(lambda:indexed(records(folder/'endpoints.csv'),('case','method','endpoint')))
    if raw is not None:
        if set(raw)!=EXPECTED: issues.append(f'endpoint inventory mismatch: missing={sorted(EXPECTED-set(raw))}; extra={sorted(set(raw)-EXPECTED)}')
        for k,r in raw.items():
            def check():
                a,b=float(r['value']),float(r['reference']); e=k[-1]
                endpoints[k]=a
                if not value_valid(a,e) or not value_valid(b,e) or not close(a,b,e): issues.append(f'endpoint mismatch {k}: {a} vs {b}')
            attempt(check)
    v=attempt(lambda:indexed(records(folder/'versions.csv'),('package',)))
    if v is not None:
        versions={k[0]:r['version'] for k,r in v.items()}
        if any(not versions.get(p) or not v[(p,)].get('path') for p in REQUIRED): issues.append('required dependency version/path missing')
        if versions.get('EcoOrd')!=expected_version: issues.append('candidate version mismatch')
    if not (folder/'session.txt').is_file(): issues.append('session metadata missing')
    return {'status':'PASS' if not issues else 'FAIL','issues':issues,'endpoint_count':len(endpoints),'versions':versions},endpoints

def manifest_hash(run):
    # Canonical JSON prevents CRLF/LF or record ordering from changing identity.
    manifest=json.loads((run/'source-manifest.json').read_text(encoding='utf-8'))
    if not isinstance(manifest,list) or not manifest or any(not isinstance(r,dict) or set(r)!={'path','sha256','bytes'} for r in manifest):
        raise ValueError('Invalid source manifest')
    if len({r['path'] for r in manifest})!=len(manifest): raise ValueError('Duplicate manifest path')
    return hashlib.sha256(json.dumps(sorted(manifest,key=lambda r:r['path']),sort_keys=True,separators=(',',':')).encode()).hexdigest()

def compare_runs(runs, expected_version):
    summaries=[]; all_values=[]; manifests=[]; issues=[]
    for run in runs:
        report,values=audit(run/'reference-09C',expected_version)
        summaries.append({'run':str(run),**report}); all_values.append(values)
        try: manifests.append(manifest_hash(run))
        except (OSError,ValueError,TypeError,KeyError) as e: issues.append(str(e))
        if report['status']!='PASS': issues.append(f'within-environment audit failed: {run}')
    if len(set(manifests))!=1 or len(manifests)!=len(runs): issues.append('source manifests differ or are absent')
    comparisons=[]
    for i,j in itertools.combinations(range(len(runs)),2):
        a,b=all_values[i],all_values[j]
        differences=[{'endpoint':k,'left':a[k],'right':b[k]} for k in sorted(set(a)&set(b)) if not close(a[k],b[k],k[-1])]
        if set(a)!=EXPECTED or set(b)!=EXPECTED or differences: issues.append(f'cross-environment mismatch: {runs[i]} vs {runs[j]}')
        changed={p:[summaries[i]['versions'].get(p),summaries[j]['versions'].get(p)] for p in REQUIRED-{'EcoOrd'} if summaries[i]['versions'].get(p)!=summaries[j]['versions'].get(p)}
        comparisons.append({'left':str(runs[i]),'right':str(runs[j]),'changed_required_versions':changed,'differences':differences})
    distinct=len({tuple(sorted((p,s['versions'].get(p)) for p in REQUIRED-{'EcoOrd'})) for s in summaries})
    status='FAIL' if issues else 'PASS' if distinct>=2 else 'PENDING_DISTINCT_VERSIONS'
    return {'status':status,'issues':issues,'runs':summaries,'comparisons':comparisons,'distinct_required_version_sets':distinct,'release':'PENDING_REVIEW'}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--version',required=True); p.add_argument('--output',type=Path,required=True)
    mode=p.add_mutually_exclusive_group(required=True)
    mode.add_argument('--folder',type=Path); mode.add_argument('--runs',type=Path,nargs='+')
    a=p.parse_args()
    if a.output.exists(): p.error('output must not already exist')
    if a.runs and (len(a.runs)<2 or len(set(x.resolve() for x in a.runs))!=len(a.runs)): p.error('provide at least two distinct runs')
    report=audit(a.folder,a.version)[0] if a.folder else compare_runs(a.runs,a.version)
    a.output.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8')
    print(report['status'], 'see', a.output)
    return {'PASS':0,'FAIL':1,'PENDING_DISTINCT_VERSIONS':2}[report['status']]
if __name__=='__main__': raise SystemExit(main())
