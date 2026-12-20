#!/usr/bin/env python3
"""Portable validation driver. Requires Python >= 3.9 and local R.
No dependency installs, source modifications, or release publication.
"""
import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--pkg', type=Path, default=Path(__file__).resolve().parents[2])
    p.add_argument('--output', type=Path, required=True, help='New directory outside package')
    p.add_argument('--r-bin', type=Path, help='Directory containing R and Rscript (optional)')
    p.add_argument('--dependency-lib', type=Path, action='append', help='Explicit pre-provisioned dependency library (repeatable); omit to discover default libraries')
    p.add_argument('--profile', choices=['static', 'smoke', 'full'], default='full')
    p.add_argument('--cookbook', action='store_true', help='Also run historical full example sources, not compare frozen hashes')
    p.add_argument('--calibration-pcoa', action='store_true', help='Run optional prospective PCoA calibration after candidate installation (not a coverage acceptance gate)')
    p.add_argument('--calibration-constrained', action='store_true', help='Run optional CA/CCA/RDA/dbRDA calibration after installation (not a coverage gate)')
    p.add_argument('--calibration-permutation', action='store_true', help='Run optional global permutation size/power study after installation')
    p.add_argument('--calibration-dispersion', action='store_true', help='Run optional joint PERMANOVA/PERMDISP calibration after installation')
    p.add_argument('--calibration-geometry', action='store_true', help='Run optional non-Euclidean geometry calibration after installation')
    p.add_argument('--scientific-all', choices=['smoke','calibration'], help='Run all five studies with common controls and audit outputs; no automatic release')
    p.add_argument('--benchmark', choices=['smoke','full'], help='Run controlled fresh-process benchmark after candidate install')
    p.add_argument('--benchmark-timeout', type=int, help='Maximum seconds per benchmark process')
    p.add_argument('--reference-check', action='store_true', help='Run fixed numerical reference checks and version inventory (09C)')
    p.add_argument('--editorial-check', action='store_true', help='Run bilingual publication fixture and artifact audit (09D)')
    p.add_argument('--release-suite', action='store_true', help='Select full prospective scientific, reference, editorial, benchmark and cookbook suite')
    a = p.parse_args()
    if a.release_suite:
        if a.profile != 'full' or a.scientific_all not in (None,'calibration') or a.benchmark not in (None,'full'):
            p.error('--release-suite requires full profile, calibration and full benchmark')
        a.scientific_all, a.benchmark = 'calibration', 'full'
        a.reference_check = a.editorial_check = a.cookbook = True
    if a.editorial_check and a.profile=='static':
        p.error('Editorial artifact checks require smoke or full profile')
    if a.reference_check and a.profile=='static':
        p.error('Reference checks require smoke or full validation profile')
    if a.benchmark_timeout is not None and (not a.benchmark or a.benchmark_timeout<=0):
        p.error('--benchmark-timeout requires --benchmark and positive seconds')
    if a.benchmark and a.profile=='static':
        p.error('Benchmark requires smoke or full validation profile')
    if a.scientific_all:
        a.calibration_pcoa = a.calibration_constrained = a.calibration_permutation = a.calibration_dispersion = a.calibration_geometry = True
    if (a.calibration_pcoa or a.calibration_constrained or a.calibration_permutation or a.calibration_dispersion or a.calibration_geometry) and a.profile == 'static':
        p.error('Calibration requires smoke or full profile')
    src, out = a.pkg.resolve(), a.output.resolve()
    if not (src / 'DESCRIPTION').is_file() or not (src / 'R').is_dir():
        p.error('--pkg must be the EcoOrd package source root')
    if out == src or src in out.parents or out.exists():
        p.error('--output must be a new directory outside the package')
    if a.dependency_lib and any(not p.resolve().is_dir() for p in a.dependency_lib):
        p.error('--dependency-lib must point to existing directories')
    out.mkdir(parents=True)
    logs = out / 'logs'; logs.mkdir()
    lib = out / 'library'; lib.mkdir()
    tmp = out / 'tmp'; tmp.mkdir()
    build = out / 'build'; build.mkdir()
    copy = out / 'source' / 'EcoOrd'
    shutil.copytree(src, copy, ignore=shutil.ignore_patterns('.git', '.Rproj.user', '*.Rcheck', '__pycache__'))
    env = os.environ.copy()
    env.update(R_LIBS_USER=str(lib), R_LIBS=str(lib), TMPDIR=str(tmp), TMP=str(tmp), TEMP=str(tmp), _R_CHECK_FORCE_SUGGESTS_='true')
    # Keep existing dependency libraries visible, but prioritize a fresh EcoOrd install.
    suffix = '.exe' if os.name == 'nt' else ''
    def exe(name):
        path = str(a.r_bin / (name + suffix)) if a.r_bin else name
        return shutil.which(path)
    r, rs = exe('R'), exe('Rscript')
    rows = []
    timings = []
    manifest = []
    for f in sorted(copy.rglob('*')):
        if f.is_file():
            manifest.append({'path': f.relative_to(copy).as_posix(), 'sha256': hashlib.sha256(f.read_bytes()).hexdigest(), 'bytes': f.stat().st_size})
    (out / 'source-manifest.json').write_text(json.dumps(manifest, indent=2), encoding='utf-8')
    def record(name, status, detail=''):
        rows.append(dict(gate=name, status=status, detail=detail))
        print(f'{status} {name}: {detail}', flush=True)
    def run(name, cmd, cwd=out, runenv=env):
        log = logs / (name + '.log')
        started = time.perf_counter()
        try:
            with log.open('wb') as f:
                result = subprocess.run([str(x) for x in cmd], cwd=cwd, env=runenv, stdout=f, stderr=subprocess.STDOUT, check=False)
            return result.returncode, log.read_text(encoding='utf-8', errors='replace')
        except OSError as e:
            log.write_text(str(e), encoding='utf-8'); return 125, str(e)
        finally:
            timings.append({'gate': name, 'elapsed_seconds': round(time.perf_counter()-started, 6)})
    def gate(name, cmd, cwd=out, runenv=env):
        code, txt = run(name, cmd, cwd, runenv)
        record(name, 'PASS' if code == 0 else 'FAIL', f'exit={code}; logs/{name}.log')
        return code == 0, txt
    def finish():
        (out / 'timings.json').write_text(json.dumps(timings, indent=2), encoding='utf-8')
        with (out / 'gates.csv').open('w', newline='', encoding='utf-8') as f:
            w = csv.DictWriter(f, fieldnames=['gate','status','detail']); w.writeheader(); w.writerows(rows)
        verdict = 'NO-GO' if any(x['status'] == 'FAIL' for x in rows) else 'PENDING_REVIEW'
        (out / 'summary.json').write_text(json.dumps({'profile': a.profile, 'release_verdict': verdict, 'gates': rows}, indent=2), encoding='utf-8')
        return 1 if verdict == 'NO-GO' else (2 if any(x['status'] in ('MISSING','BLOCKED') for x in rows) else 0)
    # Inventory checks do not require R. These are structural, not syntax or runtime tests.
    ns = (copy / 'NAMESPACE').read_text(encoding='utf-8')
    exports = re.findall(r'^export\(([^)]+)\)', ns, re.M)
    table_classes = set(re.findall(r'^S3method\(EO_table,\s*([^)]*)\)', ns, re.M)) - {'default'}
    with (copy / 'inst/validation/method-capabilities-02I.csv').open(encoding='utf-8', newline='') as fh:
        capabilities = list(csv.DictReader(fh))
    cap_classes = [x['class'] for x in capabilities]
    rd = list((copy / 'man').glob('*.Rd'))
    aliases = set().union(*(set(re.findall(r'^\\alias\{([^}]+)\}', x.read_text(encoding='utf-8'), re.M)) for x in rd))
    missing_examples = [x.name for x in rd if not x.name.endswith('-package.Rd') and not re.search(r'^\\examples\{', x.read_text(encoding='utf-8'), re.M)]
    errors = []
    if len(exports) != len(set(exports)): errors.append('duplicate export')
    if set(exports) - aliases: errors.append('missing help aliases: ' + str(sorted(set(exports) - aliases)))
    if missing_examples: errors.append('missing help examples: ' + str(missing_examples))
    if set(cap_classes) != table_classes or len(cap_classes) != len(set(cap_classes)):
        errors.append('capability registry does not match S3 table classes')
    with (copy / 'inst/validation/contribution-capabilities-04G.csv').open(encoding='utf-8', newline='') as fh:
        metric_caps = list(csv.DictReader(fh))
    metric_classes = [x['class'] for x in metric_caps]
    if set(metric_classes) != table_classes or len(metric_classes) != len(set(metric_classes)):
        errors.append('metric capability registry does not match S3 table classes')
    for row in metric_caps:
        if (row['table_views'] == 'none') != (row['report'] == 'not_implemented'):
            errors.append('inconsistent metric report support: ' + row['class'])
    if len([x for x in capabilities if x.get('complementary_views', 'none') != 'none']) != 12:
        errors.append('complementary graphics registry must identify 12 classes')
    if len([x for x in capabilities if x.get('diagnostic_views', 'none') != 'none']) != 7:
        errors.append('direct diagnostic graphics registry must identify 7 classes')
    if not all(x in ns for x in ('export(EO_plot_panel)', 'S3method(print,EO_plot_panel)', 'S3method(grid.draw,EO_plot_panel)')):
        errors.append('publication panel interface or S3 registration missing')
    if not all(f"export({x})" in ns for x in ("EO_publication_table", "EO_publication_catalog", "EO_export_collection", "EO_axis_alignment", "EO_bootstrap_interval", "EO_metric_stability", "EO_subspace_stability", "EO_sensitivity_batch", "EO_third_axis_stability", "EO_stability_plot")):
        errors.append("publication or alignment interface missing")
    vig = {x.name[:3] for x in (copy/'vignettes').glob('v*.Rmd')}
    if not {f'v{i:02d}' for i in range(65)} <= vig:
        errors.append('missing cumulative vignette through v64')
    if (copy/'inst/references/EcoOrd-References.bib').read_bytes() != (copy/'vignettes/references.bib').read_bytes():
        errors.append('bibliography copies differ')
    record('source-inventory', 'FAIL' if errors else 'PASS', '; '.join(errors) if errors else f'{len(exports)} exports; {len(cap_classes)} table classes; {len(rd)} Rd pages; metric registry, help examples and bibliography copies checked')
    if errors: return finish()
    editorial_ok, _ = gate('editorial-09D-source', [sys.executable, copy/'inst/validation/editorial_audit_09D.py', '--source', copy, '--output', out/'editorial-source-09D.json'])
    if not editorial_ok: return finish()
    documentation_ok, _ = gate('documentation-10C-source', [sys.executable, copy/'inst/validation/documentation_10C.py', '--source', copy])
    if not documentation_ok: return finish()
    portable, _ = gate('preflight-10A-source', [sys.executable, copy/'inst/validation/preflight_10A.py', '--source', copy, '--output', out/'preflight-10A.json'])
    if not portable: return finish()
    if not r or not rs:
        record('R-runtime','MISSING','R or Rscript not found; specify --r-bin'); return finish()
    # Use explicit dependency libraries when requested, otherwise discover defaults.
    # R's base library remains available; this is not a sandbox or lockfile.
    if a.dependency_lib:
        env['R_LIBS'] = os.pathsep.join([str(lib), *[str(p.resolve()) for p in a.dependency_lib]])
        env['R_LIBS_SITE'] = str(out/'no-site-library')
    else:
        code, text = run('library-discovery', [rs, '--vanilla', '-e', 'cat(paste(.libPaths(), collapse=.Platform$path.sep))'], runenv=os.environ.copy())
        if code != 0:
            record('library-discovery','FAIL','see log'); return finish()
        env['R_LIBS'] = os.pathsep.join([str(lib), text.strip()])
    env['R_PROFILE_USER'] = str(out / 'no-profile.R')
    env['R_ENVIRON_USER'] = str(out / 'no-environ')
    # Compare actual R home and version from both executables before any install.
    expr = 'cat(normalizePath(R.home(), winslash="/"), as.character(getRversion()), sep="\\n")'
    rc, r_info = run('runtime-R-identity', [r, '--vanilla', '--slave', '-e', expr])
    sc, rs_info = run('runtime-Rscript-identity', [rs, '--vanilla', '-e', expr])
    same = rc == sc == 0 and r_info.strip() == rs_info.strip() and len(r_info.strip().splitlines()) == 2
    record('runtime-pair-10A', 'PASS' if same else 'FAIL', 'Compare logs/runtime-R-identity.log and logs/runtime-Rscript-identity.log')
    if not same: return finish()
    ok, _ = gate('runtime', [rs, '--vanilla', '-e', 'print(sessionInfo()); print(.libPaths())'])
    if not ok: return finish()
    ok, _ = gate('static-R', [rs, '--vanilla', copy/'inst/validation/run_validation.R', '--profile', 'static', '--pkg', copy, '--workdir', out/'static-work', '--logdir', logs])
    if not ok or a.profile == 'static': return finish()
    dep = copy / 'inst/validation/check_dependencies.R'
    ok, _ = gate('dependencies', [rs, '--vanilla', dep, copy, a.profile])
    if not ok: return finish()
    ok, _ = gate('install', [r, 'CMD', 'INSTALL', '--library='+str(lib), copy])
    if not ok: return finish()
    ok, _ = gate('installed-smoke', [rs, '--vanilla', copy/'inst/validation/check_candidate.R', copy, 'smoke'])
    if a.profile == 'full':
        gate('testthat', [rs, '--vanilla', copy/'inst/validation/check_candidate.R', copy, 'full'])
        record('testthat-skip-review','MANUAL','Review per-file results and every skip, especially optional-engine tests; no skip constitutes a pass')
        built, _ = gate('build', [r, 'CMD', 'build', copy], cwd=build)
        tarballs = list(build.glob('EcoOrd_*.tar.gz'))
        if built and len(tarballs) == 1:
            tar = tarballs[0]
            record('tarball-sha256','PASS', hashlib.sha256(tar.read_bytes()).hexdigest())
            code, txt = run('check', [r, 'CMD', 'check', '--as-cran', tar], cwd=build)
            checklog = build/'EcoOrd.Rcheck/00check.log'
            content = checklog.read_text(encoding='utf-8', errors='replace') if checklog.exists() else txt
            status = re.findall(r'^Status:\s*(.+)$', content, re.M)
            last = status[-1].strip() if status else ''
            counts = {k: int(m.group(1)) if (m := re.search(r'(\d+)\s+'+k+r'S?\b', last)) else 0 for k in ('ERROR','WARNING','NOTE')}
            valid = last == 'OK' or bool(re.search(r'\d+\s+(ERROR|WARNING|NOTE)',last))
            record('check','PASS' if code == 0 and valid and not counts['ERROR'] and not counts['WARNING'] else 'FAIL', f'exit={code}; Status: {last or "unrecognized"}; review all NOTEs')
            record('notes-review','MANUAL','Review 00check.log and all NOTEs; no automatic release')
        else:
            record('check','BLOCKED','No uniquely built tarball')
    studies = [(a.calibration_pcoa,'pcoa','08A',20261215,.95),
               (a.calibration_constrained,'constrained','08B',20261216,.95),
               (a.calibration_permutation,'permutation','08C',20261216,.05),
               (a.calibration_dispersion,'dispersion','08D',20261217,.05),
               (a.calibration_geometry,'geometry','08E',20261218,.05)]
    controls = {'smoke': (5,39), 'calibration': (1000,999)}.get(a.scientific_all)
    for selected, name, phase, seed, nominal in studies:
        if selected:
            tag = f'calibration-{name}-{phase}'
            cmd = [rs, '--vanilla', copy/'inst/validation'/f'calibrate_{name}_{phase}.R', out/tag]
            if controls: cmd.extend([*controls, seed, nominal])
            if ok:
                gate(tag+'-execution', cmd)
            else:
                record(tag+'-execution','BLOCKED','Installed smoke failed')
            record(tag+'-review','MANUAL','Review all outcomes, missingness, reference agreement and warnings; execution is not certification')
    if a.scientific_all:
        gate('scientific-integrity-09A', [sys.executable, copy/'inst/validation/scientific_review_09A.py', out, out/'scientific-review', '--M', controls[0], '--B', controls[1]])
        record('scientific-calibration-review','MANUAL','Review endpoint triage, negative controls, warnings and reference discrepancies. No automatic GO.')
    if a.benchmark:
        if ok:
            cmd = [sys.executable, copy/'inst/validation/benchmark_09B.py', '--rscript', rs, '--output', out/'benchmark-09B', '--profile', a.benchmark]
            if a.benchmark_timeout is not None: cmd.extend(['--timeout',a.benchmark_timeout])
            gate('benchmark-09B-execution',cmd)
        else:
            record('benchmark-09B-execution','BLOCKED','Installed smoke failed')
        record('benchmark-09B-review','MANUAL','Inspect timings, failure counts, convergence, heap limitations and hardware; no performance certification')
    if a.reference_check:
        if ok:
            candidate = re.search(r'^Version:\s*(\S+)', (copy/'DESCRIPTION').read_text(encoding='utf-8'), re.M).group(1)
            gate('reference-09C-execution', [rs, '--vanilla', copy/'inst/validation/reference_worker_09C.R', out/'reference-09C', candidate])
            gate('reference-09C-audit', [sys.executable, copy/'inst/validation/reference_audit_09C.py', '--folder', out/'reference-09C', '--version', candidate, '--output', out/'reference-audit-09C.json'])
        else:
            record('reference-09C-execution','BLOCKED','Installed smoke failed')
        record('reference-09C-review','MANUAL','Review warnings and reference discrepancies; compare separately provisioned dependency versions; no automatic release')
    if a.editorial_check:
        if ok:
            candidate = re.search(r'^Version:\s*(\S+)', (copy/'DESCRIPTION').read_text(encoding='utf-8'), re.M).group(1)
            generated, _ = gate('editorial-09D-execution', [rs, '--vanilla', copy/'inst/validation/editorial_worker_09D.R', out/'editorial-09D', candidate, a.profile])
            if generated:
                gate('editorial-09D-artifact-audit', [sys.executable, copy/'inst/validation/editorial_audit_09D.py', '--folder', out/'editorial-09D', '--profile', a.profile, '--version', candidate, '--output', out/'editorial-artifacts-09D.json'])
            else:
                record('editorial-09D-artifact-audit','BLOCKED','Fixture generation failed')
        else:
            record('editorial-09D-execution','BLOCKED','Installed smoke failed')
        record('editorial-09D-review','MANUAL','Open all generated artifacts and review checklist; structural checks do not establish visual or scientific validity')
    if a.cookbook:
        examples = sorted((copy/'inst/cookbook/ex').glob('*.R'))
        for ex in examples:
            exdir = out/'cookbook'/ex.stem; exdir.mkdir(parents=True)
            gate('cookbook-'+ex.stem, [rs, '--vanilla', copy/'inst/validation/run_historical_example.R', ex], cwd=exdir)
        record('cookbook-review','MANUAL',f'{len(examples)} historical sources; compare estimands and logs, not old minimal output hashes')
    record('scientific-release','MANUAL','Calibration, visual review, cross-engine comparisons, minimum-version matrix and editorial review remain required')
    return finish()

if __name__ == '__main__':
    sys.exit(main())
