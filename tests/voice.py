#!/usr/bin/env python3
"""Talks to the real app with made-up voices: many ways to say a thing, pauses in the middle, tech words, accents, and
noise behind the voice. The sound goes in where the microphone's would, and the real speech model listens.
Nothing plays aloud. Needs the speech model on this Mac, ffmpeg, and about two minutes.

  python3 tests/voice.py                everything
  python3 tests/voice.py pause jargon   only cases whose name has one of these words
  python3 tests/voice.py -v pause       also show what the app heard and did

A case is: group, what is said (a number in | | is a pause in milliseconds), what must be seen, what must not.
In `see`, "a/b" means either. Words are compared in small letters, without marks."""
import concurrent.futures, itertools, os, pathlib, re, shutil, subprocess, sys, tempfile
import app

SPEECH = pathlib.Path.home() / "Library/Application Support/hex/models"
OWN = pathlib.Path.home() / "Library/Application Support/Jarvis/models"
# American, British, Indian, Australian, Irish, South African.
VOICES = ["Rishi", "Samantha", "Daniel", "Rishi", "Karen", "Moira", "Tessa"]
# The kind of noise, and how much quieter than the voice it is, in decibels.
NOISES = {"fan": 12, "cafe": 12, "keys": 10, "music": 12, "street": 10}
RATE = 16000
SAID = []

def said(group, words, see=(), never=(), voices=2, noise=(), files=None, env=None):
    SAID.append(dict(group=group, words=words, see=see, never=never, voices=voices, noise=noise, files=files or app.ON_CLAUDE, env=env or {}))

exec((pathlib.Path(__file__).parent / "voice_cases.py").read_text())

