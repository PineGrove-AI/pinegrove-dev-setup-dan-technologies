# Linux setup

## Before you start

- Install NetBird from [app.netbird.io/install](https://app.netbird.io/install). On most distributions this works: `curl -fsSL https://pkgs.netbird.io/install.sh | sh`
- Install opencode from [opencode.ai](https://opencode.ai).
- You need `sudo` rights. NetBird runs as a system service.
- Have your NetBird setup key and PineGrove API key ready.

## Setup with the script

1. Open a terminal and run this as your normal user, **not** with `sudo`:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/linux/setup.sh | bash
   ```

2. Enter your computer password when asked. The script uses `sudo` only for the NetBird commands.
3. Paste your **NetBird setup key** and press Enter, then your **PineGrove API key** and press Enter. In most terminals you paste with Ctrl+Shift+V. Nothing shows while you paste; the script then confirms how many characters it received.
4. If opencode is running, the script offers to close it. Answer **Y**, so opencode picks up the new settings.
5. Start opencode, send "hello", and pick a model with `/models`. The default is **Qwen3.8 Flash Next**.

If you already have an opencode config, the script backs it up first as `opencode.json.bak-<date>`.

## Manual setup

Use these steps if the script doesn't work.

### 1. Connect NetBird

Paste these lines with your own setup key on the second line, and press Enter:

```bash
URL="https://dantech.pinegrove.dk"
KEY="<YOUR SETUP KEY>"
sudo netbird down
sudo netbird profile add pinegrove-dantech
sudo netbird profile select pinegrove-dantech
sudo netbird up --management-url $URL --setup-key $KEY
```

Check with `sudo netbird status` that it shows connected and `Profile: pinegrove-dantech`. PineGrove uses its own NetBird profile, so any other NetBird setup you have stays as it was. NetBird runs one profile at a time; to switch back, run `sudo netbird profile select <your other profile> && sudo netbird up`.

### 2. Add the opencode config

```bash
mkdir -p ~/.config/opencode
curl -fsSL https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/config/opencode.json -o ~/.config/opencode/opencode.json
```

This replaces any existing `opencode.json` in that folder.

### 3. Save your API key

```bash
KEY="<YOUR API KEY>"
printf '%s' "$KEY" > ~/.config/opencode/pinegrove-key.txt
chmod 600 ~/.config/opencode/pinegrove-key.txt
```

### 4. Restart opencode

Quit opencode completely, then start it again.

## If something goes wrong

- **"Don't run this script with sudo":** run it again as your normal user, without `sudo`.
- **"NetBird is not installed":** install NetBird, then run the setup again.
- **"NetBird profiles are not available":** your NetBird is too old or not running. Update it from [app.netbird.io/install](https://app.netbird.io/install) and run the setup again.
- **"NetBird did not connect within 60 seconds":** the NetBird server rejected the setup key. It may be mistyped, expired, or already used. Ask for a new setup key and run the setup again.
- **"Authentication Error, No api key passed in" in opencode:** run the setup again, paste the keys, and restart opencode.
- **The model doesn't show up in opencode:** a background opencode process may still be running. Run `pkill -x opencode`, then start opencode again.
- **The connection test fails:** run `sudo netbird status` and check that it shows connected.
