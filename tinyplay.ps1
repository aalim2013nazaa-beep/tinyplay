# tinyplay: type  !play song - artist
$ErrorActionPreference = 'Stop'

foreach ($tool in 'yt-dlp', 'ffmpeg', 'ffplay') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        Write-Host "Missing $tool. Run: winget install yt-dlp.yt-dlp Gyan.FFmpeg  (then reopen PowerShell)" -ForegroundColor Red
        return
    }
}

# Goertzel filter: how loud is each frequency band right now (C# so it's fast)
if (-not ('Bars' -as [type])) {
Add-Type @"
using System;
public static class Bars {
    public static double[] Levels(byte[] pcm, int start, int count) {
        var result = new double[count];
        const int N = 1024;
        for (int b = 0; b < count; b++) {
            double freq = 60 * Math.Pow(3500.0 / 60, b / (double)(count - 1));
            double c = 2 * Math.Cos(2 * Math.PI * freq / 8000), s1 = 0, s2 = 0;
            for (int i = 0; i < N; i++) {
                int p = (start + i) * 2;
                if (p + 1 >= pcm.Length) break;
                double w = 0.5 - 0.5 * Math.Cos(2 * Math.PI * i / (N - 1));
                double s = w * BitConverter.ToInt16(pcm, p) / 32768.0 + c * s1 - s2;
                s2 = s1; s1 = s;
            }
            double mag = Math.Sqrt(Math.Max(0, s1 * s1 + s2 * s2 - c * s1 * s2)) / (N / 4);
            double db = 20 * Math.Log10(mag + 1e-9);
            result[b] = Math.Max(0, Math.Min(1, (db + 55) / 45));
        }
        return result;
    }
}
"@
}

function Play-Song([string]$query) {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ("tinyplay-" + [guid]::NewGuid())
    New-Item -ItemType Directory $dir | Out-Null
    $player = $null
    try {
        Write-Host "Searching for $query ..." -ForegroundColor DarkGray
        $title = yt-dlp "scsearch5:$query" --match-filter "duration>60" --max-downloads 1 -f bestaudio --no-playlist -q --no-warnings --no-simulate --print title -o "$dir\song.%(ext)s"
        $song = Get-ChildItem $dir -Filter 'song.*' | Select-Object -First 1
        if (-not $song) { Write-Host "Couldn't get that one." -ForegroundColor Red; return }

        ffmpeg -v error -i $song.FullName -ac 1 -ar 8000 -f s16le "$dir\viz.raw"
        $pcm = [IO.File]::ReadAllBytes("$dir\viz.raw")
        $length = $pcm.Length / 16000

        Clear-Host
        [Console]::CursorVisible = $false
        Write-Host "`n  $title" -ForegroundColor White
        Write-Host "  q = stop`n" -ForegroundColor DarkGray
        $top = [Console]::CursorTop
        $height = 12
        1..($height + 1) | ForEach-Object { Write-Host '' }
        $top = [Console]::CursorTop - $height - 1

        $player = Start-Process ffplay -ArgumentList "-nodisp -autoexit -loglevel quiet `"$($song.FullName)`"" -NoNewWindow -PassThru
        $clock = [Diagnostics.Stopwatch]::StartNew()
        $smooth = $null

        while (-not $player.HasExited) {
            if ([Console]::KeyAvailable -and [Console]::ReadKey($true).KeyChar -eq 'q') { break }
            $count = [Math]::Max(8, [Math]::Min(32, [int](([Console]::WindowWidth - 4) / 3)))
            if (-not $smooth -or $smooth.Count -ne $count) { $smooth = New-Object double[] $count }
            $now = $clock.Elapsed.TotalSeconds
            $levels = [Bars]::Levels($pcm, [int]($now * 8000), $count)
            # rise instantly, fall gently
            for ($i = 0; $i -lt $count; $i++) { $smooth[$i] = [Math]::Max($levels[$i], $smooth[$i] * 0.82) }

            [Console]::SetCursorPosition(0, $top)
            for ($row = $height; $row -ge 1; $row--) {
                $line = '  '
                foreach ($v in $smooth) {
                    $fill = [int][Math]::Max(0, [Math]::Min(8, [Math]::Round(($v * $height - $row + 1) * 8)))
                    $ch = if ($fill -eq 0) { ' ' } else { [string][char](0x2580 + $fill) }
                    $line += $ch * 2 + ' '
                }
                $color = if ($row -gt 8) { 'Magenta' } elseif ($row -gt 4) { 'Blue' } else { 'Cyan' }
                Write-Host $line -ForegroundColor $color
            }
            Write-Host ("  {0:mm\:ss} / {1:mm\:ss}" -f [timespan]::FromSeconds($now), [timespan]::FromSeconds($length)) -ForegroundColor DarkGray -NoNewline
            Start-Sleep -Milliseconds 30
        }
    }
    finally {
        if ($player -and -not $player.HasExited) { $player.Kill(); $player.WaitForExit() }
        [Console]::CursorVisible = $true
        Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Clear-Host
while ($true) {
    Write-Host "`n!play song - artist   (!quit to leave)" -ForegroundColor DarkGray
    Write-Host '> ' -NoNewline
    $text = "$([Console]::ReadLine())".Trim()
    if ($text -eq '!quit') { break }
    if ($text -match '^!play\s+(.+)$') {
        try { Play-Song ($Matches[1] -replace '"', ''); Write-Host '' }
        catch { Write-Host $_.Exception.Message -ForegroundColor Red }
    }
}
