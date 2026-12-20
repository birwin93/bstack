#!/usr/bin/env bash
# Make an agent skills directory match this repository's skills/ folder.
# Links each skill that is missing and removes links that point into this
# repository's skills/ folder at a skill that no longer exists. Leaves
# everything else alone: real folders, files, and links that point elsewhere.
set -euo pipefail

usage() {
  echo "usage: $0 [--dry-run] [agent-skills-directory]" >&2
  exit 64
}

dry_run=0
target_dir=""
for arg in "$@"; do
  case "${arg}" in
    --dry-run|-n) dry_run=1 ;;
    -*) usage ;;
    *) [[ -z "${target_dir}" ]] || usage; target_dir="${arg}" ;;
  esac
done

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(cd "${script_dir}/.." && pwd)"
source_dir="${repo_dir}/skills"
source_physical="$(cd "${source_dir}" && pwd -P)"
target_dir="${target_dir:-${HOME}/.agents/skills}"
target_dir="${target_dir%/}"
conflicts=0

if [[ ${dry_run} -eq 0 ]]; then
  mkdir -p "${target_dir}"
fi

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

  if [[ -L "${target}" && "$(readlink "${target}")" == "${source}" ]]; then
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

if [[ ${conflicts} -ne 0 ]]; then
  echo "left ${conflicts} existing skill path(s) unchanged" >&2
  exit 1
fi
