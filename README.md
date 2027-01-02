# SmartGroupBuff

Addon pour **WoW Forever** qui affiche les buffs de chaque membre du groupe et permet d'appliquer les buffs manquants **en un clic**.

Une petite fenêtre s'ouvre toute seule quand quelqu'un n'a pas son buff, ou quand un buff passe sous les 5 minutes restantes. Vous cliquez sur l'icône, le sort part sur le bon joueur. Quand tout le monde est buffé, la fenêtre se referme.

> **Version 0.10.0 (bêta).** La fenêtre, la détection, les clics, le raccourci et les options fonctionnent en jeu. La coordination entre paladins, la résurrection, les buffs des autres classes, les bénédictions de paladin et le choix d'un rang fixe sont nouveaux et encore en test : vos retours sont les bienvenus (voir [Signaler un problème](#signaler-un-problème)).

## Fonctionnalités

- **Une ligne par membre du groupe** (groupe ou raid), nom à la couleur de sa classe, une icône par buff que **vous** savez lancer et qui sert à **sa** classe.
- **État de chaque buff en un coup d'œil** : manquant (bordure rouge), à renouveler (bordure jaune + temps restant), actif (icône pâle + temps restant), joueur hors de portée (teinte rouge).
- **Clic gauche** : version individuelle du sort sur le joueur. **Clic droit** : version de groupe (Don du fauve, Prière de robustesse, Illumination des arcanes, bénédictions supérieures…).
- **Reconnaît tous les rangs** d'un même sort, et les buffs posés par d'autres joueurs.
- **Bouton « prochain buff »** qui enchaîne les buffs manquants (en priorité sur les joueurs à portée), **bouton « Joueur suivant »**, **barre de progression** du groupe.
- **Raccourci clavier « prochain buff »** (Options > Raccourcis > AddOns) : un appui = un buff, même fenêtre fermée. Deuxième raccourci pour la version de groupe.
- **Version de groupe automatique** : le bouton et le raccourci « prochain buff » lancent Don du fauve, Prière de robustesse, une bénédiction supérieure… dès que 3 joueurs à portée (réglable) en ont besoin, sinon la version individuelle.
- **Familiers** (chasseur, démoniste) affichés sous leur maître, pour Épines : sur Forever, les autres buffs de classe sont refusés sur les familiers (« Cible incorrecte », choix de Blizzard).
- **Résurrection au clic** : un membre mort affiche votre sort de résurrection (Ressusciter, Résurrection, Rédemption, Esprit ancestral) à la place de ses buffs ; la touche « prochain buff » ressuscite en premier. Renaissance (combat, graine) s'active à part.
- **Buffs des autres classes** (lecture seule) : Robustesse, Intelligence des arcanes, Marque du fauve… qu'une autre classe du groupe peut lancer s'affichent en grisé, bord bleu s'ils manquent. Un clic dit au groupe qui ne les a pas.
- **Composants** : stock affiché dans l'infobulle, avertissement quand il reste 5 composants ou moins, clic bloqué avec un message clair quand il n'y en a plus.
- **Ouverture automatique** quand un buff manque ou passe sous un seuil réglable (5 min par défaut), **fermeture automatique** quand tout est fait. Pas d'ouverture en monture ni en vol (et, au choix, en ville) : la fenêtre revient en douceur ensuite.
- **Tout se désactive** : chaque fonction (temps restants, portée, barre de progression, barre « prochain buff », infobulles, messages, familiers, alertes, ouverture automatique…) a sa case dans les options.
- **Panneau d'options** : buffs surveillés, classes qui reçoivent chaque buff, rang lancé (max, selon le niveau de la cible, ou rang fixe), ordre de priorité, notifications, taille et verrouillage de la fenêtre.
- **Profils** : les réglages se partagent entre vos personnages (`/sgb profil`), la position de la fenêtre reste propre à chacun.
- **Bénédictions de paladin gérées intelligemment** : toutes s'affichent pour chaque joueur, une seule compte (celle que vous avez posée, sinon la préférée de sa classe, réglable : Sagesse pour mages/prêtres/démonistes…), les autres sont des options en un clic ; celles déjà posées par un autre paladin ne sont pas proposées.
- **Coordination entre paladins** : les paladins du groupe équipés de SmartGroupBuff se répartissent automatiquement les bénédictions par classe, sans doublon.
- **Léger** : aucune boucle permanente, tout est déclenché par les événements du jeu.

