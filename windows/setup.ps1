# PineGrove setup for Windows: NetBird + opencode
#
# One-line install (PowerShell, no admin needed to start):
#   irm https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/windows/setup.ps1 | iex
# Or from a downloaded copy:
#   powershell -ExecutionPolicy Bypass -File .\setup.ps1
#
# The script asks Windows for administrator rights (needed for NetBird). Click "Yes".
# Assumes NetBird (https://app.netbird.io/install) and opencode (https://opencode.ai) are installed.
#
# Everything runs inside functions and uses `return`, never `exit`, so running it
# through `irm | iex` can't close the user's PowerShell window.

$PGScriptUrl = "https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/windows/setup.ps1"

# Home folder of the real user, passed along when the script relaunches as administrator
$PGUserHome = $null
if ($args.Count -ge 2 -and $args[0] -eq "-UserHome") { $PGUserHome = $args[1] }

function Invoke-PineGroveSetup {
    param([string]$ScriptPath, [string]$UserHome, [string]$ScriptUrl)

    $ErrorActionPreference = "Stop"
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $ManagementUrl = "https://dantech.pinegrove.dk"
    $NetbirdProfile = "pinegrove-dantech"
    $ModelsUrl     = "https://llm.dantech.pinegrove.dk:8443/v1/models"

    function Fail($msg) {
        Write-Host $msg -ForegroundColor Red
        Read-Host "Press Enter to close" | Out-Null
    }

    # Hidden input read key by key: Read-Host -AsSecureString in the classic console
    # gets Ctrl+V as a raw control key, so paste from the clipboard ourselves.
    # Right-click paste arrives as ordinary keys. Enter on an empty line also
    # takes the clipboard, for anyone who just copied the key.
    function Read-Secret($what) {
        Write-Host "Paste your $what (Ctrl+V or right-click), then press Enter: " -NoNewline
        $value = ""
        while ($true) {
            $k = [Console]::ReadKey($true)
            if ($k.Key -eq "Enter") { break }
            if ($k.Key -eq "Backspace") {
                if ($value.Length) { $value = $value.Substring(0, $value.Length - 1); Write-Host "`b `b" -NoNewline }
                continue
            }
            $added = ""
            if ($k.KeyChar -eq [char]22 -or ($k.Key -eq "V" -and ($k.Modifiers -band [ConsoleModifiers]::Control))) {
                $added = "$(Get-Clipboard -Raw)".Trim()
            } elseif (-not [char]::IsControl($k.KeyChar)) {
                $added = "$($k.KeyChar)"
            }
            $value += $added
            Write-Host ("*" * $added.Length) -NoNewline
        }
        Write-Host ""
        if ([string]::IsNullOrWhiteSpace($value)) { $value = "$(Get-Clipboard -Raw)" }
        $value = $value.Trim()
        # Keys have no spaces; anything else is a stale clipboard (e.g. the irm command)
        if ($value -match '\s') {
            Write-Host "The clipboard doesn't hold a key. Copy the $what and try again." -ForegroundColor Yellow
            return ""
        }
        if ($value) { Write-Host "Got $($value.Length) characters." }
        return $value
    }

    # 0. Relaunch as administrator if needed
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
               ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        # Run through `irm | iex` there is no file to relaunch, so save a copy first
        if ([string]::IsNullOrWhiteSpace($ScriptPath)) {
            $ScriptPath = Join-Path $env:TEMP "pinegrove-setup.ps1"
            try {
                Invoke-WebRequest -Uri $ScriptUrl -OutFile $ScriptPath -UseBasicParsing
            } catch {
                Write-Host "Could not download the setup script: $($_.Exception.Message)" -ForegroundColor Red
                return
            }
        }

        Write-Host "Asking for administrator rights (needed for NetBird). Click Yes."
        $psArgs = "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`" -UserHome `"$env:USERPROFILE`""
        $started = $false
        # Prefer Windows Terminal (Ctrl+V works there); fall back to the classic console
        if (Get-Command wt.exe -ErrorAction SilentlyContinue) {
            try {
                Start-Process wt.exe -Verb RunAs -ArgumentList "powershell.exe $psArgs"
                $started = $true
            } catch {
                if ($_.Exception.Message -match "cancel") {
                    Write-Host "Administrator rights were not granted. Run the setup again and click Yes." -ForegroundColor Red
                    return
                }
            }
        }
        if (-not $started) {
            try {
                Start-Process powershell.exe -Verb RunAs -ArgumentList $psArgs
            } catch {
                Write-Host "Administrator rights were not granted. Run the setup again and click Yes." -ForegroundColor Red
                return
            }
        }
        Write-Host "Setup continues in the new window."
        return
    }
    if ([string]::IsNullOrWhiteSpace($UserHome)) { $UserHome = $env:USERPROFILE }

    Write-Host "PineGrove setup: NetBird + opencode" -ForegroundColor Cyan
    Write-Host "Tip: paste with Ctrl+V or right-click. Each pasted character shows as *." -ForegroundColor Cyan
    Write-Host ""

    # 1. NetBird: find it, connect with the setup key
    $netbird = (Get-Command netbird -ErrorAction SilentlyContinue).Source
    if (-not $netbird) {
        $fallback = Join-Path $env:ProgramFiles "NetBird\netbird.exe"
        if (Test-Path $fallback) { $netbird = $fallback }
    }
    if (-not $netbird) {
        Fail "NetBird is not installed. Install it from https://app.netbird.io/install and run the setup again."
        return
    }

    # Native commands may write to stderr; don't let that stop the script
    $ErrorActionPreference = "Continue"
    # Use a dedicated NetBird profile, so an existing NetBird setup is left alone
    $profiles = (& $netbird profile list 2>&1 | Out-String)
    if ($LASTEXITCODE -ne 0) {
        Fail "NetBird profiles are not available: $profiles`nUpdate NetBird from https://app.netbird.io/install and make sure it is running, then run the setup again."
        return
    }
    $status = (& $netbird status 2>&1 | Out-String)
    $active = if ($status -match "(?m)^Profile:\s*(\S+)") { $Matches[1] } else { "" }
    $connected = $status -match "Management:\s+Connected"
    if ($connected -and $active -eq $NetbirdProfile) {
        Write-Host "NetBird is already connected to PineGrove. Skipping NetBird setup." -ForegroundColor Green
    } else {
        if ($connected) {
            $shown = if ($active) { $active } else { "<name>" }
            Write-Host "NetBird is connected with another profile ($shown)." -ForegroundColor Yellow
            Write-Host "PineGrove gets its own profile ($NetbirdProfile). NetBird runs one profile at a time, so the other connection will be disconnected." -ForegroundColor Yellow
            Write-Host "To switch back later: netbird profile select $shown; netbird up" -ForegroundColor Yellow
            if ((Read-Host "Continue? [Y/n]") -match "^[nN]") {
                Fail "Stopped. Nothing was changed."
                return
            }
        }
        $setupKey = Read-Secret "NetBird setup key"
        if ([string]::IsNullOrWhiteSpace($setupKey)) {
            Fail "No setup key received. Run the setup again and copy the key before pressing Enter."
            return
        }
        & $netbird down 2>&1 | Out-Null
        $known = $profiles -split "`r?`n" | Select-Object -Skip 1 | ForEach-Object { ($_.Trim() -split "\s+")[0] }
        if ($known -notcontains $NetbirdProfile) {
            & $netbird profile add $NetbirdProfile 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) {
                Fail "Could not create the NetBird profile $NetbirdProfile."
                return
            }
        }
        & $netbird profile select $NetbirdProfile 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Fail "Could not switch NetBird to the profile $NetbirdProfile."
            return
        }
        Write-Host "Connecting NetBird..."
        # `netbird up` retries a rejected setup key forever, so give it 60 seconds
        $proc = Start-Process $netbird -ArgumentList "up", "--management-url", $ManagementUrl, "--setup-key", $setupKey -NoNewWindow -PassThru
        $null = $proc.Handle  # without this, ExitCode stays empty
        if (-not $proc.WaitForExit(60000)) {
            Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
            & $netbird down 2>&1 | Out-Null
            Fail "NetBird did not connect within 60 seconds. The setup key is probably invalid, expired or already used. Ask for a new setup key and run the setup again."
            return
        }
        if ($proc.ExitCode -ne 0) {
            Fail "NetBird could not connect. Check the setup key and try again."
            return
        }
        Start-Sleep -Seconds 3
        & $netbird status
    }
    $ErrorActionPreference = "Stop"

    # 2. opencode config (backs up an existing one)
    $configDir = Join-Path $UserHome ".config\opencode"
    New-Item -ItemType Directory -Force $configDir | Out-Null
    $configPath = Join-Path $configDir "opencode.json"
    if (Test-Path $configPath) {
        $backup = "$configPath.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Copy-Item $configPath $backup
        Write-Host "Existing config backed up to $backup"
    }

    $config = @'
{
  "$schema": "https://opencode.ai/config.json",
  "providers": {
    "pinegrove": {
      "name": "PineGrove",
      "package": "@opencode/ai/providers/openai-compatible",
      "settings": {
        "baseURL": "https://llm.dantech.pinegrove.dk:8443/v1",
        "apiKey": "{file:~/.config/opencode/pinegrove-key.txt}"
      },
      "models": {
        "qwen3.8-flash-next": {
          "name": "Qwen3.8 Flash Next",
          "limit": { "context": 262144, "output": 32768 }
        },
        "qwen3.8-flash-next-nothink": {
          "name": "Qwen3.8 Flash Next (fast, no reasoning)",
          "limit": { "context": 262144, "output": 32768 }
        }
      }
    }
  },
  "model": "pinegrove/qwen3.8-flash-next"
}
'@

    # UTF-8 without BOM (a BOM can break JSON parsing)
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($configPath, $config, $utf8)
    Write-Host "opencode config written to $configPath"

    # 3. PineGrove API key, stored in a file next to the config
    $key = Read-Secret "PineGrove API key"
    if ([string]::IsNullOrWhiteSpace($key)) {
        Fail "No API key received. Run the setup again and copy the key before pressing Enter."
        return
    }
    if ($key -eq $setupKey) {
        Fail "That is the NetBird setup key still on the clipboard. Run the setup again and copy the PineGrove API key."
        return
    }
    $keyPath = Join-Path $configDir "pinegrove-key.txt"
    [System.IO.File]::WriteAllText($keyPath, $key, $utf8)
    Write-Host "API key saved to $keyPath"

    # 4. Check that the models can be reached through NetBird
    try {
        $r = Invoke-RestMethod -Uri $ModelsUrl -Headers @{ Authorization = "Bearer $key" } -TimeoutSec 15
        Write-Host "Connected to PineGrove. Models: $($r.data.id -join ', ')" -ForegroundColor Green
    } catch {
        Write-Host "Could not reach the PineGrove models: $($_.Exception.Message)" -ForegroundColor Yellow
        Write-Host "Check that NetBird shows as connected (netbird status) and that the API key is correct." -ForegroundColor Yellow
    }

    # 5. Close any running opencode so the new config is picked up on next start
    #    Matches exact process names only, so nothing else gets closed.
    $running = Get-Process -Name "opencode", "opencode-cli", "OpenCode", "opencode-desktop" -ErrorAction SilentlyContinue
    if ($running) {
        Write-Host ""
        $answer = Read-Host "opencode is running and must restart to use the new settings. Close it now? [Y/n]"
        if ($answer -notmatch '^[nN]') {
            $running | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 1
            Write-Host "opencode closed." -ForegroundColor Green
        } else {
            Write-Host "Remember to quit opencode completely (also from the system tray) before using it." -ForegroundColor Yellow
        }
    }

    Write-Host ""
    Write-Host "Done. Start opencode and pick a PineGrove model with /models." -ForegroundColor Green
    Read-Host "Press Enter to close" | Out-Null
}

Invoke-PineGroveSetup -ScriptPath $PSCommandPath -UserHome $PGUserHome -ScriptUrl $PGScriptUrl
