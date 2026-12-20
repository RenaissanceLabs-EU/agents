"""Private, project-scoped experiment journal. Never part of the public vector cache."""
import argparse
import datetime
import json
import math
import os
from pathlib import Path
import re
import sqlite3
from contextlib import contextmanager

KINDS=('run','failure','decision','result')
SECRET=re.compile(r'(?i)bearer\s+\S+|(?:password|token|secret|api[_-]?key)\s*[:=]\s*\S+|(?:hf_|ghp_|github_pat_|sk-)[\w-]{15,}|-----BEGIN .*PRIVATE KEY')


def identifier(name):
    if not isinstance(name,str) or not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9_.-]{0,119}',name):
        raise ValueError('Use a short identifier with letters, digits, dot, underscore or hyphen')
    return name


@contextmanager
def journal(project,write=False):
    base=Path(os.environ.get('RL_MEMORY_DIR',Path.home()/'.local/share/renaissance-agents/memory'))
    path=base/(identifier(project)+'.sqlite3')
    if not write and not path.exists():
        yield None
        return
    if base.is_symlink() or path.is_symlink():
        raise ValueError('Use a private memory directory without symbolic links')
    base.mkdir(mode=0o700,parents=True,exist_ok=True)
    if os.name=='posix' and (base.stat().st_mode & 0o077 or base.stat().st_uid!=os.getuid()):
        raise ValueError('Set RL_MEMORY_DIR to a private directory with mode 0700')
    fd=os.open(path,os.O_CREAT|os.O_RDWR|getattr(os,'O_NOFOLLOW',0),0o600)
    os.close(fd)
    db=sqlite3.connect(path,timeout=10)
    db.row_factory=sqlite3.Row
    try:
        if write:
            db.execute('BEGIN IMMEDIATE')
            db.execute('CREATE TABLE IF NOT EXISTS events(id INTEGER PRIMARY KEY, created TEXT, run TEXT, kind TEXT, body TEXT, UNIQUE(run,kind,body))')
            db.execute("CREATE UNIQUE INDEX IF NOT EXISTS one_start ON events(run) WHERE kind='run'")
        yield db
        if write:
            db.commit()
    finally:
        db.close()


def validate(record):
    if not isinstance(record,dict) or set(record)-{'run','kind','note','source','metrics','config','parent','signals'}:
        raise ValueError('Expected a journal record with known fields')
    identifier(record.get('run'))
    if record.get('kind') not in KINDS:
        raise ValueError('Unknown event type')
    for key in ('note','source'):
        value=record.get(key)
        if not isinstance(value,str) or not value.strip() or len(value)>2000:
            raise ValueError('Provide a concise note and evidence source')
    if 'parent' in record:
        identifier(record['parent'])
    if record['kind']!='run' and ('parent' in record or 'config' in record):
        raise ValueError('Use a new run for a changed configuration')
    signals=record.get('signals',[])
    if not isinstance(signals,list) or any(not isinstance(s,str) for s in signals):
        raise ValueError('Signals must be a list of strings')
    for field in ('metrics','config'):
        values=record.get(field,{})
        if not isinstance(values,dict):
            raise ValueError('Expected a JSON object for '+field)
        for key,v in values.items():
            identifier(key)
            if re.search('password|secret|api_key|access_token',key,re.I):
                raise ValueError('Remove credentials from this entry')
            if field=='config' and isinstance(v,(str,bool)):
                continue
            if type(v) not in (int,float) or not math.isfinite(v):
                raise ValueError('Metrics must be finite numbers and configuration values must be scalars')
    body=json.dumps(record,ensure_ascii=False,sort_keys=True)
    if len(body)>16000 or SECRET.search(body) or re.search(r'\\(?:u00[01][a-f0-9]|[nrtbf])',body):
        raise ValueError('Oversized or potentially sensitive entry. Remove credentials before recording.')
    return body


def save(project,records):
    with journal(project,True) as db:
        for record in records:
            body=validate(record)
            run,kind=record['run'],record['kind']
            prior=db.execute("SELECT body FROM events WHERE run=? AND kind='run'",(run,)).fetchone()
            if kind=='run' and prior and prior['body']!=body:
                raise ValueError('Run already exists. Use a new run ID or append a result.')
            if kind!='run' and not prior:
                raise ValueError('Record the run first')
            parent=record.get('parent')
            if parent and not db.execute('SELECT 1 FROM events WHERE run=?',(parent,)).fetchone():
                raise ValueError('Unknown parent run')
            db.execute('INSERT OR IGNORE INTO events(created,run,kind,body) VALUES(?,?,?,?)',
                       (datetime.datetime.now(datetime.timezone.utc).isoformat(),run,kind,body))
        return db.total_changes


def history(project,run=None):
    with journal(project) as db:
        if not db:
            return []
        if not db.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name='events'").fetchone():
            return []
        rows=db.execute('SELECT * FROM events ORDER BY id' if not run else 'SELECT * FROM events WHERE run=? ORDER BY id',() if not run else (run,))
        return [dict(json.loads(r['body']),id=r['id'],created=r['created']) for r in rows]


