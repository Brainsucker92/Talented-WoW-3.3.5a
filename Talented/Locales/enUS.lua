local L =  LibStub:GetLibrary("AceLocale-3.0"):NewLocale("Talented", "enUS", true)
if not L then return end

L["Talented - Talent Editor"] = true

L["Icon offset"] = true
L["Distance between icons."] = true
L["Frame scale"] = true
L["Overall scale of the Talented frame."] = true

L["Options"] = true
L["General Options for Talented."] = true
L["Always edit"] = true
L["Always allow templates and the current build to be modified, instead of having to Unlock them first."] = true
L["Confirm Learning"] = true
L["Ask for user confirmation before learning any talent."] = true
L["Always try to learn talent"] = true
L["Always call the underlying API when a user input is made, even when no talent should be learned from it."] = true
L["Talent cap"] = true
L["Restrict templates to a maximum of %d points."] = true
L["Level restriction"] = true
L["Show the required level for the template, instead of the number of points."] = true
L["Hook Inspect UI"] = true
L["Hook the Talent Inspection UI."] = true
L["Output URL in Chat"] = true
L["Directly outputs the URL in Chat instead of using a Dialog."] = true

L["Standard templates (preliminary)"] = true
L["Preliminary: do not rely on it blindly!"] = true
L["Please suggest improvements in the comments."] = true
L["The standard templates are a first version. Their talents and glyphs may be wrong or not the best ones for you, so check them before you use them. What would you change? Write it in the comments on Warperia or as an issue on GitHub."] = true
L["Inspected Characters"] = true
L["Edit template"] = true
L["Edit talents"] = true
L["Toggle edition of the template."] = true
L["Toggle editing of talents."] = true

L["Templates"] = true
L["Actions"] = true
L["You can edit the name of the template here. You must press the Enter key to save your changes."] = true
L["There is already a template named \"%s\" for this class. Please enter another name."] = true

L["Remove all talent points from this tree."] = true
L["Take back the last change"] = true
L["%s (%d)"] = true
L["Level %d"] = true
L["%d/%d"] = true
L["You have %d talent |4point:points; left"] = true
L["Are you sure that you want to learn \"%s (%d/%d)\" ?"] = true
L["Do you want to apply the template \"%s\" (%s)? This spends %d talent |4point:points;."] = true

L["Switch to this Spec"] = true
L["View Pet Spec"] = true

L["New Template"] = true
L["Empty"] = true

L["Apply template"] = true
L["Copy template"] = true
L["Delete template"] = true
L["Set as target"] = true
L["Clear target"] = true
L["Compare with"] = true
L["Stop comparing"] = true
L["%d |4difference:differences; from %s"] = true

L["Sorry, I can't apply this template because you don't have enough talent points available (need %d)!"] = true
L["Sorry, I can't apply this template because it doesn't match your pet's class!"] = true
L["Sorry, I can't apply this template because it doesn't match your class!"] = true
L["Nothing to do"] = true

L["Inspection of %s"] = true
L["Copy of %s"] = true
L["Target: %s"] = true
L["Imported"] = true

L["The given template is not a valid one!"] = true
L["Error while applying talents! some of the request talents were not set!"] = true
L["Error! Talented window has been closed during template application. Please reapply later."] = true
L["Template applied successfully, %d talent points remaining."] = true
L["\"%s\" does not appear to be a valid URL!"] = true

L["Import template ..."] = true
L["Enter the complete URL of a template from Blizzard talent calculator or wowhead."] = true

L["Export template"] = true
L["Send to ..."] = true
L["Enter the name of the character you want to send the template to."] = true
L["Do you want to add the template \"%s\" that %s sent you ?"] = true

L["Options ..."] = true

L["URL:"] = true
L["Talented has detected an incompatible change in the talent information that requires an update to Talented. Talented will now Disable itself and reload the user interface so that you can use the default interface."] = true
L["WARNING: Talented has detected that its talent data is outdated. Talented will work fine for your class for this session but may have issue with other classes. You should update Talented if you can."] = true
L["View glyphs of alternate Spec"] = true
L["Click on a slot to choose a glyph."] = true
L[" (alt)"] = true
L["The template '%s' had inconsistencies and has been fixed. Please check it before applying."] = true

L["Lock frame"] = true
L["Can not apply, unknown template \"%s\""] = true

L["Glyph frame policy on spec swap"] = true
L["Select the way the glyph frame handle spec swaps."] = true
L["Keep the shown spec"] = true
L["Swap the shown spec"] = true
L["Always show the active spec after a change"] = true

L["General options"] = true
L["Glyph frame options"] = true
L["Display options"] = true
L["Add bottom offset"] = true
L["Add some space below the talents to show the bottom information."] = true

L["Right-click to activate this spec"] = true

L["The following templates are damaged. They stay saved, but Talented can't show them:"] = true
