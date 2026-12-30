set -l safekey_commands show delete has list run skill
complete -c safeKey -f
complete -c safeKey -n "not __fish_seen_subcommand_from $safekey_commands; and test (count (commandline -opc)) -eq 1" -a show -d "Show a stored key in a panel"
complete -c safeKey -n "not __fish_seen_subcommand_from $safekey_commands; and test (count (commandline -opc)) -eq 1" -a delete -d "Delete a stored key"
complete -c safeKey -n "not __fish_seen_subcommand_from $safekey_commands; and test (count (commandline -opc)) -eq 1" -a has -d "Print exists or missing, with no Touch ID"
complete -c safeKey -n "not __fish_seen_subcommand_from $safekey_commands; and test (count (commandline -opc)) -eq 1" -a list -d "Print the stored names"
complete -c safeKey -n "not __fish_seen_subcommand_from $safekey_commands; and test (count (commandline -opc)) -eq 1" -a run -d "Run a command with the keys of an env file"
complete -c safeKey -n "not __fish_seen_subcommand_from $safekey_commands; and test (count (commandline -opc)) -eq 1" -a skill -d "Install or show the agent skill"
complete -c safeKey -n "__fish_seen_subcommand_from skill; and test (count (commandline -opc)) -eq 2" -a "install show"
complete -c safeKey -n "__fish_seen_subcommand_from skill; and __fish_seen_subcommand_from install" -l claude -l codex -l pi -l gemini
complete -c safeKey -n "__fish_seen_subcommand_from run; and not contains -- -- (commandline -opc)" -l env-file -r -F -d "File with safekey:// references"
complete -c safeKey -n "__fish_seen_subcommand_from run; and contains -- -- (commandline -opc)" -a "(__fish_complete_subcommand --fcs-skip=2)"
complete -c safeKey -n "not __fish_seen_subcommand_from $safekey_commands; and test (count (commandline -opc)) -ge 3" -l prefix -r -d "Expected start of the value"
complete -c safeKey -n "not __fish_seen_subcommand_from $safekey_commands; and test (count (commandline -opc)) -ge 3" -l allow-spaces -d "Accept a value with spaces"
