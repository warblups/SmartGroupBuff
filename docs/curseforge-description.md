# Fiche CurseForge (à copier lors de la création du projet)

**Nom :** SmartGroupBuff
**Résumé (champ "Summary", en anglais obligatoire) :** See every party member's missing buffs in one compact window and cast them with a single click (WoW Forever).
**Catégories suggérées :** Buffs & Debuffs, Unit Frames > Raid Frames (ou Party), Class > Druid / Priest / Mage / Paladin
**Version de jeu :** WoW Forever 1.60.1
**Licence :** MIT
**Source :** https://github.com/warblups/SmartGroupBuff
**Issues :** https://github.com/warblups/SmartGroupBuff/issues

---

## Description (champ principal)

**SmartGroupBuff** affiche les buffs de chaque membre de votre groupe ou raid et vous permet d'appliquer ceux qui manquent **en un clic**.

Une petite fenêtre s'ouvre toute seule quand quelqu'un n'a pas son buff, ou quand un buff passe sous les **5 minutes** restantes (réglable). Cliquez sur l'icône : le sort part sur le bon joueur. Quand tout le monde est buffé, la fenêtre se referme.

### Fonctionnalités

- Une ligne par membre, nom à la couleur de sa classe, une icône par buff que **vous** savez lancer et qui sert à **sa** classe
- État en un coup d'œil : manquant (rouge), à renouveler (jaune + temps), actif, hors de portée
- **Clic gauche** : version individuelle — **Clic droit** : version de groupe (Don du fauve, Prière de robustesse, Illumination des arcanes, bénédictions supérieures…)
- Reconnaît **tous les rangs** et les buffs posés par d'autres joueurs
- Bouton **« prochain buff »** pour buffer tout le groupe en enchaînant les clics, bouton **« Joueur suivant »**, barre de progression
- **Options** : buffs surveillés, classes qui reçoivent chaque buff, rang lancé (max, selon le niveau de la cible, ou fixe), priorité, notifications (son, message), taille et verrouillage de la fenêtre
- **Bénédictions de paladin** : toutes affichées, une seule compte par joueur, les autres sont des options en un clic
- Léger : aucune boucle permanente, tout est piloté par les événements du jeu

### Classes prises en charge

Druide, Prêtre, Mage, Paladin, Guerrier (Cri de guerre), Démoniste et Chaman (buffs situationnels activables dans les options).

### Sécurité

Aucun sort n'est lancé sans votre clic. L'addon utilise uniquement les boutons sécurisés prévus par le jeu, sans automatisation ni contournement des restrictions de combat.

### Commandes

- `/sgb` : affiche / masque la fenêtre
- `/sgb config` : options
- `/sgb seuil 5` : seuil de renouvellement en minutes
- `/sgb help` : toutes les commandes

Guide complet : https://github.com/warblups/SmartGroupBuff/blob/main/GUIDE.md

*Version bêta : vos retours sont les bienvenus dans les commentaires ou sur GitHub.*
