#!/usr/bin/env python3
"""Synthetic regression tests of the Python audit, not R export results."""
import base64,csv,hashlib,struct,tempfile,unittest
from pathlib import Path
from editorial_audit_09D import check_output,check_source,fixture_equal,png_size,collection_check,EXPECTED,KEYS

PNG=b'\x89PNG\r\n\x1a\n'+struct.pack('>I',13)+b'IHDR'+struct.pack('>II',1200,900)
# Deliberately only a PNG header: this tests the header gate, not PNG decoding.
VERSION='0.6.0.9058'

def fixture(root):
    (root/'session.txt').write_text(f'EcoOrd {VERSION}\nProfile smoke\n')
    for lang in ('en','pt'):
        d=root/lang; c=d/'tables'; c.mkdir(parents=True)
        mark=',' if lang=='pt' else '.'; sep=';' if lang=='pt' else ','
        data=[[x[0]]+['NA' if v is None else str(v).replace('.',mark) for v in x[1:]] for x in EXPECTED]
        data[0][2]='0'+mark+'200'
        with (c/'table-001.csv').open('w',encoding='utf-8',newline='') as f:
            w=csv.writer(f,delimiter=sep); w.writerow(KEYS); w.writerows(data)
        from html import escape
        table='<html lang="'+lang+'"><table><caption>'+('Tabela 1.' if lang=='pt' else 'Table 1.')+'</caption><tr>'+''.join('<th>'+k+'</th>' for k in KEYS)+'</tr>'+''.join('<tr>'+''.join('<td>'+escape(v)+'</td>' for v in row)+'</tr>' for row in data)+'</table></html>'
        (c/'table-001.html').write_text(table,encoding='utf-8')
        for name in ('table-001.tex','table-002.tex','table-002.csv','table-002.html','table-metadata.txt','session-info.txt'): (c/name).write_text('synthetic')
        with (c/'manifest.csv').open('w',newline='') as f:
            w=csv.writer(f); w.writerow(['file','table_number','format','rows','columns','bytes','md5'])
            for p in sorted(c.iterdir()):
                if p.name=='manifest.csv': continue
                is_table=p.name.startswith('table-00'); b=p.read_bytes(); ext=p.suffix[1:]
                w.writerow([p.name,int(p.name[6:9]) if is_table else '',('latex' if ext=='tex' else ext) if is_table else 'metadata',3 if is_table else '',5 if is_table else '',len(b),hashlib.md5(b).hexdigest()])
        image='<img alt="synthetic" src="data:image/png;base64,'+base64.b64encode(PNG).decode()+'">'
        report=image*2+'<h2>Computational failures</h2><p>None.</p>'+('Exibição limitada a 2 de 3 linhas' if lang=='pt' else 'Display limited to 2 of 3 rows')
        (d/'report.html').write_text(report,encoding='utf-8')
        for nm in ('ordination','math'):
            (d/f'{nm}-png.png').write_bytes(PNG); (d/f'{nm}-pdf.pdf').write_bytes(b'%PDF-synthetic')
            for ext in ('png','pdf'): (d/f'{nm}-{ext}.alt.txt').write_text('synthetic')
        (d/'objects.rds').write_bytes(b'synthetic')

class Test(unittest.TestCase):
    def setUp(self): self.tmp=tempfile.TemporaryDirectory(); self.root=Path(self.tmp.name); fixture(self.root)
    def tearDown(self): self.tmp.cleanup()
    def result(self): return check_output(self.root,'smoke',VERSION)
    def fail_named(self,needle): self.assertTrue(any(needle in x for x in self.result()['issues']))
    def test_positive(self): self.assertEqual(self.result()['status'],'PASS')
    def test_source(self): self.assertEqual(check_source(Path(__file__).resolve().parents[2])['status'],'PASS')
    def test_wrong_version(self): (self.root/'session.txt').write_text('wrong'); self.fail_named('session')
    def test_modified_hash(self): (self.root/'en/tables/table-001.tex').write_text('changed'); self.fail_named('en manifest')
    def test_unlisted_payload(self): (self.root/'en/tables/extra.txt').touch(); self.fail_named('en manifest')
    def test_missing_file(self): (self.root/'en/tables/table-002.csv').unlink(); self.fail_named('en manifest')
    def test_rounded_zero(self): p=self.root/'en/tables/table-001.csv'; p.write_text(p.read_text().replace('1e-09','0')); self.fail_named('en CSV fixture')
    def test_wrong_decimal(self): p=self.root/'pt/tables/table-001.html'; p.write_text(p.read_text().replace('0,200','0.200')); self.fail_named('pt HTML fixture')
    def test_alt_missing(self): (self.root/'pt/math-pdf.alt.txt').write_text(''); self.fail_named('pt math alt')
    def test_wrong_png(self): (self.root/'en/ordination-png.png').write_bytes(b'bad'); self.fail_named('en ordination PNG')
    def test_external_image(self): p=self.root/'en/report.html'; p.write_text(p.read_text()+'<img src="https://example.invalid/img" alt="x">'); self.fail_named('en report')
    def test_failed_report(self): p=self.root/'pt/report.html'; p.write_text(p.read_text().replace('None.','Failure')); self.fail_named('pt report')
    def test_optional_formats_not_claimed(self): self.assertEqual(self.result()['optional_formats'],'not exercised'); self.assertEqual(check_output(self.root,'full',VERSION)['status'],'FAIL')

if __name__=='__main__': unittest.main(verbosity=2)
