import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import zipfile

SITE=Path(__file__).resolve().parents[1]/'docs'
APP=SITE/'agents.pyz'


class Pack(unittest.TestCase):
    def setUp(self):
        folder=tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root=Path(folder.name)
        self.env=dict(os.environ,RL_CACHE=str(self.root/'index'),XDG_CACHE_HOME=str(self.root/'cache'))

    def cli(self,*args,ok=True,script=APP):
        res=subprocess.run([sys.executable,script,*args],env=self.env,cwd=self.root,capture_output=True,text=True)
        self.assertEqual(res.returncode==0,ok,res.stderr)
        return res.stdout

    def test_manifest(self):
        manifest=json.loads((SITE/'manifest.json').read_text())
        for name,digest in manifest['files'].items():
            self.assertEqual(hashlib.sha256((SITE/name).read_bytes()).hexdigest(),digest)
        with zipfile.ZipFile(APP) as z:
            self.assertEqual(z.read('skills.zip'),(SITE/'skills.zip').read_bytes())
        with zipfile.ZipFile(SITE/'skills.zip') as z:
            for name in manifest['skills']:
                self.assertIn(name+'/SKILL.md',z.namelist())
            for entry in json.loads(z.read('cluster-training/corpus.json')):
                self.assertEqual(z.read('cluster-training/references/'+Path(entry['path']).name),(SITE/entry['path']).read_bytes())

    def test_notes_and_index(self):
        (self.root/'personal.md').write_text('vocabularytest123')
        self.assertIn('personal.md',self.cli('search','vocabularytest123','--notes','.'))
        self.assertEqual(json.loads(self.cli('search','vocabularytest123','--json')),[])
        self.assertTrue(list((self.root/'index').glob('*.sqlite')))
        self.assertIn('Berzelius',self.cli('search','Berzelius'))
        for query in ('GPU out of memory','CUDA OOM','What should I measure for a GPU out of memory failure? Reply briefly.'):
            self.assertEqual(json.loads(self.cli('search',query,'--json'))[0]['path'],'guides/monitor.md')
        self.assertIn('NCCL',self.cli('search','NCCL'))

    def test_portable(self):
        self.cli('install','pack','cluster-training')
        self.assertEqual(len(list((self.root/'pack').iterdir())),1)
        self.cli('install','pack',ok=False)
        self.assertIn('checkpoint',self.cli('search','checkpoint',script='pack/cluster-training/scripts/rl.py'))
        self.cli('install','all')
        self.assertIn('lm-eval',self.cli('Qwen/Qwen2.5-7B-Instruct','all/metabench/suites/swedish-and-math-and-code.json','--dry-run',script='all/metabench/scripts/metabench.py'))

    def test_plan(self):
        self.cli('plan','--account','test\n#SBATCH -x','--out','bad','--','a.py',ok=False)
        self.cli('plan','--account','lab','--out','bad','--gpus','0','--','a.py',ok=False)
        self.assertFalse((self.root/'bad').exists())
        for nodes in (1,2):
            path=self.root/f'{nodes}.sh'
            cmd=['plan','--account','test','--nodes',str(nodes),'--out',path,'--gpus','4','--','train.py','$(echo unsafe)']
            self.assertIn(f'{nodes*2:.2f} GPU-hours',self.cli(*cmd))
            subprocess.run(['bash','-n',path],check=True)
            self.assertIn("'$(echo unsafe)'",path.read_text())
            self.assertIn('--standalone' if nodes==1 else '--rdzv-endpoint',path.read_text())
            self.cli(*cmd,ok=False)

    def test_diagnose(self):
        (self.root/'log').write_text('CUDA out of memory\nNCCL timeout\nprivate content')
        out=self.cli('diagnose','log')
        self.assertIn('GPU memory',out)
        self.assertIn('Collectives',out)
        self.assertNotIn('private content',out)

    def test_tools(self):
        (self.root/'sample.jsonl').write_text('{"text":"The water crossed the gravel road in a shallow stream."}\n'*4)
        self.cli('tool','quality','eval','sample.jsonl','--out','receipt.json')
        self.assertTrue(json.loads((self.root/'receipt.json').read_text()))
        self.assertIn('lm-eval',self.cli('tool','benchmarks','search','math reasoning','--has-runner','--limit','2'))


if __name__=='__main__':
    unittest.main()
