---
name: safekey
description: Collect a secret from the user through the safeKey Touch ID panel, so the value never enters the chat, a command line or a file. Use when a task needs an API key, token or password that the user must supply; when you are about to ask the user to paste a secret or to run `security add-generic-password`; or when the user wants to see or delete a stored secret.
---

# safeKey

safeKey opens a panel on the user's screen. The user types or pastes the secret there and confirms with Touch ID. You receive one status line, never the value.

**The rule that every step serves:** the value travels only user → panel → safeKey’s private Keychain → the process that needs it. In chat, files, commits and `.env` files, refer to a secret by its name: `<service> / <account>`.

## Store a secret

1. **Name it.** `service` is the product (`sentry`, `notion`, `myapp-db`). `account` is the environment or identity (`prod`, `dev`, `praveen`). Names use letters, digits and `. _ @ : / -` only, at most 64 characters each.
2. **Check whether it exists.** This prints no value:
   ```bash
   safeKey has <service> <account>
   ```
   If it exists and the user did not ask to replace it, use it and stop here.
3. **Tell the user**, in the same turn and before the command: which secret you need, why, and that a safeKey panel opens now.
4. **Run it with a timeout of 10 minutes.** The command blocks until the user acts.
   ```bash
   safeKey <service> <account>
   ```
   - Add `--prefix <start>` only when the key format has a documented start, for example `--prefix sntrys_`. Omit it when you are not sure.
   - Add `--allow-spaces` only for a passphrase.
5. **Read the result.** Done means both: stdout is `stored service=<service> account=<account>`, and the check from step 2 prints `exists`.

| stdout / stderr | Exit | Meaning | Your next action |
|---|---|---|---|
| `stored service=… account=…` | 0 | Stored | Continue the task |
| `cancelled` | 1 | The user closed the panel | Stop. Ask the user how to continue. Open the panel again only when they say so |
| `usage: …` | 2 | Bad name or option | Correct the command |
| `storage error: …` (stderr) | – | The storage refused | Report the line to the user |
| `storage error: this build has no Keychain entitlement …` | 2 | The binary is not the signed app | Tell the user to run `make install` in the safeKey repository |

## Use a stored secret

Write a reference in the env file in place of the value, then start the command through safeKey:

```bash
echo 'SENTRY_AUTH_TOKEN=safekey://sentry/prod' >> .env
safeKey run -- sentry-cli releases list
```

- The panel shows the command and the key names. After the user's Touch ID, the command starts with the real values in its environment.
- `--env-file <path>` names another file. The default is `.env` in the current folder.
- The service name in a reference ends at the first `/`.
- Run it with a timeout of 10 minutes plus the time that the command needs.

| stderr / stdout | Exit | Meaning |
|---|---|---|
| the command's own output | the command's own | It ran |
| `cancelled` | 1 | The user refused. Stop and ask |
| `no item for service=… account=…` | 1 | Store that item first |
| `cannot read env file: …` | 2 | Wrong path |
| `env file error: …` | 2 | A variable name has characters other than letters, digits and `_`, a `safekey://` value is malformed, a variable is set twice, or the file sets a variable that can redirect the command (`PATH`, `HOME`, `SHELL`, `USER`, `LOGNAME`, `DYLD_*`, `GIT_CONFIG*`, `npm_config_*`, `*_OPTIONS`, `*_OPTS`, pagers, askpass helpers and similar). Correct the file |
| `env file error: the file has N safekey:// references and the panel shows 8` | 2 | Split the env file, and run the command once for each part only if the user agrees |
| `environment error: …` | 2 | `PATH` has an empty or relative entry. Start safeKey with absolute folders in `PATH` |
| `command error: …` | 2 | The command is too long for the panel to show in full. Put it in a script file |
| `removed N inherited variables. Kept: …` (stderr) | – | With references, the command gets only `PATH`, `TERM`, `TMPDIR`, `LANG`, `LC_*`, `TZ`, `SSH_AUTH_SOCK` from the caller, and `HOME`, `USER`, `LOGNAME`, `SHELL` from the user record. Put every other variable that the command needs, for example `AWS_PROFILE` or `NVM_DIR`, in the env file |
| `cannot run …: the executable changed while the panel was open` | 126 | Run it again |

Keep the values out of your output: do not run `env`, `printenv` or `echo $VAR` through `safeKey run`.

## Show or delete

Both are for the user. Run them only when the user asks.

| User wants | Command | What you get |
|---|---|---|
| To see a value | `safeKey show <service> <account>` | `revealed …` or `copied …`. The value shows in the panel only, for 20 seconds |
| To delete an item | `safeKey delete <service> <account>` | `deleted service=… account=…`, or `cancelled` |
| To list the names | `safeKey list` | One `<service> <account>` line for each item, after Touch ID |

`no item for service=… account=…` (exit 1) means the name does not exist. Check the spelling with the user.

## How it is protected, and where it stops

Each secret is an item in the private Keychain area of the signed safeKey app, with a rule that needs a current fingerprint. Store, show, list, run and delete each need one touch from the user. Other programs, the `security` tool included, cannot read, change, delete or list the items.

State these limits when the user asks how safe it is:

- The protection from other programs holds on a Mac that does not hold the signing key of the safeKey team. On a developer Mac of that team, a program can sign itself as safeKey, delete items with no touch, and read them after one touch on its own prompt.
- `safeKey has` needs no touch. A program can test a name that it guesses.
- After `safeKey run`, the value is in the environment of the command and of its children. Other programs of the user can read it there while they run.
- The Run panel shows every key row. The plain values are in a box of three rows that scrolls, each cut at 40 characters. The user can approve a run without reading all of them.
- The user approves the command line and the names in the env file, not the content of a script that the command reads. `safeKey run -- sh deploy.sh` shows the name `deploy.sh` only.
- `PATH` comes from the caller. The panel shows the resolved path of the command, but a program that the command starts later is found through that `PATH`.
- Copy in `safeKey show` puts the value on the clipboard for 20 seconds.
- A new or removed fingerprint on the Mac makes every item unreadable.
