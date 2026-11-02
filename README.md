# Hyprwhspr Voice Overlay

A desktop voice visualizer for [hyprwhspr](https://github.com/goodroot/hyprwhspr), built as a
[DankMaterialShell](https://danklinux.com) **desktop widget**. It appears while hyprwhspr is
recording, follows your voice, and disappears shortly after you stop.

![screenshot](screenshot.png)

## Styles

- **Equalizer**: a mirrored row of rounded bars that swells toward the middle, like classic
  voice assistants. Each bar moves on two randomized sine waves, so the motion never visibly
  loops.
- **Astral**: a ribbon of twinkling stardust over a planet horizon.
  - Quiet speech stays soft. Loud moments bloom, with larger grains, white-hot cores and a
    nebula band of light, and a sudden loud syllable sets off a flash and a burst of sparks.
  - At peaks, motes break off the crest and drift away.
  - Faint lines briefly join nearby stars, and at loud peaks they chain into small
    constellations.
  - The dark limb of a planet rises behind the ribbon, with an atmosphere rim that brightens
    with your voice. It keeps the stars readable over busy wallpapers.
  - In light mode it switches to a pale planet with ink-toned stars.

Pick the style in the widget's settings. Each style shows its own settings; the layout,
visibility and response settings are shared.

## Behavior

- **Recording**: the visualizer animates, frame-synced, with a pulsing mic glyph in the corner.
- **After recording stops**: a short exit animation plays (450 ms by default), then animation
  stops completely. Astral can dissolve, collapse, fade or vanish instantly.
- **Idle**: controlled by *When not recording*:
  - **Show dim placeholder** (default): a faint outlined panel, so you can move and resize the
    widget without dictating.
  - **Hidden (overlay only)**: fully transparent until recording starts.

Both styles share the same signal processing. Auto gain adapts to your recent loudness, so
normal speech uses the full range on any microphone, and a noise gate keeps room noise from
moving the visualizer.

Like all DMS desktop widgets it lives on the background layer, visible on the desktop and (with
*Show on overview*) on the overview. It doesn't float above application windows.

## Data source

hyprwhspr's IPC files in `$XDG_RUNTIME_DIR/hyprwhspr` (or `~/.config/hyprwhspr` on older
hyprwhspr releases): `recording_status` exists while recording, and `audio_level` holds the live
`0.000`–`1.000` mic level.

The widget runs no processes. Directory watchers (inotify) report when recording starts and
stops, so nothing polls while idle. While recording, `audio_level` is read in-process about 16
times a second.

## Settings

| Section | Settings |
| --- | --- |
| Style | Equalizer / Astral |
| Layout & visibility | Width, Height, When not recording, Exit animation (Astral), Exit duration, Active opacity, Idle opacity, Mic glyph, Background panel |
| Response | Sensitivity, Auto gain, Motion speed, Center swell; Astral adds Voice reactivity, Ripple spread, Peak brightness, Onset sparkle |
| Equalizer | Bars, Color (Primary / Secondary / Primary → Secondary sweep / Error / Custom), Custom color |
| Astral: Stardust ribbon | Stars, Ribbon height, Star size, Twinkle, Nebula glow |
| Astral: Drifting motes | Drift amount, Drift speed, Max motes |
| Astral: Constellation links | Connections (Off / Sparse / Woven / Dense), Link reach, Link lifetime, Constellations at peaks |
| Astral: Horizon | Planet horizon, Horizon opacity, Horizon darkness, Planet size, Rim glow, Appearance (Auto / Dark / Light) |
| Astral: Colors | Palette (Theme, Theme duo, Theme primary, Astral, Ember, Custom) + three custom colors |
| Astral: Performance | Glow quality (Full / Soft / Minimal), Frame rate cap |

Sections are collapsible: click a section header to open or close it. Only *Layout &
visibility* starts open, and the widget remembers which sections you left open.

Theme colors follow your DankMaterialShell palette and update when the wallpaper or theme
changes.

## Install / use

```bash
git clone https://github.com/lucianosrp/HyprwhsprVoiceOverlay ~/.config/DankMaterialShell/plugins/HyprwhsprVoiceOverlay
dms restart   # desktop plugins are compiled at shell start
```

Desktop plugins are **not** enabled from the plugin list. Add the widget from the
DankMaterialShell desktop-widget controls (Settings → Widgets, or the desktop widget picker),
then drag or resize it and toggle *Show on overview* / *Click-through* as desired.

## Preview / tuning in a browser

`preview/index.html` loads the same `styles/AstralEngine.js` as the widget, with a synthetic
speech signal, a live-mic mode and sliders for the Astral settings. Open it directly in a browser
to try looks before changing the widget.

`preview/screenshot.html` regenerates `screenshot.png` deterministically (seeded, both styles on
a plain background):
`google-chrome-stable --headless --allow-file-access-from-files --window-size=1280,800 --screenshot=screenshot.png "file://$PWD/preview/screenshot.html#11"`.

## Implementation notes

- `HyprwhsprVoiceOverlay.qml` owns everything shared: hyprwhspr state, sizing, opacity, the
  background panel and the mic glyph. It loads one of `styles/EqualizerStyle.qml` or
  `styles/AstralStyle.qml`.
- `styles/AstralEngine.js` is plain ES2017 with no QML or DOM dependencies, and uses only
  Canvas 2D calls that behave the same in QML's `Canvas` and HTML `<canvas>`. Both styles use
  its signal stage (auto gain, noise gate, attack/release, exit timing).
- Animation is a `FrameAnimation`: frame-synced and dt-correct, and it runs only while
  recording or exiting. The equalizer's bars are absolutely positioned, so per-frame height
  changes never trigger layout passes.
- Astral costs about 3.5 ms per frame (Minimal/Soft glow) to 4.5 ms (Full glow) in QML's JS
  engine at 760×260 with default settings, only while animating.
- `DesktopPluginComponent` doesn't support `defaultWidth`/`defaultHeight`, only
  `minWidth`/`minHeight`; the default size comes from the instance's saved position.

## Requirements

- DankMaterialShell ≥ 1.5.0
- hyprwhspr

## License

MIT
