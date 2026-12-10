# SC-DOS

An original DOS for the RP2A03, inspired by Apple DOS 3.3’s command feel (no Apple source is used).

## V0.2

- Mapper 0 / PRG-ROM 32KB / PRG-RAM 8KB / CHR-RAM 8KB
- Family BASIC Keyboard
- Groria system font
- `]` prompt and line editing
- Commands: `HOME` `HELP` `VER` `CATALOG` `TYPE` `BLOAD` `BRUN`
- Shell and DOS kernel split (so SC-BASIC can call the kernel later)

Read-only ROM disk contains README and executable DEMO. SD backend is still a stub. Binaries load into $6000–$7FFF and BRUN calls their entry point; programs must return with RTS.

## Memory map

| CPU | Size | Use |
|-----|------|-----|
| `$0000–$007F` | 128 B | Kernel / shell zero page |
| `$0080–$00FF` | 128 B | BIOS zero page (console / keyboard) |
| `$0100–$01FF` | 256 B | CPU stack |
| `$0200–$07FF` | 1.5 KB | BSS (line buffer, VRAM queue) |
| `$6000–$7FFF` | 8 KB | PRG-RAM (reserved; disk / apps later) |
| `$8000–$BFFF` | 16 KB | BIOS, shell, RODATA, Groria font blob |
| `$C000–$FFF9` | ~16 KB | DOS kernel + disk backends |
| `$FFFA–$FFFF` | 6 B | NMI / RESET / IRQ vectors |

| PPU (CHR-RAM) | Use |
|---------------|-----|
| `$0000–$0FFF` | Groria font (tile ≈ ASCII for `$20–$7E`; `©` = `$A9`) |
| `$1000–$1FFF` | Reserved |

Cartridge: Mapper 0, PRG-ROM 32 KB, PRG-RAM 8 KB, CHR-RAM 8 KB.

## Build

```bash
make          # -> build/sc-dos.nes
make test     # Mesen testRunner (local Mesen required)
```

Requires [cc65](https://cc65.github.io/) (`ca65` / `ld65`), Python 3, and `assets/Groria.fnt`.

## Layout

| Path | Role |
|------|------|
| `bios/` | Boot, console, keyboard, font |
| `shell/` | Interactive shell (banner, prompt, line edit) |
| `kernel/` | DOS kernel (`dos_exec_line` and builtins) |
| `disk/` | Disk abstraction (`romdisk` / `sddisk` backend) |
| `docs/` | SPEC / ROADMAP |

## Credits

`©SPAGHETTI COMPUTER`

**Groria** — bitmap font by [Hügelton Instruments](https://github.com/hugelton), licensed under the [SIL Open Font License (OFL)](https://openfontlicense.org/). Source file: `assets/Groria.fnt`.
