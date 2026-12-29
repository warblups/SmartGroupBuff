# Guide d'utilisation de SmartGroupBuff

Ce guide explique la fenêtre, les clics, l'ouverture automatique et toutes les options. Pour l'installation, voir le [README](README.md#installation).

## Sommaire

1. [La fenêtre](#1-la-fenêtre)
2. [Lancer un buff](#2-lancer-un-buff)
3. [Ouverture et fermeture automatiques](#3-ouverture-et-fermeture-automatiques)
4. [Les options](#4-les-options)
5. [Paladin : les bénédictions](#5-paladin--les-bénédictions)
6. [Cas particuliers](#6-cas-particuliers)
7. [Questions fréquentes](#7-questions-fréquentes)

---

## 1. La fenêtre

```
┌─ Buffs ─────────────────── 3/6 [Tous] ⚙ ✕ ─┐
│ ▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ │  ← progression du groupe
│ Elrandor    [MdF] [Epi]                      │
│ Kaelys      [MdF] [Epi]                      │  ← une ligne par membre
│ Prêtou      [MdF] [Epi]                      │
│ [▣] Marque du fauve -> Prêtou   [Joueur suiv.] │  ← prochain buff
└──────────────────────────────────────────────┘
```

- **En haut** : le compteur (buffs en place / buffs à avoir), le bouton **Tous / Manquants**, l'engrenage des **options** et la croix pour fermer.
- **La barre verte** montre la progression du groupe.
- **Une ligne par membre**, nom à la couleur de sa classe. Le nom est grisé si le joueur est mort, déconnecté ou hors de portée.
- **Une icône par buff** que vous savez lancer et qui sert à sa classe. Un mage ne verra jamais Puissance, par exemple.

### Lire une icône

| Aspect | Signification |
|---|---|
| Bordure **rouge** | Buff manquant : à appliquer |
| Bordure **jaune** + temps | Buff bientôt fini : à renouveler |
| Icône **pâle** + temps vert | Buff actif |
| Icône **teintée de rouge** | Joueur hors de portée |
| Icône **grise** | Option (bénédictions de paladin, voir plus bas), ou joueur mort / déconnecté |
| **?** | État inconnu : le jeu masque temporairement les auras |

Survolez une icône pour voir le détail : nom du sort, état, temps restant, sort lancé au clic gauche et au clic droit.

### Déplacer et redimensionner

- **Déplacer** : cliquez-glissez la fenêtre (hors combat).
- **Élargir** : tirez le coin en bas à droite. Les icônes grandissent avec la largeur.
- **Taille globale** : réglage *Taille de la fenêtre* dans les options.
- **Verrouiller** : case dans les options, ou `/sgb lock`.
- **Perdue hors de l'écran ?** `/sgb reset`.

## 2. Lancer un buff

- **Clic gauche sur une icône** : lance la version individuelle du sort sur ce joueur.
- **Clic droit** : lance la version de groupe si vous la connaissez (Don du fauve, Prière de robustesse, Illumination des arcanes, bénédictions supérieures…). Elle coûte un composant, comme d'habitude.
- **Bouton en bas à gauche** : lance le **prochain buff manquant** du groupe. L'addon choisit en priorité un joueur à portée. Cliquez plusieurs fois de suite pour buffer tout le groupe.
- **Joueur suivant** : passe au membre suivant si vous ne voulez pas buffer celui proposé maintenant.
- **Version de groupe automatique** : quand au moins 3 joueurs (réglage « Version de groupe dès », ou `/sgb groupe 3`) à portée ont besoin du même buff, le bouton lance la version de groupe sur le joueur proposé. Le texte devient par exemple « Don du fauve -> Kaelys +3 (groupe) ». La portée suit les règles du jeu : Don du fauve, Prière de robustesse et Illumination des arcanes touchent le **groupe** (sous-groupe en raid) de la cible, une bénédiction supérieure touche **tous les joueurs de la classe** de la cible. Sans composant, la version individuelle est proposée.
- **Raccourci clavier** : dans **Options > Raccourcis > AddOns > SmartGroupBuff**, assignez une touche à « Lancer le prochain buff manquant ». Chaque appui lance le même sort que le bouton en bas à gauche, **même quand la fenêtre est fermée**. Un second raccourci lance la version de groupe. En macro : `/click SmartGroupBuffKeyButton LeftButton 1`. En combat, le sort proposé reste celui d'avant le combat (règle du jeu).
- **Composants** : l'infobulle indique le stock (en rouge à 5 ou moins). Un message prévient quand un composant s'épuise ; sans composant, le clic est annulé avec « Plus de composant : … ».

Avant chaque clic (hors combat), l'addon vérifie que le joueur est toujours dans le groupe, vivant, connecté, et qu'il a encore besoin du buff. Sinon, le clic est annulé et un message orange explique pourquoi (par exemple « Marque du fauve déjà actif sur Elrandor »).

Le résultat s'affiche dans le chat, avec le rang réellement lancé :

```
SGB OK Marque du fauve (Rang 4) -> Kaelys
SGB Échec Marque du fauve -> Prêtou
```

Les erreurs du jeu (hors de portée, pas assez de mana…) s'affichent comme d'habitude au centre de l'écran.

## 3. Ouverture et fermeture automatiques

- La fenêtre **s'ouvre toute seule** dès qu'un joueur n'a pas un de vos buffs, ou qu'un buff passe **sous le seuil** de temps restant (5 minutes par défaut).
- Un **son** et un **message à l'écran** vous préviennent (au plus une fois toutes les 30 secondes).
- Elle **se referme** 2 secondes après que tout le monde est buffé.
- Si vous l'ouvrez vous-même avec `/sgb`, elle reste ouverte jusqu'à ce que vous la fermiez.
- Si vous la fermez avec la croix, elle reviendra au prochain buff à appliquer.
- **En monture et en vol** (taxi), elle ne s'ouvre pas et se referme si elle s'était ouverte toute seule ; elle revient, sans son, quand vous mettez pied à terre. Même chose **en ville ou à l'auberge** si vous cochez l'option. Une fenêtre ouverte à la main reste ouverte, et le raccourci clavier marche toujours.

**Le seuil** se règle dans les options ou avec `/sgb seuil 3` (en minutes). Pour les buffs courts, il est automatiquement limité au tiers de leur durée : une bénédiction de 5 minutes est signalée à environ 1 min 40, sinon elle serait toujours « à renouveler ».

Par défaut, l'addon ne s'occupe de rien quand vous êtes seul. Pour suivre aussi vos propres buffs hors groupe : `/sgb solo`.

## 4. Les options

Ouvrez-les avec l'**engrenage** de la fenêtre, `/sgb config`, ou le menu du jeu **Options > AddOns > SmartGroupBuff**.

### Onglet Général

Chaque fonction peut être désactivée : si quelque chose vous gêne, décochez-le.

**Fenêtre**

| Réglage | Effet |
|---|---|
| Afficher seulement les buffs à appliquer | Masque les buffs déjà en place et les options grises : fenêtre plus compacte |
| Activer aussi en solo | Suit vos propres buffs hors groupe |
| Afficher les familiers | Familiers de chasseur et de démoniste, sous leur maître (`/sgb familiers`) |
| Temps restant sur les icônes | Le compte à rebours sous chaque icône |
| Teinte rouge hors de portée | Icônes rougies et noms grisés quand un joueur est trop loin |
| Barre de progression | La barre verte et le compteur « 3/8 » en haut |
| Barre « prochain buff » en bas | Le bouton « prochain buff » et « Joueur suivant ». Le raccourci clavier marche même barre masquée |
| Infobulles sur les icônes | Détails au survol |
| Verrouiller la position de la fenêtre | Empêche de la déplacer ou de l'élargir par erreur |
| Afficher le bouton de la minimap | `/sgb minimap` |

**Messages dans le chat**

| Réglage | Effet |
|---|---|
| Résultat des sorts dans le chat | Messages « OK » / « Échec » |
| Expliquer les clics annulés | Messages orange du type « Marque du fauve déjà actif sur X » (la vérification a lieu quand même) |
| Avertir quand un composant s'épuise | Message quand il reste peu de composants |
| Message à la connexion | La ligne « v0.7.0 chargé… » |

**Ouverture automatique**

| Réglage | Effet |
|---|---|
| Ouvrir la fenêtre automatiquement / Fermer quand tout est buffé | Voir la [section 3](#3-ouverture-et-fermeture-automatiques) |
| Son / Message à l'écran | Notifications à l'ouverture automatique |
| Pas d'ouverture automatique en monture / ni en vol / ni en ville ou à l'auberge | Idem |

**Réglages chiffrés**

| Réglage | Effet |
|---|---|
| Renouveler sous | Le seuil de temps restant, de minute en minute |
| Version de groupe dès | Nombre de joueurs à portée à partir duquel « prochain buff » lance la version de groupe (0 = jamais) |
| Alerte composants à | Nombre de composants sous lequel l'alerte se déclenche (0 = seulement quand il n'y en a plus) |
| Taille de la fenêtre | Échelle de 60 % à 160 % |
| Recentrer la fenêtre | Remet la fenêtre au centre |

Le raccourci clavier, lui, n'est actif que si vous lui assignez une touche.

### Onglet Buffs

Une ligne par buff que votre personnage connaît :

- **Case Actif** : surveiller ou non ce buff.
- **Flèches ^ / v** : **ordre de priorité**. Il décide de l'ordre des icônes, de l'ordre du bouton « prochain buff », et, pour les bénédictions, de celle qui compte pour chaque classe.
- **Rang (clic gauche)** :
  - **Max** : le rang le plus haut (par défaut) ;
  - **Auto (niveau)** : le rang le plus haut que le niveau de la cible permet (règle classique : niveau du sort ≤ niveau de la cible + 10). Pratique pour buffer des joueurs de bas niveau ;
  - **Rang N** : toujours ce rang (économise du mana).
  - Le clic droit (version de groupe) lance toujours le rang le plus haut.
- **Boutons de classe** (Gu, Pa, Ch, Vo, Pr, Sh, Ma, Dé, Dr, Fa = familiers) : les classes qui reçoivent ce buff. Coloré = la classe le reçoit, gris = ignorée. Survolez un bouton pour voir le nom de la classe.

Valeurs par défaut des classes : Intelligence des arcanes et Esprit divin pour les classes à mana, Puissance pour les guerriers et les voleurs, Sagesse pour les classes à mana, Cri de guerre pour les classes au corps à corps, les autres buffs pour tout le monde.

## 5. Paladin : les bénédictions

Un paladin ne peut garder qu'**une seule de ses bénédictions** sur un même joueur : en lancer une autre remplace la précédente. L'addon en tient compte :

- **Toutes vos bénédictions** utiles à la classe du joueur s'affichent sur sa ligne.
- **Une seule compte** : la vôtre si vous en avez déjà mis une, sinon la première de votre liste de priorité que le joueur n'a pas encore. Elle s'affiche normalement (rouge si elle manque).
- **Les autres sont des options grises** : elles ne bloquent ni la progression ni la fermeture automatique. Cliquer dessus lance cette bénédiction **à la place** de la vôtre (la bulle d'aide le rappelle).
- **Bénédiction d'un autre paladin** : elle s'affiche comme active mais ne compte pas pour vous ; l'addon vous propose alors une bénédiction **différente**, pour vous compléter.

Exemple avec Puissance, Sagesse et Rois connus, ordre par défaut :

| Joueur | Affichage |
|---|---|
| Guerrier sans bénédiction | Puissance en rouge, Rois en option grise |
| Guerrier avec **votre** Rois | Rois actif (compte), Puissance en option |
| Prêtre avec la Sagesse d'un autre paladin | Sagesse active (de l'autre), Rois à appliquer |

Pour changer la bénédiction par défaut d'une classe, utilisez l'**ordre** et les **boutons de classe** dans les options. Par exemple, montez Rois en tête pour la donner à tout le monde.

La même logique s'applique à **Amplification / Atténuation de la magie** (mage).

## 6. Cas particuliers

- **Combat** : le jeu interdit aux addons de modifier les boutons de sort en combat. La fenêtre continue d'afficher les états et les temps, mais l'ajout de membres, l'ouverture, la fermeture et la taille attendent la fin du combat. Les clics restent possibles sur les icônes déjà affichées.
- **Familiers** : ils apparaissent sous leur maître, précédés de « > ». Sur Forever, le jeu refuse les buffs de classe sur les familiers (« Cible incorrecte », c'est voulu par Blizzard) : seule **Épines** passe encore, c'est donc le seul buff proposé pour eux. Un familier n'apparaît que si vous connaissez Épines.
- **Raid** : tous les membres du raid sont listés. Le Cri de guerre n'est proposé que pour **votre** sous-groupe.
- **Buffs sans cible** (Cri de guerre) : un clic sur n'importe quelle icône lance le sort, qui touche tout votre groupe.
- **Plusieurs rangs** : un buff est reconnu quel que soit son rang et quel que soit le joueur qui l'a posé.

## 7. Questions fréquentes

**L'addon n'apparaît pas dans la liste des addons.**
Vérifiez le chemin : `World of Warcraft\_forever_\Interface\AddOns\SmartGroupBuff\SmartGroupBuff.toc`. Un dossier en trop (`SmartGroupBuff-main\SmartGroupBuff\`) empêche le chargement. Redémarrez complètement le jeu après l'installation.

**La fenêtre ne s'ouvre pas.**
Êtes-vous groupé ? Hors groupe, activez `/sgb solo`. Vérifiez aussi que l'ouverture automatique est active (`/sgb popup`) et que votre personnage connaît au moins un buff suivi (`/sgb buff`). `/sgb` ouvre la fenêtre à la main.

**Un buff n'apparaît pas pour un joueur.**
Sa classe est peut-être désactivée pour ce buff, ou le buff est désactivé : regardez les options. Les buffs situationnels (Gardien de peur, Respiration interminable…) sont désactivés par défaut.

**Le clic ne fait rien / message « déjà actif ».**
Le joueur a déjà le buff, ou il n'est plus dans le groupe, mort ou déconnecté : le clic est annulé volontairement. En combat, rien ne bloque le clic, mais le jeu peut refuser le sort (portée, mana…).

**Le rang fixe ne fonctionne pas.**
Repassez le rang sur *Max* dans les options et signalez-le dans une [issue](../../issues) : la syntaxe des rangs fixes est encore en test sur Forever.

**Je veux signaler un bug.**
Ouvrez une [issue](../../issues) avec votre classe, la situation et le message d'erreur complet (`/console scriptErrors 1` pour afficher les erreurs Lua).
