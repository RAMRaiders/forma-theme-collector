# Collector

A [Forma](https://github.com/RAMRaiders/Forma) theme for a retro collection, kept as a collector
keeps one.

- **Every page built like a game's**: a label on top, named bays under it (▸ CASE…), a dossier
  of sections on the right, dark and brass.
- **Home: the collection.** Its label (kinds, systems, all its games in brass), then a card for
  each kind of system (consoles, handhelds, computers, virtual and educational consoles…): a pile
  of the best sellers of its best-selling systems (their cartridges, discs and tapes), arranged
  once and shipped as a picture (`godot/art/piles/`), so it looks the same whoever's library and
  needs nothing scraped; under it what the player has of it. The selected card is ringed in
  brass, its pile dim behind everything like a game's fan art; left and right go along.
- **A system** as a game: its label, its best sellers where the case is, the machine where the
  footage is, its story under it, and its dossier (hardware, life, figures, a fact).
- **A system:** a page of what it is: its logo, its life (launch to last made), its hardware, a
  photo of the machine, its best sellers, a fact.
- **Its games:** while the selection moves, a shelf of spines (each game's own spine picture,
  at its own shape), with a TV of the console's day showing it. Then the game under a grading
  label (its grade out of 5), in bays: its box in 3D turned face by face (front, spine, back,
  cartridge; left and right turn it), its footage in that TV (screenshots, then its video), its
  story, and its dossier (badges for players, manual, saves, achievements and PEGI rating; the
  game, its dump check and its play record).

A Godot theme for Forma's Godot UI (`godot/`, entry `collector.gd`), split from
[Cyber](https://github.com/RAMRaiders/forma-theme-cyber)'s Collector view.

## Build

The pictures and facts of each system are Cyber's, shared rather than copied: fetch them at the
commit pinned in `scripts/cyber-systems.pin`, then pack the theme with Godot 4.7:

```sh
scripts/fetch-systems.sh
godot --headless --path scripts/godot-pack -s ../godot-pack.gd -- dist
```

The home's piles are drawn once from those pictures and committed; after changing the pin or
the arrangement (`scripts/build-piles.mjs`), draw them again:

```sh
npm install
npm run piles
```

`dist/collector/` then holds `theme.pck` and `addon.json`: a Forma theme add-on, installed by
copying it to `/userdata/system/forma/addons/collector/`.

## Credits

See [CREDITS.md](CREDITS.md).
