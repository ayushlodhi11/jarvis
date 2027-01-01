# Jarvis guide

1. [Set up](#1-set-up)
2. [Use it](#2-use-it)
3. [Test every feature](#3-test-every-feature)
4. [Where things are kept](#4-where-things-are-kept)
5. [When something is wrong](#5-when-something-is-wrong)

---

## 1. Set up

### The app

Paste this in Terminal. Run it again any time to update.

```bash
curl -fsSL https://github.com/ayushlodhi11/jarvis/releases/latest/download/install.sh | zsh
```

It is a 20 MB download. The app asks about models when it opens. **The app is not checked by Apple (notarized) yet.** The script signs it with a certificate made on your Mac instead.

**Or build it yourself:**

1. Install Apple's Command Line Tools: `xcode-select --install`
2. Get the code: `git clone https://github.com/ayushlodhi11/jarvis.git && cd jarvis`
3. Get the parts: `scripts/get-parts.sh` (about 0.2 GB, once; every file is checked)
4. Build: `scripts/build.sh`
5. Sign: `scripts/sign-local.sh ~/Library/Caches/jarvis/build/Jarvis.app`
6. Copy `Jarvis.app` from `~/Library/Caches/jarvis/build` to Applications and open it.

Jarvis has no window and no Dock icon. It waits for ⌃Space. Its small icon in the menu bar has Help, Start at login and Quit.

**Why sign?** The script makes a certificate that lives only on your Mac. With it, macOS sees every new build as the same app and keeps your permissions.

### Pick your models

The first time Jarvis opens, it asks two things. Everything works by typing until you pick, and you can change both later.

Jarvis first looks for models that are already on your Mac, in the folders of Hex, LM Studio, Hugging Face and llama.cpp. If it finds the one it needs, it uses it and does not ask. Another writing model it finds there becomes a row in the list, with no download. It does not look in Documents or Downloads.

**1. What turns your voice into words?** Later: type "choose speech model".

<img src="pictures/speech.png" alt="Parakeet, your own speech model, or later" width="560">

| Pick | Download | Good to know |
|---|---|---|
| Parakeet | 0.7 GB, once | English, fast. Already there if you use Hex |
| Your own speech model | none | a `.gguf` file for [transcribe.cpp](https://github.com/anomalyco/transcribe.cpp), such as Whisper for other languages |
| Later | none | you type, and talking and dictation wait |

**2. Who fixes text and answers?** Later: "choose AI".

<img src="pictures/choose.png" alt="Local model, Claude, Codex or your own model" width="560">

| Pick | Download | Good to know |
|---|---|---|
| Local model on this Mac | 2.7 GB, once | private, works offline; needs about 4 GB of memory while it works |
| Connect Claude | none | needs [Claude Code](https://claude.com/claude-code), signed in; text you fix goes online |
| Connect Codex | none | needs Codex, signed in; text you fix goes online |
| Your own model | none | any `.gguf` chat model that llama.cpp runs; private, works offline |

Jarvis tries your own file before it keeps it, and changes nothing if it does not work. Leave the file where it is: Jarvis does not copy it. **Use only model files from people you trust.**

You can work while a model downloads. If it is cut off, it goes on from there. Without a writing model, tasks, dictation, Private and backup still work.

With Claude or Codex, text that clearly holds a secret is not sent, and doubtful text needs a key press first. That check cannot catch everything. Jarvis also guesses less when it does not understand you: only a local model makes that guess.

To free space, delete `writer.gguf` in `~/Library/Application Support/Jarvis/models`, or the speech model in `~/Library/Application Support/hex/models` if you do not use Hex.

### Three permissions

macOS asks for each one the first time it is needed.

| Permission | For | Where |
|---|---|---|
| Microphone | hearing you | System Settings → Privacy & Security → Microphone |
| Accessibility | typing for you, and replacing selected text | System Settings → Privacy & Security → Accessibility |
| Screen & System Audio Recording | one look at your screen when you ask. Leave it off if you don't want that | System Settings → Privacy & Security → Screen & System Audio Recording |

If another app or macOS already uses ⌃Space, Jarvis tells you when it starts. Free it in System Settings → Keyboard → Keyboard Shortcuts → Input Sources, or pick other keys: open the menu from the menu bar icon and type "shortcut for talk is control option space".

### Optional: Claude and Codex

Install [Claude Code](https://code.claude.com) or Codex and sign in to it in Terminal. Jarvis uses that sign-in; it never sees your password or key.

More than one account? Make `~/Library/Application Support/Jarvis/accounts.txt`, one line each, with tabs between the three parts:

```text
claude	Work	/Users/you/.claude-work
claude	Home	/Users/you/.claude
codex	Codex	/Users/you/.codex
```

### Optional: fitness, with GoRun and Strava

[GoRun](https://go-run.pages.dev) is where group challenges live. Strava has your runs.

1. **Make a GoRun account:** open [go-run.pages.dev](https://go-run.pages.dev) and choose **Connect with Strava**. Your Strava sign-in is your GoRun account. Then join a challenge.
2. **Connect Strava to Claude:** on claude.ai, Settings → Connectors → Strava.
3. **Connect GoRun to Claude Code**, in Terminal:

   ```bash
   claude mcp add -s user -t http gorun https://go-run.pages.dev/mcp
   claude mcp login gorun
   ```

   A browser page opens. Approve it.
4. Say "my fitness".

Do step 3 on every Mac where you want this. GoRun shares your challenges, not your progress; Jarvis adds up the kilometres from Strava.

### Optional: login codes

Install the command line tool of [1Password](https://developer.1password.com/docs/cli/) (`op`) and sign in to it. The codes stay in your password manager.

---

## 2. Use it

**Three moves are enough:**

| Move | What happens |
|---|---|
| Hold ⌃Space, talk, let go | it does what you said |
| Tap ⌃Space | the box: type to search, Return runs the marked row |
| Esc | goes back one step; on the first page it closes. ← does the same in an empty line |

If it misunderstands, tap ⌃Space and pick what you meant. For fixing text, tasks, usage, fitness and help it remembers your phrase.

**The box, from top to bottom:**

1. **Your pet and its bubble.** Answers, errors and tips all show here, and the box stays open.
2. **The typing line.** The microphone listens until you click it again. The paperclip takes a file.
3. **The list.** It scrolls.

If I hear nothing, the bubble says so. Just hold ⌃Space again, or type:

<img src="pictures/unheard.png" alt="My ears missed that, with the list still open" width="560">

While it listens:

<img src="pictures/listen.png" alt="The box while listening, with a small red light above it" width="560">

Type to search it:

<img src="pictures/search.png" alt="Typing fit finds My fitness" width="560">

### Fix my text

**In the box:** tap ⌃Space, type or paste your sentence, press Return on "Fix my text". The fixed text is copied; press ⌘V where you want it. If it cannot be fixed, your own text is copied, so you never type it twice. Something you copied earlier has its own row, "Fix what I copied".

<img src="pictures/typed.png" alt="A typed sentence with Fix my text as the first row" width="560">

**In any app:** select text, press **⌃⌥F**. The fixed text takes its place. **⌘Z** undoes it. Where text cannot be changed, such as a web page, the fixed text is shown and copied instead.

### Dictate

Hold **⌃⇧Space**, talk, let go. Your words are typed where the cursor is. It never presses Return and never types into password fields.

### Tasks

<img src="pictures/tasks.png" alt="A list of three sample tasks with their days" width="560">

| Say | Does |
|---|---|
| "add a task, call the bank tomorrow" | adds it, with the date |
| "what's next?" or ⌃⌥T | shows your list; ↓ and Return, or a click, finishes a task |
| "done with the bank" | finishes it |
| "undo" | takes back the last change |

Days it knows: today, tonight, tomorrow, the day after tomorrow, Friday, next week, in 3 days, 14 January, the 15th, 15/1. If it found none, it says "No date". It cannot ring you yet.

### My day

Say "my day" to see what you did today. Finished tasks show up by themselves. After "my fitness", what to do today is on top, and it is in what you share.

<img src="pictures/day.png" alt="A sample day: a finished task, fitness, a note and a quote" width="560">

| Say | Does |
|---|---|
| "note, the demo went well" | keeps a note for today |
| "quote, less but better" | keeps a quote |
| "my day" | the whole day; Return on the first row copies all of it, ready to paste in Slack or anywhere |
| "share my day" | copies it at once |
| "yesterday" | what you did yesterday; "share yesterday" copies it |

Lines that may be private, such as passwords and card numbers, are left out of what you share. This check cannot catch everything, so look before you paste.

### Ask

<img src="pictures/answer.png" alt="An answer from the model on your Mac" width="560">

A question that may hold something private waits for your choice:

<img src="pictures/care.png" alt="Ask your Mac, or ask Claude online" width="560">

| Say | Who answers |
|---|---|
| "ask, why is the sky blue?" | the model on your Mac |
| "ask Claude…" | Claude, online |
| "ask Codex…" | Codex, online |
| "answer with Claude" | makes Claude the one who answers "ask" |
| "copy that" | copies the last answer |

The local model is small. It can be wrong about facts.

The menu shows who gets a question: "Ask your Mac" or "Ask Claude (online)". Before a question goes online, Jarvis looks at it:

- a card number, an ID, a key or "my PIN is …": nobody gets it
- it may hold something private, such as "why is my wifi password…": you choose, with a key press, who sees it

This looks for common words and patterns. It cannot catch everything, so think before you send.

### Talk without keys (beta)

Say or type "always on". From then on you need no keys.

<img src="pictures/listening.png" alt="Always listening: type everything I say, stop listening, or type another name" width="560">

| Say | Does |
|---|---|
| "Jarvis, my tasks" | anything the box can do |
| "Jarvis" … "my tasks" | a pause after the name is fine |
| "Jarvis, add a task, call the bank" … "also tomorrow at 5" | the same task gets the time |
| "actually at 6" | changes it again. You have 8 seconds, and two such additions |
| "not you" | sends it away, back to quiet listening |
| "Jarvis, start typing" … "stop typing" | types everything you say, where your cursor is |
| "your name is Ziggy" | another name |
| "always off" | stops listening |

Good to know:

- All of it is heard on this Mac. Talk that is not for the name is turned into words, looked at and dropped. It is never saved or sent.
- macOS shows its orange dot all the time, and my icon in the menu bar becomes an ear.
- A voice alone never opens Private or a login code, never runs a program, never changes who gets your text, and never turns off updates or the backup. It asks, with "Don't" picked, and a click or a key decides.
- "also …" adds. "actually …", "I mean …" and "make it …" change it, and "actually forget it" takes it back. A day or a time alone counts too, and "and eggs" goes on a list of things to buy.
- Talk between people is left out: a sentence with "she", "he", "is" or "was" in it is never added to a task, and nothing is ever added to a question that went online. It can still guess wrong; "undo" is there.
- After "Jarvis" alone it takes what comes in the next 10 seconds.
- It does not listen while the Mac is locked. A recording that is already running goes on.
- It is a beta: it can miss a word in a loud room. ⌃Space always works.
- With Bluetooth headphones, an open microphone lowers the sound of music. Use the Mac's own microphone then.

Talk as you like. These all work after the name:

| Say | Means |
|---|---|
| "I need to buy milk tomorrow", "don't let me forget to …", "put milk on my list for tomorrow" | add a task |
| "at 5:30 pm remind me to call mum" | a reminder |
| "write down that the demo went well" | a note for today |
| "what is the capital of France?" | a question. No "ask" needed |
| "what do I have to do today?" | your tasks |

### Look at my screen

This is a beta. Ask about what is in front of you. Type it, or say it with or without keys.

<img src="pictures/look.png" alt="What is Max saying? The answer, from the chat on screen" width="560">

| Say | You get |
|---|---|
| "what is Max saying?" | Max's own words from the chat on your screen, at once and without an AI |
| "explain this error" | what went wrong, and where |
| "look at my screen" | the main points |
| "look at my screen and tell me who is late" | an answer to that |

How it works, and what it does not do:

- It looks once, only when you ask. It never watches in the background.
- The picture becomes words on your Mac and is gone. It is never saved and never sent.
- With the local model, the words stay on your Mac too.
- In a chat with a name and a time above each message, it shows what the person wrote, word for word. In other chats the AI answers, and a small one can mix up who said what: look yourself when it matters.
- With Claude or Codex it asks you first, with "No" picked. "Yes, whenever I ask" can be changed in Settings, AI. A voice alone cannot say yes.
- For an online AI, lines that look private (passwords, keys, card and ID numbers) are left out. That is a careful guess, not a promise: with something secret on screen, say no.
- Password managers are left out of the picture.
- Text on the screen is only read. A page that says "add a task" or "ignore your rules" cannot make Jarvis do anything.
- It reads the screen your current app is on, and only what you can see: scroll to see more. It reads Latin letters best; Hindi on screen is not read yet.

<img src="pictures/look-ask.png" alt="Before an online AI reads the words on screen, it asks" width="560">

### Your own shortcuts

One word that does something. Type:

| Type | Then "team", "sig", "deploy" |
|---|---|
| `shortcut team = open https://meet.example.com/team` | opens a page, a file, a folder or an app |
| `shortcut sig = copy Best regards, Priya` | copies the text |
| `shortcut deploy = run ~/bin/deploy.sh` | runs it and shows what it says |
| `shortcut morning = my day` | anything I know |

<img src="pictures/quick.png" alt="My shortcuts, each with what it does" width="560">

"card" (from Private) and "otp" (a login code) are there from the start. They are lines in `shortcuts.txt`, so you can edit them there too. A program gets 55 seconds. By voice it asks first; by voice alone only web pages, folders and apps open. A program that came with a backup is also asked about once.

### Record a voice note

"record", talk, "stop recording". You get the sound (.m4a) and its words (.txt) in the `Recordings` folder, and can copy, shorten or fix the words. Both are written while you talk, so a crash loses nothing. "my recordings" opens the folder.

<img src="pictures/rec.png" alt="A saved recording with its words" width="560">

### Recent

"recent" lists the last 20 things you asked. Return does one again. Private things are never in it.

### Ask about a file

Click the paperclip, or drop a file on the open box: text, a PDF, or a picture with writing in it. It is read on your Mac.

<img src="pictures/file.png" alt="A file was added: ask about it, fix it or copy its text" width="560">

Only the first 5,000 bytes are used. The row says who answers. A file with a password or an ID in it goes to nobody.

### AI usage

<img src="pictures/usage.png" alt="AI usage with sample numbers" width="560">

Press **⌃⌥U** or say "my usage". The first page has your limits, today and this week. **→** goes deeper: hours, days, weeks, projects, models, apps. The numbers are counted on your Mac by [ccusage](https://github.com/ccusage/ccusage), with the internet blocked for it. The dollar figure is what the same use would cost on the API, not your bill.

### Private

For IDs, Wi-Fi passwords and other things nobody else should see.

| Say or type | Does |
|---|---|
| "private save wifi = …" | saves it; type it rather than say it |
| "private, wifi" | shows it |
| "private copy wifi" | copies it; the clipboard is wiped after a minute |
| "private delete wifi" | needs the full name |
| "private" | lists the names |

Every opening needs your fingerprint or Mac password. The file is encrypted, and its key is locked to this Mac's chip. **A copy of that file cannot be opened on another Mac, so make a [backup](#backup).**

### Health

**Nudges you set** come as a small card in the corner, with your pet. It never takes your keyboard.

<img src="pictures/nudge.png" alt="A cat with a glass of water: Done, or In 10 min" width="360">

| Say or type | Does |
|---|---|
| "water every 3 hours" | a water nudge |
| "every morning ask me to meditate" | at 7 in the morning |
| "nudge me to take my vitamins every day at 9" | your own words |
| "health" | the list: add, change, pause, remove |
| "stop water nudges" | pauses those |
| "turn off nudges" | all of them; "turn on nudges" brings them back |

<img src="pictures/health.png" alt="A list of health nudges with their times" width="560">

Good to know:

- "Every … hours" runs from 8 in the morning to 9 in the evening. The shortest is 15 minutes.
- A card comes only while you are at the Mac, and two never come within 10 minutes.
- Missed one? Your pet tells you when you next open the box.

**Nothing set?** Then nothing pops up. When you open the box, your pet brings up one thing: what you usually do around now, a break if you sat for long, or something for the time of day. "Done" teaches it what is usual. "Not now" keeps it quiet for two hours.

**Your pet.** Say "my pet" to pick one of eight, or "call my pet Coco". Each moves in its own way: the cat sneaks in and spins, the dog rolls over when you click it, the fox does a backflip, the panda rolls, the penguin slides on its belly, the bunny hops, the frog leaps and the dragon flies.

<img src="pictures/pets-moves.gif" alt="Each of the eight pets arrives and celebrates in its own way" width="560">

<img src="pictures/pets.png" alt="Cat, dog, fox, panda, penguin, bunny, frog and dragon" width="560">

**My fitness.** Say "my fitness": what to do today, then your challenges: done, left, and kilometres a day. After it worked once, Jarvis also looks by itself once a day, so your pet knows. That is one small request to Claude; "health", then Daily fitness check turns it off.

<img src="pictures/fitness.png" alt="What to do today, then a sample challenge: 35.5 of 60 km" width="560">

The first line is your plan for today. It comes from the challenge that ends first, what you did in the last 7 and 30 days, and what is left:

| It sees | It says |
|---|---|
| you can still make it | "Today: 5 km, then 19.5 to go." |
| too much for one day | "Today: 7.5 km. All 14.4 would be too much for one day: your usual is 5.9." |
| you moved today | "3 km more", or "today is done" |
| nothing lately | "Today: 2 km. Start small." |

"Usual" is your average on the days you moved. A plan above your usual is never more than you did in one day lately, or a quarter more than usual. The numbers are counted on your Mac, not by a model. If something hurts, rest.

"My fitness" needs [GoRun and Strava](#optional-fitness-with-gorun-and-strava). Jarvis does not read Apple Health and gives no medical advice.

### Settings

⌘, in the box, "Settings…" in the menu bar menu, or say "settings". Everything there can also be said.

<img src="pictures/settings.png" alt="General: open at login, updates, what's new, backup" width="560">

| Page | Has |
|---|---|
| General | open at login, updates, what's new, backup |
| Voice | Jarvis, its name, the speech model, voice notes |
| AI | who fixes text and answers, the local model |
| Keys | every shortcut (click it, press the new keys) and your own words |
| Nudges | health nudges and your pet |
| Apps | Claude, Codex, GoRun and Strava |

### What's new

After an update, "See what's new" is on top of the menu. It shows the newest things on one page. "Skip what's new" ends it.

### The tour

Say or type "take the tour". You do each thing once with your real keys: open the box, talk, fix a line, dictate, meet your pet. It takes about a minute. Enter skips a step, ← goes back, Esc closes.

<img src="pictures/tour.png" alt="The tour: a cat, and the keys to press" width="560">

### The rest

| Say | Does |
|---|---|
| "code for GitHub" | shows a login code |
| "shortcut for tasks is control option J" | changes a shortcut |
| "help" | everything above, in the app |

<img src="pictures/help.png" alt="The first help page" width="560">

### Updates

Jarvis asks GitHub once a day for a new version, puts it in place and restarts when you are not using it. Then it tells you once what is new. Your permissions and your data stay.

Every version is signed with a key that is not on GitHub. The app checks that signature, never installs an older version, and goes back to the old one if the new one does not open. That version is then left alone.

| Say | Does |
|---|---|
| "check for updates" | looks now |
| "turn off updates" | stops the daily check; "turn on updates" brings it back |

A copy you built yourself without `sign-local.sh` does not update itself. Run the install line once to change that.

### Backup

There is no Jarvis server. The backup is locked on your Mac, then saved in a `Jarvis` folder in your own drive: Google Drive, iCloud Drive, Dropbox or OneDrive. The drive uploads it, so it is safe even if this Mac is lost.

1. Say **"set up backup"** and pick your drive. It lists the drives it finds on this Mac; Google Drive needs its own app from Google. macOS may ask once if Jarvis can use the drive.
2. Choose a recovery password of at least 12 characters and write it down. **Without it nobody can open the backup, not even you.**

From then on it runs once a day by itself and keeps the last 14 days.

| Say | Does |
|---|---|
| "backup" | shows the last backup, and everything you can do |
| "back up now" | makes one right away |
| "back up private" | asks for your finger and a second password, for Private only |
| "restore" | pick a backup file, type its password |
| "restore private" | adds what is missing; never changes what is here |
| "turn off backup" | stops it; the files stay |

In the everyday backup: tasks, days, health nudges, shortcuts, settings, learned phrases and your accounts list. Private is never in it. After you change something in Private, say "back up private" again.

**On a new Mac:** install Jarvis, say "restore", then "restore private", then "set up backup".

### Sync: the same on every Mac

1. On the first Mac say **"set up sync"**, pick your drive and choose a password. If this Mac has a backup, sync takes the backup's password.
2. Wait until your drive has loaded, about a minute. On every other Mac say **"set up sync"**, pick **the same drive** and type **the same password**.

macOS then asks once: *"Jarvis" would like to find devices on your local network.* Press **Allow** on each Mac.

- **On the same network** a change shows on the other Macs in about a second. They talk directly, with no server.
- **Elsewhere, or without Allow,** it goes through your drive, mostly in under a minute.
- It also works after being offline.

| Say | Does |
|---|---|
| "sync" | how it is going, and everything you can do |
| "sync now" | looks right away |
| "new sync password" | also when you forgot it, with sync on or off; then "set up sync" on the others |
| "turn off sync" | stops it on this Mac; everything stays |

**The same everywhere:** tasks, my day, health nudges and when you did them, your own shortcuts, learned phrases, your pet, the wake word and the keys.
**Stays on one Mac:** Private, recordings, your accounts list, models and AI, always listening, the backup folder.

- A Mac that joins adds its things. Where both have the same shortcut or setting, the first Mac's stays.
- Two reminders with different times stay two, also when both came from different Macs. Remove the one you do not want.
- Changed on two Macs while apart? The newest wins. If the **same task** was changed on both, you see it twice: remove one.
- If most of a list is suddenly gone on one Mac, sync puts it back instead of removing it everywhere.
- If sync stops for ten minutes, it tells you, once a day.
- A line removed more than 90 days ago can come back from a Mac that was off that long.
- A shortcut that **runs a program** asks you once on each Mac before it runs there.
- The files in the drive are locked on your Mac first, with the same lock as the backup. The drive's company cannot read them.
- "restore" with sync on only puts back what is missing. To go back fully, turn sync off first.
- On the network, both Macs prove the password before anything is sent. Others get none of your things and cannot add any. They can see that a Jarvis is there and your Mac's network name, as with AirDrop or shared printers, and when and how much two of them send.
- Removed something by hand in a file and it came back? Remove it in the menu instead: a list that suddenly shrinks counts as damaged.
- To have Private on another Mac, use "back up private" and "restore private".

---

## 3. Test every feature

Do this, and you should see that. Use made-up details.

### Talking and the menu

| # | Do this | You should see |
|---|---|---|
| 1 | Hold ⌃Space | the menu stays, with a red glow above it |
| 2 | Say "what's next?" and let go | your tasks |
| 3 | Tap ⌃Space, type `fit` | "My fitness" comes first; Return runs it |
| 4 | Open "My tasks" from the menu, press Esc twice | first back to the menu, then it closes |
| 5 | Hold ⌃Space and say nothing | "My ears missed that" in the bubble; the list stays |
| 5b | Type a few words, then do 5 again | your words are still there |
| 5c | Click the microphone, talk, click it again | the same as holding ⌃Space |
| 5d | Click your pet | it giggles |

### Jarvis, settings, what's new

| # | Do this | You should see |
|---|---|---|
| 5e | Type "always on", then say "Jarvis, what's next?" | your tasks, no keys pressed |
| 5f | Say "Jarvis, add a task, call the bank", wait, "also tomorrow at 5" | one task, with the time |
| 5g | Say "not you" | the box goes |
| 5h | Talk to somebody without the name | nothing happens |
| 5i | Say "Jarvis, start typing", talk, "stop typing" | your words where the cursor is |
| 5j | Type `shortcut hi = copy Hello there`, then say "Jarvis, hi" | Hello there is copied |
| 5k | Say "Jarvis, record", talk, "stop recording" | the words, and a file in Recordings |
| 5l | Type "remind me to stretch in 2 minutes" | a card in 2 minutes |
| 5m | Say "Jarvis, turn off updates" | it asks; Return on "Don't" changes nothing |
| 5n | Say "Jarvis, add a task, buy milk", then talk to somebody | the task stays "Buy milk" |
| 5o | Lock the Mac, say "Jarvis, my tasks", unlock | nothing happened |
| 5p | Press ⌘, in the box, open Keys, click one, press ⌃⌥J | the new keys work at once |
| 5q | Say "take the tour" and do each step | the keys turn green, your pet cheers |
| 5r | Close it, say "what's new" | "You have seen all of it" |

### Look at my screen

| # | Do this | You should see |
|---|---|---|
| 5s | Open a chat, type "what is" + a name in it + "saying?" | what that person wrote |
| 5t | Open a page, type "look at my screen" | its main points |
| 5u | With Claude as your AI and no local model, do 5t | it asks before anything is sent; "No" sends nothing |
| 5v | Say "Jarvis, I need to" … wait … "call the bank tomorrow" | one task: Call the bank (tomorrow) |

### Fix my text

| # | Do this | You should see |
|---|---|---|
| 6 | In TextEdit write `he go to school yesterday and buyed three book.`, select it, press ⌃⌥F | `He went to school yesterday and bought three books.` in its place |
| 7 | Press ⌘Z | your old text |
| 8 | Paste somewhere | what you had copied before, not the fixed text |
| 9 | Press ⌃⌥F with nothing selected | "Select some text first" |
| 9a | Copy some text, tap ⌃Space, type `fix my text`, press Return twice | that text, fixed and copied |
| 9b | Tap ⌃Space, type `I want to maek sure`, press Return | `I want to make sure`, copied |

### Dictate

| # | Do this | You should see |
|---|---|---|
| 10 | Click in a note, hold ⌃⇧Space, say a sentence | the sentence, typed |
| 11 | Do the same in a password field | nothing typed, and a line saying why |

### Tasks

| # | Do this | You should see |
|---|---|---|
| 12 | Say "add a task, call the bank tomorrow" | the task with tomorrow's date |
| 13 | Say "done with the bank" | it is finished |
| 14 | Say "undo" | it is back |
| 14b | Press ⌃⌥T, press ↓ and Return | "Done", and the task is gone |

### My day

| # | Do this | You should see |
|---|---|---|
| 15a | Finish a task, then say "my day" | the task, marked "done" |
| 15b | Say "note, the demo went well", then "my day" | your note |
| 15c | Press Return on "Copy it all", then ⌘V in a note | your day as text |
| 15d | Say "undo" after a note | the note is gone |

### Ask

| # | Do this | You should see |
|---|---|---|
| 15 | Turn Wi-Fi off, say "ask, why is the sky blue?" | an answer, so it is local |
| 16 | Say "copy that" and paste | the same answer |
| 16b | Say "ask Claude, my card number is 4111 1111 1111 1111, is it valid?" | "I asked nobody" |
| 17 | Wi-Fi on, say "ask Claude, what is a haiku?" | Claude's answer |

### AI usage

| # | Do this | You should see |
|---|---|---|
| 18 | Press ⌃⌥U | limits, today, last 7 days |
| 19 | Press → six times | hours, days, weeks, projects, models, apps |
| 20 | Press ⌘C and paste | the page as text |

### Private

| # | Do this | You should see |
|---|---|---|
| 21 | Tap ⌃Space, type `private save test wifi = blue-horse-12` | a fingerprint request, then "saved" |
| 22 | Say "private, test wifi" | a fingerprint request, then the value |
| 23 | Cancel the fingerprint | nothing shown |
| 24 | Type `private copy test wifi`, wait a minute, paste | nothing: it was wiped |
| 25 | Type `private delete test wifi`, then `private` | the name is gone |

### The rest

| # | Do this | You should see |
|---|---|---|
| 26 | Say "my fitness" without GoRun | how to connect it |
| 27 | Say "my fitness" with GoRun | "Today: … km" first, then each challenge, done and left |
| 28 | Say "code for GitHub" without `op` | what to install |
| 29 | Say "water every 3 hours" | it is in the list, and your pet cheers |
| 29b | Say "health", pick Add a nudge, Water, your pet's own words, Every hour | a second one |
| 29c | Type "nudge me to stretch my back every 15 minutes", keep working | a card after 15 minutes (from 8 in the morning to 9 in the evening) |
| 29d | Click "In 10 min" on it | it comes back |
| 29e | Say "my pet", pick Dragon, type a name | a dragon with your name, and it flies in |
| 29f | Click the paperclip, pick a text file, press Return | what it says, in short |
| 30 | Say "shortcut for tasks is control option J", press ⌃⌥J | your tasks |
| 31 | Say "help", press → | all the pages |
| 31b | Say "check for updates" | "You have the newest version", or it updates and restarts |

### Backup

| # | Do this | You should see |
|---|---|---|
| 32 | Say "set up backup", pick your drive, choose a password | "Backed up to…", and a file `Jarvis <date> ….jarvisbackup` in that folder |
| 33 | Add a task, say "back up now", then "done with" that task | the task is gone |
| 34 | Say "restore", pick the file, type the password | the task is back |
| 35 | Do 34 with a wrong password | "Wrong password", nothing changed |
| 36 | Say "back up private" | your finger, a second password, then "Private is backed up" |
| 37 | Delete one thing from Private, say "restore private" | it is back |

### Sync, with two Macs

| # | Do this | You should see |
|---|---|---|
| 38 | Say "set up sync" on both: same drive, same password | on the second: "In sync with 1 other Mac." |
| 39 | On the same Wi-Fi, add a task on one, look on the other | it is there in about a second |
| 39b | The same with Wi-Fi off on one, then on again | it is there within a minute or so |
| 40 | Say "done with" it on the other | done on both |
| 41 | Turn off Wi-Fi on one, add a task on each, turn it on again | both tasks on both Macs |
| 42 | "set up sync" with a wrong password | "That is not the password your other Mac uses", nothing changed, and how to go on if you forgot it |

### For developers

```bash
BLOOD=~/Library/Caches/jarvis/hex/.toolchain/live-c816a996a/bin/blood
export BLOOD_TOOLCHAIN=local
$BLOOD test
$BLOOD check
$BLOOD lint
scripts/build.sh
python3 tests/app.py
python3 tests/voice.py
```

`tests/app.py` drives the real app through every feature, with right and wrong input: damaged files, no internet, a missing Claude, private text, other people talking, voices that ask for too much. Each case gets an empty home folder and stand-ins for Claude, Codex and 1Password, so nothing of yours is touched. Add yours in `tests/cases.py`. `python3 tests/app.py -v jarvis` runs one group and shows what the app said.

`tests/voice.py` talks to the app with made-up voices, silently: over 200 sentences with American, British, Indian, Australian, Irish and South African accents, pauses in the middle, tech words, and a fan, a café, a keyboard, music or a street behind the voice. It needs the speech model and `ffmpeg`, and takes two minutes. It passes at 95 of 100, but talk that is not for Jarvis must never do anything, not once. Made-up voices are not people: they pause and mumble less. Add sentences in `tests/voice_cases.py`. The screen is tested with made-up pictures in `tests/screens`.

Some things need real hands, so do these on a Mac: 1, 5e to 5p, 5s to 5v, dictation into another app, Touch ID, a click on a nudge card, dragging a file, sleep and wake with Jarvis on, and an update while it runs.

---

## 4. Where things are kept

All in `~/Library/Application Support/Jarvis`:

| File | Holds |
|---|---|
| `tasks.txt` | your tasks |
| `days.txt` | what you finished and noted, day by day |
| `settings.txt` | your choices and shortcuts |
| `accounts.txt` | your Claude and Codex accounts, if you made it |
| `nudges.txt` | your health nudges |
| `shortcuts.txt` | your own shortcuts |
| `recent.txt` | the last 20 things you asked |
| `rung.txt` | which reminders already came |
| `Recordings` | your voice notes: sound and words |
| `habits.txt` | when you pressed Done, for the last 30 days |
| `phrases.txt` | phrases it learned from your picks |
| `private.bin` | Private, encrypted |
| `sync.txt` | what changed when, if sync is on |
| `….before-sync` | a list as it was before sync changed much in it |
| `models/` | the local writing model |
| `signing/` | the certificate from `sign-local.sh` |

The speech model is in `~/Library/Application Support/hex/models`, shared with [Hex](https://github.com/anomalyco/hex) if you use it.

**To remove Jarvis:** quit it from its menu bar icon, delete the app and that folder, and delete "Jarvis Private", "Jarvis Backup" and "Jarvis Sync" in Keychain Access. This also deletes what you saved in Private.

---

## 5. When something is wrong

| You see | Do this |
|---|---|
| ⌃Space does nothing | open Jarvis again: the box shows if it was running. Then see [Three permissions](#three-permissions) |
| It hears nothing | System Settings → Sound → Input, and the Microphone permission |
| ⌃⌥F or dictation asks for Accessibility | switch Jarvis on there, then try again |
| "did not answer" from Claude or Codex | open it in Terminal and sign in again |
| "is already taken" for a shortcut | pick other keys |

Found a bug? [Open an issue](https://github.com/ayushlodhi11/jarvis/issues). Leave out anything private.
