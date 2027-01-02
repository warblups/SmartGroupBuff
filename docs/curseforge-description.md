# Fiche CurseForge (à copier lors de la création du projet)

**Nom :** SmartGroupBuff
**Résumé (champ "Summary", en anglais obligatoire) :** See every party member's missing buffs in one compact window and cast them with a single click (WoW Forever).
**Catégories suggérées :** Buffs & Debuffs, Unit Frames > Raid Frames (ou Party), Class > Druid / Priest / Mage / Paladin
**Version de jeu :** WoW Forever 1.60.1
**Licence :** MIT
**CurseForge project ID :** 1884260
**Source :** https://github.com/warblups/SmartGroupBuff
**Issues :** https://github.com/warblups/SmartGroupBuff/issues

---

## Description (champ principal, bilingue — copier tout ce qui suit)

**SmartGroupBuff** shows every buff on your party or raid members and lets you cast the missing ones **with a single click**.
*🇫🇷 Version française plus bas.*

A small window pops up by itself when someone is missing a buff, or when a buff drops below **5 minutes** remaining (configurable). Click the icon and the spell goes to the right player. Once everyone is buffed, the window closes again.

### Features

- One row per member, with class icon and colour, one icon for each buff **you** can cast that is useful to **their** class
- Status at a glance: missing (red), to refresh (yellow + time left), active, out of range
- **Left-click**: single-target version. **Right-click**: group version (Gift of the Wild, Prayer of Fortitude, Arcane Brilliance, Greater Blessings…)
- Recognises **every rank** and buffs cast by other players
- **Self buffs** too (Inner Fire, mage armors, Demon Skin / Demon Armor, Lightning Shield…), shown on your own row only
- **Solo mode**: optionally works when you are not in a group
- **"Next buff"** button to buff the whole group by repeated clicks, **"Next player"** button, progress bar
- **Key binding** (*Options > Key Bindings > AddOns > SmartGroupBuff*): cast the next missing buff with one key, even with the window closed
- **Smart group version**: the "next buff" casts Gift of the Wild, Prayer of Fortitude, Arcane Brilliance or a Greater Blessing when enough players need it (3 by default, configurable)
- **Reagents**: count shown in the tooltip, warning in the chat when you run low, no wasted click when the bags are empty
- **Pets**: shown under their owner. Forever only accepts Thorns on pets, so that is the only buff offered for them
- **Stays quiet** while mounted or on a flight path (and optionally in a rest area); the window comes back when you land
- **Minimap button**: left-click for the window, right-click for the options, drag to move it
- **Resurrection on click**: a dead member shows your resurrection spell (Revive, Resurrection, Redemption, Ancestral Spirit; Rebirth optional) and the "next buff" key resurrects first
- **Other classes' buffs (read only)**: Fortitude, Arcane Intellect, Mark of the Wild… that someone else in the group can cast are shown muted; click one to tell the group who is missing it
- **Options** (also in *Options > AddOns > SmartGroupBuff*): a menu of pages (General, Display, Automatic popup, Spells & key, Chat messages, Blessings, Profiles, Buffs). Every feature can be turned off; per buff: tracked or not, which classes receive it, rank to cast (max, based on the target's level, or fixed), priority
- **Profiles**: share your settings between characters (window position stays per character)
- **Paladin blessings**: all shown for every player, only one counts (the one you gave, else the class's preferred blessing, set per class: Wisdom for casters, Might for warriors and rogues… or none), the others are one-click alternatives; a blessing already given by another paladin is not offered
- **Paladin coordination**: paladins of the group who use SmartGroupBuff split the blessings per class automatically, never the same one twice
- Lightweight: no permanent loop, everything is driven by game events

### Supported classes

Druid, Priest, Mage, Paladin, Warrior (Battle Shout), Hunter (Trueshot Aura), Warlock and Shaman (situational buffs can be enabled in the options). Passive spells are ignored.

### Safety

No spell is ever cast without your click. The addon only uses the secure buttons provided by the game, with no automation and no way around combat restrictions.

### Commands

- `/sgb`: show / hide the window
- `/sgb config`: options
- `/sgb threshold 5`: refresh threshold in minutes
- `/sgb minimap`: show / hide the minimap button
- `/sgb group 3`: players needed before the group version is used (0 = never)
- `/sgb pets`: show / hide pets
- `/sgb rez`: resurrection on click on / off
- `/sgb others`: other classes' buffs on / off
- `/sgb profile [name | -]`: list, use or create a profile (`-` = this character's own settings)
- `/sgb help`: all commands

Available in **English** and **French** (follows your client's language; spell names always come from the game).

Full guide (French): https://github.com/warblups/SmartGroupBuff/blob/main/GUIDE.md

*Beta version: feedback is welcome in the comments or on GitHub.*

---

## 🇫🇷 Français

**SmartGroupBuff** affiche les buffs de chaque membre de votre groupe ou raid et vous permet d'appliquer ceux qui manquent **en un clic**.

Une petite fenêtre s'ouvre toute seule quand quelqu'un n'a pas son buff, ou quand un buff passe sous les **5 minutes** restantes (réglable). Cliquez sur l'icône : le sort part sur le bon joueur. Quand tout le monde est buffé, la fenêtre se referme.

### Fonctionnalités

- Une ligne par membre, avec icône et couleur de sa classe, une icône par buff que **vous** savez lancer et qui sert à **sa** classe
- État en un coup d'œil : manquant (rouge), à renouveler (jaune + temps restant), actif, hors de portée
- **Clic gauche** : version individuelle. **Clic droit** : version de groupe (Don du fauve, Prière de robustesse, Illumination des arcanes, bénédictions supérieures…)
- Reconnaît **tous les rangs** et les buffs posés par d'autres joueurs
- Gère aussi les **buffs personnels** (Feu intérieur, armures de mage, Peau de démon / Armure démoniaque, Bouclier de foudre…), affichés sur votre seule ligne
- **Mode solo** : peut fonctionner même hors groupe (option)
- Bouton **« prochain buff »** pour buffer tout le groupe en enchaînant les clics, bouton **« Joueur suivant »**, barre de progression
- **Raccourci clavier** (*Options > Raccourcis > AddOns > SmartGroupBuff*) : lance le prochain buff manquant d'une touche, même fenêtre fermée
- **Version de groupe automatique** : le « prochain buff » lance Don du fauve, Prière de robustesse, Illumination des arcanes ou une bénédiction supérieure quand assez de joueurs en ont besoin (3 par défaut, réglable)
- **Composants** : nombre affiché dans l'infobulle, avertissement dans le chat quand il en reste peu, pas de clic perdu quand les sacs sont vides
- **Familiers** : affichés sous leur maître. Forever n'accepte qu'Épines sur les familiers, c'est donc le seul buff proposé pour eux
- **Reste discret** à cheval ou en vol (et, en option, en zone de repos) ; la fenêtre revient à l'atterrissage
- **Bouton de minimap** : clic gauche pour la fenêtre, clic droit pour les options, glisser pour le déplacer
- **Résurrection en un clic** : un membre mort affiche votre sort de résurrection (Ressusciter, Résurrection, Rédemption, Esprit ancestral ; Renaissance en option) et la touche « prochain buff » ressuscite en premier
- **Buffs des autres classes (lecture seule)** : Robustesse, Intelligence des arcanes, Marque du fauve… qu'un autre membre peut lancer s'affichent en grisé ; un clic annonce au groupe qui ne l'a pas
- **Options** (aussi dans *Options > AddOns > SmartGroupBuff*) : un menu de pages (Général, Affichage, Ouverture automatique, Sorts et raccourci, Messages dans le chat, Bénédictions, Profils, Buffs). Chaque fonction peut être désactivée ; par buff : surveillé ou non, classes qui le reçoivent, rang lancé (max, selon le niveau de la cible, ou fixe), priorité
- **Profils** : réglages partagés entre vos personnages (la position de la fenêtre reste propre à chacun)
- **Bénédictions de paladin** : toutes affichées pour chaque joueur, une seule compte (celle que vous avez posée, sinon la préférée de sa classe, réglable par classe : Sagesse pour les lanceurs de sorts, Puissance pour guerriers et voleurs… ou aucune), les autres sont des alternatives en un clic ; une bénédiction déjà posée par un autre paladin n'est pas proposée
- **Coordination entre paladins** : les paladins du groupe équipés de SmartGroupBuff se répartissent automatiquement les bénédictions par classe, jamais deux fois la même
- Léger : aucune boucle permanente, tout est piloté par les événements du jeu

### Classes prises en charge

Druide, Prêtre, Mage, Paladin, Guerrier (Cri de guerre), Chasseur (Aura de précision), Démoniste et Chaman (buffs situationnels activables dans les options). Les sorts passifs sont ignorés.

### Sécurité

Aucun sort n'est lancé sans votre clic. L'addon utilise uniquement les boutons sécurisés prévus par le jeu, sans automatisation ni contournement des restrictions de combat.

### Commandes

- `/sgb` : affiche / masque la fenêtre
- `/sgb config` : options
- `/sgb seuil 5` : seuil de renouvellement en minutes
- `/sgb minimap` : affiche / masque le bouton de minimap
- `/sgb groupe 3` : nombre de joueurs à partir duquel la version de groupe est utilisée (0 = jamais)
- `/sgb familiers` : affiche / masque les familiers
- `/sgb rez` : résurrection en un clic activée / désactivée
- `/sgb autres` : buffs des autres classes affichés / masqués
- `/sgb profil [nom | -]` : liste, utilise ou crée un profil (`-` = réglages propres au personnage)
- `/sgb help` : toutes les commandes

Disponible en **français** et en **anglais** (selon la langue du client ; les noms de sorts viennent toujours du jeu).

Guide complet : https://github.com/warblups/SmartGroupBuff/blob/main/GUIDE.md

*Version bêta : vos retours sont les bienvenus dans les commentaires ou sur GitHub.*
