# Jarvis

Hold **⌃Space**, say what you need, let go. Jarvis does it.

<img src="docs/pictures/menu.png" alt="The Jarvis menu" width="560">

A small Mac app for people who would rather talk than click. It fixes your writing, types what you say, keeps your tasks, shows what you did today ready to share, asks an AI, shows your AI usage, reminds you to drink, move and breathe with a small pet, and keeps private things behind your fingerprint.

- **Your voice stays on your Mac.** Speech is turned into words by a local model, never online.
- **The app is 20 MB. You pick the models.** Speech: Parakeet (0.7 GB) or your own file. Writing: a local model (2.7 GB), your own file, or your Claude or Codex (online, no download).
- **All your Macs the same.** Tasks, notes, nudges and shortcuts sync live on the same Wi-Fi, and through your own Google Drive or iCloud Drive elsewhere, locked with your password.
- **No account, no server, no tracking.**
- **What you save in Private never goes to any AI.** Questions that look private are stopped or need a key press first, but that check cannot catch everything.
- **Written in [Blood](https://github.com/anomalyco/blood)**, with a small Objective-C part for macOS.

> **Early version.** Built and tried on Apple chips with macOS 26. Do not keep your only copy of anything in it yet.

## Install

You need a Mac with an Apple chip, and macOS 15 or newer. Paste this in Terminal:

```bash
curl -fsSL https://github.com/ayushlodhi11/jarvis/releases/latest/download/install.sh | zsh
```

It downloads the [latest release](https://github.com/ayushlodhi11/jarvis/releases/latest) (20 MB), checks it, signs the app for your Mac and opens it. Then the app asks two things: what should hear you, and who should fix your text. No password, no `sudo`. It updates itself after that. You can [read the script](scripts/install.sh) first.

Then type or say "take the tour". You try each thing once, with your own keys.

## Build it yourself

You also need Apple's Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/ayushlodhi11/jarvis.git
cd jarvis
scripts/get-parts.sh
scripts/build.sh
scripts/sign-local.sh ~/Library/Caches/jarvis/build/Jarvis.app
cp -R ~/Library/Caches/jarvis/build/Jarvis.app /Applications/
open /Applications/Jarvis.app
```

## Guide

[**docs/GUIDE.md**](docs/GUIDE.md): set up, use and test every feature, one by one.

## What it looks like

Sample data in all pictures.

**My tasks**

<img src="docs/pictures/tasks.png" alt="Sample tasks" width="560">

**My day: done, notes, quotes and fitness, ready to share**

<img src="docs/pictures/day.png" alt="A sample day" width="560">

**AI usage, by hour, day, week, project, model and app**

<img src="docs/pictures/usage.png" alt="Sample AI usage" width="560">

**Talk without keys (beta). Say "Jarvis, my tasks": it listens all the time if you want, on your Mac only, and answers in about half a second**

<img src="docs/pictures/listening.png" alt="Always listening for Jarvis, or a name you choose" width="560">

**One window for all settings, or just say it**

<img src="docs/pictures/settings.png" alt="Settings: General, Voice, AI, Keys, Nudges, Apps" width="560">

**A tour with your own keys: do each thing once, in about a minute**

<img src="docs/pictures/tour.png" alt="The tour: a cat, what to say, and the keys to hold" width="560">

**Your own one-word shortcuts: open, copy or run anything**

<img src="docs/pictures/quick.png" alt="My shortcuts" width="560">

**Health nudges: "water every 3 hours", "meditate every morning", as many as you like**

<img src="docs/pictures/nudge.png" alt="A cat with a glass of water: Done, or In 10 min" width="360">

<img src="docs/pictures/health.png" alt="A list of health nudges with their times" width="560">

**Eight pets, each with its own moves. Pick one, name it**

<img src="docs/pictures/pets-moves.gif" alt="Each of the eight pets arrives and celebrates in its own way" width="560">

<img src="docs/pictures/pets.png" alt="Cat, dog, fox, panda, penguin, bunny, frog and dragon" width="560">

**How far to go today, from your challenge and your last 30 days**

<img src="docs/pictures/fitness.png" alt="A sample running challenge" width="560">

## Shortcuts

| Press | Does |
|---|---|
| hold ⌃Space | talk |
| tap ⌃Space | menu: type or pick |
| hold ⌃⇧Space | dictate into any app |
| ⌃⌥F | fix the selected text, in place |
| ⌃⌥T | my tasks |
| ⌃⌥N | new task |
| ⌃⌥A | ask an AI |
| ⌃⌥U | AI usage |

Change any of them: "shortcut for tasks is control option J". Tap ⌃Space and type to search everything.

## What goes online

Nothing, unless you ask for it. The one exception is the daily check for a new version, which you can turn off.

| You say | What leaves your Mac |
|---|---|
| "ask Claude…" or "ask Codex…" | your question |
| fixing text, after you connect Claude or Codex | the text you asked it to fix |
| "set up backup" and "set up sync" | a file locked with your password, into your own drive and to your own Macs on the same network |
| picking a model to download | nothing about you: it comes from Hugging Face |
| automatic updates, once a day | a request to GitHub for the newest version, nothing about you. Off: "turn off updates" |
| "my usage" | a request to Claude for your own limits |
| "my fitness" | a request to Claude, which reads your GoRun challenges and at least your last 30 days of Strava activities. Once it has worked, Jarvis also asks by itself once a day. Off: "health", then Daily fitness check |
| asking about a file, when Claude or Codex answers | your question and the file's first 5,000 bytes of text |
| "code for…" | whatever 1Password's own tool sends |

## Licence

MIT. Other people's work used here is in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
