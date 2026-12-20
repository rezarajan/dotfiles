#!/usr/bin/env bash
# Pull kickstart.nvim upstream changes into nvim/ with a three-way merge.
#
#   scripts/sync-kickstart.sh            # merge kickstart-nvim/master
#   scripts/sync-kickstart.sh <rev>      # merge a specific upstream revision
#
# nvim/ is a vendored copy of kickstart.nvim, not a submodule or subtree.
# nvim/.kickstart-upstream records the upstream commit it was last synced to:
# that is the merge BASE. For every upstream file, the changes base -> upstream
# are merged into ours (git merge-file); our edits survive and upstream's land.
#
# ~/.config/nvim is a live link to nvim/, so a conflicted merge is NEVER written
# over the working file: it goes to <file>.kickstart-merge (with conflict
# markers) for you to resolve and move into place. Clean merges are applied.
# The base pointer only advances when nothing conflicted; after resolving by
# hand, record it yourself: git rev-parse <rev> > nvim/.kickstart-upstream
#
# See nvim/CUSTOMIZING.md for the whole workflow.
set -euo pipefail

repo="$(cd -P "$(dirname "$0")/.." && pwd)"
cd "$repo"

remote=kickstart-nvim
url=https://github.com/nvim-lua/kickstart.nvim.git
nvim_dir=nvim
base_file="$nvim_dir/.kickstart-upstream"

git remote get-url "$remote" >/dev/null 2>&1 || git remote add "$remote" "$url"
if command -v jj >/dev/null 2>&1; then
  jj git fetch --remote "$remote"
else
  git fetch "$remote"
fi

target="$(git rev-parse "${1:-$remote/master}")"
base="$(cat "$base_file")"

if [ "$base" = "$target" ]; then
  echo "Already at upstream $(git log -1 --format='%h %s' "$target")"
  exit 0
fi

echo "Upstream changes since the last sync:"
git log --oneline "$base..$target" | sed 's/^/  /'
echo

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
conflicts=0

files="$( { git ls-tree -r --name-only "$base"; git ls-tree -r --name-only "$target"; } | sort -u)"
while IFS= read -r f; do
  in_base=0 in_target=0
  git cat-file -e "$base:$f" 2>/dev/null && in_base=1
  git cat-file -e "$target:$f" 2>/dev/null && in_target=1
  ours="$nvim_dir/$f"

  if [ "$in_base$in_target" = 11 ]; then
    git show "$base:$f" >"$tmp/base"
    git show "$target:$f" >"$tmp/theirs"
    cmp -s "$tmp/base" "$tmp/theirs" && continue # upstream did not touch it
    if [ ! -e "$ours" ]; then
      echo "  skipped  $f (changed upstream, deleted here)"
      continue
    fi
    cp "$ours" "$tmp/ours"
    if git merge-file -L ours -L base -L upstream "$tmp/ours" "$tmp/base" "$tmp/theirs"; then
      cp "$tmp/ours" "$ours"
      echo "  merged   $f"
    else
      cp "$tmp/ours" "$ours.kickstart-merge"
      echo "  CONFLICT $f -> $ours.kickstart-merge"
      conflicts=$((conflicts + 1))
    fi
  elif [ "$in_target" = 1 ]; then
    if [ -e "$ours" ]; then
      echo "  exists   $f (new upstream, already here; left alone)"
    else
      mkdir -p "$(dirname "$ours")"
      git show "$target:$f" >"$ours"
      echo "  added    $f"
    fi
  else
    echo "  removed upstream: $f (still here; delete it if unused)"
  fi
done <<<"$files"

echo
if [ "$conflicts" -eq 0 ]; then
  echo "$target" >"$base_file"
  echo "Synced to $(git log -1 --format='%h %s' "$target")."
else
  echo "$conflicts conflict(s). Resolve each *.kickstart-merge, move it over the"
  echo "original, then: git rev-parse $target > $base_file"
  exit 1
fi
