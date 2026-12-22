#!/usr/bin/env bash
# Alias personnels dans ~/.zshrc
set -Eeuo pipefail
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib/common.sh"

definir_cible

ecrire_bloc "$TARGET_USER" "$TARGET_HOME/.zshrc" alias << 'ALIAS'
alias ll='ls -l'
alias lsc='ls -A'
alias cls='clear'
alias update='sudo apt update && sudo apt upgrade'
alias ports='sudo ss -tulnp'
alias myip='ip a'

alias tux='/usr/games/cowthink -f tux'
alias pythonsrv='python3 -m http.server'
alias diskinfo='ncdu'
alias systinfo='fastfetch'
alias servinfo='systemctl list-units --type=service --state=running'
ALIAS
