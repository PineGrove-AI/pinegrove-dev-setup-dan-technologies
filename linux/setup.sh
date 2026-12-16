#!/bin/bash
# PineGrove setup for Linux: NetBird + opencode
#
# Run as your normal user, NOT with sudo. NetBird commands use sudo, so you'll be asked for your password.
#
# One-line install:
#   curl -fsSL https://raw.githubusercontent.com/PineGrove-AI/pinegrove-dev-setup-dan-technologies/main/linux/setup.sh | bash
# Or from a downloaded copy:
#   bash setup.sh
#
# Assumes NetBird (https://app.netbird.io/install) and opencode (https://opencode.ai) are installed.

MANAGEMENT_URL="https://dantech.pinegrove.dk"
NETBIRD_PROFILE="pinegrove-dantech"
MODELS_URL="https://llm.dantech.pinegrove.dk:8443/v1/models"
CONFIG_DIR="$HOME/.config/opencode"

red()    { printf '\033[31m%s\033[0m\n' "$1"; }
green()  { printf '\033[32m%s\033[0m\n' "$1"; }
yellow() { printf '\033[33m%s\033[0m\n' "$1"; }

# Read from the keyboard even when the script itself arrives through a pipe (curl | bash)
if [ ! -r /dev/tty ]; then
    red "This script needs an interactive terminal. Open a terminal and run it there."
    exit 1
fi

read_secret() {
    # $1 = prompt; result in SECRET. Nothing is shown while pasting.
    local value
    printf '%s (nothing shows while you paste, press Enter after): ' "$1"
    IFS= read -rs value </dev/tty
    echo
    value="$(printf '%s' "$value" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    if [ -n "$value" ]; then
        echo "Received ${#value} characters."
    fi
    SECRET="$value"
}

ask_yes() {
    # $1 = question; returns 0 for yes (default), 1 for no
    local answer
    printf '%s [Y/n] ' "$1"
    IFS= read -r answer </dev/tty
    case "$answer" in [nN]*) return 1 ;; *) return 0 ;; esac
}

# Must run as the normal user so the opencode config lands in your home folder
if [ "$(id -u)" -eq 0 ]; then
    red "Don't run this script with sudo or as root. Run it as your normal user."
    exit 1
fi

# 1. NetBird: find it, connect with the setup key
NETBIRD="$(command -v netbird)"
if [ -z "$NETBIRD" ]; then
    for p in /usr/bin/netbird /usr/local/bin/netbird /home/linuxbrew/.linuxbrew/bin/netbird; do
        if [ -x "$p" ]; then NETBIRD="$p"; break; fi
    done
fi
if [ -z "$NETBIRD" ]; then
    red "NetBird is not installed. Install it from https://app.netbird.io/install (or: curl -fsSL https://pkgs.netbird.io/install.sh | sh), then run this script again."
    exit 1
fi

echo "NetBird needs administrator rights. Enter your computer password if asked."
if ! sudo -v </dev/tty; then
    red "Could not get administrator rights (sudo). Ask your admin, then run this script again."
    exit 1
fi

# Use a dedicated NetBird profile, so an existing NetBird setup is left alone
if ! PROFILES="$(sudo "$NETBIRD" profile list 2>&1)"; then
    red "NetBird profiles are not available: $PROFILES"
    red "Update NetBird from https://app.netbird.io/install and make sure it is running, then run this script again."
    exit 1
fi
NB_STATUS="$(sudo "$NETBIRD" status 2>&1)"
NB_ACTIVE="$(printf '%s\n' "$NB_STATUS" | sed -n 's/^Profile:[[:space:]]*//p')"
if printf '%s\n' "$NB_STATUS" | grep -Eq "Management:[[:space:]]+Connected"; then NB_CONNECTED=1; else NB_CONNECTED=0; fi

if [ "$NB_ACTIVE" = "$NETBIRD_PROFILE" ] && [ "$NB_CONNECTED" -eq 1 ]; then
    green "NetBird is already connected to PineGrove. Skipping NetBird setup."
