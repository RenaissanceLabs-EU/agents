"""Build a separate review candidate from local source repositories. Never publishes."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from build import ROOT, SKILLS, LEARN, git


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('destination',type=Path)
    parser.add_argument('--learn',default='origin/main')
    parser.add_argument('--skills',default='origin/main')
    args=parser.parse_args()
    target=args.destination.resolve()
    target.mkdir()
    pins={key:git(repo,'rev-parse','--verify','--end-of-options',rev+'^{commit}')
          for key,repo,rev in [('learn',LEARN,args.learn),('skills',SKILLS,args.skills)]}
    for path in ('LICENSE','build.py'):
        shutil.copy(ROOT/path,target/path)
    shutil.copytree(ROOT/'cluster-training',target/'cluster-training',ignore=shutil.ignore_patterns('__pycache__'))
    site=target/'docs'
    site.mkdir()
    for path in ('CNAME','.nojekyll','index.html','app.js','style.css'):
        shutil.copy(ROOT/'docs'/path,site/path)
    shutil.copytree(ROOT/'docs/assets',site/'assets')
    (target/'sources.json').write_text(json.dumps(pins,indent=2)+'\n')
    with tempfile.TemporaryDirectory() as work:
        subprocess.run(['git','clone','--quiet','--shared','--no-checkout',LEARN,work],check=True)
        subprocess.run(['git','-C',work,'sparse-checkout','set','data/recipes','runs','research'],check=True)
        subprocess.run(['git','-C',work,'checkout','--quiet','--detach',pins['learn']],check=True)
        subprocess.run([sys.executable,target/'build.py'],env=dict(os.environ,LEARN_ROOT=work,SKILLS_ROOT=str(SKILLS.resolve())),check=True)
    old=json.loads((ROOT/'docs/manifest.json').read_text())['files']
    new=json.loads((site/'manifest.json').read_text())['files']
    for path in sorted(old.keys()|new.keys()):
        if old.get(path)!=new.get(path):
            print('added' if path not in old else 'removed' if path not in new else 'changed',path)


if __name__=='__main__':
    main()
