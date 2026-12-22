"""Render the original seamless Snow Pass theme. Requires numpy and ffmpeg."""
from pathlib import Path
import subprocess
import numpy as np

rate = 36000
pulse = 1/3
length = 32 * 6 * (rate//3)
mix = np.zeros((length,2))
rng = np.random.default_rng(228)
tau = 2*np.pi

def place(at, x, pan):
    start = round(at*rate*pulse) % length
    a = x[:,None]*np.sqrt([1-pan,1+pan])
    n = min(len(a),length-start)
    mix[start:start+n] += a[:n]
    mix[:len(a)-n] += a[n:]

def note(at, midi, beats, voice, gain, pan=0):
    f = 440 * 2**((midi-69)/12)
    dur = beats*pulse
    t = np.arange(int((dur+.65)*rate))/rate
    attack = {'harp':.004, 'bow':.24, 'pipe':.066, 'bell':.003, 'bass':.038}[voice]
    env = (1-np.exp(-t/attack))*np.exp(-np.maximum(0,t-dur)/(attack*.48+.074))
    ph = tau*f*t
    if voice=='harp':
        tone = sum(w*np.sin(ph*h*np.sqrt(1+.00009*h*h))*np.exp(-t*(1.75+h*.59))
                   for h,w in enumerate([0,1,.39,.26,.075,.05,.023]))
    elif voice=='bell':
        tone = sum(w*np.sin(ph*h)*np.exp(-t*d) for h,w,d in [(1,1,1.8),(2.004,.25,3),(3.017,.17,4),(4.23,.075,8)])
    elif voice=='bow':
        tone = 0
        for k in [-.003,0,.0035]:
            p = ph*(1+k)+rng.uniform(0,tau)+.1*np.sin(tau*rng.uniform(4,5)*t)
            tone += sum(w*np.sin(p*h) for h,w in enumerate([0,1,.51,.37,.14,.07,.032]))*.48
        tone *= (.72+.28*np.sin(np.minimum(1,t/dur)*np.pi))
    elif voice=='pipe':
        p = ph+.15*np.sin(tau*5.1*t)*np.minimum(1,t*3)+.45*np.exp(-t*30)
        breath = np.convolve(rng.normal(0,1,len(t)),np.hanning(16)/8,'same')
        tone = (np.sin(p)+.23*np.sin(2*p)+.105*np.sin(3*p)+.023*np.sin(4*p)+breath*.063)
        tone *= (.85+.15*np.sin(tau*t*1.05))
    elif voice=='bass':
        tone = (np.sin(ph)+.45*np.sin(2*ph)+.24*np.sin(3*ph)+.09*np.sin(4*ph))*np.exp(-t*.95)
    place(at,env*tone*gain,pan)

def drum(at,f,v,pan):
    t=np.arange(rate)/rate
    x=np.sin(tau*(t*f+1.32*(1-np.exp(-35*t))))*np.exp(-t*6.8)
    x+=.23*np.sin(tau*f*1.68*t)*np.exp(-t*12)
    x+=np.convolve(rng.normal(size=len(t)),np.hanning(18)/9,'same')*np.exp(-t*30)*.32
    place(at,x*(1-np.exp(-t*270))*v,pan)

chords = {'d':[38,50,57,62,65,69], 'b':[34,50,53,58,62,65], 'f':[41,48,53,57,60,65],
          'c':[36,48,55,60,64,67], 'g':[31,50,55,58,62,67], 'a':[33,52,57,61,64,69]}
melody = [
    [(0,69,2.6),(3,72,1),(4,74,1.7)],[(0,77,3.6),(4,74,1),(5,72,1)],
    [(0,69,2.8),(3,67,1),(4,69,1.7)],[(0,67,4)],
    [(0,65,2),(2,67,1),(3,69,2),(5,72,1)],[(0,74,4),(4,69,1.8)],
    [(0,70,2),(2,69,1),(3,67,2),(5,65,1)],[(0,64,3.5),(5,67,.85)],
    [(0,69,2),(2,72,1),(3,74,2),(5,76,.95)],[(0,77,3),(3,79,1),(4,77,1),(5,74,.95)],
    [(0,72,3.6),(4,69,1),(5,65,1)],[(0,67,2.8),(3,72,2.6)],
    [(0,70,2.8),(3,74,2),(5,77,.9)],[(0,76,2),(2,74,1),(3,72,2.6)],
    [(0,69,2.8),(3,67,1),(4,65,2)],[(0,64,3.9),(4,61,1),(5,64,.95)]]
for bar, key in enumerate('dbfcbdgcdbfcgcfabfcdbfgadbfcbgda'):
    root,*c=chords[key]
    at=bar*6
    for j,n in enumerate(c[:4]):
        note(at+j*.022,n,6,'bow',.075 if bar<16 else .095,[-.3,.4,-.65,.6][j])
    note(at,root,5,'bass',.27)
    if 7<bar<29:note(at+3,root+7,2.45,'bass',.16)
    pattern=[0,1,3,2,4,3] if bar%2==0 else [0,2,3,4,3,1]
    for j,d in enumerate(pattern):
        note(at+j+rng.uniform(-.012,.012),c[d],3,'harp',[.22,.14,.16,.2,.145,.15][j],-.38)
    if bar<16 or bar>=24:
        for beat,m,dur in melody[bar%16]:
            note(at+beat,m,dur,'pipe',.225,.12)
            if beat==0:note(at,m+12,5,'bell',.07,.45)
    else:
        for beat,d in [(0,2),(2,3),(3,4),(4.5,3)]:
            note(at+beat,c[d]+12,4,'bell',.112,.27)
    if 3<bar<30:
        drum(at,68,.31,0)
        drum(at+3,107,.165,.25)
        if bar%4==3:drum(at+5,88,.16,-.28)
# Circular room response leaves no discontinuity at the bar line.
for ch in range(2):
    ir=np.zeros(length)
    t=np.arange(rate*3)/rate
    ir[:len(t)]=rng.normal(0,.012,len(t))*np.exp(-2.65*t)*(1-np.exp(-32*t))
    ir[int(rate*(.234+.08*ch))]+=.14
    ir[int(rate*(.51-.09*ch))]+=.096
    mix[:,ch]+=np.fft.irfft(np.fft.rfft(ir)*np.fft.rfft(mix[:,ch]))
mix=np.tanh(mix*.78)
mix*=.75/np.max(abs(mix))
out=Path(__file__).resolve().parents[1]/'War/audio/snow_pass.ogg'
subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(rate),'-ac','2','-i','pipe:0','-c:a','libvorbis','-q:a','5',str(out)],input=mix.astype('<f4').tobytes(),check=True)