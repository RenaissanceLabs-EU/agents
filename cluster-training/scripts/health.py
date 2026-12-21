"""Deterministic per-job checks. All times are seconds on the supplied clock."""
from collections import deque
from statistics import median
import math
import sys
import subprocess
import threading

TIPS={
    'Loss spike':'Check the batch, learning rate and gradient norm. Compare validation loss before deciding to restart.',
    'Low GPU use':'Check dataloader waits, checkpoint writes and whether evaluation is running. Compare another sample.',
    'Progress stalled':'Check the last completed step, checkpoint activity and collective timeouts. Slow evaluation can look like a stall.',
    'GPU readings unavailable':'Check the allocation and SSH connection. Missing readings do not mean zero utilization.',
    'Job stopped':'Review the Slurm exit reason and last checkpoint before resuming.',
    'Monitor offline':'Reconnect to Berzelius. No progress or GPU conclusions are made while disconnected.',
    'Job missing':'Check Slurm accounting. The job left the monitored list without a final status.',
}


class Watch:
    def __init__(self):
        self.jobs={}
        self.events=deque(maxlen=150)
        self.active={}
        self.desktop=False
        self.serial=0

    def toggle(self,job,gpu,now):
        if job in self.jobs:
            del self.jobs[job]
            for j,title in list(self.active):
                if j==job or not self.jobs:
                    self.change(j,title,'',now,'Monitoring ended')
        else:
            self.jobs[job]=dict(gpu=gpu,progress=now,step=None,deltas=[],last_gpu=None,
                                low=[],stable=0,gpu_history=[],steps=[],threshold=None,failed=0,last_loss=None,missing=0)

    def change(self,job,title,evidence,now,resolution='Recovered'):
        key=job,title
        if not evidence:
            event=self.active.pop(key,None)
            if event:
                event.update(end=now,resolution=resolution)
            return
        if key in self.active:
            return
        self.serial+=1
        event=dict(id=self.serial,job=job,title=title,evidence=evidence,tip=TIPS[title],start=now)
        self.active[key]=event
        self.events.appendleft(event)
        if self.desktop:
            threading.Thread(target=notify,args=(job,title),daemon=True).start()

    def connection(self,ok,now):
        if not any(not j.get('finished') for j in self.jobs.values()):
            return
        self.change('SSH','Monitor offline','Cluster refresh failed.' if not ok else '',now)
        if not ok:
            for j in self.jobs.values():
                j.update(progress=now,low=[],stable=0)

    def observe(self,runs,now):
        if ('SSH','Monitor offline') in self.active:
            for j in self.jobs.values():
                j.update(progress=now,low=[],stable=0)
        self.connection(True,now)
        by_id={r['job']:r for r in runs}
        for job,j in self.jobs.items():
            r=by_id.get(job)
            if not r:
                j['missing']+=1
                j.update(progress=now,low=[])
                if j['missing']>=2 and not j.get('finished'):
                    self.change(job,'Job missing','Absent from two consecutive refreshes.',now)
                continue
            j['missing']=0
            self.change(job,'Job missing','',now)
            if r['status']!='running':
                for key,title in list(self.active):
                    if key==job and title!='Job stopped':
                        self.change(job,title,'',now,'Job ended')
                terminal=r['status'].split('+')[0] in ('failed','timeout','out_of_memory','cancelled','node_fail','preempted','completed','boot_fail','deadline','revoked')
                j.update(progress=now,step=None,low=[],finished=terminal)
                bad=terminal and r['status']!='completed'
                self.change(job,'Job stopped',r['status'] if bad else '',now)
                continue
            j['finished']=False
            self.change(job,'Job stopped','',now)
            step=r.get('step')
            if step is not None:
                j['steps']=(j['steps']+[step])[-32:]
            if step is None:
                j.update(progress=now,step=None,deltas=[])
            elif step!=j['step']:
                if j['step'] is not None and step>j['step']:
                    j['deltas']=(j['deltas']+[now-j['progress']])[-6:]
                j.update(step=step,progress=now)
                self.change(job,'Progress stalled','',now)
            else:
                idle=now-j['progress']
                grace=max(900,4*median(j['deltas']) if j['deltas'] else 3600)
                if idle>=grace:
                    self.change(job,'Progress stalled',f'Step {step} unchanged for {idle//60} min. Alert threshold {int(grace//60)} min.',now)
            train=r.get('train',[])
            if train and train[-1][0]!=j['last_loss']:
                j['last_loss']=train[-1][0]
                if j['threshold'] is not None:
                    if train[-1][1]<=j['threshold']:
                        self.change(job,'Loss spike','',now)
                        j['threshold']=None
                elif len(train)>=10:
                    base=[v for _,v in train[-14:-2]]
                    center=median(base)
                    limit=center+max(.1,.30*abs(center),6*median(abs(v-center) for v in base))
                    if min(v for _,v in train[-2:])>limit:
                        j['threshold']=limit
                        self.change(job,'Loss spike',f'Two losses above {limit:.3f}. Recorded {train[-1][1]:.3f} at step {train[-1][0]}, recent median {center:.3f}.',now)
            if not j['gpu'] or r.get('sampled') is None or r['sampled']==j['last_gpu']:
                continue
            if j['last_gpu'] is not None and r['sampled']-j['last_gpu']>480:
                j.update(low=[],stable=0)
            j['last_gpu']=r['sampled']
            values=r.get('gpu',[])
            if not values:
                j.update(low=[],stable=0,failed=j['failed']+1)
                if j['failed']>=2:
                    self.change(job,'GPU readings unavailable','Two sample attempts failed.',now)
                continue
            self.change(job,'GPU readings unavailable','',now)
            j['failed']=0
            avg=sum(values)/len(values)
            j['gpu_history']=(j['gpu_history']+[round(avg)])[-32:]
            j['low']=(j['low']+[round(avg)])[-3:] if avg<30 else []
            j['stable']=j['stable']+1 if avg>=45 else 0
            if len(j['low'])==3:
                self.change(job,'Low GPU use','Three GPU averages below 30% · '+' → '.join(f'{v}%' for v in j['low']),now)
            if j['stable']>=2:
                self.change(job,'Low GPU use','',now)

    def state(self):
        return dict(jobs={k:dict(gpu=v['gpu'],step=v['step'],steps=v['steps'],gpu_history=v['gpu_history'],finished=v.get('finished',False)) for k,v in self.jobs.items()},
                    events=list(self.active.values())+[e for e in self.events if 'end' in e],
                    desktop=self.desktop,canNotify=sys.platform=='darwin')


