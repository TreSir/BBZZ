"""Mix the four battle entry cues from the project's CC0 field recordings."""
from pathlib import Path
from math import gcd
import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt

root = Path(__file__).resolve().parent
dest = root.parent / "War/audio"
rate = 44100

def recording(file, start, duration, cutoff):
    data, sr = sf.read(root/"sfx-src"/file, always_2d=True)
    data = data[round(start*sr):round((start+duration)*sr)].mean(axis=1)
    divisor = gcd(sr,rate)
    x = resample_poly(data,rate//divisor,sr//divisor)
    x = sosfilt(butter(2, [52,cutoff], fs=rate, btype="band",output="sos"),x)
    first = max(0,np.flatnonzero(abs(x)>.09*abs(x).max())[0]-132)
    x = x[first:]
    x[:36] *= np.linspace(0,1,36)
    k = len(x)//3
    x[-k:] *= np.linspace(1,0,k)
    return x/abs(x).max()

preview=np.zeros(rate*4)
for i, name in enumerate(("tick","tick2","tick3","start")):
    cue=np.zeros(round(rate*(.87 if i==3 else .51)))
    def layer(samples, gain, offset=0):
        a=round(offset*rate)
        cue[a:a+len(samples)] += gain*samples
    layer(recording("522613.ogg",[.42,.82,2.74,.42][i],[.37,.26,.23,.40][i],3500), [ .66,.7,.78,.92][i])
    if i<3:
        layer(recording("workshop/workshop - wood on wood thuds.wav",[.35,.92,2.51][i],.46,5700),.53,.006)
    else:
        layer(recording("326868.ogg",0,.82,6900),.50,.012)
        layer(recording("391444.ogg",.0,.48,6400),.24)
    cue *= min(.86/abs(cue).max(),.18/np.mean(cue[:3528]**2)**.5)
    sf.write(dest/(name+".wav"),cue,rate,subtype="PCM_16")
    preview[i*rate:i*rate+len(cue)] = cue*10**([-10,-9,-8,-6][i]/20)
sf.write(root/"countdown-preview.wav",preview,rate,subtype="PCM_16")
