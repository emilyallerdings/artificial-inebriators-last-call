"""The new kit of the 360 noscoper: python tools/import/trickshot_sounds.py  (needs numpy and ffmpeg)
Nothing here is ripped from the games it nods at. Every sound is cut and layered out of recordings the game has already, plus tones and
noise made here. L: event -> list of versions, each a list of layers; a layer is (sound, gain in dB, start in s)."""
import json,os,subprocess,tempfile,wave
import numpy as np
A='assets/audio/';R=44100;rng=np.random.default_rng(360);used={}
def get(f,a=0,b=9,pitch=1.0,lo=0,hi=0,out=.02,into=.001):
    raw=subprocess.run(['ffmpeg','-v','error','-i',A+'sfx/'+f+'.ogg','-ac','1','-ar',str(R),'-f','f32le','-'],stdout=subprocess.PIPE).stdout
    x=np.frombuffer(raw,np.float32).astype(float)[int(a*R):int(b*R)]
    if pitch!=1: x=np.interp(np.arange(0,len(x)-1,pitch),np.arange(len(x)),x)
    used.setdefault(now[0],set()).add(f); return edge(cut(x/np.abs(x).max(),lo,hi),into,out)
def edge(x,into,out):
    n,m=int(into*R),int(out*R); x=x.copy()
    if n: x[:n]*=np.linspace(0,1,n)
    if m: m=min(m,len(x)); x[-m:]*=np.linspace(1,0,m)**1.6
    return x
def cut(x,lo=0,hi=0): # Soft filter: nothing below lo, nothing above hi.
    if not lo and not hi: return x
    F=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/R)
    if lo: F*=1/(1+(lo/np.maximum(f,1))**4)
    if hi: F*=1/(1+(f/hi)**4)
    return np.fft.irfft(F,len(x))
def t(s): return np.arange(int(s*R))/R
def noise(s,lo=0,hi=0): x=cut(rng.standard_normal(int(s*R)),lo,hi); return x/np.abs(x).max()
def sweep(f): return np.sin(2*np.pi*np.cumsum(f)/R)
def mix(*parts):
    parts=[(x*10**(db/20),int(at*R)) for x,db,at in parts]; o=np.zeros(max(len(x)+s for x,s in parts))
    for x,s in parts: o[s:s+len(x)]+=x
    return o
def loop(x,s): # Seamless: the tail is faded into the head.
    n=int(s*R);m=len(x)-n;o=x[:n].copy();k=np.linspace(0,1,m);o[:m]=o[:m]*np.sqrt(k)+x[n:n+m]*np.sqrt(1-k);return o
now=['']
def scorpion(i): return mix((get(f'frank/pistol_{i}',0,.2,1.42,220,0,.09),0,0),(get(f'cyborg/fire_{i%3+1}',0,.12,1.9,900,0,.06),-9,.004),(noise(.05,1800)*np.exp(-t(.05)*90),-6,0))[:int(.17*R)]
def horn(n): # Hits of the same horn, closer and closer together, the last one held.
    at,p=0,[]
    while at<n: p.append((get('trickshot/airhorn_1',0,.13,1,0,0,.03),0,at)); at+=.17 if len(p)%4 else .26
    return mix(*p,(get('trickshot/airhorn_2',0,1.2,1,0,0,.4),0,at))
