"""Check the bundle and launch the isolated Studio tour without SSH or providers."""
from pathlib import Path
import re
import subprocess
import sys
import urllib.request
import zipfile

with zipfile.ZipFile('docs/agents.pyz') as app:
    for name in app.namelist():
        path = Path('docs') / name if name in ('skills.zip', 'corpus.json') else (
            Path('cluster-training/scripts') / ('rl.py' if name == '__main__.py' else name))
        assert app.read(name) == path.read_bytes(), name

binary = sys.argv[1]
subprocess.run([binary, 'search', 'NCCL hang'], check=True, timeout=60)
with subprocess.Popen([binary, 'studio', '--showcase', '--no-open'], stdout=subprocess.PIPE,
                      text=True) as proc:
    try:
        url = proc.stdout.readline().strip().split()[-1]
        assert url.startswith('http://127.0.0.1:')
        html = urllib.request.urlopen(url, timeout=10).read().decode()
        token = re.search("'X-Session':'([^']+)'", html)[1]
        req = urllib.request.Request(url + '/state', headers={'X-Session': token})
        assert b'loss' in urllib.request.urlopen(req, timeout=10).read()
    finally:
        proc.terminate()
        proc.wait(timeout=15)

# The macOS client keeps the token off the browser and owns the server lifetime.
import os
import json
import urllib.error
with subprocess.Popen([binary, 'studio', '--demo'], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                      env=dict(os.environ, RL_NATIVE_SESSION='1'), text=True) as proc:
    try:
        host, token = proc.stdout.readline().split()
        url = 'http://' + host
        try:
            urllib.request.urlopen(url, timeout=5)
            raise AssertionError('Unexpected browser session')
        except urllib.error.HTTPError as error:
            assert error.code == 403
        req = urllib.request.Request(url + '/state', headers={'X-Session': token})
        state = json.load(urllib.request.urlopen(req, timeout=5))
        assert state['runs'][0]['train']
        proc.stdin.close()
        assert proc.wait(timeout=10) == 0
    finally:
        if proc.poll() is None:
            proc.kill()
