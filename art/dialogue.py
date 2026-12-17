"""Bake the radio portraits and the non-vocal score. Timing and poses live in scripts/."""
import json
from pathlib import Path
import subprocess as sp

import numpy as np
from PIL import Image
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, oaconvolve, sosfiltfilt

ART = Path(__file__).resolve().parent
SOUNDS = ART.parent / 'assets/Sounds'
RATE = 48000
PCM = ['-f', 'f32le', '-ar', str(RATE), '-ac', '2']

# Scene duration, then (scene in, source in, seconds, dB). The six older
# performance shots are edited on 24 fps boundaries in coverage.lua.
CUES = {
    'Signal1': (8, []),
    'Signal5': (2.5, [(0, 45.5, 2.5, -5)]),
    'Overture': (40, [(0, 0, 19.56, -1), (18.82, 21.487, 15.66, -1), (33.5, 41.5, 6.5, -1)]),
    'Talk1': (433/24, [(1.1, 21.15, 6.47, 0), (8.69, 0, 9.34, -5)]),
    'Talk2': (467/24, [(0, 2.45, 7.95, -6), (7.94, 21, 6.7, .5), (14.2, 7.25, 5, -9)]),
    'Talk3': (361/24, [(0, 13.48, 5.96, -10), (5.86, 21.2, 6, 0), (11.13, 36.9, 4, -1)]),
    'Talk4': (338/24, [(0, 15.5, 4.15, -9), (6.39, 20.95, 7.7, 1)]),
    'Talk5': (440/24, [(0, 27.8, 9.25, -10), (8.53, 36.85, 9.8, -3.5)]),
    'Talk6': (442/24, [(0, 0, 8.02, -5), (7.93, 36.85, 10.45, -4)]),
}


def portraits():
    dest = ART.parent / 'assets/Radio'
    dest.mkdir(exist_ok=True)
    # Register the eyes across expressions and feather the shoulder around the helm.
    y, x = np.ogrid[0:1:800j, 0:1:640j]
    t = np.clip(np.minimum((1-y)/.17, (x+.48-.76*y)/.15), 0, 1)
    for actor, top, poses in [('LinChe', 105, ['Neutral', 'Joy']),
                              ('QiaoLan', 0, ['Neutral', 'Joy', 'Sad', 'Tense'])]:
        for pose in poses:
            with Image.open(ART / 'RadioPortraits' / actor / f'{pose}.png') as original:
                bust = original.crop((0, top, 1024, top+1280)).resize((640, 800), Image.Resampling.LANCZOS)
            alpha = np.asarray(bust.getchannel('A')) * t*t*(3-2*t)
            bust.putalpha(Image.fromarray(np.rint(alpha).astype('uint8')))
            bust.save(dest / f'{actor}{pose}.png', optimize=True)


def read(path, channels=2):
    data = sp.check_output(['ffmpeg', '-v', 'error', '-i', str(path), '-ar', str(RATE),
                            '-ac', str(channels), '-f', 'f32le', '-'])
    return np.frombuffer(data, '<f4').astype(float).reshape(-1, channels)


def fade(n, attack, release):
    t = np.arange(n) / RATE
    return np.sin(np.minimum(1, np.minimum(t / attack, t[::-1] / release)) * np.pi / 2) ** 2


def knocks(scene, times):
    send = np.zeros(len(scene))
    for at, name in zip(times, ('Short', 'Short', 'Long'), strict=True):
        tap = read(SOUNDS / (name+'.ogg'), 1)[:, 0]
        start = round(at * RATE)
        send[start:start+len(tap)] += tap
    rng = np.random.default_rng(7309)
    t = np.arange(round(1.22 * RATE))/RATE
    for channel in scene.T:
        noise = rng.standard_normal(len(t))
        def band(low, high):
            return sosfiltfilt(butter(2, (low, high), 'bandpass', fs=RATE, output='sos'), noise)
        ir = band(210, 5900)*np.exp(-11*t/1.22) + band(175, 2200)*np.exp(-6.9*t/1.22)
        ir *= fade(len(t), .069, .1)
        ir /= np.linalg.norm(ir)*3.2
        for delay, gain in [(.014, .36), (.023, -.27), (.041, .2), (.058, .15)]:
            ir[round(RATE*(delay+rng.uniform(0, .005)))] += gain
        channel += .39*send + oaconvolve(.18*send, ir)[:len(scene)]


def mix(key, seconds, cues, score):
    n = round(seconds*RATE)
    scene = np.zeros((n, 2))
    if key == 'Signal1':
        knocks(scene, (.22, .704, 1.192))
        for name, gain in [('Spray', .16), ('Deep', .12)]:
            bed = read(SOUNDS / (name+'.ogg'))[:n]
            scene[:len(bed)] += bed * (gain * fade(len(bed), .18, .45))[:, None]
    elif key == 'Talk1':
        knocks(scene, (.142, .429, .762))
    for at, src, length, gain in cues:
        start = round(at*RATE)
        count = min(round(length*RATE), n-start)
        cue = score[round(src*RATE):round(src*RATE)+count]
        scene[start:start+count] += cue * (10**(gain/20)*fade(count, .34, .72))[:, None]
    return scene * fade(n, .018, .39)[:, None]


def master(key, scene):
    result = sp.run(['ffmpeg', '-hide_banner', '-nostats', *PCM, '-i', '-', '-af',
                     'loudnorm=print_format=json', '-f', 'null', '-'],
                    input=scene.astype('<f4').tobytes(), capture_output=True, check=True)
    log = result.stderr
    measured = json.loads(log[log.rindex(b'{'):log.rindex(b'}')+1])
    target = -16.5 if key == 'Overture' else -17.4
    scene *= 10**((target - float(measured['input_i']))/20)
    peaks = np.max(abs(scene), axis=1)
    reduction = np.maximum(0, 1-10**(-3.2/20)/np.maximum(peaks, 1e-9))
    attack = uniform_filter1d(maximum_filter1d(reduction, 963), 768)
    release = uniform_filter1d(maximum_filter1d(reduction, 3841, origin=1919), 3600)
    scene *= (1-np.maximum(attack, release))[:, None]
    sp.run(['ffmpeg', '-v', 'error', '-y', *PCM, '-i', '-', '-fflags', '+bitexact',
            '-c:a', 'libvorbis', '-q:a', '6', str(SOUNDS / (key+'.ogg'))],
           input=scene.astype('<f4').tobytes(), check=True)


if __name__ == '__main__':
    portraits()
    music = read(ART/'FromTheSoil.flac')
    for key, (seconds, cues) in CUES.items():
        master(key, mix(key, seconds, cues, music))
