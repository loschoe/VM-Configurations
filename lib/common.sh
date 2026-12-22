#!/usr/bin/env bash
# Fonctions partagées par install.sh et les scripts. À "sourcer", pas à exécuter.

# Codes de retour compris par install.sh
# shellcheck disable=SC2034
readonly RC_IGNORE=3    # étape impossible sur cette machine
# shellcheck disable=SC2034
readonly RC_PARTIEL=4   # étape faite, mais quelque chose manque

export DEBIAN_FRONTEND=noninteractive
# Les commandes de cowsay/cmatrix sont dans /usr/games, absent du PATH de sudo
export PATH="$PATH:/usr/local/sbin:/usr/sbin:/sbin:/usr/games"

info()   { echo "[*] $*"; }
ok()     { echo "[+] $*"; }
alerte() { echo "[!] $*" >&2; }
erreur() { echo "[x] $*" >&2; }

# Affiche la ligne fautive en cas d'erreur non gérée
trap 'erreur "Échec (code $?) dans ${BASH_SOURCE[0]##*/}, ligne $LINENO : $BASH_COMMAND"' ERR

exiger_root() {
    if [[ $EUID -ne 0 ]]; then
        erreur "Droits root requis : sudo bash $0"
        exit 1
    fi
}

# Utilisateur à personnaliser (celui qui a lancé sudo, sinon root)
definir_cible() {
    TARGET_USER="${SUDO_USER:-root}"
    TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
    if [[ -z "$TARGET_HOME" || ! -d "$TARGET_HOME" ]]; then
        erreur "Répertoire personnel introuvable pour $TARGET_USER"
        exit 1
    fi
}

# Exécute une commande en tant qu'utilisateur $1, avec son HOME
en_tant_que() {
    local u="$1" h
    shift
    h=$(getent passwd "$u" | cut -d: -f6)
    (cd / && runuser -u "$u" -- env HOME="$h" USER="$u" LOGNAME="$u" "$@")
}

# Insère ou met à jour un bloc délimité dans un fichier.
# Usage : ecrire_bloc <utilisateur> <fichier> <nom> [prefixe_commentaire]  < contenu
# Ne touche à rien si le bloc est déjà à jour.
ecrire_bloc() {
    local u="$1" f="$2" nom="$3" c="${4:-#}"
    local debut="$c >>> vm-setup:$nom >>>" fin="$c <<< vm-setup:$nom <<<"
    local bloc nouveau
    bloc=$(mktemp) nouveau=$(mktemp)
    { echo "$debut"; cat; echo "$fin"; } > "$bloc"

    if [[ -f "$f" ]] && grep -qxF "$debut" "$f"; then
        if ! grep -qxF "$fin" "$f"; then
            erreur "$f : bloc '$nom' incomplet (marqueur de fin absent), à corriger à la main."
            rm -f "$bloc" "$nouveau"
            return 1
        fi
        awk -v d="$debut" -v e="$fin" -v b="$bloc" '
            $0 == d { while ((getline l < b) > 0) print l; saute = 1; next }
            saute && $0 == e { saute = 0; next }
            !saute' "$f" > "$nouveau"
    else
        if [[ -s "$f" ]]; then { cat "$f"; echo; } > "$nouveau"; fi
        cat "$bloc" >> "$nouveau"
    fi

    if [[ -f "$f" ]] && cmp -s "$f" "$nouveau"; then
        info "$f : bloc '$nom' déjà à jour."
    else
        # Écriture avec l'identité de l'utilisateur : droits corrects d'office
        en_tant_que "$u" tee "$f" < "$nouveau" > /dev/null
        ok "$f : bloc '$nom' écrit."
    fi
    rm -f "$bloc" "$nouveau"
}

sauvegarder() {
    [[ -f "$1" ]] || return 0
    local copie
    copie="$1.avant-vm-setup.$(date +%Y%m%d-%H%M%S)"
    cp -p "$1" "$copie"
    info "Sauvegarde : $copie"
}

gestionnaire() {
    local g
    for g in apt-get dnf pacman; do
        if command -v "$g" > /dev/null; then echo "${g%-get}"; return 0; fi
    done
    return 1
}

paquet_installe() {
    case $(gestionnaire) in
        apt)    [[ $(dpkg-query -W -f='${Status}' "$1" 2>/dev/null) == "install ok installed" ]] ;;
        dnf)    rpm -q "$1" > /dev/null 2>&1 ;;
        pacman) pacman -Qi "$1" > /dev/null 2>&1 ;;
    esac
}

APT_A_JOUR=0
# Sans question interactive : on garde les fichiers de configuration existants
apt_cmd() {
    apt-get -o DPkg::Lock::Timeout=300 \
        -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"
}
rafraichir_index() {
    [[ $APT_A_JOUR -eq 1 ]] && return 0
    case $(gestionnaire) in
        apt)
            # Termine une éventuelle installation interrompue
            dpkg --force-confdef --force-confold --configure -a
            info "Mise à jour de l'index APT..."
            apt_cmd update ;;
        pacman) pacman -Sy ;;
    esac
    APT_A_JOUR=1
}

installer_un_paquet() {
    case $(gestionnaire) in
        apt)    apt_cmd install -y "$1" ;;
        dnf)    dnf install -y "$1" ;;
        pacman) pacman -S --needed --noconfirm "$1" ;;
    esac
}

# Installe les paquets manquants un par un : un paquet introuvable
# ne bloque pas les autres. Remplit le tableau PAQUETS_ECHEC.
PAQUETS_ECHEC=()
installer_paquets() {
    local p manquants=()
    PAQUETS_ECHEC=()
    for p in "$@"; do
        if paquet_installe "$p"; then info "$p déjà installé."; else manquants+=("$p"); fi
    done
    [[ ${#manquants[@]} -eq 0 ]] && return 0
    rafraichir_index
    for p in "${manquants[@]}"; do
        info "Installation de $p..."
        if installer_un_paquet "$p"; then
            ok "$p installé."
        elif [[ $p == fastfetch ]] && installer_fastfetch_github; then
            ok "fastfetch installé depuis GitHub."
        else
            alerte "$p : installation impossible."
            PAQUETS_ECHEC+=("$p")
        fi
    done
}

# Repli pour Debian 12 / Ubuntu 24.04, où fastfetch n'est pas dans les dépôts
installer_fastfetch_github() {
    [[ $(gestionnaire) == apt ]] || return 1
    local arch tmp rc=0
    case $(dpkg --print-architecture) in
        amd64) arch=amd64 ;;
        arm64) arch=aarch64 ;;
        *) return 1 ;;
    esac
    command -v curl > /dev/null || apt_cmd install -y curl ca-certificates || return 1
    tmp=$(mktemp -d)
    chmod 755 "$tmp"   # lisible par l'utilisateur _apt
    info "Téléchargement de fastfetch depuis GitHub..."
    if curl -fsSL --retry 3 -o "$tmp/fastfetch.deb" \
        "https://github.com/fastfetch-cli/fastfetch/releases/latest/download/fastfetch-linux-$arch.deb"; then
        apt_cmd install -y "$tmp/fastfetch.deb" || rc=1
    else
        rc=1
    fi
    rm -rf "$tmp"
    return $rc
}
