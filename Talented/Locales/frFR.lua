local L =  LibStub:GetLibrary("AceLocale-3.0"):NewLocale("Talented", "frFR", false)
if not L then return end

L["Talented - Talent Editor"] = "Talented - Editeur de talents"

L["Icon offset"] = "Espacement des icônes"
L["Distance between icons."] = "Espacement entre les icônes."
L["Frame scale"] = "Echelle de la fenêtre"
L["Overall scale of the Talented frame."] = "Echelle globale de la fenêtre de Talented."

L["General Options for Talented."] = "Options génériques de Talented."
L["Always edit"] = "Toujours éditer"
L["Always allow templates and the current build to be modified, instead of having to Unlock them first."] = "Toujours permettre aux templates d'être modifiés, au lieu de devoir les débloquer d'abord."
L["Confirm Learning"] = "Confirmer l'apprentissage"
L["Ask for user confirmation before learning any talent."] = "Demande une confirmation du joueur avant l'apprentissage de talent."
L["Always try to learn talent"] = "Toujours tenter d'apprendre un talent"
L["Always call the underlying API when a user input is made, even when no talent should be learned from it."] = "Appelle toujours l'API sous-jacente lorsque l'utilisateur clique un talent, même si aucun talent ne devrait être appris de cela."
L["Talent cap"] = "Restriction des talents"
L["Restrict templates to a maximum of %d points."] = "Restreint les templates à un maximum de %d points."
L["Level restriction"] = "Niveau requis"
L["Show the required level for the template, instead of the number of points."] = "Affiche le niveau requis plutôt que le nombre de points dépensés pour un template."
L["Hook Inspect UI"] = "Remplacer la fenêtre d'inspection"
L["Hook the Talent Inspection UI."] = "Remplace l'onglet talent de la fenêtre d'inspection."
L["Directly outputs the URL in Chat instead of using a Dialog."] = "Mettre les URLs directement dans le chat au lieu d'utiliser une boîte de dialogue."

L["Standard templates (preliminary)"] = "Templates standard (provisoires)"
L["Preliminary: do not rely on it blindly!"] = "Provisoire : ne vous y fiez pas aveuglément !"
L["Please suggest improvements in the comments."] = "Proposez vos améliorations dans les commentaires."
L["The standard templates are a first version. Their talents and glyphs may be wrong or not the best ones for you, so check them before you use them. What would you change? Write it in the comments on Warperia or as an issue on GitHub."] = "Les templates standard sont une première version. Leurs talents et glyphes peuvent être faux ou ne pas être les meilleurs pour vous, vérifiez-les donc avant de les utiliser. Que changeriez-vous ? Écrivez-le dans les commentaires sur Warperia ou dans une issue sur GitHub."
L["Inspected Characters"] = "Personnages inspectés"
L["Edit template"] = "Editer le template"
L["Edit talents"] = "Modifier les talents"
L["Toggle editing of talents."] = "Active l'édition des talents."

L["You can edit the name of the template here. You must press the Enter key to save your changes."] = "Vous pouvez éditer le nom du template ici. Vous devez valider vos changements avec la touche Entrée."
L["There is already a template named \"%s\" for this class. Please enter another name."] = "Il existe déjà un template nommé \"%s\" pour cette classe. Veuillez saisir un autre nom."

L["Remove all talent points from this tree."] = "Vider cet arbre de ces points de talent."
L["Take back the last change"] = "Annuler la dernière modification"
L["Level %d"] = "Niveau %d"
L["You have %d talent |4point:points; left"] = "Il vous reste %d |4point:points; de talents"
L["Are you sure that you want to learn \"%s (%d/%d)\" ?"] = "Êtes vous sur de vouloir apprendre \"%s (%d/%d)\" ?"
L["Do you want to apply the template \"%s\" (%s)? This spends %d talent |4point:points;."] = "Voulez-vous appliquer le template \"%s\" (%s) ? Cela dépense %d |4point:points; de talent."

L["Switch to this Spec"] = "Basculer vers cette spécialisation"
L["View Pet Spec"] = "Voir la spécialisation du familier"

L["New Template"] = "Nouveau Template"
L["Empty"] = "Vide"

L["Apply template"] = "Appliquer le template"
L["Copy template"] = "Copier le template"
L["Delete template"] = "Supprimer le template"
L["Set as target"] = "Définir comme cible"
L["Clear target"] = "Retirer la cible"
L["Compare with"] = "Comparer avec"
L["Stop comparing"] = "Arrêter la comparaison"
L["%d |4difference:differences; from %s"] = "%d |4différence:différences; avec %s"

