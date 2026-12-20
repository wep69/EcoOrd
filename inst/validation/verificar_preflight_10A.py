"""Synthetic regression checks for source preflight; no R is executed."""
import unittest
import tempfile
from pathlib import Path
from preflight_10A import dcf, dependencies, windows_issues, audit

class Tests(unittest.TestCase):
    def test_dcf(self): self.assertEqual(dcf('A: one\n    two\nB: three')['A'],'one\ntwo')
    def test_duplicate_field(self): self.assertRaises(ValueError,dcf,'A: 1\nA: 2')
    def test_orphan(self): self.assertRaises(ValueError,dcf,'  orphan')
    def test_dependencies(self): self.assertEqual(dependencies({'Depends':'R (>= 4.1.0)', 'Imports':'ape (>= 5.8-1), stats'})[1]['version'],'5.8-1')
    def test_duplicate_dependency(self): self.assertRaises(ValueError,dependencies,{'Imports':'ape','Suggests':'ape'})
    def test_invalid_dependency(self): self.assertRaises(ValueError,dependencies,{'Imports':'ape (banana)'})
    def test_empty_dependency(self): self.assertRaises(ValueError,dependencies,{'Imports':'ape,'})
    def test_windows_valid(self): self.assertFalse(windows_issues(['R','R/model.R','inst/ação.txt']))
    def test_case_collision(self): self.assertTrue(windows_issues(['R/Model.R','R/model.R']))
    def test_reserved_names(self): self.assertEqual(len(windows_issues(['x/CON.txt','x/COM¹.txt','x/a?.txt','x/a.','x/b '])),5)
    def test_long_component(self): self.assertTrue(windows_issues(['x/'+'a'*256]))
    def test_real_source(self):
        p=Path(__file__).resolve().parents[2]; self.assertEqual(audit(p)['status'],'PASS')
    def test_undeclared_import(self):
        with tempfile.TemporaryDirectory() as t:
            p=Path(t); (p/'DESCRIPTION').write_text('Package: EcoOrd\nVersion: 0.6.0.9060\nTitle: T\nDescription: D\nLicense: GPL\nAuthors@R: x\nEncoding: UTF-8\nDepends: R (>= 4.1.0)\n'); (p/'NAMESPACE').write_text('importFrom(other,fn)\n'); self.assertEqual(audit(p)['status'],'FAIL')
if __name__=='__main__': unittest.main(verbosity=2)
