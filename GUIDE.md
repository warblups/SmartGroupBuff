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

Les pages sont dans le **menu à gauche**. Chaque fonction peut être désactivée : si quelque chose vous gêne, décochez-le. Survolez une option pour voir ce qu'elle fait.

### Page Général

| Réglage | Effet |
|---|---|
| Afficher seulement les buffs à appliquer | Masque les buffs déjà en place et les options grises : fenêtre plus compacte |
| Activer aussi en solo | Suit vos propres buffs hors groupe |
| Afficher les familiers | Familiers de chasseur et de démoniste, sous leur maître (`/sgb familiers`) |
| Verrouiller la position de la fenêtre | Empêche de la déplacer ou de l'élargir par erreur |
| Afficher le bouton de la minimap | `/sgb minimap` |
| Taille de la fenêtre | Échelle de 60 % à 160 % |
| Recentrer la fenêtre | Remet la fenêtre au centre |

### Page Affichage

| Réglage | Effet |
|---|---|
| Temps restant sur les icônes | Le compte à rebours sous chaque icône |
| Teinte rouge hors de portée | Icônes rougies et noms grisés quand un joueur est trop loin |
| Infobulles sur les icônes | Détails au survol |
| Icône de classe devant les noms | Le petit emblème rond de la classe avant chaque nom |
| Buffs des autres classes du groupe (lecture seule) | Robustesse, Intelligence des arcanes, Marque du fauve… qu'une autre classe du groupe peut lancer et pas vous : icône grisée, bord bleu s'il manque. Un clic écrit dans le chat de groupe qui ne l'a pas (au plus une fois toutes les 15 s). Ces icônes n'ouvrent jamais la fenêtre et ne comptent pas dans la progression (`/sgb autres`) |
| Barre de progression | La barre et le compteur « 3/8 » en haut ; elle passe du rouge au jaune puis au vert |
| Barre « prochain buff » en bas | Le bouton « prochain buff » et « Joueur suivant ». Le raccourci clavier marche même barre masquée |
| Halo animé sur le bouton « prochain buff » | Le bouton du bas pulse doucement tant qu'il reste un buff à lancer |

### Page Ouverture automatique

| Réglage | Effet |
|---|---|
| Ouvrir la fenêtre automatiquement / Fermer quand tout est buffé | Voir la [section 3](#3-ouverture-et-fermeture-automatiques) |
| Renouveler sous | Le seuil de temps restant, de minute en minute |
| Son / Message à l'écran | Notifications à l'ouverture automatique |
| Pas d'ouverture automatique en monture / ni en vol / ni en ville ou à l'auberge | Idem |

### Page Sorts et raccourci

| Réglage | Effet |
|---|---|
| Touche actuelle | La touche assignée au « prochain buff ». Le raccourci n'est actif que si vous lui assignez une touche (Options > Raccourcis > AddOns) |
| Version de groupe dès | Nombre de joueurs à portée à partir duquel « prochain buff » lance la version de groupe (0 = jamais) |
| Résurrection des morts au clic | Un membre mort affiche votre sort de résurrection à la place de ses buffs (`/sgb rez`) |
| Avertir quand un composant s'épuise | Message quand il reste peu de composants |
| Alerte composants à | Nombre de composants sous lequel l'alerte se déclenche (0 = seulement quand il n'y en a plus) |

### Page Messages dans le chat

| Réglage | Effet |
|---|---|
| Résultat des sorts dans le chat | Messages « OK » / « Échec » |
| Expliquer les clics annulés | Messages orange du type « Marque du fauve déjà actif sur X » (la vérification a lieu quand même) |
| Message à la connexion | La ligne « v0.8.0 chargé… » |

### Page Buffs

Une ligne par buff que votre personnage connaît :

- **Case Actif** : surveiller ou non ce buff.
- **Flèches ^ / v** : **ordre de priorité**. Il décide de l'ordre des icônes et de l'ordre du bouton « prochain buff ». Pour les bénédictions, celle qui compte se règle dans la page **Bénédictions**.
- **Rang (clic gauche)** :
  - **Max** : le rang le plus haut (par défaut) ;
  - **Auto (niveau)** : le rang le plus haut que le niveau de la cible permet (règle classique : niveau du sort ≤ niveau de la cible + 10). Pratique pour buffer des joueurs de bas niveau ;
  - **Rang N** : toujours ce rang (économise du mana).
  - Le clic droit (version de groupe) lance toujours le rang le plus haut.
- **Boutons de classe** (Gu, Pa, Ch, Vo, Pr, Sh, Ma, Dé, Dr, Fa = familiers) : les classes qui reçoivent ce buff. Coloré = la classe le reçoit, gris = ignorée. Survolez un bouton pour voir le nom de la classe.

Valeurs par défaut des classes : Intelligence des arcanes et Esprit divin pour les classes à mana, Cri de guerre pour les classes au corps à corps, les bénédictions et les autres buffs pour tout le monde.

### Page Profils

Un **profil** est un jeu de réglages partagé entre vos personnages (sur tout le compte). Sans profil, chaque personnage a ses propres réglages, comme avant.

| Réglage | Effet |
|---|---|
| Profil utilisé | Clic gauche : profil suivant, clic droit : précédent, jusqu'à « réglages propres à ce personnage ». Le changement est immédiat |
| Nouveau profil | Tapez un nom puis **Créer** (ou Entrée) : le profil reprend les réglages actuels et devient celui du personnage |
| Copier dans ce personnage | Le personnage quitte le profil et en garde une copie comme réglages propres (pour les modifier sans toucher aux autres) |
| Supprimer le profil | Deux clics pour confirmer. Les personnages qui l'utilisaient reprennent leurs réglages propres |

