# Pip's Hopping Path

Add and subtract stories on a number line for kindergarten through grade 2. Pip the frog acts out the child's own answer, so a mismatch shows up in the picture instead of in words.

**Live site:** <https://jontaylormed.github.io/Pips_Hopping_Path/>

**Source:** <https://github.com/jontaylormed/Pips_Hopping_Path>

**Site created by Claude and Jon Taylor.**

[![License: CC BY-NC-SA 4.0](https://img.shields.io/badge/License-CC%20BY--NC--SA%204.0-lightgrey.svg)](https://creativecommons.org/licenses/by-nc-sa/4.0/)

---

## What it does

A join story is hops forward, a take-away story is hops back, and a compare story is the gap between two frogs. The child sets up each story, taps an answer, and Pip acts out *that* answer. When it doesn't fit the story, the picture shows it: an empty hop slot, a gap still left between frogs, or a leapfrog past Lily. Nothing ever says "wrong."

| Stop | What the child does |
|---|---|
| 1. Line up | Taps frogs into squares, then watches the squares fold into hops on a number line |
| 2. What's a hop? | Hops Pip forward and back and hears "one more" and "one less," then three quick checks |
| 3. Hop forward | Add-to stories: taps where Pip starts, picks the way, taps where Pip lands |
| 4. Hop back | Take-away stories, with back hops drawn in coral |
| 5. Mystery hops | "Pip is on 3. The berry is on 8. How many hops?" Pip lands short, gets the berry, or hops past it |
| 6. Two frogs | Compare stories: how many more or less, shown as the gap between Pip and Lily |
| 7. Pond friends | Cricket counts the pad he's sitting on, Turtle always starts at zero, and Keyword Frog adds whenever he hears "more." The child watches, predicts where a friend will land, names his habit from picture cards, then helps him |
| 8. Story swap | One pair of numbers told three ways. Hopping back and finding the gap give the same answer |

Every story ends with **hop back home**: Pip hops the story's hops in reverse and should land where he started. Then the same hops appear on a plain number line with the number sentence built from them.

- **Small pond:** numbers to 10, for kindergarten and early grade 1.
- **Big pond:** numbers to 20, for grades 1 and 2.

The **For teachers** page has the learning targets, suggested routes, a Make a story tool for small groups, and a recording script.

## Who it's for

Kindergarten through grade 2, especially children who are stuck on add and subtract stories or who count the starting mark ("4, 5, 6, 7" for 4 + 3).

Common Core State Standards for Mathematics:

| Standard | What it asks |
|---|---|
| K.CC.4c | Understand that each successive number name refers to a quantity that is one larger |
| K.OA.2 | Solve addition and subtraction word problems within 10 |
| 1.OA.1 | Solve addition and subtraction word problems within 20, including compare problems, with unknowns in all positions |
| 1.OA.4 | Understand subtraction as an unknown-addend problem |
| 1.OA.5 | Relate counting to addition and subtraction |
| 1.OA.8 | Find the unknown number in an addition or subtraction equation |
| 2.OA.1 | Solve one- and two-step word problems within 100 |
| 2.MD.6 | Show whole numbers as lengths from 0 on a number line, and show sums and differences on it |

## How it teaches

- **See it first.** The number line grows out of something a child can count: frogs in squares fold into hops. A hop is one space, and the number on the line is where a hop ends.
- **Structure before numbers.** The child sets up each story (where Pip starts, which way he hops) before answering. Only what the story gives is drawn; the answer never is.
- **Check every claim.** Every story ends with hop back home, the same move as checking subtraction with addition.
- **No one feels remedial.** The two pond sizes are ordinary choices, not levels. There are no scores. Help ("Set it up for me") is always there and is never a step down.
- **Mistakes as habits, not failures.** Pond friends lets children spot counting mistakes in someone else first.

Number lines and number paths are rated Strong in the What Works Clearinghouse practice guide for elementary math intervention (2021), which suggests a number path before a number line for K–2.

## How the math was checked

- **Checks page:** [`checks.html`](https://jontaylormed.github.io/Pips_Hopping_Path/checks.html) runs 49 checks in the browser. All 49 pass. They cover:
  - every story in 1,600 generated sets, in both pond sizes: every number stays on the line, and each story accepts exactly one answer, the right one (it never calls a right answer wrong);
  - the counting mistake: counting the start mark always leaves one hop slot empty;
  - 90 stories played through the real buttons, right answers and wrong ones, including fixing a wrong answer hop by hop;
  - each pond friend's habit on 600 sets: Cricket lands one short, Turtle lands on the hop count, Keyword Frog adds both numbers, and none of them ever lands on the right pad;
  - Story swap: hopping back and the gap always give the same answer;
  - color contrast and a scan for outside requests and stored data.
- **Fixed after checking:**
  - In Line up, the counting numbers sat on the frogs' heads. They now sit above the squares and rise into the hop bubbles.
  - Hop bubbles could hide behind a frog. They are now drawn in front.
  - The small pond could deal a Story swap with only 1 hop. Pairs now use at least 2.
  - Pond friends could start without showing its screen when opened from outside the map.
- **Known limits:**
  - Not yet tried with children.
  - "Slower voice" slows the device voices only; the recordings always play at their recorded pace.
  - Compare stories ask for the difference ("how many more"); stories where the bigger or smaller amount is unknown are not included yet.

## Accessibility

- **Tap or keyboard:** everything works by tapping or with the keyboard. Nothing needs dragging. Each lily pad can be reached with Tab, and the arrow keys move along the pads.
- **Read aloud:** every line is read aloud, with a replay button. Settings: read aloud on or off, hop sounds, slower voice, bigger words, less motion, and the voice: Pip's recorded voice (the default) or one of the device's voices.
- **Color is never the only signal:** hops forward and back differ by color, by arrow direction and by bubble shape.
- **Contrast:** text is 7.9:1 or better; drawings on the water are 3:1 or better.
- **Motion:** animations shorten when the device asks for reduced motion.
- **Font:** Atkinson Hyperlegible, a typeface drawn for low-vision readers.

## Voice recordings

Every spoken line is recorded, in Pip's voice. Each has an ID, and the recording is saved as `audio/<ID>.mp3`. **Sound and words → Voice** chooses between Pip's recorded voice (the default) and the device's own voices. A sentence plays from recordings only when every piece of it is recorded, so two voices never mix. See [`audio/README.md`](audio/README.md). Recordings are not covered by the open license (see [LICENSE](LICENSE)).

## Privacy

No accounts, no scores, no tracking, no cookies and no stored data. The page makes no network requests.

## Running it

Open `index.html` in any modern browser. It works offline.

To run the checks on your own computer, serve the folder and open the checks page:

```
powershell -ExecutionPolicy Bypass -File serve.ps1
```

Then go to <http://localhost:8790/checks.html>. Before publishing a change, run `check-build.ps1`. It fails if a network call, stored data or an outside file sneaks in.

**Publishing:** GitHub Pages, deployed from the `main` branch at the repository root.

## License

- **Text, code, stories, characters and drawings:** [CC BY-NC-SA 4.0](LICENSE).
- **Voice recordings** in `audio/`: all rights reserved, not covered by the license above.
- **Atkinson Hyperlegible,** Braille Institute of America: [SIL Open Font License 1.1](fonts/OFL-atkinsonhyperlegible.txt).
