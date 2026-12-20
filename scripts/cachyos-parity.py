"""Which CachyOS packages does a built NixOS system NOT provide?

usage: parity.py <provides.tsv> <explicit.txt> <profile-dir>...
A package counts as provided when ANY of its /usr/bin binaries or .desktop
files exists (by name) in one of the profile dirs (bin/, share/applications/).
Packages that ship neither (libs, firmware, fonts, meta) are listed apart.
"""
import collections
import os
import sys

provides_tsv, explicit_txt, *profiles = sys.argv[1:]

have_bin, have_desktop = set(), set()
for prof in profiles:
    for sub, dst in (("bin", have_bin), ("share/applications", have_desktop)):
        d = os.path.join(prof, sub)
        if os.path.isdir(d):
            dst.update(os.listdir(d))

prov = collections.defaultdict(lambda: ([], []))
for line in open(provides_tsv):
    pkg, path = line.rstrip("\n").split("\t")
    (prov[pkg][1] if path.endswith(".desktop") else prov[pkg][0]).append(os.path.basename(path))

ok, missing, nothing = [], [], []
for pkg in (l.strip() for l in open(explicit_txt)):
    bins, desks = prov.get(pkg, ([], []))
    if not bins and not desks:
        nothing.append(pkg)
        continue
    hit = [b for b in bins if b in have_bin] + [d for d in desks if d in have_desktop]
    (ok if hit else missing).append((pkg, bins[:4], desks[:2]))

print(f"provided: {len(ok)}   missing: {len(missing)}   no-bin/desktop: {len(nothing)}")
print("\nMISSING:")
for pkg, bins, desks in missing:
    print(f"  {pkg:38} {' '.join(bins)} {' '.join(desks)}")
print("\nNO BINARIES (libs/firmware/fonts/meta):")
print("  " + " ".join(nothing))