Tout ce qui se règle dans les options est partagé par le profil (cases, seuils, buffs, ordre, rangs, bénédictions). Restent propres à chaque personnage : la **position et la largeur de la fenêtre**, le **bouton de minimap** (sa position) et le journal de débogage. Les buffs sont rangés par sort : un profil commun au druide et au démoniste garde les réglages de chacun sans mélange.

En commande : `/sgb profil` (liste), `/sgb profil Principal` (utilise le profil, ou le crée à partir des réglages actuels s'il n'existe pas), `/sgb profil -` (réglages propres au personnage).

## 5. Paladin : les bénédictions

Un paladin ne peut garder qu'**une seule de ses bénédictions** sur un même joueur : en lancer une autre remplace la précédente. L'addon en tient compte :

- **Toutes vos bénédictions** s'affichent sur la ligne de chaque joueur, quelle que soit sa classe.
- **Une seule compte** : celle que vous avez déjà mise si c'est le cas (même si ce n'est pas la préférée : votre choix est respecté), sinon la **bénédiction préférée de sa classe**. Elle s'affiche normalement (rouge si elle manque), c'est elle que lancent le bouton et la touche « prochain buff ».
- **Les autres sont des options grises** : elles ne bloquent ni la progression ni la fermeture automatique. Cliquer dessus lance cette bénédiction **à la place** de la vôtre, et c'est alors elle qui compte.
- **Bénédiction d'un autre paladin** : elle n'est **pas proposée** (vous ne pouvez pas la remplacer utilement) ; l'addon vous propose une bénédiction **différente**, pour compléter. Si le joueur a déjà toutes vos bénédictions d'autres paladins, rien n'est affiché pour lui.
- **Coordination entre paladins** : si un autre paladin du groupe utilise aussi SmartGroupBuff (0.10.0 ou plus), les deux addons se parlent (messages d'addon invisibles) et se **partagent les bénédictions par classe**, avant même qu'elles soient posées : jamais deux fois la même sur une classe. Chacun ne voit que ce qui lui revient ; les bénédictions confiées à l'autre disparaissent de votre fenêtre. Les préférences de chacun sont respectées, et le paladin qui connaît **le moins** de bénédictions choisit en premier (un paladin bas niveau qui n'a que Puissance la garde là où elle sert). Un message « Bénédictions réparties avec Untel » s'affiche dans le chat, et la page Bénédictions montre la répartition.

### Page Bénédictions (options)

| Réglage | Effet |
|---|---|
| Afficher aussi les autres bénédictions | Les options grises. Décoché : seule la bénédiction qui compte s'affiche |
| Masquer les bénédictions déjà données par un autre paladin | Décoché : elles s'affichent, comme actives, en option |
| Bénédiction préférée par classe | Un bouton par classe : clic gauche = suivante, clic droit = précédente. **Auto** = Puissance pour les guerriers et les voleurs, Sagesse pour les classes à mana (Rois si vous ne connaissez pas la bonne). **Aucune** = aucune bénédiction ne compte pour cette classe : elles restent en options grises et n'ouvrent jamais la fenêtre (pratique à bas niveau, quand vous n'avez que Puissance). Une bénédiction que vous leur donnez compte quand même |
| Répartir les bénédictions avec les autres paladins | La coordination ci-dessus (cochée par défaut). En dessous : qui donne quoi, par classe |

Exemple avec Puissance, Sagesse et Rois connus, réglages par défaut :

| Joueur | Affichage |
|---|---|
| Guerrier sans bénédiction | Puissance en rouge, Sagesse et Rois en options grises |
| Guerrier avec **votre** Rois | Rois actif (compte), Puissance et Sagesse en options |
| Prêtre avec la Sagesse d'un autre paladin | Rois à appliquer, Puissance en option (Sagesse n'est pas proposée) |
| Mage, préférée réglée sur Rois | Rois en rouge, Puissance et Sagesse en options |

La même logique s'applique à **Amplification / Atténuation de la magie** (mage).

## 6. Cas particuliers

- **Combat** : le jeu interdit aux addons de modifier les boutons de sort en combat. La fenêtre continue d'afficher les états et les temps, mais l'ajout de membres, l'ouverture, la fermeture et la taille attendent la fin du combat. Les clics restent possibles sur les icônes déjà affichées.
- **Familiers** : ils apparaissent sous leur maître, précédés de « > ». Sur Forever, le jeu refuse les buffs de classe sur les familiers (« Cible incorrecte », c'est voulu par Blizzard) : seule **Épines** passe encore, c'est donc le seul buff proposé pour eux. Un familier n'apparaît que si vous connaissez Épines.
- **Morts** : si vous savez ressusciter (druide : Ressusciter, prêtre : Résurrection, paladin : Rédemption, chaman : Esprit ancestral), l'icône du sort remplace les buffs d'un membre mort. Cliquez dessus pour le ressusciter ; la touche « prochain buff » s'occupe des morts avant les buffs. Si quelqu'un est déjà en train de le ressusciter, l'icône passe au vert. **Renaissance** (utilisable en combat, 30 min de recharge, une graine) est désactivée par défaut : cochez-la dans la page Buffs. En combat, l'icône n'apparaît qu'à la fin du combat (règle du jeu). Les familiers morts ne sont pas gérés : le jeu les retire du groupe.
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

**Les profils n'apparaissent pas après la mise à jour.**
La version 0.9.0 ajoute un fichier de sauvegarde commun au compte : redémarrez complètement le jeu (un `/reload` ne suffit pas la première fois).

**Je veux signaler un bug.**
Ouvrez une [issue](../../issues) avec votre classe, la situation et le message d'erreur complet (`/console scriptErrors 1` pour afficher les erreurs Lua).
