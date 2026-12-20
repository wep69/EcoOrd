"""Regression tests for source distribution, independent of R."""
import json
import tempfile
import unittest
import warnings
import zipfile
from pathlib import Path
import distribution_10D as d

class Tests(unittest.TestCase):
    def setUp(self):
        t=tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.base=Path(t.name)
        self.src=self.base/'EcoOrd'; self.src.mkdir(); (self.src/'DESCRIPTION').write_text('Package: EcoOrd\nVersion: 0.6.0.9063\n'); (self.src/'R').mkdir(); (self.src/'R/a.R').write_text('x <- 1\n'); self.z,self.m=d.build(self.src,self.base/'out')
    def manifest(self, change):
        m=json.loads(self.m.read_text()); change(m); self.m.write_text(json.dumps(m))
    def verify(self, source=None): return d.verify(self.z,self.m,source)
    def rehash(self): self.manifest(lambda m:m.update(archive=d.record(self.z.name,self.z.read_bytes())))
    def test_valid(self): self.assertEqual(self.verify(self.src)['files'],2)
    def test_determinism(self):
        z,m=d.build(self.src,self.base/'other'); self.assertEqual(z.read_bytes(),self.z.read_bytes());self.assertEqual(m.read_bytes(),self.m.read_bytes())
    def test_archive_tampered(self):
        with self.z.open('ab') as f:f.write(b'changed')
        self.assertRaises(ValueError,self.verify)
    def test_member_hash(self):
        self.manifest(lambda m:m['files'][0].update(sha256='0'*64));self.assertRaises(ValueError,self.verify)
    def test_missing_source(self):
        (self.src/'R/a.R').unlink();self.assertRaises(ValueError,self.verify,self.src)
    def test_extra_source(self):
        (self.src/'extra').touch();self.assertRaises(ValueError,self.verify,self.src)
    def test_altered_source(self):
        (self.src/'R/a.R').write_text('x <- 2\n');self.assertRaises(ValueError,self.verify,self.src)
    def test_duplicate_archive(self):
        with warnings.catch_warnings():
            warnings.simplefilter('ignore')
            with zipfile.ZipFile(self.z,'a') as z:z.writestr('EcoOrd/R/a.R','bad')
        self.rehash();self.assertRaises(ValueError,self.verify)
    def test_extra_archive(self):
        with zipfile.ZipFile(self.z,'a') as z:z.writestr('EcoOrd/extra','bad')
        self.rehash();self.assertRaises(ValueError,self.verify)
    def test_paths(self):
        for paths in [['../x'],['/x'],['R\\x'],['R/CON.txt'],['R/x.'],['a','A/b'],['a/b','A/c'],['a','a/b'],['a','a'],['é/a','e\u0301/b']]:
            with self.subTest(paths=paths):self.assertRaises(ValueError,d.unique_paths,paths)
    def test_manifest_duplicate(self):
        self.manifest(lambda m:m['files'].append(m['files'][0])); self.assertRaises(ValueError,self.verify)
    def test_manifest_bad_type(self):
        self.manifest(lambda m:m['files'][0].update(bytes=True));self.assertRaises(ValueError,self.verify)
    def test_manifest_identity(self):
        self.manifest(lambda m:m.update(version='9.9.9'));self.assertRaises(ValueError,self.verify)
    def test_symlink_source(self):
        try: (self.src/'link').symlink_to(self.src/'DESCRIPTION')
        except OSError: self.skipTest('symlink not supported')
        self.assertRaises(ValueError,self.verify,self.src)
    def test_output_inside(self): self.assertRaises(ValueError,d.build,self.src,self.src/'output')
    def test_manifest_duplicate_key(self):
        self.m.write_text('{"schema":"x","schema":"y"}');self.assertRaises(ValueError,self.verify)
if __name__=='__main__': unittest.main(verbosity=2)
