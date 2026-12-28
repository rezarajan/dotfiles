#!/usr/bin/env python3
"""Quickshell bar tokens -> <repo>/quickshell/themes/<color scheme>.json.

One file per scheme, named like kdeglobals' ColorScheme, so the running bar
follows the desktop by reading that one key - no script in the light/dark
toggle."""
import json
from pathlib import Path

import palette
from colormix import mix

OUT = Path(__file__).resolve().parents[4] / "quickshell" / "themes"
T = palette.THEME

OUT.mkdir(parents=True, exist_ok=True)
for i, P in enumerate((palette.DARK, palette.LIGHT)):
    c, s = P["colors"], P["scheme"]
    tokens = {
        "dark": i == 0,
        "bg": c["bg"],
        "surface": mix(c["bg"], c["fg"], 0.07),
        "surfaceHover": mix(c["bg"], c["fg"], 0.14),
        "fg": c["fg"],
        "fgDim": s["fg_inactive"],
        "accent": c["accent"],
        "accentAlt": s["accent_hover"],
        "onAccent": palette.ON_ACCENT,
        "negative": s["negative"],
        "neutral": s["neutral"],
        "positive": s["positive"],
        "link": s["link"],
        # as opaque as the windows around the bar (Ghostty, KDE apps): any
        # thinner and the wallpaper tints it away from the palette
        "panelAlpha": 0.92,
        "popupAlpha": 0.92,
        "otherLookAndFeel": T["lnf"][1 - i],
    }
    path = OUT / f"{T['scheme'][i]}.json"
    path.write_text(json.dumps(tokens, indent=2) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote quickshell/themes/{path.name}")
