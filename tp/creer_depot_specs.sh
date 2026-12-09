#!/usr/bin/env bash
# Crée le dépôt d'exercice « specs-flux » : la base de connaissance des flux d'un service formation fictif
# (spécifications en Markdown + scripts SQL), avec 3 mois d'historique et 3 auteurs.
#
# Utilisation (Git Bash sous Windows, ou tout terminal Linux / macOS) :
#     bash creer_depot_specs.sh                 # crée ~/formation-git-10-decembre-2026/specs-flux
#     bash creer_depot_specs.sh ~/formation-git-10-decembre-2026/specs-flux
#
# - fonctionne sans Internet et sans droits administrateur ;
# - ne modifie pas votre configuration git (les auteurs sont fixés commit par commit) ;
# - les dates sont fixées : les hashs des commits sont les mêmes sur tous les postes ;
# - pour recommencer à zéro : supprimer le dossier et relancer le script.
#
# Toutes les données sont fictives.

set -euo pipefail

CIBLE="${1:-$HOME/formation-git-10-decembre-2026/specs-flux}"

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

if [ -e "$CIBLE" ] && [ -n "$(ls -A "$CIBLE" 2>/dev/null)" ]; then
    echo "Le dossier $CIBLE existe déjà et n'est pas vide : supprimez-le ou choisissez un autre nom." >&2
    exit 1
fi

mkdir -p "$CIBLE"
cd "$CIBLE"
git init -q -b main 2>/dev/null || { git init -q; git symbolic-ref HEAD refs/heads/main; }
# réglages propres à ce dépôt, pour un résultat identique quel que soit le poste
git config core.autocrlf false
git config commit.gpgsign false

# commit AUTEUR DATE MESSAGE : commite tout ce qui est modifié, avec un auteur et une date fixés
commit() {
    local auteur="$1" date="$2" message="$3"
    local nom email
    case "$auteur" in
        nadia)  nom="Nadia Benhamou";   email="nadia.benhamou@example.org" ;;
        julien) nom="Julien Carpentier"; email="julien.carpentier@example.org" ;;
        sophie) nom="Sophie Vandamme";  email="sophie.vandamme@example.org" ;;
    esac
    git add -A
    GIT_AUTHOR_NAME="$nom" GIT_AUTHOR_EMAIL="$email" GIT_AUTHOR_DATE="$date" \
    GIT_COMMITTER_NAME="$nom" GIT_COMMITTER_EMAIL="$email" GIT_COMMITTER_DATE="$date" \
        git commit -q -m "$message"
}

mkdir -p flux scripts

# ---------------------------------------------------------------- 1
cat > README.md <<'EOF'
# Base de connaissance des flux

