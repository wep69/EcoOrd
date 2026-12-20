#!/usr/bin/env python3
"""Synthetic fixture regression tests; no EcoOrd/R execution or empirical calibration."""
import csv
import tempfile
import unittest
from pathlib import Path
from scientific_review_09A import SPECS, audit_phase, review, triage, target


def write(path, rows):
    with path.open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)


def fixture(root, phase):
    name,keys,cells,eps=SPECS[phase]; folder=root/f'calibration-{name}-{phase}'; folder.mkdir()
    raw=[]; summaries=[]; joint=[]; coverage=phase in ('08A','08B')
    for cell in sorted(cells):
        d=dict(zip(keys,cell))
        for i in (1,2,3):
            value=('TRUE','FALSE','NA')[i-1]; r=dict(d,outer=i,warnings='')
            if coverage:
                r.update(B=39,covered=value,lower=0 if i==1 else 2,upper=2 if i==1 else 3,truth=1,status='ok' if i!=3 else 'failed',reference_check='TRUE')
                if i==2:r.update(lower=2,upper=3)
            else:
                r.update(B_requested=39,reference_ok='TRUE',pcoa_ok='TRUE')
                for ep in eps:
                    r[ep]=value
                    if phase=='08C': flag,p='reference_ok','p_value'
                    elif phase=='08D': flag,p=('location_ok','permanova_p') if ep=='location_reject' else ('dispersion_ok','permdisp_p')
                    else: flag,p=ep.replace('_reject','_ok'),ep.replace('_reject','_p')
                    r.update({flag:'TRUE',p:.025 if i==1 else .1 if i==2 else 'NA'})
            raw.append(r)
        for ep in eps:
            s=dict(d,attempts=3,unresolved=1)
            if coverage:s.update(evaluable=2,covered=1,nominal=.95,coverage_attempt_lower=1/3,coverage_attempt_upper=2/3,coverage_conditional=.5)
            else:
                s.update(valid=2,rejections=1,alpha=.05,all_attempt_lower=1/3,all_attempt_upper=2/3)
                s[{'08C':'rate_conditional','08D':'conditional_rate','08E':'rate'}[phase]]=.5
                if phase in ('08D','08E'):s['endpoint']=ep if phase=='08D' else ep.replace('_reject','')
            summaries.append(s)
        if phase=='08D':joint.append(dict(d,attempts=3,complete=2,unresolved=1,neither=1,permanova_only=0,permdisp_only=0,both=1))
    write(folder/'attempts.csv',raw); write(folder/('marginal.csv' if phase=='08D' else 'summary.csv'),summaries)
    if joint:write(folder/'joint.csv',joint)
    return folder,raw,summaries,joint


class TestReview(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.root=Path(self.tmp.name)
    def tearDown(self):self.tmp.cleanup()
    def audit(self,phase):return audit_phase(self.root,phase,3,39,.95 if phase in ('08A','08B') else .05)
    def test_all_schemas(self):
        for phase in SPECS:fixture(self.root,phase)
        self.assertEqual(sum(len(self.audit(p)) for p in SPECS),384)
        self.assertEqual(review(self.root,self.root/'review',3,39),0)
    def test_duplicate(self):
        folder,raw,_,_=fixture(self.root,'08A');write(folder/'attempts.csv',raw+[raw[0]])
        with self.assertRaises(ValueError):self.audit('08A')
    def test_missing(self):
        folder,raw,_,_=fixture(self.root,'08B');write(folder/'attempts.csv',raw[:-1])
        with self.assertRaises(ValueError):self.audit('08B')
    def test_rejection(self):
        folder,raw,_,_=fixture(self.root,'08C');raw[0]['p_value']=.9;write(folder/'attempts.csv',raw)
        with self.assertRaises(ValueError):self.audit('08C')
    def test_summary(self):
        folder,_,s,_=fixture(self.root,'08E');s[0]['rejections']=2;write(folder/'summary.csv',s)
        with self.assertRaises(ValueError):self.audit('08E')
    def test_joint(self):
        folder,_,_,j=fixture(self.root,'08D');j[0]['both']=0;write(folder/'joint.csv',j)
        with self.assertRaises(ValueError):self.audit('08D')
    def test_reference(self):
        folder,raw,_,_=fixture(self.root,'08E');raw[0]['permdisp_ok']='FALSE';write(folder/'attempts.csv',raw)
        with self.assertRaises(ValueError):self.audit('08E')
    def test_review_missing(self):self.assertEqual(review(self.root,self.root/'review',3,39),2)
    def test_screen(self):
        self.assertEqual(triage('coverage',950,1000,0,.95)[0],'WITHIN_SCREEN')
        self.assertEqual(triage('type_I',150,1000,0,.05)[0],'OUTSIDE_SCREEN')
        self.assertEqual(triage('type_I',50,1000,11,.05)[0],'REVIEW_UNRESOLVED')
        self.assertEqual(triage('coverage',3,3,0,.95)[0],'INSUFFICIENT_M')
        self.assertEqual(triage('power',999,1000,0,.05)[0],'DESCRIPTIVE')
    def test_target(self):
        self.assertEqual(target('08D',{'ratio':'2','shift':'0'},'location_reject'),'distribution_sensitivity')
        self.assertEqual(target('08C',{'scheme':'row_negative_control','effect':'0'},'rejected'),'negative_control')

if __name__=='__main__': unittest.main(verbosity=2)
