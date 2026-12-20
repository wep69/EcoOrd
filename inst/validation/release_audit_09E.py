#!/usr/bin/env python3
"""Conservative release dossier audit. Never publishes or grants release approval."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import re
import sys
from collections import Counter
import benchmark_09B as bench
import editorial_audit_09D as editorial
import reference_audit_09C as reference
import scientific_review_09A as science

IGNORE = {'.git', '.Rproj.user', '__pycache__'}
BASE = {'source-inventory','editorial-09D-source', 'documentation-10C-source','preflight-10A-source','runtime-pair-10A','runtime','static-R','dependencies','install','installed-smoke','reference-09C-execution','reference-09C-audit'}
FULL = BASE | {'testthat','build','tarball-sha256','check','scientific-integrity-09A','benchmark-09B-execution','editorial-09D-execution','editorial-09D-artifact-audit'} | {f'calibration-{v[0]}-{k}-execution' for k,v in science.SPECS.items()}

def digest(p):
    return science.sha(p)

def files(root, source=False):
    for p in sorted(root.rglob('*')):
        parts=p.relative_to(root).parts
        if source and any(x in IGNORE or x.endswith('.Rcheck') for x in parts): continue
        if p.is_symlink(): raise ValueError(f'Symlink not accepted: {p}')
        if p.is_file(): yield p

def inventory(root, source=False):
    return {p.relative_to(root).as_posix(): {'sha256':digest(p),'bytes':p.stat().st_size} for p in files(root,source)}

def load(p):
    return json.loads(p.read_text(encoding='utf-8'))

def rows(p):
    with p.open(encoding='utf-8-sig',newline='') as f:
        reader=csv.DictReader(f)
        if not reader.fieldnames or len(set(reader.fieldnames))!=len(reader.fieldnames): raise ValueError('Invalid CSV header')
        data=list(reader)
        if any(None in r or any(v is None for v in r.values()) for r in data): raise ValueError('Malformed CSV row')
        return data

def unique(rr,key):
    d={}
    for r in rr:
        k=r[key]
        if not k or k in d: raise ValueError(f'Duplicate/empty {key}: {k}')
        d[k]=r
    return d

def source_check(run, expected):
    rec=unique(load(run/'source-manifest.json'),'path')
    declared={k:{'sha256':r['sha256'],'bytes':r['bytes']} for k,r in rec.items()}
    if declared!=expected or inventory(run/'source/EcoOrd',True)!=expected:
        raise ValueError('Source copy or manifest differs from trusted candidate')
    return len(expected)

def gates_check(run, required, full=False):
    rr=rows(run/'gates.csv'); g=unique(rr,'gate'); summary=load(run/'summary.json')
    if summary['gates']!=rr: raise ValueError('Gate CSV/JSON mismatch')
    if any(r['status']=='FAIL' for r in rr) or summary['release_verdict']=='NO-GO': raise ValueError('Failed execution gate')
    if full and summary['profile']!='full': raise FileNotFoundError('Full profile required; current profile is insufficient evidence')
    missing=sorted(k for k in required if k not in g or g[k]['status']!='PASS')
    if missing: raise FileNotFoundError('Required PASS absent: '+', '.join(missing))
    if any(r['status'] in ('MISSING','BLOCKED') for r in rr): raise FileNotFoundError('Run contains missing/blocked gates')
    return len(required)

def log_check(run, required):
    # Inventory and tarball hash are recorded directly, not subprocess logs.
    names=required-{'source-inventory','tarball-sha256','runtime-pair-10A'}
    missing=[k for k in sorted(names) if not (run/'logs'/f'{k}.log').is_file()]
    if missing: raise FileNotFoundError('Missing execution logs: '+', '.join(missing))
    if 'runtime-pair-10A' in required:
        for label in ('runtime-R-identity','runtime-Rscript-identity'):
            if not (run/'logs'/f'{label}.log').is_file(): raise FileNotFoundError('Missing runtime identity log: '+label)
    return len(names)

def tar_check(run, version):
    tar=run/'build'/f'EcoOrd_{version}.tar.gz'
    g=unique(rows(run/'gates.csv'),'gate')
    if digest(tar)!=g['tarball-sha256']['detail']: raise ValueError('Tarball hash mismatch')
    log=(run/'build/EcoOrd.Rcheck/00check.log').read_text(encoding='utf-8',errors='replace')
    status=re.findall(r'^Status:\s*(.+)$',log,re.M)
    if not status or not re.fullmatch(r'OK|\d+ NOTE[S]?',status[-1].strip()): raise ValueError('Check status not clean of errors/warnings')
    return status[-1].strip()

def benchmark_check(root,version):
    meta=load(root/'metadata.json'); plan={r['id']:r for r in bench.plan('full')}
    attempts=unique(rows(root/'attempts.csv'),'id')
    if (meta['version'],meta['profile'],meta['status'],meta['attempted'],meta['ok'],meta['failed'],meta['timeouts'])!=(version,'full','complete',len(plan),len(plan),0,0) or set(attempts)!=set(plan): raise ValueError('Incomplete or failed full benchmark')
    for k,c in plan.items():
        r=attempts[k]; raw=rows(root/'raw'/f'{k}.csv')
        if len(raw)!=1 or any(str(r[key])!=str(val) for key,val in c.items()) or any(r[f]!=raw[0][f] for f in bench.FIELDS): raise ValueError(f'Benchmark identity mismatch: {k}')
        if r['status']!='ok': raise ValueError(f'Failed benchmark: {k}')
        bench.validate(raw[0],c,version); bench.num(r,'process_seconds')
    return {'attempts':len(plan),'nonconverged':sum(r['converged']=='FALSE' for r in attempts.values()),'warnings':sum(int(float(r['warning_count'])) for r in attempts.values())}

def calibration_check(run):
    results=[]
    for phase in science.SPECS:
        results+=science.audit_phase(run,phase,1000,999,.95 if phase in ('08A','08B') else .05)
    if len(results)!=384: raise ValueError('Incomplete calibration inventory')
    return {'endpoints':len(results),'triage':dict(Counter(r['triage'] for r in results)), 'reference_review':sum(r['reference_review'] for r in results)}

def evidence(run):
    # Bind review to actual evidence, not installed libraries or temporary files.
    selected={'preflight-10A.json','dependencies-10A.csv','installed-packages-10A.csv','gates.csv','summary.json','source-manifest.json','timings.json','testthat-results.csv','editorial-source-09D.json','editorial-artifacts-09D.json','reference-audit-09C.json','method-capabilities-full.csv','method-capabilities-smoke.csv'}
    dirs={'logs','scientific-review','benchmark-09B','reference-09C','editorial-09D','cookbook'} | {f'calibration-{v[0]}-{k}' for k,v in science.SPECS.items()}
    result={}
    for p in sorted(run.iterdir()):
        if p.is_symlink(): raise ValueError('Symlink in run evidence')
        if p.name in selected and p.is_file(): result[p.name]={'sha256':digest(p),'bytes':p.stat().st_size}
        elif p.name in dirs and p.is_dir():
            result.update({p.name+'/'+k:v for k,v in inventory(p).items()})
    for p in sorted((run/'build').glob('EcoOrd_*.tar.gz'))+list((run/'build/EcoOrd.Rcheck').glob('00*.log')):
        if p.is_symlink(): raise ValueError('Symlink in build evidence')
        result[p.relative_to(run).as_posix()]={'sha256':digest(p),'bytes':p.stat().st_size}
    return result

def review_check(path, policy, seal, available):
    data=unique(rows(path),'id'); expected={r['id']:r['criterion'] for r in policy}
    if set(data)!=set(expected): raise ValueError('Review inventory mismatch')
    pending=[]; rejected=[]
    for k,r in data.items():
        if r['criterion']!=expected[k]: raise ValueError(f'Changed review criterion: {k}')
        status=r['status']
        if status not in ('PENDING','ACCEPT','REJECT'): raise ValueError('Unknown review status')
        if status=='PENDING': pending.append(k); continue
        if r['evidence_sha256']!=seal or not all(r[x].strip() for x in ('reviewer','date','rationale','evidence')): raise ValueError(f'Unbound/incomplete review: {k}')
        from datetime import date
        date.fromisoformat(r['date'])
        if not all(x in available for x in r['evidence'].split(';')): raise ValueError(f'Unknown evidence reference: {k}')
        if status=='REJECT': rejected.append(k)
    return {'pending':pending,'rejected':rejected}

def audit(pkg,primary,secondary,out,review=None):
    expected=inventory(pkg,True); version=re.search(r'^Version:\s*(\S+)',(pkg/'DESCRIPTION').read_text(),re.M).group(1)
    policy=rows(pkg/'inst/validation/release-review-09E.csv'); report=[]
    def gate(name,fn):
        try: report.append({'gate':name,'status':'PASS','detail':fn()})
        except FileNotFoundError as exc: report.append({'gate':name,'status':'PENDING','detail':str(exc)})
        except (OSError,ValueError,KeyError,TypeError,IndexError,StopIteration,OverflowError,csv.Error) as exc: report.append({'gate':name,'status':'FAIL','detail':str(exc)})
    for label,run in [('primary',primary),('secondary',secondary)]:
        if run is None:
            report.append({'gate':label,'status':'PENDING','detail':'No run supplied'}); continue
        gate(label+'-source',lambda:source_check(run,expected))
        required=FULL | {'cookbook-'+p.stem for p in (pkg/'inst/cookbook/ex').glob('*.R')} if label=='primary' else BASE
        gate(label+'-gates',lambda:gates_check(run,required,label=='primary'))
        gate(label+'-logs',lambda:log_check(run,required))
    if primary:
        gate('tarball-check',lambda:tar_check(primary,version))
        gate('calibration',lambda:calibration_check(primary))
        gate('benchmark',lambda:benchmark_check(primary/'benchmark-09B',version))
        def ed():
            r=editorial.check_output(primary/'editorial-09D','full',version)
            if r['status']!='PASS': raise ValueError(str(r['issues']))
            return len(r['passed_checks'])
        if (primary/'editorial-09D').is_dir(): gate('editorial',ed)
        else: report.append({'gate':'editorial','status':'PENDING','detail':'No artifact folder'})
    if primary and secondary:
        def comp():
            if primary.resolve()==secondary.resolve(): raise ValueError('Distinct runs required')
            if not all((r/'reference-09C').is_dir() for r in (primary,secondary)): raise FileNotFoundError('Reference evidence missing')
            res=reference.compare_runs([primary,secondary],version)
            if res['status']=='PENDING_DISTINCT_VERSIONS': raise FileNotFoundError('Distinct dependency versions required')
            if res['status']!='PASS': raise ValueError(str(res['issues']))
            return res['distinct_required_version_sets']
        gate('cross-environment',comp)
    evidence_map={}
    def collect():
        for label,run in [('primary',primary),('secondary',secondary)]:
            if run: evidence_map.update({label+'/'+k:v for k,v in evidence(run).items()})
        return len(evidence_map)
    gate('evidence-inventory',collect)
    seal=hashlib.sha256(json.dumps({'version':version,'source':expected,'evidence':evidence_map},sort_keys=True,separators=(',',':')).encode()).hexdigest()
    manual={'pending':[r['id'] for r in policy],'rejected':[]}
    if review:
        def rev():
            manual.update(review_check(review,policy,seal,evidence_map)); return manual
        gate('manual-record',rev)
    verdict='NO_GO' if any(r['status']=='FAIL' for r in report) or manual['rejected'] else 'PENDING_EVIDENCE' if any(r['status']=='PENDING' for r in report) else 'PENDING_REVIEW' if manual['pending'] else 'REVIEW_RECORDED_NOT_RELEASED'
    out.mkdir(parents=True,exist_ok=False)
    (out/'dossier.json').write_text(json.dumps({'version':version,'verdict':verdict,'gates':report,'manual':manual,'evidence_sha256':seal,'authorization':'NONE'},indent=2,ensure_ascii=False),encoding='utf-8')
    (out/'evidence.json').write_text(json.dumps(evidence_map,indent=2),encoding='utf-8')
    with (out/'review-template.csv').open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=['id','criterion','status','reviewer','date','rationale','evidence','evidence_sha256']); w.writeheader()
        for r in policy: w.writerow(dict(r,status='PENDING',evidence_sha256=seal))
    return verdict

def main():
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('--pkg',type=Path,default=Path(__file__).resolve().parents[2]); p.add_argument('--primary',type=Path); p.add_argument('--secondary',type=Path); p.add_argument('--review',type=Path); p.add_argument('--output',type=Path,required=True); a=p.parse_args()
    roots=[a.pkg,*[r for r in (a.primary,a.secondary) if r]]
    if a.output.exists() or any(a.output.resolve()==r.resolve() or r.resolve() in a.output.resolve().parents for r in roots): p.error('Use a new output outside source and run folders')
    verdict=audit(a.pkg,a.primary,a.secondary,a.output,a.review); print(verdict); return 1 if verdict=='NO_GO' else 0 if verdict=='REVIEW_RECORDED_NOT_RELEASED' else 2
if __name__=='__main__': sys.exit(main())
