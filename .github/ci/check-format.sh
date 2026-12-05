#!/usr/bin/env bash
set -euo pipefail

repo_root=$(git rev-parse --show-toplevel)
cd "$repo_root"
format_temp=$(mktemp -d)
trap 'rm -rf "$format_temp"' EXIT
source_root="$repo_root"
if [[ ${1:-} == --staged ]]; then
  git diff --cached --no-renames --name-only --diff-filter=AMT -z -- '*.tex' > "$format_temp/sources"
  [[ -s "$format_temp/sources" ]] || exit 0
  source_root="$format_temp/index"
  git checkout-index --prefix="$source_root/" -- latexindent.yaml
  git checkout-index --prefix="$source_root/" --stdin -z < "$format_temp/sources"
else
  git ls-files -z -- dissertation.tex synopsis.tex \
    'common/*.tex' 'Dissertation/*.tex' 'Synopsis/*.tex' 'biblio/*.tex' \
    > "$format_temp/sources"
fi

status=0
while IFS= read -r -d '' file; do
  source_file="$source_root/$file"
  if [[ ${1:-} == --staged && ( -L "$source_file" || -d "$source_file" ) ]]; then
    continue
  fi
  latexindent -m -c "$format_temp" -l "$source_root/latexindent.yaml" "$source_file" > "$format_temp/formatted"
  if ! diff -u -L "a/$file" -L "b/$file" "$source_file" "$format_temp/formatted"; then
    if [[ ${1:-} == --staged ]]; then
      printf 'Отформатируйте %s с помощью latexindent и обновите индекс.\n' "$file" >&2
    else
      printf '::error file=%s::Formatting differs from latexindent 4.0.2\n' "$file"
    fi
    status=1
  fi
done < "$format_temp/sources"
exit "$status"
