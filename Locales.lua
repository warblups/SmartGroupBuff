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
    SHAMAN = "Sh", MAGE = "Ma", WARLOCK = "Wl", DRUID = "Dr" }

if locale == "frFR" then
    ns.CLASS_ABBR = { WARRIOR = "Gu", PALADIN = "Pa", HUNTER = "Ch", ROGUE = "Vo", PRIEST = "Pr",
        SHAMAN = "Sh", MAGE = "Ma", WARLOCK = "Dé", DRUID = "Dr" }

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
        ["%s is offline"] = "%s est déconnecté",
        ["%s: nobody needs it"] = "%s : personne n'en a besoin",
        ["%s already active on %s"] = "%s déjà actif sur %s",
        ["group"] = "groupe",
        ["Failed"] = "Échec",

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
        ["Blessings (and Amplify/Dampen Magic): all are shown, the first one in the list for the class counts, the others are grey alternatives. Right-click = group version."] =
            "Bénédictions (et Amplification/Atténuation) : toutes s'affichent, la première de la liste pour la classe compte, les autres sont des options grises. Clic droit = version de groupe.",
        ["Open the options"] = "Ouvrir les options",
        ["Yourself only"] = "Vous uniquement",
        ["Show the minimap button"] = "Afficher le bouton de la minimap",
        ["Minimap button"] = "Bouton de la minimap",
        ["Left-click: buff window"] = "Clic gauche : fenêtre des buffs",
        ["Right-click: options"] = "Clic droit : options",
        ["Drag: move this button"] = "Glisser : déplacer ce bouton",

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
        ["No group buff known."] = "Aucun buff de groupe connu.",
        ["All buffs are up."] = "Tous les buffs sont en place.",
        ["Not in a group. Enable \"Also work when solo\" in the options (/sgb solo)."] =
            "Pas en groupe. Cochez « Activer aussi en solo » dans les options (/sgb solo).",
        ["SmartGroupBuff: buffs to apply"] = "SmartGroupBuff : buffs à appliquer",
        ["Next player"] = "Joueur suivant",
        ["Needed"] = "Manquants",
        ["All"] = "Tous",
    }
    for k, v in pairs(T) do rawset(L, k, v) end
end
