<#
.SYNOPSIS
    YouTube Music Trimmer - Sangeet
.DESCRIPTION
    Auto-installs dependencies and extracts/trims audio from YouTube
    Accepts timestamps in YouTube format (1:30) or seconds (90)
#>

param (
    [string]$InstructionFile = "clip_jobs.csv",
    [switch]$SkipDownload,
    [switch]$KeepSourceFiles,
    [switch]$Verbose,
    [switch]$ReinstallDeps
)

$ErrorActionPreference = "Stop"
$WarningPreference = "Continue"

# ============================================================================
# BANNER
# ============================================================================

function Show-Banner {
    Write-Host "`n============================================================" -ForegroundColor Cyan
    Write-Host "  YouTube Music Trimmer - Sangeet Edition" -ForegroundColor Cyan
    Write-Host "  Extract & trim audio clips from YouTube" -ForegroundColor Cyan
    Write-Host "============================================================`n" -ForegroundColor Cyan
}

# ============================================================================
# TIME CONVERSION FUNCTION
# ============================================================================

function Convert-TimeToSeconds {
    param([string]$Time)
    
    if ($Time -match '^\d+$') {
        return [int]$Time
    }
    
    if ($Time -match '^(\d+:)?(\d+):(\d+)$') {
        $parts = $Time.Split(':')
        
        if ($parts.Length -eq 2) {
            $minutes = [int]$parts[0]
            $seconds = [int]$parts[1]
            return ($minutes * 60) + $seconds
        }
        elseif ($parts.Length -eq 3) {
            $hours = [int]$parts[0]
            $minutes = [int]$parts[1]
            $seconds = [int]$parts[2]
            return ($hours * 3600) + ($minutes * 60) + $seconds
        }
    }
    
    throw "Invalid time format: $Time (use seconds like '90' or YouTube format like '1:30')"
}

# ============================================================================
# DEPENDENCY INSTALLER
# ============================================================================

function Install-Dependencies {
    param([string]$DepsDir)
    
    Write-Host "[SETUP] Checking dependencies..." -ForegroundColor Cyan
    
    $ytdlpPath = Join-Path $DepsDir "yt-dlp.exe"
    $ffmpegPath = Join-Path $DepsDir "ffmpeg.exe"
    $ffprobePath = Join-Path $DepsDir "ffprobe.exe"
    
    $needsInstall = $ReinstallDeps -or (-not (Test-Path $ytdlpPath)) -or (-not (Test-Path $ffmpegPath))
    
    if (-not $needsInstall) {
        Write-Host "[OK] Dependencies already installed" -ForegroundColor Green
        return @{
            ytdlp = $ytdlpPath
            ffmpeg = $ffmpegPath
        }
    }
    
    Write-Host "`n[INSTALL] Downloading dependencies (first-time setup)..." -ForegroundColor Yellow
    
    if (-not (Test-Path $DepsDir)) {
        New-Item -ItemType Directory -Path $DepsDir | Out-Null
    }
    
    function Get-File {
        param([string]$Url, [string]$Output, [string]$Name)
        Write-Host "  Downloading $Name..." -ForegroundColor Yellow
        try {
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri $Url -OutFile $Output -UseBasicParsing
            Write-Host "  [OK] $Name downloaded" -ForegroundColor Green
        } catch {
            throw "Failed to download $Name : $_"
        }
    }
    
    if ($ReinstallDeps -or (-not (Test-Path $ytdlpPath))) {
        $ytdlpUrl = "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe"
        Get-File -Url $ytdlpUrl -Output $ytdlpPath -Name "yt-dlp"
    }
    
    if ($ReinstallDeps -or (-not (Test-Path $ffmpegPath))) {
        $ffmpegUrl = "https://github.com/GyanD/codexffmpeg/releases/download/7.1/ffmpeg-7.1-essentials_build.zip"
        $ffmpegZip = Join-Path $DepsDir "ffmpeg.zip"
        
        Get-File -Url $ffmpegUrl -Output $ffmpegZip -Name "ffmpeg"
        
        Write-Host "  Extracting ffmpeg..." -ForegroundColor Yellow
        Expand-Archive -Path $ffmpegZip -DestinationPath $DepsDir -Force
        
        $extractedDir = Get-ChildItem -Path $DepsDir -Filter "ffmpeg-*" -Directory | Select-Object -First 1
        $binDir = Join-Path $extractedDir.FullName "bin"
        
        Copy-Item (Join-Path $binDir "ffmpeg.exe") -Destination $ffmpegPath -Force
        Copy-Item (Join-Path $binDir "ffprobe.exe") -Destination $ffprobePath -Force
        
        Remove-Item $ffmpegZip -Force -ErrorAction SilentlyContinue
        Remove-Item $extractedDir.FullName -Recurse -Force -ErrorAction SilentlyContinue
        
        Write-Host "  [OK] ffmpeg extracted" -ForegroundColor Green
    }
    
    Write-Host "`n[VERIFY] Testing dependencies..." -ForegroundColor Cyan
    try {
        $ytdlpVer = & $ytdlpPath --version
        Write-Host "  [OK] yt-dlp v$ytdlpVer" -ForegroundColor Green
    } catch {
        throw "yt-dlp verification failed"
    }
    
    try {
        $ffmpegVer = & $ffmpegPath -version 2>&1 | Select-String "ffmpeg version" | Select-Object -First 1
        $verNum = $ffmpegVer.Line.Split(' ')[2]
        Write-Host "  [OK] ffmpeg v$verNum" -ForegroundColor Green
    } catch {
        throw "ffmpeg verification failed"
    }
    
    Write-Host "[SUCCESS] Dependencies installed successfully!`n" -ForegroundColor Green
    
    return @{
        ytdlp = $ytdlpPath
        ffmpeg = $ffmpegPath
    }
}

