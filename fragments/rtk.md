# RTK

A `PreToolUse` hook routes Bash commands through [RTK](https://github.com/rtk-ai/rtk) (`git status` becomes `rtk git status`), which compresses their output.

- **Filtered output:** `ls` and `find` hide dotfiles, and long output is cut with a `[see remaining: …]` pointer to the full log. When the filtered view may be hiding what you need, rerun with `rtk proxy <cmd>` for raw output.
