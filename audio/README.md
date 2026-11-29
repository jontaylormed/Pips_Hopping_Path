# Recordings

Put recorded lines here, one file per line, named by the line's ID: `where-land.mp3`, `n7.mp3`, and so on.

- The full list of IDs and words is on the tool's **For teachers → Open the recording script** page. It also shows which lines are already recorded.
- [`RECORDING-SCRIPT.md`](RECORDING-SCRIPT.md) is the booth script: every line in one continuous take, with how to read it. [`../cut-recording.ps1`](../cut-recording.ps1) cuts that take into these files.
- A sentence switches to the recordings only when every piece in it has a file. Until then the device voice reads the whole sentence, so two voices never mix in one sentence.
- Numbers are their own files (`n0.mp3` to `n20.mp3`), so one recording of "seven" works in every story.
- The tool plays the pieces back to back and doesn't pause at a period, so each clip keeps a tail of room tone as the pause: half a second after lines, 0.3 s after numbers, 0.1 s after lead-ins like "Pip is on". `cut-recording.ps1` does this; `-TailScale` changes the tail.
- MP3 plays on Chromebooks, iPads and laptops.