# ============================================================================
# AUDIO PROCESSING FUNCTIONS
# ============================================================================

function Get-VideoID {
    param ([string]$Url)
    $patterns = @('v=([^&]+)', 'youtu\.be/([^?&]+)', 'youtube\.com/.*v=([^&]+)')
    foreach ($pattern in $patterns) {
        if ($Url -match $pattern) { return $Matches[1] }
    }
    return $null
}

function Invoke-YtDlpDownload {
    param (
        [string]$YtDlpPath,
        [string]$Url,
        [string]$OutputPath
    )
    $ytdlpArgs = @(
        "-f", "bestaudio",
        "--extractor-args", "youtube:player_client=default;youtube:skip_unavailable_formats=true",
        "--no-warnings",
        "-o", $OutputPath,
        $Url
    )
    if ($Verbose) {
        Write-Host "[DEBUG] yt-dlp: $YtDlpPath $($ytdlpArgs -join ' ')" -ForegroundColor Gray
    }
    & $YtDlpPath @ytdlpArgs 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "yt-dlp failed (exit code $LASTEXITCODE)"
    }
    if (-not (Test-Path $OutputPath)) {
        throw "Download completed but file not found"
    }
}

function Invoke-FFmpegTrim {
    param (
        [string]$FFmpegPath,
        [string]$InputFile,
        [int]$StartTime,
        [int]$Duration,
        [string]$OutputFile,
        [int]$Bitrate = 320
    )
    $command = "`"`"$FFmpegPath`" -ss $StartTime -t $Duration -i `"$InputFile`" -vn -acodec libmp3lame -ab ${Bitrate}k -ar 44100 -y `"$OutputFile`"`""
    if ($Verbose) {
        Write-Host "[DEBUG] FFmpeg: $command" -ForegroundColor Gray
    }
    $proc = Start-Process -FilePath "cmd.exe" -ArgumentList "/c $command" -Wait -NoNewWindow -PassThru
    if ($proc.ExitCode -ne 0) {
        throw "FFmpeg failed (exit code $($proc.ExitCode))"
    }
}

function Format-TimeDisplay {
    param([int]$Seconds)
    
    $hours = [math]::Floor($Seconds / 3600)
    $minutes = [math]::Floor(($Seconds % 3600) / 60)
    $secs = $Seconds % 60
    
    if ($hours -gt 0) {
        return "{0}:{1:D2}:{2:D2}" -f $hours, $minutes, $secs
    } else {
        return "{0}:{1:D2}" -f $minutes, $secs
    }
}

# ============================================================================
# MAIN EXECUTION
# ============================================================================

Show-Banner

$scriptDir = $PSScriptRoot
Set-Location $scriptDir

$outputFolderName = "Music"
$subdirs = @("sources", $outputFolderName, "logs")
foreach ($dir in $subdirs) {
    $dirPath = Join-Path $scriptDir $dir
    if (-not (Test-Path $dirPath)) {
        New-Item -ItemType Directory -Path $dirPath | Out-Null
    }
}

$depsDir = Join-Path $scriptDir "dependencies"

try {
    $deps = Install-Dependencies -DepsDir $depsDir
    $ytDlpPath = $deps.ytdlp
    $ffmpegPath = $deps.ffmpeg
} catch {
    Write-Host "[FATAL] Dependency installation failed: $_" -ForegroundColor Red
    Write-Host "Please check your internet connection and try again." -ForegroundColor Yellow
    exit 1
}

Write-Host "[INFO] Working directory: $scriptDir" -ForegroundColor Cyan
Write-Host "[INFO] Output format: 320kbps MP3 (from YouTube ~128kbps source)" -ForegroundColor Yellow
Write-Host "[INFO] Time format: Accepts YouTube format (1:30) or seconds (90)`n" -ForegroundColor Cyan

Write-Host "[STEP 1] Loading job configuration..." -ForegroundColor Cyan

if (-not (Test-Path $InstructionFile)) {
    Write-Host "[ERROR] Job file not found: $InstructionFile" -ForegroundColor Red
    Write-Host "`nPlease create a CSV file with this format:" -ForegroundColor Yellow
    Write-Host "url,start_time,duration,output_name" -ForegroundColor White
    Write-Host "https://youtu.be/VIDEO_ID,1:30,1:15,song_name" -ForegroundColor Gray
    Write-Host "`nOr copy the template:" -ForegroundColor Yellow
    Write-Host "copy clip_jobs_template.csv clip_jobs.csv`n" -ForegroundColor White
    exit 1
}

try {
    $jobs = Import-Csv -Path $InstructionFile
    Write-Host "[OK] Loaded $($jobs.Count) job(s)`n" -ForegroundColor Green
    
    Write-Host "Jobs to process:" -ForegroundColor Cyan
    foreach ($job in $jobs) {
        $startSec = Convert-TimeToSeconds -Time $job.start_time
        $durationSec = Convert-TimeToSeconds -Time $job.duration
        $endSec = $startSec + $durationSec
        
        $startDisplay = Format-TimeDisplay -Seconds $startSec
        $endDisplay = Format-TimeDisplay -Seconds $endSec
        
        Write-Host "  - $($job.output_name)" -ForegroundColor White
        Write-Host "    $startDisplay -> $endDisplay ($durationSec seconds)" -ForegroundColor Gray
    }
    Write-Host ""
} catch {
    Write-Host "[ERROR] Failed to parse CSV: $_" -ForegroundColor Red
    exit 1
}

Write-Host "[STEP 2] Processing audio clips..." -ForegroundColor Cyan
$successCount = 0
$failureCount = 0
$startTime = Get-Date

foreach ($job in $jobs) {
    $jobIndex = $jobs.IndexOf($job) + 1
    $url = $job.url
    $outputName = $job.output_name
    
    try {
        $startSec = Convert-TimeToSeconds -Time $job.start_time
        $durationSec = Convert-TimeToSeconds -Time $job.duration
        $endSec = $startSec + $durationSec
        
        Write-Host "`n[$jobIndex/$($jobs.Count)] $outputName" -ForegroundColor Magenta
        Write-Host "  URL: $url" -ForegroundColor Gray
        Write-Host "  Clip: $(Format-TimeDisplay $startSec) -> $(Format-TimeDisplay $endSec) (${durationSec}s)" -ForegroundColor Gray

        $vidId = Get-VideoID -Url $url
        if ($null -eq $vidId) { throw "Invalid YouTube URL" }
        
        $sourceFile = Join-Path (Join-Path $scriptDir "sources") "$vidId.webm"
        $outputFile = Join-Path (Join-Path $scriptDir $outputFolderName) "$outputName.mp3"

        if ((Test-Path $sourceFile) -and $SkipDownload) {
            Write-Host "  [CACHED] Using existing source" -ForegroundColor Green
        } else {
            Write-Host "  [1/2] Downloading..." -ForegroundColor Yellow
            Invoke-YtDlpDownload -YtDlpPath $ytDlpPath -Url $url -OutputPath $sourceFile
            Write-Host "  [OK] Downloaded" -ForegroundColor Green
        }

        Write-Host "  [2/2] Encoding to MP3..." -ForegroundColor Yellow
        Invoke-FFmpegTrim -FFmpegPath $ffmpegPath -InputFile $sourceFile -StartTime $startSec -Duration $durationSec -OutputFile $outputFile -Bitrate 320
        
        $outputSize = (Get-Item $outputFile).Length / 1MB
        Write-Host "  [OK] Created: $([math]::Round($outputSize, 2)) MB" -ForegroundColor Green

        if (-not $KeepSourceFiles) {
            Remove-Item $sourceFile -Force -ErrorAction SilentlyContinue
        }
        $successCount++
    } catch {
        Write-Host "  [FAILED] $_" -ForegroundColor Red
        $failureCount++
    }
}

# ============================================================================
# SUMMARY & CLEANUP
# ============================================================================

Write-Host "`n============================================================" -ForegroundColor Cyan
Write-Host "  Processing Complete" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
$elapsedTime = (Get-Date) - $startTime
Write-Host "[+] Success:  $successCount" -ForegroundColor Green
Write-Host "[-] Failed:   $failureCount" -ForegroundColor $(if ($failureCount -eq 0) { "Green" } else { "Red" })
Write-Host "    Total:    $($jobs.Count)" -ForegroundColor Cyan
Write-Host "    Duration: $([math]::Round($elapsedTime.TotalMinutes, 2)) min" -ForegroundColor Cyan

$musicFolder = Join-Path $scriptDir $outputFolderName
Write-Host "`nYour music is ready in: $musicFolder" -ForegroundColor Green

if ($successCount -eq $jobs.Count) {
    Write-Host "`n[SUCCESS] All clips processed successfully!" -ForegroundColor Green
    
    Write-Host "`n============================================================" -ForegroundColor Cyan
    Write-Host "  Cleanup Options" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "`nDo you want to cleanup temporary files?" -ForegroundColor Yellow
    Write-Host "This will delete:" -ForegroundColor Yellow
    Write-Host "  - dependencies folder (~50MB)" -ForegroundColor Gray
    Write-Host "  - sources folder (downloaded WebM files)" -ForegroundColor Gray
    Write-Host "  - logs folder" -ForegroundColor Gray
    Write-Host "`nOnly the '$outputFolderName' folder with your MP3s will remain." -ForegroundColor White
    Write-Host "`nType 'Y' to cleanup, or 'N' to keep everything: " -ForegroundColor Yellow -NoNewline
    
    $response = Read-Host
    
    if ($response -eq 'Y' -or $response -eq 'y') {
        Write-Host "`n[CLEANUP] Removing temporary files..." -ForegroundColor Cyan
        
        if (Test-Path $depsDir) {
            Remove-Item $depsDir -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "  [OK] Removed dependencies folder" -ForegroundColor Green
        }
        
        $sourcesDir = Join-Path $scriptDir "sources"
        if (Test-Path $sourcesDir) {
            Remove-Item $sourcesDir -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "  [OK] Removed sources folder" -ForegroundColor Green
        }
        
        $logsDir = Join-Path $scriptDir "logs"
        if (Test-Path $logsDir) {
            Remove-Item $logsDir -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "  [OK] Removed logs folder" -ForegroundColor Green
        }
        
        Write-Host "`n[SUCCESS] Cleanup complete!" -ForegroundColor Green
        Write-Host "`nYour folder now contains only:" -ForegroundColor Cyan
        Write-Host "  - $outputFolderName folder (your MP3 files)" -ForegroundColor White
        Write-Host "  - Script files (for future use)" -ForegroundColor White
        Write-Host "`nYou can copy the '$outputFolderName' folder to your phone/USB now!" -ForegroundColor Yellow
    } else {
        Write-Host "`n[SKIP] Keeping all files" -ForegroundColor Yellow
        Write-Host "You can manually delete temporary folders later if needed." -ForegroundColor Gray
    }
    
    Write-Host "`n" -ForegroundColor White
    exit 0
} else {
    Write-Host "`n[WARNING] Some jobs failed. Check output above." -ForegroundColor Yellow
    Write-Host "Skipping cleanup due to errors.`n" -ForegroundColor Gray
    exit 1
}
