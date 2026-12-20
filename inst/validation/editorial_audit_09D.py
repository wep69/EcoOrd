#!/usr/bin/env python3
"""Source and generated-artifact checks. No visual or inferential certification."""
import argparse, base64, csv, hashlib, json, math, re, struct, sys, zipfile
from html.parser import HTMLParser
from pathlib import Path
import xml.etree.ElementTree as ET

class Page(HTMLParser):
    def __init__(self, text):
        super().__init__(convert_charrefs=True)
        self.images=[]; self.resources=[]; self.tables=[]; self.table=None; self.row=None; self.cell=None
        self.feed(text)
    def handle_starttag(self, tag, attrs):
        a=dict(attrs)
        if tag=='img': self.images.append(a)
        if tag in ('img','script','iframe','link','object','embed'):
            self.resources.extend(a[k] for k in ('src','href','data') if k in a)
        if tag=='table': self.table=[]; self.tables.append(self.table)
        if tag=='tr' and self.table is not None: self.row=[]; self.table.append(self.row)
        if tag in ('td','th') and self.row is not None: self.cell=[]; self.row.append(self.cell)
    def handle_data(self, data):
        if self.cell is not None: self.cell.append(data)
    def handle_endtag(self, tag):
        if tag in ('td','th'): self.cell=None
        if tag=='tr': self.row=None
        if tag=='table': self.table=None


def rows(path):
    with path.open(encoding='utf-8-sig',newline='') as f: return list(csv.DictReader(f))

def sha(path): return hashlib.sha256(path.read_bytes()).hexdigest()

def check_source(root):
    issues=[]; details={}; vig=root/'vignettes'
    names={p.name[:3] for p in vig.glob('v*.Rmd')}
    keys=set(re.findall(r'(?mi)^\s*@\w+\s*\{\s*([^,\s]+)',(vig/'references.bib').read_text(encoding='utf-8')))
    cited=set()
    for p in sorted(vig.glob('v*.Rmd')):
        s=p.read_text(encoding='utf-8')
        code='\n'.join(re.findall(r'^```\{r[^\n]*\}\s*\n(.*?)^```',s,re.M|re.S))
        if re.search(r'(?<!:)\bEO_\w+\(',code) and not re.search(r'library\([\"\']?EcoOrd',code): issues.append(f'{p.name}: unqualified EO call without library(EcoOrd)')
        for b in re.findall(r'\[[^\]\n]*@[A-Za-z][^\]\n]*\]',s): cited.update(re.findall(r'@([A-Za-z][\w:.+-]*)',b))
    if cited-keys: issues.append('Unresolved bracketed citation keys: '+str(sorted(cited-keys)))
    details.update(vignettes=len(names),bib_keys=len(keys),cited_keys=len(cited))
    info=root/'inst/infographics'; catalog=rows(info/'catalogo-infograficos.csv')
    exports=set(re.findall(r'^export\(([^)]+)\)',(root/'NAMESPACE').read_text(),re.M))
    if len({r['numero'] for r in catalog})!=len(catalog): issues.append('Duplicate infographic number')
    for r in catalog:
        p=info/r['arquivo_svg']
        if not p.is_file(): issues.append('Missing SVG '+str(p.name)); continue
        try:
            if ET.parse(p).getroot().tag.split('}')[-1]!='svg': issues.append('Invalid SVG root '+p.name)
        except ET.ParseError: issues.append('Invalid SVG XML '+p.name)
        if set(re.findall(r'v\d{2}',r['vinhetas_vinculadas']))-names: issues.append('Missing vignette '+p.name)
        if set(re.findall(r'\bEO_\w+',r['funcoes_relacionadas']))-exports: issues.append('Unknown export '+p.name)
        if r['tipo']=='quantitativo' and not r['fonte_do_numero'].strip(): issues.append('Missing provenance '+p.name)
    details.update(infographics=len(catalog),historical_quantitative=sum(r['tipo']=='quantitativo' for r in catalog))
    cook=root/'inst/cookbook'; evidence=json.loads((cook/'evidence.json').read_text()); meta=json.loads((cook/'cookbook-meta.json').read_text())
    for k,v in evidence['examples'].items():
        f=cook/'ex'/f'{k}.R'
        if not f.is_file() or sha(f)!=v['code_sha256']: issues.append('Historical example code hash mismatch '+k)
    for k,v in meta.items():
        f=cook/'output'/f'{k}-minimal.out.txt'
        if not f.is_file() or sha(f)!=v['minimal']['output_sha256']: issues.append('Historical minimal output hash mismatch '+k)
    details.update(historical_example_sources=len(evidence['examples']),historical_minimal_outputs=len(meta),historical_version=evidence['version'])
    for p in (cook/'cookbook.html',cook/'cookbook.md',info/'indice.html'):
        if 'HISTORICAL / HISTÓRICO' not in p.read_text(encoding='utf-8'): issues.append('Missing historical banner '+p.name)
    return {'status':'FAIL' if issues else 'PASS','issues':issues,'counts':details,'scope':'Heuristic citation/load checks, SVG XML/catalog and historical hashes only; not rendering or reference verification.'}


