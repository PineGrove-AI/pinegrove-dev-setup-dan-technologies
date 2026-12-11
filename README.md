# PineGrove setup for Dan Technologies

Connects your computer to PineGrove's models: [NetBird](https://netbird.io) gives you access to PineGrove's private network, and [opencode](https://opencode.ai) is the coding tool that talks to the models.

## Before you start

1. Install **NetBird**: [app.netbird.io/install](https://app.netbird.io/install)
2. Install **opencode**: [opencode.ai](https://opencode.ai)
3. Have your two keys ready. You'll get them from PineGrove:
   - a **NetBird setup key**
   - a **PineGrove API key**

## Run the setup

The setup asks for your two keys, connects NetBird, configures opencode and tests the connection.

**Windows** (PowerShell):

```powershell
irm https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/windows/setup.ps1 | iex
```

Click **Yes** when Windows asks for administrator rights. The setup continues in a new window.

**Mac** (Terminal):

```bash
curl -fsSL https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/mac/setup.sh | bash
```

**Linux** (as your normal user, not with `sudo`):

```bash
curl -fsSL https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/linux/setup.sh | bash
```

When it's done, start opencode, send "hello", and pick a model with `/models`.

## Step-by-step guides

Each guide covers the setup in detail, manual steps if the script doesn't work, and fixes for common problems:

- [Windows](docs/windows.md)
- [Mac](docs/mac.md)
- [Linux](docs/linux.md)

## What's in this repo

| Path | What it is |
| --- | --- |
| `windows/setup.ps1` | Setup script for Windows |
| `mac/setup.sh` | Setup script for macOS |
| `linux/setup.sh` | Setup script for Linux |
| `config/opencode.json` | The opencode config the scripts install, for manual setup |
| `docs/` | Step-by-step guides per platform |

Your keys are never stored in this repo. The scripts save the API key to `~/.config/opencode/pinegrove-key.txt` on your own computer.
