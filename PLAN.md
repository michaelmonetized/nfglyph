# NFGlyph - Development Plan

## Project Overview

NFGlyph is a fast TUI (Terminal User Interface) glyph picker for Nerd Fonts and emojis. Built with Bun and raw ANSI escape codes, it provides Vim-style navigation and fuzzy search across 15k+ glyphs with instant clipboard copy functionality.

## Current State

- **Status**: Functional MVP
- **Tech Stack**: Bun runtime, raw ANSI escape codes
- **Features**:
  - Vim motions (hjkl, gg/G, Ctrl-d/Ctrl-u)
  - Hex codepoint search
  - Clipboard copy on Enter
  - Zero dependencies
- **Supported Ranges**: System emojis + full Nerd Font PUA (U+E000-U+F8FF, U+F0000-U+F1AF0)

## Phase 1: Polish and Stability (Weeks 1-2)

### Goals
- Improve search functionality
- Enhance visual feedback
- Add configuration options

### Deliverables
- [ ] Fuzzy name search (not just hex codepoints)
- [ ] Glyph name/description display
- [ ] Category filtering (icons, emojis, powerline, etc.)
- [ ] Configurable color scheme
- [ ] Recently used glyphs section
- [ ] Favorites/bookmarks system

### Technical Tasks
- Glyph metadata database (names, categories)
- Fuzzy matching algorithm
- Config file support (~/.config/nfglyph)
- Persistent storage for favorites/recents

## Phase 2: Extended Features (Weeks 3-4)

### Goals
- Add preview and exploration modes
- Improve tmux/terminal integration
- Support more Unicode ranges

### Deliverables
- [ ] Large preview mode for selected glyph
- [ ] Codepoint info panel (hex, decimal, UTF-8 bytes)
- [ ] Direct tmux popup integration command
- [ ] Multi-select and batch copy
- [ ] Custom glyph ranges via config
- [ ] Font detection/recommendation

### Technical Tasks
- Unicode block metadata
- Multi-glyph clipboard formatting
- tmux control mode integration
- Terminal capability detection

## Phase 3: Distribution and Community (Weeks 5-6)

### Goals
- Simplify installation
- Create documentation
- Build community presence

### Deliverables
- [ ] Homebrew formula
- [ ] npm/bunx global install option
- [ ] AUR package
- [ ] Comprehensive man page
- [ ] GIF demo in README
- [ ] GitHub Actions CI/CD

### Technical Tasks
- Cross-platform build testing
- Package manager submission
- Automated release workflow
- Performance benchmarking

## Success Metrics

- Search latency < 10ms for 15k+ glyphs
- Startup time < 100ms
- Memory usage < 50MB
- GitHub stars: 200+ within 6 months
- Homebrew installs: 100+/month

## Timeline Summary

| Phase | Duration | Key Milestone |
|-------|----------|---------------|
| Phase 1 | 2 weeks | Fuzzy search + favorites |
| Phase 2 | 2 weeks | Preview mode + multi-select |
| Phase 3 | 2 weeks | Package manager distribution |
| **Total** | **6 weeks** | **Widely installable tool** |
