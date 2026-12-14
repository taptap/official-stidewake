"""Original 80 bpm score and narrowband emergency radio. Run radio.ps1 first."""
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
def place(dst,t,x,gain=1):
    a=int(t*R);b=min(len(dst),a+len(x));dst[a:b]+=x[:b-a]*gain
def bell(hz,decay):
    t=time(decay*5)
    return (sine(hz,t)+.26*sine(hz*2.01,t)+.16*sine(hz*4.03,t))*np.exp(-t/decay)*np.minimum(1,t*220)
def voices(i):
    r,x=wavfile.read(tmp/('r%d.wav'%i));assert r==R
    x=unit(x.astype(float))
    x=x[:np.where(abs(x)>.012)[0][-1]+1600]
    t=np.arange(len(x))/R
    x=filt(np.tanh(x*3.1),[310,3400],'bandpass')*(.9+.1*sine(12,t))
    x+=noise(t,4100)*.013
    x[:1500]+=rng.normal(size=1500)*np.linspace(.12,.01,1500)
    x[-400:]*=np.linspace(1,0,400)
    x[3100:]+=.14*x[:-3100].copy()
    place(x,.01,bell(1174,.038),.18)
    if i>=6:write('rx%d'%i,unit(x)*.89)
    return unit(x)
def pad(hz,sec):
    t=time(sec)
    env=np.minimum(1,t*1.8)*np.minimum(1,(sec-t)*.66)
    x=np.zeros(len(t))
    for k in range(1,8):
        x+=sum(sine(k*hz*f,t+np.sin(t*.8+k)*.00037) for f in [.997,1.002,1.0])*(.58**k)
    return unit(x)*env
def impact():
    t=time(4)
    return (np.sin(2*np.pi*(t*44-3.6*np.exp(-t*27)))+.27*noise(t,500))*np.exp(-2.2*t)
def swash(length):
    t=time(length)
    return (noise(t,490)*.48+noise(t,5200)*.28)*(.5+np.sin(t*.84)*.23+np.sin(t*1.64)*.1)
vo=[voices(i) for i in range(12)]
print([round(len(v)/R,1) for v in vo])
def score(film):
    sec=40 if film else 72
    t=time(sec);x=np.zeros(len(t))
    for j in range(6 if film else 12):
        pos=j*6
        tones=[[38,45,53,60,64],[34,41,50,57,60],[29,36,48,57,64],[36,43,50,55,64],[34,41,50,57,65],[38,45,53,60,64]][j%6]
        if film:place(x,pos,impact(),.54)
        for i,n in enumerate(tones):
            hz=440*2**((n-69)/12)
            place(x,pos+.087*i,pad(hz,8.25),[.34,.2,.13,.14,.11][i])
        for k in range(16):
            n=tones[[2,4,3,4,2,3,1,3][k%8]]
            if (j>1 and film) or k%4==0:
                place(x,pos+k*.375,bell(440*2**((n-57)/12),.85),.12 if k%4==0 else .063)
            if j>2 and film and k%4==0:place(x,pos+k*.375,impact(),.26)
        if film:
            y=time(2.8);place(x,pos+3.2,noise(y,2400)*np.exp((y-2.8)*1.8),.13)
    x+=swash(sec)*.12
    if film:
        place(x,36,impact(),.78);place(x,36,bell(587.33,1.6),.26)
        for i in [2,4,5]:
            y=time(5.8);place(x,i*6,noise(y,150)*np.sin(y*np.pi/5.8)**2,.11)
    x=np.stack([x+np.roll(x,5612)*.28,x+np.roll(x,8341)*.31],axis=1)
    if film:
        for j in range(6):place(x,j*6+.48,vo[j][:,None],1.28)
    x*=np.minimum(1,(sec-t)*.73)[:,None]*np.minimum(1,t*13)[:,None]
    write('Overture' if film else 'Deep',.9*np.tanh(x*1.16))
score(True);score(False)
t=time(6)
write('Drive',unit(sine(68,t)+.51*sine(136,t)+.27*sine(272,t)+noise(t,710)*.36)*.84)
write('Spray',unit(swash(6))*.76)
for name,notes in [('Pulse',[880,659]),('Found',[440,659,880,1174]),('Bell',[349,293])]:
    x=time(3)*0
    for i,n in enumerate(notes):place(x,.14*i,bell(n,.47),.53)
    write(name,unit(x)*.84)
write('Crash',unit(impact())*.88)
