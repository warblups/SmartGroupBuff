-- SmartGroupBuff - Locales
-- English strings are the keys (and the default). Other locales override them.
-- Spell names come from the client (C_Spell.GetSpellName) and are already
-- localized; only the addon's own texts are translated here.
-- To add a language: copy the frFR block, change the locale code (deDE, esES,
-- ruRU...) and translate the right-hand side.

local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local locale = (type(GetLocale) == "function" and GetLocale()) or "enUS"
ns.locale = locale

-- Class abbreviations (options window, class toggles).
ns.CLASS_ABBR = { WARRIOR = "Wa", PALADIN = "Pa", HUNTER = "Hu", ROGUE = "Ro", PRIEST = "Pr",
    SHAMAN = "Sh", MAGE = "Ma", WARLOCK = "Wl", DRUID = "Dr", PET = "Pe" }

if locale == "frFR" then
    ns.CLASS_ABBR = { WARRIOR = "Gu", PALADIN = "Pa", HUNTER = "Ch", ROGUE = "Vo", PRIEST = "Pr",
        SHAMAN = "Sh", MAGE = "Ma", WARLOCK = "Dé", DRUID = "Dr", PET = "Fa" }

    local T = {
        -- Core
        ["ERROR"] = "ERREUR",
        [": "] = " : ",
        ["SmartGroupBuff %s - commands:"] = "SmartGroupBuff %s - commandes :",
        ["- show/hide the window"] = "- affiche/masque la fenêtre",
        ["v%s loaded - client %s (build %s, interface %s). /sgb: window, /sgb help: commands."] =
            "v%s chargé - client %s (build %s, interface %s). /sgb : fenêtre, /sgb help : commandes.",

        -- ActionManager
        ["nothing to cast"] = "rien à lancer",
        ["%s is no longer in the group"] = "%s n'est plus dans le groupe",
        ["%s is dead"] = "%s est mort",
        ["%s is alive"] = "%s est en vie",
        ["Blocked action: %s (please report it)"] = "Action bloquée par le jeu : %s (merci de le signaler)",
        ["%s is already being resurrected"] = "Une résurrection est déjà en cours sur %s",
        ["Dead: click to resurrect"] = "Mort : cliquez pour ressusciter",
        ["Being resurrected"] = "Résurrection en cours",
        ["Dead members"] = "Membres morts",
        ["Resurrection"] = "Résurrection",
        ["Resurrect dead members on click"] = "Résurrection des morts au clic",
        ["Your resurrection spell replaces the buffs of a dead member, and the \"next buff\" key resurrects first. Rebirth can be enabled in the Buffs page. In combat the icon appears when combat ends."] =
            "Votre sort de résurrection remplace les buffs d'un membre mort, et la touche « prochain buff » ressuscite en premier. Renaissance s'active dans la page Buffs. En combat, l'icône apparaît à la fin du combat.",
        ["%s is offline"] = "%s est déconnecté",
        ["%s: nobody needs it"] = "%s : personne n'en a besoin",
        ["%s already active on %s"] = "%s déjà actif sur %s",
        ["group"] = "groupe",
        ["Failed"] = "Échec",
        ["No reagent: %s"] = "Plus de composant : %s",
        ["Cast the next missing buff"] = "Lancer le prochain buff manquant",
        ["Cast the next missing buff (group version)"] = "Lancer le prochain buff manquant (version de groupe)",

        -- SpellManager
        ["Reagent low: %s x%d"] = "Composant bientôt épuisé : %s x%d",

        -- Config: commands
        ["- open the options"] = "- ouvre les options",
        ["<minutes> - the window reappears when a buff drops below this time (default 5)"] =
            "<minutes> - la fenêtre réapparaît quand un buff passe sous ce temps (défaut 5)",
        ["Current threshold: %g min. Usage: /sgb threshold 5"] = "Seuil actuel : %g min. Usage : /sgb seuil 5",
        ["Refresh threshold: %g min (capped at a third of short buffs' duration)."] =
            "Seuil de renouvellement : %g min (limité au tiers de la durée des buffs courts).",
        ["Only buffs to apply"] = "Seulement les buffs à appliquer",
        ["Automatic popup"] = "Ouverture automatique",
        ["Automatic hide"] = "Fermeture automatique",
        ["Solo mode"] = "Mode solo",
        ["Position locked"] = "Position verrouillée",
        ["[key] - list your buffs / toggle a buff"] = "[clé] - liste vos buffs / active-désactive un buff",
        ["Unknown buff: %s"] = "Buff inconnu : %s",
        ["No known buff for this character."] = "Aucun buff connu pour ce personnage.",
        ["- debug log in the SavedVariables (on/off)"] = "- journal de débogage dans les SavedVariables (on/off)",
        ["Debug log: "] = "Journal de débogage : ",
        [" (written on /reload to WTF\\...\\SavedVariables\\SmartGroupBuff.lua)"] =
            " (écrit au /reload dans WTF\\...\\SavedVariables\\SmartGroupBuff.lua)",
        ["- move the window back to the centre"] = "- replace la fenêtre au centre",

        -- Config: options window
        ["Auto (level)"] = "Auto (niveau)",
        ["Rank %s"] = "Rang %s",
        ["Track this buff"] = "Surveiller ce buff",
        ["Move up (higher priority)"] = "Monter (priorité plus haute)",
        ["Move down"] = "Descendre",
        ["Rank cast on left-click:\nMax = highest rank\nAuto = based on the target's level\nRank N = fixed rank"] =
            "Rang lancé au clic gauche :\nMax = rang le plus haut\nAuto = selon le niveau de la cible\nRang N = rang fixe",
        ["receives this buff"] = "reçoit ce buff",
        ["ignored"] = "ignoré",
        ["\nClick to change"] = "\nCliquer pour changer",
        ["General"] = "Général",
        ["Only show buffs to apply"] = "Afficher seulement les buffs à appliquer",
        ["Open the window automatically"] = "Ouvrir la fenêtre automatiquement",
        ["Close the window when everyone is buffed"] = "Fermer la fenêtre quand tout est buffé",
        ["Also work when solo (not in a group)"] = "Activer aussi en solo (hors groupe)",
        ["Lock the window position"] = "Verrouiller la position de la fenêtre",
        ["Sound when the window opens"] = "Son quand la fenêtre s'ouvre",
        ["On-screen message when the window opens"] = "Message à l'écran quand la fenêtre s'ouvre",
        ["Spell results in the chat"] = "Résultat des sorts dans le chat",
        ["Refresh below"] = "Renouveler sous",
        ["The window reappears when a buff drops below this remaining time.\nFor short buffs, capped at a third of their duration."] =
            "La fenêtre réapparaît quand un buff passe sous ce temps restant.\nPour les buffs courts, limité au tiers de leur durée.",
        ["Window size"] = "Taille de la fenêtre",
        ["Recenter the window"] = "Recentrer la fenêtre",
        ["Your buffs (order = priority)"] = "Vos buffs (ordre = priorité)",
        ["Active"] = "Actif",
        ["Spell"] = "Sort",
        ["Order"] = "Ordre",
        ["Rank (left-click)"] = "Rang (clic gauche)",
        ["Classes that receive it"] = "Classes qui le reçoivent",
        ["No group buff known for this character."] = "Aucun buff de groupe connu pour ce personnage.",
        ["Blessings: the one chosen for the class in the Blessings page counts, the others are grey alternatives. Amplify/Dampen Magic: the first one in the list counts. Right-click = group version."] =
            "Bénédictions : celle choisie pour la classe dans la page Bénédictions compte, les autres sont des options grises. Amplification/Atténuation : la première de la liste compte. Clic droit = version de groupe.",
        ["Blessings"] = "Bénédictions",
        ["Paladins: which blessing each player gets."] = "Paladins : quelle bénédiction reçoit chaque joueur.",
        ["paladins only"] = "paladins uniquement",
        ["Also show the other blessings"] = "Afficher aussi les autres bénédictions",
        ["Grey icons next to the blessing that counts: click one to give that blessing instead. The one you gave then counts for that player."] =
            "Icônes grises à côté de la bénédiction qui compte : un clic donne cette bénédiction à la place. Celle que vous avez donnée compte alors pour ce joueur.",
        ["Hide the blessings given by another paladin"] = "Masquer les bénédictions déjà données par un autre paladin",
        ["A blessing the player already has from another paladin is not offered: you can only give a different one."] =
            "Une bénédiction que le joueur a déjà d'un autre paladin n'est pas proposée : vous ne pouvez en donner qu'une différente.",
        ["Preferred blessing per class"] = "Bénédiction préférée par classe",
        ["left-click: next, right-click: previous"] = "clic gauche : suivante, clic droit : précédente",
        ["Auto"] = "Auto",
        ["Blessing cast on this class by the \"next buff\" button and key, and shown in color. Auto = Might for warriors and rogues, Wisdom for mana users (Kings if you lack it). None = no blessing counts for this class: they stay as grey options and never open the window."] =
            "Bénédiction lancée sur cette classe par le bouton et la touche « prochain buff », et affichée en couleur. Auto = Puissance pour les guerriers et voleurs, Sagesse pour les classes à mana (Rois si vous ne l'avez pas). Aucune = aucune bénédiction ne compte pour cette classe : elles restent en options grises et n'ouvrent jamais la fenêtre.",
        ["None"] = "Aucune",
        ["Profiles"] = "Profils",
        ["none"] = "aucun",
        ["Share the settings between your characters."] = "Partager les réglages entre vos personnages.",
        ["window position and minimap stay per character"] = "la position de la fenêtre et la minimap restent propres à chaque personnage",
        ["Profile in use"] = "Profil utilisé",
        ["this character's own settings"] = "réglages propres à ce personnage",
        ["Left-click: next profile, right-click: previous. The change is immediate."] = "Clic gauche : profil suivant, clic droit : précédent. Le changement est immédiat.",
        ["New profile"] = "Nouveau profil",
        ["Create"] = "Créer",
        ["The profile %s already exists."] = "Le profil %s existe déjà.",
        ["Creates a profile from the current settings and uses it for this character."] = "Crée un profil à partir des réglages actuels et l'utilise pour ce personnage.",
        ["Copy into this character"] = "Copier dans ce personnage",
        ["This character stops using the profile and keeps a copy of its settings as its own."] = "Ce personnage n'utilise plus le profil et garde une copie de ses réglages comme réglages propres.",
        ["Delete the profile"] = "Supprimer le profil",
        ["Click again to delete"] = "Cliquer encore pour supprimer",
        ["Deletes the profile for every character; those using it go back to their own settings."] = "Supprime le profil pour tous les personnages ; ceux qui l'utilisaient reprennent leurs réglages propres.",
        ["The settings you change apply to every character using %s."] = "Les réglages modifiés s'appliquent à tous les personnages qui utilisent %s.",
        ["This character has its own settings. Create a profile to share them."] = "Ce personnage a ses propres réglages. Créez un profil pour les partager.",
        ["[name | -] - profiles: list, use (created from the current settings if new), - = this character's own settings"] =
            "[nom | -] - profils : liste, utiliser (créé à partir des réglages actuels s'il est nouveau), - = réglages propres au personnage",
        ["Profile in use: %s. Profiles: %s"] = "Profil utilisé : %s. Profils : %s",
        ["Profile in use: %s."] = "Profil utilisé : %s.",
        ["Profile %s created from the current settings."] = "Profil %s créé à partir des réglages actuels.",
        ["Open the options"] = "Ouvrir les options",
        ["Yourself only"] = "Vous uniquement",
        ["Show the minimap button"] = "Afficher le bouton de la minimap",
        ["Minimap button"] = "Bouton de la minimap",
        ["Left-click: buff window"] = "Clic gauche : fenêtre des buffs",
        ["Right-click: options"] = "Clic droit : options",
        ["Drag: move this button"] = "Glisser : déplacer ce bouton",
        ["Pets"] = "Familiers",
        ["Show pets (hunter, warlock)"] = "Afficher les familiers (chasseur, démoniste)",
        ["Warn when a reagent runs low"] = "Avertir quand un composant s'épuise",
        ["Group version from"] = "Version de groupe dès",
        ["Buffs"] = "Buffs",
        ["Window"] = "Fenêtre",
        ["Display"] = "Affichage",
        ["Other classes' buffs"] = "Buffs des autres classes",
        ["Buffs from other classes in the group (read only)"] = "Buffs des autres classes du groupe (lecture seule)",
        ["Fortitude, Arcane Intellect, Mark of the Wild... when a class in the group can cast them and you can not: muted icon, blue border when missing. Click it to tell the group who is missing it. Never opens the window."] =
            "Robustesse, Intelligence des arcanes, Marque du fauve... quand une classe du groupe peut les lancer et pas vous : icône grisée, bord bleu s'il manque. Cliquez dessus pour dire au groupe qui ne l'a pas. N'ouvre jamais la fenêtre.",
        ["Buff of another class (%s): shown for information"] = "Buff d'une autre classe (%s) : affiché pour information",
        ["Click: tell the group who is missing it"] = "Clic : dire au groupe qui ne l'a pas",
        ["Missing %s: %s"] = "Il manque %s à : %s",
        ["Spells & key"] = "Sorts et raccourci",
        ["Hover an option to see what it does."] = "Survolez une option pour voir ce qu'elle fait.",
        ["The essentials; the other pages are in the menu on the left."] = "Les réglages principaux ; les autres pages sont dans le menu à gauche.",
        ["What the buff window shows."] = "Ce que montre la fenêtre des buffs.",
        ["When the window opens and closes by itself."] = "Quand la fenêtre s'ouvre et se ferme toute seule.",
        ["What a click or the key casts."] = "Ce que lance un clic ou la touche.",
        ["Lines the addon writes in the chat."] = "Les lignes que l'addon écrit dans le chat.",
        ["Your buffs: order = priority, and the classes that receive each one."] = "Vos buffs : l'ordre donne la priorité, et les classes qui reçoivent chacun.",
        ["who is listed"] = "qui est affiché",
        ["Position"] = "Position",
        ["Icons"] = "Icônes",
        ["Window parts"] = "Éléments de la fenêtre",
        ["Notifications"] = "Notifications",
        ["when the window opens"] = "quand la fenêtre s'ouvre",
        ["Stay quiet"] = "Rester discret",
        ["no automatic popup in these cases"] = "pas d'ouverture automatique dans ces cas",
        ["Key binding"] = "Raccourci clavier",
        ["Options > Keybindings > AddOns"] = "Options > Raccourcis > AddOns",
        ["Current key: %s"] = "Touche actuelle : %s",
        ["Next buff"] = "Prochain buff",
        ["button and key"] = "bouton et touche",
        ["Reagents"] = "Composants",
        ["Chat messages"] = "Messages dans le chat",
        ["Remaining time on the icons"] = "Temps restant sur les icônes",
        ["Red tint when out of range"] = "Teinte rouge hors de portée",
        ["Progress bar"] = "Barre de progression",
        ["Coordination"] = "Coordination",
        ["between paladins using SmartGroupBuff"] = "entre paladins équipés de SmartGroupBuff",
        ["Share the blessings with the other paladins"] = "Répartir les bénédictions avec les autres paladins",
        ["Paladins of the group who use SmartGroupBuff split the blessings between them: never twice the same one on a class. Each one only sees the blessings left to them. The preferences above are taken into account; the paladin who knows the fewest blessings chooses first."] =
            "Les paladins du groupe qui utilisent SmartGroupBuff se partagent les bénédictions : jamais deux fois la même sur une classe. Chacun ne voit que celles qui lui reviennent. Les préférences ci-dessus sont prises en compte ; le paladin qui connaît le moins de bénédictions choisit en premier.",
        ["For paladins only."] = "Réservé aux paladins.",
        ["Coordination off."] = "Coordination désactivée.",
        ["No other paladin using SmartGroupBuff in the group."] = "Aucun autre paladin équipé de SmartGroupBuff dans le groupe.",
        ["You"] = "Vous",
        ["nothing"] = "rien",
        ["Blessings coordinated with %s."] = "Bénédictions réparties avec %s.",
        ["Coordination: this blessing is yours for this class"] = "Coordination : cette bénédiction vous revient pour cette classe",
        ["Class icon before the names"] = "Icône de classe devant les noms",
        ["Pulsing halo on the \"next buff\" button"] = "Halo animé sur le bouton « prochain buff »",
        ["\"Next buff\" bar at the bottom"] = "Barre « prochain buff » en bas",
        ["The key binding keeps working when the bar is hidden."] = "Le raccourci clavier marche toujours quand la barre est masquée.",
        ["Tooltips on the icons"] = "Infobulles sur les icônes",
        ["Explain cancelled clicks"] = "Expliquer les clics annulés",
        ["E.g. \"Mark of the Wild already active on X\". The check itself always happens."] =
            "Ex. « Marque du fauve déjà actif sur X ». La vérification a toujours lieu.",
        ["Message at login"] = "Message à la connexion",
        ["Reagent warning at"] = "Alerte composants à",
        ["Chat warning and red count when this many reagents or fewer are left."] =
            "Message dans le chat et nombre en rouge quand il reste ce nombre de composants ou moins.",
        ["No automatic popup while mounted"] = "Pas d'ouverture automatique en monture",
        ["... nor on a flight path"] = "... ni en vol (taxi)",
        ["... nor in a city or an inn"] = "... ni en ville ou à l'auberge",
        ["never"] = "jamais",
        ["The \"next buff\" button and key cast the group version (Gift of the Wild, Prayer of Fortitude, greater blessings...) when at least this many players in range need it. 0 = never."] =
            "Le bouton et le raccourci « prochain buff » lancent la version de groupe (Don du fauve, Prière de robustesse, bénédictions supérieures…) quand au moins ce nombre de joueurs à portée en a besoin. 0 = jamais.",
        ["<n> - \"next buff\" casts the group version from n players needing it (0 = never)"] =
            "<n> - « prochain buff » lance la version de groupe dès n joueurs concernés (0 = jamais)",
        ["Group version from: %d players. Usage: /sgb group 3"] = "Version de groupe dès : %d joueurs. Usage : /sgb groupe 3",
        ["Group version from: %d players."] = "Version de groupe dès : %d joueurs.",

        -- Interface
        ["To refresh"] = "À renouveler",
        ["Missing"] = "Manquant",
        ["Unknown (auras hidden)"] = "Inconnu (auras masquées)",
        ["Dead"] = "Mort",
        ["Offline"] = "Déconnecté",
        ["Gone"] = "Absent",
        ["Option: will replace your %s"] = "Option : remplacera votre %s",
        ["Option, not counted (another choice has priority for this player)"] =
            "Option, non comptée (un autre choix est prioritaire pour ce joueur)",
        ["Out of range"] = "Hors de portée",
        ["Left-click: "] = "Clic gauche : ",
        ["Right-click: "] = "Clic droit : ",
        [" (group)"] = " (groupe)",
        ["In combat: updated after combat"] = "En combat : mise à jour après le combat",
        ["Nothing to do"] = "Rien à faire",
        ["Not possible in combat."] = "Impossible en combat.",
        ["Window locked: /sgb lock to unlock it."] = "Fenêtre verrouillée : /sgb lock pour la déverrouiller.",
        ["No group buff known."] = "Aucun buff de groupe connu.",
        ["All buffs are up."] = "Tous les buffs sont en place.",
        ["Not in a group. Enable \"Also work when solo\" in the options (/sgb solo)."] =
            "Pas en groupe. Cochez « Activer aussi en solo » dans les options (/sgb solo).",
        ["SmartGroupBuff: buffs to apply"] = "SmartGroupBuff : buffs à appliquer",
        ["Next player"] = "Joueur suivant",
        ["Needed"] = "Manquants",
        ["All"] = "Tous",
        ["Pet of %s"] = "Familier de %s",
        ["%s +%d (group)"] = "%s +%d (groupe)",
        ["Click: %s (%d players need it)"] = "Clic : %s (%d joueurs concernés)",
        ["Reagent: %s x%d"] = "Composant : %s x%d",
        ["Key: %s"] = "Raccourci : %s",
        ["Tip: bind a key in Options > Keybindings > AddOns"] =
            "Astuce : assignez une touche dans Options > Raccourcis > AddOns",
    }
    for k, v in pairs(T) do rawset(L, k, v) end
end
