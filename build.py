"""Build the portable pack, offline index and static site from public snapshots."""
import hashlib
import io
import json
from pathlib import Path
import os
import subprocess
import zipfile

ROOT=Path(__file__).resolve().parent
SITE=ROOT/'docs'
LEARN=Path(os.environ.get('LEARN_ROOT',ROOT.parent/'learn-research'))
SKILLS=Path(os.environ.get('SKILLS_ROOT',ROOT.parent/'skills'))
HOST='https://agents.renaissancelabs.eu/'
LEARN_URL='https://learn.renaissancelabs.eu/'
PACK=['supercomputers','renaissance-skill-finder','hf-dataset-search','dataset-quality','multilingual-dataset-quality','hf-model-search',
      'language-probe','benchmark-search','metabench','astrideval','grader-audit','lora-subspace','public-release-check']


def git(root,*args):
    return subprocess.check_output(['git','-C',root,*args]).decode().strip()


def encode(obj):
    return (json.dumps(obj,ensure_ascii=False,sort_keys=True,indent=2)+'\n').encode()


def archive(files):
    out=io.BytesIO()
    with zipfile.ZipFile(out,'w') as bundle:
        for path,content in sorted(files.items()):
            info=zipfile.ZipInfo(path)
            info.external_attr=0o100644<<16
            bundle.writestr(info,content,compress_type=zipfile.ZIP_DEFLATED)
    return out.getvalue()


