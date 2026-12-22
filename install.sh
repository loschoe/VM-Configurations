#!/usr/bin/env bash
# Installeur de l'environnement de VM. Usage : sudo bash install.sh [options]
set -Eeuo pipefail

RACINE="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
LOG_DIR="/var/log/vm-setup"

# L'ordre compte : shell crée le .zshrc que alias et historique complètent.
# ssh est en dernier car c'est l'étape la plus risquée.
ETAPES=(paquets reseau nano shell alias historique ssh)
declare -A SCRIPT=(
    [paquets]=script_paquets.sh
    [reseau]=script_install-reseau.sh
    [nano]=script_nano-config.sh
    [shell]=script_shell.sh
    [alias]=script_allias.sh
    [historique]=script_zshhistory.sh
    [ssh]=script_ssh-config.sh
)

aide() {
    cat << AIDE
Usage : sudo bash install.sh [options]
  --seulement a,b   n'exécute que ces étapes
  --sans a,b        saute ces étapes (ex : --sans ssh)
  --verifier        contrôle les fichiers sans rien installer (sans sudo)
  -h, --help        cette aide
Étapes : ${ETAPES[*]}
Variable : SSH_PORT (défaut 2222), ex : sudo SSH_PORT=2200 bash install.sh
AIDE
}

mourir() { echo "[x] $*" >&2; exit 1; }

# --- Options ---
SEULEMENT="" SANS="" VERIFIER=0
valider_liste() {
    local e
    [[ -n $1 ]] || mourir "Liste d'étapes vide."
    for e in ${1//,/ }; do
        [[ -n ${SCRIPT[$e]+x} ]] || mourir "Étape inconnue : $e (voir --help)"
    done
}
while [[ $# -gt 0 ]]; do
    case $1 in
        --seulement) SEULEMENT="${2:-}"; valider_liste "$SEULEMENT"; shift 2 ;;
        --sans)      SANS="${2:-}"; valider_liste "$SANS"; shift 2 ;;
        --verifier)  VERIFIER=1; shift ;;
        -h|--help)   aide; exit 0 ;;
        *)           mourir "Option inconnue : $1 (voir --help)" ;;
    esac
done

choisie() {
    [[ -z $SEULEMENT || ",$SEULEMENT," == *",$1,"* ]] && [[ ",$SANS," != *",$1,"* ]]
}

# --- Vérification de tous les fichiers AVANT de toucher au système ---
verifier_fichiers() {
    local f chemin problemes=0
    for f in lib/common.sh "${SCRIPT[@]}"; do
        chemin="$RACINE/$f"
        if [[ ! -f $chemin ]]; then
            echo "[x] Manquant : $f"; problemes=1; continue
        fi
        if [[ ! -r $chemin || ! -s $chemin ]]; then
            echo "[x] Illisible ou vide : $f"; problemes=1; continue
        fi
        # Ces fichiers sont exécutés en root : personne d'autre ne doit pouvoir les modifier
        if (( 8#$(stat -c %a "$chemin") & 8#002 )); then
            echo "[x] $f est modifiable par tous : chmod o-w '$chemin'"; problemes=1
        fi
        if grep -q $'\r' "$chemin"; then
            echo "[x] $f a des fins de ligne Windows : sed -i 's/\r\$//' '$chemin'"; problemes=1; continue
        fi
        if ! bash -n "$chemin"; then
            echo "[x] Erreur de syntaxe : $f"; problemes=1
        fi
        if [[ $f != lib/* && ! -x $chemin ]]; then
            if chmod u+x "$chemin" 2> /dev/null; then
                echo "[*] Droit d'exécution ajouté : $f"
            else
                echo "[!] Impossible d'ajouter le droit d'exécution : $f (lancé via bash, sans blocage)"
            fi
        fi
    done
    return $problemes
}

verifier_fichiers || mourir "Fichiers non conformes : rien n'a été installé."
if [[ $VERIFIER -eq 1 ]]; then echo "[+] Tous les fichiers sont conformes."; exit 0; fi

[[ $EUID -eq 0 ]] || mourir "Lance avec : sudo bash install.sh"
[[ $(uname -s) == Linux ]] || mourir "Linux uniquement."
for cmd in bash awk sed getent runuser flock tee mktemp; do
    command -v "$cmd" > /dev/null || mourir "Commande indispensable absente : $cmd"
done

# --- Verrou et journal ---
exec 9> /run/lock/vm-setup.lock
flock -n 9 || mourir "Une installation est déjà en cours."

mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/install-$(date +%Y%m%d-%H%M%S).log"
: > "$LOG"
chmod 640 "$LOG"
exec > >(tee -a "$LOG") 2>&1

COURANTE="préparation"
BILAN=()
bilan() {
    local rc=$?
    echo
    echo "================ BILAN ================"
    if [[ ${#BILAN[@]} -gt 0 ]]; then printf '  %s\n' "${BILAN[@]}"; fi
    if [[ $rc -ne 0 ]]; then
        echo "[x] Arrêt pendant : $COURANTE"
        echo "    Corrige puis relance : ce qui est déjà fait ne sera pas refait."
    fi
    echo "Journal : $LOG"
}
trap bilan EXIT
trap 'echo; echo "[x] Interrompu."; exit 130' INT TERM HUP

# Espace disque : au moins 1 Go libre
libre=$(df -Pk / | awk 'NR==2 {print $4}')
(( libre > 1048576 )) || mourir "Moins de 1 Go libre sur /."

echo "[*] Début : $(date '+%F %T') - utilisateur cible : ${SUDO_USER:-root}"

A_FAIRE=()
for e in "${ETAPES[@]}"; do
    if choisie "$e"; then A_FAIRE+=("$e"); fi
done
[[ ${#A_FAIRE[@]} -gt 0 ]] || mourir "Aucune étape à exécuter."

n=0 avert=0
for e in "${A_FAIRE[@]}"; do
    n=$((n + 1))
    COURANTE="$e (${SCRIPT[$e]})"
    echo
    echo "======== [$n/${#A_FAIRE[@]}] $COURANTE - $(date +%T) ========"
    rc=0
    bash "$RACINE/${SCRIPT[$e]}" 9>&- || rc=$?
    case $rc in
        0) BILAN+=("OK       $e") ;;
        3) BILAN+=("IGNORÉ   $e (impossible sur cette machine)"); avert=1 ;;
        4) BILAN+=("PARTIEL  $e (voir les lignes [!])"); avert=1 ;;
        *) BILAN+=("ÉCHEC    $e (code $rc)"); exit "$rc" ;;
    esac
done

echo
if [[ $avert -eq 1 ]]; then
    echo "[!] Terminé avec des avertissements."
else
    echo "[+] Terminé avec succès."
fi
