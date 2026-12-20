#!/usr/bin/env python3
"""Fresh-process EcoOrd benchmark; descriptive, never a release approval."""
import argparse
import csv
import itertools
import json
import math
import os
from pathlib import Path
import platform
import statistics
import subprocess
import sys
import time

METHODS = ('distance','pcoa','ca','rda','cca','dbrda','nmds','permanova','permdisp','bootstrap')
VARIABLE = set(METHODS) - {'distance','pcoa','ca'}
FIELDS = ('method','n','p','work','seed','status','elapsed','cpu','ncell_base','vcell_base','ncell_max','vcell_max','heap_max_mib_sum','object_bytes','quality','accepted','converged','warning_count','warnings','error','version')
METRICS = ('elapsed','cpu','heap_max_mib_sum','object_bytes','process_seconds')

def plan(profile):
    shapes = [('base',48,12)] if profile=='smoke' else [('base',48,12),('sites',192,12),('species',48,48),('both',192,48)]
    reps = 2 if profile=='smoke' else 3
    cases=[]
    for method in METHODS:
        low = 3 if method=='nmds' else (9 if profile=='smoke' else 39) if method in VARIABLE else 0
        high = 12 if method=='nmds' else 199
        scenarios = [(s,n,p,low) for s,n,p in shapes]
        if profile=='full' and method in VARIABLE:
            scenarios.append(('work',48,12,high))
        for (scenario,n,p,work),rep in itertools.product(scenarios,range(1,reps+1)):
            # Same input seed across methods and effort levels at a given shape.
            seed=260000+n*1000+p*10+rep
            cases.append(dict(id=f'{method}-{scenario}-{rep}',scenario=scenario,rep=rep,method=method,n=n,p=p,work=work,seed=seed))
    return cases

def num(row, key):
    v=float(row[key]);
    if not math.isfinite(v) or v<0: raise ValueError(f'invalid {key}')
    return v

def validate(row,case,version):
    if set(row)!=set(FIELDS): raise ValueError('worker schema mismatch')
    for k in ('method','n','p','work','seed'):
        if str(row[k])!=str(case[k]): raise ValueError(f'worker identity mismatch: {k}')
    if row['version']!=version: raise ValueError('worker version mismatch')
    if row['status'] not in ('ok','failed'): raise ValueError('worker status invalid')
    for k in ('elapsed','cpu','ncell_base','vcell_base','ncell_max','vcell_max','heap_max_mib_sum','warning_count'): num(row,k)
    for base,peak in [('ncell_base','ncell_max'),('vcell_base','vcell_max')]:
        if num(row,peak)<num(row,base): raise ValueError('heap peak below baseline')
    if row['status']=='ok':
        num(row,'object_bytes')
        if case['method'] in ('permanova','permdisp','bootstrap'):
            accepted=num(row,'accepted')
            if accepted<1 or accepted!=int(accepted) or accepted>case['work']: raise ValueError('invalid accepted count')
        if case['method']=='nmds' and row['converged'] not in ('TRUE','FALSE'): raise ValueError('invalid convergence flag')
    if num(row,'warning_count') % 1: raise ValueError('invalid warning count')
    return row

def run_case(case,rs,worker,root,version,timeout,env):
    name=case['id']; result=root/'raw'/f'{name}.csv'; log=root/'logs'/f'{name}.log'
    row={k:'' for k in FIELDS}; row.update(case); row.update(version=version,status='failed')
    start=time.perf_counter()
    try:
        with log.open('wb') as f:
            proc=subprocess.run([rs,'--vanilla',str(worker),*[str(case[k]) for k in ('method','n','p','work','seed')],str(result),version],stdout=f,stderr=subprocess.STDOUT,env=env,timeout=timeout,check=False)
        if proc.returncode!=0: raise ValueError(f'worker exit {proc.returncode}')
        with result.open(encoding='utf-8-sig',newline='') as f: data=list(csv.DictReader(f))
        if len(data)!=1: raise ValueError('expected one worker record')
        row.update(validate(data[0],case,version))
    except subprocess.TimeoutExpired:
        row.update(status='timeout',error=f'process exceeded {timeout}s')
    except (OSError,ValueError,csv.Error,UnicodeError,KeyError,TypeError) as exc:
        row.update(status='failed',error=str(exc))
    row['process_seconds']=time.perf_counter()-start
    return row

