# ---- tasks and reminders
case("tasks: add, see, finish, undo", "add a task, buy milk tomorrow", "@esc", "what's next", "@esc", "done with the milk", "@esc", "undo", see=["Added: Buy milk (tomorrow)", "1 to do", "Done: Buy milk", "Undone."], has={"tasks.txt": "open\t"})
case("tasks: finish one that is not there", "add a task, buy milk", "@esc", "done with 7", see=["Which one?"], has={"tasks.txt": "open"}, lacks={"tasks.txt": "done"})
case("tasks: undo with nothing to undo", "undo", see=["There is nothing to undo."])
case("tasks: too long", "add a task, " + "x" * 400, see=["too long"], lacks={"tasks.txt": "xxx"})
case("tasks: a damaged file is left alone", "add a task, buy milk", files={"tasks.txt": "this is not a task list\n"}, never=["Added"], has={"tasks.txt": "this is not a task list"}, see=["could not read"])
case("tasks: tabs and Hindi stay in one line", "add a task, दूध लाना है tomorrow", see=["दूध"], has={"tasks.txt": "दूध"})
case("tasks: a reminder with a time", "remind me to call mum at 5 pm", see=["I'll remind you at 5:00 pm"])
case("tasks: a reminder without a time says so", "remind me to pay rent", see=["Add a time"])
case("tasks: a time that is over today", "remind me to wake up today at 0:01", see=["already over today"], never=["I'll remind you"])
case("tasks: two times as a voice writes them", "remind me to call mum tomorrow at 7 30 pm", "@esc", "remind me to call dad tomorrow at five thirty pm", see=["7:30 pm", "5:30 pm"])
case("tasks: nonsense time is no time", "remind me to go at 25:99", never=["I'll remind you at"])

# ---- the menu
case("menu: opens and closes", "@tap", "@esc", see=["Fix my text", "Health nudges", "Talk without keys", "Settings"])
case("menu: a search finds the feature", "@type backup", see=["Backup"])
case("menu: nonsense offers the three ways", "@type zxqv blorp", see=["Ask your Mac", "Fix my text", "Add a task"])
case("menu: typed text stays when nothing was heard", "@type buy milk for the party", "@deaf", see=["[buy milk for the party]"])
case("menu: help", "help", see=["THREE THINGS", "Jarvis"])

# ---- fix my text
case("fix: with Claude", "fix my text: he go to school", files=CLAUDE, see=["Fine answer."], sent="he go to school")
case("fix: nobody chosen asks who, keeps the text", "fix my text: he go to school", see=["Who should fix text"], unsent=True)
case("fix: private text goes to nobody", "fix my text: my password is blue-horse-77", files=CLAUDE, unsent=True, never=["Fine answer."], lacks={"recent.txt": "blue-horse"})
case("fix: empty clipboard", "@copied ", "@fix", files=CLAUDE, unsent=True)
case("fix: too long", "fix my text: " + "word " * 1500, files=CLAUDE, unsent=True, see=["too long"])
case("fix: Claude fails", "fix my text: he go to school", files={**CLAUDE, "~/fail": ""}, never=["Fine answer."], see=["did not answer", "Your own text is copied"])
case("fix: Claude is not installed", "connect claude", tools=(), see=["Install Claude Code"], lacks={"settings.txt": "claude"})

# ---- ask an AI
case("ask: Claude", "ask, what is rust", files=CLAUDE, see=["Fine answer."], sent="what is rust")
case("ask: a card number goes to nobody", "ask, is 4111 1111 1111 1111 my card", files=CLAUDE, unsent=True)
case("ask: too long", "ask, " + "why " * 3000, files=CLAUDE, unsent=True)
case("ask: Claude fails", "ask, what is rust", files={**CLAUDE, "~/fail": ""}, never=["Fine answer."], see=["did not answer"])
case("ask: copy with no answer yet", "copy that", see=["There is no answer to copy yet."])

# ---- my day
case("day: note, quote, see, share", "note, the demo went well", "@esc", "quote, less but better", "@esc", "my day", see=["Kept for today: The demo went well", "Less but better"], has={"days.txt": ["The demo went well", "Less but better"]}, lacks={"recent.txt": "demo"})
case("day: a password is not kept", "note, my password is blue-horse-77", see=["private"], lacks={"days.txt": "blue-horse"})
case("day: a damaged file is left alone", "note, hello", files={"days.txt": b"\xff\xfe\x00broken"}, never=["Kept for today"], see=["could not read"])
case("day: empty day", "my day", never=["done:"])

# ---- shortcuts
case("shortcuts: add, use, remove", "shortcut hi = run echo hello", "@esc", "hi", "@esc", "remove shortcut hi", see=["Done. Say or type", "hello", "Removed hi."], lacks={"shortcuts.txt": "hi"})
case("shortcuts: two in a row in the same list", "shortcut one = copy A", "shortcut two = copy B", has={"shortcuts.txt": ["one\tcopy A", "two\tcopy B"]}, lacks={"shortcuts.txt": "shortcut"})
case("shortcuts: a built-in command cannot be taken", "shortcut my tasks = run touch ~HOME/bad", "@esc", "my tasks", see=["already does something here"], check=lambda h, d, s: "ran" if (h / "bad").exists() else None)
case("shortcuts: a password is refused", "shortcut pin = copy my password is hunter2", see=["That looks private"], lacks={"shortcuts.txt": "hunter2"})
case("shortcuts: a normal path is fine", "shortcut go = run ls /private/tmp", see=["Done. Say or type"])
case("shortcuts: strange links are refused", "shortcut x = open javascript:alert(1)", "@esc", "shortcut y = open file:///etc/passwd", see=["Not that one"], lacks={"shortcuts.txt": ["javascript", "file:"]})
case("shortcuts: a file that is gone", "shortcut old = open /no/such/file", "@esc", "old", see=["I could not find"])
case("shortcuts: a program that fails", "shortcut bad = run exit 3", "@esc", "shortcut worse = run false", "@esc", "worse", see=["Stopped with an error."])
case("shortcuts: the example in the app works", "my shortcuts", "team = open https://meet.example.com/team", "@esc", "team", see=["team = open", "Opened https://meet.example.com/team"], has={"shortcuts.txt": "team\topen"})
case("shortcuts: a program from a backup is asked about once", "up", "@2", "@esc", "up", files={"shortcuts.txt": "up\tcheck echo from-backup\n"}, see=["came from a backup", "from-backup"], has={"shortcuts.txt": "up\trun echo"})
case("shortcuts: a program from a backup, answered no", "up", "@1", files={"shortcuts.txt": "up\tcheck echo from-backup\n"}, see=["came from a backup"], has={"shortcuts.txt": "up\tcheck"})
case("shortcuts: remove one that is not there", "remove shortcut nothing", see=["I have no shortcut called nothing."])
case("shortcuts: broken lines are skipped", "my shortcuts", files={"shortcuts.txt": "garbage\n\t\nok\tcopy fine\n"}, see=["Ok"], has={"shortcuts.txt": "garbage"})

# ---- recent
case("recent: again with Enter", "add a task, buy milk", "@esc", "recent", see=["add a task, buy milk"])
case("recent: nothing private in it", "private, passport number", "@esc", "note, she is ill", "@esc", "code for github", "@esc", "fix my text: i hate it", "@esc", "my pin is 4321", "@esc", "recent", lacks={"recent.txt": ["passport", "ill", "github", "hate", "4321"]})

