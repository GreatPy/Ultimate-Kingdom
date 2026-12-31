# Ultimate Kingdome

Prototype du jeu, jouable à 2 sur le même écran, contre un bot, ou en ligne avec un lien.

- `public/index.html` : le jeu. Il vient du prototype (artefact Claude) ; ne pas le modifier à la main, mais le remplacer avec `python3 tools/importer.py prototype.html`.
- `public/backend.js` : branchement du mode en ligne sur Supabase.
- `public/config.js` : adresse et clé publique du projet Supabase.
- `public/vendor/supabase.js` : bibliothèque Supabase.
- `supabase/schema.sql` : table et fonctions, à exécuter une fois.

## Partie en ligne

Le créateur joue bleu et envoie le lien ou le code. Le premier arrivé joue rouge. Chaque place est gardée dans le navigateur : recharger la page reprend la partie. Une partie sans activité depuis 60 jours est supprimée.

Le joueur qui a la main applique les règles sur son écran et envoie l'état complet de la partie. L'interface cache les informations secrètes (tuiles, mises, mercenaires), mais elles transitent dans l'état : un joueur qui fouille dans les outils du navigateur peut les lire.

## Hébergement

Cloudflare (Workers), connecté à ce dépôt : chaque modification poussée sur `main` est mise en ligne. Aucune étape de build.
