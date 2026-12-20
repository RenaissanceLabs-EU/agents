import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

APP=Path(__file__).resolve().parents[1]/'docs/agents.pyz'


class Memory(unittest.TestCase):
    def setUp(self):
        folder=tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root=Path(folder.name)
        self.env=dict(os.environ,RL_MEMORY_DIR=str(self.root/'private'),RL_CACHE=str(self.root/'index'))

    def cli(self,*args,ok=True,script=APP):
        result=subprocess.run([sys.executable,script,*args],cwd=self.root,env=self.env,text=True,capture_output=True)
        self.assertEqual(result.returncode==0,ok,result.stderr)
        return result.stdout

    def journal(self,*args,**kwargs):
        return self.cli('memory','--project','demo',*args,**kwargs)

    def test_persistence(self):
        self.journal('add','a','run','H200 Swedish','--source','manifest','--config','{"batch":4}')
        self.journal('add','a','failure','CUDA OOM','--source','step-40')
        self.journal('add','a','decision','halve microbatch','--source','review')
        self.journal('add','b','run','retry','--parent','a','--source','manifest')
        self.journal('add','b','result','passed','--metrics','{"peak":40}','--source','step-100')
        self.assertEqual(json.loads(self.journal('compare','a','b'))['candidate_minus_baseline'],{})
        self.journal('add','a','result','peak at failure','--metrics','{"peak":78}','--source','allocator')
        self.assertEqual(json.loads(self.journal('compare','a','b'))['candidate_minus_baseline'],{'peak':-38})
        self.assertIn('halve microbatch',self.cli('plan','--account','example','--project','demo','--context','Swedish H200','--out','draft.sh','--','train.py'))
        self.assertNotIn('halve microbatch',(self.root/'draft.sh').read_text())
        self.cli('install','skills','cluster-training')
        out=self.cli('search','OOM','--project','demo',script='skills/cluster-training/scripts/rl.py')
        self.assertIn('memory://demo/a',out)
        self.assertIn('Retry b #5 result passed',out)
        self.assertNotIn('memory://demo',self.cli('search','OOM','--project','other'))
        self.assertNotIn('memory://demo',self.cli('search','OOM'))
        self.assertEqual((self.root/'private/demo.sqlite3').stat().st_mode&0o077,0)

    def test_import(self):
        row=dict(run='a',kind='run',note='first',source='recipe')
        path=self.root/'batch.json'
        path.write_text(json.dumps([row,dict(row,run='b',parent='missing')]))
        self.journal('import',path,ok=False)
        self.assertEqual(json.loads(self.journal('history')),[])
        path.write_text(json.dumps([row,row]))
        self.assertIn('1 new',self.journal('import',path))
        self.assertIn('0 new',self.journal('import',path))
        self.journal('add','a','run','conflict','--source','test',ok=False)
        self.journal('add','a','result','bad','--metrics','{"x":NaN}','--source','test',ok=False)
        self.journal('add','a','decision','password=example','--source','test',ok=False)
        self.cli('memory','--project','../escape','history',ok=False)
        self.assertEqual(len(json.loads(self.journal('history'))),1)

    def test_log(self):
        log=self.root/'log'
        log.write_text('CUDA out of memory\nPRIVATE_SAMPLE')
        self.journal('add','a','run','workload','--source','training')
        self.journal('add','a','failure','backward','--source','step-6','--log',log)
        self.assertIn('GPU memory',self.journal('recall','OOM'))
        self.assertIn('backward',self.cli('diagnose',log,'--project','demo'))
        self.assertNotIn('PRIVATE_SAMPLE',self.journal('history'))
