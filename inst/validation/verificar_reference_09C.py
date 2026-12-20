#!/usr/bin/env python3
"""Synthetic fixtures test the audit, not R or EcoOrd numerical results."""
import csv,json
from pathlib import Path
import tempfile
import unittest
from reference_audit_09C import CASES, EXPECTED, EXPECTED_CASES, REQUIRED, audit, compare_runs
VERSION='0.6.0.9057'

def write(path, fields, rows):
    with path.open('w',newline='',encoding='utf-8') as f:
        w=csv.writer(f); w.writerow(fields); w.writerows(rows)

def make(run, vegan='2.7-8'):
    folder=run/'reference-09C'; folder.mkdir(parents=True)
    (run/'source-manifest.json').write_text(json.dumps([{'path':'synthetic','sha256':'0'*64,'bytes':1}]))
    for j,c in enumerate(CASES,1):
        rows=[]
        for i in range(1,13):
            x=[0 if j==2 and (i+2*k)%4==0 else (i*i+3*i*k+7*k*k+j*i+2*j*k)%17+1 for k in range(1,6)]
            rows.append([f'S{i}',*x,'A' if i%2 else 'B',(i+1)//2,(i*7%13)/13])
        write(folder/(c+'-fixture.csv'),['site',*[f'T{k}' for k in range(1,6)],'g','block','z'],rows)
        permutations=[]
        for mask in range(1,64):
            v=list(range(1,13))
            for b in range(6):
                if mask&(1<<b): v[2*b],v[2*b+1]=v[2*b+1],v[2*b]
            permutations.append(v)
        write(folder/(c+'-permutations.csv'),range(12),sorted(permutations,key=lambda r:','.join(map(str,r))))
    write(folder/'cases.csv',['case','method','status','warnings','error'],[(*k,'completed','','') for k in sorted(EXPECTED_CASES)])
    def val(e):
        if e=='nperm': return 63
        if e.endswith('_rank'): return 2
        if e in ('p_value','global_p'): return .25
        if e.endswith('_max_error'): return 0
        return .5
    write(folder/'endpoints.csv',['case','method','endpoint','value','reference'],[(*k,val(k[-1]),val(k[-1])) for k in sorted(EXPECTED)])
    write(folder/'versions.csv',['package','version','path'],[(p,VERSION if p=='EcoOrd' else vegan if p=='vegan' else '4.5.0','synthetic') for p in sorted(REQUIRED)])
    (folder/'session.txt').write_text('synthetic')
    return folder

class Test(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.root=Path(self.tmp.name); self.a=make(self.root/'a')
    def tearDown(self): self.tmp.cleanup()
    def status(self): return audit(self.a,VERSION)[0]['status']
    def edit(self,name,fn):
        p=self.a/name; p.write_text(fn(p.read_text()))
    def test_valid(self): self.assertEqual(self.status(),'PASS')
    def test_missing(self):
        self.edit('endpoints.csv',lambda t:'\n'.join(t.splitlines()[:-1])+'\n'); self.assertEqual(self.status(),'FAIL')
    def test_duplicate(self):
        self.edit('endpoints.csv',lambda t:t+t.splitlines()[-1]+'\n'); self.assertEqual(self.status(),'FAIL')
    def test_numeric_disagreement(self):
        self.edit('endpoints.csv',lambda t:t.replace(',0.5,0.5',',0.7,0.5',1)); self.assertEqual(self.status(),'FAIL')
    def test_nan(self):
        self.edit('endpoints.csv',lambda t:t.replace(',0.5,0.5',',nan,nan',1)); self.assertEqual(self.status(),'FAIL')
    def test_p_grid(self):
        self.edit('endpoints.csv',lambda t:t.replace(',0.25,0.25',',0.249,0.249',1)); self.assertEqual(self.status(),'FAIL')
    def test_perm(self):
        self.edit('positive-permutations.csv',lambda t:'\n'.join(t.splitlines()[:-1])+'\n'); self.assertEqual(self.status(),'FAIL')
    def test_case_error(self):
        self.edit('cases.csv',lambda t:t.replace('completed','error',1)); self.assertEqual(self.status(),'FAIL')
    def test_fixture(self):
        self.edit('sparse-fixture.csv',lambda t:t.replace('S1,','S99,',1)); self.assertEqual(self.status(),'FAIL')
    def test_version(self): self.assertEqual(audit(self.a,'0.0.0')[0]['status'],'FAIL')
    def test_cross(self):
        make(self.root/'b','2.8-0'); self.assertEqual(compare_runs([self.root/'a',self.root/'b'],VERSION)['status'],'PASS')
    def test_no_version_change(self):
        make(self.root/'b'); self.assertEqual(compare_runs([self.root/'a',self.root/'b'],VERSION)['status'],'PENDING_DISTINCT_VERSIONS')
    def test_cross_source(self):
        make(self.root/'b','2.8-0'); (self.root/'b'/'source-manifest.json').write_text('different'); self.assertEqual(compare_runs([self.root/'a',self.root/'b'],VERSION)['status'],'FAIL')
    def test_cross_manifest_serialization(self):
        make(self.root/'b','2.8-0'); p=self.root/'b'/'source-manifest.json'; p.write_bytes(json.dumps(json.loads(p.read_text()),indent=2).replace("\n","\r\n").encode()); self.assertEqual(compare_runs([self.root/'a',self.root/'b'],VERSION)['status'],'PASS')
    def test_cross_numeric(self):
        make(self.root/'b','2.8-0'); self.edit('endpoints.csv',lambda t:t.replace(',0.5,0.5',',0.6,0.6',1)); self.assertEqual(self.status(),'PASS'); self.assertEqual(compare_runs([self.root/'a',self.root/'b'],VERSION)['status'],'FAIL')
if __name__=='__main__': unittest.main(verbosity=2)
