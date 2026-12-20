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

- One row per member, name in class colour, one icon for each buff **you** can cast that is useful to **their** class
- Status at a glance: missing (red), to refresh (yellow + time left), active, out of range
- **Left-click**: single-target version. **Right-click**: group version (Gift of the Wild, Prayer of Fortitude, Arcane Brilliance, Greater Blessings…)
- Recognises **every rank** and buffs cast by other players
- **Self buffs** too (Inner Fire, mage armors, Demon Skin / Demon Armor, Lightning Shield…), shown on your own row only
- **Solo mode**: optionally works when you are not in a group
- **"Next buff"** button to buff the whole group by repeated clicks, **"Next player"** button, progress bar
- **Minimap button**: left-click for the window, right-click for the options, drag to move it
- **Options** (also in *Options > AddOns > SmartGroupBuff*): tracked buffs, which classes receive each buff, rank to cast (max, based on the target's level, or fixed), priority, notifications (sound, on-screen message), window size and lock
- **Paladin blessings**: all shown, only one counts per player, the others are one-click alternatives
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
- `/sgb help`: all commands

Available in **English** and **French** (follows your client's language; spell names always come from the game).

Full guide (French): https://github.com/warblups/SmartGroupBuff/blob/main/GUIDE.md

*Beta version: feedback is welcome in the comments or on GitHub.*

---

## 🇫🇷 Français

**SmartGroupBuff** affiche les buffs de chaque membre de votre groupe ou raid et vous permet d'appliquer ceux qui manquent **en un clic**.

Une petite fenêtre s'ouvre toute seule quand quelqu'un n'a pas son buff, ou quand un buff passe sous les **5 minutes** restantes (réglable). Cliquez sur l'icône : le sort part sur le bon joueur. Quand tout le monde est buffé, la fenêtre se referme.

### Fonctionnalités

- Une ligne par membre, nom à la couleur de sa classe, une icône par buff que **vous** savez lancer et qui sert à **sa** classe
- État en un coup d'œil : manquant (rouge), à renouveler (jaune + temps restant), actif, hors de portée
- **Clic gauche** : version individuelle. **Clic droit** : version de groupe (Don du fauve, Prière de robustesse, Illumination des arcanes, bénédictions supérieures…)
- Reconnaît **tous les rangs** et les buffs posés par d'autres joueurs
- Gère aussi les **buffs personnels** (Feu intérieur, armures de mage, Peau de démon / Armure démoniaque, Bouclier de foudre…), affichés sur votre seule ligne
- **Mode solo** : peut fonctionner même hors groupe (option)
- Bouton **« prochain buff »** pour buffer tout le groupe en enchaînant les clics, bouton **« Joueur suivant »**, barre de progression
- **Bouton de minimap** : clic gauche pour la fenêtre, clic droit pour les options, glisser pour le déplacer
- **Options** (aussi dans *Options > AddOns > SmartGroupBuff*) : buffs surveillés, classes qui reçoivent chaque buff, rang lancé (max, selon le niveau de la cible, ou fixe), priorité, notifications (son, message à l'écran), taille et verrouillage de la fenêtre
- **Bénédictions de paladin** : toutes affichées, une seule compte par joueur, les autres sont des alternatives en un clic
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
- `/sgb help` : toutes les commandes

Disponible en **français** et en **anglais** (selon la langue du client ; les noms de sorts viennent toujours du jeu).

Guide complet : https://github.com/warblups/SmartGroupBuff/blob/main/GUIDE.md

*Version bêta : vos retours sont les bienvenus dans les commentaires ou sur GitHub.*
