# Pip's Recording Script

One recording, start to finish: 115 lines for the tool's read-aloud voice (94 lines and pieces, plus the numbers 0 to 20), about 10 minutes with the gaps. Read straight down the page, in this order. [`../cut-recording.ps1`](../cut-recording.ps1) then cuts the recording into one MP3 per line in this folder, named by its ID (`where-land.mp3`, `n7.mp3`). The words match `LINES` in `index.html` as of 29 November 2026. If a line changes in the tool, update the order in `cut-recording.ps1` too (it refuses to run if the two don't match).

## Before you start

| | |
|---|---|
| **Record** | One file, start to finish. 48 kHz, 24-bit, mono. Peaks around −3 dB. |
| **Match** | Same mic, distance and gain the whole way. The tool joins pieces into one sentence, so they need to sound like one take. |
| **Between lines** | About 2 seconds of silence, never less than 1. Inside a line, keep going: no pause that long. |
| **Between groups** | As long as you like. |
| **Fumble** | Stop, pause, **clap once**, pause, then read the whole line again. The read before a clap is thrown out. |
| **The … pause** | In groups 3 and 4, each … is a clear half-second pause. That's where the cut goes. |
| **Off the tape** | No slates or comments while recording. If something slips in, note roughly when, so it can be dropped. |
| **Process** | None, and no cutting. No EQ, compression or normalizing. |
| **Save as** | `Pip raw - full run.wav`. The raw WAV stays untouched as the master. |

## Cutting it

```
powershell -ExecutionPolicy Bypass -File cut-recording.ps1 -Raw "<path>\Pip raw - full run.wav"
```

- It finds each line by the silences, throws out any read followed by a clap, ignores breaths and clicks, and cuts off the carrier numbers in groups 3 and 4.
- It writes nothing unless it finds exactly 115 lines. If the count is off, `Pip cut check\cut-report.txt` (next to the raw file) lists every stretch it found, with times. Fix with `-DropAt <seconds>` or `-JoinAt <seconds>`, or change `-Noise` (default −45 dB).
- After cutting, `Pip cut check\listen.html` plays every clip next to its words.
- Each clip keeps a pause of room tone at its end: half a second after whole lines and endings, 0.3 s after numbers, 0.1 s after lead-ins. These were checked by ear on joined story sentences. Change them with no re-recording: `-TailScale 1.5` for longer, `0.75` for shorter.
- `-Model <path to ggml-base.en.bin>` matches each clip to its line by its words (speech-to-text that runs on this computer). It copes with a spoken "cancel" after a fumble, short gaps, and lead-ins read without their numbers.

The 29 November 2026 recording (`Pips Hopping Path.wav`) was cut with:

```
powershell -ExecutionPolicy Bypass -File cut-recording.ps1 -Raw "<path>\Pips Hopping Path.wav" -Noise -42 -LineGap 0.65 -SplitAt 293.7 -Gain 10.8 -Model "<path>\ggml-base.en.bin" -Force
```

That take peaked at −13.8 dB, so `-Gain 10.8` turns every clip up by the same amount to peak near −3 dB. It's plain volume: no EQ or compression, and the raw WAV is untouched.

The clips here now come from take 2 (`Pips Hopping Path Take 2.wav`, 29 November 2026: all 115 lines, a brighter read, numbers read on their own), cut with:

```
powershell -ExecutionPolicy Bypass -Command "& '.\cut-recording.ps1' -Raw '<path>\Pips Hopping Path Take 2.wav' -Model '<path>\ggml-base.en.bin' -Noise -42 -LineGap 0.65 -Quiet -32 -SplitAt 270.2,274.1 -DropAt 0.0,60.5 -Level -24.3 -EQ 'highpass=f=60:poles=2,equalizer=f=120.1:t=q:w=12:g=-30,equalizer=f=120.1:t=q:w=12:g=-15,equalizer=f=240.2:t=q:w=15:g=-15,equalizer=f=152.3:t=q:w=15:g=-12' -Force"
```

