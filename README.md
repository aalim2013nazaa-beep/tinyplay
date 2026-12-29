# tinyplay
A PowerShell music player with cava-style bars, for Windows.

## Install (once)
Open PowerShell and run:

    winget install yt-dlp.yt-dlp Gyan.FFmpeg
    mkdir -Force $HOME\tinyplay
    iwr https://raw.githubusercontent.com/aalim2013nazaa-beep/tinyplay/main/tinyplay.ps1 -OutFile $HOME\tinyplay\tinyplay.ps1

Then close PowerShell.

## Play
Open PowerShell and run:

    powershell -ExecutionPolicy Bypass -File $HOME\tinyplay\tinyplay.ps1

Then type `!play song - artist`.
Press `q` to stop a song, or type `!quit` to leave.
