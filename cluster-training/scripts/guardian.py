"""One detached observer per workspace. The UI can exit without losing its watches."""
from contextlib import contextmanager, closing
from collections import deque
from pathlib import Path
import fcntl
import hashlib
import json
import os
import sqlite3
import subprocess
import sys
import threading
import time

import berzelius
import health
import training_console as agent


REASONS={
    'session':('SSH session unavailable','Sign in via Terminal and complete MFA. Studio will reuse the new session.'),
    'network':('Network unreachable','Check Wi-Fi, VPN and DNS. Let the monitor retry before signing in again.'),
    'scheduler':('Scheduler unavailable','SSH may still be healthy. Wait for Slurm accounting to recover.'),
    'host':('SSH host verification failed','Verify the host key with cluster support. Do not bypass host verification.'),
    'unknown':('Monitoring interrupted','Check the cluster status and your SSH session. Last readings are frozen.'),
}


def classify(exc):
    msg=str(getattr(exc,'stderr','')).lower()
    if 'host key verification' in msg or 'host identification has changed' in msg:
        return 'host'
    if isinstance(exc,subprocess.TimeoutExpired) or any(t in msg for t in
            ('timed out','no route','network is unreachable','resolve hostname','connection reset','broken pipe','connection refused')):
        return 'network'
    if 'permission denied' in msg or 'control socket' in msg or 'authentication failed' in msg:
        return 'session'
    if 'slurm' in msg or 'sacct' in msg or 'squeue' in msg or isinstance(exc,ValueError):
        return 'scheduler'
    return 'unknown'


def diagnose(event,r,j):
    """Only numeric observations and rule names can reach a model."""
    title=event['title']
    metrics={'incident':title}
    for key in ('train','val','reward','kl'):
        if r.get(key):
            metrics[key]=r[key][-6:]
    for key in ('steps','gpu_history'):
        if j.get(key):
            metrics[key]=j[key][-6:]
    steps=metrics.get('steps',[])
    gpu=metrics.get('gpu_history',[])
    finding=event['evidence']
    advice=event['tip']
    if title=='Loss spike':
        val=metrics.get('val',[])
        if len(val)>1:
            finding=f'Validation changed from {val[-2][1]:.4g} to {val[-1][1]:.4g} at steps {val[-2][0]} and {val[-1][0]}.'
            if val[-1][0]<r['train'][-1][0]:
                finding+=' Validation lags the latest training step.'
            if val[-1][1]<=val[-2][1]:
                advice='Inspect the anomalous batches and gradient norms. Recheck the next held-out score before rolling back.'
            else:
                advice='Compare the same held-out split with the last stable checkpoint. Review recent learning-rate and data changes.'
        else:
            finding='There are too few validation samples to confirm a general regression.'
    elif title=='Low GPU use':
        if len(steps)>1 and steps[-1]>steps[0]:
            finding=f'Steps advanced from {steps[0]} to {steps[-1]} in the recent window despite low GPU use.'
            advice='Compare tokens per second with the baseline. Profile input wait and synchronization before considering a restart.'
        else:
            finding='Progress is unconfirmed. Look for an evaluation or checkpoint interval.'
    elif title=='Progress stalled':
        finding='No recent GPU observations are available.'
        if gpu:
            finding=f'Latest sampled GPU average was {gpu[-1]}%.'
            if gpu[-1]>=60:
                advice='GPU activity continues. Check log buffering, evaluation and long collectives before treating this as a hang.'
            else:
                advice='Check filesystem latency and the last collective on each rank. Confirm the job is still running in Slurm.'
    elif title=='Job stopped':
        finding='Slurm reported '+event['evidence']+'.'
        if event['evidence']=='out_of_memory':
            advice='Check peak memory and the longest batch. Validate a smaller microbatch before resuming.'
    return dict(finding=finding,action=advice,metrics=metrics)


def analyze(provider,metrics):
    choices={
        'Loss spike':[
            'Compare the two anomalous batches with the preceding ones for length, duplicate examples and label masking.',
            'Compare gradient norms and the learning-rate schedule around the first high loss.',
            'Compare validation loss at matched checkpoints on the same held-out split.'],
        'Low GPU use':[
            'Compare batch loading time with GPU compute time over the affected steps.',
            'Check whether validation, checkpoint writes or a synchronization barrier overlapped the low readings.'],
        'Progress stalled':[
            'Compare timestamps of the last reported step and the latest checkpoint or evaluation output.',
            'Compare the last collective reached on each rank and look for a slow or missing worker.'],
        'Job stopped':[
            'Check the Slurm exit code and final stderr lines against the time limit.',
            'Check the last complete checkpoint and verify that optimizer and data-loader state were saved.']
    }[metrics['incident']]
    prompt=('Prioritize one read-only diagnostic for this incident from the numbered options. '
            'Use only these metrics. An unchanged step is not a loss plateau. Reply with ONLY the option number.\n'
            +json.dumps(metrics)+'\n'+'\n'.join(f'{i+1}. {v}' for i,v in enumerate(choices)))
    text=agent.clean(agent.answer(provider,prompt)).strip().strip('.* ')
    if text not in [str(i+1) for i in range(len(choices))]:
        raise ValueError('No supported recommendation')
    return choices[int(text)-1]


