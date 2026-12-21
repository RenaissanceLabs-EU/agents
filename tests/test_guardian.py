from pathlib import Path
import json
import os
import subprocess
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest.mock import patch

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'cluster-training/scripts'))
import guardian
import berzelius


class BackgroundTests(unittest.TestCase):
    def setUp(self):
        folder=tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        env=patch.dict(os.environ,RL_MEMORY_DIR=folder.name)
        env.start()
        self.addCleanup(env.stop)
        self.args=SimpleNamespace(replay=False,project='fake',account=None,investigator=None)
        self.store=guardian.Store(self.args)
        self.run=dict(job='123',status='running',step=100,train=[],name='private-name')
        with self.store.edit() as s:
            s.watch.toggle('123',False,0)
            s.online([self.run],100)

    def test_persistence(self):
        with self.store.edit() as s:
            s.offline('session',110)
        second=guardian.Store(self.args)
        state,_=second.view()
        self.assertIn('123',state['jobs'])
        self.assertEqual(len(state['events']),1)
        with second.edit() as s:
            s.offline('network',130)
            s.online([self.run],6000)
        state,_=self.store.view()
        self.assertEqual(len(state['events']),1)
        self.assertEqual(state['events'][0]['end'],6000)
        self.assertFalse(state['link'])
        self.assertEqual(self.store.db.stat().st_mode & 0o777,0o600)
        with second.lease():
            self.assertIsNone(self.store.lease())

    def test_outages(self):
        for msg,kind in [('Permission denied','session'),('Control socket connect: No such file','session'),
                         ('No route to host','network'),('slurm_load_jobs error','scheduler'),
                         ('Host key verification failed','host'),('unexpected','unknown')]:
            e=subprocess.CalledProcessError(255,['ssh'],stderr=msg)
            self.assertEqual(guardian.classify(e),kind)
        with patch.object(berzelius,'collect',side_effect=subprocess.TimeoutExpired('ssh',5)),patch.object(berzelius,'sample') as sample:
            for t in range(160,700,45):
                guardian.poll(self.store,t)
            sample.assert_not_called()
        h,_=self.store.view()
        self.assertEqual(h['link']['reason'],'network')
        self.assertEqual(len(h['events']),1)
        self.assertEqual(h['next'],655+300)
        with patch.object(berzelius,'collect',return_value=[self.run]):
            guardian.poll(self.store,10000)
        h,_=self.store.view()
        self.assertEqual(h['events'][0]['resolution'],'Recovered')
        self.assertFalse(h['link'])

    def test_no_forwarding(self):
        s=guardian.Session(True)
        s.model='ollama:fixture'
        s.replay.runs[0]['name']='private-name'
        s.advance(5)
        for e in s.watch.events:
            self.assertEqual(e['analysis']['status'],'queued')
            with patch.object(guardian.agent,'answer',return_value='1') as fn:
                guardian.analyze(s.model,e['analysis']['metrics'])
                self.assertNotIn('private-name',fn.call_args.args[1])
                self.assertNotIn('SIM-',fn.call_args.args[1])
        with patch.object(guardian.agent,'answer',return_value='unsupported diagnosis'):
            with self.assertRaises(ValueError):
                guardian.analyze(s.model,e['analysis']['metrics'])

    def test_replay_isolation(self):
        self.args.replay=True
        s=guardian.Store(self.args)
        self.assertNotEqual(s.db,self.store.db)
        with patch.object(berzelius,'remote') as remote:
            for action in ('network','reconnect','session','reconnect','faults','finish'):
                s.action({'action':action},[],False)
            remote.assert_not_called()
        h,_=s.view()
        self.assertEqual(h['tick'],22)
        self.assertFalse(h['background'])
        self.assertEqual(len(h['events']),5)

    def test_aggregate(self):
        data=berzelius.pressure("""2026-01-03T11:00:00
node1 mix gpu:h200:8(S:0-1) gpu:h200:5(IDX:0-4)
node1 mix gpu:h200:8(S:0-1) gpu:h200:5(IDX:0-4)
node2 drain gpu:8 gpu:0
QUEUE
PENDING|2026-01-03T10:00:00|Unknown
PENDING|2026-01-03T10:30:00|2026-01-05T11:00:00
RUNNING|2026-01-02T10:00:00|2026-01-02T10:25:00
RUNNING|Unknown|Unknown""")
        self.assertEqual((data['total'],data['busy'],data['blocked'],data['free']),(16,5,8,3))
        self.assertEqual(data['pending']['average'],2700)
        self.assertEqual(data['running'],dict(count=2,samples=1,average=1500,median=1500))
        self.assertNotIn('total',berzelius.pressure('2026-01-03T11:00:00\nnode alloc gpu:8 unknown\nQUEUE\n'))

    def test_recent_starts_and_queue_reasons(self):
        data=berzelius.pressure("""2026-01-03T11:00:00
node-a mix- gpu:H200-141GB:8(S:0-1) gpu:H200-141GB:7(IDX:0-6)
QUEUE
PENDING|2026-01-03T10:00:00|Unknown|Dependency
PENDING|2026-01-03T10:30:00|Unknown|JobArrayTaskLimit
STARTS
2026-01-02T10:00:00|2026-01-02T10:04:00
2026-01-03T09:00:00|2026-01-03T09:02:00
2026-01-03T09:00:00|2026-01-03T10:00:00
2026-01-03T10:00:00|Unknown""")
        self.assertEqual(data['blocked'],1)
        self.assertEqual(data['starts'],dict(count=2,average=1860,median=1860,p90=3600,buckets=[1,0,0,1,0,0]))
        self.assertEqual(data['reasons'],dict(Dependency=1,JobArrayTaskLimit=1))
