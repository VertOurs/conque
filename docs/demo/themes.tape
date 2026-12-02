# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# One picture per theme for the README gallery, recorded by scripts/demo.sh
# after demo.tape, in the same throwaway container (user and host name "demo").
# For each theme: install it, open zsh in a git repository with a modified
# file, run a command that fails after 3 seconds, then clear the screen with
# Ctrl+L (which keeps the exit code) and take the picture.

Output themes/recording.gif

Require bash

Set Shell bash
Set FontFamily "JetBrainsMono Nerd Font"
Set FontSize 18
Set Width 1100
Set Height 190
Set Padding 20
Set TypingSpeed 10ms

Hide
Type "su - demo" Enter
Sleep 1s

# tokyo-night
Hide
Type "./conque/bin/conque install --yes --pack full --theme tokyo-night >/dev/null 2>&1; printf '%s-%s\\n' done tokyo-night" Enter
Wait+Screen@300s /done-tokyo-night/
Type "cd ~/Projects/my-project && zsh -l" Enter
Sleep 2s
Type "sleep 3; false" Enter
Sleep 4s
Ctrl+L
Sleep 1s
Show
Sleep 500ms
Screenshot themes/tokyo-night.png
Sleep 500ms
Hide
Type "exit" Enter
Sleep 500ms
Type "cd ~ && clear" Enter
Sleep 500ms

# gruvbox-rainbow
Hide
Type "./conque/bin/conque install --yes --pack full --theme gruvbox-rainbow >/dev/null 2>&1; printf '%s-%s\\n' done gruvbox-rainbow" Enter
Wait+Screen@300s /done-gruvbox-rainbow/
Type "cd ~/Projects/my-project && zsh -l" Enter
Sleep 2s
Type "sleep 3; false" Enter
Sleep 4s
Ctrl+L
Sleep 1s
Show
Sleep 500ms
Screenshot themes/gruvbox-rainbow.png
Sleep 500ms
Hide
Type "exit" Enter
Sleep 500ms
Type "cd ~ && clear" Enter
Sleep 500ms

# catppuccin-powerline
Hide
Type "./conque/bin/conque install --yes --pack full --theme catppuccin-powerline >/dev/null 2>&1; printf '%s-%s\\n' done catppuccin-powerline" Enter
Wait+Screen@300s /done-catppuccin-powerline/
Type "cd ~/Projects/my-project && zsh -l" Enter
Sleep 2s
Type "sleep 3; false" Enter
Sleep 4s
Ctrl+L
Sleep 1s
Show
Sleep 500ms
Screenshot themes/catppuccin-powerline.png
Sleep 500ms
Hide
Type "exit" Enter
Sleep 500ms
Type "cd ~ && clear" Enter
Sleep 500ms

# pastel-powerline
Hide
Type "./conque/bin/conque install --yes --pack full --theme pastel-powerline >/dev/null 2>&1; printf '%s-%s\\n' done pastel-powerline" Enter
Wait+Screen@300s /done-pastel-powerline/
Type "cd ~/Projects/my-project && zsh -l" Enter
Sleep 2s
Type "sleep 3; false" Enter
Sleep 4s
Ctrl+L
Sleep 1s
Show
Sleep 500ms
Screenshot themes/pastel-powerline.png
Sleep 500ms
Hide
Type "exit" Enter
Sleep 500ms
Type "cd ~ && clear" Enter
Sleep 500ms

# jetpack
Hide
Type "./conque/bin/conque install --yes --pack full --theme jetpack >/dev/null 2>&1; printf '%s-%s\\n' done jetpack" Enter
Wait+Screen@300s /done-jetpack/
Type "cd ~/Projects/my-project && zsh -l" Enter
Sleep 2s
Type "sleep 3; false" Enter
Sleep 4s
Ctrl+L
Sleep 1s
Show
Sleep 500ms
Screenshot themes/jetpack.png
Sleep 500ms
Hide
Type "exit" Enter
Sleep 500ms
Type "cd ~ && clear" Enter
Sleep 500ms

# minimal
Hide
Type "./conque/bin/conque install --yes --pack full --theme minimal >/dev/null 2>&1; printf '%s-%s\\n' done minimal" Enter
Wait+Screen@300s /done-minimal/
Type "cd ~/Projects/my-project && zsh -l" Enter
Sleep 2s
Type "sleep 3; false" Enter
Sleep 4s
Ctrl+L
Sleep 1s
Show
Sleep 500ms
Screenshot themes/minimal.png
Sleep 500ms
Hide
Type "exit" Enter
Sleep 500ms
Type "cd ~ && clear" Enter
Sleep 500ms

# plain
Hide
Type "./conque/bin/conque install --yes --pack full --theme plain >/dev/null 2>&1; printf '%s-%s\\n' done plain" Enter
Wait+Screen@300s /done-plain/
Type "cd ~/Projects/my-project && zsh -l" Enter
Sleep 2s
Type "sleep 3; false" Enter
Sleep 4s
Ctrl+L
Sleep 1s
Show
Sleep 500ms
Screenshot themes/plain.png
Sleep 500ms
Hide
Type "exit" Enter
Sleep 500ms
Type "cd ~ && clear" Enter
Sleep 500ms
