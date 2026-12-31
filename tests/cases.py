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
case("menu: opens and closes", "@tap", "@esc", see=["Fix my text", "Health nudges", "Jarvis (beta)", "Settings"])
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
case("shortcuts: a program from a backup is asked about once", "up", "@2", "@esc", "up", files={"shortcuts.txt": "up\tcheck echo from-backup\n"}, see=["came with a backup", "from-backup"], has={"shortcuts.txt": "up\trun echo"})
case("shortcuts: a program from a backup, answered no", "up", "@1", files={"shortcuts.txt": "up\tcheck echo from-backup\n"}, see=["came with a backup"], has={"shortcuts.txt": "up\tcheck"})
case("shortcuts: remove one that is not there", "remove shortcut nothing", see=["I have no shortcut called nothing."])
case("shortcuts: broken lines are skipped", "my shortcuts", files={"shortcuts.txt": "garbage\n\t\nok\tcopy fine\n"}, see=["Ok"], has={"shortcuts.txt": "garbage"})

# ---- recent
case("recent: again with Enter", "add a task, buy milk", "@esc", "recent", see=["add a task, buy milk"])
case("recent: nothing private in it", "private, passport number", "@esc", "note, she is ill", "@esc", "code for github", "@esc", "fix my text: i hate it", "@esc", "my pin is 4321", "@esc", "recent", lacks={"recent.txt": ["passport", "ill", "github", "hate", "4321"]})

# ---- Jarvis (beta)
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
case("jarvis: a voice does not send the selected text online", "always on", "@esc", "@heard Jarvis, fix my text", files=ON_CLAUDE, env={"NUDGEOS_TEST_SELECTED": "We will fire Sunil"}, unsent=True, see=["needs your hand"])
case("jarvis: a voice does not get a login code", "always on", "@esc", "@heard Jarvis, code for GitHub", files=ON, check=lambda h, d, s: "asked 1Password" if (h / "op.log").exists() else None, see=["needs your hand"])
case("jarvis: a voice does not run a program", "always on", "@esc", "@heard Jarvis, deploy", files={**ON, "shortcuts.txt": "deploy\trun touch ran-it\n"}, see=["a voice alone is not enough", "1 Don't"], check=lambda h, d, s: "ran" if list(h.rglob("ran-it")) or pathlib.Path("ran-it").exists() else None)
case("jarvis: a voice does not open a program file", "always on", "@esc", "@heard Jarvis, rocket", files={**ON, "shortcuts.txt": "rocket\topen ~/x.command\n", "~/x.command": "echo hi"}, see=["opens only pages, folders and apps"], never=["Opened"])
case("jarvis: a voice opens a page", "always on", "@esc", "@heard Jarvis, standup", files={**ON, "shortcuts.txt": "standup\topen https://example.com\n"}, see=["Opened https://example.com"])
case("jarvis: a voice never opens Private", "always on", "@esc", "@heard Jarvis, my pin is 4321", files=ON, lacks={"recent.txt": "4321"}, never=["Added"])
case("jarvis: a locked Mac does not listen", "always on", "@esc", "@heard Jarvis, add a task, buy milk", env={"NUDGEOS_TEST_LOCKED": "1"}, lacks={"tasks.txt": "milk"}, see=["Say \"Jarvis"])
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
B = {"NUDGEOS_TEST_BACKUP": "~", "NUDGEOS_TEST_PASSWORD": "made-up-word-1"}
def locked(h, d, s):
    kept = [p for p in h.rglob("*") if p.is_file() and "nudgeos" in p.name.lower() and DATA not in str(p)]
    if not kept: return "no backup file"
    if any(b"Buy milk" in p.read_bytes() for p in kept): return "the backup can be read without the password"
case("backup: written and locked", "add a task, buy milk", "@esc", "set up backup", env=B, see=["Back"], check=locked)
G = "~/Library/CloudStorage/GoogleDrive-sam@example.com/My Drive/x"
case("backup: the drive comes first", "add a task, buy milk", "@esc", "set up backup", "@1", files={G: "", "~/Library/Mobile Documents/com~apple~CloudDocs/x": ""}, env=B, see=["1 Google Drive", "2 iCloud Drive", "3 Another folder", "My Drive/NudgeOS"], has={"settings.txt": "My Drive/NudgeOS"}, check=locked)
case("backup: Don't changes nothing", "set up backup", "@3", files={G: ""}, env=B, see=["1 Google Drive"], lacks={"settings.txt": "backup\t/"})
case("backup: off", "set up backup", "@esc", "turn off backup", env=B, see=["Backup is off."])
case("backup: no folder picked", "set up backup", see=["Nothing changed."], lacks={"settings.txt": "backup\t/"})
case("backup: restore of a file that is none", "restore", env={**B, "NUDGEOS_TEST_PICK": "~/NudgeOS 2026-12-01 09.00.nudgeosbackup"}, files={"~/NudgeOS 2026-12-01 09.00.nudgeosbackup": "hello", "tasks.txt": "open\t-\tKeep me\n"}, has={"tasks.txt": "Keep me"}, never=["Restored"])

# ---- updates
case("updates: no internet", "check for updates", see=["Looking for a new version"])
case("updates: off and on", "turn off updates", "@esc", "turn on updates", see=["Automatic updates are off"], has={"settings.txt": "updates\ton"})

# ---- fitness and usage
case("fitness: how to connect", "connect fitness", see=["claude"])
case("fitness: without Claude", "my fitness", tools=(), never=["Fine answer."])
case("usage: nothing there yet", "my usage", tools=(), never=["error"])

# ---- files
case("files: a text file", "@file", env={"NUDGEOS_TEST_FILE": "~/a.txt"}, files={"~/a.txt": "The pump needs oil."}, see=["a.txt"])
case("files: a program is no text", "@file", env={"NUDGEOS_TEST_FILE": "~/a.bin"}, files={"~/a.bin": b"\x00\x01\x02" * 50})
case("files: a file with a password goes to nobody", "@file", "@2", env={"NUDGEOS_TEST_FILE": "~/p.txt"}, files={**CLAUDE, "~/p.txt": "my password is blue-horse-77"}, unsent=True)
case("files: gone", "@file", env={"NUDGEOS_TEST_FILE": "~/none.txt"}, never=["none.txt has"])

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

# ---- what's new
case("news: walk through all, then none are new", *(["what's new", "@1"] + ["@1"] * 7 + ["@esc", "what's new"]), see=["Jarvis (beta)", "You have seen all of it"], has={"settings.txt": "news seen"})
case("news: skip", "@tap", "@2", "@esc", "@tap", files={"settings.txt": "asked models\tyes\n"}, see=["See what's new"], has={"settings.txt": "settings"})
case("news: nothing is new to somebody new", "@first", "@esc", "@tap", never=["See what's new"])

# ---- first start
case("start: asks for a speech model", "@first", see=["What should turn your voice into words?"])
def no_write(h, d, s): return "said it was saved" if "Added:" in s else None
case("start: a disk that cannot be written", "add a task, buy milk", files={"tasks.txt/x": ""}, check=no_write)
