# Windows setup

## Before you start

- Install NetBird from [app.netbird.io/install](https://app.netbird.io/install).
- Install opencode from [opencode.ai](https://opencode.ai).
- Have your NetBird setup key and PineGrove API key ready.

## Setup with the script

1. Press the Windows key, type **PowerShell** and press Enter. You don't need to run it as administrator.
2. Paste this line and press Enter:

   ```powershell
   irm https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/windows/setup.ps1 | iex
   ```

3. Windows asks whether to allow the app to make changes. Click **Yes**. The setup continues in a new window.
4. Paste your **NetBird setup key** and press Enter, then your **PineGrove API key** and press Enter. Paste with Ctrl+V or right-click. Each character shows as `*`, and the script confirms how many characters it received. If paste does nothing, copy the key and just press Enter: the script reads it from the clipboard.
5. If opencode is running, the script offers to close it. Answer **Y**, so opencode picks up the new settings.
6. Start opencode, send "hello", and pick a model with `/models`. The default is **Qwen3.8 Flash Next**.

If you already have an opencode config, the script backs it up first as `opencode.json.bak-<date>`.

## Manual setup

Use these steps if the script doesn't work.

### 1. Connect NetBird

Open PowerShell **as administrator** (right-click PowerShell, then **Run as administrator**). Paste these lines with your own setup key on the second line, and press Enter:

```powershell
$url = "https://dantech.pinegrove.dk"
$key = "<YOUR SETUP KEY>"
netbird down
netbird profile add pinegrove-dantech
netbird profile select pinegrove-dantech
netbird up --management-url $url --setup-key $key
```

Check with `netbird status` that it shows connected and `Profile: pinegrove-dantech`. PineGrove uses its own NetBird profile, so any other NetBird setup you have stays as it was. NetBird runs one profile at a time; to switch back, run `netbird profile select <your other profile>; netbird up`.

### 2. Add the opencode config

In a normal PowerShell window:

```powershell
$dir = "$HOME\.config\opencode"
mkdir $dir -Force
explorer $dir
```

Download [`config/opencode.json`](../config/opencode.json) and save it in the folder that opened. If a file with that name is already there, replace it.

### 3. Save your API key

In the same PowerShell window, with your own key on the first line:

```powershell
$key = "<YOUR API KEY>"
Set-Content "$dir\pinegrove-key.txt" $key -NoNewline
```

### 4. Restart opencode

Quit opencode completely, also from the system tray by the clock, then start it again.

## If something goes wrong

- **Windows blocks the script:** run the one-line command again from a new PowerShell window, or use the manual setup.
- **"NetBird is not installed":** install NetBird, then run the setup again.
- **"NetBird profiles are not available":** your NetBird is too old or not running. Update it from [app.netbird.io/install](https://app.netbird.io/install) and run the setup again.
- **"NetBird did not connect within 60 seconds":** the NetBird server rejected the setup key. It may be mistyped, expired, or already used. Ask for a new setup key and run the setup again.
- **"Authentication Error, No api key passed in" in opencode:** run the setup again, paste the keys, and restart opencode.
- **The model doesn't show up in opencode:** quit opencode completely. If that doesn't help, end every opencode process in Task Manager and start it again.
- **The connection test fails:** run `netbird status` and check that it shows connected.
