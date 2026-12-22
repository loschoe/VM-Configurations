#!/usr/bin/env bash
# Installation de la commande netmenu
set -Eeuo pipefail
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib/common.sh"

exiger_root
DEST="/usr/local/bin/netmenu"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

cat << 'MENU' > "$tmp"
#!/usr/bin/env bash

VERT='\033[0;32m'
BLEU='\033[0;34m'
ROUGE='\033[0;31m'
RESET='\033[0m'

# Les ports et processus complets demandent les droits root
admin() { if [[ $EUID -eq 0 ]]; then "$@"; else sudo "$@"; fi; }

while true; do
    clear
    echo -e "${BLEU}=======================================${RESET}"
    echo -e "${BLEU}         MENU OUTILS RÉSEAU            ${RESET}"
    echo -e "${BLEU}=======================================${RESET}"
    echo "1. IP locale"
    echo "2. Passerelle par défaut"
    echo "3. Serveurs DNS"
    echo "4. Interfaces réseau"
    echo "5. Ports ouverts"
    echo "6. Connexions actives"
    echo "0. Quitter"
    echo -e "${BLEU}=======================================${RESET}"
    read -rp "Choisis une option : " choix || exit 0

    echo ""
    case $choix in
        1)
            echo -e "${VERT}--- IP locale ---${RESET}"
            ip -br -4 addr show scope global
            ;;
        2)
            echo -e "${VERT}--- Passerelle par défaut ---${RESET}"
            ip route show default
            ;;
        3)
            echo -e "${VERT}--- Serveurs DNS ---${RESET}"
            if command -v resolvectl > /dev/null && resolvectl dns 2> /dev/null; then
                :
            else
                grep '^nameserver' /etc/resolv.conf || echo "Aucun serveur DNS configuré."
            fi
            ;;
        4)
            echo -e "${VERT}--- Interfaces réseau ---${RESET}"
            ip a
            ;;
        5)
            echo -e "${VERT}--- Ports ouverts ---${RESET}"
            admin ss -tulnp
            ;;
        6)
            echo -e "${VERT}--- Connexions actives ---${RESET}"
            admin ss -tunp state established
            ;;
        0)
            echo "Au revoir !"
            exit 0
            ;;
        *)
            echo -e "${ROUGE}Option invalide. Merci de choisir entre 0 et 6.${RESET}"
            ;;
    esac

    echo ""
    read -rp "Appuie sur [Entrée] pour revenir au menu..." || exit 0
done
MENU

if cmp -s "$tmp" "$DEST" && [[ -x "$DEST" ]]; then
    info "netmenu est déjà à jour."
else
    install -D -m 755 "$tmp" "$DEST"
    ok "netmenu installé : tape 'netmenu' pour le lancer."
fi
