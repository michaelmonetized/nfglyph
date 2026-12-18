# nfglyph

A fast TUI glyph picker for Nerd Fonts and emojis. Built with Bun and raw ANSI escape codes.

![screenshot](screenshot.png)

## Features

- **50k+ glyphs** - Unicode symbols, system emojis, and full Nerd Font Private Use Area
- **Vim motions** - `hjkl`, `gg`/`G`, `0`/`$`, `Ctrl-d`/`Ctrl-u`
- **Fuzzy name & hex search** - Filter by glyph name (`/arrow`, `/fa`) or hex codepoint (`/e0b0`, `/u+e0b0`)
- **Instant copy** - Press `Enter` to copy the glyph or `y` to copy its hex codepoint
- **Zero dependencies** - Just Bun

## Install

```bash
# Clone
git clone https://github.com/michaelmonetized/nfglyph.git
cd nfglyph

# Make executable and link to PATH
chmod +x nfglyph
ln -sf "$PWD/nfglyph" ~/.local/bin/nfglyph
```

Requires [Bun](https://bun.sh) runtime.

## Usage

```bash
nfglyph              # Open interactive glyph picker
nfglyph --help       # Show CLI options and keybindings (-h)
nfglyph --version    # Print version (-V)
```

Set `NFGLYPH_DATA=/path/to/glyphs.json` to load a custom glyph catalog instead of the bundled `.nfglyph-data/glyphs.json`.

### Keybindings

| Key | Action |
|-----|--------|
| `h` `j` `k` `l` | Navigate |
| `0` | Start of row |
| `$` | End of row |
| `gg` | Jump to top |
| `G` | Jump to bottom |
| `Ctrl-d` | Half page down |
| `Ctrl-u` | Half page up |
| `/` | Fuzzy search by name or hex codepoint (`u+XXXX`) |
| `Enter` | Copy glyph to clipboard |
| `y` | Copy hex codepoint to clipboard |
| `Esc` | Exit search / clear filter |
| `q` / `Ctrl-c` | Quit |

## tmux Integration

Add to your `~/.tmux.conf` for a floating popup:

```bash
bind-key g display-popup -E -w 80% -h 80% -T "Glyph Picker" "nfglyph"
```

Then `<prefix> g` opens the picker.

## Unicode Ranges

- Misc Symbols (U+2600–U+26FF)
- Dingbats (U+2700–U+27BF)
- Emoticons (U+1F600–U+1F64F)
- Misc Pictographs (U+1F300–U+1F5FF)
- Transport/Map (U+1F680–U+1F6FF)
- Supplemental Pictographs (U+1F900–U+1F9FF)
- Nerd Fonts BMP PUA (U+E000–U+F8FF)
- Nerd Fonts Supplementary PUA (U+F0000–U+F1AF0)

## License

MIT
