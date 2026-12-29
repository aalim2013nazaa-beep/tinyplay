# tinyplay
A PowerShell music player with cava-style bars, for Windows.
Queue songs, save playlists and replay recent ones. Plays from SoundCloud with no login needed.

## Install (once)
Open PowerShell and run:

    winget install yt-dlp.yt-dlp Gyan.FFmpeg
    mkdir -Force $HOME\tinyplay
    iwr https://raw.githubusercontent.com/aalim2013nazaa-beep/tinyplay/main/tinyplay.ps1 -OutFile $HOME\tinyplay\tinyplay.ps1

Then close PowerShell.

## Play
Open PowerShell and run:

    powershell -ExecutionPolicy Bypass -File $HOME\tinyplay\tinyplay.ps1

Then type a command and press Enter.

## Commands

| Type | What it does |
|---|---|
| `!play song - artist` | Plays a song now |
| `!add song - artist` | Adds a song to the queue |
| `!skip` | Skips to the next song |
| `!pause` | Pauses the song |
| `!resume` | Resumes the song |
| `!stop` | Stops and clears the queue |
| `!remove 2` | Removes song 2 from the queue |
| `!again 1` | Replays song 1 from recently played |
| `!save chill` | Saves the current song and queue as a playlist called chill |
| `!load chill` | Adds the chill playlist to the queue |
| `!lists` | Shows your playlists |
| `!delete chill` | Deletes the chill playlist |
| `!source sc` | Uses SoundCloud (default) |
| `!source yt` | Uses YouTube (needs Firefox signed in to YouTube) |
| `!help` | Shows the list of commands |
| `!quit` | Closes the player |

## Good to know
- Some songs aren't on SoundCloud, and you may get a remix or cover. Check the title on screen.
- The screen may freeze for a few seconds while a song downloads.
- Make the window fairly tall so the screen doesn't scroll.
- Playlists and history are saved in `tinyplay-data.json` in your user folder.
- If something is "not recognized", reopen PowerShell and run the install steps again.