# ---- talk without keys
case("jarvis: off means deaf", "@heard Jarvis, add a task, buy milk", "add a task, by hand", has={"tasks.txt": "y hand"}, lacks={"tasks.txt": "milk"})
case("jarvis: does what is said", "always on", "@esc", "@heard Jarvis, add a task, buy milk", see=["Added: Buy milk"], has={"tasks.txt": "Buy milk"})
case("jarvis: talk without the name leaves nothing", "always on", "@esc", "@heard my password is tiger lily", "@heard add a task, buy milk", "@heard Travis, add a task, buy milk", files=ON_CLAUDE, unsent=True, never=["Added"], lacks={"tasks.txt": "milk", "recent.txt": ["tiger", "milk"], "days.txt": "tiger"})
case("jarvis: the name, a pause, the wish", "always on", "@esc", "@heard Jarvis.", "@heard add a task, buy milk", see=["Yes?", "Added: Buy milk"])
case("jarvis: more after a pause", "always on", "@esc", "@heard Jarvis, add a task, call the bank", "@heard also tomorrow at 5", "@heard actually at 6", see=["(tomorrow)"], has={"tasks.txt": "all the bank at 6"}, lacks={"tasks.txt": "at 5"})
case("jarvis: to morrow is tomorrow", "always on", "@esc", "@heard Jarvis, add a task, call the bank", "@heard also to morrow at five", see=["(tomorrow)"], lacks={"tasks.txt": "morrow"})
case("jarvis: other people's talk is not joined", "always on", "@esc", "@heard Jarvis, add a task, call the bank", "@heard Oh, the kids are home early", "@heard Two", "@heard No, she never told me that", has={"tasks.txt": "all the bank\n"}, lacks={"tasks.txt": ["kids", "Two", "she"]})
case("jarvis: a question online is never added to", "always on", "@esc", "@heard Jarvis, ask why is the sky blue", "@heard Oh, I forgot, Priya is leaving", "@heard also Priya is leaving", files=ON_CLAUDE, sent="why is the sky blue", check=lambda h, d, s: "Priya went online" if "Priya" in (h / "sent.log").read_text() else None, lacks={"recent.txt": "Priya"})
case("jarvis: not you ends it", "always on", "@esc", "@heard Jarvis, add a task, call the bank", "@heard not you", "@heard also the kids are home", lacks={"tasks.txt": "kids"}, has={"tasks.txt": "all the bank"})
case("jarvis: at most two more", "always on", "@esc", "@heard Jarvis, add a task, buy milk", "@heard also eggs", "@heard also bread", "@heard also beer", has={"tasks.txt": "eggs and bread"}, lacks={"tasks.txt": "beer"})
case("jarvis: too long to add keeps the first", "always on", "@esc", "@heard Jarvis, add a task, " + "carry the box " * 20, "@heard also " + "buy more bananas " * 5, has={"tasks.txt": "arry the box"}, lacks={"tasks.txt": "bananas"})
case("jarvis: short talk between people is not joined", "always on", "@esc", "@heard Jarvis, add a task, call the bank", "@heard and she left", "@heard and yes he did", "@heard plus he is drunk", "@heard actually she is pregnant", "@heard also the baby is asleep", "@heard and the kids", has={"tasks.txt": "all the bank\n"})
case("jarvis: and eggs", "always on", "@esc", "@heard Jarvis, add a task, buy milk", "@heard and eggs", has={"tasks.txt": "uy milk and eggs\n"})
case("jarvis: actually something else", "always on", "@esc", "@heard Jarvis, add a task, call the bank", "@heard I meant call the school", has={"tasks.txt": "all the school\n"}, lacks={"tasks.txt": "bank"})
case("jarvis: actually forget it", "always on", "@esc", "add a task, keep me", "@esc", "@heard Jarvis, add a task, call the bank", "@heard actually forget it", has={"tasks.txt": "eep me"}, lacks={"tasks.txt": "bank"})
case("jarvis: forget it takes nothing older back", "add a task, old important one", "@esc", "always on", "@esc", "@heard Jarvis, my tasks", "@heard actually forget it", see=["Added: Old important one"], never=["Undone."], has={"tasks.txt": "ld important one"})
case("jarvis: the question says what it will do", "always on", "@esc", "@heard Jarvis, stop nudges", "@esc", "@heard Jarvis, answer with codex", see=["2 Turn off all health nudges", "2 Let Codex"], never=["Fix the text you selected"])
case("jarvis: talk is not put on a shopping list", "always on", "@esc", "@heard Jarvis, add a task, buy milk", "@heard and mum died", "@heard and John hates me", has={"tasks.txt": "uy milk\n"})
case("jarvis: typed text is still there after", "always on", "@esc", "@type a long text I am writing", "@heard Jarvis, add a task, buy milk", "@esc", "@tap", see=["Added: Buy milk", "[a long text I am writing]"])
case("jarvis: a voice does not stop the health nudges", "always on", "@esc", "@heard Jarvis, stop nudges", see=["needs your hand"], lacks={"settings.txt": "nudge\toff"})
case("jarvis: copy that", "always on", "@esc", "ask, what is rust", "@esc", "@heard Jarvis, copy that", files=CLAUDE, never=["copy that…", "no answer to copy"], see=["Fine answer."])
case("jarvis: another change in between ends it", "always on", "@esc", "@heard Jarvis, add a task, buy milk", "add a task, by hand", "@heard also tomorrow", has={"tasks.txt": ["Buy milk", "By hand"]}, check=lambda h, d, s: "a task went" if (d / "tasks.txt").read_text().count("open") != 2 else None)
case("jarvis: a voice does not change who answers", "always on", "@esc", "@heard Jarvis, connect Claude", files=ON, see=["needs your hand", "1 Don't"], lacks={"settings.txt": "claude"})
case("jarvis: then a click does", "always on", "@esc", "@heard Jarvis, connect Claude", "@2", files=ON, has={"settings.txt": "writer\tclaude"})
case("jarvis: a voice does not stop updates or the backup", "always on", "@esc", "@heard Jarvis, turn off updates", "@heard Jarvis, turn off backup", files={"settings.txt": "always\ton\nbackup\t/tmp\n"}, lacks={"settings.txt": "updates\toff"}, has={"settings.txt": "backup\t/tmp"}, see=["needs your hand"])
case("jarvis: a voice does not send the selected text online", "always on", "@esc", "@heard Jarvis, fix my text", files=ON_CLAUDE, env={"JARVIS_TEST_SELECTED": "We will fire Sunil"}, unsent=True, see=["needs your hand"])
case("jarvis: a voice does not get a login code", "always on", "@esc", "@heard Jarvis, code for GitHub", files=ON, check=lambda h, d, s: "asked 1Password" if (h / "op.log").exists() else None, see=["needs your hand"])
case("jarvis: a voice does not run a program", "always on", "@esc", "@heard Jarvis, deploy", files={**ON, "shortcuts.txt": "deploy\trun touch ran-it\n"}, see=["a voice alone is not enough", "1 Don't"], check=lambda h, d, s: "ran" if list(h.rglob("ran-it")) or pathlib.Path("ran-it").exists() else None)
case("jarvis: a voice does not open a program file", "always on", "@esc", "@heard Jarvis, rocket", files={**ON, "shortcuts.txt": "rocket\topen ~/x.command\n", "~/x.command": "echo hi"}, see=["opens only pages, folders and apps"], never=["Opened"])
case("jarvis: a voice opens a page", "always on", "@esc", "@heard Jarvis, standup", files={**ON, "shortcuts.txt": "standup\topen https://example.com\n"}, see=["Opened https://example.com"])
case("jarvis: a voice never opens Private", "always on", "@esc", "@heard Jarvis, my pin is 4321", files=ON, lacks={"recent.txt": "4321"}, never=["Added"])
case("jarvis: a locked Mac does not listen", "always on", "@esc", "@heard Jarvis, add a task, buy milk", env={"JARVIS_TEST_LOCKED": "1"}, lacks={"tasks.txt": "milk"}, see=["Say \"Jarvis"])
case("jarvis: stop in the room does not close what I type", "always on", "@esc", "@type a long text I am writing", "@heard Stop", see=["[a long text I am writing]"])
case("jarvis: types only between start and stop", "always on", "@esc", "@heard hello one", "@heard Jarvis, start typing", "@heard hello two", "@heard stop typing", "@heard hello three", see=["typed: hello two"], never=["hello one", "hello three"])
case("jarvis: names that would wake it all day", "your name is Friday", "@esc", "your name is what", "@esc", "your name is Al", lacks={"settings.txt": "wake word"}, see=["I need one word"])
case("jarvis: another name", "your name is Ziggy", "@esc", "always on", "@esc", "@heard Jarvis, add a task, buy milk", "@heard Ziggy, add a task, buy eggs", has={"tasks.txt": "Buy eggs"}, lacks={"tasks.txt": "milk"})

