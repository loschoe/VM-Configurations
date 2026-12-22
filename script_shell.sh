#!/usr/bin/env bash
# Zsh, Oh My Zsh, Powerlevel10k, fastfetch, police
set -Eeuo pipefail
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib/common.sh"

exiger_root
if [[ $(gestionnaire || true) != apt ]]; then
    alerte "Ce script nécessite APT (Debian, Ubuntu et dérivées)."
    exit "$RC_IGNORE"
fi
definir_cible
info "Installation pour : $TARGET_USER ($TARGET_HOME)"
PARTIEL=0

# 1. Dépendances
installer_paquets zsh git curl ca-certificates fontconfig
if [[ ${#PAQUETS_ECHEC[@]} -gt 0 ]]; then
    erreur "Dépendances indispensables manquantes : ${PAQUETS_ECHEC[*]}"
    exit 1
fi
if ! command -v fastfetch > /dev/null; then
    installer_paquets fastfetch
    if [[ ${#PAQUETS_ECHEC[@]} -gt 0 ]]; then PARTIEL=1; fi
fi

# 2. Police MesloLGS NF (facultative : une erreur n'arrête pas tout)
FONT_DIR="$TARGET_HOME/.local/share/fonts"
en_tant_que "$TARGET_USER" mkdir -p "$FONT_DIR"
NOUVELLE_POLICE=0
for style in Regular Bold Italic "Bold Italic"; do
    dest="$FONT_DIR/MesloLGS NF $style.ttf"
    [[ -s "$dest" ]] && continue
    url="https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20${style// /%20}.ttf"
    if en_tant_que "$TARGET_USER" curl -fsSL --retry 3 -o "$dest.part" "$url"; then
        en_tant_que "$TARGET_USER" mv "$dest.part" "$dest"
        NOUVELLE_POLICE=1
    else
        rm -f "$dest.part"
        alerte "Police non téléchargée : $style"
        PARTIEL=1
    fi
done
if [[ $NOUVELLE_POLICE -eq 1 ]]; then en_tant_que "$TARGET_USER" fc-cache -f; fi

# 3. Oh My Zsh, thème et plugins
# Clone dans un dossier temporaire : un clone interrompu ne laisse rien à moitié
cloner() {
    local url="$1" dest="$2"
    if [[ -d "$dest/.git" ]]; then info "${dest##*/} déjà installé."; return 0; fi
    if [[ -e "$dest" ]]; then
        erreur "$dest existe sans être un dépôt Git : déplace-le puis relance."
        return 1
    fi
    info "Clonage de ${dest##*/}..."
    en_tant_que "$TARGET_USER" rm -rf "$dest.part"
    en_tant_que "$TARGET_USER" git clone --quiet --depth=1 "$url" "$dest.part"
    en_tant_que "$TARGET_USER" mv "$dest.part" "$dest"
}
OMZ="$TARGET_HOME/.oh-my-zsh"
CUSTOM="$OMZ/custom"
cloner https://github.com/ohmyzsh/ohmyzsh.git "$OMZ"
cloner https://github.com/romkatv/powerlevel10k.git "$CUSTOM/themes/powerlevel10k"
cloner https://github.com/zsh-users/zsh-autosuggestions.git "$CUSTOM/plugins/zsh-autosuggestions"
cloner https://github.com/zsh-users/zsh-syntax-highlighting.git "$CUSTOM/plugins/zsh-syntax-highlighting"

# 4. Configuration de fastfetch
en_tant_que "$TARGET_USER" mkdir -p "$TARGET_HOME/.config/fastfetch"
FF="$TARGET_HOME/.config/fastfetch/config.jsonc"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
cat << 'JSON' > "$tmp"
// # Modifications apportées par Blabla Linux : https://link.blablalinux.be
{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "display": { "separator": " ➜ ", "color": { "keys": "cyan", "output": "white" } },
    "modules": [
        "title",
        { "type": "custom", "format": " \u001b[46m\u001b[30m ARCHITECTURE SYSTÈME \u001b[0m", "key": " " },
        { "type": "os", "key": "   Système  ", "format": "{3} {8}" },
        { "type": "kernel", "key": "  󰒋 Noyau     ", "format": "{1} {2}" },
        { "type": "shell", "key": "  󱆃 Shell     " },
        { "type": "packages", "key": "  󰏖 Paquets   " },
        "break",
        { "type": "custom", "format": " \u001b[45m\u001b[30m RESSOURCES MATÉRIELLES \u001b[0m", "key": " " },
        { "type": "host", "key": "  󰌢 Machine  " },
        { "type": "cpu", "key": "  󰻠 CPU       ", "temp": true, "format": "{6} @ {7} - {8}" },
        { "type": "gpu", "key": "  󰢮 GPU       ", "hideType": "all", "format": "{2}" },
        { "type": "memory", "key": "  󰍛 Mémoire  ", "format": "{1} / {2} ({3})" },
        "break",
        { "type": "custom", "format": " \u001b[42m\u001b[30m RÉSEAU ET STATUT       \u001b[0m", "key": " " },
        { "type": "localip", "key": "  󰩟 IP v4     ", "showIpv6": false },
        { "type": "battery", "key": "  󰁹 Énergie  ", "format": "{4} ({5})" },
        "break", "colors"
    ]
}
JSON
if cmp -s "$tmp" "$FF"; then
    info "Configuration fastfetch déjà à jour."
else
    sauvegarder "$FF"
    en_tant_que "$TARGET_USER" tee "$FF" < "$tmp" > /dev/null
    ok "Configuration fastfetch écrite."
fi

# 5. ~/.zshrc : l'ancien est sauvegardé la première fois, ensuite seul notre bloc change
ZSHRC="$TARGET_HOME/.zshrc"
if [[ -f "$ZSHRC" ]] && ! grep -qxF '# >>> vm-setup:base >>>' "$ZSHRC"; then
    sauvegarder "$ZSHRC"
    rm -f "$ZSHRC"
fi
ecrire_bloc "$TARGET_USER" "$ZSHRC" base << 'ZSHRC_BASE'
export PATH="$HOME/.local/bin:$PATH:/usr/games"

# La bannière doit s'afficher AVANT l'instant prompt de Powerlevel10k
clear
echo "==============================="
echo "      LOSCHOE CYBER       "
echo "==============================="
(( $+commands[fastfetch] )) && fastfetch

# Enable Powerlevel10k instant prompt.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"
plugins=(git sudo docker ssh systemd zsh-autosuggestions zsh-syntax-highlighting)
source $ZSH/oh-my-zsh.sh

# Pour personnaliser le prompt : `p10k configure` ou ~/.p10k.zsh
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

[[ -f ~/Téléchargements/eDEX-UI-Linux-x86_64.AppImage ]] &&
  alias edex='~/Téléchargements/eDEX-UI-Linux-x86_64.AppImage --disable-gpu-sandbox'

typeset -gA MA_PALETTE ZSH_HIGHLIGHT_STYLES
MA_PALETTE=(primaire 39 secondaire 202 succes 46 erreur 196 neutre 242)

# Commandes
ZSH_HIGHLIGHT_STYLES[command]="fg=${MA_PALETTE[succes]},bold"
ZSH_HIGHLIGHT_STYLES[builtin]="fg=${MA_PALETTE[primaire]},bold"
ZSH_HIGHLIGHT_STYLES[function]="fg=${MA_PALETTE[secondaire]},bold"
ZSH_HIGHLIGHT_STYLES[alias]="fg=${MA_PALETTE[primaire]},bold"
ZSH_HIGHLIGHT_STYLES[hashed-command]="fg=${MA_PALETTE[succes]},bold"
# Erreurs
ZSH_HIGHLIGHT_STYLES[unknown-token]="fg=${MA_PALETTE[erreur]},bold,underline"
ZSH_HIGHLIGHT_STYLES[reserved-word]="fg=${MA_PALETTE[erreur]},bold"
# Arguments et chemins
ZSH_HIGHLIGHT_STYLES[arg0]="fg=${MA_PALETTE[primaire]}"
ZSH_HIGHLIGHT_STYLES[path]="fg=${MA_PALETTE[secondaire]},underline"
ZSH_HIGHLIGHT_STYLES[globbing]="fg=${MA_PALETTE[secondaire]},bold"
# Opérateurs
ZSH_HIGHLIGHT_STYLES[redirection]="fg=${MA_PALETTE[primaire]},bold"
ZSH_HIGHLIGHT_STYLES[commandseparator]="fg=${MA_PALETTE[primaire]}"
ZSH_HIGHLIGHT_STYLES[assign]="fg=${MA_PALETTE[secondaire]}"
# Chaînes et commentaires
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]="fg=${MA_PALETTE[secondaire]}"
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]="fg=${MA_PALETTE[secondaire]}"
ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument]="fg=${MA_PALETTE[secondaire]}"
ZSH_HIGHLIGHT_STYLES[comment]="fg=${MA_PALETTE[neutre]},italic"
ZSHRC_BASE

# 6. ~/.p10k.zsh : base Rainbow + segments personnalisés
P10K="$TARGET_HOME/.p10k.zsh"
if [[ ! -f "$P10K" ]] || ! grep -qxF '# >>> vm-setup:p10k >>>' "$P10K"; then
    base="$CUSTOM/themes/powerlevel10k/config/p10k-rainbow.zsh"
    if [[ ! -f "$base" ]]; then
        erreur "Modèle introuvable : $base"
        exit 1
    fi
    sauvegarder "$P10K"
    en_tant_que "$TARGET_USER" cp "$base" "$P10K"
fi
ecrire_bloc "$TARGET_USER" "$P10K" p10k << 'P10K_BLOC'
function prompt_my_user() { p10k segment -t '%n' }
function prompt_my_host() { p10k segment -t '@%m' }

typeset -g POWERLEVEL9K_MY_USER_BACKGROUND=18     # Bleu foncé
typeset -g POWERLEVEL9K_MY_USER_FOREGROUND=15     # Texte blanc
typeset -g POWERLEVEL9K_MY_HOST_BACKGROUND=202    # Orange
typeset -g POWERLEVEL9K_MY_HOST_FOREGROUND=0      # Texte noir
typeset -g POWERLEVEL9K_DIR_BACKGROUND=39         # Bleu primaire
typeset -g POWERLEVEL9K_DIR_FOREGROUND=0
typeset -g POWERLEVEL9K_DIR_SHORTENED_FOREGROUND=0
typeset -g POWERLEVEL9K_DIR_ANCHOR_FOREGROUND=0
typeset -g POWERLEVEL9K_DIR_ANCHOR_BOLD=true

typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(my_user my_host dir vcs newline prompt_char)
typeset -g POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(time)

typeset -g POWERLEVEL9K_VCS_CLEAN_BACKGROUND=99
typeset -g POWERLEVEL9K_VCS_MODIFIED_BACKGROUND=99
typeset -g POWERLEVEL9K_VCS_CLEAN_FOREGROUND=0
typeset -g POWERLEVEL9K_VCS_MODIFIED_FOREGROUND=0
P10K_BLOC

# 7. Zsh comme shell par défaut
ZSH_BIN=$(command -v zsh)
if [[ $(getent passwd "$TARGET_USER" | cut -d: -f7) == "$ZSH_BIN" ]]; then
    info "Zsh est déjà le shell par défaut."
else
    chsh -s "$ZSH_BIN" "$TARGET_USER"
    ok "Shell par défaut : Zsh (effectif à la prochaine connexion)."
fi

# 8. Police et thème sombre de GNOME Terminal (seulement si une session graphique est ouverte)
BUS="/run/user/$(id -u "$TARGET_USER")/bus"
if command -v gsettings > /dev/null && [[ -S "$BUS" ]]; then
    g() { en_tant_que "$TARGET_USER" env DBUS_SESSION_BUS_ADDRESS="unix:path=$BUS" gsettings "$@"; }
    if id=$(g get org.gnome.Terminal.ProfilesList default 2> /dev/null); then
        id=${id//\'/}
        schema="org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$id/"

        # Police
        if g set "$schema" use-system-font false && g set "$schema" font 'MesloLGS NF 12'; then
            ok "Police de GNOME Terminal : MesloLGS NF 12."
        else
            alerte "Police de GNOME Terminal non modifiée."
        fi

        # Thème sombre (fond, texte et bordures de la fenêtre)
        if g set "$schema" use-theme-colors false \
            && g set "$schema" background-color 'rgb(30,30,46)' \
            && g set "$schema" foreground-color 'rgb(205,214,244)' \
            && g set org.gnome.Terminal.Legacy.Settings theme-variant 'dark'; then
            ok "Thème sombre appliqué à GNOME Terminal."
        else
            alerte "Thème sombre de GNOME Terminal non modifié."
        fi
    else
        info "GNOME Terminal absent : choisis la police MesloLGS NF et un thème sombre dans ton terminal."
    fi
else
    info "Pas de session graphique : en SSH, installe MesloLGS NF sur TON poste client."
fi