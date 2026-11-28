# Lonely Island disassembly

A disassembly of **Lonely Island**, a VT03 (V.R. Technology "OneBus") famiclone
cartridge game, that rebuilds a byte-identical ROM — plus tools and research
toward an IPS patch that converts it into a standard NES game.

Documentation is being written; see `docs/` as it lands.

## Building

You need your own dump of the game (128 KiB PRG, NES 2.0 mapper 256 submapper 15,
CRC32 `4F9A5507`) at `rom/Lonely_Island.nes`, Python 3, and cc65 (`ca65`/`ld65`).

```
python3 tools/build.py
```

produces `build/lonely_island.nes` (identical to the original) and
`build/lonely_island_plain.nes` (opcodes descrambled, submapper 0).
