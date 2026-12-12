"""Render the seven original one-shot effects used in the gift show."""
from pathlib import Path
import numpy as np
import wave
rng = np.random.default_rng(24)
rate = 44100
mix = np.zeros(rate*10)
for cue,notes in enumerate([[60,64,67,72,76],[72,76],[74,79],[76,81],[79,83],[81,84,88],[79,76,72,67,72]]):
    t = np.arange(int(rate*1.6))/rate
    y = np.zeros_like(t)
    toss = 0 < cue < 6
    if toss:
        noise = np.convolve(rng.normal(size=len(t)), np.hanning(32)/32,'same')
        y += (noise + .05*np.sin(6.283*(250*t+1200*t*t))) * np.exp(-((t-.13)/.085)**2)
    for i,midi in enumerate(notes):
        a = np.maximum(0,t-i*.115-(.12 if toss else 0))
        phase = 2*np.pi*440*2**((midi-69)/12)*a
        bell = np.sin(phase)+.31*np.sin(2.01*phase)+.13*np.sin(3.94*phase)
        y += .14 * bell * (1-np.exp(-420*a))*np.exp(-5*a)
        y += .026*np.sin(phase*5.31)*np.exp(-19*a)*(1-np.exp(-500*a))
    y *= np.minimum(1,t*150)*np.minimum(1,(1.6-t)*40)
    with wave.open(f'assets/effects/santa-{cue}.wav','wb') as w:
        w.setparams((1,2,rate,len(y),'NONE','NONE'))
        w.writeframes((y*32767).astype('<i2').tobytes())
    k=int(rate*([0,1.766,3.046,4.326,5.606,6.886,7.65][cue]))
    mix[k:k+len(y)] += y
with wave.open('/tmp/giftmix.wav','wb') as w:
    w.setparams((1,2,rate,len(mix),'NONE','NONE'))
    w.writeframes((mix*32767).astype('<i2').tobytes())