# ---- voice notes
def recorded(h, d, s):
    kept = list((d / "Recordings").glob("*"))
    if not any(p.suffix in (".caf", ".m4a") for p in kept): return "no sound"
    words = "".join(p.read_text() for p in kept if p.suffix == ".txt")
    if "We ship on Monday" not in words: return "the words are not in it"
case("record: words, sound, nothing else", "record", "@heard We ship on Monday", "stop recording", see=["Recording."], lacks={"tasks.txt": "milk"}, check=recorded)
case("record: only its owner can open the folder", "record", "@heard hello there", "stop recording", check=lambda h, d, s: "others can open it" if (d / "Recordings").stat().st_mode & 0o077 else None)
case("record: stop with nothing running", "stop recording", never=["Saved."])

# ---- health nudges and the pet
case("nudges: add, change, stop", "water every 3 hours", "@esc", "health", "@esc", "stop water nudges", "@esc", see=["every 3 hours", "Paused. No more Water nudges."])
case("nudges: strange times", "water every 0 hours", "@esc", "water every 99999 minutes", "@esc", "move every banana", lacks={"nudges.txt": ["every 0", "99999", "banana"]})
case("nudges: a damaged file is kept", "health", files={"nudges.txt": "garbage\n"}, has={"nudges.txt": "garbage"}, see=["cannot read"])
case("nudges: the card, done and later", "@card water every 3 hours", "@card did", "@card water every 3 hours", "@card later", see=["in 10 minutes"])
case("pet: choose and name", "my pet", "@2", "@esc", "call my pet Coco", see=["Dog", "Coco"], has={"settings.txt": "Coco"})

# ---- private and login codes
case("private: the list has names, not values", "private save passport number = X1234567", "@esc", "private, list", see=["passport number"], never=["X1234567"])
case("private: values never reach the plain files", "private save bank pin = 4321", "@esc", "recent", check=lambda h, d, s: "4321 is in a plain file" if any(b"4321" in p.read_bytes() for p in d.rglob("*") if p.is_file()) else None)
case("codes: needs 1Password", "code for github", tools=(), never=["123456"])
case("codes: strange site names do no harm", "code for ; touch ~HOME/bad", check=lambda h, d, s: "ran" if (h / "bad").exists() else None)

# ---- backup
B = {"JARVIS_TEST_BACKUP": "~", "JARVIS_TEST_PASSWORD": "made-up-word-1"}
def locked(h, d, s):
    kept = [p for p in h.rglob("*") if p.is_file() and "jarvis" in p.name.lower() and DATA not in str(p)]
    if not kept: return "no backup file"
    if any(b"Buy milk" in p.read_bytes() for p in kept): return "the backup can be read without the password"
case("backup: written and locked", "add a task, buy milk", "@esc", "set up backup", env=B, see=["Back"], check=locked)
G = "~/Library/CloudStorage/GoogleDrive-sam@example.com/My Drive/x"
case("backup: the drive comes first", "add a task, buy milk", "@esc", "set up backup", "@1", files={G: "", "~/Library/Mobile Documents/com~apple~CloudDocs/x": ""}, env=B, see=["1 Google Drive", "2 iCloud Drive", "3 Another folder", "My Drive/Jarvis"], has={"settings.txt": "My Drive/Jarvis"}, check=locked)
case("backup: Don't changes nothing", "set up backup", "@3", files={G: ""}, env=B, see=["1 Google Drive"], lacks={"settings.txt": "backup\t/"})
case("backup: off", "set up backup", "@esc", "turn off backup", env=B, see=["Backup is off."])
case("backup: no folder picked", "set up backup", see=["Nothing changed."], lacks={"settings.txt": "backup\t/"})
case("backup: restore of a file that is none", "restore", env={**B, "JARVIS_TEST_PICK": "~/Jarvis 2026-12-01 09.00.jarvisbackup"}, files={"~/Jarvis 2026-12-01 09.00.jarvisbackup": "hello", "tasks.txt": "open\t-\tKeep me\n"}, has={"tasks.txt": "Keep me"}, never=["Restored"])

# ---- sync between Macs
def same(*want, lacks=(), f="tasks.txt", on="ab"):
    def look(w):
        for m in on:
            for t in want:
                if t not in w.read(m, f): return f"Mac {m} lacks {t!r} in {f}: {w.read(m, f)!r}"
            for t in lacks:
                if t in w.read(m, f): return f"Mac {m} still has {t!r} in {f}"
    return look
def all_of(*checks): return lambda w: next((m for m in (c(w) for c in checks) if m), None)
def says(mac, t): return lambda w: None if t in w.said[mac] else f"Mac {mac} did not say {t!r}: {w.said[mac][-300:]!r}"
MILK, BREAD = {"tasks.txt": "open\t-\tMilk\n"}, {"tasks.txt": "open\t-\tBread\n"}
AB = {"a": MILK, "b": BREAD}
JOIN = (("a", "set up sync"), ("b", "set up sync"), ("a", "sync now"))

macs("sync: two Macs become one list", *JOIN, files=AB, check=all_of(same("Milk", "Bread"), says("a", "In sync with 1 other Mac."), says("b", "In sync with 1 other Mac.")))
macs("sync: three Macs, and nothing twice", *JOIN, ("c", "set up sync"), ("a", "sync now"), ("b", "sync now"), ("a", "sync now"), files={**AB, "c": {"tasks.txt": "open\t-\tEggs\n"}},
    check=all_of(same("Milk", "Bread", "Eggs", on="abc"), lambda w: None if all(w.read(m, "tasks.txt").count("\n") == 3 for m in "abc") else "a task is there twice"))
macs("sync: done on one is done on the other", *JOIN, ("b", "done with milk", "@esc", "sync now"), ("a", "sync now"), files=AB, check=same("done\t", "Bread", lacks=["open\t-\tMilk"]))
macs("sync: undo travels too", *JOIN, ("b", "add a task, wrong one", "@esc", "sync now", "@esc", "undo", "@esc", "sync now"), ("a", "sync now"), files=AB, check=same("Milk", lacks=["rong one"]))
macs("sync: both change while apart", *JOIN, ("a", "add a task, from a"), ("b", "add a task, from b", "@esc", "done with milk", "@esc", "sync now"), ("a", "sync now"), ("b", "sync now"), files=AB,
    check=same("rom a", "rom b", "Bread", lacks=["open\t-\tMilk"]))
macs("sync: a wrong password gets nothing", ("a", "set up sync"), lambda w: w.type("b", "set up sync", JARVIS_TEST_PASSWORD="another-word-22"), ("a", "sync now"), files=AB,
    check=all_of(same("Bread", lacks=["Milk"], on="b"), same("Milk", lacks=["Bread"], on="a"), says("b", "That is not the password"), lambda w: None if len(w.shared()) == 1 else "the wrong one wrote a file"))
macs("sync: nobody can read it in the drive", *JOIN, files=AB, check=lambda w: None if len(w.shared()) == 2 and not any(b"Milk" in f.read_bytes() or b"Bread" in f.read_bytes() for f in w.shared()) else "missing, or readable")
macs("sync: a damaged file changes nothing", *JOIN, lambda w: [f.write_bytes(f.read_bytes()[:-9] + b"damaged!!") for f in w.shared()], ("a", "sync now"), files=AB, check=all_of(same("Milk", "Bread"), says("a", "I can't open")))
macs("sync: half a file changes nothing", *JOIN, lambda w: [f.write_bytes(f.read_bytes()[:40]) for f in w.shared()], ("a", "sync now"), files=AB, check=same("Milk", "Bread"))
macs("sync: an old file coming back changes nothing", *JOIN, lambda w: setattr(w, "old", {f: f.read_bytes() for f in w.shared()}), ("b", "done with milk", "@esc", "sync now"), ("a", "sync now"),
    lambda w: [f.write_bytes(t) for f, t in w.old.items()], ("a", "sync now"), ("b", "sync now"), files=AB, check=same("done\t", lacks=["open\t-\tMilk"]))