def sh(*a): subprocess.run(a, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def speak(words, voice, out):
    text = "[[slnc 700]] " + re.sub(r"\|(\d+)\|", r" [[slnc \1]] ", words) + " [[slnc 1600]]"
    raw = out.with_suffix(".aiff")
    sh("say", "-v", voice, "-o", str(raw), text)
    # As loud as a person half a metre from a laptop.
    sh("ffmpeg", "-y", "-i", str(raw), "-af", "volume=0.5", "-ar", str(RATE), "-ac", "1", str(out))
    raw.unlink()

def make_noises(top):
    long = "duration=30:sample_rate=16000"
    src = {
        "fan": ["-f", "lavfi", "-i", f"anoisesrc=color=brown:{long}:seed=1"],
        "street": ["-f", "lavfi", "-i", f"anoisesrc=color=pink:{long}:seed=2,tremolo=f=0.3:d=0.7"],
        "keys": ["-f", "lavfi", "-i", f"anoisesrc=color=white:{long}:seed=3,apulsator=hz=6:mode=square,highpass=f=1500,volume='if(lt(mod(t*6.3,1),0.12),1,0.02)':eval=frame"],
        "music": ["-f", "lavfi", "-i", "aevalsrc='0.2*sin(2*PI*220*t)*(1+sin(2*PI*2*t))+0.2*sin(2*PI*330*t)*(1+sin(2*PI*1*t))+0.15*sin(2*PI*(440+110*floor(mod(t*2,4)))*t)':d=30:s=16000"],
    }
    for n, a in src.items(): sh("ffmpeg", "-y", *a, "-ac", "1", "-ar", str(RATE), str(top / f"{n}.wav"))
    # Three people at other tables. None of them says the name.
    talk = {"Karen": "So we went to the lake and it rained all weekend, but the kids loved it anyway, and then the car would not start.",
            "Daniel": "The quarterly numbers look fine to me, although the second region is slower than we hoped, so let us look again.",
            "Moira": "Two coffees and one tea please, and could we also get the bill, because our train leaves in half an hour."}
    ins = []
    for i, (v, t) in enumerate(talk.items()):
        p = top / f"talk{i}.wav"; speak(f"{t} {t} {t}", v, p); ins += ["-i", str(p)]
    sh("ffmpeg", "-y", *ins, "-filter_complex", "amix=inputs=3:duration=shortest", "-ar", str(RATE), "-ac", "1", str(top / "cafe.wav"))

def loud(p):
    r = subprocess.run(["ffmpeg", "-i", str(p), "-af", "volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(re.search(r"mean_volume: (-?[\d.]+)", r).group(1))

def mix(voice, noise, below, out, level):
    # Measured against this voice, so "12 below" means the same for each one.
    gain = loud(voice) - below - level
    sh("ffmpeg", "-y", "-i", str(voice), "-stream_loop", "-1", "-i", str(noise), "-filter_complex", f"[1]volume={gain}dB[n];[0][n]amix=inputs=2:duration=first:normalize=0", "-ar", str(RATE), "-ac", "1", str(out))

def plain(s): return re.sub(r"[^a-z0-9:% ]+", " ", s.lower().replace("’", "'").replace("'", ""))
def has(text, one): return any(re.sub(r"\s+", " ", plain(o)).strip() in re.sub(r"\s+", " ", plain(text)) for o in one.split("/"))

def link(home):
    for real, there in ((SPEECH, home / "Library/Application Support/hex/models"), (OWN, home / app.DATA / "models")):
        if real.exists() and not there.exists(): there.parent.mkdir(parents=True, exist_ok=True); there.symlink_to(real)

def one(job, top):
    c, voice, noise, wav = job
    name = f"{c['group']}: {re.sub(r'[|][0-9]+[|]', '…', c['words'])} [{voice}{', ' + noise if noise else ''}]"
    k = dict(name=name, say=(f"@room {wav}",), see=(), never=(), files=c["files"], env={**c["env"], "JARVIS_TEST_HEARD": "1"}, has={}, lacks={}, tools=("claude", "codex", "op"), sent=None, unsent=False, check=lambda h, d, s: "", setup=link)
    _, bad, out = app.run(k, top)
    heard = "\n".join(l for l in out.split("\n") if l.startswith("(heard,"))
    text = "\n".join(l for l in out.split("\n") if not l.startswith(("> ", "(heard")))
    bad += [f"did not say: {t}" for t in c["see"] if not has(text, t)]
    bad += [f"said: {t}" for t in c["never"] if has(text, t)]
    why = next((k[2] for k in KNOWN if k[0] in c["words"] and k[1] == voice), "")
    if bad and why: print(f"known {name}: {why}"); bad = ["known"]
    return c["group"], noise, name, bad, heard + "\n" + text

if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if a != "-v"]
    top = pathlib.Path(tempfile.mkdtemp(prefix="jarvis-voice-"))
    try:
        make_noises(top)
        levels = {n: loud(top / f"{n}.wav") for n in NOISES}
        jobs, turn = [], itertools.count()
        for c in SAID:
            if want and not any(w in c["group"] for w in want): continue
            for _ in range(c["voices"]):
                v = VOICES[next(turn) % len(VOICES)]
                for n in ("",) + tuple(c["noise"]): jobs.append((c, v, n, top / f"{len(jobs)}.wav"))
        def make(j):
            c, v, n, wav = j
            if not n: return speak(c["words"], v, wav)
            clean = wav.with_name("c" + wav.name); speak(c["words"], v, clean); mix(clean, top / f"{n}.wav", NOISES[n], wav, levels[n])
        with concurrent.futures.ThreadPoolExecutor(8) as pool: list(pool.map(make, jobs))
        with concurrent.futures.ThreadPoolExecutor(12) as pool: done = list(pool.map(lambda j: one(j, top), jobs))
    finally:
        shutil.rmtree(top, ignore_errors=True)
    known = sum(1 for d in done if d[3] == ["known"]); done = [d for d in done if d[3] != ["known"]]
    score = {}
    for g, n, name, bad, out in done:
        for k in (g, "noise " + n if n else "quiet"): s = score.setdefault(k, [0, 0]); s[0] += not bad; s[1] += 1
        if bad or "-v" in sys.argv:
            print(("FAIL " if bad else "ok   ") + name)
            for b in bad: print("     " + b)
            print("\n".join("     | " + l for l in out.strip().split("\n") if l.strip())[:700])
    print("\n" + "\n".join(f"{a:4} of {b:<4} {k}" for k, (a, b) in score.items()))
    fails = sum(1 for d in done if d[3])
    print(f"{len(done) - fails} of {len(done)} spoken cases passed{f', and {known} are known limits of the made-up voices' if known else ''}")
    # Noise and accents are never all right. But it must stay good, and talk that is not for it must never do anything.
    strict = sum(1 for d in done if d[3] and d[0] == "not for it")
    good = done and fails <= len(done) * 0.05 and not strict
    print("GOOD" if good else f"NOT GOOD: {strict} reacted to talk that was not for it" if strict else "NOT GOOD: under 95 of 100")
    sys.exit(0 if good else 1)