L["Sorry, I can't apply this template because you don't have enough talent points available (need %d)!"] = "Désolé, je ne peux pas appliquer ce template car vous n'avez pas assez de points de talents à votre disposition (besoin de %d)."
L["Sorry, I can't apply this template because it doesn't match your pet's class!"] = "Désolé, je ne peux pas appliquer ce template car il ne correspond pas à la classe de votre animal de compagnie !"
L["Sorry, I can't apply this template because it doesn't match your class!"] = "Désolé, je ne peux pas appliquer ce template car il ne correspond pas à votre classe !"

L["Inspection of %s"] = "Inspection de %s"
L["Copy of %s"] = "Copie de %s"
L["Target: %s"] = "Cible : %s"
L["Imported"] = "Importé"

L["Error while applying talents! some of the request talents were not set!"] = "Erreur pendant l'application des talents ! quelques-uns des talents n'ont pas été appliqués!"
L["Template applied successfully, %d talent points remaining."] = "Template appliqué avec succès, %d points de talent restants."
L["\"%s\" does not appear to be a valid URL!"] = "\"%s\" ne semble pas être une URL valide !"

L["Import template ..."] = "Importer un template ..."
L["Enter the complete URL of a template from Blizzard talent calculator or wowhead."] = "Entrez l'URL complète d'un template provenant du Calculateur de talents de Blizzard ou de Wowhead."

L["Export template"] = "Exporter le template"
L["Send to ..."] = "Envoyer à ..."
L["Enter the name of the character you want to send the template to."] = "Entrez le nom du personnage à qui vous souhaitez envoyer ce template."
L["Do you want to add the template \"%s\" that %s sent you ?"] = "Souhaitez-vous ajouter le template \"%s\", que %s vous a envoyé ?"

L["Options ..."] = "Options ..."

L["URL:"] = "URL :"
L["Talented has detected an incompatible change in the talent information that requires an update to Talented. Talented will now Disable itself and reload the user interface so that you can use the default interface."] = true
L["WARNING: Talented has detected that its talent data is outdated. Talented will work fine for your class for this session but may have issue with other classes. You should update Talented if you can."] = true
L["View glyphs of alternate Spec"] = "Voir les glyphes de la spécialisation alternative"
L["Click on a slot to choose a glyph."] = "Cliquez sur un emplacement pour choisir un glyphe."
L["The template '%s' had inconsistencies and has been fixed. Please check it before applying."] = "Le template '%s' avait des incohérences qui ont été corrigées. Vérifiez-le avant d'appliquer."

L["Lock frame"] = "Bloquer la fenêtre"
L["Can not apply, unknown template \"%s\""] = "Ne peut pas s'appliquer, template \"%s\" inconnu"

L["Glyph frame policy on spec swap"] = "Politique de gestion de changement de spécialisation de la fenêtre de Glyphes"
L["Select the way the glyph frame handle spec swaps."] = "Choisis la façon dont la fenêtre de glyphes gère les changements de spécialisations."
L["Keep the shown spec"] = "Maintiens la spécialisation affichée"
L["Swap the shown spec"] = "Change de spécialisation"
L["Always show the active spec after a change"] = "Affiche systèmatiquement la nouvelle spécialisation"

L["General options"] = "Options génériques"
L["Glyph frame options"] = "Options de la fenêtre de glyphes"
L["Display options"] = "Options d'affichage"
L["Add bottom offset"] = "Espace au bas de la fenêtre"
L["Add some space below the talents to show the bottom information."] = "Ajoute un espace en bas de la fenêtre en dessous des talents pour afficher les informations supplémentaires."

L["Right-click to activate this spec"] = "Clic-droit pour activer cette spécialisation"

L["Output URL in Chat"] = "Exporter l'URL dans le chat"

L["Nothing to do"] = "Rien à faire"
L["The given template is not a valid one!"] = "Le template indiqué n'est pas valide !"
L["Toggle edition of the template."] = "Active l'édition du template."
L["Error! Talented window has been closed during template application. Please reapply later."] = "Erreur ! La fenêtre de Talented a été fermée pendant l'application du template. Veuillez l'appliquer à nouveau plus tard."
L["The following templates are damaged. They stay saved, but Talented can't show them:"] = "Les templates suivants sont endommagés. Ils restent enregistrés, mais Talented ne peut pas les afficher :"
