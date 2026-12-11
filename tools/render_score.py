"""Render the three original looping cues. Run from any directory with NumPy."""
from pathlib import Path
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "music"
SR = 24000
TAU = 2 * np.pi
# D, F, G, A, C. Each pair of bars answers the same rising four-note question.
PHRASES = [
    [(0, 62, .8), (1.5, 65, .45), (2.25, 67, .55), (3, 69, 1.1)],
    [(.75, 72, .6), (2, 69, .7), (3.25, 67, .6)],
    [(0, 65, 1.3), (2, 62, .7), (3, 60, .8)],
    [(.5, 57, 1), (2.5, 62, 1.4)],
]

def render(name, bpm, bars, seed):
    beat = 60 / bpm
    size = round(bars * 4 * beat * SR)
    mix = np.zeros((size, 2), dtype=np.float64)
    rng = np.random.default_rng(seed)

    def put(at, signal, pan):
        start = round(at * beat * SR) % size
        stereo = signal[:, None] * np.array([np.sqrt((1-pan)/2), np.sqrt((1+pan)/2)])
        first = min(len(stereo), size-start)
        mix[start:start+first] += stereo[:first]
        if first < len(stereo):
            mix[:len(stereo)-first] += stereo[first:]

    def note(at, midi, beats, amp, voice, pan=0):
        t = np.arange(max(32, round(beats * beat * SR))) / SR
        f = 440 * 2 ** ((midi - 69) / 12)
        phase = TAU * f * t
        attack, decay = .009, 1.9
        if voice == "string":
            s = np.sin(phase) + .42*np.sin(2*phase)*np.exp(-4*t) + .22*np.sin(3.01*phase)*np.exp(-6*t)
            decay = 2.8
        elif voice == "reed":
            s = np.sin(phase + .12*np.sin(TAU*4.4*t)) + .28*np.sin(3*phase) + .10*np.sin(5*phase)
            attack, decay = .045, .65
        elif voice == "pad":
            s = .5*np.sin(phase) + .5*np.sin(phase*1.002) + .16*np.sin(phase*2)
            attack, decay = .19, .23
        else:
            s = np.sin(phase) + .23*np.sin(2*phase) + .13*np.sin(3*phase)
            decay = 2.3
        env = np.minimum(1, t/attack)*np.exp(-decay*t)*np.clip((t[-1]-t)/min(.12, t[-1]*.3), 0, 1)
        put(at, amp*s*env, pan)

    def drum(at, kind, amp, pan=0):
        t = np.arange(int(SR * (.50 if kind == "skin" else .12))) / SR
        noise = rng.normal(0, .4, len(t))
        if kind == "skin":
            s = np.sin(TAU*(55*t + 2.3*(1-np.exp(-34*t))))*np.exp(-10*t) + .13*noise*np.exp(-55*t)
        elif kind == "rim":
            s = (np.sin(TAU*762*t) + .42*np.sin(TAU*1213*t) + noise)*np.exp(-44*t)
        else:
            s = (noise - np.roll(noise, 1))*np.exp(-52*t)
        put(at, amp*s*np.minimum(1, t/.002)*np.clip((t[-1]-t)/.008,0,1), pan)

    for b in range(bars):
        at = b*4
        root = [38, 41, 36, 43, 38, 36, 41, 33][b % 8]
        seq = PHRASES[b % 4]
        if name == "warehouse":
            for offset, interval in [(0,0),(.13,7),(.28,12)]:
                note(at+offset, root+interval, 4.2, .13, "pad", interval/24-.25)
            for t, pitch, length in seq:
                note(at+t, pitch+(12 if b in [6,10] else 0), length+1.15, .27, "string", -.23)
            if b % 4 in [1,3]:
                note(at+.25, root+24, 2.6, .10, "reed", .38)
        else:
            boss = name == "lord"
            for t in ([0, .75, 1.5, 2, 2.75, 3.5] if boss else [0, 1.5, 2.25, 3.5]):
                note(at+t, root+(7 if t==3.5 else 0), .62, .33, "bass")
            for t in ([0, 1.5, 2.5, 3.25] if boss else [0, 2.25]):
                drum(at+t, "skin", .46 if boss else .32)
            for t in [1,3]:
                drum(at+t, "rim", .12, .25)
            for j in range(8):
                drum(at+j*.5+(.03 if j%2 else 0), "tick", .11 if j%2 else .07, -.33)
            for t, pitch, length in seq:
                note(at+t, pitch-(12 if boss else 0), length*(1.2 if boss else .9), .24, "reed" if boss else "string", -.21)
            if b % 4 == 3:
                for j in range(3):
                    drum(at+3+j/3, "skin" if boss else "rim", .13+.035*j, .35)
            if boss or b % 2 == 1:
                note(at+.4, root+19, 3.3, .11, "pad", .45)
    # Circular stereo reflections keep the loop boundary inside the same acoustic space.
    dry = mix.copy()
    for seconds, gain in [(.093,.13), (.211,.08), (.339,.04)]:
        mix += np.roll(dry[:, ::-1], round(seconds*SR), axis=0)*gain
    mix = np.tanh(mix * 1.15)
    mix *= .83 / max(.85, np.max(np.abs(mix)))
    OUT.mkdir(exist_ok=True)
    with wave.open(str(OUT / (name+".wav")), "wb") as out:
        out.setparams((2, 2, SR, 0, "NONE", ""))
        out.writeframes(np.round(mix*32767).astype("<i2").tobytes())
    print(name, round(size/SR, 2), "seconds; RMS", round(float(np.sqrt(np.mean(mix**2))), 3))

if __name__ == "__main__":
    render("warehouse", 76, 16, 41)
    render("expedition", 112, 16, 42)
    render("lord", 136, 16, 43)
