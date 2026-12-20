"""Static catalog regression tests, not R tests."""
import csv
import re
import shutil
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from collections import Counter
from html.parser import HTMLParser
from urllib.parse import unquote
import documentation_10C as doc

class Links(HTMLParser):
    def __init__(self): super().__init__(); self.links=[]
    def handle_starttag(self,tag,attrs):
        if tag=='a': self.links.extend(v for k,v in attrs if k=='href' and not v.startswith('#'))

class Tests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup)
        self.root=Path(self.temp.name)/'source'; shutil.copytree(Path(__file__).resolve().parents[2],self.root,ignore=shutil.ignore_patterns('__pycache__'))
    def test_inventory(self):
        self.assertEqual(Counter(r['category'] for r in doc.catalog(self.root)),{'Vinhetas':65,'Funções exportadas':87,'Infográficos':28,'Fichas de consulta':9,'Exemplos':31,'Documentos centrais':14})
    def test_catalog_bytes(self):
        for n,s in doc.serialize(self.root,doc.catalog(self.root)).items(): self.assertEqual((self.root/'inst/documentation'/n).read_bytes(),s.encode('utf-8'))
    def test_links(self):
        d=self.root/'inst/documentation';p=Links();p.feed((d/'catalogo.html').read_text(encoding='utf-8'))
        self.assertEqual(len(p.links),234); self.assertTrue(all((d/unquote(x)).is_file() for x in p.links))
    def test_missing_vignette(self):
        next((self.root/'vignettes').glob('v64*')).unlink();self.assertRaises(ValueError,doc.catalog,self.root)
    def test_duplicate_alias(self):
        p=self.root/'man/duplicate.Rd';p.write_text('\\alias{EO_pcoa}\n');self.assertRaises(ValueError,doc.catalog,self.root)
    def test_missing_help(self):
        (self.root/'man/EO_pcoa.Rd').unlink();self.assertRaises(ValueError,doc.catalog,self.root)
    def test_missing_infographic(self):
        next((self.root/'inst/infographics/svg').glob('*.svg')).unlink();self.assertRaises(ValueError,doc.catalog,self.root)
    def test_stale_catalog(self):
        p=self.root/'inst/documentation/catalogo.csv';p.write_text('stale');
        with patch('sys.argv',['doc','--source',str(self.root)]): self.assertEqual(doc.main(),1)
    def test_version_changes_html(self):
        p=self.root/'DESCRIPTION';p.write_text(re.sub(r'^Version:.*$', 'Version: 0.6.0.9999', p.read_text(), flags=re.M))
        self.assertIn('0.6.0.9999',doc.serialize(self.root,doc.catalog(self.root))['catalogo.html'])
if __name__=='__main__':unittest.main(verbosity=2)