def build():
    pins=json.loads((ROOT/'sources.json').read_text())
    skills=pins['skills']
    learn=pins['learn']
    assert git(LEARN,'rev-parse','HEAD')==learn and not git(LEARN,'status','--porcelain','--','data/recipes','data/runs.json','research'), 'Check out the pinned clean Learn snapshot'
    docs=[]
    files={}
    def add(kind,key,title,text,url):
        docs.append(dict(kind=kind,title=title,text=text,url=url,path='guides/'+key+'.md'))
    for name in ['harness','console','memory','data','models','launch','monitor','recovery','evaluation','release','updates']:
        guide=(ROOT/'cluster-training/references'/(name+'.md')).read_text()
        title,body=guide.split('\n',1)
        add('Guide',name,title[2:],body.strip(),HOST+'guides/'+name+'.md')
    for name in PACK:
        paths=git(SKILLS,'ls-tree','-r','--name-only',skills,name).splitlines()
        for path in paths:
            if '/tests/' in path or path.endswith(('.gitignore','/release.py')):
                continue
            files[path]=subprocess.check_output(['git','-C',SKILLS,'show',skills+':'+path])
        files[name+'/LICENSE']=(ROOT/'LICENSE').read_bytes()
        skill=files[name+'/SKILL.md'].decode()
        summary=skill.split('description: ',1)[1].splitlines()[0].strip('"')
        add('Skill',name,name,summary,'https://skills.renaissancelabs.eu/skill/'+name+'/')
    for cluster in ['berzelius','lumi','leonardo']:
        path='supercomputers/references/'+cluster+'.md'
        title,body=files[path].decode().split('\n',1)
        add('Cluster',cluster,title[2:],body.strip(),'https://github.com/RenaissanceLabs-EU/skills/blob/'+skills+'/'+path)
    for path in sorted((LEARN/'data/recipes').glob('*.json')):
        recipe=json.loads(path.read_text())
        add('Recipe',path.stem,recipe['title'],recipe['lede'],LEARN_URL+'recipes/'+path.stem+'/')
    for run in json.loads((LEARN/'data/runs.json').read_text())['runs']:
        key=run['run_id']
        assert (LEARN/'runs'/'naiss'/key/'index.html').exists()
        lines=[f"- {k.replace('_',' ').capitalize()} — {run[k]}" for k in ('stage','base_model','hardware','dataset','status','val_start','val_best','hf_url') if run.get(k)!=None]
        lines.insert(0,'- Source — NAISS Hemma run archive on Learn')
        add('Run','run-'+key,key,'\n'.join(lines),LEARN_URL+'runs/naiss/'+key+'/')
    briefs={}
    studies={}
    for path in sorted((LEARN/'research/briefs').glob('[0-9]*.json')):
        briefs.update(json.loads(path.read_text()))
        studies.update(json.loads(path.with_name('evidence-'+path.name).read_text()))
    for q in json.loads((LEARN/'research/catalog.json').read_text()):
        key=q['id']
        brief=briefs[key]
        body='## Test\n\n'+brief['experiment']+'\n\n## Measure\n\n'+brief['measurement']
        for s in studies.get(key,[]):
            url=s['url']
            if url.startswith('/'):
                url=LEARN_URL+url[1:]
            label='Related evidence' if s.get('related') else 'Comparison'
            body+=f"\n\n## {label}\n\n[{s['source']}]({url})\n\n{s['design']}\n\n{s['limit']}"
        add('Research','research-'+key,q['question'],body,LEARN_URL+'research/#'+key)
    for doc in docs:
        link='' if doc['kind']=='Guide' else f"\n\n[Original source]({doc['url']})"
        files['cluster-training/references/'+Path(doc['path']).name]=('# '+doc['title']+'\n\n'+doc['text']+link+'\n').encode()
    assert len(set(d['path'] for d in docs))==len(docs)
    files['cluster-training/LICENSE']=(ROOT/'LICENSE').read_bytes()
    for path in ['SKILL.md','scripts/rl.py','scripts/experiment_memory.py','scripts/training_console.py','scripts/cockpit.py','scripts/studio.html','scripts/berzelius.py','scripts/health.py','scripts/guardian.py']:
        files['cluster-training/'+path]=(ROOT/'cluster-training'/path).read_bytes()
    files['cluster-training/corpus.json']=encode(docs)
    revision=dict(learn=learn,skills=skills)
    files['cluster-training/sources.json']=encode(revision)
    built=archive(files)
    output={'skills.zip':built,'agents.pyz':archive({'__main__.py':files['cluster-training/scripts/rl.py'],
            'guardian.py':files['cluster-training/scripts/guardian.py'],
            'health.py':files['cluster-training/scripts/health.py'],
            'berzelius.py':files['cluster-training/scripts/berzelius.py'],
            'studio.html':files['cluster-training/scripts/studio.html'],
            'cockpit.py':files['cluster-training/scripts/cockpit.py'],
            'training_console.py':files['cluster-training/scripts/training_console.py'],'experiment_memory.py':files['cluster-training/scripts/experiment_memory.py'],'skills.zip':built,'corpus.json':encode(docs)}),'corpus.json':encode(docs),
            'SKILL.md':files['cluster-training/SKILL.md']}
    for d in docs:
        output[d['path']]=files['cluster-training/references/'+Path(d['path']).name]
    for name in PACK:
        output['skills/'+name+'/SKILL.md']=files[name+'/SKILL.md']
    output['llms.txt']=('# Renaissance Labs Agents\n\n[Manifest]('+HOST+'manifest.json)\n\n'+'\n'.join(
        f"- [{d['title']}]({HOST}{d['path']})" for d in docs)+'\n').encode()
    old=SITE/'manifest.json'
    if old.exists():
        for key in json.loads(old.read_text())['files'].keys()-output.keys():
            if key.startswith(('guides/','skills/')) and '..' not in key:
                (SITE/key).unlink(missing_ok=True)
    output['manifest.json']=encode(dict(revision=revision,skills=['cluster-training']+PACK,
        files={k:hashlib.sha256(v).hexdigest() for k,v in output.items()}))
    for path,data in output.items():
        dest=SITE/path
        dest.parent.mkdir(parents=True,exist_ok=True)
        dest.write_bytes(data)
    print(len(docs),'documents',len(PACK)+1,'skills',len(built),'bytes')


if __name__=='__main__':
    build()
