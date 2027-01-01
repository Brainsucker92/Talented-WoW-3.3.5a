# Talented

A window for talents in WoW 3.3.5a: it shows what a character has learned and plans builds that can
be learned later. These are the words for what it does, independent of the names in the code.

## Language

**Template**:
A build with a name: the class, the rank of every one of its talents and its **Glyphs**. The builds of
characters and of hunter pets are both templates.
_Avoid_: spec (that is what a character has learned), talent set

**Spec**:
One of the two sets of talents a character has learned. Exactly one is the active one, and new talents
always go there.
_Avoid_: talent group, alternate

**Saved Template**:
A **Template** the player keeps under a name of its own. It can be edited, for any class, and every
character has it. Templates of different classes may have the same name.
_Avoid_: stored template, database entry

**Standard Template**:
A **Template** that comes with Talented: a usual build of a class for one of its roles, in PvE or PvP. It
is the same for every player and can't be changed; a copy of it is a **Saved Template**. They are all
preliminary, and the windows say so.
_Avoid_: default template, preset

**Learned Template**:
The **Template** of someone who has really learned it: of a **Spec**, of the pet or of an inspected
player. It changes only when they learn something. That of a pet stays when the pet is gone.
_Avoid_: current template (that is the one in the window)

**Inspected Template**:
The **Learned Template** of another player, as it was when they were last inspected. The next
inspection replaces it; giving it a name keeps it as a **Saved Template**.

**Damaged Template**:
A **Saved Template** that can't be read. It stays saved as it is and is named at login, but can't be
shown.
_Avoid_: invalid template (that one can be read, but breaks the talent rules)

**Target**:
The **Saved Template** or **Standard Template** whose ranks stand beside the talents of a **Spec** or of a pet, as the build to
work towards. Under a new name it stays the target, a deleted one is none any more. A pet is known by
its name and its talent tree.
_Avoid_: goal, compared template (that is the one of a **Comparison**)

**Comparison**:
Looking at the **Template** in the **Main Window** beside another one of its class, the compared
template: each talent that differs shows the rank it has there. It is not saved and hides the **Target**
as long as it lasts. It goes on when another template of the class is opened.
_Avoid_: difference (that is a single talent with another rank)

**Glyphs**:
Up to three major and three minor ones that belong to a **Template**, each of them once and only of its
class; pets have none. For a **Spec** they are those that are really in its slots. Where the glyph sits
does not matter when glyphs are compared.
_Avoid_: glyph set (the client calls that of a **Spec** so)

**Missing Glyph**:
A glyph of the **Target**, or of the other template in a **Comparison**, that the shown template does not
have. The glyph window names it at a slot where it could go.

**Glyph Window**:
The window with the six slots. It goes with the **Template** in the **Main Window**; alone it shows the
glyphs of a **Spec**. Real glyphs are put in and taken out here as in the game itself, those of other
templates are only chosen.

**Twins**:
Two pet talents that share one square, such as Dash and Dive. A pet has only one of them, and points
always belong to that one.

**Main Tree**:
The one talent tree that is clearly ahead of the others in points. An evenly spread build has none.
_Avoid_: primary tab, primary (that is the first **Spec**)

**Point Limit**:
The number of points a character or a pet has at the highest level. It only holds back editing if the
player wants it to; a **Template** with more points is not wrong.
_Avoid_: talent cap as a rule, maximum

**Kind**:
What a **Template** shows: the talents of a **Spec** or of a pet, a **Saved Template**, a **Standard
Template** or an **Inspected Template**. The kind decides what the player may do with it.
_Avoid_: type, status

**Edit**:
Change the ranks of a **Template** that was not learned. It costs nothing, and the player can take it back
step by step until the end of the session.
_Avoid_: learn

**Learn**:
Spend a real point on a talent of the active **Spec** or of the pet. It can't be taken back in the
window.
_Avoid_: edit (that changes a **Saved Template** and costs nothing)

**Apply**:
**Learn** all talents of a **Template** at once, after a question. Talents that were learned before stay; a
template that can't be learned completely is refused, without a question. Glyphs are not put in.
_Avoid_: activate (that switches the **Spec**), load

**Apply Run**:
The time from the first point sent until the server's answer. The window can't be used meanwhile; it
also ends when the window is closed.

**Template Link**:
A **Template** written as the address of a talent calculator on the web. Reading one gives a complete
template or the reason why there is none.
_Avoid_: URL alone, code

**Learner**:
Whoever has learned talents: a **Spec** of the character, the pet or an inspected player. A **Template**
says how the points are to be spent, a learner has really spent them.
_Avoid_: unit, owner, talent group

**Main Window**:
The window that opens with the talents key. It has everything around the talents: buttons, name, points
and tabs. Only here can a **Template** be changed, learned or applied.
_Avoid_: base frame

**Second Window**:
A window with talents alone, to look at one **Template** beside another. It opens with Shift.
_Avoid_: alternate view (alternate was once a **Spec**)

**Mode**:
Whether a window only shows its **Template** ("view") or lets one change it ("edit"). Each window has
its own template and its own mode.
_Avoid_: state, lock

**Display**:
What a window shows of a **Template** in a **Mode**: which talents are open, their colors, the names,
points and buttons around them.
_Avoid_: view (that is the painted window)
