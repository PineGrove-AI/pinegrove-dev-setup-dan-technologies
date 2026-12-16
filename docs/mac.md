# Mac setup

## Before you start

- Install NetBird from [app.netbird.io/install](https://app.netbird.io/install).
- Install opencode from [opencode.ai](https://opencode.ai).
- Have your NetBird setup key and PineGrove API key ready.

## Setup with the script

1. Press **Cmd+Space**, type **Terminal** and press Enter.
2. Paste this line and press Enter:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/mac/setup.sh | bash
   ```

3. Paste your **NetBird setup key** and press Enter, then your **PineGrove API key** and press Enter. Paste with Cmd+V. Nothing shows while you paste; the script then confirms how many characters it received.
4. If opencode is running, the script offers to close it. Answer **Y**, so opencode picks up the new settings.
5. Start opencode, send "hello", and pick a model with `/models`. The default is **Qwen3.8 Flash Next**.

If you already have an opencode config, the script backs it up first as `opencode.json.bak-<date>`.

## Manual setup

Use these steps if the script doesn't work.

### 1. Connect NetBird

Paste these lines in Terminal with your own setup key on the second line, and press Enter:

```bash
URL="https://dantech.pinegrove.dk"
KEY="<YOUR SETUP KEY>"
netbird down
netbird profile add pinegrove-dantech
netbird profile select pinegrove-dantech
netbird up --management-url $URL --setup-key $KEY
```

Check with `netbird status` that it shows connected and `Profile: pinegrove-dantech`. PineGrove uses its own NetBird profile, so any other NetBird setup you have stays as it was. NetBird runs one profile at a time; to switch back, run `netbird profile select <your other profile> && netbird up`.

### 2. Add the opencode config

```bash
mkdir -p ~/.config/opencode
open ~/.config/opencode
```

Download [`config/opencode.json`](../config/opencode.json) and save it in the Finder window that opened. If a file with that name is already there, replace it.

### 3. Save your API key

```bash
KEY="<YOUR API KEY>"
printf '%s' "$KEY" > ~/.config/opencode/pinegrove-key.txt
chmod 600 ~/.config/opencode/pinegrove-key.txt
```

### 4. Restart opencode

Quit opencode completely with Cmd+Q, then start it again.

## If something goes wrong

- **"NetBird is not installed":** install NetBird, then run the setup again.
- **"NetBird profiles are not available":** your NetBird is too old or not running. Update it from [app.netbird.io/install](https://app.netbird.io/install) and run the setup again.
- **"NetBird did not connect within 60 seconds":** the NetBird server rejected the setup key. It may be mistyped, expired, or already used. Ask for a new setup key and run the setup again.
- **"Authentication Error, No api key passed in" in opencode:** run the setup again, paste the keys, and restart opencode.
- **The model doesn't show up in opencode:** a background opencode process may still be running. Run `pkill -x opencode`, then start opencode again.
- **The connection test fails:** run `netbird status` and check that it shows connected.
