#!/usr/bin/env bash
# Crée le dépôt d'entraînement du TP « J'ai cassé mon dépôt, je répare ».
#
# Usage (Linux, macOS ou « Git Bash » sous Windows) :
#     bash creer_depot_reparer.sh            # crée ~/formation-git-10-decembre-2026/tp-reparer
#     bash creer_depot_reparer.sh DOSSIER
#
# Il crée :
#     - DOSSIER/distant.git : un dépôt nu qui joue le rôle du serveur
#     - DOSSIER/depot       : votre copie de travail, avec des « accidents »
#
# Ne modifie pas votre configuration git : l'identité et les dates des commits
# du scénario sont passées par variables d'environnement.

set -euo pipefail

CIBLE="${1:-$HOME/formation-git-10-decembre-2026/tp-reparer}"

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
verifier_hors_depot "$CIBLE"

if [ -d "$CIBLE" ] && [ -n "$(ls -A "$CIBLE")" ]; then
    echo "Le dossier $CIBLE n'est pas vide : choisissez un autre dossier."
    exit 1
fi
mkdir -p "$CIBLE"
RACINE="$(cd "$CIBLE" && pwd)"
DISTANT="$RACINE/distant.git"
DEPOT="$RACINE/depot"

export GIT_AUTHOR_NAME="Camille Martin" GIT_AUTHOR_EMAIL="camille.martin@exemple.fr"
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"

MINUTES=0
g() {
    # chaque appel à git avance l'horloge de 7 minutes (dates fixes => hashs identiques)
    local date
    date=$(printf "2026-11-02 %02d:%02d:00 +0100" $((9 + MINUTES / 60)) $((MINUTES % 60)))
    MINUTES=$((MINUTES + 7))
    GIT_AUTHOR_DATE="$date" GIT_COMMITTER_DATE="$date" \
        git -c commit.gpgsign=false -c tag.gpgsign=false "$@" > /dev/null
}

lignes() { printf '%s\n' "$@"; }

commit() { # commit MESSAGE FICHIER CONTENU
    mkdir -p "$(dirname "$2")"
    printf '%s\n' "$3" > "$2"
    g add "$2"
    g commit -q -m "$1"
}

README='# Simulateur de durée d'"'"'assurance

Petit outil interne qui estime le nombre de trimestres validés
à partir des périodes d'"'"'activité d'"'"'un assuré.

## Utilisation

    python src/calcul.py'

CALCUL='"""Calcul de la durée d'"'"'assurance d'"'"'un assuré."""

JOURS_PAR_TRIMESTRE = 90


def duree_en_jours(debut, fin):
    """Nombre de jours entre deux dates (objets datetime.date)."""
    return (fin - debut).days'

CONFIG='[cotisation]
taux = 6.90
annee = 2026'

GUIDE='# Guide utilisateur

1. Saisir la date de début et la date de fin de chaque période.
2. Lancer le calcul.
3. Vérifier le nombre de trimestres affiché.'

g init -q --bare -b main "$DISTANT"
mkdir "$DEPOT"
cd "$DEPOT"
g init -q -b main
g remote add origin "$DISTANT"

commit "Initialisation du projet" README.md "$(lignes "$README")"
commit "Ajout de la fonction duree_en_jours" src/calcul.py "$(lignes "$CALCUL")"
commit "Ajout du fichier de configuration" config.ini "$(lignes "$CONFIG")"
commit "Taux de cotisation nul pour les tests" config.ini "$(lignes "${CONFIG/6.90/0.00}")"
commit "Ajout du guide utilisateur" docs/guide.md "$(lignes "$GUIDE")"
g push -q -u origin main 2> /dev/null

# Accident : un reset --hard de trop fait « disparaître » un commit
commit "Ajout du calcul des trimestres" src/calcul.py "$(lignes "$CALCUL" "" "" \
    'def trimestres_valides(debut, fin):' \
    '    """Estimation simplifiée : 1 trimestre par tranche de 90 jours, 4 par an au maximum."""' \
    '    annees = fin.year - debut.year + 1' \
    '    return min(duree_en_jours(debut, fin) // JOURS_PAR_TRIMESTRE, 4 * annees)')"
g reset -q --hard HEAD~1

# Branche de fonctionnalité, avec une faute de frappe dans le message
g switch -q -c export-csv
commit "Ajuot de l'exprot CSV" src/export.py "$(lignes '"""Export des résultats au format CSV."""' "" "import csv" "" "" \
    'def exporter(lignes, chemin):' \
    '    with open(chemin, "w", newline="", encoding="utf-8") as fichier:' \
    '        csv.writer(fichier, delimiter=";").writerows(lignes)')"
g switch -q main

# Accident : ce commit aurait dû être fait sur export-csv
commit "Documentation de l'export CSV" docs/guide.md "$(lignes "$GUIDE" "" "## Export CSV" "" \
    "Le résultat peut être exporté au format CSV (séparateur point-virgule)" \
    "pour être ouvert dans un tableur.")"

# Accidents dans le répertoire de travail et l'index
lignes '"""Calcul de la durée d'"'"'assurance d'"'"'un assuré."""' "" \
    "JOURS_PAR_TRIMESTRE = 9fffffffffffffffffffffffffffff0" "" "" \
    "def duree_en_jours(debut, fin):" > src/calcul.py
lignes "$README" "" "## Contact" "" "Équipe outils internes, bureau 214." \
    "TODO : ajouter l'adresse de la boîte fonctionnelle" > README.md
lignes "Notes personnelles, à ne pas partager !" \
    "Compte de la base de recette : cmartin / Recette-2026" > notes_perso.txt
g add notes_perso.txt

echo "Dépôt d'entraînement créé dans : $DEPOT"
echo "Dépôt distant (nu)            : $DISTANT"
echo "Commencez par : cd \"$DEPOT\" puis git status"
