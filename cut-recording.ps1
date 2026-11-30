# Cuts one long recording of the booth script (audio/RECORDING-SCRIPT.md) into one MP3 per line.
#
# Run:  powershell -ExecutionPolicy Bypass -File cut-recording.ps1 -Raw "D:\VO\Pip raw - full run.wav"
#   -DryRun        report only, write nothing
#   -Force         overwrite MP3s already in audio/
#   -Noise -45     silence threshold in dB (raise toward -35 for a noisy room, lower toward -55 for a quiet one)
#   -DropAt 61.2   drop the segment that starts near this time (seconds); repeatable, comma-separated
#   -JoinAt 88.0   join the segment that starts near this time to the one after it
#   -SplitAt 293.7 split the line around this time at its nearest pause (two lines read too close together)
#   -TailScale 1.5 longer pauses at the ends of clips (0.75 for shorter); no re-recording needed
#   -Partial       a recording of only the first part of the run (the lines found are cut in order)
#   -Model <path>  match each stretch to its line by its words, using a whisper.cpp model such as
#                  ggml-base.en.bin (runs on this computer; nothing is uploaded). Handles re-reads without a
#                  clap, lines split by a long pause, and carrier lines read without their numbers.
#   -LineGap 0.85  shortest silence that ends a line (default 1.0)
#   -Quiet -38     a sound that never peaks above this (dB) is treated as a breath or noise; lower it for
#                  softly read lines (-28 by default)
#   -Gain 10.8     turn every clip up by the same amount in dB (plain volume only, no EQ or compression),
#                  so clips stay matched; refused if it would push the recording's peak above -1 dB
#   -Level -24.3   instead of one -Gain: turn each clip up or down by its own amount so its speech (pauses
#                  left out) sits at this level, each clip's peak held at -1 dB or below. Plain volume only;
#                  evens out joined clips ("Pip is on" + "four"). Writes levels.txt to the check folder.
#   -EQ "<ffmpeg filters>"  a filter for every clip, before the volume. Only when Jon asks for it: his voice
#                  is the product. Used once, for a neighbor's 120 Hz machine hum (see audio/RECORDING-SCRIPT.md).
#
# How the recording is read (see the run sheet):
#   about 2 s of silence between lines (anything 1 s or more splits lines), any length between groups;
#   a fumble: pause, clap once, pause, read the line again (the read before a clap is thrown away);
#   carrier lines: a clear half-second pause around the number, e.g. "Pip is on ... seven".
# Nothing is processed: no EQ, compression or normalizing. Clips are cut from the raw file and encoded to MP3.
param(
  [Parameter(Mandatory = $true)][string]$Raw,
  [double]$Noise = -45,
  [double[]]$DropAt = @(),
  [double[]]$JoinAt = @(),
  [double[]]$SplitAt = @(),
  [double]$TailScale = 1.0,
  [double]$LineGap = 1.0,
  [double]$Gain = 0,
  [double]$Quiet = -28,
  [double]$Level = 0,
  [string]$EQ = '',
  [switch]$Partial,
  [string]$Model = '',
  [switch]$DryRun,
  [switch]$Force,
  [string]$OutDir = ''
)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $OutDir) { $OutDir = Join-Path $root 'audio' }
if (-not (Test-Path $Raw)) { throw "Recording not found: $Raw" }
$Raw = (Resolve-Path $Raw).Path
$ffmpeg = (Get-Command ffmpeg -ErrorAction Stop).Source
$ffprobe = (Get-Command ffprobe -ErrorAction Stop).Source

# ---- Cut rules -------------------------------------------------------------
$LINE_GAP = $LineGap  # silence this long or longer ends a line (-LineGap; 1.0 by default)
$INNER_MIN = 0.25   # shortest pause counted inside a carrier line
$CLAP_MAX = 0.2     # a sound this short is a clap or a click
$CLAP_PEAK = -20    # a clap peaks above this (dBFS); quieter short sounds are clicks and are ignored
$QUIET_PEAK = $Quiet  # a sound that never peaks above this is a breath or a noise, not speech (-Quiet)
$HEAD = 0.04        # room kept before the first sound
$TIGHT = 0.03       # room kept at a tight cut
# Pause kept at the end of each clip, from the room tone (approved by ear 2026-11-29).
$TAIL = @{ whole = 0.5 * $TailScale; number = 0.3 * $TailScale; before = 0.1 * $TailScale; after = 0.5 * $TailScale; middle = 0.1 * $TailScale }

