"""Read the current user's Slurm accounting and numeric training measurements."""
import json
import math
import re
import shlex
import subprocess
import time


def remote(command):
    opts=['ssh','-o','BatchMode=yes','-o','ConnectTimeout=6','-o','StrictHostKeyChecking=yes']
    subprocess.run(opts+['-O','check','berzelius'],capture_output=True,check=True,timeout=4)
    return subprocess.run(opts+['berzelius',command],capture_output=True,text=True,
                          check=True,timeout=20).stdout


def sample(job):
    if not re.fullmatch('[0-9]+',job):
        raise ValueError('Invalid job')
    data=remote('srun --jobid='+job+' --overlap --exact --immediate=3 --nodes=1 --ntasks=1 '
                '--cpus-per-task=1 --export=NONE /usr/bin/nvidia-smi '
                '--query-gpu=index,utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits')
    values=[list(map(int,line.split(','))) for line in data.splitlines() if re.fullmatch(r'\d+, *\d+, *\d+, *\d+',line)]
    if not values:
        raise ValueError('No measurements available')
    return dict(gpu=[row[1] for row in values],vram=[row[2:] for row in values],sampled=int(time.time()))


def archive(root):
    if not root:
        return []
    curves=json.loads((root/'curves/berzelius_curves.json').read_text())
    out=[]
    for path in sorted((root/'runs').glob('*/run.json')):
        card=json.loads(path.read_text())
        if 'berzelius' not in card.get('hardware','').lower() or not card.get('train_loss_curve'):
            continue
        name=card['run_id']
        train=card['train_loss_curve']
        val=curves.get(name,[])
        out.append(dict(name=name,status='archived',job=str(card.get('slurm_job_id','')),
                        source='Runs archive',train=train,val=val,stage=card.get('stage'),
                        loss=train[-1][1],val_loss=val[-1][1] if val else None,step=train[-1][0],
                        hours=card.get('gpu_hours'),allocated=card.get('gpu_count'),date=card.get('date')))
    return sorted(out,key=lambda r:(bool(r['val']),r['date']),reverse=True)


def parse_log(run,text):
    train,val,reward,kl={},{},{},{}
    for line in text.splitlines():
        m=re.match(r'\[(GRPO |Val FINAL |Val )?[Ss]tep[ =]+(\d+)',line)
        if not m:
            continue
        step=int(m[2])
        for key,value in re.findall(r'\b(ce|loss|exact_val_nll|r|kl)=\s*([-+.\deE]+)',line):
            try:
                v=float(value)
            except ValueError:
                continue
            if math.isfinite(v):
                if m[1]=='Val FINAL ':
                    run['final_nll']=v
                else:
                    {'ce':train,'loss':train,'exact_val_nll':val,'r':reward,'kl':kl}[key][step]=v
    for target,points,latest in [('train',train,'loss'),('val',val,'val_loss'),('reward',reward,'reward_value'),('kl',kl,'kl_value')]:
        if points:
            run[target]=sorted(points.items())[-480:]
            run[latest]=points[max(points)]
            run['step']=max(run.get('step',0),max(points))


def collect(ids=None):
    if ids and not all(re.fullmatch('[0-9]+',job) for job in ids):
        raise ValueError('Invalid Slurm job')
    window='-j '+','.join(ids) if ids else '-S now-2days'
    text=remote('sacct -u "$USER" -nPX '+window+' -o JobID,JobName,State,ElapsedRaw,AllocTRES,NodeList,StdOut,Account')
    runs=[]
    paths={}
    for line in text.splitlines():
        fields=line.split('|')
        if len(fields)!=8:
            continue
        job,name,status,elapsed,tres,node,path,account=fields
        if not job.isdigit() or not elapsed.isdigit():
            continue
        count=re.search(r'(?:^|,)gres/gpu=(\d+)',tres)
        if not count:
            continue
        n=int(count[1])
        runs.append(dict(name=name+' · '+job,job=job,status=status.lower().split()[0],
                         train=[],val=[],source='Berzelius',allocated=n,node=node,account=account,
                         hours=round(int(elapsed)*n/3600,3),elapsed=int(elapsed)))
        path=path.replace('%x',name).replace('%j',job)
        if re.fullmatch(r'/proj/[\w.-]+/users/[\w.-]+/experiments/[\w./-]+-'+job+r'\.out',path) and '..' not in path:
            paths[job]=shlex.quote(path)
    runs.sort(key=lambda r:(r['status']=='running',int(r['job'])),reverse=True)
    # Restrict output to owned, regular log files and numeric training lines.
    commands=[]
    selected={}
    for r in (runs if ids else runs[:20]):
        job=r['job']
        if job not in paths:
            continue
        p=paths[job]
        selected[job]=r
        commands.append(f"echo JOB{job}; if [ -f {p} ] && [ -O {p} ] && [ ! -L {p} ]; then "
                        f"tail -c 262144 {p} | tr '\\r' '\\n' | grep -E '^\\[(GRPO |Val FINAL |Val )?[Ss]tep[ =]+[0-9]' "
                        "| cut -c1-220 | tail -480; fi")
    if commands:
        logs=remote('; '.join(commands)+'; true')
        for chunk in re.split(r'(?m)^JOB(?=\d+$)',logs):
            job,_,body=chunk.partition('\n')
            if job in selected:
                parse_log(selected[job],body)
    return runs if ids else runs[:80]