def terms(text):
    text=re.sub(r'out[ _-]of[ _-]memory','oom',text.lower())
    if 'oom' in text or 'gpu memory' in text:
        text+=' gpu memory oom'
    if 'collectives' in text or 'nccl' in text:
        text+=' nccl collectives'
    return {t for t in re.findall('[a-z0-9]+',text) if len(t)>1 and t not in
            'what how why was the can with for and on my is it did do to of this run job our should when in if from'.split()}


def recall(project,query,limit=3):
    if not project:
        return []
    events=history(project)
    groups={}
    for event in events:
        groups.setdefault(event['run'],[]).append(event)
    children={}
    for run,items in groups.items():
        parent=items[0].get('parent')
        if parent:
            children.setdefault(parent,[]).append(run)
    ranked=[]
    q=terms(query)
    for run,items in groups.items():
        fields=[terms(' '.join([run,e['note'],e['kind'],*e.get('signals',[]),json.dumps(e.get('config',{})),*e.get('metrics',{})])) for e in items]
        overlap=q.intersection(set().union(*fields))
        if not overlap:
            continue
        ranked.append((len(overlap),items[-1]['id'],items,fields))
    docs=[]
    for _,_,items,fields in sorted(ranked,reverse=True)[:limit]:
        matched=max(range(len(items)),key=lambda i:(len(fields[i]&q),i))
        keep={0,matched,len(items)-1}
        for kind in KINDS:
            keep.update([i for i,e in enumerate(items) if e['kind']==kind][-1:])
        lines=[]
        for i in sorted(keep):
            event=items[i]
            detail=json.dumps(event.get('config',event.get('metrics',{})),ensure_ascii=False)
            lines.append(f"#{event['id']} {event['kind']} {event['note']} "+' '.join(event.get('signals',[]))+
                         ('' if detail=='{}' else ' '+detail)+f" [source: {event['source']}]")
        run=items[0]['run']
        if items[0].get('parent'):
            lines.insert(0,'Retry of '+items[0]['parent'])
        for child in children.get(run,[])[-3:]:
            outcome=next((e for e in reversed(groups[child]) if e['kind'] in ('failure','result')),None)
            if outcome:
                lines.append(f"Retry {child} #{outcome['id']} {outcome['kind']} {outcome['note']} [source: {outcome['source']}]")
            else:
                lines.append(f"Retry {child} has no recorded outcome")
        docs.append(dict(kind='Experiment',title=run,url=f'memory://{project}/{run}',text='\n'.join(lines)))
    return docs


def configure(commands):
    p=commands.add_parser('memory',help='Private experiment journal')
    p.add_argument('--project',required=True,type=identifier)
    sub=p.add_subparsers(dest='operation',required=True)
    add=sub.add_parser('add')
    add.add_argument('run')
    add.add_argument('kind',choices=KINDS)
    add.add_argument('note')
    add.add_argument('--source',required=True)
    add.add_argument('--parent')
    add.add_argument('--config',type=json.loads)
    add.add_argument('--metrics',type=json.loads)
    add.add_argument('--log',type=Path)
    sub.add_parser('import').add_argument('file',type=Path,help='Reviewed JSON array of events')
    sub.add_parser('history').add_argument('run',nargs='?')
    sub.add_parser('recall').add_argument('query')
    compare=sub.add_parser('compare')
    compare.add_argument('baseline')
    compare.add_argument('candidate')


def dispatch(a,signals):
    if a.operation=='add':
        record={k:getattr(a,k) for k in ('run','kind','note','source','config','metrics','parent') if getattr(a,k)!=None}
        if a.log:
            record['signals']=signals(a.log)
        print(save(a.project,[record]),'new events')
    elif a.operation=='import':
        rows=json.loads(a.file.read_text())
        if not isinstance(rows,list):
            raise ValueError('Import a JSON array')
        print(save(a.project,rows),'new events')
    elif a.operation=='compare':
        def snapshot(run):
            events=history(a.project,run)
            if not events:
                raise ValueError('Unknown run '+run)
            latest=next((e for e in reversed(events) if e.get('metrics')),{})
            return dict(run=run,config=events[0].get('config',{}),measurement=latest)
        left,right=map(snapshot,[a.baseline,a.candidate])
        x,y=[r['measurement'].get('metrics',{}) for r in (left,right)]
        print(json.dumps(dict(baseline=left,candidate=right,
            candidate_minus_baseline={k:round(y[k]-x[k],10) for k in sorted(x.keys()&y.keys())},
            caution='Latest measurements only. Verify units, evaluation sets and budgets before interpreting differences.'),indent=2))
    else:
        results=history(a.project,a.run) if a.operation=='history' else recall(a.project,a.query)
        print(json.dumps(results,indent=2,ensure_ascii=False))
