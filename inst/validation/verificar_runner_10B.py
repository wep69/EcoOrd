"""Synthetic tests for orchestration, not R execution."""
import csv
import json
import shutil
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import windows_runner_10B as w
import release_audit_09E as rel

class Tests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup)
        self.root=Path(self.temp.name); self.pkg=self.root/'source with spaces'; self.pkg.mkdir()
        (self.pkg/'DESCRIPTION').write_text('Package: EcoOrd\nVersion: 0.6.0.9061\n')
        self.out=self.root/'output with spaces'
    def plan(self,profile='full',secondary=True):
        return w.plan(self.pkg,self.out,profile,self.root/'R bin',[],self.root/'other R' if secondary and profile=='full' else None,[])
    def make_run(self,name,modify=None):
        folder=self.out/name; folder.mkdir(parents=True,exist_ok=True)
        required={'static':w.STATIC,'smoke':w.SMOKE,'primary':rel.FULL,'secondary':rel.BASE}[name]
        rr=[{'gate':k,'status':'PASS','detail':'synthetic'} for k in sorted(required)]
        if modify: modify(rr)
        with (folder/'gates.csv').open('w',newline='') as f:
            writer=csv.DictWriter(f,fieldnames=['gate','status','detail']); writer.writeheader(); writer.writerows(rr)
        (folder/'summary.json').write_text(json.dumps({'profile':{'static':'static','smoke':'smoke','primary':'full','secondary':'smoke'}[name], 'release_verdict':'PENDING_REVIEW','gates':rr}))
        shutil.copytree(self.pkg,folder/'source/EcoOrd')
        (folder/'source-manifest.json').write_text(json.dumps([dict(v,path=k) for k,v in rel.inventory(self.pkg,True).items()]))
        (folder/'logs').mkdir();
        for k in required|{'runtime-R-identity','runtime-Rscript-identity'}: (folder/'logs'/f'{k}.log').write_text('synthetic')
        return folder
    def fake(self,cmd,log):
        name=log.stem; log.write_text('synthetic execution')
        if name=='dossier':
            (self.out/'dossier').mkdir(); (self.out/'dossier/dossier.json').write_text(json.dumps({'version':'0.6.0.9061','verdict':'PENDING_REVIEW','authorization':'NONE'})); return 2
        self.make_run(name); return 0
    def test_plan_full(self): self.assertEqual([s['stage'] for s in self.plan()],['static','smoke','primary','secondary','dossier'])
    def test_plan_smoke(self): self.assertEqual([s['stage'] for s in self.plan('smoke')],['static','smoke','dossier'])
    def test_plan_static(self): self.assertEqual([s['stage'] for s in self.plan('static')],['static','dossier'])
    def test_path_spaces(self): self.assertIn(str(self.root/'R bin'),self.plan()[0]['command'])
    def test_no_secondary(self): self.assertNotIn('secondary',[s['stage'] for s in self.plan(secondary=False)])
    def test_inspect_pass(self): self.assertEqual(w.inspect_run(self.make_run('static'),'static',0,self.pkg)['status'],'PASS')
    def test_missing_gate(self): self.assertEqual(w.inspect_run(self.make_run('static',lambda r:r.pop()),'static',0,self.pkg)['status'],'FAIL')
    def test_failed_gate(self): self.assertEqual(w.inspect_run(self.make_run('static',lambda r:r[0].update(status='FAIL')),'static',0,self.pkg)['status'],'FAIL')
    def test_blocked_gate(self): self.assertEqual(w.inspect_run(self.make_run('static',lambda r:r[0].update(status='MISSING')),'static',2,self.pkg)['status'],'BLOCKED')
    def test_duplicate_gate(self): self.assertEqual(w.inspect_run(self.make_run('static',lambda r:r.append(r[0])),'static',0,self.pkg)['status'],'FAIL')
    def test_source_change(self):
        f=self.make_run('static'); (self.pkg/'DESCRIPTION').write_text('modified'); self.assertEqual(w.inspect_run(f,'static',0,self.pkg)['status'],'FAIL')
    def test_no_log(self):
        f=self.make_run('static'); (f/'logs/runtime.log').unlink(); self.assertEqual(w.inspect_run(f,'static',0,self.pkg)['status'],'FAIL')
    def test_mismatch(self):
        f=self.make_run('static'); (f/'summary.json').write_text('{}'); self.assertEqual(w.inspect_run(f,'static',0,self.pkg)['status'],'FAIL')
    def test_full_pending(self):
        self.assertEqual(w.execute(self.pkg,self.out,self.plan(),self.fake),2)
        d=rel.load(self.out/'execution.json'); self.assertEqual(d['verdict'],'PENDING_REVIEW'); self.assertEqual(d['authorization'],'NONE')
    def test_stop_on_block(self):
        def runner(cmd,log):
            if log.stem=='static': self.make_run('static',lambda r:r[0].update(status='MISSING')); return 2
            return self.fake(cmd,log)
        self.assertEqual(w.execute(self.pkg,self.out,self.plan(),runner),2)
        d=rel.load(self.out/'execution.json'); self.assertEqual([s['status'] for s in d['stages']],['BLOCKED','SKIPPED','SKIPPED','SKIPPED','PENDING'])
    def test_stop_on_failure(self):
        def runner(cmd,log):
            if log.stem=='static': self.make_run('static',lambda r:r[0].update(status='FAIL')); return 1
            return self.fake(cmd,log)
        self.assertEqual(w.execute(self.pkg,self.out,self.plan(),runner),1)
    def test_interrupted(self):
        def stop(*args): raise KeyboardInterrupt
        self.assertEqual(w.execute(self.pkg,self.out,self.plan(),stop),130)
        self.assertEqual(rel.load(self.out/'execution.json')['stages'][0]['status'],'INTERRUPTED')
    def test_existing_output(self):
        self.out.mkdir(); self.assertRaises(FileExistsError,w.execute,self.pkg,self.out,self.plan(),self.fake)
    def test_bad_dossier(self):
        def runner(cmd,log):
            result=self.fake(cmd,log)
            if log.stem=='dossier': return 0
            return result
        self.assertEqual(w.execute(self.pkg,self.out,self.plan('static'),runner),1)
if __name__=='__main__': unittest.main(verbosity=2)
