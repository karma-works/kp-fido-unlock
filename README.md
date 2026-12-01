# kp-fido-unlock

Unlock [KeePassXC](https://keepassxc.org/) databases on Linux with a FIDO2
security key (PIN + touch) instead of typing the master password.

KeePassXC itself only supports YubiKey/OnlyKey HMAC-SHA1 challenge-response
(as of 2.7.x). Many FIDO2 keys don't offer that, but nearly all of them support
the `hmac-secret` extension (WebAuthn PRF). This helper uses it.

## How it works

1. `enroll` creates a **non-resident** FIDO2 credential on the key (RP ID
   `kp-fido-unlock.local`; it takes no storage on the key) and asks the key
   for its PRF output with a random salt. PIN and touch are required.
2. For each database, an AES-256-GCM key is derived from that output with
   HKDF-SHA256 and a per-database salt. It encrypts the **existing** master
   password, after checking it with `keepassxc-cli db-info`. The record is
   stored in `~/.config/kp-fido-unlock/keys/<key>.json` (mode 600): credential
   ID, salts, nonce, ciphertext. Metadata and database path are bound as
   associated data.
3. `unlock` asks for the PIN and a touch **once**, decrypts the passwords in
   memory and hands each one to the running KeePassXC over D-Bus
   (`org.keepassxc.KeePassXC.MainWindow.openDatabase`). If KeePassXC is not
   running, it is started minimized (`keepassxc` must be on PATH).

The master passwords stay unchanged and keep working. Keep them as your
fallback (e.g. on paper): without the key, or without the JSON file, this
helper can't help.

## Security notes

- Factors: possession of the key + its PIN. The key enforces PIN retries;
  the JSON file alone is useless.
- Passwords never appear in files, argv, the environment or logs. They pass
  over stdin to `keepassxc-cli` (only during enroll) and over the session bus
  to KeePassXC.
- A process running as your user can eavesdrop on the session bus. Such a
  process could also log your keystrokes, so this adds no new exposure
  compared to typing the password.
- If you change a master password, run `enroll --force` for that database,
  once per enrolled key (each key keeps its own encrypted copy).
- The database path is bound to the record. After moving a database, enroll
  it again at the new path.
- Not supported: databases that also need a key file or a YubiKey.

## Requirements

- Linux with a desktop session (D-Bus), KeePassXC 2.7+ with `keepassxc-cli`
- [`uv`](https://docs.astral.sh/uv/) (installs the pinned Python
  dependencies `fido2`, `cryptography`, `jeepney` on first run)
- A FIDO2 key with `hmac-secret`, a PIN set, and access to its hidraw
  device (usually granted by udev `uaccess`)
- For GUI prompts without a terminal: `zenity` and `notify-send`

## Usage

```bash
kp-fido-unlock selftest                         # check the key, no password involved
kp-fido-unlock enroll --db ~/Documents/work.kdbx
kp-fido-unlock enroll --db ~/Documents/private.kdbx
kp-fido-unlock unlock                           # one PIN + touch for all enrolled databases
kp-fido-unlock unlock --db ~/Documents/work.kdbx
kp-fido-unlock list
kp-fido-unlock remove --db ~/Documents/work.kdbx
```

With a second key as a backup, enroll each database again with
`--key backup`. `unlock` asks whichever enrolled key is plugged in.

Lock-state detection uses KeePassXC's Secret Service integration and assumes
the collection is named like the database file (plain names only, e.g.
`work.kdbx`, not `my-work.kdbx`). Where that doesn't hold, or the database
exposes no group to the Secret Service, `unlock` still works but can only
report "handed to KeePassXC".

## Install

```bash
./install.sh
```

This links the script to `~/.local/bin/kp-fido-unlock` and adds a desktop
launcher. Bind `kp-fido-unlock unlock` to a key in your window manager, e.g.
for Hyprland:

```
bind = SUPER CTRL, slash, exec, kp-fido-unlock unlock
```

## License

MIT, see [LICENSE](LICENSE).
