"""Colour helpers shared by generators."""


def mix(a, b, t):
    """`a` with share `t` of `b`."""
    return "#" + "".join(
        f"{round(int(a[i:i + 2], 16) * (1 - t) + int(b[i:i + 2], 16) * t):02x}"
        for i in (1, 3, 5))
