#!/usr/bin/env bash
#
# Export this project so it can be opened on another PC.
#
#   ./export.sh                  Make a clean source zip next to the project folder
#   ./export.sh push <repo-url>  Commit everything and push it to GitHub (first time)
#   ./export.sh push             Commit and push again (reuses the saved repo URL)
#
# Files ignored by .gitignore (build/, .dart_tool/, local.properties, keystores...)
# are left out of both. The script never force-pushes.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NAME="$(basename "$ROOT")"
cd "$ROOT"

die() { echo "Error: $*" >&2; exit 1; }

usage() { sed -n '3,10s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

command -v git >/dev/null || die "git is not installed."

# Lists files that are not ignored. Uses a throwaway git dir, so it also works
# before the project is a git repository and never touches an existing one.
list_files() {
  local tmp
  tmp="$(mktemp -d)"
  git init -q --bare "$tmp"
  git --git-dir="$tmp" --work-tree="$ROOT" ls-files -z --others --exclude-standard
  rm -rf "$tmp"
}

# Stops if a file that usually holds passwords or keys is not ignored.
check_secrets() {
  local found
  found="$(list_files | tr '\0' '\n' |
    grep -E '(^|/)(\.env(\..+)?|key\.properties|local\.properties|[^/]+\.(jks|keystore|p12|pem))$' |
    grep -vE '\.env\.(example|sample)$' || true)"
  [ -z "$found" ] || die "these files may hold secrets. Add them to .gitignore first:
$found"
}

next_steps() {
  cat <<EOF

On the other PC (Flutter 3.50.3 or newer, Android SDK, JDK 17):
  $1
  cd $NAME
  flutter pub get
  flutter run
EOF
}

export_zip() {
  command -v zip >/dev/null || die "zip is not installed."
  check_secrets
  local out
  out="$(dirname "$ROOT")/$NAME-export-$(date +%Y%m%d-%H%M%S).zip"
  # Zip from the parent folder so everything unpacks into one folder.
  (cd .. && list_files | tr '\0' '\n' | sed "s|^|$NAME/|" | zip -q "$out" -@)
  echo "Created $out ($(du -h "$out" | cut -f1 | tr -d ' '))"
  next_steps "unzip $(basename "$out")"
}

push_github() {
  local url="${1:-}" current=""
  check_secrets

  [ -e .git ] || git init -q -b main
  current="$(git remote get-url origin 2>/dev/null || true)"

  if [ -z "$current" ]; then
    [ -n "$url" ] || die "no repo URL saved yet. Create an empty repo at https://github.com/new, then run:
  ./export.sh push https://github.com/<user>/<repo>.git"
    git remote add origin "$url"
  elif [ -n "$url" ] && [ "$url" != "$current" ]; then
    die "origin is already $current
To change it: git remote set-url origin $url"
  fi
  url="$(git remote get-url origin)"

  git add -A
  if git diff --cached --quiet; then
    echo "Nothing new to commit."
  else
    git commit -q -m "Export project $(date '+%Y-%m-%d %H:%M')"
    echo "Committed: $(git log -1 --format='%h %s')"
  fi

  git push -u origin HEAD || die "push failed. Your commit is safe locally.
  - Login problem: use a GitHub personal access token as the password, or an SSH URL.
  - Rejected: the repo already has commits (such as a README). Use an empty repo, or pull first."
  echo "Pushed to $url"
  next_steps "git clone $url $NAME"
}

case "${1:-zip}" in
  zip) export_zip ;;
  push) push_github "${2:-}" ;;
  -h | --help | help) usage ;;
  *) usage; exit 1 ;;
esac
