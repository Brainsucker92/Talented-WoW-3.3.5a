# Talented

A talent window for World of Warcraft 3.3.5a. It shows what your character has
learned and lets you plan builds that you can learn later.

> **Altered version.** This is a modified version of Jerry's Talented
> v2.4.6c. What differs is listed in [CHANGES.md](Talented/CHANGES.md).

## Features

- **Templates:** plan builds for any class, including hunter pets, and keep them
  under your own names.
- **Standard templates (preliminary):** the usual PvE and PvP builds for every
  class and role are included, with talents and glyphs. Copy one to change it.
- **Apply:** learn all talents of a template at once.
- **Targets:** show the ranks of a template next to your talents while you
  level.
- **Compare:** see in which talents two templates differ, also with your own
  talents or those of an inspected player.
- **Inspect:** look at another player's talents and save them as a template.
- **Sharing:** send a template to another player who uses Talented.
- **Glyphs:** templates can have glyphs; the glyph window, which is included, shows
  them, lets you choose them and names those you are missing for your target.
- **Links:** import and export templates as talent calculator links.

### Standard templates are preliminary

Their talents and glyphs are a first version. Some may be wrong, outdated or not
the best choice for your gear and your server, so **do not rely on them blindly**:
check a template before you apply it or buy glyphs for it.

You would change something? Please write a comment on the Warperia page of
Talented or [open an issue](https://github.com/Brainsucker92/Talented-WoW-3.3.5a/issues),
best with the class, the role, what you would change and why. A talent calculator
link helps.

### Talent calculators

Templates can be exported to:

| Site | Pet talents |
|---|---|
| [EvoWoW](https://wotlk.evowow.com/?talent) | yes |
| [WoTLKDB](https://www.wotlkdb.com/?talent) | yes |
| [TrueWoW](https://truewow.org/talent-calculator) | exported as an EvoWoW link |
| [Altervista](http://rpgworld.altervista.org/335/) | exported as an EvoWoW link |

Links from these sites can be imported again.

## Installation

Copy the folder `Talented` to `Interface\AddOns` and restart the game. If you
used the original before, remove `Talented_GlyphFrame` and `Talented_SpecTabs`:
both are included now.

## Usage

Open your talents as usual to get the Talented window. `/talented` opens the
options. `/talented apply NAME` applies one of your templates or a standard
template of your class, for example `/talented apply PvE DPS: Fury`.

## Development

The tests run outside the game with Lua 5.1, from the `Talented` folder:

```bash
lua5.1 tests/run.lua
```

To run only some of them, name them: `lua5.1 tests/run.lua target`.

[GLOSSARY.md](Talented/GLOSSARY.md) defines the terms used in the code.

## Donations

Talented is free and stays free. If you want to support my changes to it, you
can send Bitcoin to:

```
bc1qhss0wts2kw7uwzx3g9ggtveqz70urga2s30lt7
```

Donations are voluntary and unlock nothing. The original addon is Jerry's work.

## Credits and license

**Jerry** wrote the original Talented, published under the zlib/libpng license,
see [LICENSE](LICENSE). The bundled libraries have their own terms.