class Session:
    def __init__(self,demo,data=None):
        self.replay=health.Replay() if demo else None
        self.watch=self.replay.watch if demo else health.Watch()
        self.link={}
        self.samples={}
        self.next=0
        self.last=0
        self.model=None
        self.generation=os.urandom(8).hex()
        if data:
            for k in ('link','samples','last','next','model','generation'):
                setattr(self,k,data[k])
            w=self.watch
            w.jobs=data['jobs']
            w.serial=data['serial']
            w.desktop=data['desktop']
            events=data['events']
            w.events=deque(events[:150],maxlen=150)
            w.active={(e['job'],e['title']):e for e in events if 'end' not in e}
            if demo:
                for k,v in data['replay'].items():
                    setattr(self.replay,k,v)

    def dump(self):
        w=self.watch
        data={k:getattr(self,k) for k in ('link','samples','last','next','model','generation')}
        data.update(jobs=w.jobs,serial=w.serial,desktop=w.desktop,events=w.state()['events'])
        if self.replay:
            data['replay']={k:getattr(self.replay,k) for k in ('runs','tick','playing')}
        return data

    def state(self):
        result=self.replay.state() if self.replay else self.watch.state()
        result.update(link=self.link,model=self.model,last=self.last,next=self.next)
        return result

    def investigate(self,runs):
        by_id={r['job']:r for r in runs}
        for e in self.watch.active.values():
            if 'analysis' in e or e['job']=='SSH':
                continue
            d=diagnose(e,by_id.get(e['job'],{}),self.watch.jobs.get(e['job'],{}))
            e['analysis']=d
            if self.model and e['title'] in ('Loss spike','Progress stalled','Low GPU use','Job stopped'):
                d.update(provider=self.model,status='queued')

    def offline(self,reason,now):
        attempts=self.link.get('attempts',0)+1
        delay=min(300,15*2**min(5,attempts-1))
        if reason=='session':
            delay=20
        title,tip=REASONS[reason]
        self.link=dict(reason=reason,title=title,tip=tip,attempts=attempts,since=self.link.get('since',now))
        self.next=now+delay
        self.watch.connection(False,now)
        event=self.watch.active.get(('SSH','Monitor offline'))
        if event:
            event.update(evidence=title,tip=tip)

    def online(self,runs,now):
        if self.link or (self.last and now-self.last>180):
            for j in self.watch.jobs.values():
                j.update(progress=now,step=None,low=[],stable=0,failed=0,missing=0,
                         gpu_history=[],steps=[])
        self.link={}
        self.last=now
        self.next=now+45
        self.watch.observe(runs,now)
        self.investigate(runs)

    def advance(self,n):
        if self.link:
            return
        for _ in range(n):
            self.replay.advance()
            self.last=self.replay.tick*180
            self.investigate(self.replay.runs)