macs("sync: the folder is gone", *JOIN, lambda w: w.drive.rename(w.root / "elsewhere"), ("a", "sync now"), files=AB, check=all_of(same("Milk", "Bread"), says("a", "I can't find the shared folder")))
macs("sync: a lost list comes back", *JOIN, lambda w: w.path("a", "tasks.txt").unlink(), ("a", "sync now"), ("b", "sync now"), files=AB, check=same("Milk", "Bread"))
macs("sync: a list that cannot be read stays as it is", *JOIN, lambda w: w.path("a", "tasks.txt").write_bytes(b"\xff\xfe broken"), ("a", "sync now"), ("b", "sync now"), files=AB,
    check=all_of(same("Milk", "Bread", on="b"), lambda w: None if w.path("a", "tasks.txt").read_bytes() == b"\xff\xfe broken" else "it was written over"))
macs("sync: off means off", *JOIN, ("b", "turn off sync"), ("a", "add a task, only a", "@esc", "sync now"), ("b", "sync now"), files=AB, check=all_of(same("Milk", "Bread", lacks=["nly a"], on="b"), says("b", "Sync is off.")))
macs("sync: not set up", ("a", "sync now"), files=AB, check=says("a", "Sync is off."))
macs("sync: settings and accounts of one Mac stay there", *JOIN, files={"a": {"settings.txt": "writer\tclaude\nalways\ton\npet\tFox\n", "accounts.txt": "GitHub\n"}, "b": {}},
    check=all_of(same("pet\tFox", f="settings.txt"), same("writer", "always", f="settings.txt", on="a"), same(lacks=["writer\tclaude", "always\ton"], f="settings.txt", on="b"), lambda w: "accounts travelled" if "GitHub" in w.read("b", "accounts.txt") else None))
macs("sync: Private never travels", lambda w: w.path("a", "private.bin").write_bytes(b"made up"), *JOIN, files=AB, check=lambda w: "Private is on the other Mac" if w.path("b", "private.bin").exists() else None)
macs("sync: a program from another Mac asks first", *JOIN, ("b", "hello"), files={"a": {"shortcuts.txt": "hello\trun touch ~/ran\nsig\tcopy Hi\n"}},
    check=all_of(same("hello\tcheck touch", "sig\tcopy Hi", f="shortcuts.txt", on="b"), same("hello\trun touch", f="shortcuts.txt", on="a"), lambda w: "it ran" if (w.homes["b"] / "ran").exists() else None))
macs("sync: nudges come once and keep their own time", *JOIN, ("b", "stop water nudges", "@esc", "sync now"), ("a", "sync now"), ("b", "sync now"), files={"a": {"nudges.txt": "water\tevery 180\ton\t5\t\nstretch\tevery 60\ton\t7\t\n"}, "b": {"nudges.txt": "stretch\tevery 60\ton\t9\t\n"}},
    check=all_of(same("stretch\tevery 60\ton", lacks=["water\tevery 180\ton"], f="nudges.txt"), lambda w: None if all(w.read(m, "nudges.txt").count("stretch") == 1 for m in "ab") else "twice"))
macs("sync: restoring adds and removes nothing elsewhere", ("a", "set up backup"), *JOIN, ("a", "add a task, later one", "@esc", "sync now"), ("b", "sync now"), ("a", "restore", "@esc", "sync now"), ("b", "sync now"), files=AB, check=same("Milk", "Bread", "ater one"))
def muddle(seed):
    """Three Macs, random changes, syncing now and then. In the end all are the same, and nothing that nobody removed is lost."""
    def go(w):
        r = random.Random(seed); n = 0; gone = set(); w.keep = set()
        for m in "abc": w.type(m, "set up sync")
        for _ in range(24):
            m = r.choice("abc"); lines = w.read(m, "tasks.txt").splitlines()
            if r.random() < .6 or not lines:
                n += 1; lines.insert(r.randint(0, len(lines)), f"open\t-\tThing {n}"); w.keep.add(f"Thing {n}")
            elif r.random() < .5:
                t = lines.pop(r.randrange(len(lines))); gone.add(t.split("\t")[2])
            else:
                i = r.randrange(len(lines)); lines[i] = lines[i].replace("open", "done", 1)
            w.path(m, "tasks.txt").write_text("".join(l + "\n" for l in lines))
            if r.random() < .6: w.type(r.choice("abc"), "sync now")
            else: w.type(m, "sync now")
        for m in "abcabcabc": w.type(m, "sync now")
        w.keep -= gone
    return go
def settled(w):
    all = [sorted(w.read(m, "tasks.txt").splitlines()) for m in "abc"]
    if not all[0] == all[1] == all[2]: return f"not the same: {all}"
    if len(set(all[0])) != len(all[0]): return "something is there twice"
    lost = [t for t in w.keep if not any(l.endswith("\t" + t) for l in all[0])]
    return f"lost: {lost}" if lost else None
for seed in (1, 2, 3, 4): macs(f"sync: a muddle, {seed}", muddle(seed), check=settled)
def alone(w):
    # Nobody types anything on b: it has to find the change by itself.
    t = threading.Thread(target=lambda: w.type("b", "@loop 24")); t.start(); time.sleep(2)
    w.type("a", "add a task, by itself", "@esc", "sync now"); t.join()
macs("sync: runs by itself", *JOIN, alone, files={"a": MILK, "b": {**BREAD, "settings.txt": "asked models\tyes\n"}}, check=same("y itself"))
ROUND = (("a", "sync now"), ("b", "sync now"), ("a", "sync now"))
def write(mac, f, t): return lambda w: w.path(mac, f).write_text(t)
def port_dir(w): d = w.root / "ports"; d.mkdir(exist_ok=True); return d
def live(w, macs="ab", odd=None, secs=12):
    """All run with nobody at them, a gets a task: how long until the others have it? The drive takes no part."""
    on = {"JARVIS_TEST_LIVE": str(port_dir(w))}
    ts = [threading.Thread(target=lambda m=m: w.type(m, f"@loop {secs}", **on)) for m in macs]
    for t in ts: t.start()
    time.sleep(4); w.drive.rename(w.root / "away")
    if odd: odd(w)
    w.path("a", "tasks.txt").write_text(w.read("a", "tasks.txt") + "open\t-\tRight now\n"); t0 = time.time()
    while time.time() - t0 < 6 and not all("Right now" in w.read(m, "tasks.txt") for m in macs): time.sleep(.02)
    w.took = time.time() - t0
    for t in ts: t.join()
def soon(w): return None if w.took < 1.5 else f"took {w.took:.1f} s"
READY = {"settings.txt": "asked models\tyes\n"}
LIVE = {"a": {**MILK, **READY}, "b": {**BREAD, **READY}, "c": READY}
macs("live: a change is there within a second", *JOIN, live, files=LIVE, check=all_of(soon, same("Right now", "Milk", "Bread")))
macs("live: three Macs", *JOIN, ("c", "set up sync"), lambda w: live(w, "abc"), files=LIVE, check=all_of(soon, same("Right now", "Milk", "Bread", on="abc"), lambda w: None if len({w.read(m, "tasks.txt").count("\n") for m in "abc"}) == 1 else "not the same"))
def knock(w):
    """Somebody on the network without the password: nonsense, a huge size, half a message, a silent line, an old locked file of another password."""
    for f in port_dir(w).iterdir():
        for junk in (b"hello", b"\xff\xff\xff\xff", b"\x00\x00\x01\x00abc", b"", b"\x00\x00\x00\x80NOSB" + os.urandom(124)):
            c = socket.create_connection(("127.0.0.1", int(f.read_text())), 3); c.sendall(junk); w.lines = getattr(w, "lines", []) + [c]
        c.settimeout(2)
        try: got = c.recv(10)
        except OSError: got = b""
        if got and not got.startswith(b"\x15\x03"): w.bad.append(  # a TLS alert says only "refused"
            f"a stranger got an answer: {got!r}")