def png_size(b):
    if len(b)<24 or b[:8]!=b'\x89PNG\r\n\x1a\n' or b[12:16]!=b'IHDR': raise ValueError('Not PNG/IHDR')
    return struct.unpack('>II',b[16:24])

EXPECTED=[['001',1e-9,.2,.1,.4],['Ação & B',.045,-.01,-.1,.05],['003',None,.125,0,.25]]
KEYS=['id','p_raw','r2','lower','upper']

def fixture_equal(data,mark):
    if len(data)!=3: return False
    for row,exp in zip(data,EXPECTED):
        if len(row)!=5 or row[0]!=exp[0]: return False
        for s,n in zip(row[1:],exp[1:]):
            if n is None:
                if s!='NA': return False
            else:
                try: v=float(s.replace(mark,'.'))
                except ValueError: return False
                if not math.isfinite(v) or not math.isclose(v,n,rel_tol=1e-12,abs_tol=1e-15): return False
    return True

def collection_check(folder,profile):
    rec=rows(folder/'manifest.csv'); fmts={'html':'html','latex':'tex','csv':'csv'}
    if profile=='full': fmts.update(docx='docx',xlsx='xlsx')
    expected={f'table-{i:03}.{ext}' for i in (1,2) for ext in fmts.values()}|{'table-metadata.txt','session-info.txt'}
    if len(rec)!=len(expected) or {r['file'] for r in rec}!=expected: raise ValueError('Manifest incomplete or duplicated')
    if {p.name for p in folder.iterdir()}!=expected|{'manifest.csv'}: raise ValueError('Unlisted payload')
    for r in rec:
        p=folder/r['file']; b=p.read_bytes()
        if not b or int(r['bytes'])!=len(b) or hashlib.md5(b).hexdigest()!=r['md5']: raise ValueError('Manifest mismatch '+p.name)
        if p.name.startswith('table-00'):
            num=int(p.name[6:9]); ext=p.suffix[1:]; fmt=next(k for k,v in fmts.items() if v==ext)
            if int(r['table_number'])!=num or r['format']!=fmt or min(int(r['rows']),int(r['columns']))<1: raise ValueError('Table metadata mismatch '+p.name)
            if num==1 and (int(r['rows']),int(r['columns']))!=(3,5): raise ValueError('Fixture dimensions')
        if p.suffix in ('.docx','.xlsx'):
            with zipfile.ZipFile(p) as z:
                member='word/document.xml' if p.suffix=='.docx' else 'xl/workbook.xml'
                if z.testzip() or member not in z.namelist(): raise ValueError('Invalid OOXML '+p.name)
                ET.fromstring(z.read(member))
    return len(rec)

