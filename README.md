# NudgeOS

Hold **⌃Space**, say what you need, let go. NudgeOS does it.

A small Mac app for people who would rather talk than click. It fixes your writing, types what you say, keeps your tasks, asks an AI, shows your AI usage, and keeps private things behind your fingerprint.

- **Your voice stays on your Mac.** Speech, fixing text and answers run on local models.
- **No account, no server, no tracking.**
- **What you save in Private never goes to any AI.** Questions that look private are stopped or need a key press first, but that check cannot catch everything.
- **Written in [Blood](https://github.com/anomalyco/blood)**, with a small Objective-C part for macOS.

> **Early version.** Built and tried on Apple chips with macOS 26. Do not keep your only copy of anything in it yet.

## Start

You need a Mac with an Apple chip, Apple's Command Line Tools (`xcode-select --install`) and about 5 GB free.

```bash
git clone https://github.com/ayushlodhi11/nudgeos.git
cd nudgeos
scripts/get-parts.sh
scripts/build.sh
scripts/sign-local.sh ~/Library/Caches/nudgeos/build/NudgeOS.app
cp -R ~/Library/Caches/nudgeos/build/NudgeOS.app /Applications/
open /Applications/NudgeOS.app
```

Then hold **⌃Space** and say "help".

## Guide

[**docs/GUIDE.md**](docs/GUIDE.md): set up, use and test every feature, one by one.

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
| "my usage" | a request to Claude for your own limits |
| "my fitness" | a request to Claude, which reads your GoRun challenges and Strava activities |
| "code for…" | whatever 1Password's own tool sends |

## Licence

MIT. Other people's work used here is in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
