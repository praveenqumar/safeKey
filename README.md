# safeKey

A local secret store for macOS that an AI coding agent can ask you to fill. The agent starts a small panel, you paste the secret, and Touch ID locks it to this Mac. The value does not go through the chat, the shell history or a command line.

No server. No sync. No account.

> **Status: early.** Read [Limits](#limits) before you store a real secret.

## Install

Requires macOS 14 or later, a Mac with Touch ID, Xcode, and membership of an Apple developer team. The private Keychain area needs a signed app, so an unsigned build cannot store anything.

```bash
make install TEAM_ID=<your team id> BUNDLE_ID=<your bundle id>
make verify     # one store, show, list, run and delete with a dummy item. Needs your finger
```

This builds `safeKey.app`, signs it with your Apple Development certificate and the hardened runtime, copies it to `~/Applications`, and links `~/.local/bin/safeKey` to it. The Mac must be a registered device of the team, with a macOS development provisioning profile from Xcode.

A notarized download that needs none of this is planned.

### Release build

`make release` signs the app with a Developer ID Application certificate, sends it to the Apple notary service, staples the ticket, and writes `build/safeKey.zip`. It needs three things from your developer team:

- A Developer ID Application certificate in your Keychain.
- A Developer ID provisioning profile for your App ID. Set its path as `RELEASE_PROFILE`.
- Notary credentials stored with `xcrun notarytool store-credentials safeKey-notary`.

### Tab completion

`make install` also installs tab completion for your login shell, which it reads from `$SHELL`.

| Shell | Installed to |
|---|---|
| zsh | The first folder of your `fpath` that you can write to. If none exists, `~/.zsh/completions`, and the command prints the line to add to `~/.zshrc` |
| bash | `~/.local/share/bash-completion/completions/safeKey`. Needs the `bash-completion` package |
| fish | `~/.config/fish/completions/safeKey.fish` |

Start a new shell after the install. Stored names are not completed, because a list of them needs Touch ID.

## Use

```bash
safeKey <service> <account>            # store: opens the panel
safeKey show <service> <account>       # show for 20 seconds, with Copy
safeKey delete <service> <account>
safeKey list                           # names only
safeKey has <service> <account>        # prints exists or missing. No Touch ID
```

Options for store: `--prefix <start>` rejects a paste that does not start with the given text, and `--allow-spaces` accepts a passphrase.

### Secrets in an env file

Write a reference in place of the value:

```
DATABASE_URL=safekey://myapp/db
PORT=3000
```

Then start the command through safeKey:

```bash
safeKey run -- npm start
safeKey run --env-file prod.env -- npm start
```

The panel shows the full command, the env file, and which variable receives which secret. After Touch ID, the command starts with the real values in its environment.

## How it stores a secret

- Each secret is one item in the data protection Keychain, in the access group of the signed app.
- Each item has an access rule that needs a current fingerprint.
- macOS gives the items only to a program with the app's signature and entitlement. Another program cannot read, change, delete or list them, and the `security` tool does not see them.
- This holds on a Mac that does not hold the signing key of the team. See Limits.

## Limits

- On a Mac that holds the team's signing key and profile, a program of the same user can sign itself as safeKey. It can then delete items with no fingerprint, and read or list them after one touch on its own prompt. A developer Mac is such a Mac. A Mac that only installs a released build is not.
- A program that runs as you can replace `~/Applications/safeKey.app` with a different program. It cannot reach the stored items, but it can show you a false panel. Install to a folder that only root can change to prevent this.
- `safeKey has` needs no Touch ID, so a program can test a name that it guesses.
- After `safeKey run`, the value is in the environment of the command and its children.
- A new or removed fingerprint on the Mac makes every item unreadable. There is no backup yet.
- Copy in `safeKey show` puts the value on the clipboard for 20 seconds, where other programs can read it.

## For agents

`skills/safekey/SKILL.md` is an agent skill that explains when and how to call safeKey.

```
safeKey skill install
safeKey skill install --claude --codex
safeKey skill show
```

`skill install` copies the skill to each agent that has a folder in your home folder: Claude Code (`~/.claude`), Codex (`~/.codex`), pi (`~/.pi`) and Gemini CLI (`~/.gemini`). With an option, it installs for the named agents only. Run it again after an upgrade.

## Develop

```bash
make test
```

```
Sources/SafeKeyDomain     names, commands, env file rules. No crypto, files or UI
Sources/SafeKeySecurity   the Keychain vault
Signing/                  Info.plist, entitlements, certificate lookup
Sources/safeKey           the app: panels, Touch ID, window, design, strings
Tests/                    unit tests for each module, and integration tests that run the binary
```

## Licence

MIT
