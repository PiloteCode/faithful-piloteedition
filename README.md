# Faithful PiloteEdition

<p align="center">
  <img src="classic/pack.png" width="128" alt="Logo de la version Classic">
  &nbsp;&nbsp;
  <img src="mine/pack.png" width="128" alt="Logo de la version Mine">
  &nbsp;&nbsp;
  <img src="mine-darker/pack.png" width="128" alt="Logo de la version Mine Darker Edition">
</p>

Pack de textures pour Paladium (Minecraft 1.7.10), en trois versions :

| Version | Ce que ça change |
| --- | --- |
| **Classic** | Un contour coloré d'un pixel sur tous les minerais. Rien d'autre. |
| **Mine** | Classic + minerais légèrement éclaircis + blocs d'environnement très assombris, pour que les minerais ressortent. Les particules d'ambiance et la brume lumineuse de la dimension minage sont gardées mais très atténuées, et l'eau toxique verte est assombrie et moins opaque. Les géodes sont colorées selon leur rareté (vert, bleu, violet, rouge) et agrandies à la taille d'un bloc. |
| **Mine Darker Edition** | Comme Mine, avec les blocs d'environnement encore plus sombres. |

Dans les trois versions, les cœurs restent rouges sous l'effet Wither, avec une petite tête de Wither dessus à la place des cœurs noirs.

Ce ne sont que des textures : aucun bloc rendu transparent, aucun x-ray.

> [!WARNING]
> **Pack non officiel : il n'a pas été validé par le staff de Paladium.** Utilisation à vos risques (*use at your own risk*).

## Installation

1. Télécharger le `.zip` voulu dans la [dernière release](../../releases/latest).
2. Le déposer dans `.paladium/resourcepacks`.
3. L'activer dans le jeu. Le pack est autonome : il contient déjà les textures du pack officiel de Paladium, pas besoin d'en activer un autre.
4. Pour les versions Mine et Mine Darker Edition, relancer le jeu une fois le pack activé : la réduction de la brume lumineuse, l'eau toxique et la taille des géodes ne sont prises en compte qu'au lancement.

### Si le jeu retire tous les packs après la sélection

Au premier changement de resource pack d'une session, il arrive que le jeu désactive tous les packs. Il suffit de le re-sélectionner une deuxième fois. Une fois activé, le pack reste actif aux lancements suivants.

## Contenu du dépôt

| Dossier | Contenu |
| --- | --- |
| `classic/` | Les fichiers de la version Classic, tels qu'ils sont dans le zip. |
| `mine/` | Les fichiers de la version Mine, tels qu'ils sont dans le zip. |
| `mine-darker/` | Les fichiers de la version Mine Darker Edition, tels qu'ils sont dans le zip. |

Le numéro de version est dans `VERSION` (format `majeur.mineur.patch`) et dans la description de chaque pack.

## Crédits

Basé sur le pack officiel de Paladium (crédits dans `credits.txt` de chaque pack). Modifications : PiloteCode. Géodes colorées : pack « colored_geode » (Code créateur Tytouine).
