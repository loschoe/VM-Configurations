<h1 align=center>📂 VM-Configurations</h1>
<p align=center><strong>💡 Automatiser la configuration de ses machines Linux avec Bash</strong></p>

<div align="center">

![Bash](https://img.shields.io/badge/Script-Bash-4EAA25?logo=gnubash&logoColor=white)
![Linux](https://img.shields.io/badge/OS-Linux-FCC624?logo=linux&logoColor=black)
![Status](https://img.shields.io/badge/Projet-Personnel-blue)

</div>

**VM-Configurations** est un projet d'automatisation destiné à retrouver
rapidement un environnement Linux cohérent, personnalisé et prêt à
travailler après l'installation d'une nouvelle machine virtuelle.

Plutôt que de répéter manuellement les mêmes opérations à chaque
nouvelle VM, un script principal orchestre plusieurs scripts Bash
spécialisés : `installation de paquets`, `personnalisation du shell`,
`configuration de Nano`, `ajout d'alias`, `réglages SSH` et `création d'un menu
d'outils réseau`.

L'objectif est double : **gagner du temps** lors de la préparation des
environnements de travail et **progresser en Bash scripting** en
construisant un outil concret, réutilisable et évolutif.

> Le projet correspond à mes habitudes et à mes choix de configuration.
> Il peut être utilisé tel quel ou adapté à vos propres besoins.

## Sommaire

-   [Fonctionnalités](#fonctionnalités)
-   [Organisation du projet](#organisation-du-projet)
-   [Installation](#installation)
-   [Détail des scripts](#détail-des-scripts)
-   [Vérifications après
    installation](#vérifications-après-installation)
-   [Personnalisation et évolution](#personnalisation-et-évolution)
-   [IA et démarche d'apprentissage](#ia-et-démarche-dapprentissage)
-   [Auteur et licence](#auteur-et-licence)

## Fonctionnalités

| Module | Rôle |
|--------|------|
| `install.sh` | Détecte l'environnement et orchestre l'installation |
| `script_alias.sh` | Ajoute des alias personnalisés à Zsh |
| `script_install-reseau.sh` | Installe un menu interactif d'outils réseau | 
| `script_nano-config.sh` | Personnalise l'éditeur Nano |
| `script_paquets.sh` | Installe les paquets & outils sélectionnés |
| `script_shell.sh` | Installe et configure Zsh et ses personnalisations |
| `script_ssh-config.sh` | Applique des réglages de configuration au serveur SSH |
| `script_zshhistory.sh` | Personnalise l'historique de commandes Zsh |

## Organisation du projet

Les fonctionnalités sont réparties dans plusieurs fichiers afin de
conserver une structure lisible et de faciliter la maintenance.

``` text
VM-Configurations/
├── lib/                        # Ressources communes
├── install.sh                  # Script principal : orchestration
├── script_alias.sh             # Alias personnalisés
├── script_install-reseau.sh    # Menu interactif d'outils réseau
├── script_nano-config.sh       # Configuration de Nano
├── script_paquets.sh           # Installation des paquets
├── script_shell.sh             # Installation et personnalisation de Zsh
├── script_ssh-config.sh        # Configuration du serveur SSH
└── script_zshhistory.sh        # Configuration de l'historique Zsh
```

## Installation

### Prérequis

Avant de lancer l'installation, assurez-vous de disposer des éléments
suivants :

-   Une machine Linux, virtuelle ou physique, compatible avec les
    scripts du projet.
-   Une connexion Internet fonctionnelle pour récupérer les paquets et
    les outils nécessaires.
-   Git installé sur la machine.
-   Un compte disposant des privilèges administrateur (`sudo`).

Pour une machine virtuelle sous VMware ou VirtualBox, un adaptateur
réseau configuré en **NAT** permet généralement d'accéder à Internet.

> **Attention :** le script principal peut effectuer des modifications
> système. Consultez son contenu ainsi que celui des scripts appelés
> avant de l'exécuter, en particulier si vous utilisez le projet sur une
> machine de production.
> Le script écrase votre configuration `~\.zshrc` !
### Procédure

Clonez le dépôt :

``` bash
git clone https://github.com/loschoe/VM-Configurations.git
```

Entrez dans le répertoire du projet :

``` bash
cd VM-Configurations/
```

Rendez le script principal exécutable :

``` bash
chmod +x install.sh
```

Lancez l'installation avec les privilèges administrateur :

``` bash
sudo ./install.sh
```

Le script `install.sh` prend en charge l'enchaînement des différents
modules.

> **Conseil :** une fois l'installation terminée, ouvrez une nouvelle
> session ou redémarrez la machine si nécessaire. Certains changements,
> notamment ceux liés au shell ou aux services, ne sont pas forcément
> pris en compte dans la session déjà ouverte.

## Détail des scripts

### `install.sh` --- Le chef d'orchestre

C'est le point d'entrée du projet. Il centralise le déroulement de
l'installation et appelle les différents scripts dans l'ordre prévu.

L'objectif est de n'avoir qu'une seule commande à exécuter pour préparer
une nouvelle machine, plutôt que de lancer chaque module manuellement.

**Journaux** : `/var/log/vm-setup/` 
<br>Le script peut être relancé : ce qui est à jour n'est pas refait.

### `script_alias.sh` --- Les commandes personnalisées

Ce script ajoute à mon fichier `~/.zshrc` des alias correspondant à mes
habitudes de travail.

Quelques exemples :

``` bash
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
```

Ces raccourcis permettent d'accéder rapidement à des commandes que
j'utilise régulièrement.
<br>*Vous pouvez modifier ce fichier pour ajouter vos propres alias ou
remplacer ceux qui ne correspondent pas à votre utilisation.*

### `script_install-reseau.sh` --- Le menu d'outils réseau

Dans le cadre de mes travaux en informatique et en cybersécurité, je
consulte régulièrement certaines informations réseau : 
<br>adresse IP, passerelle, DNS, interfaces, ports ou connexions actives.

J'ai donc regroupé ces commandes dans un menu interactif accessible avec
:

``` bash
netmenu
```

Le menu propose les actions suivantes :

``` text
=======================================
         MENU OUTILS RÉSEAU
=======================================
1. IP locale
2. Passerelle par défaut
3. Serveurs DNS
4. Interfaces réseau
5. Ports ouverts
6. Connexions actives
0. Quitter
=======================================
Choisis une option :
```

L'idée est simple : retrouver plusieurs commandes utiles au même
endroit, sans devoir mémoriser ou retaper chaque commande.

### `script_nano-config.sh` --- Un Nano plus confortable

Je préfère utiliser **Nano** plutôt que Vim pour mes modifications
rapides. Son fonctionnement est simple, mais sa configuration permet de
le rendre plus agréable et plus efficace au quotidien.

Le script configure notamment les options suivantes :

``` bash
# Numéros de ligne
set linenumbers

# Retour à la ligne visuel
set softwrap

# Tabulation à 4 espaces
set tabsize 4

# Conserver l'indentation
set autoindent

# Déplacer le curseur à la souris
set mouse

# Afficher en permanence la position du curseur
set constantshow

# Enregistrer à la sortie sans demander de confirmation
set saveonexit
```

Ces réglages rapprochent l'expérience de Nano de celle d'un éditeur de
code plus complet, tout en conservant sa légèreté.

### `script_paquets.sh` --- Installer ses outils automatiquement

C'est l'un des modules qui fait gagner le plus de temps lors de la
création d'une nouvelle VM.

À chaque installation Linux, je retrouve généralement une liste de
paquets et d'outils que je souhaite utiliser. Plutôt que de les
installer un par un, je les regroupe dans ce script.

Il suffit de renseigner la liste des paquets souhaités une fois : les
prochaines machines pourront ainsi retrouver rapidement le même
environnement logiciel.

Vous pouvez naturellement adapter cette liste à vos outils et à votre
distribution.

### `script_shell.sh` --- Personnaliser l'environnement Zsh

Ce module est l'un des plus importants du projet. J'ai choisi de
remplacer Bash comme shell interactif par défaut par **Zsh**,
principalement pour ses possibilités de personnalisation.

Le script prépare un environnement comprenant notamment :

-   **Zsh** comme shell interactif ;
-   **Oh My Zsh** pour la gestion et l'extension du shell ;
-   **Powerlevel10k** pour personnaliser le prompt ;
-   **Fastfetch** pour afficher des informations système ;
-   des réglages visuels et des couleurs syntaxiques adaptés à mon
    environnement.

Le résultat recherché est un terminal lisible, informatif et agréable à
utiliser, avec les informations utiles accessibles directement depuis le
prompt.

> Les personnalisations du shell sont pensées pour mon environnement.
> Selon la distribution et les paquets disponibles, certaines étapes
> peuvent nécessiter une adaptation.

<img width="900" height="450" alt="image" src="https://github.com/user-attachments/assets/7a1635c0-c452-4eea-a485-c6a50f341619" />

### `script_ssh-config.sh` --- Renforcer la configuration SSH

Ce script vérifie la présence des composants SSH nécessaires avant de
modifier la configuration du serveur dans :

``` text
/etc/ssh/sshd_config
```

Il applique notamment les réglages suivants :

| Directive | Valeur | Objectif |
|-----------|--------|----------|
| `Port` | Port personnalisé défini dans le script | Modifier le port d'écoute SSH |
| `PermitRootLogin` | `no` | Interdire la connexion directe du compte root |
| `MaxAuthTries`| `3` | Limiter le nombre de tentatives d'authentification | 
| `MaxSessions` | `2` | Limiter le nombre de sessions multiplexées |

Une fois la configuration appliquée, le script relance le service SSH
afin de prendre en compte les changements.

>**Précaution importante :** avant de modifier SSH sur une machine
distante, vérifiez que le nouveau port est autorisé par le pare-feu et
accessible sur le réseau. Conservez une session active pendant les tests
et vérifiez qu'une nouvelle connexion fonctionne avant de fermer
l'ancienne. Ces réglages constituent une première base de durcissement,
pas une sécurisation complète du service SSH.

### `script_zshhistory.sh` --- Un historique exploitable

L'historique de commandes est particulièrement utile pour retrouver une
commande déjà exécutée, notamment pendant des manipulations techniques.

J'ai donc choisi de personnaliser celui de Zsh avec les options
suivantes :

``` bash
HISTSIZE=50000
SAVEHIST=50000

setopt INC_APPEND_HISTORY      # Écrit chaque commande immédiatement
setopt EXTENDED_HISTORY        # Enregistre la date et l'heure
setopt HIST_IGNORE_ALL_DUPS    # Supprime les anciens doublons
setopt HIST_IGNORE_SPACE       # Ignore les commandes commençant par un espace
```

Cette configuration augmente la capacité de l'historique, conserve les
informations temporelles et limite les doublons.

**À noter :** `HIST_IGNORE_SPACE` n'est pas un mécanisme de sécurité. Il
ne faut pas considérer cette option comme une protection fiable pour
masquer des commandes sensibles.

## Vérifications après installation

Une fois le script terminé, voici une série de vérifications pour
s'assurer que les principales configurations sont bien en place.

1.  **Contrôler le déroulement de l'installation** : relisez la sortie
    du terminal et vérifiez qu'aucune erreur n'a interrompu un module.
2.  **Vérifier Zsh** : ouvrez `~/.zshrc` et contrôlez la présence des
    blocs ajoutés par le projet (alias, historique, styles et
    personnalisations).
3.  **Vérifier Nano** : ouvrez `~/.nanorc` et contrôlez la présence des
    options de configuration.
4.  **Tester les paquets** : lancez quelques outils installés ou
    utilisez leur option `--version` lorsqu'elle est disponible.
5.  **Tester le shell** : ouvrez une nouvelle session et vérifiez que
    Zsh, le prompt et les couleurs sont correctement chargés.
6.  **Vérifier SSH** : contrôlez les directives dans
    `/etc/ssh/sshd_config`, puis vérifiez l'état du service.

Pour recharger la configuration Zsh dans le terminal courant :

``` bash
source ~/.zshrc
```

La configuration de Nano est relue à l'ouverture de l'éditeur : il
suffit donc de lancer une nouvelle instance de `nano`.

> Si un changement ne semble pas pris en compte, ouvrez une nouvelle
> session avant de relancer toute l'installation.

## Options

| Commande | Effet |
|---|---|
| `bash install.sh --verifier` | contrôle les fichiers, n'installe rien |
| `sudo bash install.sh --sans ssh` | toutes les étapes sauf SSH |
| `sudo bash install.sh --seulement nano,alias` | étapes choisies |
| `sudo SSH_PORT=2200 bash install.sh` | autre port SSH |

## Personnalisation et évolution

Ce projet est conçu pour évoluer avec mes besoins.

Vous pouvez :

-   faire un **fork** du dépôt ;
-   modifier les alias et les paquets installés ;
-   adapter les réglages de Zsh et de Nano ;
-   ajouter de nouveaux modules Bash ;
-   proposer des améliorations ou signaler un problème via une *issue*.

Je continuerai à faire évoluer le projet au fil de mes besoins,
notamment en ajoutant des fonctionnalités et en corrigeant les éventuels
bugs.

>Les contributions et adaptations sont les bienvenues !

## IA et démarche d'apprentissage

Ce projet est avant tout un exercice d'apprentissage du **Bash
scripting** et de l'automatisation sous Linux.

J'ai utilisé plusieurs assistants IA comme outils complémentaires :

-   **Gemini** m'a aidé à identifier et corriger certains défauts ;
-   **Claude** a servi à relire les scripts, notamment la gestion des
    erreurs et l'enchaînement des modules ;
-   **ChatGPT** m'a accompagné dans la rédaction et la structuration de
    cette documentation.

Mon objectif a toutefois été de comprendre ce que je construisais,
plutôt que de simplement récupérer du code tout fait. J'ai cherché à
écrire, tester et corriger les scripts par moi-même afin de progresser
réellement en automatisation.

Ce projet s'inscrit dans mon parcours en cybersécurité à **Ynov Campus
Strasbourg** : savoir automatiser la préparation d'un environnement
Linux est une compétence utile pour les travaux pratiques, les
laboratoires et les environnements de test.

## Documentation 
* [Fastfetch](https://wiki.blablalinux.be/fr/guide-personnalisation-fastfetch-linux)
* [Personnaliser zsh](https://blog.openreplay.com/fr/personnalisation-terminal-oh-my-zsh-themes-plugins/)
* [Oh my zsh](https://ohmyz.sh/)
* [Commandes nano](https://www.nano-editor.org/dist/latest/nanorc.5.html)
* [Apprendre le bash scripting](https://www.stephane-robert.info/docs/admin-serveurs/linux/exploiter/scripts/shell/)
* [Utiliser lynis](https://www.it-connect.fr/scan-de-votre-systeme-unix-avec-lynis/)

## Auteur et licence 

Ce projet est distribué sous licence MIT. Voir le fichier [LICENSE](LICENSE).

**Auteur :** [loschoe](https://github.com/loschoe)

Le projet est partagé librement sur GitHub. Vous pouvez le consulter, le
forker et l'adapter à vos besoins
