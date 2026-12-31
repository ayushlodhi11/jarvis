# NudgeOS

Hold **⌃Space**, say what you need, let go. NudgeOS does it.

<img src="docs/pictures/menu.png" alt="The NudgeOS menu" width="560">

A small Mac app for people who would rather talk than click. It fixes your writing, types what you say, keeps your tasks, asks an AI, shows your AI usage, nudges you to move in the morning, and keeps private things behind your fingerprint.

- **Your voice stays on your Mac.** Speech is always turned into words on your Mac.
- **You pick who writes.** A local model on your Mac (private, 2.7 GB), or your own Claude or Codex (online, no download).
- **No account, no server, no tracking.**
- **What you save in Private never goes to any AI.** Questions that look private are stopped or need a key press first, but that check cannot catch everything.
- **Written in [Blood](https://github.com/anomalyco/blood)**, with a small Objective-C part for macOS.

> **Early version.** Built and tried on Apple chips with macOS 26. Do not keep your only copy of anything in it yet.

## Install

You need a Mac with an Apple chip, macOS 15 or newer and 1 GB free (4 GB more for the local writing model). Paste this in Terminal:

```bash
curl -fsSL https://github.com/ayushlodhi11/nudgeos/releases/latest/download/install.sh | zsh
```

It downloads the [latest release](https://github.com/ayushlodhi11/nudgeos/releases/latest) and the speech model (0.7 GB, once), checks each file, signs the app for your Mac and opens it. Then the app asks who should fix your text and answer. No password, no `sudo`. Run it again to update. You can [read the script](scripts/install.sh) first.

Then hold **⌃Space** and say "help".

## Build it yourself

You also need Apple's Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/ayushlodhi11/nudgeos.git
cd nudgeos
scripts/get-parts.sh
scripts/build.sh
scripts/sign-local.sh ~/Library/Caches/nudgeos/build/NudgeOS.app
cp -R ~/Library/Caches/nudgeos/build/NudgeOS.app /Applications/
open /Applications/NudgeOS.app
```

## Guide

[**docs/GUIDE.md**](docs/GUIDE.md): set up, use and test every feature, one by one.

## What it looks like

Sample data in all pictures.

**My tasks**

<img src="docs/pictures/tasks.png" alt="Sample tasks" width="560">

**AI usage, by hour, day, week, project, model and app**

<img src="docs/pictures/usage.png" alt="Sample AI usage" width="560">

**Health: a morning nudge, and your running challenges**

<img src="docs/pictures/nudge.png" alt="A morning nudge" width="560">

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

Nothing, unless you ask for it:

| You say | What leaves your Mac |
|---|---|
| "ask Claude…" or "ask Codex…" | your question |
| fixing text, after you connect Claude or Codex | the text you asked it to fix |
| picking the local model | nothing about you: it downloads from Hugging Face |
| "my usage" | a request to Claude for your own limits |
| "my fitness" | a request to Claude, which reads your GoRun challenges and Strava activities |
| "code for…" | whatever 1Password's own tool sends |

## Licence

MIT. Other people's work used here is in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