def crowd(p): return edge(mix((get('zangief/crowd_1',.1,3.9,p,0,0,.9),0,0),(get('zangief/crowd_1',.6,3.9,p*.82,0,0,.9),-2,.05),(get('zangief/crowd_1',.3,3.6,p*1.19,300,0,.9),-4,.1),(get('jerma/crowd_1',0,3.2,p*1.08,0,0,.8),-3,.12)),.02,1.0)
def song(): # Eight bits, our own tune: up and down a pentatonic scale over a hopping bass.
    beat=.105;o=np.zeros(int(3.9*R));sq=lambda f,s,d:np.sign(np.sin(2*np.pi*f*t(s))+d)*np.exp(-t(s)*5)
    for i,k in enumerate([0,4,7,12,9,7,4,7, 2,5,9,14,12,9,5,9, 0,4,7,12,16,12,7,12, 14,12,9,7,9,12,16,19]):
        x=sq(659.3*2**(k/12),beat*1.3,.35)*.5;s=int(i*beat*R);o[s:s+len(x)]+=x
        if i%2==0:
            x=sq(164.8*2**([0,0,2,2,0,0,5,7][i//4]/12)*(2 if i%4 else 1),beat*1.8,0)*.45;o[s:s+len(x)]+=x
    return edge(cut(o,80,9000),.002,.35)
def rotor(): # Four blades: a thump and a slap of air for each, under the whine of the turbine.
    s=2.4;w=np.zeros(int((s+.4)*R));T=t(.11)
    thump=np.sin(2*np.pi*58*T)*np.exp(-T*38)
    for i in range(int((s+.3)*12.5)):
        a=int(i/12.5*R);x=thump*(1 if i%4 else 1.25)+noise(.11,140,1500)*np.exp(-((T-.02)/.018)**2)*.75;w[a:a+len(x)]+=x[:len(w)-a]
    return loop(mix((w,0,0),(get('cyborg/jet_loop_1',0,2.8,1.25,700,5000,0,0)[:len(w)],-17,0),(sweep(np.full(len(w),870.0))*.5+sweep(np.full(len(w),1313.0))*.3,-31,0)),s)
def chopper_gun(i): return mix((get(f'cyborg/blast_{i}',0,.5,1.75,0,0,.3),0,0),(get(f'frank/pistol_{i}',0,.3,.6,0,5000,.15),-2,0),(sweep(np.linspace(130,45,int(.2*R)))*np.exp(-t(.2)*16),-1,0))
def rc(): T=t(1.3);f=1+.004*np.sin(2*np.pi*20*T);p=2*np.pi*np.cumsum(236*f)/R;return loop(sum(np.sin(p*k)/k**.8 for k in (1,2,3,4,6,9))*.3+noise(1.3,1500,7000)*.35*(.7+.3*np.sin(p/6)),1.0)
def zap(i): return mix((get(f'epic_gamer/zap_{i}',0,.3,.62,0,0,.12),0,0),(get(f'frank/laser_hit_{i}',0,.4,.8,0,0,.2),-2,.02),(get('dedede/storm_1',.2*i,.2*i+.9,1.1,300,0,.6),-5,.03),(sweep(np.linspace(1900,70,int(.32*R)))*np.exp(-t(.32)*9),-6,0),(get('cyborg/blast_2',0,.7,.9,0,900,.5),-5,0))
def inbound(s,top): # Comes down on them: a scream that sinks and swells.
    n=int(s*R);k=np.linspace(0,1,n);return edge((sweep(np.linspace(top,top*.42,n))*.3+sweep(np.linspace(top*1.49,top*.6,n))*.14+noise(s,500,3800)*.8)*(.06+.94*k**2.6),.05,.05)
def beep(f,s): return edge(np.sin(2*np.pi*f*t(s))*.8+np.sin(4*np.pi*f*t(s))*.2,.003,.01)
L={'scorpion':[lambda i=i:scorpion(i) for i in (1,2,3,4)],
'clip_out':[lambda:mix((get('trickshot/bolt_back_1',pitch=1.25),0,0),(get('cyborg/pull_1',0,.2,1.7,900),-9,.03))],
'clip_in':[lambda:mix((get('ae86/latch_1',pitch=1.5),0,0),(get('trickshot/bolt_forward_1',pitch=1.3),0,.12))],
'scope':[lambda:mix((noise(.22,500,3200)*np.sin(np.pi*t(.22)/.22)**2,-8,0),(get('trickshot/bolt_back_1',0,.08,1.9,1200),-4,.12))],
'airhorns':[lambda:horn(1.0)],'airhorns_long':[lambda:horn(3.1)],
'crowd':[lambda:crowd(1.0),lambda:crowd(1.07)],'cat':[song],
'm16_out':[lambda:mix((noise(.18,400,2600)*np.sin(np.pi*t(.18)/.18)**2,-8,0),(get('ae86/latch_1',pitch=1.1),0,.2),(get('trickshot/bolt_back_1',pitch=.95),0,.46),(get('trickshot/bolt_forward_1',pitch=.95),0,.66))],
'crate':[lambda:mix((get('ae86/boot_1',0,.5,.8),0,0),(get('ae86/latch_1',pitch=.8),-3,.16),(get('cyborg/pull_1',pitch=.7),-6,.2))],
'streak':[lambda:mix(*[(beep(f,.09),0,i*.1) for i,f in enumerate((880,1109,1319,1760))])],
'sentry_up':[lambda:mix((get('cyborg/servo_1',pitch=.9),0,0),(get('cyborg/servo_3',pitch=1.1),0,.3),(beep(1480,.07),-10,.72),(beep(1480,.07),-10,.86))],
'sentry_sees':[lambda:mix((beep(1760,.06),0,0),(beep(1760,.06),0,.1),(get('cyborg/servo_2',0,.3,1.3),-3,.05))],
'sentry_shot':[lambda i=i:mix((get(f'frank/pistol_{i}',0,.3,.86,0,0,.16),0,0),(get(f'cyborg/fire_{i}',0,.25,1.1,0,0,.12),-5,0)) for i in (1,2,3)],
'missile':[lambda:loop(mix((get('cyborg/jet_loop_1',0,2.9,1.0,0,0,0,0),0,0),(noise(2.8,900,6000),-10,0)),2.4)],
'chopper':[rotor],'chopper_gun':[lambda i=i:chopper_gun(i) for i in (1,2,3)],
'rc':[rc],'rc_beep':[lambda:mix((beep(2350,.05),0,0),(beep(2350,.05),0,.09),(beep(3130,.09),0,.18))],
'wonder':[lambda i=i:zap(i) for i in (1,2,3)],
'wonder_up':[lambda:mix((sweep(70+1500*t(1.0)**2)*.5*t(1.0),-6,0),(get('dedede/storm_1',.2,1.2,1.3,400,0,.3),-4,0),(get('ae86/latch_1',pitch=.7),0,.05),(get('trickshot/bolt_forward_1',pitch=.7),0,.8))],
'inbound':[lambda:inbound(3.0,2300)]}
QUIET={'clip_out':-20,'clip_in':-19,'scope':-22,'scorpion':-16,'rc':-21,'chopper':-14,'missile':-18,'sentry_up':-18,'crate':-17,'streak':-20,'rc_beep':-20,'sentry_sees':-20,'cat':-20}
I=json.load(open(A+'index.json',encoding='utf8'));T=tempfile.mkdtemp()
for ev,versions in L.items():
    now[0]=ev;key='sfx/trickshot/'+ev;e={'files':[],'about':'','secs':[]}
    for i,make in enumerate(versions):
        x=make();x=x/np.abs(x).max();env=np.sqrt(np.convolve(x*x,np.ones(2205)/2205,'same'));x*=10**(QUIET.get(ev,-14)/20)/np.sqrt((env[env>env.max()*.25]**2).mean());x=np.tanh(x/.95)*.95
        f=f'{key}_{i+1}.ogg'
        with wave.open(T+'/a.wav','wb') as w: w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((x*32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg','-v','error','-y','-i',T+'/a.wav','-c:a','libvorbis','-q:a','5',A+f],check=True)
        e['files'].append(f);e['secs'].append(round(len(x)/R,2))
    e['about']='made in tools/import/trickshot_sounds.py'+(', layered out of '+', '.join(sorted(used[ev])) if ev in used else ' from tones and noise');I[key]=e
    print(key,e['secs'],round(float(np.sqrt((x**2).mean())),3))
open(A+'index.json','w',encoding='utf8',newline='\n').write('{\n'+',\n'.join(f'  {json.dumps(k)}: {json.dumps(v,ensure_ascii=False)}' for k,v in I.items())+'\n}\n')
