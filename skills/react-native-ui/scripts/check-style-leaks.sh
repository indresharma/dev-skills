#!/usr/bin/env bash
# Flags hard-coded styling that should come from theme tokens.
# Usage: bash check-style-leaks.sh [src_dir]   (default: src)
set -u
SRC="${1:-src}"
EXCLUDE='--exclude-dir=theme --exclude-dir=node_modules --exclude=*.test.* --exclude=*.stories.*'
found=0

check() {
  local label="$1" pattern="$2"
  local out
  out=$(grep -rnE $EXCLUDE --include='*.ts' --include='*.tsx' "$pattern" "$SRC" 2>/dev/null)
  if [ -n "$out" ]; then
    echo "== $label =="; echo "$out" | head -n 40; echo; found=1
  fi
}

check "Hard-coded hex/rgb colors"      "['\"]#[0-9a-fA-F]{3,8}['\"]|rgba?\("
check "Hard-coded fontSize"            "fontSize:[[:space:]]*[0-9]+"
check "Hard-coded spacing numbers"     "(padding|margin|gap)(Top|Bottom|Left|Right|Horizontal|Vertical)?:[[:space:]]*[0-9]+"
check "Hard-coded borderRadius"        "borderRadius:[[:space:]]*[0-9]+"
check "Color-scheme branching in UI"   "useColorScheme\(\)|isDark[[:space:]]*\?"
check "Arbitrary Nativewind values"    "className=.*\[[#0-9]"
check "Cross-feature deep imports"     "from ['\"]@/features/[^/'\"]+/[^'\"]+['\"]"

if [ "$found" -eq 0 ]; then echo "No style leaks found in $SRC"; else echo "Review the items above: move values to shared/theme tokens or use primitives."; exit 1; fi