# Recording order. Kinds: whole = keep all; number; before = keep up to the last pause (number cut off);
# after = keep from the last pause (number cut off); middle = keep between the first and last pause.
$ORDER = @(
  @('whole', 'welcome pick-pond pond-small pond-big lineup-tap lineup-full lineup-morph lineup-zero hop-intro one-more one-less ready-hint tap-pip-start tap-lily tap-land tap-berry fix-hint count-hops help-setup hop-home pip-hopped-once meet-cricket meet-turtle meet-kf watch-how watch-another help-q swap-intro swap-same friends-done set-done'),
  @('number', ((0..20 | ForEach-Object { "n$_" }) -join ' ')),
  @('before', 'pip-is-on pip-sits-on pip-starts-on lily-is-on berry-is-on cricket-is-on turtle-is-on kf-is-on pip-hops pip-hops-forward pip-hops-back then-pip-takes cricket-hops turtle-hops story-says'),
  @('middle', 'hops-lands-on'),
  @('before', 'q-how-many-more-is q-how-many-less-is'),
  @('middle', 'than and more-is take-away is more-than'),
  @('before', 'i-land-on'),
  @('after', 'more more-hops back'),
  @('whole', 'which-way where-land where-now q-pip-reach q-lily-catch q-how-far-behind q-more-is-that q-hops-to-berry q-pip-get-berry q-kf-reach where-he-lands predict-q catch-q tap-hops'),
  @('whole', 'listen-again look-hops gap-left leap-pip leap-lily past-berry home-no catch-no'),
  @('whole', 'yay-1 yay-2 yay-3 yum home-yes catch-yes you-figured'),
  @('whole', 'habit-own-pad habit-zero habit-more'),
  @('whole', 'start-at-zero more-means-add thanks')
)
# What the run sheet says to read for the carrier lines (the cut keeps only the line's own words).
$CARRIER = @{
  'pip-is-on' = 'Pip is on seven'; 'pip-sits-on' = 'Pip sits on five'; 'pip-starts-on' = 'Pip starts on four'
  'lily-is-on' = 'Lily is on nine'; 'berry-is-on' = 'The berry is on eight'; 'cricket-is-on' = 'Cricket is on four'
  'turtle-is-on' = 'Turtle is on six'; 'kf-is-on' = 'Keyword Frog is on three'; 'pip-hops' = 'Pip hops three'
  'pip-hops-forward' = 'Pip hops forward three'; 'pip-hops-back' = 'Pip hops back two'; 'then-pip-takes' = 'Then Pip takes two'
  'cricket-hops' = 'Cricket hops three'; 'turtle-hops' = 'Turtle hops three'; 'story-says' = 'The story says three'
  'hops-lands-on' = 'four hops. Pip lands on four'; 'q-how-many-more-is' = 'How many more is nine'
  'q-how-many-less-is' = 'How many less is six'; 'than' = 'nine than six'; 'and' = 'three and two'; 'more-is' = 'two more is five'
  'take-away' = 'seven take away two'; 'is' = 'two is five'; 'more-than' = 'three more than six'; 'i-land-on' = 'I land on six'
  'more' = 'Pip hops three more'; 'more-hops' = 'Then Pip takes two more hops'; 'back' = 'Pip hops two back'
}

