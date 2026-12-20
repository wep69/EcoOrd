#!/usr/bin/env python3
"""Staged local validation launcher (Python >= 3.9; Windows or other OS).
No dependency installation, automatic acceptance, or publication.
"""
import argparse
import csv
import json
import hashlib
import platform
import re
import subprocess
import sys
import time
from pathlib import Path
from datetime import datetime, timezone
import release_audit_09E as release

STATIC = {'source-inventory', 'editorial-09D-source', 'documentation-10C-source', 'preflight-10A-source',
          'runtime-pair-10A', 'runtime', 'static-R'}
SMOKE = release.BASE | {'editorial-09D-execution', 'editorial-09D-artifact-audit'}


def timestamp():
    return datetime.now(timezone.utc).isoformat()


def source_seal(pkg):
    return hashlib.sha256(json.dumps(release.inventory(pkg, True), sort_keys=True,
        separators=(',', ':')).encode()).hexdigest()


def save(path, data):
    tmp = path.with_suffix('.tmp')
    tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding='utf-8')
    tmp.replace(path)


def plan(pkg, out, profile, rbin, libs, secondary_rbin=None, secondary_libs=(), timeout=None):
    driver = [sys.executable, str(pkg/'inst/validation/run_local_validation.py'), '--pkg', str(pkg)]
    def stage(name, flags, r, libraries):
        args = driver + ['--output', str(out/name)] + flags
        if r is not None: args += ['--r-bin', str(r)]
        for lib in libraries: args += ['--dependency-lib', str(lib)]
        return {'stage': name, 'command': args, 'status': 'NOT_RUN'}
    stages = [stage('static', ['--profile','static'], rbin, libs)]
    if profile != 'static':
        stages.append(stage('smoke', ['--profile','smoke','--reference-check','--editorial-check'], rbin, libs))
    if profile == 'full':
        flags = ['--release-suite']
        if timeout is not None: flags += ['--benchmark-timeout', str(timeout)]
        stages.append(stage('primary', flags, rbin, libs))
        if secondary_rbin is not None or secondary_libs:
            stages.append(stage('secondary', ['--profile','smoke','--reference-check'], secondary_rbin or rbin, secondary_libs))
    stages.append({'stage':'dossier','status':'NOT_RUN'})
    return stages


def inspect_run(folder, name, code, pkg):
    """Validate the driver's recorded gates; exit 0 alone is insufficient."""
    try:
        summary = release.load(folder/'summary.json')
        rr = release.rows(folder/'gates.csv')
        gates = release.unique(rr, 'gate')
        if summary['gates'] != rr: raise ValueError('CSV/JSON gate mismatch')
        expected_profile = {'static':'static','smoke':'smoke','primary':'full','secondary':'smoke'}[name]
        if summary['profile'] != expected_profile: raise ValueError('Unexpected profile')
        if any(r['status'] not in ('PASS','FAIL','MISSING','BLOCKED','MANUAL') for r in rr):
            raise ValueError('Unknown gate status')
        required = {'static':STATIC, 'smoke':SMOKE, 'primary':release.FULL |
                    {'cookbook-'+p.stem for p in (pkg/'inst/cookbook/ex').glob('*.R')}, 'secondary':release.BASE}[name]
        issues = [dict(r) for r in rr if r['status'] in ('FAIL','MISSING','BLOCKED')]
        missing = sorted(required - {k for k,v in gates.items() if v['status']=='PASS'})
        if code not in (0,1,2) or code == 1 or summary['release_verdict'] == 'NO-GO' or any(r['status']=='FAIL' for r in issues):
            status = 'FAIL'
        elif code == 2 or issues:
            status = 'BLOCKED'
        elif missing or summary['release_verdict'] != 'PENDING_REVIEW':
            status = 'FAIL'
        else:
            release.source_check(folder, release.inventory(pkg, True))
            release.log_check(folder, required)
            status = 'PASS'
        return {'status':status,'issues':issues,'required_not_passed':missing}
    except (OSError, ValueError, KeyError, TypeError, IndexError, csv.Error) as exc:
        return {'status':'FAIL','issues':[{'detail':str(exc)}]}


def invoke(command, log):
    with log.open('wb') as f:
        try:
            return subprocess.run(command, stdout=f, stderr=subprocess.STDOUT, check=False).returncode
        except OSError as exc:
            f.write(str(exc).encode('utf-8', errors='replace'))
            return 125