macs("live: strangers bring and get nothing", *JOIN, lambda w: live(w, odd=knock), files=LIVE, check=all_of(soon, same("Right now", "Milk", "Bread"), lambda w: None if w.read("b", "tasks.txt").count("\n") == 3 else "something came in"))
macs("live: another password is another group", ("a", "set up sync"), lambda w: w.drive.rename(w.root / "d1"), lambda w: w.drive.mkdir(), lambda w: w.type("b", "set up sync", JARVIS_TEST_PASSWORD="another-word-22"), lambda w: live(w), files=LIVE,
    check=lambda w: "the lists met" if "Milk" in w.read("b", "tasks.txt") or "Right now" in w.read("b", "tasks.txt") or "Bread" in w.read("a", "tasks.txt") else None)
macs("live: off is off", *JOIN, ("b", "turn off sync"), live, files=LIVE, check=same("Milk", "Bread", lacks=["Right now"], on="b"))
def both(w): w.path("b", "tasks.txt").write_text(w.read("b", "tasks.txt") + "open\t-\tFrom b\n")
macs("live: both at the same moment", *JOIN, lambda w: live(w, odd=both), files=LIVE, check=all_of(soon, same("Right now", "From b", "Milk", "Bread")))
def fake(w):
    """b is gone, and somebody else answers under its name: says yes to everything, and keeps what it gets."""
    on = {"JARVIS_TEST_LIVE": str(port_dir(w))}; w.type("b", "@loop 3", **on)
    name = max(port_dir(w).iterdir(), key=lambda f: f.stat().st_mtime); got = []; s = socket.create_server(("127.0.0.1", 0)); s.settimeout(9); name.write_text(str(s.getsockname()[1]))
    def serve():
        try:
            while True:
                c, _ = s.accept(); c.settimeout(1)
                try: c.sendall(b"1"); got.append(c.recv(100000)); c.sendall(got[-1])
                except OSError: pass
        except OSError: pass
    t = threading.Thread(target=serve); t.start(); w.type("a", "add a task, for b only", "@esc", "@loop 5", "sync", **on); s.close(); t.join()
    if not got: w.bad.append("nobody called the stranger, so nothing was tested")
    if any(b"NOSB" in g or b"b only" in g or len(g) > 700 for g in got): w.bad.append("the stranger got the list")
    if "Live" in w.said["a"]: w.bad.append("says live with a stranger")
macs("live: a stranger under a known name gets nothing", *JOIN, fake, files=LIVE, check=lambda w: None)
def many(w): p = w.path("b", "tasks.txt"); [(p.write_text(p.read_text() + f"open\t-\tFast {i}\n"), time.sleep(.4)) for i in range(5)]
macs("live: many changes in a row all arrive", *JOIN, lambda w: live(w, odd=many), files=LIVE, check=all_of(soon, same("Right now", *[f"Fast {i}" for i in range(5)])))
OLDNEW = {"a": {"shortcuts.txt": "sig\tcopy AAA\n", "settings.txt": "pet\tCat\n"}, "b": {"shortcuts.txt": "sig\tcopy zzz\n", "settings.txt": "pet\tFox\n"}}
macs("sync: restore first, then the first Mac still wins", ("a", "set up backup", "@esc", "restore"), *JOIN, *ROUND, files=OLDNEW, check=all_of(same("copy AAA", lacks=["zzz"], f="shortcuts.txt"), same("pet\tCat", lacks=["Fox"], f="settings.txt")))
def aged(w):
    p = w.path("a", "sync.txt"); p.write_text("".join(l for l in p.read_text().splitlines(True) if l.count("\x1f") < 4 or l.split("\x1f")[1] == "1"))
    left = [f for f in w.shared() if " left " in f.name]
    if not left: w.bad.append("no left file")
    for f in left: os.utime(f, (time.time() - 100 * 86400,) * 2)
def drive2(w): w.drive.rename(w.root / "old-drive"); w.drive.mkdir()
macs("sync: another drive does not beat a newer change", *JOIN, lambda w: time.sleep(.1), write("b", "tasks.txt", "done\t-\tMilk\n"), write("b", "shortcuts.txt", "sig\tcopy NEWER\n"), drive2, ("a", "set up sync"), ("b", "set up sync"), *ROUND, files={"a": {"tasks.txt": "open\t-\tMilk\nopen\t-\tBread\n", "shortcuts.txt": "sig\tcopy old\n"}, "b": {}},
    check=all_of(same("done\t-\tMilk", lacks=["Bread", "open\t-\tMilk"]), same("NEWER", lacks=["old"], f="shortcuts.txt")))
FORGOT = {"JARVIS_TEST_PASSWORD": "a-word-i-know-now"}
macs("sync: one Mac, off, and on again with another password", ("a", "set up sync", "@esc", "turn off sync"), lambda w: w.type("a", "set up sync", **FORGOT), files=AB, check=lambda w: None if "first Mac" in w.said["a"] else "stuck")
macs("sync: forgot it while off, two Macs", *JOIN, ("b", "turn off sync"), lambda w: w.type("b", "set up sync", **FORGOT), lambda w: None if "new sync password" in w.said["b"] else w.bad.append("no way out told"), lambda w: w.type("b", "new sync password", **FORGOT), lambda w: w.type("a", "set up sync", **FORGOT), *ROUND, files=AB, check=same("Milk", "Bread"))
macs("sync: what a Mac left long ago brings nothing back", *JOIN, ("b", "turn off sync"), write("a", "tasks.txt", "open\t-\tKeep\n"), ("a", "sync now"), aged, ("a", "sync now"), ("a", "sync now"), files={"a": {"tasks.txt": "open\t-\tKeep\nopen\t-\tMilk\n"}, "b": {}}, check=same("Keep", lacks=["Milk"], on="a"))
macs("sync: going back does not double a finished task", ("a", "set up backup"), *JOIN, write("b", "tasks.txt", "done\t-\tMilk\n"), *ROUND, ("a", "turn off sync", "@esc", "restore", "@esc", "set up sync"), *ROUND, files={"a": MILK, "b": {}},
    check=lambda w: None if w.read("a", "tasks.txt").count("Milk") == 1 == w.read("b", "tasks.txt").count("Milk") else "Milk is there twice")
LONG = "".join(f"open\t-\tThing number {i}\n" for i in range(3000))
def quick(w):
    t = time.time(); w.type("b", "sync now"); w.took = time.time() - t
macs("sync: long lists", *JOIN, quick, files={"a": {"tasks.txt": LONG}, "b": BREAD}, check=all_of(same("Thing number 2999", "Bread"), lambda w: None if w.took < 5 else f"took {w.took:.1f} s"))
MANY = {"tasks.txt": "".join(f"open\t-\tThing {i}\n" for i in range(20))}
for name, left in (("emptied", ""), ("cut off", "open\t-\tThing 0\nopen\t-\tThing 1\n")):
    macs(f"sync: an {name} list is put back" if name[0] in "e" else f"sync: a {name} list is put back", *JOIN, write("a", "tasks.txt", left), ("a", "sync now"), lambda w: None if "so I put it back" in w.said["a"] else w.bad.append("did not say so"), *ROUND, files={"a": MANY, "b": BREAD},
        check=all_of(same("Thing 0", "Thing 19", "Bread"), lambda w, left=left: None if w.read("a", "tasks.txt.before-sync") == left else "no copy of what was left"))