def notify(job,title):
    try:
        subprocess.run(['osascript','-e','on run argv','-e',
                        'display notification (item 1 of argv) with title "Renaissance Studio"',
                        '-e','end run',f'{job} · {title}'],timeout=8,check=True)
    except (OSError,subprocess.SubprocessError):
        print('Desktop notification unavailable',file=sys.stderr)


class Replay:
    """A fixed workload, one three-minute observation per tick, with a healthy control."""
    names=['Cedar · SFT','Orion · Pre-training','Nova · Fine-tuning','Atlas · Baseline']
    def __init__(self):
        self.watch=Watch()
        self.tick=-1
        self.playing=False
        self.runs=[]
        for i,name in enumerate(self.names):
            job=f'SIM-{i+1}'
            self.watch.toggle(job,True,0)
            self.runs.append(dict(name=name,job=job,source='Synthetic replay',status='running',
                                  allocated=4,train=[],val=[],gpu=[]))
        self.advance(11)

    def advance(self,n=1):
        for _ in range(n):
            if self.tick>=22:
                self.playing=False
                break
            self.tick+=1
            t=self.tick
            for i,r in enumerate(self.runs):
                paused=i==2 and 11<=t<=18
                load=14 if i==1 and 12<=t<=17 else 90
                if i==3 and t==12:
                    load=5
                r.update(gpu=[load+round(5*math.sin(t+k)) for k in range(4)],sampled=t*180,
                         hours=round(t*.2,1),elapsed=t*180)
                if paused:
                    continue
                step=1000+20*len(r['train'])
                loss=1.75+.55*math.exp(-t/8)+.035*math.sin(3*t+i)+.1*i
                if (i==0 and 11<=t<=16) or (i==3 and t==12):
                    loss+=1.2
                r.update(step=step,loss=round(loss,4))
                r['train'].append([step,r['loss']])
                if t%3==0:
                    r['val'].append([step,round(2+.48*math.exp(-t/12)+.1*i,4)])
                    r['val_loss']=r['val'][-1][1]
            self.watch.observe(self.runs,t*180)
        if self.tick==22:
            self.playing=False

    def state(self):
        return dict(self.watch.state(),tick=self.tick,playing=self.playing,canNotify=False)
