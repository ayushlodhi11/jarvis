#!/usr/bin/env python3
"""Drives the real app through every feature, with right and wrong input. Nothing of yours is touched: each case gets
its own empty home folder, made-up data, and stand-ins for Claude, Codex and 1Password. It opens no window and no microphone.

  python3 tests/app.py                  all cases, on the app that scripts/build.sh made
  python3 tests/app.py tasks jarvis     only cases whose name has one of these words
  python3 tests/app.py -v tasks         also show what the app said

A case is: name, what to type (see "--say" in docs/GUIDE.md), what must be seen, what must NOT be seen or done."""
import concurrent.futures, os, pathlib, random, shutil, socket, subprocess, sys, tempfile, threading, time

APP = pathlib.Path(os.environ.get("APP", pathlib.Path.home() / "Library/Caches/jarvis/build/Jarvis.app")) / "Contents/MacOS/Jarvis"
DATA = "Library/Application Support/Jarvis"
CASES = []

def case(name, *say, see=(), never=(), files=None, env=None, has=None, lacks=None, tools=("claude", "codex", "op"), sent=None, unsent=False, check=None):
    """files: written before. has/lacks: {file: text} after. sent: text an online AI must have got. unsent: it must have got nothing."""
    CASES.append(dict(name=name, say=say, see=see, never=never, files=files or {}, env=env or {}, has=has or {}, lacks=lacks or {}, tools=tools, sent=sent, unsent=unsent, check=check))

def macs(name, *steps, check, files=None, env=None):
    """Several made-up Macs with one shared folder. steps: ("a", "sync now") is typed on Mac a; a function gets the world."""
    CASES.append(dict(name=name, steps=steps, check=check, files=files or {}, env=env or {}))

class World:
    """What a check looks at: files of a Mac, what it said, the shared folder."""
    def __init__(self, top, files, env):
        self.root = pathlib.Path(tempfile.mkdtemp(dir=top)); self.drive = self.root / "drive"; self.drive.mkdir()
        self.said, self.out, self.bad, self.env, self.homes = {}, "", [], env, {}
        for m in "abc":
            h = self.root / m; (h / DATA).mkdir(parents=True); self.homes[m] = h
            for f, t in files.get(m, {}).items(): (h / DATA / f).write_text(t)
    def path(self, mac, f): return self.homes[mac] / DATA / f
    def read(self, mac, f): return self.path(mac, f).read_text() if self.path(mac, f).exists() else ""
    def shared(self): return sorted(self.drive.glob("Jarvis sync *"))
    def type(self, mac, *say, **env):
        h = self.homes[mac]
        e = {"HOME": str(h), "CFFIXED_USER_HOME": str(h), "PATH": "/usr/bin:/bin", "JARVIS_TEST_UPDATE": "file:///nowhere", "TMPDIR": os.environ.get("TMPDIR", "/tmp"),
             "JARVIS_TEST_BACKUP": str(self.drive), "JARVIS_TEST_PASSWORD": "made-up-word-1", **self.env, **env}
        try:
            r = subprocess.run([str(APP), "--say", *say], env=e, capture_output=True, text=True, timeout=60)
            if r.returncode: self.bad.append(f"Mac {mac} ended with {r.returncode}")
            out = r.stdout + r.stderr
        except subprocess.TimeoutExpired: out = ""; self.bad.append(f"Mac {mac} did not end")
        self.out += f"[{mac}] {out}"
        self.said[mac] = "\n".join(l for l in out.split("\n") if not l.startswith("> "))
        return self.said[mac]

def run_macs(c, top):
    w = World(top, c["files"], c["env"])
    for s in c["steps"]:
        if callable(s): s(w)
        else: w.type(*s)
    m = c["check"](w)
    if m: w.bad.append(m)
    return c["name"], w.bad, w.out

def tools_in(home, names):
    d = home / ".local/bin"; d.mkdir(parents=True)
    log = home / "sent.log"
    body = {
        "claude": f'#!/bin/sh\n{{ echo "$@"; cat; }} >> "{log}"\n[ -f "{home}/fail" ] && exit 1\necho "Fine answer."\n',
        "codex": f'#!/bin/sh\n{{ echo "$@"; cat; }} >> "{log}"\necho "Fine answer."\n',
        "op": '#!/bin/sh\necho "$@" >> "%s"\necho 123456\n' % (home / "op.log"),
    }
    for n in names:
        (d / n).write_text(body[n]); (d / n).chmod(0o755)