def allocation(text):
    import datetime
    def date(s):
        try:
            return datetime.datetime.fromisoformat(s)
        except ValueError:
            return None
    head,_,queue=text.partition('\nQUEUE\n')
    user,stamp,*lines=head.splitlines()
    result={'jobs':[],'user':user}
    for line in lines:
        fields=line.split()
        if 'Slurm account:' in line:
            result['account']=fields[-1]
        elif 'Current core time allocation:' in line:
            result['limit']=float(fields[-2])
        elif fields and fields[0] in ('Total:',user):
            result['used' if fields[0]=='Total:' else 'mine']=float(fields[-1])
    for line in queue.splitlines():
        parts=line.split('|')
        if len(parts)!=8:
            continue
        job,owner,state,submitted,start,left,reason,name=parts
        end=stamp if state=='PENDING' else start
        wait=max(0,int((date(end)-date(submitted)).total_seconds())) if date(end) and date(submitted) else None
        result['jobs'].append(dict(job=job,owner=owner,state=state,wait=wait,start=start,left=left,
                                   reason=reason,name=name))
    return result


def overview(account):
    if not re.fullmatch(r'berzelius-[0-9]+-[0-9]+',account):
        raise ValueError('Expected Berzelius account')
    # Some versions of projinfo fail on exit after printing a complete report.
    return allocation(remote('id -un; date +%FT%T; projinfo '+account+
        ' 2>/dev/null | grep -E "Slurm account:|Current core time allocation:|^ +Total:|^ +$USER "; '
        'echo QUEUE; squeue -A '+account+' -h -o "%i|%u|%T|%V|%S|%L|%R|%j"'))


def login():
    import sys
    if sys.platform=='darwin':
        subprocess.run(['osascript','-e','tell application "Terminal" to activate','-e',
                        'tell application "Terminal" to do script "ssh -fN berzelius"'],check=True,timeout=12)
    elif sys.platform.startswith('linux'):
        subprocess.Popen(['x-terminal-emulator','-e','ssh','-fN','berzelius'])
    else:
        raise ValueError('Run ssh -fN berzelius in your terminal')