Add-Type -TypeDefinition @'
using System;
using System.Text;
public static class PipAlign {
  static readonly string[] Num = { "zero","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve","thirteen","fourteen","fifteen","sixteen","seventeen","eighteen","nineteen","twenty" };
  public static string Norm(string s) {
    s = (s ?? "").ToLowerInvariant();
    var sb = new StringBuilder();
    int i = 0;
    while (i < s.Length) {
      if (char.IsDigit(s[i])) { int j = i; while (j < s.Length && char.IsDigit(s[j])) j++; int v; if (int.TryParse(s.Substring(i, j - i), out v) && v <= 20) sb.Append(" " + Num[v] + " "); else sb.Append(' '); i = j; continue; }
      char c = s[i];
      sb.Append((c >= 'a' && c <= 'z') || c == '\'' ? c : ' ');
      i++;
    }
    return string.Join(" ", sb.ToString().Replace("'", "").Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries));
  }
  static int Lev(string a, string b) {
    var d = new int[b.Length + 1];
    for (int j = 0; j <= b.Length; j++) d[j] = j;
    for (int i = 1; i <= a.Length; i++) {
      int prev = d[0]; d[0] = i;
      for (int j = 1; j <= b.Length; j++) { int t = d[j]; d[j] = Math.Min(Math.Min(d[j] + 1, d[j - 1] + 1), prev + (a[i - 1] == b[j - 1] ? 0 : 1)); prev = t; }
    }
    return d[b.Length];
  }
  public static double Sim(string a, string b) {
    a = Norm(a); b = Norm(b);
    if (a.Length == 0 && b.Length == 0) return 1;
    if (a.Length == 0 || b.Length == 0) return 0;
    return 1.0 - (double)Lev(a, b) / Math.Max(a.Length, b.Length);
  }
  // Returns, for each item, the first segment and how many segments (1-3) it uses; -1, 0 when not found.
  public static int[] Align(string[] segs, string[][] items, int band) {
    int n = segs.Length, m = items.Length;
    double NEG = -1e18;
    var dp = new double[n + 1, m + 1]; var how = new int[n + 1, m + 1];
    for (int j = 0; j <= n; j++) for (int i = 0; i <= m; i++) dp[j, i] = NEG;
    dp[0, 0] = 0;
    for (int j = 0; j <= n; j++) for (int i = 0; i <= m; i++) {
      double v = dp[j, i]; if (v == NEG) continue;
      if (j < n && v - 0.15 > dp[j + 1, i]) { dp[j + 1, i] = v - 0.15; how[j + 1, i] = 0; }
      if (i < m && v - 0.7 > dp[j, i + 1]) { dp[j, i + 1] = v - 0.7; how[j, i + 1] = -1; }
      if (i < m && Math.Abs(j * (double)m / Math.Max(1, n) - i) <= band) {
        string joined = "";
        for (int k = 1; k <= 3 && j + k <= n; k++) {
          joined = k == 1 ? segs[j] : joined + " " + segs[j + k - 1];
          double s = 0; foreach (var alt in items[i]) s = Math.Max(s, Sim(alt, joined));
          double w = v + (s - 0.45) - 0.03 * (k - 1) + 1e-4 * j;
          if (w > dp[j + k, i + 1]) { dp[j + k, i + 1] = w; how[j + k, i + 1] = k; }
        }
      }
    }
    var res = new int[2 * m];
    for (int i = 0; i < m; i++) { res[2 * i] = -1; res[2 * i + 1] = 0; }
    int jj = n, ii = m;
    while (jj > 0 || ii > 0) {
      int h = how[jj, ii];
      if (h == 0) jj--;
      else if (h == -1) ii--;
      else { res[2 * (ii - 1)] = jj - h; res[2 * (ii - 1) + 1] = h; jj -= h; ii--; }
    }
    return res;
  }
}
'@

$items = @()
foreach ($g in $ORDER) { foreach ($id in ($g[1] -split ' ')) { $items += [pscustomobject]@{ id = $id; kind = $g[0] } } }

# Words come from the tool itself, so the check page always matches what's on screen.
$src = [IO.File]::ReadAllText((Join-Path $root 'index.html'))
$block = [regex]::Match($src, '(?s)const LINES = \{(.*?)\n\};').Groups[1].Value
$WORDS = @{}
foreach ($m in [regex]::Matches($block, "(?m)^  '([a-z0-9-]+)': (?:""(.*)""|'(.*)'),?\s*$")) {
  $WORDS[$m.Groups[1].Value] = if ($m.Groups[2].Success) { $m.Groups[2].Value } else { $m.Groups[3].Value }
}
0..20 | ForEach-Object { $WORDS["n$_"] = "$_" }
$missing = @($WORDS.Keys | Where-Object { -not ($items.id -contains $_) }) + @($items.id | Where-Object { -not $WORDS.ContainsKey($_) })
if ($missing.Count) { throw "The cut order and the tool's lines don't match: $($missing -join ', '). Update `$ORDER." }

