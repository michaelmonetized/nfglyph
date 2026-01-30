# nfglyph

A fast TUI glyph picker for Nerd Fonts and emojis. Built with Bun and raw ANSI escape codes.

![screenshot](screenshot.png)

## Features

- **15k+ glyphs** - System emojis + full Nerd Font Private Use Area
- **Vim motions** - `hjkl`, `gg`/`G`, `0`/`$`, `Ctrl-d`/`Ctrl-u`
- **Fuzzy search** - Filter by hex codepoint (`/e0b0` for powerline)
- **Instant copy** - Press Enter to copy glyph to clipboard
- **Zero dependencies** - Just Bun

## Install

```bash
# Clone
git clone https://github.com/YOURUSER/nfglyph.git
cd nfglyph

# Make executable and link to PATH
chmod +x nfglyph
ln -s $(pwd)/nfglyph ~/.local/bin/nfglyph
```

Requires [Bun](https://bun.sh) runtime.

## Usage

```bash
nfglyph
```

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
| `/` | Search by hex codepoint |
| `Enter` | Copy glyph to clipboard |
| `Esc` | Clear search |
| `q` | Quit |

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
