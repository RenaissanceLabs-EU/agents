import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'cluster-training/scripts'))
from cockpit import Monitor


class Studio(unittest.TestCase):
    def test_file(self):
        with tempfile.TemporaryDirectory() as root:
            log=Path(root)/'steps.jsonl'
            m=Monitor(SimpleNamespace(metrics=log,demo=False))
            log.write_text('{"run":"pilot","step":10,"loss":2.5,"gpu":[91,92]}\n{"run":"pilot",')
            m.poll(None)
            self.assertEqual(list(m.runs['pilot']['loss']),[[10,2.5]])
            with log.open('a') as f:
                f.write('"step":20,"loss":2.3}\n{"loss":NaN}\n{"gpu":[125]}\n')
            m.poll(None)
            m.poll(None)
            self.assertEqual(len(m.runs['pilot']['loss']),2)
            self.assertEqual(m.invalid,2)
            log.write_text('{"run":"retry","val_loss":2.2}\n')
            m.poll(None)
            self.assertEqual(list(m.runs),['retry'])

    def test_demo(self):
        m=Monitor(SimpleNamespace(metrics=None,demo=True))
        before=m.runs['atlas-7b']['latest']['step']
        m.poll(None)
        self.assertGreater(m.runs['atlas-7b']['latest']['step'],before)
        self.assertEqual(m.runs['context-8k']['latest']['status'],'failed')

from unittest.mock import patch
import os
import subprocess
import json
import berzelius
from cockpit import Chats


class Cluster(unittest.TestCase):
    def test_numeric(self):
        run={}
        berzelius.parse_log(run,'[GRPO Step   2] p= 56/132 | r=0.507 | kl=0.00000 | rel_dW=0.00003')
        self.assertEqual(run['reward_value'],.507)
        self.assertNotIn('loss',run)
        other={}
        berzelius.parse_log(other,'[Step 310/350] ex=2480 | ce=1.0351 | kl=3.68969\n[Val step=315] exact_val_nll=1.3836\n[Val FINAL step=315] exact_val_nll=1.3840')
        self.assertEqual(other['val'],[(315,1.3836)])
        self.assertEqual(other['final_nll'],1.384)
        self.assertEqual(other['train'],[(310,1.0351)])

    def test_queue(self):
        c=berzelius.allocation('alice\n2026-01-02T03:04:00\nCurrent core time allocation:  2000 h/month\n alice Example 5\n Total: 13\nQUEUE\n10|alice|PENDING|2026-01-02T02:00:00|Unknown|2:00:00|Resources|test')
        self.assertEqual(c['jobs'][0]['wait'],3840)
        self.assertEqual(c['mine'],5)
        self.assertEqual(c['limit']-c['used'],1987)

    def test_sample(self):
        with patch.object(berzelius,'remote',return_value='0, 15, 103767, 143771\n') as ssh:
            with self.assertRaises(ValueError):
                berzelius.sample('1;date')
            ssh.assert_not_called()
            self.assertEqual(berzelius.sample('100')['gpu'],[15])
            self.assertIn('--jobid=100 ',ssh.call_args.args[0])

    def test_restart(self):
        with tempfile.TemporaryDirectory() as d,patch.dict(os.environ,RL_MEMORY_DIR=d):
            c=Chats('a')
            for provider in ['codex','google']:
                key=c.begin(dict(thread='one',turn='turn',provider=provider,run='test',snapshot={'metric':'not stored'}),'test?')
                c.finish(key,dict(text=provider))
            script="from cockpit import Chats; import json;print(json.dumps(Chats('a').load()))"
            out=subprocess.check_output([sys.executable,'-c',script],cwd=sys.path[0],text=True)
            self.assertNotIn('not stored',out)
            self.assertEqual(len(json.loads(out)),2)
            self.assertFalse(Chats('b').load())
            self.assertEqual(c.path.stat().st_mode & 0o777,0o600)
