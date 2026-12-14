"""Render the new local radio transmissions and extract a 30 Hz mouth control track."""
from pathlib import Path
import subprocess, numpy as np
from scipy.signal import butter,sosfilt
from scipy.io import wavfile
R=22050
rng=np.random.default_rng(917)
root=Path(__file__).resolve().parents[1]
tmp=root/'.cache/look'
out=root/'assets/Sounds';out.mkdir(exist_ok=True)
def time(d):return np.arange(round(d*R))/R
def filt(x,fr,typ='lowpass'):
    return sosfilt(butter(3,fr,typ,fs=R,output='sos'),x)
def noise(t,f):
    x=filt(rng.normal(size=len(t)),f)
    return x/(np.std(x)+1e-6)
def sine(f,t):return np.sin(2*np.pi*f*t)
def unit(x):return x/max(abs(x).max(),.001)
def write(key,x):
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(R),'-ac','1' if x.ndim==1 else '2','-i','pipe:0','-c:a','libvorbis','-q:a','6',str(out/(key+'.ogg'))],input=x.astype('<f4').tobytes(),check=True)
import json
from scipy.signal import resample_poly
from scipy.ndimage import gaussian_filter1d
chapters=json.loads((root/'art/echoes.json').read_text(encoding='utf8'))
def knock(n):
    t=time(.36 if n==1 else .97)
    return (sine(596/n,t)*.61+sine(910/n,t)*.381+sine(1423/n,t)*.156+noise(t,3941)*.12)*np.exp(-t*13/n**1.62)*.76
write("Short",knock(1));write("Long",knock(2))
data=[]
for j,segment in enumerate(chapters):
    mix=np.zeros(R*42)
    v=1.14 if j==0 else .593
    timeline=[]
    def add(t,x):
        a=round(t*R);mix[a:a+len(x)]+=x
    if j==0:
        for q,k in zip([.142,.429,.762],[1,1,2]):add(q,knock(k)*.88)
    for i,(a,text,act) in enumerate(segment):
        sr,y=wavfile.read(tmp/f'Line{j*4+i}.wav')
        freq=round(sr*(1.053 if a==0 else .938))
        x=resample_poly(y.astype(float),R,freq)
        idx=np.where(abs(x)>abs(x).max()*.011)[0];x=unit(x[max(0,idx[0]-770):idx[-1]+1467])
        x=filt(filt(x,103 if a==0 else 238,'highpass'),8100 if a==0 else 4183)
        x=.72*np.tanh(unit(x)*(2.106 if a==0 else 2.28))
        if a==1:
            x+=.013*noise(time(len(x)/R),3260)
            add(v+.061,x*.125)
        add(v,x)
        add(v+.102,x*.073)
        hop=R//30
        def env(xx):
            pad=np.pad(xx,(0,hop-len(xx)%hop))
            return np.sqrt((pad.reshape(-1,hop)**2).mean(axis=1))
        e=gaussian_filter1d(env(x),.66)
        lo=gaussian_filter1d(env(filt(x,560)),.8)
        energy=np.clip((e-.014)/max(.06,np.quantile(e,.936)),0,1)
        rounded=np.clip((lo/(e+.01)-.38)*1.47,0,1)*energy
        pack=lambda f:''.join(str(int(round(z*9))) for z in f)
        timeline.append('{'+f'{a},"{text}","{act}",{v:.4f},{v+len(x)/R:.4f},"{pack(energy)}","{pack(rounded)}"'+'}')
        v+=len(x)/R+(.68 if act in ['weak','shock','ask'] else .494)
    duration=np.ceil((v+.994)*24)/24
    t=time(duration)
    amb=np.zeros_like(t)
    for i,f in enumerate([[146.83,220,293.66,329.63],[174.61,220,349.23,440],[130.81,196,261.63,392],[164.81,246.94,329.63,392],[146.83,220,369.99,440],[130.81,196,329.63,440]][j]):
        amb+=.044*(sine(f,t)+.69*sine(f+.34,t))*np.sin(np.pi*t/duration)**.83
        t0=t-(.153+i*.293)
        amb+=.068*sine(f*2,t0)*np.exp(-np.maximum(0,t0)*.95)*(t0>0)
    scene=mix[:len(t)]+amb+noise(t,260)*.014
    scene*=np.minimum(1,t*12)*np.minimum(1,(duration-t)*2.1)
    write('Talk'+str(j+1),np.tanh(scene*1.19))
    data.append('{duration=%.7f,lines={'%duration+',\n'.join(timeline)+'}}')
    print(j+1,duration)
(root/'scripts/lines.lua').write_text("return {\n"+",\n".join(data)+"\n}\n",encoding='utf8')