class Store:
    def __init__(self,args):
        self.args=args
        self.demo=args.replay
        scope=json.dumps([self.demo,args.project,args.account])
        root=Path(os.environ.get('RL_MEMORY_DIR',Path.home()/'.local/share/renaissance-agents/memory'))
        root.mkdir(mode=0o700,parents=True,exist_ok=True)
        self.db=(root/('observer-'+hashlib.sha256(scope.encode()).hexdigest()[:20]+'.db')).resolve()
        self.db.touch(mode=0o600,exist_ok=True)
        with closing(sqlite3.connect(self.db)) as db,db:
            db.execute('CREATE TABLE IF NOT EXISTS snapshot(id INTEGER PRIMARY KEY, body TEXT)')
        self.child=None

    @contextmanager
    def edit(self,read=False):
        with closing(sqlite3.connect(self.db,timeout=10)) as db,db:
            if not read:
                db.execute('BEGIN IMMEDIATE')
            row=db.execute('SELECT body FROM snapshot WHERE id=1').fetchone()
            s=Session(self.demo,json.loads(row[0]) if row else None)
            yield s
            if not read:
                db.execute('REPLACE INTO snapshot VALUES (1,?)',(json.dumps(s.dump(),allow_nan=False),))

    def lease(self):
        f=self.db.with_suffix('.lock').open('a')
        try:
            fcntl.flock(f,fcntl.LOCK_EX|fcntl.LOCK_NB)
            return f
        except BlockingIOError:
            f.close()
            return None

    def ensure(self):
        if self.child and self.child.poll() is None:
            return
        with self.edit(True) as s:
            if not needed(s):
                return
        f=self.lease()
        if f is None:
            return
        f.close()
        app=getattr(globals().get('__loader__'),'archive',None) or Path(__file__).with_name('rl.py')
        cmd=[sys.executable,str(Path(app).resolve()),'studio','--worker','--replay' if self.demo else '--berzelius']
        for k in ('project','account'):
            if getattr(self.args,k):
                cmd+=['--'+k,getattr(self.args,k)]
        env=None
        if getattr(sys,'frozen',False):
            cmd.pop(1)
            env=dict(os.environ,PYINSTALLER_RESET_ENVIRONMENT='1')
        self.child=subprocess.Popen(cmd,env=env,start_new_session=True,stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,close_fds=True)

    def action(self,data,live,connected):
        op=data['action']
        now=int(time.time())
        with self.edit() as s:
            replay=s.replay
            job=data.get('job')
            if op=='investigator':
                s.model=self.args.investigator if data.get('enabled') else None
            elif replay:
                t=replay.tick*180
                if op=='reset' or (op=='play' and replay.tick==22):
                    model=s.model
                    s.__init__(True)
                    s.model=model
                    s.replay.playing=op=='play'
                elif op in REASONS:
                    replay.playing=False
                    s.offline(op,t)
                elif op=='reconnect':
                    s.online(replay.runs,t)
                elif op=='play' and not s.link:
                    replay.playing=not replay.playing
                elif op in ('step','faults','finish') and not s.link:
                    replay.playing=False
                    s.advance({'step':1,'faults':max(0,15-replay.tick),'finish':22-replay.tick}[op])
                else:
                    raise ValueError('Reconnect or reset the replay')
            elif op=='notify':
                s.watch.desktop=data.get('enabled') is True
            elif op=='start' and connected and job not in s.watch.jobs and any(
                    r['job']==job and r['status']=='running' for r in live):
                s.watch.toggle(job,data.get('gpu') is True,now)
                s.next=0
            elif op=='stop' and job in s.watch.jobs:
                s.watch.toggle(job,False,now)
                s.samples.pop(job,None)
                if not s.watch.jobs:
                    s.link={}
            elif op=='retry':
                s.next=0
            else:
                raise ValueError('Check the current job status.')
        self.ensure()

    def view(self):
        with self.edit(True) as s:
            status=s.state()
            status['investigator']=self.args.investigator
            status['background']=needed(s)
            return status,s.replay.runs if self.demo else s.samples


def needed(s):
    if any(e.get('analysis',{}).get('status') in ('queued','working') for e in s.watch.events):
        return True
    if s.replay:
        return s.replay.playing
    return any(not j.get('finished') for j in s.watch.jobs.values())


def process_report(store,identity,provider,metrics):
    try:
        result=dict(status='ready',report=analyze(provider,metrics))
    except Exception:
        result=dict(status='unavailable')
    with store.edit() as s:
        for e in s.watch.events:
            if (s.generation,e['id'])==identity:
                e['analysis'].update(result)


def poll(store,now):
    with store.edit(True) as s:
        ids=[k for k,j in s.watch.jobs.items() if not j.get('finished')]
        due=[k for k in ids if s.watch.jobs[k]['gpu'] and now-s.samples.get(k,{}).get('sampled',0)>=180]
    if not ids:
        return
    try:
        runs=berzelius.collect(ids)
        if store.args.account:
            runs=[r for r in runs if r['account']==store.args.account]
        samples={}
        for job in due:
            if not any(r['job']==job and r['status']=='running' for r in runs):
                continue
            with store.edit(True) as latest:
                if not latest.watch.jobs.get(job,{}).get('gpu'):
                    continue
            try:
                samples[job]=berzelius.sample(job)
            except (OSError,ValueError,subprocess.SubprocessError) as err:
                if classify(err) in ('session','network','host'):
                    raise
                samples[job]=dict(sampled=now,gpu=[])
        with store.edit() as s:
            s.samples.update({k:v for k,v in samples.items() if k in s.watch.jobs})
            s.online([dict(r,**s.samples.get(r['job'],{})) for r in runs],now)
    except (OSError,ValueError,subprocess.SubprocessError) as err:
        with store.edit() as s:
            s.offline(classify(err),now)


def worker(args):
    store=Store(args)
    lease=store.lease()
    if not lease:
        return
    with lease:
        with store.edit() as s:
            for e in s.watch.events:
                a=e.get('analysis',{})
                if a.get('status')=='working':
                    a['status']='interrupted'
        task=None
        tick=time.monotonic()+2
        while True:
            now=int(time.time())
            with store.edit(True) as s:
                if not needed(s):
                    return
            if store.demo:
                if time.monotonic()>=tick:
                    with store.edit() as s:
                        if s.replay.playing:
                            s.advance(1)
                    tick=time.monotonic()+2
            elif now>=s.next:
                poll(store,now)
            if (not task or not task.is_alive()) and any(e.get('analysis',{}).get('status')=='queued' for e in s.watch.events):
                with store.edit() as s:
                    for e in reversed(s.watch.events):
                        a=e.get('analysis',{})
                        if a.get('status')=='queued':
                            if a['provider']!=s.model:
                                a['status']='disabled'
                                continue
                            a['status']='working'
                            task=threading.Thread(target=process_report,args=(store,(s.generation,e['id']),s.model,a['metrics']))
                            task.start()
                            break
            time.sleep(.5 if store.demo else 2)