def check_output(folder,profile,version):
    issues=[]; checks=[]
    def gate(name,fn):
        try:
            if not fn(): raise ValueError('criterion not met')
            checks.append(name)
        except (OSError,ValueError,KeyError,TypeError,StopIteration,IndexError,zipfile.BadZipFile,ET.ParseError) as e: issues.append(name+': '+str(e))
    gate('session',lambda: (folder/'session.txt').read_text().splitlines()[:2]==[f'EcoOrd {version}',f'Profile {profile}'])
    for lang in ('en','pt'):
        d=folder/lang; c=d/'tables'; mark=',' if lang=='pt' else '.'; sep=';' if lang=='pt' else ','
        gate(lang+' manifest',lambda: collection_check(c,profile)>0)
        def raw():
            with (c/'table-001.csv').open(encoding='utf-8-sig',newline='') as f: r=list(csv.reader(f,delimiter=sep))
            return r[0]==KEYS and fixture_equal(r[1:],mark)
        gate(lang+' CSV fixture',raw)
        def html():
            s=(c/'table-001.html').read_text(encoding='utf-8'); p=Page(s)
            data=[[''.join(cell) for cell in row] for row in p.tables[0][1:]]
            return fixture_equal(data,mark) and ('0'+mark+'200')==data[0][2] and f'<html lang="{lang}"' in s and ('Tabela 1.' if lang=='pt' else 'Table 1.') in s
        gate(lang+' HTML fixture and decimal mark',html)
        def report():
            s=(d/'report.html').read_text(encoding='utf-8'); p=Page(s)
            imgs=[im for im in p.images if im.get('src','').startswith('data:image/png;base64,')]
            return len(imgs)>=2 and len(imgs)==len(p.images) and all(im.get('alt','').strip() and all(png_size(base64.b64decode(im['src'].split(',',1)[1],validate=True))) for im in imgs) and all(v.startswith('data:') for v in p.resources) and ('Exibição limitada a 2 de 3 linhas' if lang=='pt' else 'Display limited to 2 of 3 rows') in s and bool(re.search(r'<h2>Computational failures</h2>\s*<p>None\.</p>',s))
        gate(lang+' report embedded images and truncation',report)
        for nm in ('ordination','math'):
            gate(lang+' '+nm+' PNG',lambda: png_size((d/f'{nm}-png.png').read_bytes())==(1200,900))
            gate(lang+' '+nm+' PDF signature',lambda: (d/f'{nm}-pdf.pdf').read_bytes().startswith(b'%PDF-'))
            gate(lang+' '+nm+' alt sidecars',lambda: all((d/f'{nm}-{ext}.alt.txt').read_text(encoding='utf-8').strip() for ext in ('png','pdf')))
        gate(lang+' R objects',lambda: (d/'objects.rds').stat().st_size>0)
    return {'status':'FAIL' if issues else 'PASS','issues':issues,'passed_checks':checks,'visual_review':'PENDING_MANUAL','profile':profile,'version':version,'optional_formats':'not exercised' if profile=='smoke' else 'OOXML structure only; visual and numeric review pending'}

def main():
    p=argparse.ArgumentParser(description=__doc__); g=p.add_mutually_exclusive_group(required=True); g.add_argument('--source',type=Path); g.add_argument('--folder',type=Path); p.add_argument('--profile',choices=['smoke','full'],default='smoke'); p.add_argument('--version'); p.add_argument('--output',type=Path,required=True); a=p.parse_args()
    if a.folder and not a.version: p.error('--folder requires --version')
    if a.output.exists(): p.error('Output must be new')
    r=check_source(a.source) if a.source else check_output(a.folder,a.profile,a.version)
    a.output.write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n',encoding='utf-8'); print(json.dumps(r,ensure_ascii=False)); return int(r['status']!='PASS')
if __name__=='__main__': sys.exit(main())