def pressure(text):
    """Only anonymous node counts and submit/start times are queried."""
    import datetime
    import statistics
    now,_,text=text.partition('\n')
    nodes,marker,rows=text.partition('QUEUE\n')
    stamp=datetime.datetime.fromisoformat(now)
    def count(s):
        return sum(int(v) for v in re.findall(r'(?:^|,)gpu:(?:[\w.-]+:)?(\d+)(?=\(|,|$)',s,re.I))
    layout=[]
    seen=set()
    total=busy=blocked=0
    unknown=False
    for line in nodes.splitlines():
        p=line.split()
        if len(p)<4 or p[0] in seen:
            continue
        node,state,config,used=p[:4]
        n=count(config)
        if not n:
            continue
        seen.add(node)
        alloc=count(used)
        if alloc>n or (not alloc and 'gpu:' not in used.lower() and not state.lower().startswith('idle')):
            unknown=True
        total+=n
        busy+=alloc
        available=state.lower().rstrip('+') in ('idle','mix','alloc','allocated','mixed')
        if not available:
            blocked+=n-alloc
        layout.append([n,alloc,available])
    result={}
    if total and not unknown:
        result.update(total=total,busy=busy,blocked=blocked,free=total-busy-blocked,nodes=len(seen),layout=layout)
    if marker:
        from collections import Counter
        reasons=Counter()
        rows,history,starts=rows.partition('STARTS\n')
        if history:
            recent=[]
            for record in starts.splitlines():
                try:
                    submitted,start=map(datetime.datetime.fromisoformat,record.strip().split('|'))
                    if submitted<=start<=stamp and stamp-start<datetime.timedelta(days=1):
                        recent.append(int((start-submitted).total_seconds()))
                except ValueError:
                    continue
            if recent:
                recent.sort()
                result['starts']=dict(count=len(recent),average=round(statistics.mean(recent)),
                    median=round(statistics.median(recent)),p90=recent[(9*len(recent)-1)//10],
                    buckets=[sum(lo<=v<hi for v in recent) for lo,hi in
                             zip([0,300,1800,3600,14400,86400],[300,1800,3600,14400,86400,float('inf')])])
        waits={'PENDING':[],'RUNNING':[]}
        sizes=dict.fromkeys(waits,0)
        for line in rows.splitlines():
            p=line.strip().split('|')
            if len(p) not in (3,4) or p[0] not in waits:
                continue
            status,submitted,start=p[:3]
            if status=='PENDING' and len(p)==4:
                reasons[p[3] if p[3] in ('Priority','Resources','Dependency','JobArrayTaskLimit','JobHeldUser','AssocGrpGRESRunMinutes') else 'Other']+=1
            sizes[status]+=1
            try:
                begin=datetime.datetime.fromisoformat(submitted)
                end=stamp if status=='PENDING' else datetime.datetime.fromisoformat(start)
                if begin<=end<=stamp:
                    waits[status].append(int((end-begin).total_seconds()))
            except ValueError:
                continue
        for status,times in waits.items():
            result[status.lower()]=dict(count=sizes[status],samples=len(times),
                average=round(statistics.mean(times)) if times else None,
                median=round(statistics.median(times)) if times else None)
        if reasons:
            result['reasons']=dict(reasons.most_common())
    return result


def load_summary():
    # Keep identity, names and command lines out of the cluster-wide query.
    command=('date +%FT%T; sinfo -N -h -p berzelius-hopper '
             '-O "NodeList:64 ,StateCompact:24 ,Gres:180 ,GresUsed:256 " && '
             'echo QUEUE && squeue -r -h -p berzelius-hopper -t PD,R -o "%T|%V|%S|%r"')
    data=remote(command)
    try:
        # Only timestamps, including completed tasks that started in the last day.
        data+='\nSTARTS\n'+remote('sacct -aXnP -S now-1day -r berzelius-hopper -o Submit,Start')
    except (OSError,subprocess.SubprocessError):
        pass
    return pressure(data)


def synthetic_summary(tick):
    import datetime
    stamp=datetime.datetime(2026,1,1,12)
    text=[stamp.isoformat()]
    for i in range(24):
        used=8 if i<17 else ((i+tick)%7 if i<23 else 0)
        state='alloc' if used==8 else 'drain' if i==23 else 'mix' if used else 'idle'
        text.append(f'sim{i} {state} gpu:h200:8(S:0-1) gpu:h200:{used}(IDX:N/A)')
    text.append('QUEUE')
    for i in range(52+tick%5):
        running=i<37
        start=stamp-datetime.timedelta(minutes=17*i) if running else stamp
        submit=start-datetime.timedelta(minutes=3+(i*17+tick)%98 if running else 5+(i*23+tick)%180)
        text.append(f'{"RUNNING" if running else "PENDING"}|{submit.isoformat()}|{start.isoformat() if running else "Unknown"}')
        text[-1]+='|'+('None' if running else ['Priority','Resources','Dependency','JobArrayTaskLimit'][i%4])
    text.append('STARTS')
    for i in range(168):
        start=stamp-datetime.timedelta(minutes=8*i)
        wait=int(90+18000*((i*43)%169/169)**3)
        text.append(f'{(start-datetime.timedelta(seconds=wait)).isoformat()}|{start.isoformat()}')
    return pressure('\n'.join(text))
