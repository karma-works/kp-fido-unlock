#!/usr/bin/env bash
# Link kp-fido-unlock into ~/.local/bin and add a desktop launcher.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
command -v uv >/dev/null || { echo "uv not found on PATH: https://docs.astral.sh/uv/" >&2; exit 1; }
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
ln -sf "$here/kp-fido-unlock" "$HOME/.local/bin/kp-fido-unlock"
# Launchers often run with a minimal PATH, so prepend uv's directory explicitly.
uvdir="$(dirname "$(command -v uv)")"
cat >"$HOME/.local/share/applications/kp-fido-unlock.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Unlock KeePassXC with security key
Comment=Unlock enrolled KeePassXC databases with a FIDO2 key and PIN
Exec=env "PATH=$uvdir:/usr/bin:/bin" "$HOME/.local/bin/kp-fido-unlock" unlock
Icon=keepassxc-unlocked
Terminal=false
Categories=Utility;Security;
DESKTOP
echo "Installed ~/.local/bin/kp-fido-unlock and a desktop launcher."
