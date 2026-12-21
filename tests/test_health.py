from pathlib import Path
import sys
import unittest
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'cluster-training/scripts'))
import health


class Checks(unittest.TestCase):
    def setUp(self):
        self.checks=health.Watch()
        self.r={'job':'123','status':'running','step':1,'train':[]}

    def test_replay(self):
        r=health.Replay()
        self.assertEqual(r.tick,10)
        self.assertFalse(r.watch.events)
        r.advance(5)
        self.assertEqual(set(r.watch.active),{('SIM-1','Loss spike'),('SIM-2','Low GPU use'),('SIM-3','Progress stalled')})
        r.advance(7)
        self.assertEqual(len(r.watch.events),3)
        self.assertFalse(r.watch.active)
        self.assertEqual([e['resolution'] for e in r.watch.events],['Recovered']*3)

    def test_opt_in_and_exit(self):
        self.r['status']='failed'
        self.checks.observe([self.r],1)
        self.assertFalse(self.checks.events)
        self.checks.toggle('123',False,0)
        self.checks.observe([self.r],2)
        self.checks.observe([self.r],3)
        self.assertEqual(len(self.checks.events),1)
        self.checks.toggle('123',False,4)
        self.assertFalse(self.checks.active)

    def test_distinct_samples(self):
        self.checks.toggle('123',True,0)
        self.r.update(sampled=1,gpu=[0,5])
        for t in (1,200,400):
            self.checks.observe([self.r],t)
        self.assertFalse(self.checks.active)
        for t in (401,601):
            self.r.update(sampled=t,gpu=[])
            self.checks.observe([self.r],t)
        self.assertEqual(list(self.checks.active),[('123','GPU readings unavailable')])

    def test_sparse_reward(self):
        self.checks.toggle('123',False,0)
        for t in range(10):
            self.r.update(step=t,reward=[[t,t*25]])
            self.checks.observe([self.r],t*1350)
            self.checks.observe([self.r],t*1350+1250)
        self.assertFalse(self.checks.events)
        self.checks.connection(False,15000)
        self.checks.observe([self.r],15010)
        self.assertFalse(self.checks.active)

    def test_no_metrics(self):
        self.checks.toggle('123',False,0)
        self.r.pop('step')
        self.checks.observe([self.r],5000)
        self.assertFalse(self.checks.events)

    def test_alert_once(self):
        self.checks.desktop=True
        self.checks.toggle('123',False,0)
        with patch.object(health.threading,'Thread') as thread:
            self.checks.observe([],10)
            self.checks.observe([],20)
            self.checks.observe([],30)
            thread.return_value.start.assert_called_once()

    def test_slurm_to_alerts_offline(self):
        import berzelius
        accounting='123|synthetic|RUNNING|1800|gres/gpu=4|node000|/proj/test/users/demo/experiments/logs/%x-%j.out|berzelius-2026-001'
        logs='JOB123\n'+'\n'.join(f'[Step {i}/500] ex={i*8} | ce={v} | t={i*60}s'
                                  for i,v in enumerate([2.0]*10+[4.0,4.2],1))
        gpu='\n'.join(f'{i}, 18, 100000, 143771' for i in range(4))
        self.checks.toggle('123',True,0)
        with patch.object(berzelius,'remote',side_effect=[accounting,logs,gpu]*6),patch('training_console.answer') as llm:
            for t in (0,180,360,540,720,900):
                r=berzelius.collect()[0]
                with patch('berzelius.time.time',return_value=t):
                    r.update(berzelius.sample('123'))
                self.checks.observe([r],t)
            llm.assert_not_called()
        self.assertIn(('123','Loss spike'),self.checks.active)
        self.assertIn(('123','Low GPU use'),self.checks.active)
        self.assertNotIn(('123','Progress stalled'),self.checks.active)