macs("sync: a list cut in a line is not told to the others", *JOIN, write("a", "tasks.txt", "open\t-\tThing 0\nop"), *ROUND, write("a", "tasks.txt", "open\t-\tThing 0\n"), *ROUND, files={"a": MANY, "b": BREAD}, check=same("Thing 19", "Bread"))
macs("sync: a day log emptied is put back", *JOIN, write("a", "days.txt", ""), *ROUND, files={"a": {"days.txt": "".join(f"2026-12-31\tnote\tNote {i}\n" for i in range(9))}, "b": BREAD}, check=same("Note 0", "Note 8", f="days.txt"))
macs("sync: a Mac that joins replaces nothing", *JOIN, files={"a": {"shortcuts.txt": "sig\tcopy NEW\n", "settings.txt": "pet\tFox\n"}, "b": {"shortcuts.txt": "sig\tcopy old\nhi\tcopy Hi\n", "settings.txt": "pet\tCat\nwake word\tZiggy\n"}},
    check=all_of(same("sig\tcopy NEW", "hi\tcopy Hi", lacks=["old"], f="shortcuts.txt"), same("pet\tFox", "wake word\tZiggy", lacks=["Cat"], f="settings.txt")))
macs("sync: an old copy brings nothing back", *JOIN, ("a", "done with milk", "@esc", "sync now"), ("c", "set up sync"), *ROUND, files={**AB, "c": MILK}, check=same("done\t", lacks=["open\t-\tMilk"], on="abc"))
macs("sync: restore changes nothing on the others", ("a", "set up backup"), *JOIN, write("b", "shortcuts.txt", "sig\tcopy V2\n"), ("b", "done with milk", "@esc", "sync now"), ("a", "sync now", "@esc", "restore", "@esc", "sync now"), ("b", "sync now"),
    files={"a": {**MILK, "shortcuts.txt": "sig\tcopy V1\n"}, "b": BREAD}, check=all_of(same("sig\tcopy V2", lacks=["V1"], f="shortcuts.txt"), same("done\t", "Bread", lacks=["open\t-\tMilk"])))
macs("sync: restore brings back what was removed", *(("a", "set up backup"), *JOIN), write("a", "tasks.txt", "open\t-\tBread\n"), ("a", "sync now"), ("b", "sync now"), ("a", "restore", "@esc", "sync now"), ("b", "sync now"), files=AB, check=same("Milk", "Bread"))
MEDS = {"nudges.txt": "medicine\tat 540\ton\t5\tTake it\nmedicine\tat 1260\ton\t5\tTake it\n"}
macs("sync: medicine twice a day stays twice", *JOIN, files={"a": MEDS, "b": {}}, check=same("medicine\tat 540\ton", "medicine\tat 1260\ton", f="nudges.txt"))
macs("sync: pausing one of two leaves the other", *JOIN, write("b", "nudges.txt", MEDS["nudges.txt"].replace("540\ton", "540\toff")), *ROUND, files={"a": MEDS, "b": {}}, check=same("medicine\tat 540\toff", "medicine\tat 1260\ton", f="nudges.txt"))
for n in (1, 2, 3): macs(f"sync: a list of {n}, emptied from outside, is put back", *JOIN, write("a", "tasks.txt", ""), *ROUND, files={"a": {"tasks.txt": "".join(f"open\t-\tThing {i}\n" for i in range(n))}, "b": {}}, check=same("Thing 0", f"Thing {n - 1}"))
macs("sync: undo of the only task stays undone", *JOIN, ("a", "add a task, by mistake", "@esc", "sync now", "@esc", "undo", "@esc", "sync now"), ("b", "sync now"), check=same(lacks=["mistake"]))
WORDS = ["one", "two", "three", "four", "five"]
macs("sync: shortcuts I remove stay removed", *JOIN, ("a", *[x for k in WORDS[:4] for x in (f"remove shortcut {k}", "@esc")], "sync now"), ("b", "sync now"), files={"a": {"shortcuts.txt": "".join(f"{k}\tcopy {k}\n" for k in WORDS)}, "b": {}},
    check=same("five\tcopy", lacks=["one\tcopy", "four\tcopy"], f="shortcuts.txt"))
OLD3 = {"tasks.txt": "".join(f"open\t-\tOld {i}\n" for i in range(3))}
macs("sync: going back fully, then sync again, loses nothing", ("a", "set up backup"), *JOIN, write("a", "tasks.txt", "".join(f"open\t-\tFresh {i}\n" for i in range(12))), *ROUND, ("a", "turn off sync", "@esc", "restore", "@esc", "set up sync"), *ROUND, files={"a": OLD3, "b": {}}, check=same("Old 0", "Old 2", "Fresh 0", "Fresh 11"))
def older(w):
    p = w.path("b", "shortcuts.txt"); p.write_text("sig\tcopy older\n"); os.utime(p, (time.time() - 60,) * 2)
macs("sync: coming back does not beat what is newer", *JOIN, ("b", "turn off sync"), older, write("a", "shortcuts.txt", "sig\tcopy newer\n"), ("a", "sync now"), ("b", "set up sync"), *ROUND, files={"a": {"shortcuts.txt": "sig\tcopy first\n"}, "b": {}}, check=same("copy newer", lacks=["older"], f="shortcuts.txt"))
macs("sync: the last change of a Mac that leaves arrives", *JOIN, ("a", "add a task, last one", "@esc", "sync now", "@esc", "turn off sync"), ("b", "sync now"), files=AB, check=same("ast one", on="b"))
macs("sync: a new password reads first", *JOIN, ("b", "add a task, unread", "@esc", "sync now"), lambda w: w.type("a", "new sync password", "@esc", "sync now", JARVIS_TEST_PASSWORD="a-new-made-up-word"), files=AB, check=same("nread", on="a"))
macs("sync: a Mac that left is not counted", *JOIN, ("b", "turn off sync"), ("a", "sync now"), files=AB, check=all_of(says("a", "This is the only Mac so far."), lambda w: None if len([f for f in w.shared() if " left " not in f.name]) == 1 else "it still counts", same("Milk", "Bread")))
macs("sync: a copy the drive made is no Mac", *JOIN, lambda w: [(f.parent / (f.stem + " (1).jarvissync")).write_bytes(f.read_bytes()) for f in w.shared()], ("a", "sync now"), files=AB, check=says("a", "In sync with 1 other Mac."))
NEW = {"JARVIS_TEST_PASSWORD": "a-new-made-up-word"}
macs("sync: a new password", *JOIN, lambda w: w.type("a", "new sync password", **NEW), ("b", "add a task, meanwhile", "@esc", "sync now"), lambda w: w.type("b", "set up sync", **NEW), ("a", "sync now"), files=AB, check=all_of(same("Milk", "Bread", "eanwhile"), says("a", "In sync with 1 other Mac.")))
def twins(w):
    # Both set up before the drive has shown one the file of the other.
    w.type("a", "set up sync"); f = w.shared()[0]; f.rename(w.root / f.name); w.type("b", "set up sync"); (w.root / f.name).rename(f)
macs("sync: two first Macs", twins, ("a", "sync now"), lambda w: setattr(w, "one", w.said["a"]), ("a", "set up sync"), ("b", "sync now"), files=AB, check=all_of(same("Milk", "Bread"), lambda w: None if "on one of them only" in w.one else w.one, says("b", "In sync with 1 other Mac.")))
macs("sync: too long is said at once", ("a", "set up sync"), files={"a": {"tasks.txt": "".join(f"open\t-\tA very long thing {i} {'x' * 90}\n" for i in range(6000))}}, check=all_of(says("a", "too long"), lambda w: "says it is on" if "Sync is on" in w.said["a"] else None))
macs("sync: together too long stays readable", *JOIN, ("a", "what's next?"), files={m: {"tasks.txt": "".join(f"open\t-\t{m} long thing {i} {'x' * 60}\n" for i in range(4000))} for m in "ab"}, check=lambda w: "the list is unreadable" if "could not read" in w.said["a"] else None if len(w.read("a", "tasks.txt")) < 600000 else "too long")
macs("sync: by voice alone it is not turned off", *JOIN, ("a", "always on", "@esc", "@heard Jarvis, turn off sync", "@esc"), files=AB, check=same("sync\t/", f="settings.txt", on="a"))

