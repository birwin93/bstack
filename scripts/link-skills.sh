#!/usr/bin/env bash
# Link this repository's skills into the folders agents read, by default
# ~/.agents/skills and ~/.claude/skills.
# Links each skill that is missing and removes links that point into this
# repository's skills/ folder at a skill that no longer exists. Leaves
# everything else alone: real folders, files, and links that point elsewhere.
set -euo pipefail

usage() {
  echo "usage: $0 [--dry-run] [skills-directory ...]" >&2
  exit 64
}

dry_run=0
target_dirs=()
for arg in "$@"; do
  case "${arg}" in
    --dry-run|-n) dry_run=1 ;;
    -*) usage ;;
    *) target_dirs+=("${arg%/}") ;;
  esac
done
if [[ ${#target_dirs[@]} -eq 0 ]]; then
  target_dirs=("${HOME}/.agents/skills" "${HOME}/.claude/skills")
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(cd "${script_dir}/.." && pwd)"
source_dir="${repo_dir}/skills"
source_physical="$(cd "${source_dir}" && pwd -P)"
conflicts=0

link_into() {
  local target_dir="$1" entry points_to parent name source target

  for entry in "${target_dir}"/* "${target_dir}"/.[!.]*; do
    [[ -L "${entry}" ]] || continue
    points_to="$(readlink "${entry}")"
    [[ "${points_to}" == /* ]] || points_to="${target_dir}/${points_to}"
    points_to="${points_to%/}"
    parent="$(cd "$(dirname "${points_to}")" 2>/dev/null && pwd -P)" || continue
    points_to="${parent}/$(basename "${points_to}")"
    [[ "${points_to}" == "${source_physical}/"* ]] || continue
    [[ -f "${points_to}/SKILL.md" ]] && continue
    name="$(basename "${entry}")"
    if [[ ${dry_run} -eq 1 ]]; then
      echo "would remove: ${name}"
    else
      rm "${entry}"
      echo "removed: ${name}"
    fi
  done

  for source in "${source_dir}"/*; do
    [[ -f "${source}/SKILL.md" ]] || continue
    name="$(basename "${source}")"
    target="${target_dir}/${name}"

    # A link that reaches this skill through another folder counts too.
    if [[ -L "${target}" && "$(cd "${target}" 2>/dev/null && pwd -P)" == "${source_physical}/${name}" ]]; then
      echo "already linked: ${name}"
    elif [[ -e "${target}" || -L "${target}" ]]; then
      echo "conflict: ${target}" >&2
      conflicts=$((conflicts + 1))
    elif [[ ${dry_run} -eq 1 ]]; then
      echo "would link: ${name}"
    else
      ln -s "${source}" "${target}"
      echo "linked: ${name}"
    fi
  done
}

seen=":"
for target_dir in "${target_dirs[@]}"; do
  [[ ${dry_run} -eq 1 ]] || mkdir -p "${target_dir}"
  # One folder may be a link to the other: do it once.
  physical="$(cd "${target_dir}" 2>/dev/null && pwd -P)" || physical="${target_dir}"
  [[ "${seen}" != *":${physical}:"* ]] || { echo "${target_dir}: same folder as above"; continue; }
  seen="${seen}${physical}:"
  echo "${target_dir}:"
  link_into "${target_dir}"
done

if [[ ${conflicts} -ne 0 ]]; then
  echo "left ${conflicts} existing skill path(s) unchanged" >&2
  exit 1
fi
