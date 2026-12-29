# safeKey

A local secret store for macOS that an AI coding agent can ask you to fill. The agent starts a small panel, you paste the secret, and Touch ID locks it to this Mac. The value does not go through the chat, the shell history or a command line.

No server. No sync. No account.

> **Status: early.** Read [Limits](#limits) before you store a real secret.

## Install

Requires macOS 14 or later, a Mac with Touch ID, and Xcode command line tools.

```bash
make install
```

This builds the release binary, signs it with the hardened runtime, and copies it to `~/.local/bin/safeKey`. Use `sudo make install PREFIX=/usr/local/bin` for a place that only root can change.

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

- A Secure Enclave key that needs a current fingerprint is kept in `~/Library/Application Support/safeKey/chip-key.bin`.
- The master key comes from that chip key, after Touch ID.
- Each item is one AES-GCM file. The name and the value are both inside the encrypted part, and the file name is a hash.
- A forged, changed or renamed item file is rejected.

## Limits

- A program that runs as you can show its own Touch ID prompt for the same chip key. One touch on such a prompt gives it every item. Read the prompt before you touch.
- A program that runs as you can delete the item files, or put back an older copy of one. There is no backup yet.
- `safeKey has` needs no Touch ID, so a program can test a name that it guesses.
- After `safeKey run`, the value is in the environment of the command and its children.
- A new or removed fingerprint on the Mac makes every item unreadable.

## For agents

`skills/safekey/SKILL.md` is an agent skill that explains when and how to call safeKey.

## Develop

```bash
swift test
```

```
Sources/SafeKeyDomain     names, commands, env file rules. No crypto, files or UI
Sources/SafeKeySecurity   vault, Secure Enclave key, sealed items
Sources/safeKey           the app: panels, Touch ID, window, design, strings
Tests/                    unit tests for each module, and integration tests that run the binary
```

## Licence

MIT
