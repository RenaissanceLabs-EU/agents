import os
from pathlib import Path
import tempfile
import unittest
import subprocess
import sys
import json

APP=Path(__file__).resolve().parents[1]/'docs/agents.pyz'


class Console(unittest.TestCase):
    def setUp(self):
        tmp=tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root=Path(tmp.name)
        self.env=dict(os.environ,PATH=str(self.root)+os.pathsep+os.environ['PATH'],
                      RL_MEMORY_DIR=str(self.root/'private'),RL_CACHE=str(self.root/'cache'),
                      TEST_ROOT=str(self.root))
        for name in ('agy','codex'):
            exe=self.root/name
            exe.write_text(f'#!{sys.executable}\n'+'''import json,sys,os
from pathlib import Path
name=Path(sys.argv[0]).name
text=sys.stdin.read()
with (Path(os.environ['TEST_ROOT'])/('log-'+name)).open('a') as log:
    log.write(json.dumps(text)+'\\n')
if name=='agy':
    assert '--sandbox' in sys.argv and 'plan' in sys.argv
    print(json.dumps({'event':'result','result':{'status':'SUCCESS','response':'google ok'}}))
else:
    assert 'read-only' in sys.argv and '--ephemeral' in sys.argv
    if 'simulate-error' in text: sys.exit(2)
    print('codex ok')
''')
            exe.chmod(0o700)

    def cli(self,commands):
        result=subprocess.run([sys.executable,APP,'chat','--project','pilot'],input=commands,
                              cwd=self.root,env=self.env,capture_output=True,text=True,timeout=20)
        self.assertEqual(result.returncode,0,result.stderr)
        return result.stdout

    def test_isolation(self):
        out=self.cli('/memory add t1 run "vocabularytest123 private-example" --source fixture\n'
                     '/budget 2 4 30\n/consult vocabularytest123\nn\n'
                     'ordinary request\n/use google\nindependent request\n/quit\n')
        self.assertIn('4.00 GPU-hours',out)
        for name in ('agy','codex'):
            data=(self.root/('log-'+name)).read_text()
            self.assertNotIn('private-example',data)
            self.assertEqual(len(data.splitlines()),1)
        self.assertNotIn('ordinary request',(self.root/'log-agy').read_text())

    def test_once(self):
        self.cli('/memory add t1 run "vocabularytest123 private-example" --source fixture\n'
                 '/consult vocabularytest123\ny\nordinary request\n/quit\n')
        first,second=(self.root/'log-codex').read_text().splitlines()
        self.assertIn('private-example',first)
        self.assertNotIn('private-example',second)

    def test_independent_failure(self):
        out=self.cli('/use google,codex\nsimulate-error\n/quit\n')
        self.assertIn('google ok',out)
        self.assertIn('codex exited 2',out)
