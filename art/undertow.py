"""Original underwater soundscape and 30 s capture mix. Requires NumPy, SciPy and ffmpeg."""
from pathlib import Path
import numpy as np, subprocess,sys
from scipy.signal import butter,sosfilt
root=Path(__file__).resolve().parents[1]
bank=root/'assets/Sounds'
work=root/'.cache/look'
def ambience():
    fs=32000; length=30; n=fs*length
    rng=np.random.default_rng(213)
    def filtered(lo,hi):
        a=sosfilt(butter(3,[lo,hi],fs=fs,btype='bandpass',output='sos'),rng.standard_normal(n))
        return a/np.std(a)
    t=np.arange(n)/fs
    tide=filtered(36,198)*.069+filtered(362,1262)*.011
    stereo=np.stack([tide+filtered(71,717)*.019 for _ in range(2)],axis=1)
    def add(s,w,pan):
        a=round(s*fs);z=min(len(w),n-a)
        stereo[a:a+z]+=w[:z,None]*np.sqrt([1-pan,pan])
    # A hydrophone-like low passage, a falling call and its delayed reflections.
    for start,dur,hz,glide,pan in [(3.52,3.78,139,-51,.278),(6.327,2.971,86,19,.671),(11.36,1.61,181,-38,.77),(22.1,4.664,113,-37,.43)]:
        t=np.arange(round(dur*fs))/fs
        u=t/dur
        freq=hz+glide*(1.-np.cos(np.pi*u))*.5+8.5*np.sin(7*u)+1.85*np.sin(t*13.04)
        phase=np.cumsum(freq)*2*np.pi/fs
        a=(np.sin(phase)+.44*np.sin(2*phase+.352)+.193*np.sin(phase*3.011)+.066*np.sin(4*phase+u))*np.sin(u*np.pi)**1.73
        for lag,g in [(0,.259),(.194,.084),(.61,.044),(.97,.021)]:
            add(start+lag,a*g,pan if lag==0 else 1-pan)
    for i in range(383):
        t=np.arange(round(fs*.143))/fs
        f=rng.uniform(293,1598)
        w=np.sin(2*np.pi*f*t*(1+t*2.12))*np.exp(-t*rng.uniform(42,123))*(1-np.exp(-t*532.))
        add(rng.uniform(.2,29.8),w*rng.uniform(.011,.087),rng.random())
    fade=np.minimum(1,np.minimum(np.arange(n),np.arange(n)[::-1])/(fs*.16))
    data=stereo*fade[:,None]
    data*=.876/np.abs(data).max()
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(fs),'-ac','2','-i','-','-c:a','libvorbis','-q:a','5',str(bank/'Undertow.ogg')],input=data.astype('<f4').tobytes(),check=True)
def movie():
    if not all((work/f'film{i:04}.jpg').is_file() for i in range(1,721)):raise ValueError('Missing capture')
    subprocess.run(['ffmpeg','-v','error','-n','-framerate','24','-start_number','1','-i','film%04d.jpg',
        '-i',str(bank/'Undertow.ogg'),'-i',str(bank/'Deep.ogg'),'-i',str(bank/'Bell.ogg'),
        '-filter_complex','[1:a]aresample=48000,volume=1.28[sw];[2:a]aresample=48000,volume=.341[bed];[3:a]aresample=48000,volume=.26,adelay=23521:all=1[ping];[sw][bed][ping]amix=inputs=3:normalize=0:duration=first,afade=t=in:d=0.6,afade=t=out:st=28.5:d=1.5,alimiter=level=false:latency=true[sea]',
        '-map','0:v','-map','[sea]','-vf','scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p,fade=in:0:12,fade=out:696:24',
        '-c:v','libx264','-crf','15','-threads','9','-preset','fast','-colorspace','bt709','-color_primaries','bt709',
        '-color_trc','bt709','-c:a','aac','-b:a','192k','-movflags','+faststart','-t','30','Deep.mp4'],cwd=work,check=True)
if __name__=='__main__':
    if '--movie' in sys.argv:movie()
    else:ambience()
