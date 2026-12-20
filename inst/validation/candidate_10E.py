#!/usr/bin/env python3
"""Verified candidate launcher. Python 3.9+, no installation or publication."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import zipfile
import distribution_10D as dist

VERSION = '0.6.0.9064'


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def save(path, data):
    tmp = path.with_suffix('.tmp')
    tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False)+'\n', encoding='utf-8')
    tmp.replace(path)


def verify(archive, manifest, source):
    result = dist.verify(archive, manifest, source)
    if result['version'] != VERSION or archive.name != f'EcoOrd_{VERSION}_10E.zip':
        raise ValueError('Wrong candidate identity')
    return result


def outside(path, *roots):
    path = path.resolve()
    if path.exists() or any(path == r.resolve() or r.resolve() in path.parents for r in roots):
        raise ValueError('Use a new output directory outside source and prior run')
    return path


def invoke(command):
    env = dict(os.environ, PYTHONDONTWRITEBYTECODE='1')
    return subprocess.run(command, env=env, check=False).returncode


def check_dossier(d, code, review=False):
    expected = {'NO_GO': 1, 'PENDING_EVIDENCE': 2, 'PENDING_REVIEW': 2}
    if review:
        expected['REVIEW_RECORDED_NOT_RELEASED'] = 0
    if d['version'] != VERSION or d['authorization'] != 'NONE' or expected.get(d['verdict']) != code:
        raise ValueError('Unexpected dossier identity, authorization or exit code')
    return d['verdict']


def execute(a, runner=invoke):
    source = a.source.resolve()
    initial = verify(a.archive, a.manifest, source)
    roots = [source]
    if a.command == 'review':
        roots.append(a.run.resolve())
    out = outside(a.output, *roots)
    base = [sys.executable, '-B']
    validation = source/'inst/validation'
    if a.command == 'run':
        cmd = base + [str(validation/'windows_runner_10B.py'), '--pkg', str(source), '--output', str(out/'run'), '--profile', a.profile]
        for flag, values in [('--r-bin', [a.r_bin]), ('--dependency-lib', a.dependency_lib), ('--secondary-r-bin', [a.secondary_r_bin]), ('--secondary-lib', a.secondary_lib), ('--benchmark-timeout', [a.benchmark_timeout])]:
            for val in values:
                if val is not None: cmd += [flag, str(val)]
        if a.dry_run:
            return runner(cmd+['--dry-run'])
    else:
        prior = a.run.resolve()
        status = read(prior/'candidate.json')
        if (status['version'], status['verdict'], status['authorization'], status['source_after']) != (VERSION, 'PENDING_REVIEW', 'NONE', initial):
            raise ValueError('Full verified run with pending review required')
        execution = read(prior/'run/execution.json')
        if execution['verdict'] != 'PENDING_REVIEW' or execution['authorization'] != 'NONE' or not execution['source_unchanged']:
            raise ValueError('Prior staged execution not eligible for review')
        old = read(prior/'run/dossier/dossier.json')
        if check_dossier(old,2) != 'PENDING_REVIEW' or old['evidence_sha256'] != status['evidence_sha256']:
            raise ValueError('Prior evidence seal mismatch')
        cmd = base + [str(validation/'release_audit_09E.py'), '--pkg', str(source), '--primary', str(prior/'run/primary'), '--secondary', str(prior/'run/secondary'), '--review', str(a.review.resolve()), '--output', str(out/'dossier')]
    out.mkdir(parents=True, exist_ok=False)
    state = {'version': VERSION, 'authorization': 'NONE', 'source_before': initial, 'verdict': 'IN_PROGRESS', 'command': cmd}
    save(out/'candidate.json', state)
    code = 1
    try:
        code = runner(cmd)
        state['child_exit_code'] = code
        state['source_after'] = verify(a.archive,a.manifest,source)
        if state['source_after'] != initial: raise ValueError('Distribution changed during execution')
        if a.command == 'run':
            result = read(out/'run/execution.json')
            verdict = result['verdict']
            expected = {'NO_GO':1,'PENDING_EVIDENCE':2,'PENDING_REVIEW':2,'INTERRUPTED':130}
            if result['version'] != VERSION or result['authorization'] != 'NONE' or expected.get(verdict) != code:
                raise ValueError('Invalid staged execution result')
            if verdict == 'PENDING_REVIEW':
                if a.profile != 'full' or not result['source_unchanged'] or {s['stage']:s['status'] for s in result['stages']} != {'static':'PASS','smoke':'PASS','primary':'PASS','secondary':'PASS','dossier':'PENDING'}:
                    raise ValueError('Incomplete full execution')
                d = read(out/'run/dossier/dossier.json')
                if check_dossier(d,2) != verdict: raise ValueError('Inconsistent dossier')
                state['evidence_sha256'] = d['evidence_sha256']
        else:
            d = read(out/'dossier/dossier.json')
            verdict = check_dossier(d,code,review=True)
            if d['evidence_sha256'] != old['evidence_sha256']: raise ValueError('Reviewed evidence changed after original run')
            state['evidence_sha256'] = d['evidence_sha256']
        state['verdict'] = verdict
    except KeyboardInterrupt:
        state['verdict'] = 'INTERRUPTED'; code = 130
    except (OSError, ValueError, KeyError, TypeError, RuntimeError, zipfile.BadZipFile) as exc:
        state.update(verdict='NO_GO', error=str(exc)); code = 1
    finally:
        save(out/'candidate.json', state)
    print(f'{state["verdict"]}: {out / "candidate.json"}', flush=True)
    return code


def main():
    p = argparse.ArgumentParser(description=__doc__)
    sub = p.add_subparsers(dest='command', required=True)
    run = sub.add_parser('run'); review = sub.add_parser('review')
    for parser in (run,review):
        for name in ('archive','manifest','source','output'):
            parser.add_argument('--'+name, type=Path, required=True)
    run.add_argument('--profile',choices=['static','smoke','full'],default='full')
    run.add_argument('--dry-run',action='store_true'); run.add_argument('--r-bin',type=Path)
    run.add_argument('--dependency-lib',type=Path,action='append',default=[])
    run.add_argument('--secondary-r-bin',type=Path); run.add_argument('--secondary-lib',type=Path,action='append',default=[])
    run.add_argument('--benchmark-timeout',type=int)
    review.add_argument('--run',type=Path,required=True); review.add_argument('--review',type=Path,required=True)
    try:
        return execute(p.parse_args())
    except (OSError, ValueError, KeyError, TypeError, RuntimeError, zipfile.BadZipFile) as exc:
        print('NO_GO:',exc,file=sys.stderr); return 1

if __name__ == '__main__': sys.exit(main())