- `-EQ`, at Jon's request (30 November 2026): a neighbor's machine left a steady 120 Hz hum in this take, about 30 dB above the room, with weaker tones at 152 and 240 Hz. The filter notches those few hertz out and rolls off below 60 Hz, under the voice. Nothing else in the sound is touched. Take 1 didn't have the hum, so it had no EQ.

- `-SplitAt` splits "You did it! / Yes, that fits the story." and "Hop, hop, hooray! / Yum!", read close together. `-DropAt` drops two clicks. `-Quiet -32` keeps the softly read "twenty".
- Take 2 sits about 12 dB below take 1 and varies more from line to line, so `-Level -24.3` turns each clip up by its own amount until its speech matches take 1's level (−24.3 dB), with each clip's peak held at −1 dB or below. Still plain volume, and the amounts are listed in `Pip cut check\levels.txt`.
- `-DryRun` reports without writing. `-Force` replaces MP3s already here. `-Partial` cuts a recording of only the first part of the run.

A sentence switches to the recordings only when every piece in it is recorded. Until then the device voice reads the whole sentence.

## The voice

One voice reads everything, as Pip and as the storyteller. Warm, smiling and clear, for 5 to 7 year olds. A notch slower and brighter than bedtime narration, never sing-song. Read the words exactly as written, because the same words are on the screen. The tool never says "wrong," so the voice doesn't either: when an answer doesn't fit, sound curious, as if you're looking at the picture together.

In groups 3 and 4, **bold** marks the words the cut keeps.

## 1. Whole lines (31)

Start here to warm up. **Read:** warm, clear, unhurried. **Ends:** let each line land.

| File | Say | Context / note |
|---|---|---|
| `welcome.mp3` | Hi! I'm Pip. Let's hop! | The first thing a child hears. A little bounce on "Let's hop!" |
| `pick-pond.mp3` | Pick a pond to play. | |
| `pond-small.mp3` | Small pond. Numbers up to 10. | |
| `pond-big.mp3` | Big pond. Numbers up to 20. | |
| `lineup-tap.mp3` | Tap a frog to give it a space. | |
| `lineup-full.mp3` | Every frog has a space. Tap the button to make a number line. | |
| `lineup-morph.mp3` | Each space is one hop. The number is at the end of the hop. | The big idea of the tool. Slow down on "the end of the hop." |
| `lineup-zero.mp3` | The line starts at 0. Watch Pip hop. | Say "zero." |
| `hop-intro.mp3` | Tap the hop buttons. Each hop is one space. | |
| `one-more.mp3` | One more. | **One more.** Pip is on 4. |
| `one-less.mp3` | One less. | **One less.** Pip is on 3. |
| `ready-hint.mp3` | When you are ready, tap the I'm ready button. | |
| `tap-pip-start.mp3` | Tap where Pip starts. | |
| `tap-lily.mp3` | Tap where Lily is. | |
| `tap-land.mp3` | Tap where Pip will land. | |
| `tap-berry.mp3` | Tap where the berry is. | |
| `fix-hint.mp3` | You can add a hop or take one away. | Follows "Look at the hops." An offer, not a correction. |
| `count-hops.mp3` | Count the hops. One hop is one more. | |
| `help-setup.mp3` | Here, I'll set it up. | Helping is never a step down. Easy and kind. |
| `hop-home.mp3` | Now hop back home. | You did it! 3 and 2 more is 5. **Now hop back home.** |
| `pip-hopped-once.mp3` | Pip hopped once. | **Pip hopped once.** How many more is that? |
| `meet-cricket.mp3` | This is Cricket. Watch how Cricket counts. | Storyteller introducing a friend. |
| `meet-turtle.mp3` | This is Turtle. Watch how Turtle counts. | |
| `meet-kf.mp3` | This is Keyword Frog. Watch how he counts. | |
| `watch-how.mp3` | Watch how he counts. | |
| `watch-another.mp3` | Watch one more. | |
| `help-q.mp3` | Show him where he should land. Tap the pad. | |
| `swap-intro.mp3` | Same two numbers. Three stories. | |
| `swap-same.mp3` | Hopping back and finding the gap give the same answer! | A small discovery. |
| `friends-done.mp3` | Pip's friends learned to count the hops! | |
| `set-done.mp3` | Pip crossed the pond! Great hopping. | |

