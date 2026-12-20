#!/usr/bin/env python3
"""Synthetic regression tests; do not validate R or authorize release."""
import csv,json,tempfile,unittest
from pathlib import Path
from release_audit_09E import (inventory,source_check,gates_check,review_check,evidence,tar_check,audit,digest,unique,rows)

class Tests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.root=Path(self.tmp.name)
        self.run=self.root/'run'; self.run.mkdir(); self.src=self.run/'source/EcoOrd'; self.src.mkdir(parents=True)
        (self.src/'DESCRIPTION').write_text('Version: 0.6.0.9059\n')
        self.expected=inventory(self.src,True)
        (self.run/'source-manifest.json').write_text(json.dumps([dict(path=k,**v) for k,v in self.expected.items()]))
        self.policy=[{'id':'A','criterion':'inspect'}]
        self.fields=['id','criterion','status','reviewer','date','rationale','evidence','evidence_sha256']
    def tearDown(self): self.tmp.cleanup()
    def write(self,p,fields,records):
        with p.open('w',newline='') as f:
            w=csv.DictWriter(f,fieldnames=fields); w.writeheader(); w.writerows(records)
    def gates(self,ss,profile='full'):
        rr=[dict(gate=k,status=v,detail=d) for k,v,d in ss]
        self.write(self.run/'gates.csv',['gate','status','detail'],rr)
        (self.run/'summary.json').write_text(json.dumps(dict(profile=profile,release_verdict='PENDING_REVIEW',gates=rr)))
    def review(self,**kw):
        r=dict(id='A',criterion='inspect',status='ACCEPT',reviewer='Synthetic',date='2026-12-15',rationale='synthetic',evidence='primary/logs/a.log',evidence_sha256='seal'); r.update(kw)
        p=self.root/'review.csv'; self.write(p,self.fields,[r]); return p
    def test_source_match(self): self.assertEqual(source_check(self.run,self.expected),1)
    def test_source_changed(self):
        (self.src/'DESCRIPTION').write_text('wrong'); self.assertRaises(ValueError,source_check,self.run,self.expected)
    def test_manifest_changed(self):
        (self.run/'source-manifest.json').write_text('[]'); self.assertRaises(ValueError,source_check,self.run,self.expected)
    def test_duplicate_gate(self):
        self.gates([('a','PASS',''),('a','PASS','')]); self.assertRaises(ValueError,gates_check,self.run,{'a'})
    def test_missing_gate(self):
        self.gates([('a','PASS','')]); self.assertRaises(FileNotFoundError,gates_check,self.run,{'b'})
    def test_failure_gate(self):
        self.gates([('a','PASS',''),('b','FAIL','')]); self.assertRaises(ValueError,gates_check,self.run,{'a'})
    def test_smoke_not_full(self):
        self.gates([('a','PASS','')],'smoke'); self.assertRaises(FileNotFoundError,gates_check,self.run,{'a'},True)
    def test_valid_gate(self):
        self.gates([('a','PASS','')]); self.assertEqual(gates_check(self.run,{'a'},True),1)
    def test_review_bound(self): self.assertEqual(review_check(self.review(),self.policy,'seal',{'primary/logs/a.log'}),{'pending':[],'rejected':[]})
    def test_review_stale(self): self.assertRaises(ValueError,review_check,self.review(),self.policy,'other',{'primary/logs/a.log'})
    def test_review_missing_evidence(self): self.assertRaises(ValueError,review_check,self.review(),self.policy,'seal',set())
    def test_review_rejected(self): self.assertEqual(review_check(self.review(status='REJECT'),self.policy,'seal',{'primary/logs/a.log'})['rejected'],['A'])
    def test_evidence_change(self):
        (self.run/'logs').mkdir(); p=self.run/'logs/a.log'; p.write_text('first'); a=evidence(self.run); p.write_text('second'); self.assertNotEqual(a,evidence(self.run))
    def test_tarball_tamper(self):
        b=self.run/'build'; (b/'EcoOrd.Rcheck').mkdir(parents=True); p=b/'EcoOrd_0.6.0.9059.tar.gz'; p.write_text('synthetic'); (b/'EcoOrd.Rcheck/00check.log').write_text('Status: 1 NOTE\n'); self.gates([('tarball-sha256','PASS',digest(p))]); self.assertEqual(tar_check(self.run,'0.6.0.9059'),'1 NOTE'); p.write_text('altered'); self.assertRaises(ValueError,tar_check,self.run,'0.6.0.9059')
    def test_empty_dossier_pending(self):
        pkg=self.root/'pkg'; (pkg/'inst/validation').mkdir(parents=True); (pkg/'DESCRIPTION').write_text('Version: 0.6.0.9059\n'); self.write(pkg/'inst/validation/release-review-09E.csv',['id','criterion'],self.policy); out=self.root/'out'; self.assertEqual(audit(pkg,None,None,out),'PENDING_EVIDENCE'); self.assertEqual(json.loads((out/'dossier.json').read_text())['authorization'],'NONE')

if __name__=='__main__': unittest.main(verbosity=2)
