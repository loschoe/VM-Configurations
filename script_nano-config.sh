#!/usr/bin/env bash
# Configuration de nano (root + utilisateur)
set -Eeuo pipefail
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib/common.sh"

exiger_root
definir_cible

if ! command -v nano > /dev/null; then
    gestionnaire > /dev/null || exit "$RC_IGNORE"
    installer_paquets nano
    command -v nano > /dev/null || exit "$RC_IGNORE"
fi

configurer_nano() {
    local u="$1" f ancien='# --- Configuration nano personnalisees ---'
    f="$(getent passwd "$u" | cut -d: -f6)/.nanorc"

    # Retire le bloc ajouté par l'ancienne version du script
    if [[ -f "$f" ]] && grep -qxF "$ancien" "$f" && grep -q '^set saveonexit' "$f"; then
        sauvegarder "$f"
        sed -i "/^$ancien\$/,/^set saveonexit/d" "$f"
    fi

    ecrire_bloc "$u" "$f" nano << 'NANORC'
# Numéros de ligne
set linenumbers
# Retour à la ligne visuel
set softwrap
# Tabulation à 4 espaces
set tabsize 4
# Garde l'indentation à la ligne suivante
set autoindent
# Clic pour déplacer le curseur
set mouse
# Position du curseur toujours affichée
set constantshow
# Ctrl+X enregistre sans demander de confirmation
set saveonexit
NANORC
}

configurer_nano root
if [[ "$TARGET_USER" != root ]]; then configurer_nano "$TARGET_USER"; fi