# ---- Find the sounds ----------------------------------------------------------
function Invoke-FF([string[]]$ffArgs) {
  $err = [IO.Path]::GetTempFileName()
  $p = Start-Process -FilePath $ffmpeg -ArgumentList $ffArgs -NoNewWindow -Wait -PassThru -RedirectStandardError $err
  $t = [IO.File]::ReadAllText($err); Remove-Item $err
  if ($p.ExitCode -ne 0) { throw "ffmpeg failed: $t" }
  return $t
}
function Get-Peak([double]$a, [double]$d) {
  $t = Invoke-FF @('-hide_banner', '-ss', $a.ToString($inv), '-t', $d.ToString($inv), '-i', "`"$Raw`"", '-af', 'volumedetect', '-f', 'null', '-')
  $m = [regex]::Match($t, 'max_volume: (-?[\d.]+|-inf) dB')
  if (-not $m.Success -or $m.Groups[1].Value -eq '-inf') { return -99 }
  return [double]::Parse($m.Groups[1].Value, $inv)
}
$dur = [double]::Parse((& $ffprobe -v error -show_entries format=duration -of csv=p=0 "$Raw").Trim(), $inv)
# Clap and breath levels follow the recording's loudest point, so a quieter recording still works.
$top = Get-Peak 0 $dur
$CLAP_PEAK = [math]::Min($CLAP_PEAK, $top - 6)
$QUIET_PEAK = [math]::Min($QUIET_PEAK, $top - 16)
$log = Invoke-FF @('-hide_banner', '-nostats', '-i', "`"$Raw`"", '-af', "silencedetect=noise=$($Noise.ToString($inv))dB:d=$($INNER_MIN.ToString($inv))", '-f', 'null', '-')
$sil = @(); $open = $null
foreach ($line in ($log -split "`n")) {
  $m = [regex]::Match($line, 'silence_start: (-?[\d.]+)'); if ($m.Success) { $open = [math]::Max(0.0, [double]::Parse($m.Groups[1].Value, $inv)) }
  $m = [regex]::Match($line, 'silence_end: ([\d.]+)'); if ($m.Success) { $sil += , @($open, [double]::Parse($m.Groups[1].Value, $inv)); $open = $null }
}
if ($null -ne $open) { $sil += , @($open, $dur) }

# Sounds are the stretches between silences.
$sounds = @(); $t = 0.0
foreach ($s in $sil) { if ($s[0] - $t -gt 0.01) { $sounds += [pscustomobject]@{ a = $t; b = $s[0] } }; $t = $s[1] }
if ($dur - $t -gt 0.01) { $sounds += [pscustomobject]@{ a = $t; b = $dur } }
if (-not $sounds.Count) { throw "No sound found above $Noise dB. Try a lower -Noise." }

# Lines are runs of sounds separated by less than LINE_GAP.
$segs = New-Object System.Collections.ArrayList
$cur = $null
foreach ($s in $sounds) {
  if ($null -eq $cur -or ($s.a - $cur.parts[$cur.parts.Count - 1].b) -ge $LINE_GAP) {
    $cur = [pscustomobject]@{ parts = New-Object System.Collections.ArrayList; note = '' }; [void]$segs.Add($cur)
  }
  [void]$cur.parts.Add($s)
}
function SegA($g) { $g.parts[0].a }
function SegB($g) { $g.parts[$g.parts.Count - 1].b }

# Manual fixes first, so their times match the report.
foreach ($j in ($JoinAt | Sort-Object -Descending)) {
  $i = 0..($segs.Count - 2) | Where-Object { [math]::Abs((SegA $segs[$_]) - $j) -lt 0.6 } | Select-Object -First 1
  if ($null -eq $i) { throw "-JoinAt $j matches no line start." }
  foreach ($p in $segs[$i + 1].parts) { [void]$segs[$i].parts.Add($p) }; $segs.RemoveAt($i + 1)
}
foreach ($t0 in $SplitAt) {
  $i = 0..($segs.Count - 1) | Where-Object { (SegA $segs[$_]) -le $t0 -and (SegB $segs[$_]) -ge $t0 } | Select-Object -First 1
  if ($null -eq $i -or $segs[$i].parts.Count -lt 2) { throw "-SplitAt $t0 is not inside a line with a pause in it." }
  $ps = $segs[$i].parts; $best = 1
  for ($k = 1; $k -lt $ps.Count; $k++) { if ([math]::Abs(($ps[$k - 1].b + $ps[$k].a) / 2 - $t0) -lt [math]::Abs(($ps[$best - 1].b + $ps[$best].a) / 2 - $t0)) { $best = $k } }
  $splitSeg = [pscustomobject]@{ parts = New-Object System.Collections.ArrayList; note = '' }
  for ($k = $best; $k -lt $ps.Count; $k++) { [void]$splitSeg.parts.Add($ps[$k]) }
  $ps.RemoveRange($best, $ps.Count - $best)
  $segs.Insert($i + 1, $splitSeg)
}
foreach ($d in $DropAt) {
  $i = 0..($segs.Count - 1) | Where-Object { [math]::Abs((SegA $segs[$_]) - $d) -lt 0.6 } | Select-Object -First 1
  if ($null -eq $i) { throw "-DropAt $d matches no line start." }
  $segs[$i].note = 'dropped (-DropAt)'
}

# Claps and clicks.
$events = @()
for ($i = 0; $i -lt $segs.Count; $i++) {
  $g = $segs[$i]; if ($g.note) { continue }
  # A whole stretch that never gets loud is a breath or a noise, not a line.
  if ((Get-Peak (SegA $g) ((SegB $g) - (SegA $g) + 0.01)) -lt $QUIET_PEAK) {
    $g.note = 'quiet sound (breath or noise), ignored'; $events += "quiet sound at $((SegA $g).ToString('0.0', $inv)) s: ignored"; continue
  }
  # A breath or click just before or after a read is joined to it; take it off the edge.
  while ($g.parts.Count -gt 1) {
    $did = $false
    foreach ($edge in @(($g.parts.Count - 1), 0)) {
      $p = $g.parts[$edge]; $pd = $p.b - $p.a; $pk = Get-Peak $p.a ([math]::Max($pd, 0.05))
      if ($pk -lt $QUIET_PEAK -or ($pd -le $CLAP_MAX -and $pk -lt $CLAP_PEAK)) {
        $g.parts.RemoveAt($edge); $did = $true
        $events += "quiet sound at $($p.a.ToString('0.0', $inv)) s: trimmed off the edge of a line"
        break
      }
    }
    if (-not $did) { break }
  }
  # When matching by words, a short loud word ("Look.") can look like a clap, so fumbles are found by
  # their words instead ("cancel", "clap") after transcribing.
  if ($Model) { continue }
  $last = $g.parts[$g.parts.Count - 1]; $ld = $last.b - $last.a
  if ($ld -gt $CLAP_MAX) { continue }
  $loud = (Get-Peak $last.a ([math]::Max($ld, 0.05))) -ge $CLAP_PEAK
  $at = (SegA $g).ToString('0.0', $inv)
  if ($g.parts.Count -eq 1) {
    if ($loud) {
      $g.note = 'clap'
      for ($k = $i - 1; $k -ge 0; $k--) { if (-not $segs[$k].note) { $segs[$k].note = 'fumble (before a clap)'; break } }
      $events += "clap at $at s: threw out the read before it"
    } else { $g.note = 'click (ignored)'; $events += "quiet click at $at s: ignored" }
  } elseif ($loud) {
    $g.note = 'fumble (clap right after)'; $events += "read ending in a clap at $at s: threw it out"
  }
}
$kept = @($segs | Where-Object { -not $_.note })

$rawDir = Split-Path -Parent $Raw
$checkDir = Join-Path $rawDir 'Pip cut check'
New-Item -ItemType Directory -Force $checkDir | Out-Null
$report = New-Object System.Collections.Generic.List[string]
$report.Add("Recording: $Raw ($($dur.ToString('0.0', $inv)) s), threshold $Noise dB, line gap $LINE_GAP s, peak $top dB (clap above $CLAP_PEAK, breath below $QUIET_PEAK)")
$report.Add("Stretches of speech: $($kept.Count) for $($items.Count) lines. Segments in all: $($segs.Count).")
$events | ForEach-Object { $report.Add($_) }
$report.Add('')
$reportPath = Join-Path $checkDir 'cut-report.txt'

# $assign[i] holds the sound parts for line i, or $null when the line wasn't found.
$assign = New-Object object[] $items.Count
$missingIds = @()
if ($Model) {
  # ---- Match by words (whisper.cpp speech-to-text, run locally) ----
  if (-not (Test-Path $Model)) { throw "Model not found: $Model" }
  $modelDir = Split-Path -Parent (Resolve-Path $Model).Path; $modelName = Split-Path -Leaf $Model
  $cacheFile = Join-Path $checkDir ('transcripts-' + ([IO.Path]::GetFileNameWithoutExtension($Raw) -replace '[^A-Za-z0-9]+', '_') + '.txt')  # one per recording
  $cache = @{}
  if (Test-Path $cacheFile) { foreach ($l in [IO.File]::ReadAllLines($cacheFile, [Text.Encoding]::UTF8)) { $k, $v = $l -split '\|', 2; $cache[$k] = $v } }
  $texts = @()
  for ($j = 0; $j -lt $kept.Count; $j++) {
    $a = SegA $kept[$j]; $b = SegB $kept[$j]
    $key = '{0:0.00}-{1:0.00}' -f $a, $b
    if (-not $cache.ContainsKey($key)) {
      $dest = Join-Path $modelDir 'pip-seg.txt'; if (Test-Path $dest) { Remove-Item $dest }
      $err = [IO.Path]::GetTempFileName()
      $st = [math]::Max(0.0, $a - 0.15)
      $pr = Start-Process -FilePath $ffmpeg -WorkingDirectory $modelDir -NoNewWindow -Wait -PassThru -RedirectStandardError $err -ArgumentList @(
        '-hide_banner', '-nostats', '-ss', $st.ToString('0.000', $inv), '-t', ($b - $st + 0.3).ToString('0.000', $inv), '-i', "`"$Raw`"",
        '-af', "whisper=model=${modelName}:language=en:queue=30:destination=pip-seg.txt:format=text", '-f', 'null', 'NUL')
      Remove-Item $err
      $txt = if (Test-Path $dest) { ((Get-Content $dest -Encoding UTF8) -join ' ').Trim() } else { '' }
      $cache[$key] = $txt -replace '\|', ' '
      Add-Content -Path $cacheFile -Value "$key|$($cache[$key])" -Encoding utf8
      Write-Host ("  heard {0,6:0.0} s: {1}" -f $a, $cache[$key])
    }
    $texts += $cache[$key]
  }
  # A spoken "cancel" or "clap" throws out the stretch just before it, and is dropped itself. When "cancel"
  # came out in the same breath as the fumble ("Tap the hop buttons, each... cancel"), that stretch is the
  # fumble, so only it goes. (Going back further, to the last long pause, ate whole groups of quick lines.)
  $keep = New-Object System.Collections.ArrayList; $ktext = New-Object System.Collections.ArrayList
  for ($j = 0; $j -lt $kept.Count; $j++) {
    if ($texts[$j] -match '(?i)\b(cancel|clap)\b') {
      $at = (SegA $kept[$j]).ToString('0.0', $inv)
      $rest = @(($texts[$j] -replace '(?i)\b(cancel|clap)\b', ' ') -split '[^A-Za-z0-9]+' | Where-Object { $_ })
      if ($rest.Count -ge 3) { $report.Add("""$($texts[$j])"" at $at s: a fumble and its cancel in one breath, thrown out") }
      # Otherwise the read right before it, and only if that read wasn't itself a cancel.
      elseif ($j -gt 0 -and $keep.Count -and [object]::ReferenceEquals($keep[$keep.Count - 1], $kept[$j - 1])) {
        $kept[$j - 1].note = 'fumble (cancelled)'
        $report.Add("""$($texts[$j])"" at $at s: threw out the read before it (""$($ktext[$ktext.Count - 1])"")")
        $keep.RemoveAt($keep.Count - 1); $ktext.RemoveAt($ktext.Count - 1)
      } else { $report.Add("""$($texts[$j])"" at $at s: dropped") }
      $kept[$j].note = 'cancel'
      continue
    }
    [void]$keep.Add($kept[$j]); [void]$ktext.Add($texts[$j])
  }
  $kept = @($keep); $texts = [string[]]@($ktext)
  # Each line's expected words, with the carrier version for lines read with numbers around them.
  $alts = @()
  foreach ($it in $items) { $x = @($WORDS[$it.id]); if ($CARRIER.ContainsKey($it.id)) { $x += $CARRIER[$it.id] }; $alts += , [string[]]$x }
  $map = [PipAlign]::Align([string[]]$texts, [string[][]]$alts, 30)
  $report.Add('line                  start   heard                                   match')
  for ($i = 0; $i -lt $items.Count; $i++) {
    $j0 = $map[2 * $i]; $k = $map[2 * $i + 1]; $id = $items[$i].id
    if ($j0 -lt 0) { $missingIds += $id; $report.Add(('{0,-20}  (not found) expected "{1}"' -f $id, $WORDS[$id])); continue }
    $parts = New-Object System.Collections.ArrayList
    for ($q = $j0; $q -lt $j0 + $k; $q++) { foreach ($p in $kept[$q].parts) { [void]$parts.Add($p) } }
    $heard = ($texts[$j0..($j0 + $k - 1)] -join ' ')
    $simPiece = [PipAlign]::Sim($WORDS[$id], $heard)
    $simCarrier = if ($CARRIER.ContainsKey($id)) { [PipAlign]::Sim($CARRIER[$id], $heard) } else { -1 }
    $assign[$i] = [pscustomobject]@{ parts = $parts; heard = $heard; sim = [math]::Max($simPiece, $simCarrier); withNumber = ($simCarrier -gt $simPiece) }
    $flag = if ($assign[$i].sim -lt 0.6) { '  <- CHECK' } else { '' }
    $report.Add(('{0,-20}  {1,6:0.0}  {2,-38}  {3:0.00}{4}' -f $id, $parts[0].a, $heard, $assign[$i].sim, $flag))
  }
  $used = @{}; for ($i = 0; $i -lt $items.Count; $i++) { if ($map[2 * $i] -ge 0) { for ($q = $map[2 * $i]; $q -lt $map[2 * $i] + $map[2 * $i + 1]; $q++) { $used[$q] = 1 } } }
  $report.Add('')
  for ($j = 0; $j -lt $kept.Count; $j++) { if (-not $used.ContainsKey($j)) { $report.Add(('not used: {0,6:0.0} s "{1}" (a re-read or extra speech)' -f (SegA $kept[$j]), $texts[$j])) } }
  [IO.File]::WriteAllLines($reportPath, $report)
  if ($missingIds.Count) { Write-Host "Not found: $($missingIds -join ', '). These can be re-recorded on their own." -ForegroundColor Yellow }
} else {
  # ---- Match by count: the Nth stretch is the Nth line ----
  $report.Add('start    length  parts  -> line')
  $ki = 0
  foreach ($g in $segs) {
    $a = SegA $g; $len = (SegB $g) - $a
    $who = if ($g.note) { "($($g.note))" } elseif ($ki -lt $items.Count) { $items[$ki].id + ': ' + $WORDS[$items[$ki].id] } else { '(extra: no line left)' }
    if (-not $g.note) { $ki++ }
    $report.Add(('{0,7:0.0}  {1,6:0.00}  {2,5}  -> {3}' -f $a, $len, $g.parts.Count, $who))
  }
  [IO.File]::WriteAllLines($reportPath, $report)
  if ($kept.Count -gt $items.Count -or ($kept.Count -lt $items.Count -and -not $Partial)) {
    Write-Host "Found $($kept.Count) lines, expected $($items.Count). Nothing written." -ForegroundColor Red
    Write-Host "See $reportPath. Fix with -DropAt / -JoinAt or a different -Noise, or match by words with -Model, then run again."
    exit 1
  }
  for ($i = 0; $i -lt $kept.Count; $i++) { $assign[$i] = [pscustomobject]@{ parts = $kept[$i].parts; heard = ''; sim = 1; withNumber = $true } }
}

# ---- Cut points -----------------------------------------------------------------
$plan = @(); $warn = @()
for ($i = 0; $i -lt $items.Count; $i++) {
  if ($null -eq $assign[$i]) { continue }
  $it = $items[$i]; $p = $assign[$i].parts; $n = $p.Count
  $first = $p[0].a; $lastB = $p[$n - 1].b
  # A carrier line read without its numbers is kept whole.
  $plain = $Model -and -not $assign[$i].withNumber
  switch ($it.kind) {
    'before' { if ($plain) { $s = $first; $e = $lastB } elseif ($n -lt 2) { $warn += "$($it.id): no pause before the number, so the clip has the number in it"; $s = $first; $e = $lastB } else { $s = $first; $e = $p[$n - 2].b } }
    'after'  { if ($plain) { $s = $first; $e = $lastB } elseif ($n -lt 2) { $warn += "$($it.id): no pause after the number, so the clip has the number in it"; $s = $first; $e = $lastB } else { $s = $p[$n - 1].a; $e = $lastB } }
    'middle' { if ($plain) { $s = $first; $e = $lastB } elseif ($n -lt 3) { $warn += "$($it.id): needs a pause on both sides, so the clip has numbers in it"; $s = $first; $e = $lastB } else { $s = $p[1].a; $e = $p[$n - 2].b } }
    default  { $s = $first; $e = $lastB }
  }
  if ($Model -and $assign[$i].sim -lt 0.6) { $warn += ("{0}: heard ""{1}"", expected ""{2}""" -f $it.id, $assign[$i].heard, $WORDS[$it.id]) }
  $head = if ($it.kind -eq 'whole' -or $it.kind -eq 'number' -or $it.kind -eq 'before') { $HEAD } else { $TIGHT }
  $s = [math]::Max(0.0, $s - $head); $e = [math]::Min($dur, $e + $TAIL[$it.kind])
  # Never let a tail reach the next sound.
  $next = $sounds | Where-Object { $_.a -gt $lastB + 0.01 } | Select-Object -First 1
  if ($next -and $e -gt $next.a - 0.05) { $e = [math]::Max($lastB, $next.a - 0.05) }
  # A rough length check: about a third of a second per word.
  $wc = ($WORDS[$it.id] -split '\s+').Count
  $expect = if ($it.kind -eq 'number') { 0.45 } else { [math]::Max(0.3, 0.32 * $wc) }
  $ratio = ($e - $s) / $expect
  if ($ratio -lt 0.35 -or $ratio -gt 3.0) { $warn += ("{0}: {1:0.00} s is a surprising length for ""{2}""" -f $it.id, ($e - $s), $WORDS[$it.id]) }
  $plan += [pscustomobject]@{ id = $it.id; s = $s; e = $e }
}
$warn | ForEach-Object { Write-Host "CHECK: $_" -ForegroundColor Yellow; $report.Add("CHECK: $_") }
[IO.File]::WriteAllLines($reportPath, $report)

if ($DryRun) { Write-Host "Dry run: $($plan.Count) of $($items.Count) lines ready to cut. Report: $reportPath" -ForegroundColor Green; exit 0 }

if ($Level -ne 0 -and $Gain -ne 0) { throw "Use -Gain or -Level, not both." }
if ($Gain -gt 0 -and $top + $Gain -gt -1) { throw "-Gain $Gain would push the loudest moment ($top dB) to $($top + $Gain) dB. Use $([math]::Floor((-3 - $top) * 10) / 10) or less." }
New-Item -ItemType Directory -Force $OutDir | Out-Null
$clash = @($plan | Where-Object { Test-Path (Join-Path $OutDir "$($_.id).mp3") })
if ($clash.Count -and -not $Force) { throw "$($clash.Count) MP3s already exist in $OutDir (first: $($clash[0].id).mp3). Run with -Force to replace them." }
$levelLog = @()
$eqPre = if ($EQ) { $EQ.TrimEnd(',') + ',' } else { '' }
foreach ($c in $plan) {
  $out = Join-Path $OutDir "$($c.id).mp3"
  $g = $Gain
  if ($Level -ne 0) {
    # The level of the speech alone (pauses left out), and the clip's own peak.
    $t = (Invoke-FF @('-hide_banner', '-nostats', '-ss', $c.s.ToString('0.000', $inv), '-t', ($c.e - $c.s).ToString('0.000', $inv), '-i', "`"$Raw`"", '-af', ($eqPre + 'silenceremove=start_periods=1:start_threshold=-50dB:stop_periods=-1:stop_threshold=-50dB:stop_duration=0.05,volumedetect'), '-f', 'null', '-'))
    $sm = [double]::Parse([regex]::Match($t, 'mean_volume: (-?[\d.]+)').Groups[1].Value, $inv)
    $pk = [double]::Parse([regex]::Match($t, 'max_volume: (-?[\d.]+)').Groups[1].Value, $inv)
    $g = [math]::Round([math]::Min($Level - $sm, -1 - $pk), 1)
    $levelLog += ('{0,-20} speech {1,6:0.0} dB  peak {2,6:0.0} dB  gain {3,5:+0.0;-0.0} dB{4}' -f $c.id, $sm, $pk, $g, $(if ($g -lt $Level - $sm - 0.05) { '  (held by its peak)' } else { '' }))
  }
  $af = $eqPre + "volume=$($g.ToString($inv))dB"
  $gainArgs = @('-af', $af)
  $ffArgs = @('-hide_banner', '-y', '-ss', $c.s.ToString('0.000', $inv), '-t', ($c.e - $c.s).ToString('0.000', $inv), '-i', "`"$Raw`"") + $gainArgs + @('-ac', '1', '-c:a', 'libmp3lame', '-b:a', '160k', "`"$out`"")
  [void](Invoke-FF $ffArgs)
}
if ($levelLog.Count) { [IO.File]::WriteAllLines((Join-Path $checkDir 'levels.txt'), $levelLog); Write-Host "Per-clip volume: $(Join-Path $checkDir 'levels.txt')" }

# A page to listen through every clip next to its words.
$rows = ($plan | ForEach-Object {
  $u = ([Uri](Join-Path $OutDir "$($_.id).mp3")).AbsoluteUri
  $w = [Net.WebUtility]::HtmlEncode($WORDS[$_.id])
  "<tr><td><code>$($_.id)</code></td><td>$w</td><td><audio controls preload=""none"" src=""$u""></audio></td></tr>"
}) -join "`n"
$html = "<!doctype html><meta charset=""utf-8""><title>Pip cut check</title><style>body{font:16px system-ui;margin:16px}td{padding:4px 8px;border-bottom:1px solid #ddd}code{font-size:13px}</style><h1>Pip cut check</h1><p>$($plan.Count) clips. Play through and note any ID that sounds wrong.</p><table>$rows</table>"
[IO.File]::WriteAllText((Join-Path $checkDir 'listen.html'), $html, (New-Object Text.UTF8Encoding $false))
Write-Host "Wrote $($plan.Count) MP3s to $OutDir" -ForegroundColor Green
Write-Host "Listen through: $(Join-Path $checkDir 'listen.html')"
exit 0
