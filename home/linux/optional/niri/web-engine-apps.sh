# Prints app IDs of Electron/Chromium/Gecko apps (resources.pak or omni.ja) in the profiles.
# usage: web-engine-apps.sh PROFILE...

set -euo pipefail

profiles=("$@")
# Wrapper chains seen so far: makeWrapper -> FHS env (bwrap) -> init -> program.
max_depth=4

declare -A checked_packages=()

resolve_program() {
  local prog=$1 profile
  if [[ $prog == /* ]]; then
    [[ -e $prog ]] && printf '%s\n' "$prog"
    return 0
  fi
  for profile in "${profiles[@]}"; do
    if [[ -e $profile/bin/$prog ]]; then
      printf '%s\n' "$profile/bin/$prog"
      return 0
    fi
  done
}

package_has_web_engine() {
  local package
  package=$(cut -d/ -f1-4 <<<"$1")
  if [[ -z ${checked_packages[$package]+set} ]]; then
    checked_packages[$package]=$(
      find "$package" -maxdepth 6 \( -name resources.pak -o -name omni.ja \) -print -quit 2>/dev/null
    )
  fi
  [[ -n ${checked_packages[$package]} ]]
}

is_web_engine() {
  local path depth=$2 target
  path=$(realpath -e -- "$1" 2>/dev/null) || return 1
  package_has_web_engine "$path" && return 0

  # Follow store paths in wrapper scripts (programs, or AppImage directories).
  ((depth < max_depth)) || return 1
  [[ $(head -c 2 -- "$path") == '#!' ]] || return 1
  while read -r target; do
    [[ -e $target ]] || continue
    if [[ -f $target && -x $target ]]; then
      is_web_engine "$target" $((depth + 1)) && return 0
    else
      package_has_web_engine "$target" && return 0
    fi
  done < <(grep -ao '/nix/store/[^"'"'"' ;:)$]*' -- "$path" | sort -u)
  return 1
}

exec_program() {
  local word
  for word in $1; do
    word=${word//\"/}
    [[ $word == env || $word == *=* ]] && continue
    printf '%s\n' "$word"
    return 0
  done
}

for profile in "${profiles[@]}"; do
  for desktop in "$profile"/share/applications/*.desktop; do
    [[ -e $desktop ]] || continue
    exec_line=$(grep -m1 '^Exec=' -- "$desktop" | cut -d= -f2-) || continue
    prog=$(resolve_program "$(exec_program "$exec_line")")
    [[ -n $prog ]] || continue
    is_web_engine "$prog" 0 || continue

    # Electron and Chromium take their Wayland app ID from either of these.
    basename -- "$desktop" .desktop
    grep -m1 '^StartupWMClass=' -- "$desktop" | cut -d= -f2- || true
  done
done | sort -fu
