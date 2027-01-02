# Changes

This is an altered version of Talented v2.4.6c by Jerry. It is not the original
addon.

## v2.5.1 (2027-01-02)

- The standard templates, their talents and their glyphs, are preliminary and marked
  as such now: in the "Templates" menu, below the talents, in the glyph window and in
  the question before one is applied. Do not rely on them blindly, check them before
  you use them. If you would change something, please write it in the comments on
  Warperia or open an issue on GitHub.
- Templates can have glyphs. The glyph window goes with the template in the main
  window: click on a slot of one of your templates to choose a glyph, the menu tells
  what each of them does. Without the main window there are your own glyphs as before.
- The names of the glyphs stand below their slots. If your target has other glyphs, or
  the template you compare with, those that are missing are shown in red.
- A copy of your talents takes the glyphs along, and so do templates that you send and
  links for EvoWoW, TrueWoW and WoTLKDB, also when they are imported. Players with an
  older version of Talented get the talents alone.
- The standard templates have glyphs too.
- There are two standard templates for Fire mages now: PvE DPS: Fire (FFB) for
  Frostfire Bolt and PvE DPS: Fire (Fireball), which was called PvE DPS: Fire. A
  target and `/talented apply` still find it under the old name.
- A second standard template for Protection warriors, for fights against several
  enemies: PvE Tank: Protection (Cleave).
- Templates can be compared: "Compare with" in the "Actions" menu sets any other
  template of the class beside the shown one, also your own talents, a standard
  template or an inspected player. Each talent that differs shows the other rank,
  blue if the other template has more points in it and red if it has fewer. A line
  above the talents tells how many differ.
- While you edit a template, a button in the lower right corner takes back your last
  change, also an emptied tree. Each click goes one step further back. The steps are
  kept until you log out or reload the interface.
- `/talented apply NAME` knows the standard templates of your class too.
- Templates of different classes can have the same name. If a name is taken by another
  template of the class, renaming says so and lets you change it; it used to do
  nothing without a word.
- "Apply template" asks before it spends the points, with the template, the spec and
  the number of points. Without "Confirm Learning" there is no question, as for
  single talents.

## v2.5.0 (2027-01-01)

- Talented comes with 45 standard templates: the usual level 80 builds for every
  class and each of its roles, for PvE and PvP. They are in the "Templates" menu
  below your own ones and can be applied, set as target, exported and sent. They
  can't be changed, but a copy of one can.

## December 2026

- The glyph window and the spec tabs are part of the addon; the separate addons
  `Talented_GlyphFrame` and `Talented_SpecTabs` are gone.
- New calculator links (EvoWoW, WoTLKDB, TrueWoW, Altervista) replace those of
  sites that no longer work.
- Fixed bugs in templates, targets, import and the glyph window.
- Restructured the code into separate modules (templates, talent rules,
  applying, learning, targets, links, menus, windows, tooltip).
- Other defaults: icons are 48 instead of 64 apart, there is space below the
  talents, and the glyph window shows the active spec after a change. A setting
  that was never touched changes with them.
- "Send to ..." sends the template it was chosen for, Alt shows all ranks in the
  second window too, and a template opened there is checked like in the main one.
- Using a glyph brings up the active spec.
- Completed the translations and removed texts that are no longer used.
- "Always edit" and profile changes take effect immediately.
- Matching glyph sockets pulse.
- Added tests in `tests/`.