## 2. Numbers (21)

Record these while your voice is warm. Every story uses them. **Read:** clear and level, like counting frogs onto lily pads. Say "zero," not "oh." **Ends:** level, with a small landing, no lift. The same "seven" plays at the end of a sentence, in the middle of one, and in a count of 1, 2, 3. One read each, about 2 seconds apart.

`n0.mp3` `n1.mp3` `n2.mp3` `n3.mp3` `n4.mp3` `n5.mp3` `n6.mp3` `n7.mp3` `n8.mp3` `n9.mp3` `n10.mp3` `n11.mp3` `n12.mp3` `n13.mp3` `n14.mp3` `n15.mp3` `n16.mp3` `n17.mp3` `n18.mp3` `n19.mp3` `n20.mp3`

## 3. Lead-ins and joining words (25)

Each one joins onto a number, so say it with numbers around it and it sounds the way it does in a story. **Read:** say what's shown, with a clear half-second pause at each …. The cut keeps only the bold words. **Ends:** keep your voice up at the pause, the way it sits just before a number.

| File | Say | Note |
|---|---|---|
| `pip-is-on.mp3` | **Pip is on** … seven | In a story: Pip is on 7. Pip hops 3 more. |
| `pip-sits-on.mp3` | **Pip sits on** … five | |
| `pip-starts-on.mp3` | **Pip starts on** … four | |
| `lily-is-on.mp3` | **Lily is on** … nine | |
| `berry-is-on.mp3` | **The berry is on** … eight | |
| `cricket-is-on.mp3` | **Cricket is on** … four | |
| `turtle-is-on.mp3` | **Turtle is on** … six | |
| `kf-is-on.mp3` | **Keyword Frog is on** … three | |
| `pip-hops.mp3` | **Pip hops** … three | In a story: Pip hops 3 more. |
| `pip-hops-forward.mp3` | **Pip hops forward** … three | |
| `pip-hops-back.mp3` | **Pip hops back** … two | |
| `then-pip-takes.mp3` | **Then Pip takes** … two | In a story: Then Pip takes 2 more hops. |
| `cricket-hops.mp3` | **Cricket hops** … three | |
| `turtle-hops.mp3` | **Turtle hops** … three | |
| `story-says.mp3` | **The story says** … three | Plays when a child taps the wrong starting pad. Gentle. |
| `hops-lands-on.mp3` | four … **hops. Pip lands on** … four | Two pieces in one clip: "hops" ends a sentence, then "Pip lands on" leads into a number. |
| `q-how-many-more-is.mp3` | **How many more is** … nine | In a story: How many more is 9 than 6? |
| `q-how-many-less-is.mp3` | **How many less is** … six | |
| `than.mp3` | nine … **than** … six | |
| `and.mp3` | three … **and** … two | In a story: 3 and 2 more is 5. |
| `more-is.mp3` | two … **more is** … five | |
| `take-away.mp3` | seven … **take away** … two | In a story: 7 take away 2 is 5. |
| `is.mp3` | two … **is** … five | Also used in "9 is 3 more than 6." |
| `more-than.mp3` | three … **more than** … six | |
| `i-land-on.mp3` | **I land on** … six | Cricket and Turtle both say this right after counting in the number voice, so stay close to Pip's voice. |

## 4. Endings (3)

These come right after a number and finish the sentence. **Read:** say what's shown, with a clear half-second pause at the …. The cut keeps the bold words. **Ends:** let them land.

| File | Say |
|---|---|
| `more.mp3` | Pip hops three … **more**. |
| `more-hops.mp3` | Then Pip takes two … **more hops**. |
| `back.mp3` | Pip hops two … **back**. |

## 5. Questions (14)

Each one ends a story and hands the turn to the child. **Read:** an invitation, curious, with room to think. **Ends:** a natural question lift, not a quiz voice.

