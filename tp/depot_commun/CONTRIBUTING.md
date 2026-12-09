# Règles du dépôt

1. Personne ne pousse directement sur `main` : on travaille sur une branche.
2. Nom de branche : `flux/<prenom>-<sujet>`, par exemple `flux/camille-attestations`.
3. Un commit = une modification cohérente, avec un message qui dit **pourquoi**.
   Si la modification vient d'un ticket, on met sa référence : `Rappels : délai à 15 jours (FLUX-142)`.
4. Toute modification passe par une demande de fusion (*merge request* sur GitLab, *pull request* sur GitHub),
   relue et approuvée par une autre personne.
5. Le relecteur vérifie : le fond (est-ce juste ?), la forme (le modèle est-il respecté ?),
   et qu'aucune donnée réelle ou secrète n'a été ajoutée.
6. Avant de commencer une nouvelle modification : `git switch main` puis `git pull`.