def execute(pkg, out, stages, runner=invoke):
    out.mkdir(parents=True, exist_ok=False)
    seal = source_seal(pkg)
    state = {'started_utc':timestamp(),'source_sha256':seal,'package':str(pkg),
             'version':re.search(r'^Version:\s*(\S+)', (pkg/'DESCRIPTION').read_text(encoding='utf-8'), re.M).group(1),
             'platform':platform.platform(),'python':sys.version,'stages':stages,
             'verdict':'IN_PROGRESS','authorization':'NONE'}
    checkpoint = out/'execution.json'
    def persist(): save(checkpoint, state)
    persist()
    blocked = False
    try:
        for s in stages:
            name = s['stage']
            if name != 'dossier' and (blocked or source_seal(pkg) != seal):
                s.update(status='SKIPPED', reason='Previous stage did not pass or source changed')
                blocked = True
                persist(); continue
            if name == 'dossier':
                cmd = [sys.executable,str(pkg/'inst/validation/release_audit_09E.py'),'--pkg',str(pkg),'--output',str(out/'dossier')]
                for label in ('primary','secondary'):
                    if (out/label).is_dir(): cmd += ['--'+label,str(out/label)]
                s['command'] = cmd
            s.update(status='RUNNING', started_utc=timestamp(), log=f'{name}.log'); persist()
            print(f'{name}: RUNNING; {out/s["log"]}', flush=True)
            t = time.monotonic()
            code = runner(s['command'], out/s['log'])
            s.update(exit_code=code, elapsed_seconds=round(time.monotonic()-t, 3), finished_utc=timestamp())
            if name == 'dossier':
                try:
                    d = release.load(out/'dossier/dossier.json')
                    verdict = d['verdict']
                    expected = {'NO_GO':1,'PENDING_EVIDENCE':2,'PENDING_REVIEW':2}
                    if d['authorization'] != 'NONE' or d['version'] != state['version'] or expected.get(verdict) != code:
                        raise ValueError('Unexpected dossier identity, authorization or exit code')
                    s.update(status='FAIL' if code==1 else 'PENDING', dossier_verdict=verdict)
                except (OSError, ValueError, KeyError, TypeError) as exc:
                    s.update(status='FAIL', issues=[{'detail':str(exc)}])
            else:
                s.update(inspect_run(out/name, name, code, pkg))
                blocked = s['status'] != 'PASS'
            print(f'{name}: {s["status"]}', flush=True); persist()
        state['source_unchanged'] = source_seal(pkg) == seal
        state['verdict'] = ('NO_GO' if not state['source_unchanged'] or any(s['status']=='FAIL' for s in stages)
                            else 'PENDING_EVIDENCE' if any(s['status'] in ('SKIPPED','BLOCKED') for s in stages)
                            else stages[-1].get('dossier_verdict','PENDING_EVIDENCE'))
    except KeyboardInterrupt:
        for s in stages:
            if s['status']=='RUNNING': s['status']='INTERRUPTED'
            elif s['status']=='NOT_RUN': s['status']='SKIPPED'
        state['verdict']='INTERRUPTED'
    except Exception as exc:
        for s in stages:
            if s['status']=='RUNNING': s['status']='FAIL'
            elif s['status']=='NOT_RUN': s['status']='SKIPPED'
        state.update(verdict='NO_GO', error=f'{type(exc).__name__}: {exc}')
    finally:
        state['finished_utc']=timestamp(); persist()
    print(f'{state["verdict"]}: {checkpoint}', flush=True)
    return {'NO_GO':1,'INTERRUPTED':130}.get(state['verdict'],2)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--pkg',type=Path,default=Path(__file__).resolve().parents[2]); p.add_argument('--output',type=Path,required=True)
    p.add_argument('--profile',choices=['static','smoke','full'],default='smoke')
    p.add_argument('--r-bin',type=Path); p.add_argument('--dependency-lib',type=Path,action='append',default=[])
    p.add_argument('--secondary-r-bin',type=Path); p.add_argument('--secondary-lib',type=Path,action='append',default=[])
    p.add_argument('--benchmark-timeout',type=int); p.add_argument('--dry-run',action='store_true')
    a=p.parse_args(); pkg=a.pkg.resolve(); out=a.output.resolve()
    if not (pkg/'DESCRIPTION').is_file() or not (pkg/'inst/validation/run_local_validation.py').is_file(): p.error('Invalid package root')
    if out.exists() or out==pkg or pkg in out.parents: p.error('Use a new output directory outside package')
    if a.profile!='full' and (a.secondary_r_bin or a.secondary_lib or a.benchmark_timeout is not None): p.error('Secondary environment and benchmark timeout require full profile')
    if a.benchmark_timeout is not None and a.benchmark_timeout<=0: p.error('Benchmark timeout must be positive')
    paths=[*a.dependency_lib,*a.secondary_lib,*[r for r in (a.r_bin,a.secondary_r_bin) if r is not None]]
    if any(not r.is_dir() for r in paths): p.error('R and library paths must be existing directories')
    stages=plan(pkg,out,a.profile,a.r_bin.resolve() if a.r_bin else None,[p.resolve() for p in a.dependency_lib],a.secondary_r_bin.resolve() if a.secondary_r_bin else None,[p.resolve() for p in a.secondary_lib],a.benchmark_timeout)
    if a.dry_run:
        print(json.dumps(stages,indent=2,ensure_ascii=False)); return 0
    return execute(pkg,out,stages)

if __name__=='__main__': sys.exit(main())
