#!/usr/bin/env python3
"""Read-only source portability and DESCRIPTION audit (not R syntax or CRAN approval)."""
import argparse
import json
from pathlib import Path
import re
import sys

FIELDS = ('Depends', 'Imports', 'LinkingTo', 'Suggests', 'Enhances')
ENTRY = re.compile(r'([A-Za-z][A-Za-z0-9.]*)\s*(?:\(\s*(>=|<=|==|>|<)\s*([0-9]+(?:[.-][0-9]+)*)\s*\))?')
RESERVED = re.compile(r'^(?:CON|PRN|AUX|NUL|COM[1-9¹²³]|LPT[1-9¹²³])$', re.I)

def dcf(text):
    fields = {}; key = None
    for line in text.splitlines():
        if not line.strip(): continue
        if line[0].isspace():
            if key is None: raise ValueError('Orphan continuation')
            fields[key] += '\n' + line.strip(); continue
        key, sep, val = line.partition(':')
        if not sep or not re.fullmatch(r'[A-Za-z][A-Za-z0-9_/.@-]*', key) or key in fields:
            raise ValueError('Invalid or duplicate DESCRIPTION field: '+key)
        fields[key] = val.strip()
    return fields

def dependencies(fields):
    result = []; seen = set()
    for role in FIELDS:
        for raw in fields.get(role, '').split(','):
            if not raw.strip():
                if role in fields: raise ValueError('Empty dependency entry: '+role)
                continue
            m = ENTRY.fullmatch(raw.strip())
            if not m: raise ValueError('Invalid dependency: '+raw)
            name, op, version = m.groups()
            if name in seen: raise ValueError('Duplicate dependency: '+name)
            seen.add(name); result.append(dict(package=name, field=role, operator=op, version=version))
    return result

def windows_issues(paths):
    problems = []; seen = {}
    for path in paths:
        key = path.casefold()
        if key in seen and seen[key] != path: problems.append('Case collision: '+seen[key]+' / '+path)
        seen[key] = path
        for part in path.split('/'):
            if (part.endswith(('.', ' ')) or RESERVED.fullmatch(part.split('.')[0].rstrip()) or
                any(c in '<>:"\\|?*' or ord(c)<32 for c in part)):
                problems.append('Windows-incompatible path: '+path); break
            if len(part.encode('utf-16-le'))//2 > 255:
                problems.append('Windows component too long: '+path); break
    return problems

def audit(root):
    f = dcf((root/'DESCRIPTION').read_text(encoding='utf-8')); deps = dependencies(f)
    issues = []
    for k in ('Package','Version','Title','Description','License','Authors@R','Encoding'):
        if not f.get(k): issues.append('Missing '+k)
    if f.get('Package') != 'EcoOrd': issues.append('Unexpected package')
    if not re.fullmatch(r'\d+(?:\.\d+){2,}', f.get('Version','')): issues.append('Invalid version')
    if not any(x['package']=='R' and x['field']=='Depends' and x['operator']=='>=' for x in deps): issues.append('Missing R minimum')
    paths = []
    for p in root.rglob('*'):
        if any(q in {'.git','__pycache__','.Rproj.user'} or q.endswith('.Rcheck') for q in p.relative_to(root).parts): continue
        if p.is_symlink(): issues.append('Symlink: '+p.relative_to(root).as_posix())
        paths.append(p.relative_to(root).as_posix())
    issues.extend(windows_issues(paths))
    declared = {x['package'] for x in deps}
    # NAMESPACE directives are authoritative lexical declarations; R code needs native check.
    imports = set(re.findall(r'^\s*import(?:From|ClassesFrom|MethodsFrom)?\(\s*["\']?([A-Za-z][A-Za-z0-9.]*)', (root/'NAMESPACE').read_text(encoding='utf-8'), re.M))
    if imports - declared - {'base'}: issues.append('Undeclared NAMESPACE imports: '+', '.join(sorted(imports-declared-{'base'})))
    return {'status':'FAIL' if issues else 'PASS','version':f.get('Version'),'issues':issues,
            'dependencies':deps,'namespace_imports':sorted(imports),'paths_checked':len(paths),
            'longest_relative_path_utf16':max((len(p.encode('utf-16-le'))//2 for p in paths),default=0),
            'limitations':'Lexical metadata and portability only; not a native R or transitive compatibility check.'}

def main():
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('--source',type=Path,required=True); p.add_argument('--output',type=Path,required=True); a=p.parse_args()
    try: result=audit(a.source)
    except (ValueError,OSError) as e: result={'status':'FAIL','issues':[str(e)]}
    a.output.write_text(json.dumps(result,indent=2,ensure_ascii=False),encoding='utf-8')
    print(result['status'],result.get('issues')); return int(result['status']!='PASS')
if __name__=='__main__': sys.exit(main())