else
    if [ "$NB_CONNECTED" -eq 1 ]; then
        yellow "NetBird is connected with another profile (${NB_ACTIVE:-unknown})."
        yellow "PineGrove gets its own profile ($NETBIRD_PROFILE). NetBird runs one profile at a time, so the other connection will be disconnected."
        yellow "To switch back later: sudo netbird profile select ${NB_ACTIVE:-<name>} && sudo netbird up"
        if ! ask_yes "Continue?"; then
            red "Stopped. Nothing was changed."
            exit 1
        fi
    fi
    read_secret "Paste your NetBird setup key"
    SETUP_KEY="$SECRET"
    if [ -z "$SETUP_KEY" ]; then
        red "No setup key entered. Run the script again and paste the key before pressing Enter."
        exit 1
    fi
    sudo "$NETBIRD" down >/dev/null 2>&1
    if ! printf '%s\n' "$PROFILES" | awk 'NR > 1 { print $1 }' | grep -qxF "$NETBIRD_PROFILE"; then
        if ! sudo "$NETBIRD" profile add "$NETBIRD_PROFILE" >/dev/null; then
            red "Could not create the NetBird profile $NETBIRD_PROFILE."
            exit 1
        fi
    fi
    if ! sudo "$NETBIRD" profile select "$NETBIRD_PROFILE" >/dev/null; then
        red "Could not switch NetBird to the profile $NETBIRD_PROFILE."
        exit 1
    fi
    echo "Connecting NetBird..."
    # `netbird up` retries a rejected setup key forever, so give it 60 seconds
    sudo timeout 60 "$NETBIRD" up --management-url "$MANAGEMENT_URL" --setup-key "$SETUP_KEY"
    RC=$?
    if [ "$RC" -eq 124 ]; then
        sudo "$NETBIRD" down >/dev/null 2>&1
        red "NetBird did not connect within 60 seconds. The setup key is probably invalid, expired or already used. Ask for a new setup key and run the script again."
        exit 1
    elif [ "$RC" -ne 0 ]; then
        red "NetBird could not connect. Check the setup key and try again."
        exit 1
    fi
    sleep 3
    sudo "$NETBIRD" status
fi

# 2. opencode config
mkdir -p "$CONFIG_DIR"
if [ -f "$CONFIG_DIR/opencode.json" ]; then
    BACKUP="$CONFIG_DIR/opencode.json.bak-$(date +%Y%m%d-%H%M%S)"
    cp "$CONFIG_DIR/opencode.json" "$BACKUP"
    echo "Existing config backed up to $BACKUP"
fi
cat > "$CONFIG_DIR/opencode.json" <<'EOF'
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
EOF
echo "opencode config written to $CONFIG_DIR/opencode.json"

# 3. PineGrove API key, stored in a file next to the config (only you can read it)
read_secret "Paste your PineGrove API key"
API_KEY="$SECRET"
if [ -z "$API_KEY" ]; then
    red "No API key entered. Run the script again and paste the key before pressing Enter."
    exit 1
fi
KEY_FILE="$CONFIG_DIR/pinegrove-key.txt"
( umask 077; printf '%s' "$API_KEY" > "$KEY_FILE" )
chmod 600 "$KEY_FILE"
echo "API key saved to $KEY_FILE"

# 4. Check that the models can be reached through NetBird
RESPONSE="$(curl -sS --max-time 15 -H "Authorization: Bearer $API_KEY" "$MODELS_URL" 2>&1)"
if [ $? -eq 0 ] && printf '%s' "$RESPONSE" | grep -q '"data"'; then
    MODELS="$(printf '%s' "$RESPONSE" | grep -o '"id":"[^"]*"' | cut -d'"' -f4 | paste -sd ',' - | sed 's/,/, /g')"
    green "Connected to PineGrove. Models: $MODELS"
else
    yellow "Could not reach the PineGrove models: $RESPONSE"
    yellow "Check that NetBird shows as connected (sudo netbird status) and that the API key is correct."
fi

# 5. Close any running opencode so the new config is picked up on next start
#    Matches exact process names only, so nothing else gets closed.
OPENCODE_NAMES="opencode opencode-cli opencode-desktop"
running_opencode() {
    local n
    for n in $OPENCODE_NAMES; do
        pgrep -i -x "$n" >/dev/null 2>&1 && return 0
    done
    return 1
}
if running_opencode; then
    echo
    if ask_yes "opencode is running and must restart to use the new settings. Close it now?"; then
        for n in $OPENCODE_NAMES; do pkill -i -x "$n" 2>/dev/null; done
        sleep 1
        green "opencode closed."
    else
        yellow "Remember to quit opencode completely before using it."
    fi
fi

echo
green "Done. Start opencode and pick a PineGrove model with /models."