| File | Say | Note |
|---|---|---|
| `which-way.mp3` | Which way does Pip hop? | |
| `where-land.mp3` | Where does Pip land? | |
| `where-now.mp3` | Where is Pip now? | |
| `q-pip-reach.mp3` | How many hops does Pip need to reach Lily? | |
| `q-lily-catch.mp3` | How many hops does Lily need to catch up to Pip? | |
| `q-how-far-behind.mp3` | How far behind Lily is Pip? | |
| `q-more-is-that.mp3` | How many more is that? | |
| `q-hops-to-berry.mp3` | How many hops to the berry? | |
| `q-pip-get-berry.mp3` | How many hops does Pip need to get the berry? | |
| `q-kf-reach.mp3` | How many more hops to reach Lily? | |
| `where-he-lands.mp3` | Where does he land? | |
| `predict-q.mp3` | Where will he land? Tap the pad. | |
| `catch-q.mp3` | What is his habit? | The three habit cards (group 8) are read right after this. |
| `tap-hops.mp3` | How many hops? Tap a number. | |

## 6. Look again (8)

These play when an answer doesn't fit the story. **Read:** curious, never disappointed, noticing something in the picture with the child. The leapfrog lines can be fun. **Ends:** let each line land, softly.

| File | Say | Note |
|---|---|---|
| `listen-again.mp3` | Listen again. | The story is read again right after. |
| `look-hops.mp3` | Look at the hops. | Followed by "You can add a hop or take one away." |
| `gap-left.mp3` | Look. There is still a gap. | |
| `leap-pip.mp3` | Whoa, leapfrog! Pip hopped past Lily. | |
| `leap-lily.mp3` | Whoa, leapfrog! Lily hopped past Pip. | |
| `past-berry.mp3` | Whoa! Pip hopped past the berry. | |
| `home-no.mp3` | That does not get back home. | Plain and kind. |
| `catch-no.mp3` | Watch him again. | |

## 7. Cheers (7)

A child hears these over and over. **Read:** happy and warm, not shouty. It should still sound good the twentieth time. **Ends:** let them land.

| File | Say | Note |
|---|---|---|
| `yay-1.mp3` | You did it! | Followed by the number sentence and "Now hop back home." |
| `yay-2.mp3` | Yes! That fits the story. | |
| `yay-3.mp3` | Hop, hop, hooray! | |
| `yum.mp3` | Yum! | Pip just ate the berry. |
| `home-yes.mp3` | Pip is home. It checks! | Pleased, like checking your work and seeing it hold. |
| `catch-yes.mp3` | Yes! That is his habit. | |
| `you-figured.mp3` | You figured out his habit! | |

## 8. Habit cards (3)

Read as three choices after "What is his habit?" **Read:** even and clear, like reading choices off cards. **Ends:** each one lands the same, so the last card doesn't sound like the answer.

| File | Say | Note |
|---|---|---|
| `habit-own-pad.mp3` | He counts the pad he is sitting on. | Cricket's habit. |
| `habit-zero.mp3` | He starts counting at zero. | Turtle's habit. |
| `habit-more.mp3` | He adds when he hears more. | Keyword Frog's habit. |

## 9. Pond friends (3)

Saved for last so the characters don't bleed into Pip. **Read:** the first two play on their own, so go full character. Turtle is slow, proud and very sure of himself. Keyword Frog is quick and eager, jumping in before the story is done. **Ends:** "Thanks! Now I get it." is said by all three friends, so keep it in a friendly middle voice.

| File | Say | Note |
|---|---|---|
| `start-at-zero.mp3` | I always start at zero! | Turtle, as he hops back to 0. |
| `more-means-add.mp3` | More means add! | Keyword Frog, as soon as he hears "more." |
| `thanks.mp3` | Thanks! Now I get it. | Any friend, after the child shows him where to land. Often follows "Pip is home. It checks!" |

## After recording

Open `index.html` and go to **For teachers → Open the recording script**. It counts how many of the 115 lines it can find and marks each one Recorded. Recordings in this folder are all rights reserved, not under the tool's open license (see `../LICENSE`).
