"""Everforest — Dark and Light (soft contrast) on the shared acrylic design.

Same contract as palettes/gruvbox_dragon.py (the documented reference) and
palettes/rose_pine.py: only the colors and the artifact names differ. The
opacity tables, layout metrics and Plasma surface alphas are the DESIGN,
not the palette, so they are taken from the reference.

Source: https://github.com/sainnhe/everforest (palette.md, soft contrast, the
same backgrounds as the terminal and editor; the medium dark bg_dim and light
bg0 are used for the deepest and the brightest surface).

Accent: the dark variant takes Everforest green, the light variant aqua —
the light greens/aquas are low-contrast on cream, so text ON an accent is
the dark background in BOTH variants (6.2:1 on dark green, 4.1:1 on light
aqua) rather than the foreground.
"""
from . import gruvbox_dragon as _ref

THEME = {
    "title": "Everforest",
    "kvantum": ("EverforestDark", "Everforest"),
    "scheme": ("Everforest", "EverforestLight"),
    "gtk": ("Everforest", "Everforest-Light"),
    "cursors": ("Everforest-Cursors", "Everforest-Cursors-Light"),
    # Papirus folder overlay built by kde.nix (see rose_pine.py)
    "icons": ("Everforest-Papirus-Dark", "Everforest-Papirus-Light"),
    "plasma": ("everforest-acrylic", "Everforest Acrylic"),
    "lnf": ("everforest", "everforest-light"),
    "lnf_names": ("Everforest Dark", "Everforest Light"),
}

# ---------------------------------------------------------------- base hex
_SOFT_DK = {
    "bg_deep": "#232a2e", "bg_dim": "#293136", "bg0": "#333c43", "bg1": "#3a464c",
    "bg2": "#434f55", "bg3": "#4d5960", "bg4": "#555f66", "bg5": "#5d6b66",
    "fg": "#d3c6aa", "grey0": "#7a8478", "grey1": "#859289", "grey2": "#9da9a0",
    "red": "#e67e80", "orange": "#e69875", "yellow": "#dbbc7f", "green": "#a7c080",
    "aqua": "#83c092", "blue": "#7fbbb3", "purple": "#d699b6",
}
_SOFT_LT = {
    "bg_dim": "#e5dfc5", "bg_hard": "#fdf6e3", "bg0": "#f3ead3", "bg1": "#eae4ca",
    "bg3": "#ddd8be", "bg4": "#d8d3ba", "bg5": "#b9c0ab",
    "fg": "#5c6a72", "grey0": "#a6b0a0", "grey1": "#939f91", "grey2": "#829181",
    "red": "#f85552", "orange": "#f57d26", "yellow": "#dfa000", "green": "#8da101",
    "aqua": "#35a77c", "blue": "#3a94c5", "purple": "#df69ba",
}

# Ghostty and Zed paint these backgrounds translucently in a way that lands on
# screen darker than the hex (see TERMINAL_PAINT below). The desktop's surfaces
# are shaded by the same ratio, so its windows are the colour those two show.
TERMINAL_PAINT = 0xDD / 255
TERMINAL_OPACITY = 0.92


def _painted(colors):
    k = TERMINAL_PAINT / TERMINAL_OPACITY
    return {n: "#" + "".join(f"{round(int(v[i:i + 2], 16) * k):02x}" for i in (1, 3, 5))
            if n.startswith("bg") else v for n, v in colors.items()}


DK, LT = _painted(_SOFT_DK), _painted(_SOFT_LT)

# Roles, not names — see rose_pine.py: "dark*" are dark surfaces, "light*"
# light surfaces, "*_faded" the light-variant accents; kvantum_seed.py maps
# every reference color onto the slot of the same name.
G = {
    "dragon_bg": DK["bg_dim"],
    "dark0_hard": DK["bg0"], "dark0": DK["bg1"], "dark1": DK["bg3"],
    "dark_deep": DK["bg_deep"],
    "light0_hard": LT["bg_hard"], "light0": LT["bg0"], "light0_soft": LT["bg1"],
    "light1": DK["fg"], "light2": LT["bg4"], "light3": LT["bg5"],
    "gray": LT["grey1"], "gray_alt": DK["grey1"], "wm_gray": DK["grey0"],
    "teal_inactive": DK["grey2"],
    "aqua": DK["green"], "aqua_bright": DK["aqua"], "aqua_faded": LT["aqua"],
    "blue_bright": DK["blue"], "blue": LT["blue"], "blue_faded": LT["blue"],
    "green_bright": DK["green"], "green_faded": LT["green"],
    "red_kde": DK["red"], "red_faded": LT["red"],
    "orange_kde": DK["orange"], "orange_faded": LT["orange"],
    "green_kde": DK["green"], "purple_faded": LT["purple"], "pink": DK["purple"],
    "yellow_bright": DK["yellow"], "yellow_faded": LT["yellow"],
    "sel_link": DK["yellow"], "sel_active": LT["bg_hard"], "sel_visited": DK["grey2"],
    "white": "#ffffff", "black": "#000000",
}

# Papirus folder recolor: body, back flap, emblem tone (green, like the accent)
THEME["papirus_folders"] = {
    "front": DK["green"], "back": LT["green"], "glyph": DK["bg0"],
}

# text on an accent fill, both variants (see module docstring)
ON_ACCENT = DK["bg0"]

# same derivation as the reference: these alphas land on what KDE's
# [ColorEffects:Disabled] fade produces from the scheme
DISABLED_ALPHA_DARK = _ref.DISABLED_ALPHA_DARK
DISABLED_ALPHA_LIGHT = _ref.DISABLED_ALPHA_LIGHT

