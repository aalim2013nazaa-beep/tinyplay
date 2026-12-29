# tinyplay
A PowerShell music player with cava-style bars, for Windows.
Type a song name and it plays it from SoundCloud. No login needed.

## Install (once)
Open PowerShell and run:

    winget install yt-dlp.yt-dlp Gyan.FFmpeg
    mkdir -Force $HOME\tinyplay
    iwr https://raw.githubusercontent.com/aalim2013nazaa-beep/tinyplay/main/tinyplay.ps1 -OutFile $HOME\tinyplay\tinyplay.ps1

Then close PowerShell.

## Play
Open PowerShell and run:

    powershell -ExecutionPolicy Bypass -File $HOME\tinyplay\tinyplay.ps1

Then type:

    !play song - artist

Press `q` to stop a song, or type `!quit` to leave.

## Good to know
- Some songs aren't on SoundCloud, and you may get a remix or cover. Check the title above the bars.
- There's a short wait while the song downloads. The temporary file is deleted afterwards.
- If something is "not recognized", reopen PowerShell and run the install steps again.