Spécifications des flux d'échange de données du service formation avec ses partenaires
(organismes de formation, service paie, prestataire d'envoi des courriers).

- une fiche par flux, dans le dossier `flux/` ;
- les scripts SQL livrés avec les évolutions, dans `scripts/` (un fichier par script, préfixé par la date) ;
- le vocabulaire commun, dans `glossaire.md`.

Toute modification passe par une branche et une relecture.
EOF
cat > glossaire.md <<'EOF'
# Glossaire

- **Catalogue** : liste des formations proposées, avec leurs dates.
- **Inscritpion** : demande d'un salarié pour suivre une session.
- **Session** : une formation à des dates et dans un lieu donnés.
EOF
commit nadia "2026-09-07T09:12:00+02:00" "Création de la base de connaissance des flux"

# ---------------------------------------------------------------- 2
cat > flux/import-inscriptions.md <<'EOF'
# Flux : import des inscriptions

## Résumé

| Élément    | Valeur                                   |
|------------|------------------------------------------|
| Sens       | organisme de formation vers nous         |
| Format     | CSV, séparateur `;`, encodage UTF-8      |
| Fréquence  | quotidienne, dépôt avant 6 h             |
| Dépôt      | SFTP, dossier `/entrant/inscriptions/`   |

## Champs

| Champ              | Type        | Obligatoire | Exemple        |
|--------------------|-------------|-------------|----------------|
| numero_inscription | texte (12)  | oui         | IN2026004512   |
| id_stagiaire       | texte (10)  | oui         | S000187345     |
| code_session       | texte (8)   | oui         | GIT-1210       |
| date_debut         | AAAA-MM-JJ  | oui         | 2026-12-10     |
| commentaire        | texte (80)  | non         | Besoin d'un poste Windows |

## Contrôles

- le fichier est rejeté s'il est vide ;
- une ligne est rejetée si un champ obligatoire est absent ;
- les lignes rejetées sont renvoyées à l'organisme dans un fichier `rejets_AAAAMMJJ.csv`.
EOF
commit nadia "2026-09-08T14:30:00+02:00" "Spec du flux d'import des inscriptions"

# ---------------------------------------------------------------- 3
cat > flux/rappels.md <<'EOF'
# Flux : rappels aux stagiaires

## Principe

Après son inscription, le stagiaire reçoit des rappels jusqu'au début de la session
ou jusqu'à son annulation.

## Calendrier

- Délai avant premier rappel : 10 jours
- Délai entre deux rappels : 7 jours
- Nombre maximal de rappels : 4

## Canaux

1. courrier
2. e-mail, si l'adresse est connue

## Sortie

Fichier `rappels_AAAAMMJJ.csv` envoyé chaque soir au prestataire d'envoi des courriers.
EOF
commit julien "2026-09-15T10:05:00+02:00" "Spec du flux des rappels aux stagiaires"

# ---------------------------------------------------------------- 4
cat > scripts/2026-09-22_statut_attente.sql <<'EOF'
-- Ajout du statut ATTENTE : la session est complète, le stagiaire est en liste d'attente
-- et ne reçoit pas de rappels.
INSERT INTO ref_statut_inscription (code, libelle, suspend_rappels)
VALUES ('ATTENTE', 'Session complète, en liste d''attente', 1);
EOF
commit julien "2026-09-22T16:40:00+02:00" "Script SQL : ajout du statut ATTENTE"

# ---------------------------------------------------------------- 5
cat > flux/import-inscriptions.md <<'EOF'
# Flux : import des inscriptions

## Résumé

| Élément    | Valeur                                   |
|------------|------------------------------------------|
| Sens       | organisme de formation vers nous         |
| Format     | CSV, séparateur `;`, encodage UTF-8      |
| Fréquence  | quotidienne, dépôt avant 6 h             |
| Dépôt      | SFTP, dossier `/entrant/inscriptions/`   |

## Champs

| Champ              | Type        | Obligatoire | Exemple        |
|--------------------|-------------|-------------|----------------|
| numero_inscription | texte (12)  | oui         | IN2026004512   |
| id_stagiaire       | texte (10)  | oui         | S000187345     |
| code_session       | texte (8)   | oui         | GIT-1210       |
| date_debut         | AAAA-MM-JJ  | oui         | 2026-12-10     |
| commentaire        | texte (80)  | non         | Besoin d'un poste Windows |

## Contrôles

- le fichier est rejeté s'il est vide ;
- une ligne est rejetée si un champ obligatoire est absent ;
- une ligne est rejetée si la date de début est déjà passée ;
- les lignes rejetées sont renvoyées à l'organisme dans un fichier `rejets_AAAAMMJJ.csv`.
EOF
commit sophie "2026-10-01T11:20:00+02:00" "Import : rejet des sessions déjà commencées (FLUX-118)"

# ---------------------------------------------------------------- 6
cat > flux/export-presences.md <<'EOF'
# Flux : export des présences

## Résumé

| Élément    | Valeur                                   |
|------------|------------------------------------------|
| Sens       | nous vers le service paie                |
| Format     | CSV, séparateur `;`, encodage UTF-8      |
| Fréquence  | hebdomadaire, le lundi                   |

## Champs

| Champ              | Type        | Exemple        |
|--------------------|-------------|----------------|
| numero_inscription | texte (12)  | IN2026004512   |
| date_session       | AAAA-MM-JJ  | 2026-12-10     |
| present            | oui / non   | oui            |
| heures_suivies     | décimal     | 7.0            |
EOF
commit nadia "2026-10-06T09:45:00+02:00" "Spec du flux d'export des présences"

# ---------------------------------------------------------------- 7
cat > flux/rappels.md <<'EOF'
# Flux : rappels aux stagiaires

## Principe

Après son inscription, le stagiaire reçoit des rappels jusqu'au début de la session
ou jusqu'à son annulation.

## Calendrier

- Délai avant premier rappel : 15 jours
- Délai entre deux rappels : 7 jours
- Nombre maximal de rappels : 4

## Canaux

1. courrier
2. e-mail, si l'adresse est connue

## Sortie

Fichier `rappels_AAAAMMJJ.csv` envoyé chaque soir au prestataire d'envoi des courriers.
EOF
commit julien "2026-10-14T15:10:00+02:00" "Rappels : premier délai porté à 15 jours à la demande des managers (FLUX-142)"

# ---------------------------------------------------------------- 8
cat >> glossaire.md <<'EOF'
- **Stagiaire** : personne inscrite à une session.
- **Convention** : contrat signé avec l'organisme qui assure la formation.
EOF
commit sophie "2026-10-20T13:55:00+02:00" "Glossaire : stagiaire et convention"
# tag annoté : son auteur est fixé lui aussi
GIT_COMMITTER_NAME="Sophie Vandamme" GIT_COMMITTER_EMAIL="sophie.vandamme@example.org" \
GIT_COMMITTER_DATE="2026-10-20T17:00:00+02:00" \
    git tag -a livraison-2026-10 -m "Livraison d'octobre 2026"

# ---------------------------------------------------------------- 9
cat > scripts/2026-11-03_canal_sms.sql <<'EOF'
-- Nouveau canal de rappel : SMS (uniquement si le stagiaire a donné son accord).
INSERT INTO ref_canal_rappel (code, libelle, ordre)
VALUES ('SMS', 'SMS', 3);
EOF
cat > flux/rappels.md <<'EOF'
# Flux : rappels aux stagiaires

## Principe

Après son inscription, le stagiaire reçoit des rappels jusqu'au début de la session
ou jusqu'à son annulation.

## Calendrier

- Délai avant premier rappel : 15 jours
- Délai entre deux rappels : 7 jours
- Nombre maximal de rappels : 4

## Canaux

1. courrier
2. e-mail, si l'adresse est connue
3. SMS, si le stagiaire a donné son accord

## Sortie

Fichier `rappels_AAAAMMJJ.csv` envoyé chaque soir au prestataire d'envoi des courriers.
EOF
commit nadia "2026-11-03T10:30:00+01:00" "Rappels : nouveau canal SMS (FLUX-150)"

# ---------------------------------------------------------------- 10
cat >> flux/export-presences.md <<'EOF'

## Contrôles

- le fichier est rejeté si la somme des `heures_suivies` ne correspond pas au total
  annoncé dans le nom du fichier (`presences_AAAAMMJJ_<total>.csv`).
EOF
commit sophie "2026-11-12T16:05:00+01:00" "Export présences : rejet si le total des heures est incohérent (FLUX-157)"

git config --unset core.autocrlf

echo
echo "Dépôt créé dans : $(pwd)"
git log --oneline --decorate --graph
