# Prints the app IDs of installed apps built on a web engine (Electron, Chromium or
# Gecko), one per line, from the .desktop files in the given profiles.
#
# An app counts when the package of its Exec program, or of a program its wrapper
# scripts launch, ships the engine's resource bundle: resources.pak for
# Chromium/Electron, omni.ja for Gecko. Their UI is laid out in CSS px like on macOS,
# so niri should not scale it.
#
# usage: web-engine-apps.sh PROFILE...

set -euo pipefail

profiles=("$@")
# Wrapper chains seen so far: makeWrapper -> FHS env (bwrap) -> init -> program.
max_depth=4

declare -A checked_packages=()

# Finds a program named in an Exec line on the profiles' PATH.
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

# Succeeds when the store package holding $1 ships a web engine's resource bundle.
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

# Succeeds when $1, or a program its wrapper scripts launch, belongs to a web engine.
is_web_engine() {
  local path depth=$2 target
  path=$(realpath -e -- "$1" 2>/dev/null) || return 1
  package_has_web_engine "$path" && return 0

  # Wrapper scripts name what they launch by store path: a program, or for AppImages
  # an extracted directory.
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

# The first word of an Exec line that names the program, skipping `env` and VAR=value.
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
