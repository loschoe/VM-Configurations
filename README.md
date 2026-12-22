# Configuration automatique de VM Linux

## Installation

```bash
git clone https://github.com/TON_COMPTE/TON_REPO.git vm-setup && sudo bash vm-setup/install.sh
```

Remplace `TON_COMPTE/TON_REPO`. Lance la commande depuis ton compte utilisateur avec `sudo` : c'est ce compte qui est personnalisé.

**Attention, l'étape SSH** passe le port à 2222 et interdit la connexion root. Garde ta session ouverte et teste `ssh -p 2222 utilisateur@ip` avant de la fermer. Pense au pare-feu de l'hyperviseur ou du cloud. Pour la sauter : `--sans ssh`.

## Options

| Commande | Effet |
|---|---|
| `bash install.sh --verifier` | contrôle les fichiers, n'installe rien |
| `sudo bash install.sh --sans ssh` | toutes les étapes sauf SSH |
| `sudo bash install.sh --seulement nano,alias` | étapes choisies |
| `sudo SSH_PORT=2200 bash install.sh` | autre port SSH |

## Étapes

| Ordre | Étape | Script |
|---|---|---|
| 1 | paquets | `script_paquets.sh` |
| 2 | reseau (commande `netmenu`) | `script_install-reseau.sh` |
| 3 | nano | `script_nano-config.sh` |
| 4 | shell (Zsh, Oh My Zsh, Powerlevel10k) | `script_shell.sh` |
| 5 | alias | `script_allias.sh` |
| 6 | historique | `script_zshhistory.sh` |
| 7 | ssh | `script_ssh-config.sh` |

Compatibilité : Debian, Ubuntu et dérivées. Sur dnf ou pacman, les étapes `shell` et `ssh` sont ignorées.

Journaux : `/var/log/vm-setup/`. Le script peut être relancé : ce qui est à jour n'est pas refait.

Les dépôts GitHub tiers (Oh My Zsh, thème, plugins, fastfetch) sont téléchargés dans leur version la plus récente, sans vérification de somme de contrôle.