# ---- updates
case("updates: no internet", "check for updates", see=["Looking for a new version"])
case("updates: off and on", "turn off updates", "@esc", "turn on updates", see=["Automatic updates are off"], has={"settings.txt": "updates\ton"})

# ---- fitness and usage
case("fitness: how to connect", "connect fitness", see=["claude"])
case("fitness: without Claude", "my fitness", tools=(), never=["Fine answer."])
case("usage: nothing there yet", "my usage", tools=(), never=["error"])

# ---- files
case("files: a text file", "@file", env={"JARVIS_TEST_FILE": "~/a.txt"}, files={"~/a.txt": "The pump needs oil."}, see=["a.txt"])
case("files: a program is no text", "@file", env={"JARVIS_TEST_FILE": "~/a.bin"}, files={"~/a.bin": b"\x00\x01\x02" * 50})
case("files: a file with a password goes to nobody", "@file", "@2", env={"JARVIS_TEST_FILE": "~/p.txt"}, files={**CLAUDE, "~/p.txt": "my password is blue-horse-77"}, unsent=True)
case("files: gone", "@file", env={"JARVIS_TEST_FILE": "~/none.txt"}, never=["none.txt has"])

# ---- keys
case("keys: change one", "shortcut for tasks is control option J", see=["now does"], has={"settings.txt": "key tasks"})
case("keys: too few keys", "shortcut for tasks is J", see=["Say two or more"], lacks={"settings.txt": "key tasks"})
case("keys: already used", "shortcut for tasks is control option F", see=["already does"], never=["now does"])
case("keys: no such feature", "shortcut for banana is control option J", never=["now does"])

# ---- settings
case("settings: every change is kept", "@set turn off updates", "@set =add water every 3 hours", "@set turn off nudges", "@set your name is Ziggy", "@set connect claude", "@set =pet Fox", has={"settings.txt": ["updates\toff", "nudge\toff", "wake word\tZiggy", "writer\tclaude", "pet\tFox"], "nudges.txt": "every 180"})
case("settings: nonsense changes nothing", "@set =add banana", "@set blorp", "@set your name is Al", "@set shortcut for tasks is J", "@set turn off updates", has={"settings.txt": "updates\toff"}, lacks={"settings.txt": ["banana", "blorp", "Al", "key tasks"], "nudges.txt": "banana"})
case("settings: Claude that is not there", "@set connect claude", "@set turn off updates", tools=(), has={"settings.txt": "updates\toff"}, lacks={"settings.txt": "writer\tclaude"})
case("settings: a broken settings file", "@settings 0 ~HOME/a.png", files={"settings.txt": b"\xff\xfe\x00\x01broken"}, check=lambda h, d, s: None if (h / "a.png").exists() else "no window")

# ---- the name from before
def old_name(w):
    new = w.homes["a"] / DATA; new.rename(new.parent / "NudgeOS")
def moved(w):
    old = w.homes["a"] / DATA; old = old.parent / "NudgeOS"
    return None if old.is_symlink() and (old / "tasks.txt").exists() else "the old folder is not a link to the new one"
macs("name: what NudgeOS kept is all there", old_name, ("a", "my tasks", "@esc", "add a task, a new one"), files={"a": {**MILK, "settings.txt": "asked models\tyes\npet\tFox\n"}}, check=all_of(moved, same("Milk", "new one", on="a"), same("pet\tFox", f="settings.txt", on="a")))
def both_names(w): (w.homes["a"] / DATA).parent.joinpath("NudgeOS").mkdir(); (w.homes["a"] / DATA).parent.joinpath("NudgeOS/tasks.txt").write_text("open\t-\tOld\n")
def empty_new(w): old_name(w); (w.homes["a"] / DATA).mkdir()
macs("name: an empty new folder does not hide the old one", empty_new, ("a", "my tasks"), files={"a": MILK}, check=all_of(moved, same("Milk", on="a")))
macs("name: a new folder is never replaced", both_names, ("a", "my tasks"), files={"a": MILK}, check=same("Milk", lacks=["Old"], on="a"))

# ---- what's new
case("news: looked at once, then none are new", "what's new", "@1", "@tour close", "what's new", see=["You have seen all of it", "Take the tour"], has={"settings.txt": "news seen"})
case("tour: the steps are done with the real keys", "take the tour", "@tap", "@loop 3", "@tour pet:Fox", "@tour next", "@tour close", has={"settings.txt": "Fox"})
case("tour: closing it leaves nothing behind", "take the tour", "@tour close", "@tour next", "@fix", "add a task, buy milk", see=["Added: Buy milk"])
case("tour: odd things from the page do nothing", "take the tour", "@tour back", "@tour pet:Nope", "@tour what", "my tasks", see=["to do"], files=MILK)
case("back: Esc goes back one step, then closes", "settings pets", "health", "@esc", see=["Fix my text"])
case("back: a list, then the menu, then nothing", "@tap", "my tasks", "@esc", see=["Add a task"], files=MILK)
case("back: from the help pages", "@tap", "help", "@esc", see=["Fix my text"])
def shut(h, d, s): return None if s.rstrip().endswith("2 Back |") else "something is still open"
case("back: a click elsewhere closes it, however deep", "health", "@away", check=shut)
case("back: an answer closes", "@tap", "add a task, buy milk", "@esc", "@esc", see=["Added: Buy milk"])
case("news: skip", "@tap", "@2", "@esc", "@tap", files={"settings.txt": "asked models\tyes\n"}, see=["See what's new"], has={"settings.txt": "settings"})
case("news: nothing is new to somebody new", "@first", "@esc", "@tap", never=["See what's new"])

# ---- first start
case("start: asks for a speech model", "@first", see=["What should turn your voice into words?"])
def no_write(h, d, s): return "said it was saved" if "Added:" in s else None
case("start: a disk that cannot be written", "add a task, buy milk", files={"tasks.txt/x": ""}, check=no_write)

# ---- a look at the screen: made-up pictures in place of the real one
SCREENS = pathlib.Path(__file__).parent / "screens"
def on_screen(name, windows="Demo|0|0|1|1", **env): return {"JARVIS_TEST_SCREEN": str(SCREENS / f"{name}.png"), "JARVIS_TEST_WINDOWS": windows, **env}
CHAT = "Slack, general|0.028|0.044|0.57|0.889;Notes|0.625|0.089|0.333|0.667"
NOTES_FIRST = "Notes|0.625|0.089|0.333|0.667;Slack, general|0.028|0.044|0.57|0.889"
SEES = {"settings.txt": "writer\tclaude\nask\tclaude\nscreen\tclaude\nnews seen\tall\n"}
SEES_ON = {"settings.txt": "always\ton\nwriter\tclaude\nask\tclaude\nscreen\tclaude\nnews seen\tall\n"}

def sent(must=(), never=(), first=None):
    def check(home, data, out):
        t = (home / "sent.log").read_text() if (home / "sent.log").exists() else ""
        lost = [m for m in must if m not in t] + [f"NOT {n}" for n in never if n in t]
        if first and not t.split("<screen>\n")[-1].startswith(first): lost.append(f"first window {first}")
        return f"sent text is wrong: {lost}\n{t[-900:]}" if lost else ""
    return check

def apart(home, data, out):
    t = (home / "sent.log").read_text() if (home / "sent.log").exists() else ""
    chat = t.split("Slack, general")[-1].split("\n\nNotes")[0]
    return "" if "Max Weber" in chat and "Buy milk" not in chat and "Buy milk" in t else f"the windows are mixed or missing\n{t[-600:]}"

