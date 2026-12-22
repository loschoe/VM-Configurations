#!/usr/bin/env bash
# Historique Zsh
set -Eeuo pipefail
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib/common.sh"

definir_cible
ZSHRC="$TARGET_HOME/.zshrc"

# Nettoie les blocs que l'ancienne version ajoutait à chaque exécution
ancien='# --- Configuration Historique Zsh ---'
if [[ -f "$ZSHRC" ]] && grep -qxF "$ancien" "$ZSHRC" && grep -q '^PROMPT_COMMAND="history -a;' "$ZSHRC"; then
    sauvegarder "$ZSHRC"
    sed -i "/^$ancien\$/,/^PROMPT_COMMAND=\"history -a;/d" "$ZSHRC"
fi

ecrire_bloc "$TARGET_USER" "$ZSHRC" historique << 'HIST'
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt INC_APPEND_HISTORY      # Écrit chaque commande immédiatement
setopt EXTENDED_HISTORY        # Enregistre la date et l'heure
setopt HIST_IGNORE_ALL_DUPS    # Supprime les anciens doublons
setopt HIST_IGNORE_SPACE       # Ignore les commandes commençant par un espace
HIST
