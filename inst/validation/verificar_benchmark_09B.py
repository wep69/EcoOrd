"""Synthetic tests of Python benchmark orchestration (no R execution)."""
import csv
import importlib.util
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

spec=importlib.util.spec_from_file_location('bench',Path(__file__).with_name('benchmark_09B.py'))
b=importlib.util.module_from_spec(spec); spec.loader.exec_module(b)

def fixture(c):
    row={k:'' for k in b.FIELDS}; row.update({k:str(c[k]) for k in ('method','n','p','work','seed')})
    row.update(status='ok',version='test',elapsed='2',cpu='1',ncell_base='10',vcell_base='20',ncell_max='30',vcell_max='40',heap_max_mib_sum='3',object_bytes='50',warning_count='0',accepted=str(c['work']),converged='TRUE')
    return row

class Tests(unittest.TestCase):
    def test_counts(self):
        self.assertEqual(len(b.plan('smoke')),20); self.assertEqual(len(b.plan('full')),141)
        self.assertEqual(len({c['id'] for c in b.plan('full')}),141)
    def test_pairing(self):
        for c in b.plan('full'):
            if c['scenario']=='work':
                base=next(x for x in b.plan('full') if x['method']==c['method'] and x['scenario']=='base' and x['rep']==c['rep'])
                self.assertEqual(c['seed'],base['seed']); self.assertGreater(c['work'],base['work'])
    def test_seed_across_methods(self):
        self.assertEqual(len({c['seed'] for c in b.plan('smoke') if c['rep']==1}),1)
    def test_valid(self):
        c=b.plan('smoke')[0]; self.assertEqual(b.validate(fixture(c),c,'test')['status'],'ok')
    def test_identity(self):
        c=b.plan('smoke')[0]; r=fixture(c); r['seed']='0'
        with self.assertRaises(ValueError): b.validate(r,c,'test')
    def test_version(self):
        c=b.plan('smoke')[0]
        with self.assertRaises(ValueError): b.validate(fixture(c),c,'wrong')
    def test_invalid_peak(self):
        c=b.plan('smoke')[0]; r=fixture(c); r['ncell_max']='1'
        with self.assertRaises(ValueError): b.validate(r,c,'test')
    def test_nonfinite(self):
        c=b.plan('smoke')[0]; r=fixture(c); r['elapsed']='nan'
        with self.assertRaises(ValueError): b.validate(r,c,'test')
    def test_counts_and_summary(self):
        c=b.plan('smoke')[0]; r={**c,**fixture(c),'process_seconds':4}
        q={**r,'status':'timeout'}; f={**r,'status':'failed'}
        s=b.summarize([r,q,f])[0]; self.assertEqual((s['attempted'],s['ok'],s['failed'],s['timeout']),(3,1,1,1)); self.assertEqual(s['elapsed_median'],2)
    def test_scaling_zero_and_failure(self):
        c=b.plan('full')[0]; r={**c,**fixture(c),'process_seconds':4}; s={**r,'scenario':'sites','elapsed':'8'}
        self.assertEqual(b.paired_scaling([r,s])[0]['elapsed_median_ratio'],4)
        r['elapsed']='0'; self.assertEqual(b.paired_scaling([r,s])[0]['elapsed_valid_pairs'],0)
        s['status']='failed'; self.assertEqual(b.paired_scaling([r,s])[0]['object_bytes_valid_pairs'],0)
    def test_timeout(self):
        with tempfile.TemporaryDirectory() as t:
            root=Path(t); (root/'raw').mkdir(); (root/'logs').mkdir(); c=b.plan('smoke')[0]
            with patch.object(b.subprocess,'run',side_effect=subprocess.TimeoutExpired('fake',1)):
                self.assertEqual(b.run_case(c,'fake',Path('fake'),root,'test',1,{})['status'],'timeout')
    def test_worker_result(self):
        with tempfile.TemporaryDirectory() as t:
            root=Path(t); (root/'raw').mkdir(); (root/'logs').mkdir(); c=b.plan('smoke')[0]
            def fake(cmd,**kwargs):
                with open(cmd[-2],'w',newline='') as f:
                    w=csv.DictWriter(f,fieldnames=b.FIELDS); w.writeheader(); w.writerow(fixture(c))
                return subprocess.CompletedProcess(cmd,0)
            with patch.object(b.subprocess,'run',side_effect=fake):
                self.assertEqual(b.run_case(c,'fake',Path('fake'),root,'test',1,{})['status'],'ok')
    def test_invalid_accepted(self):
        c=next(c for c in b.plan('smoke') if c['method']=='bootstrap'); r=fixture(c); r['accepted']='10'
        with self.assertRaises(ValueError): b.validate(r,c,'test')

if __name__=='__main__': unittest.main(verbosity=2)
