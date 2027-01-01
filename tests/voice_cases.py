# Made-up voices say some words wrong themselves. These are shown as known, and do not fail the run: (words, voice, why).
KNOWN = [("Postgres", "Rishi", "this voice says postguz"), ("webhook", "Moira", "this voice says wedwook"), ("remind me to |2000|", "Daniel", "this voice says table before a pause"), ("Kubernetes", "Rishi", "this voice says cuban eats"), ("DevOps", "Rishi", "this voice says dave oopes"), ("task, um,", "Karen", "this voice says thumb")]

# ---- many ways to say the same thing
for w in ["Jarvis, add a task, buy milk tomorrow.", "Hey Jarvis, remind me to buy milk tomorrow.", "Okay Jarvis, I need to buy milk tomorrow.", "Jarvis, put buy milk on my list for tomorrow.",
          "Jarvis, new task, buy milk tomorrow.", "Jarvis, don't let me forget to buy milk tomorrow.", "Jarvis, can you add buy milk to my tasks for tomorrow?", "Jarvis, please remind me tomorrow to buy milk."]:
    said("ways to add", w, see=["added", "buy milk/my milk", "tomorrow"], never=["thinking"])
for w in ["Jarvis, my tasks.", "Jarvis, show my tasks.", "Jarvis, what's on my list?", "Jarvis, what do I have to do today?", "Hey Jarvis, what's next?"]:
    said("ways to list", w, see=["call the bank"], files={**app.ON_CLAUDE, "tasks.txt": "open\t-\tCall the bank\n"})
for w in ["Jarvis, remind me to call mum at five thirty p.m.", "Jarvis, set a reminder for five thirty p.m. to call mum.", "Jarvis, at five thirty p.m. remind me to call mum."]:
    said("ways to remind", w, see=["call mum/call mom/call mam", "5:30 pm"])
for w in ["Jarvis, note, the demo went well.", "Jarvis, take a note, the demo went well.", "Jarvis, write down that the demo went well."]:
    said("ways to note", w, see=["demo went well", "kept/keep/noted/saved"], never=["thinking", "added", "tap"])
for w in ["Jarvis, what is the capital of France?", "Jarvis, how do I undo a git commit?", "Hey Jarvis, explain what a mutex is."]:
    said("ways to ask", w, see=["fine answer"])

# ---- pauses, as people think while they talk
said("pause after the name", "Jarvis. |1500| Add a task, buy milk tomorrow.", see=["added", "buy milk", "tomorrow"], noise=["fan"])
said("pause after the name", "Jarvis. |3000| What is the capital of France?", see=["fine answer"])
said("pause in the middle", "Jarvis, add a task to |1200| call the bank |900| tomorrow.", see=["added", "call the bank/call a bank", "tomorrow"], noise=["cafe"])
said("pause in the middle", "Jarvis, remind me to |2000| pay the rent tomorrow.", see=["added", "pay the rent", "tomorrow"])
said("pause in the middle", "Jarvis, add a task, um, |700| send the, uh, |700| invoice to Priya.", see=["added", "send", "invoice"])
said("pause in the middle", "Jarvis, remind me |1200| to call mum |1200| at six p.m.", see=["call mum/call mom/call mam", "6:00 pm"])
said("pause then more", "Jarvis, add a task, call the bank. |1800| Also tomorrow.", see=["call the bank (tomorrow)"])
said("pause then a change", "Jarvis, add a task, call the bank tomorrow. |1800| I mean on Monday.", see=["call the bank", "mon/jan/feb/mar/apr/may/jun/jul/aug/sep/oct/nov/dec"], never=["tomorrow"])
said("pause then not you", "Jarvis. |1500| Not you.", never=["added", "fine answer"], )
said("pause short", "Jarvis, |300| add |300| a task, |400| buy |300| milk |300| tomorrow.", see=["added", "buy milk", "tomorrow"])

# ---- tech words
said("jargon", "Jarvis, add a task, rebase the feature branch and open a pull request.", see=["added", "rebase", "feature branch", "pull request"], noise=["fan", "cafe"])
said("jargon", "Jarvis, add a task, fix the Kubernetes deployment in staging.", see=["added", "kubernetes", "staging"], noise=["keys"])
said("jargon", "Jarvis, add a task, rotate the A W S root key.", see=["added", "rotate", "aws/a w s"])
said("jargon", "Jarvis, add a task, check the Postgres index on the orders table.", see=["added", "postgres", "index", "orders table"])
said("jargon", "Jarvis, add a task, review the OAuth callback and the JSON schema.", see=["added", "oauth/o auth", "json", "schema"])
said("jargon", "Jarvis, add a task, bump the API rate limit in Terraform.", see=["added", "api rate limit", "terraform"])
said("jargon", "Jarvis, add a task, look at the null pointer in the C I pipeline.", see=["added", "null pointer", "ci/c i", "pipeline"])
said("jargon", "Jarvis, how do I squash commits in a git rebase?", see=["fine answer"])
said("jargon", "Jarvis, add a task, ask DevOps about the Redis cache latency.", see=["added", "devops/dev ops", "redis", "latency"])
said("jargon", "Jarvis, add a task, write unit tests for the webhook retry logic.", see=["added", "unit tests", "webhook/web hook", "retry"], noise=["music"])

# ---- noise behind the voice
for w, s in [("Jarvis, add a task, call the bank tomorrow.", ["added", "call the bank", "tomorrow"]), ("Jarvis, remind me to drink water at four p.m.", ["drink water", "4:00 pm"]),
             ("Hey Jarvis, what is the capital of France?", ["fine answer"]), ("Jarvis, note, the demo went well.", ["demo went well"])]:
    said("noise", w, see=s, noise=list(NOISES), voices=2)

# ---- not for it: talk in the room stays unanswered and unkept
for w in ["I told Travis to add a task for the bank tomorrow.", "Remind me to call mum at five p.m.", "The service is down, can you look at the logs?", "Let's talk about Jarvis later, the demo is at five.",
          "We should add a task for that, and then go for lunch.", "What is the capital of France?", "She said harvest season starts in October.", "Nervous about the demo? |800| Add a task, buy milk."]:
    said("not for it", w, never=["added", "fine answer", "thinking", "yes?", "remind you"], noise=["cafe"])

# ---- a look at the screen, asked aloud
for w in ["Jarvis, what is Max saying?", "Hey Jarvis, look at my screen.", "Jarvis, |700| what did Max say?"]:
    said("screen", w, see=["fine answer" if "look" in w else "payment tests fail"], noise=["fan"], files=app.SEES_ON, env=app.on_screen("chat", app.CHAT))
for w in ["The jargon in this file is hard, add a task.", "The jar is full, |700| my tasks are done.", "A service call, |700| what is on my screen?"]:
    said("not for it", w, never=["added", "fine answer", "thinking", "yes?"], noise=["cafe", "street"], files=app.SEES_ON, env=app.on_screen("chat", app.CHAT))
said("pause in the middle", "Jarvis, new task. |1200| Buy milk tomorrow.", see=["added", "buy milk", "tomorrow"], noise=["fan"])
said("pause in the middle", "Jarvis, take a note. |1200| The demo went well.", see=["kept", "demo went well"])
