#!/usr/bin/env python3
"""Build/verify a deterministic source ZIP, not an R CMD build artifact.
Python >=3.9, standard library only; no extraction, installation or publication.
"""
import argparse
import hashlib
import json
import re
import stat
import sys
import unicodedata
import zipfile
from pathlib import Path

SCHEMA = 'EcoOrd-source-distribution-v1'
STAMP = (2026, 12, 15, 0, 0, 0)
HEX = re.compile(r'[0-9a-f]{64}')
VERSION = re.compile(r'\d+(?:\.\d+){2,}')
RESERVED = re.compile(r'(?:CON|PRN|AUX|NUL|COM[1-9¹²³]|LPT[1-9¹²³])', re.I)

def sha(data): return hashlib.sha256(data).hexdigest()

def unique_paths(paths):
    seen = {}; files = set(); dirs = set()
    for path in paths:
        if not isinstance(path, str): raise ValueError('Non-string path')
        parts = path.split('/')
        if any(not x or x in ('.','..') or x.endswith(('.', ' ')) or
               RESERVED.fullmatch(x.split('.')[0].rstrip()) or
               any(c in '<>:"\\|?*' or ord(c)<32 for c in x) or
               len(x.encode('utf-16-le'))//2>255 for x in parts):
            raise ValueError('Unsafe or nonportable path: '+path)
        for i in range(1,len(parts)+1):
            p='/'.join(parts[:i]); key=unicodedata.normalize('NFC',p).casefold()
            if key in seen and seen[key]!=p: raise ValueError('Path collision: '+p)
            seen[key]=p
            if i<len(parts):
                if p in files: raise ValueError('File-directory collision: '+p)
                dirs.add(p)
            else:
                if p in dirs or p in files: raise ValueError('Duplicate or conflicting file: '+p)
                files.add(p)

def source_files(root):
    if root.is_symlink() or not root.is_dir(): raise ValueError('Invalid source root')
    paths=[]
    for p in root.rglob('*'):
        if p.is_symlink() or not (p.is_file() or p.is_dir()): raise ValueError('Nonregular source entry: '+str(p))
        if p.is_file(): paths.append(p.relative_to(root).as_posix())
    paths.sort(); unique_paths(paths)
    return paths

def identity(data):
    s=data.decode('utf-8')
    p=re.findall(r'^Package:\s*(\S+)\s*$',s,re.M)
    v=re.findall(r'^Version:\s*(\S+)\s*$',s,re.M)
    if p!=['EcoOrd'] or len(v)!=1 or not VERSION.fullmatch(v[0]): raise ValueError('Invalid DESCRIPTION identity')
    return v[0]

def record(path, data): return {'path':path,'bytes':len(data),'sha256':sha(data)}

def build(root, output, stage="10D"):
    if stage not in ("10D", "10E"): raise ValueError("Unsupported distribution stage")
    root=root.resolve(); output=output.resolve()
    if output==root or root in output.parents or output.exists(): raise ValueError('Use a new output directory outside source')
    paths=source_files(root)
    if 'DESCRIPTION' not in paths: raise ValueError('Missing DESCRIPTION')
    version=identity((root/'DESCRIPTION').read_bytes())
    name=f'EcoOrd_{version}_{stage}.zip'
    output.mkdir(parents=True,exist_ok=False); archive=output/name
    records=[]
    with zipfile.ZipFile(archive,'x',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
        for path in paths:
            data=(root/path).read_bytes(); records.append(record(path,data))
            info=zipfile.ZipInfo('EcoOrd/'+path,STAMP); info.create_system=3
            info.external_attr=(stat.S_IFREG|0o644)<<16
            z.writestr(info,data,compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
    m={'schema':SCHEMA,'package':'EcoOrd','version':version,'archive':record(name,archive.read_bytes()),'files':records}
    target=output/'manifest.json'; target.write_bytes((json.dumps(m,ensure_ascii=False,indent=2)+'\n').encode('utf-8'))
    verify(archive,target,root)
    return archive,target

def validate_record(r):
    if not isinstance(r,dict) or set(r)!={'path','bytes','sha256'} or not isinstance(r['path'],str) or type(r['bytes']) is not int or r['bytes']<0 or not isinstance(r['sha256'],str) or not HEX.fullmatch(r['sha256']):
        raise ValueError('Invalid manifest record')

def verify(archive, manifest, source=None):
    def no_duplicates(pairs):
        d={}
        for k,v in pairs:
            if k in d: raise ValueError('Duplicate JSON key: '+k)
            d[k]=v
        return d
    m=json.loads(manifest.read_text(encoding='utf-8'),object_pairs_hook=no_duplicates)
    if not isinstance(m,dict) or set(m)!={'schema','package','version','archive','files'} or m['schema']!=SCHEMA or m['package']!='EcoOrd' or not isinstance(m['version'],str) or not VERSION.fullmatch(m['version']) or not isinstance(m['files'],list): raise ValueError('Invalid manifest schema')
    validate_record(m['archive'])
    if m['archive']['path'] not in {f"EcoOrd_{m['version']}_{stage}.zip" for stage in ("10D", "10E")} or archive.name!=m['archive']['path']: raise ValueError('Archive name mismatch')
    for r in m['files']: validate_record(r)
    paths=[r['path'] for r in m['files']]; unique_paths(paths)
    if paths!=sorted(paths) or 'DESCRIPTION' not in paths: raise ValueError('Manifest order or identity mismatch')
    if record(archive.name,archive.read_bytes())!=m['archive']: raise ValueError('Archive SHA-256 or size mismatch')
    with zipfile.ZipFile(archive) as z:
        infos=z.infolist()
        if [i.filename for i in infos]!=['EcoOrd/'+p for p in paths]: raise ValueError('Archive inventory/order mismatch')
        for i,r in zip(infos,m['files']):
            if i.orig_filename!=i.filename or i.is_dir() or stat.S_IFMT(i.external_attr>>16)!=stat.S_IFREG or i.flag_bits&1 or i.file_size!=r['bytes']: raise ValueError('Unexpected ZIP member: '+i.filename)
            data=z.read(i)
            if record(r['path'],data)!=r: raise ValueError('Member SHA-256 or size mismatch: '+i.filename)
            if r['path']=='DESCRIPTION' and identity(data)!=m['version']: raise ValueError('Version mismatch')
    if source is not None:
        if source_files(source)!=paths: raise ValueError('Extracted source inventory mismatch')
        for r in m['files']:
            if record(r['path'],(source/r['path']).read_bytes())!=r: raise ValueError('Extracted file mismatch: '+r['path'])
    return {'status':'PASS','version':m['version'],'files':len(paths),'archive_sha256':m['archive']['sha256'],'manifest_sha256':sha(manifest.read_bytes()),'source_checked':source is not None,'authorization':'NONE'}

def main():
    p=argparse.ArgumentParser(description=__doc__); sub=p.add_subparsers(dest='command',required=True)
    b=sub.add_parser('build'); b.add_argument('--source',type=Path,required=True); b.add_argument('--output',type=Path,required=True); b.add_argument('--stage',choices=['10D','10E'],default='10D')
    v=sub.add_parser('verify'); v.add_argument('--archive',type=Path,required=True); v.add_argument('--manifest',type=Path,required=True); v.add_argument('--source',type=Path)
    a=p.parse_args()
    try:
        if a.command=='build': archive,manifest=build(a.source,a.output,a.stage); result=verify(archive,manifest,a.source)
        else: result=verify(a.archive,a.manifest,a.source)
        print(json.dumps(result,ensure_ascii=False,indent=2)); return 0
    except (OSError,ValueError,KeyError,TypeError,RuntimeError,NotImplementedError,zipfile.BadZipFile) as exc:
        print('FAIL:',exc,file=sys.stderr); return 1
if __name__=='__main__': sys.exit(main())