rgb = _ref.rgb

DARK = {
    "colors": {
        "bg": DK["bg_dim"],
        "fg": DK["fg"],
        "fg_bright": LT["bg0"],
        "accent": DK["green"],
        "field": DK["bg0"],
        "popup": DK["bg0"],
        "press": G["black"],
        "handle": DK["fg"],
        "handle_hover": LT["bg0"],
        "ring": G["black"],
    },
    "qt": {
        "window.color": DK["bg_dim"], "base.color": DK["bg_dim"],
        "alt.base.color": DK["bg0"], "button.color": DK["bg1"],
        "light.color": DK["bg3"], "mid.light.color": DK["bg1"],
        "dark.color": DK["bg_deep"], "mid.color": DK["bg1"],
        "highlight.color": DK["green"], "inactive.highlight.color": DK["bg3"],
        "text.color": DK["fg"], "window.text.color": DK["fg"],
        "button.text.color": DK["fg"],
        "disabled.text.color": DK["fg"] + DISABLED_ALPHA_DARK,
        "tooltip.text.color": DK["fg"], "highlight.text.color": ON_ACCENT,
        "link.color": DK["blue"], "link.visited.color": DK["purple"],
        "progress.indicator.text.color": DK["fg"],
    },
    "scheme": {
        "name": "Everforest Dark", "id": "EverforestColors",
        "bg_alt": DK["bg1"],
        "fg_active": DK["green"], "fg_inactive": DK["grey2"],
        "link": DK["blue"], "visited": DK["purple"],
        "negative": DK["red"], "neutral": DK["orange"], "positive": DK["green"],
        "accent_hover": DK["aqua"],
        "selection_fg": ON_ACCENT, "selection_alt": DK["aqua"],
        "wm_inactive_fg": DK["grey0"], "wm_inactive_blend": DK["bg3"],
    },
    "a": _ref.DARK["a"],
}

LIGHT = {
    "colors": {
        "bg": LT["bg0"],
        "fg": LT["fg"],
        "fg_bright": LT["fg"],
        "accent": LT["aqua"],
        "field": LT["bg_hard"],
        "popup": LT["bg0"],
        "press": LT["fg"],
        "handle": LT["bg_hard"],
        "handle_hover": LT["bg_hard"],
        "ring": LT["fg"],
    },
    "qt": {
        "window.color": LT["bg0"], "base.color": LT["bg0"],
        "alt.base.color": LT["bg1"], "button.color": LT["bg3"],
        "light.color": LT["bg_hard"], "mid.light.color": LT["bg1"],
        "dark.color": LT["bg5"], "mid.color": LT["bg4"],
        "highlight.color": LT["aqua"], "inactive.highlight.color": LT["bg0"],
        "text.color": LT["fg"], "window.text.color": LT["fg"],
        "button.text.color": LT["fg"],
        "disabled.text.color": LT["fg"] + DISABLED_ALPHA_LIGHT,
        "tooltip.text.color": LT["fg"], "highlight.text.color": ON_ACCENT,
        "link.color": LT["blue"], "link.visited.color": LT["purple"],
        "progress.indicator.text.color": LT["fg"],
    },
    "scheme": {
        "name": "Everforest Light", "id": "EverforestColorsLight",
        "bg_alt": LT["bg3"],
        "fg_active": LT["aqua"], "fg_inactive": LT["grey2"],
        "link": LT["blue"], "visited": LT["purple"],
        "negative": LT["red"], "neutral": LT["orange"], "positive": LT["green"],
        "accent_hover": LT["blue"],
        "selection_fg": ON_ACCENT, "selection_alt": LT["blue"],
        "wm_inactive_fg": LT["grey1"], "wm_inactive_blend": LT["bg4"],
    },
    "a": _ref.LIGHT["a"],
}

METRICS = _ref.METRICS
PLASMA = _ref.PLASMA

# ------------------------------------------------------------- terminal
# Ghostty matches Zed's "Everforest {Light,Dark} Soft (blur)" (extension
# everforest-blur.json), so terminal and editor read as one surface: Zed's
# ANSI mapping (black is a surface tint, white is
# the foreground). Zed's theme paints at alpha 0xdd, but the window it
# composites ends up at 235/255 (measured on a Zed 1.33 window: color
# contribution = color * 0xdd, alpha 0.92), so both numbers are needed.
def _term(bg, fg, black, bright_black, hues, cursor, selection):
    red, green, yellow, blue, magenta, cyan = hues
    normal = (black, red, green, yellow, blue, magenta, cyan, fg)
    return {
        "background": bg, "foreground": fg,
        "cursor-color": cursor, "cursor-text": bg,
        "selection-background": selection, "selection-foreground": fg,
        "palette": normal + (bright_black,) + normal[1:],
    }


TERMINAL = {
    "everforest-soft-dark": _term(
        _SOFT_DK["bg0"], DK["fg"], _SOFT_DK["bg_dim"], DK["grey1"],
        [DK[c] for c in ("red", "green", "yellow", "blue", "purple", "aqua")],
        DK["red"], "#5c3f4f"),
    "everforest-soft-light": _term(
        _SOFT_LT["bg0"], LT["fg"], _SOFT_LT["bg_dim"], LT["grey1"],
        [LT[c] for c in ("red", "green", "yellow", "blue", "purple", "aqua")],
        "#e66868", "#e1e4bd"),
}
