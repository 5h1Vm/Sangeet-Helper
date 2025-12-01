# Sangeet Music Trimmer

So my cousin's getting married and somehow I ended up being the "music guy" for the Sangeet. Not because I'm actually good at this stuff - I just own a laptop and one aunt decided that's qualification enough.

My mom calls me with a list of songs they want to play. But here's the thing - they don't want full songs. They want pieces. "This part is nice, skip that part, only play the chorus" kind of situation. You know how family functions are.

I'm like, okay, I'll just download them and use Audacity to trim. 

Spent like three hours downloading videos, opening Audacity, finding the exact second, trimming, exporting, repeating. After the fourth song I'm sitting there at my laptop at midnight wondering why I didn't just say "no" when they asked.

So I did what any sleep-deprived person would do - I wrote a script to automate it instead of sleeping.

Two hours later, I had something that does all the trimming for me. Downloaded the last 17 songs in like 2 minutes. Felt pretty good.

Then I thought - if I'm this frustrated, someone else probably is too. So here it is.

## What this does

Downloads audio from YouTube, trims exactly where you need, outputs MP3. Works for anything - music, podcasts, sound effects, whatever.

## How to get this

### Option 1: Download ZIP (Easiest)
1. Go to the GitHub repo
2. Click the green "Code" button
3. Click "Download ZIP"
4. Extract it anywhere on your computer

### Option 2: Git Clone (If you have Git)
```bash
git clone https://github.com/YOUR_USERNAME/Sangeet-Music-Trimmer.git
cd Sangeet-Music-Trimmer
```

## How to use it

### Step 1: Create your song list
Copy the template file:
```bash
copy clip_jobs_template.csv clip_jobs.csv
```

Open `clip_jobs.csv` in Notepad or Excel and add your songs:

```csv
url,start_time,duration,output_name
https://youtu.be/FtU0NuE6Y0Q,0:05,1:15,dil_se_bandhi
https://youtu.be/5nk8OgM0k-k,0:29,0:55,maine_payal
```

### Step 2: Run the script
**Easy way:** Double-click `Run.bat`

**PowerShell way:** Right-click in the folder → "Open PowerShell here" → type:
```powershell
.\YT-MusicTrimmer.ps1
```

First run takes 2-3 minutes (downloads ffmpeg and yt-dlp). After that it's instant.

### Step 3: Get your music
Your trimmed MP3s are in the `Music` folder. Copy them to your phone/USB and you're done.

## CSV format

Just copy the timestamp from YouTube. Seriously, that's all.

- **url** = YouTube link
- **start_time** = Where to start (copy from YouTube: 0:05, 1:30, whatever)
- **duration** = How long the clip (0:45, 1:15, etc)
- **output_name** = What to call the file

## My actual list

This is what I made for the Sangeet:

```csv
url,start_time,duration,output_name
https://youtu.be/FtU0NuE6Y0Q,0:05,1:15,dil_se_bandhi
https://youtu.be/5nk8OgM0k-k,0:29,0:55,maine_payal
https://youtu.be/xi5Jl0DwJnI,0:40,0:55,falak_tak
https://youtu.be/UecdkexIZCA,0:00,1:07,kajra
https://youtu.be/u3-Al32bQSU,0:41,1:22,piya_tose
https://youtu.be/H9BY5PkFxXw,2:47,0:43,sajna
https://youtu.be/564Cao5EKsE,0:40,0:45,le_gayi
https://youtu.be/boeim-VkxN4,0:12,1:29,aaj_sajya
```

8 songs processed in like 90 seconds. My mom was happy, I got to sleep, everyone won.

## Finding timestamps

Open YouTube, pause where you want to start, note the time. 

Most songs are built like this:
- Start: boring intro stuff
- 1:00 area: chorus starts (usually what people want)
- 2:00+: rest of the song

For family functions they usually want the good parts - the chorus or the hook. That's usually somewhere in the middle of the song.

## When it finishes

Script asks if you want to clean up. Say yes and it deletes all the temporary stuff - downloads, tools, everything.

You're left with just a `Music` folder full of MP3s. Copy to USB, done.

## Tips

**Test before the event:** Play each clip once. Make sure the timing is right before you're at the function.

**Make backups:** Copy the Music folder to your phone too. Just in case.

**Labels matter:** Name your files something you'll remember. "aaj_sajya_chorus" is better than "song_5.mp3"

**Internet will be slow:** Run this overnight if you have a bunch of songs. No point waiting around.

## Troubleshooting

**"Can't run scripts"**
```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

**Video doesn't work:** It's probably blocked or deleted. Find another version.

**Timestamps wrong:** Just copy what YouTube shows. Script handles it.

**It's really slow:** That's your internet, not the script.

## Quality

YouTube gives you ~128kbps audio. This outputs 320kbps MP3 for compatibility, but you can't improve quality that wasn't there.

For a family function with regular speakers? This is fine. Everyone's having fun anyway, nobody's measuring bitrate.

If you really want perfect quality, buy the songs from Spotify or iTunes.

## What you need

- Windows 10/11
- PowerShell (you already have it)
- 100MB space
- Internet

## Speed

8 songs took me 90 seconds. 
20 songs probably 3-4 minutes.
50 songs maybe 10-12 minutes.

Depends on your internet mostly.

## Legal stuff

Personal use only. This is for your family function. Don't upload these clips to YouTube or sell them. Songs are copyrighted.

Use for your Sangeet, enjoy the function, don't redistribute. That's it.

## Why I made this

Because I'd rather spend 2 hours writing code than 3 hours in Audacity at midnight.

If you're in the same situation, hopefully this saves you a few hours of your life.

## License

MIT. Use it, break it, fix it, whatever.

---

Good luck with your Sangeet. Don't forget to backup your Music folder to your phone.