## Classes et buffs pris en charge

Seuls les sorts que votre personnage connaît apparaissent. Les buffs marqués *(option)* sont situationnels : désactivés par défaut, ils s'activent dans les options. Les buffs **perso** (sur vous uniquement) n'apparaissent que sur votre propre ligne.

| Classe | Buffs |
|---|---|
| Druide | Marque du fauve / Don du fauve, Epines |
| Prêtre | Robustesse, Esprit divin, Protection contre l'Ombre (+ versions de groupe), Gardien de peur *(option)* ; perso : Feu intérieur |
| Mage | Intelligence / Illumination des arcanes, Amplification et Atténuation de la magie *(option)* ; perso : Armure de glace / du mage / de givre (une seule compte) |
| Paladin | Bénédictions de puissance, de sagesse, des rois (+ supérieures), de lumière, du sanctuaire, de salut *(option)* ; perso : Fureur vertueuse *(option)* |
| Guerrier | Cri de guerre (touche votre groupe, sans cible) |
| Chasseur | Aura de précision (talent, touche votre groupe) |
| Démoniste | Respiration interminable, Détection de l'invisibilité *(option)* ; perso : Armure démoniaque / Peau de démon (une seule compte) |
| Chaman | Respiration aquatique, Marche sur l'eau *(option)* ; perso : Bouclier de foudre |

## Installation

1. Téléchargez la dernière version dans la page [Releases](../../releases) (fichier `SmartGroupBuff-x.y.z.zip`).
2. Extrayez le dossier **`SmartGroupBuff`** de l'archive dans :
   ```
   World of Warcraft\_forever_\Interface\AddOns\
   ```
   Vous devez obtenir `...\AddOns\SmartGroupBuff\SmartGroupBuff.toc`.
   *Si vous utilisez plutôt le bouton **Code > Download ZIP**, renommez le dossier `SmartGroupBuff-main` en `SmartGroupBuff`.*
3. **Redémarrez complètement le jeu** (un `/reload` ne suffit pas pour un nouvel addon) et vérifiez que SmartGroupBuff est coché dans la liste des addons.

Compatibilité : client **WoW Forever 1.60.1** (`## Interface: 16001`). L'addon n'est pas prévu pour les autres versions de WoW.

Langues : **français** et **anglais**, choisis automatiquement selon la langue du client (anglais pour toutes les autres langues). Les noms de sorts viennent du jeu et sont donc toujours dans la langue du client. Pour ajouter une langue, il suffit de compléter `Locales.lua`.

## Démarrage rapide

1. Rejoignez un groupe : la fenêtre apparaît dès qu'un buff manque.
2. Cliquez sur les icônes à bordure rouge (ou sur le bouton en bas de la fenêtre pour enchaîner).
3. Ouvrez les options avec l'icône d'engrenage pour adapter les buffs et les classes à votre groupe.

Le guide complet est dans **[GUIDE.md](GUIDE.md)**.

## Commandes

