#!/usr/bin/env bash
# Plan B du TP collaboratif, sans GitHub ni Internet.
#
# Crée un « serveur » git (dépôt nu) rempli avec le contenu de depot_commun/,
# puis deux copies de travail qui jouent deux postes différents.
#
# Utilisation (Git Bash sous Windows, ou tout terminal Linux / macOS),
# depuis le dossier qui contient ce script :
#
#   bash creer_depot_partage.sh ~/formation-git-10-decembre-2026/collab
#       -> ~/formation-git-10-decembre-2026/collab/base-flux.git   (le serveur)
#       -> ~/formation-git-10-decembre-2026/collab/poste-A          (copie de travail de la personne A)
#       -> ~/formation-git-10-decembre-2026/collab/poste-B          (copie de travail de la personne B)
#
#   bash creer_depot_partage.sh //serveur/partage/formation-git --serveur-seul
#       -> uniquement //serveur/partage/formation-git/base-flux.git, que chaque
#          participant clone ensuite : git clone //serveur/partage/formation-git/base-flux.git
#
# Ne modifie pas votre configuration git globale.

set -euo pipefail

DOSSIER="${1:-$HOME/formation-git-10-decembre-2026/collab}"
MODE="${2:-}"

# refuse de créer le dépôt d'exercice à l'intérieur d'un autre dépôt Git
# (par exemple dans le dossier du cours cloné) : on aurait un dépôt dans un dépôt
verifier_hors_depot() {
    local parent
    parent="$(dirname "$1")"
    mkdir -p "$parent"
    if git -C "$parent" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        echo "$1 serait dans le dépôt Git $(git -C "$parent" rev-parse --show-toplevel)." >&2
        echo "Choisissez un dossier en dehors, par exemple dans ~/formation-git-10-decembre-2026/." >&2
        exit 1
    fi
}
verifier_hors_depot "$DOSSIER"
ICI="$(cd "$(dirname "$0")" && pwd)"
SOURCE="$ICI/depot_commun"

if [ ! -d "$SOURCE" ]; then
    echo "Dossier $SOURCE introuvable : lancez le script depuis le dossier tp/ des supports." >&2
    exit 1
fi
if [ -e "$DOSSIER/base-flux.git" ]; then
    echo "$DOSSIER/base-flux.git existe déjà : supprimez-le ou choisissez un autre dossier." >&2
    exit 1
fi

mkdir -p "$DOSSIER"
TEMP="$(mktemp -d)"

# 1. un premier commit avec le contenu de départ
cp -R "$SOURCE"/. "$TEMP"/
(
    cd "$TEMP"
    git init -q -b main 2>/dev/null || { git init -q; git symbolic-ref HEAD refs/heads/main; }
    git config core.autocrlf false
    git add -A
    GIT_AUTHOR_NAME="Formateur" GIT_AUTHOR_EMAIL="formateur@example.org" \
    GIT_COMMITTER_NAME="Formateur" GIT_COMMITTER_EMAIL="formateur@example.org" \
    GIT_AUTHOR_DATE="2026-12-01T09:00:00+01:00" GIT_COMMITTER_DATE="2026-12-01T09:00:00+01:00" \
        git commit -q -m "Contenu de départ de la base de connaissance"
)

# 2. le serveur : un dépôt nu (sans copie de travail), qui reçoit les push
git clone -q --bare "$TEMP" "$DOSSIER/base-flux.git"
rm -rf "$TEMP"
echo "Serveur créé : $DOSSIER/base-flux.git"

if [ "$MODE" = "--serveur-seul" ]; then
    echo "Chaque participant lance : git clone $DOSSIER/base-flux.git"
    exit 0
fi

# 3. deux postes, chacun avec sa propre identité (réglage local, pas --global)
for poste in A B; do
    git clone -q "$DOSSIER/base-flux.git" "$DOSSIER/poste-$poste"
    if [ "$poste" = A ]; then nom="Camille Lefort"; email="camille.lefort@example.org"
    else                      nom="Karim Benali";   email="karim.benali@example.org"; fi
    git -C "$DOSSIER/poste-$poste" config user.name "$nom"
    git -C "$DOSSIER/poste-$poste" config user.email "$email"
    git -C "$DOSSIER/poste-$poste" config pull.rebase false
    echo "Poste $poste ($nom) : $DOSSIER/poste-$poste"
done

echo
echo "Ouvrez un terminal (ou une fenêtre VS Code) par poste :"
echo "  cd $DOSSIER/poste-A    puis    code ."
echo "  cd $DOSSIER/poste-B    puis    code ."
