"""Jerma985's sounds, all out of his own green screen clips: python tools/import/jerma_sounds.py  (needs numpy, scipy, ffmpeg)
Every line: event, pitch, then the pieces laid over each other: (clip, from, to, starts at, dB)."""
import os,json,subprocess,tempfile,numpy as np
from scipy.io import wavfile
from scipy.signal import resample
D='D:/Jerma Green Screen/Jerma_Green_Screen_%s.mp4'; A='assets/audio/'; R=44100
GH='Getting hit'; F150='Falling down from a 150k feet in the air'; CL='Cliche superhero landing'; S2='Spells 2'; GC='Getting chased'; CS='Chasing someone'; PU='Punching'; S1='Spells 1 and powering up'
FD='Falling down and jumping'; EG='sfx/epic_gamer/'; FF='sfx/freddy_fazbear/'; AE='sfx/ae86/'; RC='sfx/rat_chef/' # Those are all CC0, see index.json.
V=os.path.expanduser('~/Downloads/aaeeoo/')
SIT='https://cdn.freesound.org/previews/383/383207_2247456-hq.mp3' # CC0: "Sitcom Laughter 9x, Small Audience" by Kinoton, freesound.org/s/383207.
clap=(S2,14.37,14.75,0,0)
G1='Getting shot at 1'
L=[('voice/jerma/hurt',1,[(GH,36.62,37.2,0,0)]),('voice/jerma/hurt',1,[(GH,40.17,40.75,0,0)]),('voice/jerma/hurt',1,[(GH,48.47,48.97,0,0)]),('voice/jerma/hurt',1,[(GH,49.57,50.2,0,0)]),
('voice/jerma/hurt',1,[(G1,92.03,92.5,0,0)]),('voice/jerma/hurt',1,[(GH,34.45,34.97,0,0)]),('voice/jerma/hurt',1,[('mmmnn.mp3',0,.64,0,0)]),
('voice/jerma/death',1,[('life_is_pain_i_hate.mp3',0,2.1,0,0)]),('voice/jerma/death',1,[('jerma_rage_noise.mp3',0,.63,0,0)]),
('voice/jerma/kill',1,[('Point around in excitement',67.85,69.05,0,0)]),
('voice/jerma/kill',1,[('byeah.mp3',.08,.58,0,0)]),
('voice/jerma/spawn',1,[('Cartwheels',7.4,8.45,0,0)]),('voice/jerma/taunt',1,[('Running',100.9,102.15,0,0)]),
('sfx/jerma/aa',1,[('aa.mp3',0,.46,0,0)]),('sfx/jerma/ee',1,[('ee.mp3',0,.41,0,0)]),('sfx/jerma/oo',1,[('oo.mp3',0,.46,0,0)]),
('sfx/jerma/coffee',1,[('coffee_cheetos_chicken.mp3',.04,.63,0,0)]),('sfx/jerma/cheetos',1,[('coffee_cheetos_chicken.mp3',.63,1.24,0,0)]),('sfx/jerma/chicken',1,[('coffee_cheetos_chicken.mp3',1.245,2.13,0,0)]),('sfx/jerma/blood',1,[('theres_blood_in_the_box.mp3',.2,1.78,0,0)]), # Given by the owner in Downloads/aaeeoo.
('sfx/jerma/gas',1,[('gas.mp3',0,.46,0,0)]),('sfx/jerma/hiss',1,[('sfx/cyborg/overheat_1.ogg',0,1.6,0,0)]),
('sfx/jerma/grunt',1,[(G1,91.5,91.9,0,0)]),('sfx/jerma/grunt',1,[(G1,93.87,94.25,0,0)]),('sfx/jerma/grunt',1,[(GH,14.0,14.38,0,0)]),('sfx/jerma/grunt',1,[('urae.mp3',0,.3,0,0)]),('sfx/jerma/grunt',1,[('eeeuuu.mp3',0,.36,0,0)]),
('sfx/jerma/jungle',1,[('audio_jungle.mp3',0,.66,0,0)]),('sfx/jerma/byeah',1,[('byeah.mp3',.08,.58,0,0)]),
('sfx/jerma/hup',1.08,[(G1,91.5,91.9,0,0)]),('sfx/jerma/hup',1.1,[(G1,93.87,94.25,0,0)]),('sfx/jerma/hup',1.05,[(GH,14.0,14.38,0,0)]),
('sfx/jerma/cough',1,[(G1,77.15,77.55,0,0)]),('sfx/jerma/cough',1,[(G1,78.75,79.2,0,0)]),
('sfx/jerma/power',1,[(S1,72.32,75.5,0,0)]),
('sfx/jerma/crowd',1,[(GC,33.1,36.0,0,0),(GC,37.6,39.6,.5,0),(F150,33.88,36.2,.9,-3),(CS,55.4,56.75,.2,-2),(F150,39.72,42.5,.3,-4)]),
('sfx/jerma/smack',1.12,[clap]),('sfx/jerma/smack',1.0,[clap]),('sfx/jerma/smack',1.25,[clap]),
('sfx/jerma/wallop',.78,[clap,(PU,31.33,31.42,.01,0)]),('sfx/jerma/wallop',.7,[clap,(PU,31.33,31.42,.02,0)]),
('sfx/jerma/splat',.55,[clap]),
('sfx/jerma/peep',1,[('peep_the_horror.mp3',.06,1.37,0,0)]),
('sfx/jerma/laugh',1,[(SIT,.45,2.75,0,0)]),('sfx/jerma/laugh',1,[(SIT,10.95,13.15,0,0)]),('sfx/jerma/laugh',1,[(SIT,15.25,17.45,0,0)]),
('sfx/jerma/lid',.8,[clap]),
('sfx/jerma/sip',1,[(EG+'gulp_1.ogg',0,.4,0,0),(EG+'gulp_2.ogg',0,.5,.42,0)]),
('sfx/jerma/munch',1,[(EG+'crunch_1.ogg',0,.4,0,0),(EG+'crunch_3.ogg',0,.4,.33,-2),(EG+'crunch_5.ogg',0,.4,.62,-3)]),
('sfx/jerma/gush',.62,[(FF+'splat_1.ogg',0,.41,0,0),(AE+'splat_2.ogg',0,.43,.1,0),(RC+'splat_1.ogg',0,.57,.03,0),(AE+'splat_3.ogg',0,.24,.36,-4),(AE+'splat_1.ogg',0,.34,.48,-6)]),
('sfx/jerma/squelch',.5,[(RC+'splat_2.ogg',0,.58,0,0),(AE+'splat_1.ogg',0,.34,.3,-2),(RC+'splat_3.ogg',0,.6,.5,0),(FF+'splat_2.ogg',0,.36,.85,-3),(RC+'splat_1.ogg',0,.57,1.05,-1),(AE+'splat_3.ogg',0,.24,1.35,-2)])]
def get(t,a,b):
    if t.startswith('sfx/'): p=subprocess.run(['ffmpeg','-v','error','-ss',str(a),'-t',str(round(b-a,3)),'-i',A+t,'-ac','1','-ar',str(R),'-f','f32le','-'],stdout=subprocess.PIPE); x=np.frombuffer(p.stdout,np.float32); return x/np.abs(x).max()
    p=subprocess.run(['ffmpeg','-v','error','-ss',str(a),'-t',str(round(b-a,3)),'-i',t if t==SIT else V+t if t.endswith('.mp3') else D%t,'-vn','-ac','1','-ar',str(R),'-f','f32le','-'],stdout=subprocess.PIPE); x=np.frombuffer(p.stdout,np.float32).copy()
    n=min(110,len(x)//4); m=min(2600,len(x)//3); x[:n]*=np.linspace(0,1,n); x[-m:]*=np.linspace(1,0,m)**1.5; return x/np.abs(x).max()
def even(x,to):
    e=np.sqrt(np.convolve(x*x,np.ones(2205)/2205,'same')); r=np.sqrt((e[e>e.max()*.25]**2).mean()); x=x*10**(to/20)/r; return np.tanh(x/.95)*.95
I=json.load(open(A+'index.json',encoding='utf8'))
for k in [k for k in I if '/jerma/' in k]: del I[k]
T=tempfile.mkdtemp()
for ev,pitch,parts in L:
    y=[]; 
    for t,a,b,at,db in parts: x=get(t,a,b)*10**(db/20); y.append((int(at*R),x))
    o=np.zeros(max(s+len(x) for s,x in y)); 
    for s,x in y: o[s:s+len(x)]+=x
    if pitch!=1: o=resample(o,int(len(o)/pitch))
    o=even(o,-23 if '/hup' in ev else -15 if 'voice' in ev or 'crowd' in ev else -14)
    e=I.setdefault(ev,{'files':[],'about':'','secs':[]}); f=f"{ev}_{len(e['files'])+1}.ogg"; os.makedirs(os.path.dirname(A+f),exist_ok=True)
    wavfile.write(T+'/a.wav',R,(o*32767).astype(np.int16)); subprocess.run(['ffmpeg','-v','error','-y','-i',T+'/a.wav','-c:a','libvorbis','-q:a','5',A+f],check=True)
    e['files'].append(f); e['secs'].append(round(len(o)/R,2)); c=sorted({p[0] for p in parts}|set(e.get('_',[]))); e['_']=c; own=[q for q in c if q[:4]!='sfx/' and q!=SIT]
    e['about']='; '.join((['Jerma985, "Jerma Green Screen": '+', '.join(f'"{q}"' for q in own)] if own else [])+(['freesound.org CC0, layered: '+', '.join(q[4:-4] for q in c if q not in own)] if len(own)<len(c) else []))
I['sfx/jerma/laugh']['about']='freesound.org (CC0) 383207 "Sitcom Laughter 9x, Small Audience" by Kinoton'
for k in I: I[k].pop('_',None)
open(A+'index.json','w',encoding='utf8',newline='\n').write('{\n'+',\n'.join(f'  {json.dumps(k)}: {json.dumps(v,ensure_ascii=False)}' for k,v in I.items())+'\n}\n')
