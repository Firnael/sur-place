<img src="logo.png" alt="" width="96" align="right">

# SurPlace

Addon WoW Forever : filtre le suivi des quêtes selon la zone où vous êtes. En arrivant dans une
zone, le suivi montre les quêtes qui s'y font ; en revenant au mode manuel, vous retrouvez
exactement le suivi que vous aviez choisi. SurPlace ne touche jamais au code du suivi de
Blizzard : il ajoute et retire des quêtes suivies comme vous le feriez, donc pas de blocs qui
se chevauchent dans le suivi ni d'objet de quête bloqué en combat.

## Fonctionnalités

- **Deux modes** :
  - **Manuel** : le suivi normal, les quêtes que vous avez choisi de suivre.
  - **Faisables ici** : les quêtes rangées sous le nom de la zone dans le journal, ou dont un
    objectif ou le rendu se trouve dans la zone (grottes et bâtiments compris). Les quêtes
    échouées sont écartées.
- **Donjons et raids** : en instance, « Faisables ici » suit les quêtes de l'instance. Il est
  choisi d'office en y entrant, et reste actif à la sortie.
- **Votre suivi est respecté** : pendant un filtre, une quête suivie à la main reste suivie même
  hors de la zone, une quête retirée à la main n'est plus rajoutée. Si rien ne correspond, votre
  suivi habituel reste affiché plutôt qu'un suivi vide.
- **Quêtes à rendre en bas** (option) : les quêtes terminées descendent sous celles en cours.
- Rien ne change en combat : les changements attendent la fin du combat.
- Interface en français.

## Installation

1. Copier le dossier `SurPlace` dans `<dossier du jeu>/_forever_/Interface/AddOns/`.
2. Relancer le jeu.

Pour développer depuis le dépôt sans copie, un lien suffit (macOS) :

```sh
ln -sfn ~/git/perso/wow-addons/sur-place/SurPlace "/Applications/World of Warcraft/_forever_/Interface/AddOns/SurPlace"
```

## Commandes

| Commande | Effet |
|---|---|
| `/surplace` | Ouvre le menu |
| `/surplace manuel`, `/surplace ici` | Choisit le mode |
| `/surplace debug` | Diagnostic : écrit dans le chat chaque quête ajoutée, retirée ou déplacée, avec la raison, et l'ordre du suivi quand il change. Reste actif après un `/reload` ; la même commande l'arrête |

Le même menu s'ouvre depuis le bouton posé dans l'en-tête du suivi des quêtes et depuis les
réglages de la carte des quêtes. Un raccourci « Filtre suivant » (Échap > Options > Raccourcis >
AddOns) passe d'un mode à l'autre, utilisable à la manette.

## Développement

Lua 5.1, comme le jeu.

```sh
luacheck .                                                                       # 0 avertissement attendu
for f in SurPlace/*.lua; do luajit -b "$f" /dev/null || echo "SYNTAX $f"; done  # syntaxe Lua 5.1
```

## Licence

MIT, voir [LICENSE](LICENSE).
