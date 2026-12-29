# tinyplay v2
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
foreach ($t in 'yt-dlp', 'ffmpeg', 'ffplay') {
    if (-not (Get-Command $t -ErrorAction SilentlyContinue)) { Write-Host "Missing $t. Run: winget install yt-dlp.yt-dlp Gyan.FFmpeg"; return }
}
if (-not ('Bars' -as [type])) {
Add-Type @"
using System;
public static class Bars {
    public static double[] Levels(byte[] pcm, int start, int count) {
        var r = new double[count];
        for (int b = 0; b < count; b++) {
            double f = 60 * Math.Pow(3500.0 / 60, b / (double)(count - 1)), c = 2 * Math.Cos(2 * Math.PI * f / 8000), s1 = 0, s2 = 0;
            for (int i = 0; i < 1024 && (start + i) * 2 + 1 < pcm.Length; i++) {
                double s = (0.5 - 0.5 * Math.Cos(2 * Math.PI * i / 1023)) * BitConverter.ToInt16(pcm, (start + i) * 2) / 32768.0 + c * s1 - s2;
                s2 = s1; s1 = s;
            }
            double db = 20 * Math.Log10(Math.Sqrt(Math.Max(0, s1 * s1 + s2 * s2 - c * s1 * s2)) / 256 + 1e-9);
            r[b] = Math.Max(0, Math.Min(1, (db + 55) / 45));
        }
        return r;
    }
}
"@
}

$file = Join-Path $HOME 'tinyplay-data.json'
$data = @{ recent = @(); lists = @{}; source = 'sc' }
if (Test-Path $file) {
    $j = Get-Content $file -Raw -Encoding UTF8 | ConvertFrom-Json
    $data.recent = @($j.recent); $data.source = $j.source
    foreach ($p in $j.lists.PSObject.Properties) { $data.lists[$p.Name] = @($p.Value) }
}
function Save { $data | ConvertTo-Json -Depth 5 | Set-Content $file -Encoding UTF8 }

$queue = New-Object Collections.ArrayList
$s = @{ player = $null; query = $null; title = 'nothing playing'; pcm = $null; dir = $null; offset = 0.0; paused = $false; msg = 'type !help'; quit = $false }
$clock = New-Object Diagnostics.Stopwatch

