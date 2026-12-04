# Collector

A [Forma](https://github.com/RAMRaiders/Forma) theme for a retro collection, kept as a collector
keeps one.

- **Home: a display cabinet.** Each kind of system (consoles, handhelds, computers…) is a
  compartment, its machines standing on its shelves (most games first, bigger when it holds
  few) and a brass plate saying what it holds. The selected one is lit; left and right go along
  the cabinet.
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

`dist/collector/` then holds `theme.pck` and `addon.json`: a Forma theme add-on, installed by
copying it to `/userdata/system/forma/addons/collector/`.

## Credits

See [CREDITS.md](CREDITS.md).
