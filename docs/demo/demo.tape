# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Conque demo for the README. Recorded by scripts/demo.sh in a throwaway
# container (user and host name "demo"): install with --yes, then the prompt,
# suggestions, Ctrl+R and the Tab menu.

Output demo.gif

Require bash

Set Shell bash
Set FontFamily "JetBrainsMono Nerd Font"
Set FontSize 16
Set Width 1200
Set Height 720
Set Padding 20
Set TypingSpeed 45ms

# Start as the unprivileged user, in its home directory.
Hide
Type "su - demo" Enter
Sleep 1s
Type "clear" Enter
Sleep 500ms
Show

Type "./conque/bin/conque install --yes --pack full --theme tokyo-night"
Sleep 800ms
Enter
Wait+Screen@300s /Done\./
Sleep 3s

# The login shell is now zsh: start it, as a new terminal would.
Type "exec zsh -l"
Sleep 500ms
Enter
Sleep 2s
Hide
# A leading space keeps the command out of the zsh history.
Type " clear" Enter
Sleep 1s
Show

# Prompt and eza listing.
Type "ls"
Sleep 500ms
Enter
Sleep 2s
Type "echo 'the same zsh on every distribution'"
Sleep 500ms
Enter
Sleep 1.5s

# Suggestion from history, accepted with the right arrow.
Type "ech"
Sleep 2s
Right
Sleep 1s
Enter
Sleep 1.5s

# Ctrl+R: history search with fzf.
Ctrl+R
Sleep 1.5s
Type "ls"
Sleep 2s
Escape
Sleep 1s

# Tab menu with fzf-tab.
Type "cd "
Tab
Sleep 2.5s
Escape
Sleep 500ms
Ctrl+C
Sleep 1s