function Kill-Player { if ($s.player -and -not $s.player.HasExited) { $s.player.Kill(); $s.player.WaitForExit() }; $s.player = $null; $clock.Reset() }
function Stop-Song {
    Kill-Player
    if ($s.dir) { Remove-Item $s.dir -Recurse -Force -ErrorAction SilentlyContinue }
    $s.dir = $null; $s.pcm = $null; $s.title = 'nothing playing'; $s.paused = $false; $s.offset = 0.0
}
function Start-Player {
    $at = $s.offset.ToString([Globalization.CultureInfo]::InvariantCulture)
    $s.player = Start-Process ffplay -ArgumentList "-nodisp -autoexit -loglevel quiet -ss $at `"$($s.song)`"" -NoNewWindow -PassThru
    $clock.Restart(); $s.paused = $false
}
function Play([string]$q) {
    Stop-Song
    $s.msg = "loading $q ..."; Draw ''
    $s.dir = Join-Path ([IO.Path]::GetTempPath()) "tinyplay-$([guid]::NewGuid())"
    New-Item -ItemType Directory $s.dir | Out-Null
    $find = if ($data.source -eq 'yt') { @('--cookies-from-browser', 'firefox', "ytsearch1:$q") } else { @("scsearch5:$q", '--match-filter', 'duration>60', '--max-downloads', '1') }
    $ErrorActionPreference = 'Continue'
    $out = yt-dlp @find -f bestaudio --no-playlist -q --no-warnings --no-simulate --encoding utf-8 --print title -o (Join-Path $s.dir 'song.%(ext)s') 2>&1
    $song = Get-ChildItem $s.dir -Filter 'song.*' | Select-Object -First 1
    $title = $out | Where-Object { $_ -is [string] } | Select-Object -First 1
    if (-not $song) { Stop-Song; $s.msg = "couldn't get: $q  $($out | Select-Object -First 1)"; return }
    $s.song = $song.FullName
    ffmpeg -v error -i $s.song -ac 1 -ar 8000 -f s16le "$($s.dir)\viz.raw"
    $s.pcm = [IO.File]::ReadAllBytes("$($s.dir)\viz.raw")
    $s.title = "$title"; $s.query = $q; $s.msg = ''
    $data.recent = @(@($q) + @($data.recent | Where-Object { $_ -and $_ -ne $q }) | Select-Object -First 20); Save
    Start-Player
}

function Line($text, $color = 'Gray') {
    $w = [Console]::WindowWidth - 1
    if ($text.Length -gt $w) { $text = $text.Substring(0, $w) }
    Write-Host $text.PadRight($w) -ForegroundColor $color
}
$smooth = New-Object double[] 24
function Draw($typed) {
    [Console]::SetCursorPosition(0, 0)
    Line " TINYPLAY  [$($data.source)]" White
    Line " > $($s.title)$(if ($s.paused) {'  (paused)'})" Green
    $now = $s.offset + $clock.Elapsed.TotalSeconds
    $lv = if ($s.pcm -and -not $s.paused) { [Bars]::Levels($s.pcm, [int]($now * 8000), 24) } else { New-Object double[] 24 }
    for ($i = 0; $i -lt 24; $i++) { $smooth[$i] = [Math]::Max($lv[$i], $smooth[$i] * 0.82) }
    for ($row = 8; $row -ge 1; $row--) {
        $l = ' '
        foreach ($v in $smooth) {
            $n = [int][Math]::Max(0, [Math]::Min(8, [Math]::Round(($v * 8 - $row + 1) * 8)))
            $l += $(if ($n) { [string][char](0x2580 + $n) } else { ' ' }) * 2 + ' '
        }
        Line $l $(if ($row -gt 5) { 'Magenta' } elseif ($row -gt 2) { 'Blue' } else { 'Cyan' })
    }
    $total = if ($s.pcm) { $s.pcm.Length / 16000 } else { 0 }
    Line (" {0:mm\:ss} / {1:mm\:ss}" -f [timespan]::FromSeconds($now), [timespan]::FromSeconds($total)) DarkGray
    Line " QUEUE ($($queue.Count))" Yellow
    for ($i = 0; $i -lt 4; $i++) { Line $(if ($i -lt $queue.Count) { "  $($i+1). $($queue[$i])" } else { '' }) }
    Line ' RECENT  (!again 1)' Yellow
    for ($i = 0; $i -lt 4; $i++) { Line $(if ($i -lt @($data.recent).Count) { "  $($i+1). $(@($data.recent)[$i])" } else { '' }) }
    Line " $($s.msg)" DarkYellow
    Write-Host "> $typed".PadRight([Console]::WindowWidth - 1) -NoNewline
}

function Run($text) {
    $cmd, $arg = $text.Trim() -split '\s+', 2
    $n = 0; [void][int]::TryParse($arg, [ref]$n)
    $s.msg = ''
    switch ($cmd) {
        '!play'   { if ($arg) { Play $arg } }
        '!add'    { if ($arg) { [void]$queue.Add($arg); $s.msg = 'queued' } }
        '!skip'   { Stop-Song }
        '!stop'   { $queue.Clear(); Stop-Song }
        '!pause'  { if ($s.player) { $s.offset += $clock.Elapsed.TotalSeconds; Kill-Player; $s.paused = $true } }
        '!resume' { if ($s.paused) { Start-Player } }
        '!remove' { if ($n -ge 1 -and $n -le $queue.Count) { $queue.RemoveAt($n - 1) } }
        '!again'  { if ($n -ge 1 -and $n -le @($data.recent).Count) { Play @($data.recent)[$n - 1] } }
        '!save'   { if ($arg) { $data.lists[$arg] = @(@($s.query) + @($queue) | Where-Object { $_ }); Save; $s.msg = "saved $arg" } }
        '!load'   { if ($arg -and $data.lists.ContainsKey($arg)) { foreach ($q in $data.lists[$arg]) { [void]$queue.Add($q) } } else { $s.msg = 'no such playlist' } }
        '!delete' { if ($arg) { $data.lists.Remove($arg); Save } }
        '!lists'  { $s.msg = "playlists: $($data.lists.Keys -join ', ')" }
        '!source' { if ($arg -in 'sc', 'yt') { $data.source = $arg; Save } }
        '!quit'   { $s.quit = $true }
        default   { $s.msg = '!play !add !skip !pause !resume !stop !remove !again !save !load !lists !delete !source !quit' }
    }
}

Clear-Host
$typed = ''
try {
    while (-not $s.quit) {
        while ([Console]::KeyAvailable) {
            $k = [Console]::ReadKey($true)
            if ($k.Key -eq 'Enter') { if ($typed) { $c = $typed; $typed = ''; Run $c } }
            elseif ($k.Key -eq 'Backspace') { if ($typed) { $typed = $typed.Substring(0, $typed.Length - 1) } }
            elseif (-not [char]::IsControl($k.KeyChar)) { $typed += $k.KeyChar }
        }
        if ($s.player -and $s.player.HasExited) { Stop-Song }
        if (-not $s.player -and -not $s.paused -and $queue.Count -and -not $s.quit) {
            $next = $queue[0]; $queue.RemoveAt(0); Play $next
        }
        Draw $typed
        Start-Sleep -Milliseconds 40
    }
}
finally { Stop-Song; Write-Host '' }
