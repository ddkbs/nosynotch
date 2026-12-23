# Every animation

Each animation with the Claude Code hook that triggers it (Codex sends the same hooks, see [Codex](#codex)). All GIFs are real recordings of the app
(`./scripts/record-gifs.sh`); only the desktop behind it is staged.

[Thinking](#thinking) · [Working](#working) · [Task progress](#task-progress) · [Needs you](#needs-you) · [Done](#done) · [Error](#error) ·
[Compacting](#compacting) · [Unseen](#unseen) · [All sessions](#all-sessions-hover) · [Codex & Cursor](#codex--cursor) · [Usage](#usage-limits) · [Music](#music) · [Back to music](#back-to-music) ·
[Nosy](#nosy) · [Level up](#level-up) · [Earned wardrobe](#earned-wardrobe) · [Reply](#reply-from-the-notch) · [Next prompt](#next-prompt) · [Notes](#notes) · [Shelf & AirDrop](#shelf--airdrop) · [Meeting](#meeting) · [Focus](#focus-timer) · [Clock](#clock) ·
[Charging](#charging) · [AirPods](#airpods) · [Full run](#full-run)

## Thinking

<img src="gifs/thinking.gif" alt="Thinking" width="560">

**Trigger:** `UserPromptSubmit`, `PostToolUse`

The notch slides out sideways. On the left the spark rotates and its rays pulse like a wave, on the right three dots bounce.

## Working

<img src="gifs/tools.gif" alt="Working" width="560">

**Trigger:** `PreToolUse`

The spark spins faster and the right wing shows the tool's icon:

| Tool | Icon | Tool | Icon |
|---|---|---|---|
| Bash | terminal | Grep / Glob | magnifier / folder |
| Edit / Write | pencil | WebFetch / WebSearch | globe / compass |
| Read | document | Task / Agent | two people |
| TodoWrite | checklist | MCP tools | puzzle piece |

The hover list also says *what* is happening ("Editing Parser.swift", "Running · Run tests").

## Task progress

<img src="gifs/progress.gif" alt="Task progress" width="560">

**Trigger:** `PreToolUse` of the agent's task-list tools (`TodoWrite`, `TaskCreate` / `TaskUpdate`, Codex's `update_plan`, the plan in the Claude desktop app)

While the agent works through a list, the right wing shows how far it is ("3/5") next to the tool's icon, and the hover list shows it per session. A new
prompt starts counting afresh once the list was finished.

## Needs you

<img src="gifs/attention.gif" alt="Needs you" width="560">

**Trigger:** `PermissionRequest` (the moment the permission dialog opens) and `Notification` (questions, MCP input …)

The notch opens with an amber glow and a shake, a hand waves, and the "Funk" sound plays. The message says which tool
and command Claude wants to run, with **Deny** / **Allow** buttons underneath (and **Always allow** when Claude Code
suggests a rule). Click one and the agent continues. With head gestures on (Settings → Permissions) and AirPods in, the hint
changes to "Nod to allow · shake to deny". If you answer in the terminal instead, the notch closes by itself. The "waiting for your
input" reminder Claude Code sends ~60 s after a finished turn is ignored on purpose.

## Done

<img src="gifs/done.gif" alt="Done" width="560">

**Trigger:** `Stop`

A checkmark draws itself, confetti bursts, green glow, "Glass" sound. Shows the project, how long the turn took and the start
of Claude's last answer. Click to jump to the terminal, ✕ to close.

**Already in that app?** If the app the session runs in is in front (the Claude app, your terminal, VS Code, ChatGPT …),
there is no big card and no sound – just a green check in the compact notch for three seconds. The same goes for
*Needs you*: the compact notch shows the amber bubble and the app's own prompt takes the question
(Settings → Notifications to turn this off):

<img src="gifs/quiet-done.gif" alt="Done while the app is in front" width="560">

## Unseen

<img src="gifs/unseen.gif" alt="Unseen result" width="560">

**Trigger:** `Stop` while you weren't looking

If a turn finishes and you don't switch to that app, hover the list or click the card, a green dot breathes in the notch
(on the cover while music plays, next to the session in the hover list). After five minutes it reminds you once more with
a softer sound – the same goes for a question nobody answered (Settings → Alerts).

## Error

<img src="gifs/error.gif" alt="Error" width="560">

**Trigger:** `StopFailure` (the turn ended because of an API error)

Red glow, a sputtering spark and a twitching warning sign, "Basso" sound. The error code is translated:

| `error` | Shown as |
|---|---|
| `rate_limit` | Rate limit reached |
| `overloaded` | API is overloaded |
| `authentication_failed` | Authentication failed |
| `billing_error` | Billing problem |
| `server_error` | API server error |
| `max_output_tokens` | Response hit the token limit |
| … | API error + details |

Failed *tools* (`PostToolUseFailure`, e.g. a red test) deliberately don't raise an alarm – that's everyday work and Claude
just carries on.

## Compacting

<img src="gifs/compacting.gif" alt="Compacting" width="560">

**Trigger:** `PreCompact`

A purple spark that turns backwards and contracts.

## All sessions (hover)

<img src="gifs/hover.gif" alt="All sessions" width="560">

Move the pointer over the notch: a list of every session with status, current tool and timer. Click brings the right
terminal to the front, ✕ removes a session. With several sessions the compact notch always shows the most important one
(needs you / error > working > done > ready).

## Codex & Cursor

<img src="gifs/codex.gif" alt="Codex" width="560">

**Trigger:** the same hooks, sent by the Codex CLI or the Codex mode of the ChatGPT app (`~/.codex/hooks.json`).

Codex sessions get every animation above, with a blue spark and a small *Codex* badge. Codex tools have their own icons:
`apply_patch` shows a pencil and the files it changes, `update_plan` a checklist, `web_search` a compass. When you stop a
Codex turn with Esc, its `Interrupt` hook puts the session straight back to *Ready*. Codex has no `StopFailure` hook,
so the error animation is Claude-only for now.

**Cursor**'s agent (`~/.cursor/hooks.json`) shows up the same way with a silver spark: its `beforeSubmitPrompt`,
`preToolUse` and `stop` hooks become thinking, tools and done; a `stop` with status `aborted` or `error` becomes
*Ready* or the error animation. Terminal and MCP commands that leave Cursor's sandbox wait for Allow / Deny in the notch
(`beforeShellExecution` / `beforeMCPExecution`); ✕ or 45 s hand them back to Cursor's own prompt. The context ring comes
from the token count in `afterAgentResponse`.

## Usage limits

<img src="gifs/usage.gif" alt="Usage limits" width="560">

Shown at the bottom of the hover view: 5-hour and weekly limits for Claude (Pro / Max, via a silent status line) and Codex
(from its session files). Hover a bar to see when it resets.

## Limit reset

<img src="gifs/limit-reset.gif" alt="Limit reset" width="560">

**Trigger:** a 5-hour or weekly limit that was at least 80 % used reaches its reset time

The ring drains back to empty while the arrow turns once: "Claude is ready again". Works with the last numbers the app
saw, so it also fires when the agent isn't running, and once after launch if the reset happened meanwhile. Turn it off
in Settings → Usage.

## Music

<img src="gifs/media.gif" alt="Music" width="560">

**Trigger:** Spotify or Apple Music is playing and no Claude session is working or waiting.

Cover on the left, four bars dancing in the cover's colour on the right (flat when paused). Hover opens the player: cover
(click opens the app), title, artist, progress (click or drag to seek) and previous / play-pause / next. The song and cover in
the GIFs are made up.

With **Live equalizer** on (Settings → Music) there are five bigger, glowing bars that follow the real music: bass left,
treble right, with automatic gain so quiet and loud songs both move. Until audio arrives (or without the macOS permission)
they dance a bouncier made-up beat.

<img src="gifs/dance.gif" alt="Nosy dancing" width="560">

Hover while music plays and Nosy dances under the notch – an 8-second routine at 120 BPM: leg kicks, letting go with one
hand to wave, letting go completely for a salto and catching the edge again, bouncing in the knees, a pirouette and a big
swing. In the settings preview (standing) it bounces, side-steps, does a backflip and jumps. Headphones go on by
themselves once unlocked.

## Back to music

<img src="gifs/handoff.gif" alt="Back to music" width="560">

Music plays → Claude gets a prompt and takes over the notch → "Done" → click ✕ → the notch shows the music again.
Without a click the same happens after 6 seconds.

## Nosy

<img src="gifs/nosy.gif" alt="Nosy" width="560">

**Trigger:** the pointer, hover, a click – and every agent state above

Nosy's eyes sit in the left wing and follow the pointer. Close to the notch Nosy peeks out (energy ring on the right);
when the notch opens it drips out and hangs from the edge, a click makes it giggle, and when the notch closes it turns
black, squeezes and dives back in with a splash of tar drops. After 10 minutes without anything (2 at night) it sleeps.

## Level up

<img src="gifs/level-up.gif" alt="Level up" width="560">

**Trigger:** `Stop` with enough XP

Every finished task feeds Nosy. Reaching a level shows a shiny "✦ Level N" on the done card and Nosy cheers.

## Earned wardrobe

<img src="gifs/unlock.gif" alt="Earned wardrobe" width="560">

**Trigger:** the `Stop` that reaches an item's goal

Some items come with levels, the party hat with 100 finished tasks, the crown with a 7-day streak and the halo with 30 days. Streaks count by your best one,
so a missed day never takes anything away. The done card shows "✦ New: Crown".

## Reply from the notch

<img src="gifs/chat.gif" alt="Reply" width="560">

**Trigger:** "Reply" on the done card or the bubble next to a session

The conversation from the session's transcript, refreshed while open, and a reply field.

## Next prompt

<img src="gifs/queue.gif" alt="Next prompt" width="560">

**Trigger:** a reply while the agent is still busy

The reply field turns into "Next prompt for when Claude is done…". Up to three prompts wait in line, each with an ✕ to take it back, and one goes out every
time a turn ends. It waits until you stop typing and skips a locked screen, and afterwards you're back in the app you were in.

## Notes

<img src="gifs/note.gif" alt="Notes" width="560">

**Trigger:** typing while the notch is open

The first letter folds the hover view into a single line. Return keeps the note and it shrinks into the camera, Esc drops it, Tab
changes the project. Moving away or clicking elsewhere keeps it too. The latest note sits in the hover view; a click opens all of them.

## Shelf & AirDrop

<img src="gifs/drop-zone.gif" alt="Shelf and AirDrop" width="560">

**Trigger:** dragging files near the notch

Two drop targets. Parked files show in the hover view:

<img src="gifs/shelf.gif" alt="Shelf" width="560">

## Meeting

<img src="gifs/meeting.gif" alt="Meeting" width="560">

**Trigger:** 10 minutes before a calendar event (opt-in)

## Focus timer

<img src="gifs/focus.gif" alt="Focus timer" width="560">

**Trigger:** "25m" in the hover view or the menu bar

## Clock

<img src="gifs/clock.gif" alt="Clock" width="560">

**Trigger:** nothing else going on

With no agent working, no music, no focus timer and nothing unseen, the time sits on the right wing next to Nosy. The digits roll
when the minute changes, the colon breathes in Nosy's gold, and the clock dims while Nosy sleeps. Hover for the big clock and
the date, and pick a second time zone for it under Settings → Extras. It follows your Mac's 12 / 24-hour setting and only shows under a real notch.

<img src="gifs/clock-meeting.gif" alt="Clock before a meeting" width="560">

With the calendar on, the last 15 minutes before a meeting replace the time with a countdown in the calendar's colour.

## Charging

<img src="gifs/charging.gif" alt="Charging" width="560">

**Trigger:** plugging in (and a heads-up at 20 %)

## AirPods

<img src="gifs/airpods.gif" alt="AirPods" width="560">

**Trigger:** Bluetooth headphones connecting (opt-in)

## Full run

<img src="gifs/demo.gif" alt="Full run" width="720">

Thinking → Grep → Edit → permission for Bash → tests run → done. Play it live with `npx nosynotch demo`.

## Settings window

<img src="gifs/settings.gif" alt="Settings" width="620">

Recorded with `./scripts/record-gifs.sh settings`.

## Re-recording the GIFs

```bash
./scripts/record-gifs.sh             # all scenes
./scripts/record-gifs.sh done error  # only these
```

Needs `ffmpeg` (`brew install ffmpeg`). A small window shows up in the bottom-left corner while recording – leave it
uncovered. The scenes live in `Sources/NosyNotch/Recorder.swift`. `STILLS=1` also saves a PNG of each fully expanded notch
to `docs/screenshots/`.