| Commande | Effet |
|---|---|
| `/sgb` | Affiche ou masque la fenêtre |
| `/sgb config` | Ouvre les options (aussi dans Options du jeu > AddOns > SmartGroupBuff, ou clic droit sur le bouton de la minimap) |
| `/sgb seuil 5` (ou `threshold`) | La fenêtre réapparaît quand un buff passe sous 5 minutes |
| `/sgb manquants` (ou `missing`) | Affiche seulement les buffs à appliquer / tous les buffs |
| `/sgb popup` | Active / désactive l'ouverture automatique |
| `/sgb autohide` | Active / désactive la fermeture automatique |
| `/sgb solo` | Suit aussi vos propres buffs quand vous n'êtes pas groupé |
| `/sgb lock` | Verrouille / déverrouille la position de la fenêtre |
| `/sgb groupe 3` (ou `group`) | « Prochain buff » lance la version de groupe dès 3 joueurs concernés (0 = jamais) |
| `/sgb familiers` (ou `pets`) | Affiche / masque les familiers |
| `/sgb rez` | Active / désactive la résurrection au clic |
| `/sgb autres` (ou `others`) | Affiche / masque les buffs des autres classes |
| `/sgb profil [nom \| -]` (ou `profile`) | Liste les profils, utilise (ou crée) un profil, `-` = réglages propres au personnage |
| `/sgb minimap` | Affiche / masque le bouton de la minimap (clic gauche : fenêtre, clic droit : options, glisser : déplacer) |
| `/sgb buff [clé]` | Liste vos buffs, ou active/désactive un buff (ex. `/sgb buff THORNS`) |
| `/sgb reset` | Replace la fenêtre au centre de l'écran |
| `/sgb debug` | Active / désactive un journal de débogage (pour les rapports de bug) |
| `/sgb help` | Liste toutes les commandes |

## Sécurité et limites

- **Aucun sort n'est lancé sans votre clic.** L'addon utilise uniquement les boutons sécurisés prévus par le jeu : pas d'automatisation, pas de contournement des restrictions de combat.
- **En combat**, le jeu interdit de modifier ces boutons : la fenêtre continue d'afficher les états et les temps, mais son contenu (nouveaux membres, ouverture, fermeture, taille) se met à jour à la fin du combat.
- **À confirmer en jeu** (retours bienvenus) : la règle « une seule bénédiction par paladin sur une cible » sur Forever, le lancement d'un **rang fixe** (en cas de souci, laissez le rang sur *Max*), le comportement en donjon et en raid.

## Signaler un problème

Ouvrez une [issue](../../issues) en précisant votre classe, la situation (groupe, raid, combat…) et, en cas d'erreur Lua, le message complet (activez l'affichage des erreurs avec `/console scriptErrors 1`). Pour un problème difficile à reproduire, activez `/sgb debug`, reproduisez-le, faites `/reload` et joignez le fichier `WTF\Account\<compte>\<royaume>\<personnage>\SavedVariables\SmartGroupBuff.lua`.

## Pour les développeurs

Code Lua modulaire, sans dépendance :

| Fichier | Rôle |
|---|---|
| `Core.lua` | Initialisation, événements, commandes, helpers pour les valeurs « secrètes » du client |
| `Locales.lua` | Textes de l'interface (anglais par défaut, français pour un client frFR) |
| `GroupManager.lua` | Suivi des membres du groupe / raid |
| `Database.lua` | Définition des buffs (ID de chaque rang, variantes de groupe, classes cibles) |
| `SpellManager.lua` | Sorts connus et rangs disponibles |
| `BuffScanner.lua` | Lecture des auras, états des buffs, seuil de renouvellement |
| `ActionManager.lua` | Boutons sécurisés, vérifications avant clic, résultat des sorts |
| `Interface.lua` | Fenêtre principale |
| `Minimap.lua` | Bouton de la minimap (icône dans `Media/icon.tga`) |
| `Config.lua` | Réglages (SavedVariables `SmartGroupBuffDB`) et panneau d'options |

Les fichiers de l'addon sont à la racine du dépôt : pour développer, liez (jonction / lien symbolique) le dépôt sous le nom `SmartGroupBuff` dans le dossier `AddOns`.

**Publier une version** : poussez un tag `vX.Y.Z`. Le workflow GitHub Actions ([BigWigs Packager](https://github.com/BigWigsMods/packager)) construit l'archive, crée la release GitHub et l'envoie sur CurseForge (secret `CF_API_KEY` + ligne `## X-Curse-Project-ID` dans le `.toc`). Les fichiers exclus de l'archive sont listés dans `.pkgmeta`.

Les particularités de l'API de WoW Forever (moteur moderne, valeurs secrètes, rangs de sorts…) sont documentées dans [CLAUDE.md](CLAUDE.md).

## Licence

[MIT](LICENSE) : libre d'utilisation, de modification et de redistribution.