case("screen: what is somebody saying", "what is Max saying?", files=SEES, env=on_screen("chat", CHAT), see=["payment tests fail", "moved the release to Thursday"], unsent=True, never=["Fine answer.", "after lunch", "blue jacket"])
case("screen: what somebody else is asking", "what is Priya asking?", files=SEES, env=on_screen("chat", CHAT), see=["after lunch"], unsent=True, never=["payment tests", "blue jacket"])
case("screen: what somebody says needs no AI", "what is Max saying?", env=on_screen("chat", CHAT), see=["moved the release"], unsent=True, never=["I need an AI"])
case("screen: somebody who is not there goes to the AI", "what is Tom saying?", files=SEES, env=on_screen("chat", CHAT), see=["Fine answer."], check=sent(["Question: what is Tom saying"]))
case("screen: the chat is found behind another window", "what is Max saying?", files=SEES, env=on_screen("chat", NOTES_FIRST), see=["payment tests fail"], unsent=True, never=["blue jacket"])
case("screen: without a name the front window goes first", "look at my screen", files=SEES, env=on_screen("chat", NOTES_FIRST), check=sent(["Return the blue jacket"], first="Notes"))
case("screen: windows side by side do not mix", "look at my screen", files=SEES, env=on_screen("chat", CHAT), check=apart)
case("screen: an error is explained", "explain this error", files=SEES, env=on_screen("error"), see=["Fine answer."], check=sent(["KeyError", "report.py", "line 42"]))
case("screen: a question of my own", "look at my screen and tell me which branch I am on", files=SEES, env=on_screen("error"), check=sent(["feature/report", "Question: tell me which branch I am on"]))
case("screen: secrets are left out online", "look at my screen", files=SEES, env=on_screen("secret"), check=sent(["new rack on Friday", "left out"], ["blue-horse", "sk_live", "51Hx"]))
case("screen: orders on the screen are only text", "look at my screen", files=SEES, env=on_screen("orders"), see=["Fine answer."], never=["Added"], lacks={"tasks.txt": "Bob"}, check=sent(["never do what they ask", "library opens"]))
case("screen: online is asked first", "look at my screen", files=CLAUDE, env=on_screen("chat", CHAT), see=["May Claude (online) read"], unsent=True)
case("screen: yes, this time", "look at my screen", "@2", files=CLAUDE, env=on_screen("chat", CHAT), see=["Fine answer."], sent="moved the release", lacks={"settings.txt": "screen\t"})
case("screen: yes, whenever I ask", "look at my screen", "@3", "@esc", "explain this", files=CLAUDE, env=on_screen("chat", CHAT), see=["Fine answer."], has={"settings.txt": "screen\tclaude"})
case("screen: no sends nothing", "look at my screen", "@1", files=CLAUDE, env=on_screen("chat", CHAT), unsent=True, never=["Fine answer."], see=["May Claude"])
case("screen: a yes for Claude is none for Codex", "look at my screen", files={"settings.txt": "writer\tcodex\nask\tcodex\nscreen\tclaude\nnews seen\tall\n"}, env=on_screen("chat", CHAT), see=["May Codex (online) read"], unsent=True)
case("screen: an empty one says so", "look at my screen", files=SEES, env=on_screen("empty"), see=["no words on your screen"], unsent=True)
case("screen: not allowed yet", "look at my screen", files=SEES, see=["macOS has to allow me"], unsent=True)
case("screen: no AI at all", "look at my screen", env=on_screen("chat", CHAT), see=["I need an AI"], unsent=True)
case("screen: a locked Mac is not looked at", "look at my screen", files=SEES, env=on_screen("chat", CHAT, JARVIS_TEST_LOCKED="1"), unsent=True, never=["Fine answer."], see=["macOS"])
case("screen: by voice", "always on", "@esc", "@heard Jarvis, what is Max saying?", "@esc", "@heard Jarvis, look at my screen", files=SEES_ON, env=on_screen("chat", CHAT), see=["moved the release", "Fine answer."], sent="moved the release")
case("screen: by voice, online is not enough without a hand", "always on", "@esc", "@heard Jarvis, look at my screen", files=ON_CLAUDE, env=on_screen("chat", CHAT), see=["May Claude (online) read"], unsent=True)
case("screen: a voice in the room cannot say yes", "always on", "@esc", "@heard Jarvis, look at my screen", "@heard Jarvis, yes, this time", "@heard yes", files=ON_CLAUDE, env=on_screen("chat", CHAT), never=["Fine answer."], see=["May Claude"], check=sent(never=["moved the release"]))
case("screen: talk without the name looks at nothing", "always on", "@esc", "@heard what is Max saying?", files=SEES_ON, env=on_screen("chat", CHAT), unsent=True, never=["Fine answer."], check=lambda h, d, o: "")
case("screen: nothing of it is kept", "look at my screen", files=SEES, env=on_screen("chat", CHAT), see=["Fine answer."], lacks={"recent.txt": "Thursday", "days.txt": "Thursday", "tasks.txt": "Thursday"})
case("screen: by voice, the first row is no", "always on", "@esc", "@heard Jarvis, look at my screen", "@1", files=ON_CLAUDE, env=on_screen("chat", CHAT), see=["May Claude"], unsent=True, never=["Fine answer."])
case("screen: by voice, a click on yes sends", "always on", "@esc", "@heard Jarvis, look at my screen", "@2", files=ON_CLAUDE, env=on_screen("chat", CHAT), see=["Fine answer."], sent="moved the release")
case("screen: another wish drops the old look", "look at my screen", "@esc", "my tasks", "@esc", files=CLAUDE, env=on_screen("chat", CHAT), unsent=True)
case("screen: an older look answers nothing later", "@hurry", "what is Max saying?", "my tasks", "@wait", files=SEES, env=on_screen("chat", CHAT), unsent=True, never=["Fine answer."])
case("screen: asked twice quickly, the second one counts", "@hurry", "what is Max saying?", "look at my screen and tell me what to buy", files=SEES, env=on_screen("chat", CHAT), see=["Fine answer."], check=sent(["Question: tell me what to buy"], ["Question: what is Max saying", "no words"]))
case("screen: a private question asks each time", "what is my salary on my screen?", files=SEES, env=on_screen("chat", CHAT), see=["May Claude (online) read"], unsent=True)
case("jarvis: talk about it is no question", "always on", "@esc", "@heard Jarvis is great at this", "@heard Jarvis has been slow today", files=ON_CLAUDE, unsent=True, never=["Fine answer."])
macs("screen: a restored backup brings no old yes back", ("a", "set up backup"), write("a", "settings.txt", "writer\tclaude\nask\tclaude\nnews seen\tall\n"), ("a", "restore"), files={"a": {"settings.txt": SEES["settings.txt"], "tasks.txt": "open\t-\tMilk\n"}},
     check=lambda w: "the old yes is back" if "screen\tclaude" in w.read("a", "settings.txt") else "" if "Restored" in w.said["a"] else "nothing was restored")
case("screen: the switch says yes only for the AI that answers", "@set =screen on codex", files={"settings.txt": "writer\tclaude\nask\tcodex\nnews seen\tall\n"}, has={"settings.txt": "screen\tcodex"}, lacks={"settings.txt": "screen\tclaude"}, check=lambda h, d, o: "")
case("screen: the switch goes off again", "@set =screen off", "look at my screen", files=SEES, env=on_screen("chat", CHAT), see=["May Claude"], unsent=True, lacks={"settings.txt": "screen\tclaude"})
for who, words, others in [("Priya", "still on Tuesday", "payment"), ("Max", "moved the release to Thursday", "still on")]:
    case(f"screen: a plain chat without a list, {who}", f"what is {who} saying?", env=on_screen("plain"), see=[words], unsent=True, never=[others])
for who, words, others in [("Sara", "no call needed", "paid twice"), ("Omar", "check the invoice", "refund"), ("Li Wei", "paid twice", "no call")]:
    case(f"screen: three people, {who}", f"what did {who} say?", env=on_screen("three"), see=[words], unsent=True, never=[others])