def run(c, top):
    if "steps" in c: return run_macs(c, top)
    home = pathlib.Path(tempfile.mkdtemp(dir=top)); data = home / DATA; data.mkdir(parents=True)
    for f, t in c["files"].items():
        p = home / f[2:] if f.startswith("~/") else data / f
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(t if isinstance(t, bytes) else t.encode())
    tools_in(home, c["tools"])
    if c.get("setup"): c["setup"](home)
    env = {"HOME": str(home), "CFFIXED_USER_HOME": str(home), "PATH": "/usr/bin:/bin", "JARVIS_TEST_UPDATE": "file:///nowhere", "TMPDIR": os.environ.get("TMPDIR", "/tmp")}
    env.update({k: v.replace("~", str(home)) for k, v in c["env"].items()})
    bad = []
    try:
        r = subprocess.run([str(APP), "--say", *[s.replace("~HOME", str(home)) for s in c["say"]]], env=env, capture_output=True, text=True, timeout=60)
        out = r.stdout + r.stderr
        if r.returncode: bad.append(f"ended with {r.returncode}")
    except subprocess.TimeoutExpired as e:
        out = (e.stderr or b"").decode(errors="replace"); bad.append("did not end")
    # What was typed is printed too ("> ..."), so only the answers count.
    said = "\n".join(l for l in out.split("\n") if not l.startswith("> "))
    # An app that does nothing must not pass.
    if not (c["see"] or c["has"] or c["sent"] or c["check"]) and not said.strip(): bad.append("said nothing at all")
    for t in c["see"]:
        if t not in said: bad.append(f"did not say: {t}")
    for t in c["never"]:
        if t in said: bad.append(f"said: {t}")
    read = lambda f: (home / f[2:] if f.startswith("~/") else data / f).read_text(errors="replace") if (home / f[2:] if f.startswith("~/") else data / f).exists() else ""
    for f, t in c["has"].items():
        for one in ([t] if isinstance(t, str) else t):
            if one not in read(f): bad.append(f"{f} lacks: {one}")
    for f, t in c["lacks"].items():
        for one in ([t] if isinstance(t, str) else t):
            if one in read(f): bad.append(f"{f} has: {one}")
    sent = (home / "sent.log").read_text() if (home / "sent.log").exists() else ""
    if c["sent"] and c["sent"] not in sent: bad.append(f"never asked online: {c['sent']}")
    if c["unsent"] and sent: bad.append(f"went online: {sent[:200]}")
    if c["check"]:
        m = c["check"](home, data, said)
        if m: bad.append(m)
    return c["name"], bad, out

CLAUDE = {"settings.txt": "writer\tclaude\nask\tclaude\nnews seen\tall\n"}
ON = {"settings.txt": "always\ton\nnews seen\tall\n"}
ON_CLAUDE = {"settings.txt": "always\ton\nwriter\tclaude\nask\tclaude\n"}

exec((pathlib.Path(__file__).parent / "cases.py").read_text())

if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if a != "-v"]
    todo = [c for c in CASES if not want or any(w in c["name"] for w in want)]
    top = tempfile.mkdtemp(prefix="jarvis-test-")
    try:
        with concurrent.futures.ThreadPoolExecutor(8) as pool: done = list(pool.map(lambda c: run(c, top), todo))
    finally:
        shutil.rmtree(top, ignore_errors=True)
    for name, bad, out in done:
        if bad or "-v" in sys.argv: print(("FAIL " if bad else "ok   ") + name)
        for b in bad: print("     " + b)
        if bad or "-v" in sys.argv: print("\n".join("     | " + l for l in out.strip().split("\n") if l.strip())[:3000])
    fails = sum(1 for _, b, _ in done if b)
    print(f"{len(done) - fails} of {len(done)} cases passed")
    sys.exit(1 if fails else 0)
