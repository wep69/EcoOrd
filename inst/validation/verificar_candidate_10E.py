"""Synthetic launcher contract tests; do not execute R."""
import argparse
import json
import tempfile
import unittest
from pathlib import Path
import candidate_10E as c
import distribution_10D as d

class Tests(unittest.TestCase):
    def setUp(self):
        t=tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.base=Path(t.name)
        self.source=self.base/'source'; self.source.mkdir()
        (self.source/'DESCRIPTION').write_text('Package: EcoOrd\nVersion: '+c.VERSION+'\n')
        z,m=d.build(self.source,self.base/'kit','10E')
        self.a=argparse.Namespace(command='run',source=self.source,archive=z,manifest=m,output=self.base/'result',profile='full',r_bin=None,dependency_lib=[],secondary_r_bin=None,secondary_lib=[],benchmark_timeout=None,dry_run=False)
    def fake(self,cmd,verdict='PENDING_REVIEW',code=2,mutate=False,bad_stages=False):
        out=Path(cmd[cmd.index('--output')+1]); out.mkdir(parents=True)
        stages=[dict(stage=x,status='PASS') for x in ['static','smoke','primary','secondary']]+[dict(stage='dossier',status='PENDING')]
        if bad_stages: stages.pop(3)
        c.save(out/'execution.json',dict(version=c.VERSION,verdict=verdict,authorization='NONE',source_unchanged=True,stages=stages))
        (out/'dossier').mkdir(); c.save(out/'dossier/dossier.json',dict(version=c.VERSION,verdict=verdict,authorization='NONE',evidence_sha256='abc'))
        if mutate: (self.source/'unexpected').touch()
        return code
    def eligible(self):
        self.assertEqual(c.execute(self.a,self.fake),2)
        self.a.command='review'; self.a.run=self.a.output; self.a.output=self.base/'reviewed'; self.a.review=self.base/'review.csv'; self.a.review.touch()
    def review_fake(self,cmd,seal='abc',verdict='REVIEW_RECORDED_NOT_RELEASED',code=0):
        out=Path(cmd[cmd.index('--output')+1]); out.mkdir(parents=True)
        c.save(out/'dossier.json',dict(version=c.VERSION,verdict=verdict,authorization='NONE',evidence_sha256=seal)); return code
    def test_dry_run(self):
        self.a.dry_run=True; self.assertEqual(c.execute(self.a,lambda cmd: 0 if cmd[-1]=='--dry-run' else 1),0);self.assertFalse(self.a.output.exists())
    def test_full_pending(self):
        self.assertEqual(c.execute(self.a,self.fake),2);self.assertEqual(c.read(self.a.output/'candidate.json')['verdict'],'PENDING_REVIEW')
    def test_blocked(self):
        self.assertEqual(c.execute(self.a,lambda cmd:self.fake(cmd,'PENDING_EVIDENCE')),2);self.assertEqual(c.read(self.a.output/'candidate.json')['authorization'],'NONE')
    def test_no_go(self): self.assertEqual(c.execute(self.a,lambda cmd:self.fake(cmd,'NO_GO',1)),1)
    def test_malformed_result(self): self.assertEqual(c.execute(self.a,lambda cmd:0),1)
    def test_wrong_exit(self): self.assertEqual(c.execute(self.a,lambda cmd:self.fake(cmd,code=0)),1)
    def test_source_changed(self): self.assertEqual(c.execute(self.a,lambda cmd:self.fake(cmd,mutate=True)),1)
    def test_stage_missing(self): self.assertEqual(c.execute(self.a,lambda cmd:self.fake(cmd,bad_stages=True)),1)
    def test_tamper_before(self):
        (self.source/'unexpected').touch();self.assertRaises(ValueError,c.execute,self.a,self.fake);self.assertFalse(self.a.output.exists())
    def test_output_inside(self):
        self.a.output=self.source/'out';self.assertRaises(ValueError,c.execute,self.a,self.fake)
    def test_review(self):
        self.eligible();self.assertEqual(c.execute(self.a,self.review_fake),0);self.assertEqual(c.read(self.a.output/'candidate.json')['authorization'],'NONE')
    def test_changed_seal(self): self.eligible();self.assertEqual(c.execute(self.a,lambda cmd:self.review_fake(cmd,'different')),1)
    def test_review_wrong_prior(self):
        self.eligible();p=self.a.run/'candidate.json';data=c.read(p);data['verdict']='PENDING_EVIDENCE';c.save(p,data);self.assertRaises(ValueError,c.execute,self.a,self.review_fake)
    def test_review_no_go(self): self.eligible();self.assertEqual(c.execute(self.a,lambda cmd:self.review_fake(cmd,verdict='NO_GO',code=1)),1)
    def test_no_automatic_authorization(self): self.assertRaises(ValueError,c.check_dossier,dict(version=c.VERSION,verdict='REVIEW_RECORDED_NOT_RELEASED',authorization='YES'),0,True)
    def test_interrupt(self):
        def interrupt(cmd): raise KeyboardInterrupt
        self.assertEqual(c.execute(self.a,interrupt),130);self.assertEqual(c.read(self.a.output/'candidate.json')['verdict'],'INTERRUPTED')

if __name__=='__main__': unittest.main(verbosity=2)
