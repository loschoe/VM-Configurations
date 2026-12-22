#!/usr/bin/env bash
# Installation des paquets de base
set -Eeuo pipefail
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib/common.sh"

exiger_root
if ! gestionnaire > /dev/null; then
    alerte "Gestionnaire de paquets non pris en charge (apt, dnf, pacman)."
    exit "$RC_IGNORE"
fi

PACKAGES=(fastfetch htop lynis nmap net-tools tree zip unzip git cowsay ncdu cmatrix)
# Fournit les commandes 'ip' et 'ss' utilisées par netmenu
case $(gestionnaire) in
    dnf) PACKAGES+=(iproute) ;;
    *)   PACKAGES+=(iproute2) ;;
esac

installer_paquets "${PACKAGES[@]}"

if [[ ${#PAQUETS_ECHEC[@]} -gt 0 ]]; then
    alerte "Paquets non installés : ${PAQUETS_ECHEC[*]}"
    exit "$RC_PARTIEL"
fi
ok "Tous les paquets sont présents."