def summarize(rows):
    groups={}
    for r in rows: groups.setdefault((r['method'],r['scenario'],int(r['n']),int(r['p']),int(r['work'])),[]).append(r)
    output=[]
    for key,group in groups.items():
        ok=[r for r in group if r['status']=='ok']
        s=dict(zip(('method','scenario','n','p','work'),key))
        s.update(attempted=len(group),ok=len(ok),failed=sum(r['status']=='failed' for r in group),timeout=sum(r['status']=='timeout' for r in group),warned=sum(num(r,'warning_count')>0 for r in ok),nonconverged=sum(str(r['converged']).upper()=='FALSE' for r in ok),partial_bootstrap=sum(r['method']=='bootstrap' and num(r,'accepted')<int(r['work']) for r in ok))
        for metric in METRICS:
            vals=[num(r,metric) for r in ok]
            s.update({metric+'_median':statistics.median(vals) if vals else '',metric+'_min':min(vals) if vals else '',metric+'_max':max(vals) if vals else ''})
        output.append(s)
    return output

def paired_scaling(rows):
    base={(r['method'],r['rep']):r for r in rows if r['scenario']=='base'}
    groups={}
    for r in rows:
        if r['scenario']!='base': groups.setdefault((r['method'],r['scenario']),[]).append(r)
    output=[]
    for (method,scenario), group in groups.items():
        pairs=[(r,base.get((method,r['rep']))) for r in group]
        out=dict(method=method,scenario=scenario,attempted_pairs=len(pairs))
        for metric in ('elapsed','heap_max_mib_sum','object_bytes'):
            ratios=[num(r,metric)/num(b,metric) for r,b in pairs if b and r['status']==b['status']=='ok' and num(b,metric)>0]
            out[metric+'_valid_pairs']=len(ratios)
            out[metric+'_median_ratio']=statistics.median(ratios) if ratios else ''
        output.append(out)
    return output

def write_csv(path, rows):
    with path.open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--rscript',required=True); p.add_argument('--output',type=Path,required=True)
    p.add_argument('--profile',choices=['smoke','full'],default='smoke'); p.add_argument('--timeout',type=int)
    a=p.parse_args(); timeout=a.timeout if a.timeout is not None else (120 if a.profile=='smoke' else 600)
    if timeout<=0: p.error('timeout must be positive')
    root=a.output.resolve(); pkg=Path(__file__).resolve().parents[2]
    if root.exists() or root==pkg or pkg in root.parents: p.error('output must be new and outside source')
    version=next(l.split(':',1)[1].strip() for l in (pkg/'DESCRIPTION').read_text().splitlines() if l.startswith('Version:'))
    root.mkdir(parents=True); (root/'raw').mkdir(); (root/'logs').mkdir()
    env=os.environ.copy(); threads={k:'1' for k in ('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS','MKL_NUM_THREADS','VECLIB_MAXIMUM_THREADS','BLIS_NUM_THREADS')}; env.update(threads)
    cases=plan(a.profile); write_csv(root/'plan.csv',cases)
    # Deterministic shuffled schedule reduces systematic method/order effects.
    import random
    random.Random(20261215).shuffle(cases)
    write_csv(root/'execution-order.csv',[dict(order=i,**c) for i,c in enumerate(cases,1)])
    meta=dict(version=version,profile=a.profile,timeout_seconds=timeout,platform=platform.platform(),machine=platform.machine(),processor=platform.processor(),logical_cpus=os.cpu_count(),python=sys.version,requested_threads=threads,attempted=len(cases),status='running')
    (root/'metadata.json').write_text(json.dumps(meta,indent=2),encoding='utf-8')
    rows=[]
    for case in cases:
        row=run_case(case,a.rscript,pkg/'inst/validation/benchmark_worker_09B.R',root,version,timeout,env)
        rows.append(row); write_csv(root/'attempts.csv',rows)
        print(case['id'],row['status'],flush=True)
    summary=summarize(rows); write_csv(root/'summary.csv',summary)
    scaling=paired_scaling(rows)
    if scaling: write_csv(root/'scaling.csv',scaling)
    meta.update(status='complete',ok=sum(r['status']=='ok' for r in rows),failed=sum(r['status']=='failed' for r in rows),timeouts=sum(r['status']=='timeout' for r in rows))
    (root/'metadata.json').write_text(json.dumps(meta,indent=2),encoding='utf-8')
    return 0 if meta['ok']==len(cases) else 1

if __name__=='__main__': sys.exit(main())
