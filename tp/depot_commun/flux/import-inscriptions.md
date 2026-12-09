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

## Contrôles

- le fichier est rejeté s'il est vide ;
- une ligne est rejetée si un champ obligatoire est absent ou si la date de début est déjà passée.

## Contacts

- Responsable du flux : Nadia Benhamou
