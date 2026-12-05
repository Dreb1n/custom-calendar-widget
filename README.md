# Custom Calendar and Clock Plasmoid for KDE Plasma 6

[![KDE Plasma 6](https://img.shields.io/badge/KDE%20Plasma-6.0%2B-blue.svg?logo=kde)](https://kde.org/plasma-desktop/)
[![License: GPL-2.0-or-later](https://img.shields.io/badge/License-GPL--2.0--or--later-green.svg)](LICENSE)
[![Version](https://img.shields.io/badge/Version-1.6.0-orange.svg)](https://github.com/Dreb1n/custom-calendar-widget/releases)

A highly customizable, multi-row calendar and digital clock desktop widget (plasmoid) designed for **KDE Plasma 6**.

Configure individual rows with custom date/time format specifiers, typography, colors, opacities, text effects, and timezones. Includes a live system font preview picker, interactive color pickers, and JSON design preset import/export.

---

## ✨ Features

- 🔷 **Custom Vector Shape Rendering**: Add custom 2D geometric shapes (**Circle, Square/Rectangle, Triangle, Pentagon, Hexagon, Heptagon, Octagon, Nonagon, Decagon**) directly to your desktop layout stack. Customize pixel width & height, fill colors/media, opacity, alignment, 2D X/Y spatial offsets, rotation, click commands, and stacked effects.
- 🎨 **Stackable Text & Shape Effects (New in 1.6.0)**: Combine multiple effects on any row or shape at the same time (backwards compatible with single-effect presets and DBus scripts):
  - **Neon Glow**, **Drop Shadow**, and **Normal Shadow** (GPU `MultiEffect` with on-demand mask caching)
  - **Outer Stroke** (compiled Qt 6 `.qsb` GPU Euclidean distance shader, strictly outer-only so semi-transparent or unfilled text reveals what is underneath)
  - **Inner Shadow** (compiled Qt 6 `.qsb` GPU interior shadow shader)
  - **Fire** (DOOM-style procedural fire rising from letter/shape tops, with customizable hue matching text color at the base and adjustable speed `0.1x–2x`)
  - **Sheen** (45° animated diagonal light blade sweeping across masked text/shapes, with customizable color and speed `0.1x–2x`)
- 🎞️ **Independent Fills & Masked Overlays**: Set per-row fill modes (**None**, **Solid Color**, or **Image/GIF/Video**) and masked overlay layers (**Solid Color** or **Image/GIF/Video**) with independent opacity.
- 📤 **JSON Design Preset Import & Export**: Effortlessly share, backup, or load complete design presets (fonts, colors, background styles, and row configurations) via JSON files or one-click clipboard copying, with an interactive security audit dialog for imported click commands.
- 🎨 **Live System Font Picker**: Preview and select any installed system font directly from a drop-down menu rendered in each font's native typeface.
- 🖌️ **Interactive Color Pickers**: Clickable color preview swatches integrated with native system `ColorDialog` for background, text, and effect colors.
- 🔍 **Clean Transparent Default Design**: Seamlessly blends into your desktop wallpaper with centered white typography out of the box.
- 🕒 **Live Multi-Timezone & Multi-Locale Support**: Assign independent IANA timezones (e.g. `UTC`, `Asia/Tokyo`, `America/New_York`) and locales (e.g. `ja_JP`, `fr_FR`, `de_DE`, `es_ES`) to individual rows, backed by Plasma's `time` engine and DST-aware resolution.
- 🖱️ **Per-Row Click Actions & Inline Script Polling**: Assign executable click commands or per-row polling commands (`scriptCommand`, interval, prefix/suffix, regex extraction) to individual rows.
- 📝 **Per-Row Customization**:
  - Custom format strings with bracket escaping `[text]`.
  - Independent font family selection (overriding global font).
  - Font size (1px - 1000px) and font weight (Light 300 to Black 900).
  - Top Margin (-1000px to +1000px), Left Offset (-1000px to +1000px), center-relative positioning, and rotation (`-360°` to `+360°`).
  - Letter Spacing (-1000px to +1000px) for kerning adjustment.
  - Natural z-index layer ordering (lower rows render on top of higher rows).
  - Horizontal alignment (Left, Center, Right).
  - Per-row opacity adjustments (0% - 100%).
- 🖼️ **Background Modes**: Choose between **Transparent**, **Blurred Glass**, or **Solid Color** with customizable radius and opacity.
- ⚡ **High Performance & Low Resource Footprint**: Built with lazy-loaded effects, on-demand mask FBOs, compiled `.qsb` fragment shaders, coalesced configuration reloads, and an ICU `Intl.DateTimeFormat` engine.

---

## 💡 External Scripts & System Monitoring

Extend your desktop widgets beyond clocks and calendars with background scripts, system telemetry, and external API integrations:

- 🖥️ **Live Telemetry Dashboards**: Display real-time CPU Temperature, RAM Usage, Disk Space, and GPU Load/Temp directly on your desktop.
- 🌦️ **Weather & External APIs**: Fetch and display live local weather metrics automatically.
- ⚙️ **GUI Script Scheduler**: Configure scripts in the widget settings (**External Scripts** tab) to trigger on boot or refresh periodically (1 min to 24 hours).
- 🔌 **CLI & DBus Automation**: Dynamically modify widget properties, add/remove rows, or push live updates from shell/Python scripts or systemd timers.

👉 **Check out the [`examples/ README`](examples/README.md) for full CLI helper documentation, API reference, and ready-to-use monitoring scripts.**

---

## 📖 Format Token Reference Table

> [!TIP]
> ### 🔤 Escaping Literal Text with Square Brackets `[...]`
> Any text enclosed inside square brackets `[Like This]` is treated as **literal text** and will not be parsed as date/time format tokens.
> 
> **Why is this necessary?**
> Letters like `d`, `m`, `y`, `h`, `i`, `s`, `a`, `w`, `x` are active format tokens. If you want to write words containing those letters (such as `"of"`, `"in"`, `"at"`, `"Day"`, `"Week"`), enclose them in brackets so the formatter does not replace those letters with numbers or dates:
> - `do [of] MMMM, yyyy` ➔ **1st of August, 2026** *(without `[of]`, the `d` in `"of"` would print the day number!)*
> - `HH:i [in] TZ` ➔ **14:32 in Europe/London** *(without `[in]`, the `i` would print the minutes again!)*
> - `[Day] dddd, [Week] W` ➔ **Day Saturday, Week 34**

| Token | Description | Example Output |
| :--- | :--- | :--- |
| `dddd` / `EEEE` | Full day of week | `Saturday` |
| `ddd` / `EEE` | Short day of week | `Sat` |
| `mmmm` / `MMMM` | Full month name | `August` |
| `mmm` / `MMM` | Short month name | `Aug` |
| `mm` / `MM` | Zero-padded month | `08` |
| `yyyy` / `YYYY` | Full 4-digit year | `2026` |
| `yy` / `YY` | 2-digit year | `26` |
| `do` | Day of month with ordinal suffix | `1st`, `2nd`, `3rd`, `14th` |
| `dd` | Zero-padded day of month | `01` |
| `d` | Single/double digit day of month | `1` |
| `HH` | Zero-padded 24-hour clock | `09` |
| `H` | 24-hour clock | `9` |
| `hh` | Zero-padded 12-hour clock | `09` |
| `h` | 12-hour clock | `9` |
| `i` / `MN` | Zero-padded minutes | `05` |
| `ss` | Zero-padded seconds | `08` |
| `s` | Seconds | `8` |
| `A` | Uppercase AM/PM | `AM` / `PM` |
| `a` | Lowercase am/pm | `am` / `pm` |
| `WW` | Zero-padded ISO week number | `31` |
| `W` | ISO week number | `31` |
| `TZ` | Target timezone name | `Asia/Tokyo` |
| `X` | Unix epoch timestamp in seconds | `1785579846` |

### Example Format Strings:
- `dddd` ➔ `Saturday`
- `dd mmm yyy` ➔ `01 Aug 2026`
- `do [of] MMMM, yyyy` ➔ `1st of August, 2026`
- `HH:i:ss` ➔ `14:32:05`
- `hh:i A ([Timezone:] TZ)` ➔ `02:32 PM (Timezone: Asia/Tokyo)`
- `[Week] W - dddd` ➔ `Week 34 - Saturday`

---

## 🚀 Installation

### Option 1: Via KDE Plasma (Recommended)
1. Right-click your desktop or panel ➔ **Add Widgets...**
2. Click **Get New Widgets...** ➔ **Download New Plasma Widgets**
3. Search for **Custom Calendar and Clock Widget**
4. Click **Install**.

### Option 2: CLI Installation (`.plasmoid` package)
Download the latest `.plasmoid` bundle from the [Releases](https://github.com/Dreb1n/custom-calendar-widget/releases) page and run:

```bash
kpackagetool6 --type Plasma/Applet --install org.kde.customcalendarwidget.plasmoid
```

To upgrade an existing installation:
```bash
kpackagetool6 --type Plasma/Applet --upgrade org.kde.customcalendarwidget.plasmoid
```

### Option 3: Install from Source
```bash
git clone https://github.com/Dreb1n/custom-calendar-widget.git
cd custom-calendar-widget
kpackagetool6 --type Plasma/Applet --install .
```

---

## 🛠️ Development & Building

### Project Structure
```
org.kde.customcalendarwidget/
├── metadata.json                     # Plasma 6 applet metadata
├── contents/
│   ├── config/
│   │   ├── main.xml                  # KConfig schema defaults
│   │   └── config.qml                # Configuration categories model
│   └── ui/
│       ├── main.qml                  # Main widget container, timers & DBus API
│       ├── RowItem.qml               # Per-row / shape renderer & stacked effects
│       ├── RowGlyphBase.qml          # Shared text / vector shape glyph primitive
│       ├── MaskedMediaLayer.qml      # Shared fill & masked image/video overlay layer
│       ├── DoomFireEffect.qml        # Procedural DOOM-style fire canvas renderer
│       ├── SheenEffect.qml           # Animated 45° diagonal sheen sweep
│       ├── DateFormatter.js          # Optimized date & timezone formatting engine
│       ├── DoomFire.js               # Fire grid simulation & hue-shifted palette
│       ├── WidgetHelpers.js          # Row CRUD, normalization, SVG & security audit
│       ├── shaders/
│       │   ├── outer_stroke.frag     # Outer-only Euclidean distance stroke GLSL
│       │   ├── outer_stroke.frag.qsb # Compiled Qt 6 shader
│       │   ├── inner_shadow.frag     # Interior shadow GLSL
│       │   └── inner_shadow.frag.qsb # Compiled Qt 6 shader
│       └── config/
│           ├── ConfigGeneral.qml     # Appearance & rows KCM page
│           ├── ConfigRowDelegate.qml # Per-row / shape configuration card
│           ├── EffectStackEditor.qml # Stacked multi-effect editor
│           ├── PresetDialogs.qml     # Preset import/export & security audit dialogs
│           ├── ConfigExternalScripts.qml # Background script scheduler tab
│           ├── ConfigFormatTokens.qml    # Interactive format token reference tab
│           └── ConfigAbout.qml       # About & links tab
├── tests/
│   └── run_tests.sh                  # Automated QtTest QML unit & integration suite
└── README.md
```

### Testing & Linting
Run the automated test suite and Qt 6 `qmllint`:
```bash
bash tests/run_tests.sh
qmllint contents/ui/*.qml contents/ui/config/*.qml
```

---

## 📜 License

Distributed under the **GNU General Public License v2.0 or later (GPL-2.0-or-later)**. See [`LICENSE`](LICENSE) for more information.
