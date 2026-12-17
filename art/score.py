"""Original 80 bpm navigation loop and interactive effects."""
from pathlib import Path
import subprocess, numpy as np
from scipy.signal import butter,sosfilt
R=22050
rng=np.random.default_rng(917)
root=Path(__file__).resolve().parents[1]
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
def knock(n):
    t=time(.36 if n==1 else .97)
    return (sine(596/n,t)*.61+sine(910/n,t)*.381+sine(1423/n,t)*.156+noise(t,3941)*.12)*np.exp(-t*13/n**1.62)*.76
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
def score():
    sec=72
    t=time(sec);x=np.zeros(len(t))
    for j in range(12):
        pos=j*6
        tones=[[38,45,53,60,64],[34,41,50,57,60],[29,36,48,57,64],[36,43,50,55,64],[34,41,50,57,65],[38,45,53,60,64]][j%6]
        for i,n in enumerate(tones):
            hz=440*2**((n-69)/12)
            place(x,pos+.087*i,pad(hz,8.25),[.34,.2,.13,.14,.11][i])
        chime=bell(440*2**((tones[2]-57)/12),.85)
        for k in range(4):place(x,pos+1.5*k,chime,.12)
    x+=swash(sec)*.12
    x=np.stack([x+np.roll(x,5612)*.28,x+np.roll(x,8341)*.31],axis=1)
    x*=np.minimum(1,(sec-t)*.73)[:,None]*np.minimum(1,t*13)[:,None]
    write('Deep',.9*np.tanh(x*1.16))
write('Short',knock(1));write('Long',knock(2))
score()
t=time(6)
write('Drive',unit(sine(68,t)+.51*sine(136,t)+.27*sine(272,t)+noise(t,710)*.36)*.84)
write('Spray',unit(swash(6))*.76)
for name,notes in [('Pulse',[880,659]),('Found',[440,659,880,1174]),('Bell',[349,293])]:
    x=time(3)*0
    for i,n in enumerate(notes):place(x,.14*i,bell(n,.47),.53)
    write(name,unit(x)*.84)
write('Crash',unit(impact())*.88)
