# claude-profile

Switch between multiple Claude Code accounts (e.g. **work** and **personal** subscriptions) from the command line.

Claude Code keeps the signed-in account in a single credentials file. If you have more than one Claude subscription, swapping between them normally means logging out and back in every time. `claude-profile` saves each account's credentials as a named **profile** and lets you switch with one command.

There are two equivalent implementations:

- **`claude-profile`** — zsh script for macOS / Linux
- **`claude-profile.ps1`** — PowerShell script for Windows

Both have the same commands and behave identically.

---

## How it works

Claude Code stores the active login at `~/.claude/.credentials.json` (on Windows: `%USERPROFILE%\.claude\.credentials.json`). This file contains the OAuth access + refresh tokens for whichever account you last logged in as.

`claude-profile`:

- **save** copies that file into `~/.claude/profiles/<name>.json`.
- **use** copies a saved profile back over `~/.claude/.credentials.json`, switching the active account.
- **list / current** work out which profile is active by SHA-256 hashing the live credentials file and matching it against the saved profiles — so they stay accurate even if you logged in manually.

Saved profile files are real credential files (they contain access and refresh tokens), so they are stored with owner-only permissions and must **never** be committed or shared. See [Security](#security).

> **Note:** On **macOS**, Claude Code may store credentials in the system Keychain rather than in `~/.claude/.credentials.json`. This tool only manages the file-based credentials used on **Linux and Windows**. If your macOS install uses the Keychain, the file won't be present and the tool has nothing to swap.

---

## Install

### macOS / Linux (zsh)

```sh
# Put the script somewhere on your PATH, e.g. ~/.local/bin
curl -fsSL https://raw.githubusercontent.com/StarkBotha/claude-profile/master/claude-profile -o ~/.local/bin/claude-profile
chmod +x ~/.local/bin/claude-profile

# Confirm it runs
claude-profile
```

`~/.local/bin` needs to be on your `PATH`. If it isn't, add this to your `~/.zshrc`:

```sh
export PATH="$HOME/.local/bin:$PATH"
```

> Requires **zsh** (it uses zsh-specific globbing). It is not a bash script.

### Windows (PowerShell)

```powershell
# Save the script somewhere, e.g. your user profile
Invoke-WebRequest -Uri https://raw.githubusercontent.com/StarkBotha/claude-profile/master/claude-profile.ps1 -OutFile $HOME\claude-profile.ps1

# Run it
& $HOME\claude-profile.ps1 list
```

To call it as just `claude-profile`, add a function to your PowerShell profile (`notepad $PROFILE`):

```powershell
function claude-profile { & "$HOME\claude-profile.ps1" @args }
```

If scripts are blocked, allow local scripts for your user:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

---

## Usage

The commands are identical on both platforms. Examples below use the `claude-profile` name; on Windows substitute `& $HOME\claude-profile.ps1` if you didn't add the profile function.

### First-time setup

Save each account once. Log into the first account in Claude Code, then:

```sh
claude-profile save work
```

Log out, log into your other account, then:

```sh
claude-profile save personal
```

### Switch accounts

```sh
claude-profile use personal
```

> **Restart Claude Code after switching.** A running session has already loaded the old credentials — the swap only takes effect on the next launch.

### Commands

| Command | What it does |
|---|---|
| `claude-profile save <name>`   | Save the currently logged-in account as a named profile. |
| `claude-profile use <name>`    | Switch the active account to a saved profile. |
| `claude-profile list`          | List all saved profiles; the active one is marked `*`. |
| `claude-profile current`       | Show which profile is currently active. |
| `claude-profile delete <name>` | Delete a saved profile (does not log you out). |
| `claude-profile`               | Show help. |

Each profile listing also shows its `subscriptionType`, rate-limit `tier`, and token `expires` time, read from the saved credentials.

### Example session

```text
$ claude-profile list
 * work                 (active)
  subscription=max  tier=default  expires=2026-07-01 09:30
   personal
  subscription=pro  tier=default  expires=2026-06-28 14:05

$ claude-profile use personal
Switched to profile 'personal'
  subscription=pro  tier=default  expires=2026-06-28 14:05
Restart Claude Code for the new credentials to take effect.
```

---

## Security

- **Profiles are secrets.** Each saved profile is a complete credential file with OAuth access and refresh tokens. Anyone who reads it can act as that Claude account.
- Profiles are saved with **owner-only permissions** (`chmod 600` on Unix; inheritance-stripped, current-user-only ACL on Windows).
- The repo's `.gitignore` excludes `.credentials.json` and the `profiles/` directory so credentials can't be committed by accident. **Never** commit a profile file, paste one into a chat, or copy it to shared storage.
- This tool stores credentials in plain files on your own machine — the same place Claude Code already keeps them. It does not add encryption; treat your `~/.claude/profiles/` directory as sensitive.

---

## License

[MIT](LICENSE)
