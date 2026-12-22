#!/usr/bin/env bash
# Installation et durcissement du serveur SSH
set -Eeuo pipefail
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib/common.sh"

exiger_root
if [[ $(gestionnaire || true) != apt ]]; then
    alerte "Ce script nécessite APT (Debian, Ubuntu et dérivées)."
    exit "$RC_IGNORE"
fi
definir_cible

SSH_PORT="${SSH_PORT:-2222}"
if ! [[ $SSH_PORT =~ ^[0-9]+$ ]] || (( SSH_PORT < 1 || SSH_PORT > 65535 )); then
    erreur "SSH_PORT invalide : $SSH_PORT"
    exit 1
fi

# Interdire root sans autre compte administrateur reviendrait à s'enfermer dehors
if [[ "$TARGET_USER" == root ]] || ! id -nG "$TARGET_USER" | grep -qwE 'sudo|wheel|admin'; then
    alerte "SSH non modifié : lance l'installation avec 'sudo' depuis un compte utilisateur membre du groupe sudo."
    exit "$RC_IGNORE"
fi

installer_paquets openssh-server
[[ ${#PAQUETS_ECHEC[@]} -eq 0 ]] || exit 1

CONF=/etc/ssh/sshd_config
DROPDIR=/etc/ssh/sshd_config.d
DROPIN="$DROPDIR/00-vm-setup.conf"
mkdir -p "$DROPDIR" /run/sshd   # /run/sshd est requis par 'sshd -t'

# Sauvegarde complète de cette exécution, restaurée en cas d'échec
SAUVE=$(mktemp -d /root/ssh-avant-vm-setup.XXXXXX)
cp -a "$CONF" "$DROPDIR" "$SAUVE/"
MODIF=0
restaurer() {
    local rc=$?
    if [[ $MODIF -eq 1 && $rc -ne 0 ]]; then
        alerte "Restauration de la configuration SSH précédente..."
        cp -a "$SAUVE/sshd_config" "$CONF"
        rm -rf "$DROPDIR"
        cp -a "$SAUVE/sshd_config.d" "$DROPDIR"
        if [[ -d /run/systemd/system ]]; then systemctl restart ssh || true; fi
    fi
}
trap restaurer EXIT
MODIF=1

# Les fichiers de sshd_config.d sont lus en premier, et la première valeur gagne
if ! grep -qE '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config\.d/' "$CONF"; then
    sed -i '1i Include /etc/ssh/sshd_config.d/*.conf' "$CONF"
fi
# 'Port' est cumulatif : on neutralise les autres déclarations
shopt -s nullglob
for f in "$CONF" "$DROPDIR"/*.conf; do
    [[ $f == "$DROPIN" ]] && continue
    sed -i -E 's/^([[:space:]]*Port[[:space:]])/#\1/' "$f"
done

cat > "$DROPIN" << CONFSSH
# Géré par vm-setup
Port $SSH_PORT
PermitRootLogin no
MaxAuthTries 3
MaxSessions 2
CONFSSH
chmod 644 "$DROPIN"

sshd -t
effectif=$(sshd -T)
grep -qx "port $SSH_PORT" <<< "$effectif"
grep -qx "permitrootlogin no" <<< "$effectif"

CHANGE=1
if diff -q "$SAUVE/sshd_config" "$CONF" > /dev/null &&
   diff -rq "$SAUVE/sshd_config.d" "$DROPDIR" > /dev/null; then
    CHANGE=0
    info "Configuration SSH déjà à jour."
fi

if command -v ufw > /dev/null && LC_ALL=C ufw status | grep -q '^Status: active'; then
    ufw allow "$SSH_PORT/tcp"
fi

if [[ ! -d /run/systemd/system ]]; then
    alerte "systemd absent : configuration écrite, service à démarrer à la main."
    MODIF=0
    [[ $CHANGE -eq 1 ]] || rm -rf "$SAUVE"
    exit "$RC_PARTIEL"
fi

# Ubuntu récent démarre SSH par socket, ce qui peut conserver le port 22
if systemctl is-enabled --quiet ssh.socket 2> /dev/null || systemctl is-active --quiet ssh.socket; then
    info "Désactivation de ssh.socket au profit de ssh.service..."
    systemctl disable --now ssh.socket
    rm -f /etc/systemd/system/ssh.service.d/00-socket.conf /etc/systemd/system/ssh.socket.d/addresses.conf
    CHANGE=1
fi
systemctl daemon-reload

if [[ $CHANGE -eq 1 ]] || ! systemctl is-active --quiet ssh; then
    systemctl enable ssh
    systemctl restart ssh
fi
sleep 2
ss -Hltn "sport = :$SSH_PORT" | grep -q . || { erreur "Rien n'écoute sur le port $SSH_PORT."; exit 1; }
MODIF=0

if [[ $CHANGE -eq 1 ]]; then
    ok "SSH écoute sur le port $SSH_PORT. Sauvegarde : $SAUVE"
    alerte "Avant de fermer ta session, teste : ssh -p $SSH_PORT $TARGET_USER@<ip-de-la-vm>"
else
    rm -rf "$SAUVE"
fi
