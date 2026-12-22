#!/usr/bin/env bash
#
# Build CP/M binaries with Retro Assembler.
# Linux counterpart of the Windows build.bat script.
#
# Usage:
#   ./build.sh                 build every project (from PROJECT_DIRS)
#   ./build.sh helloworld      build only the given project(s)
#   ./build.sh utility/cpudiag utility/cpudiag
#   ./build.sh clean           remove generated output and artifacts
#   ./build.sh -h|--help       show this help
#
# Environment:
#   RETROASSEMBLER  path to retroassembler.dll
#                   (default: ~/tools/retroassembler/retroassembler.dll)
#   DOTNET          dotnet executable (default: dotnet)
#   BUILD_PATH      output base directory (default: ./dist)
#   PROJECT_DIRS    project base directories, whitespace-separated and
#                   relative to the repository root (default: "prog utility")
#
# Each project directory <sezione>/<name>/ must contain <name>.8080.asm. The
# assembler writes <name>.bin next to it, which is then moved to
# $BUILD_PATH/<sezione>/<name>.com (e.g. ./dist/prog/helloworld.com).
#
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ASSEMBLER="${RETROASSEMBLER:-$HOME/tools/retroassembler/retroassembler.dll}"
DOTNET="${DOTNET:-dotnet}"
BUILD_PATH="${BUILD_PATH:-./dist}"
BUILD_PATH="${BUILD_PATH%/}"
OUT_ROOT="${BUILD_PATH:-.}"
PROJECT_DIRS="${PROJECT_DIRS:-prog utility}"

usage() {
	sed -n '3,23p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

die() {
	echo "error: $*" >&2
	exit 1
}

# Resolve PROJECT_DIRS entries to absolute paths (one per line).
project_bases() {
	local base
	for base in $PROJECT_DIRS; do
		if [[ "$base" = /* ]]; then
			printf '%s\n' "${base%/}"
		else
			printf '%s\n' "$ROOT/${base%/}"
		fi
	done
}

# Print the project directories to build (top-level dirs of PROJECT_DIRS).
discover_projects() {
	local base
	while IFS= read -r base; do
		[[ -d "$base" ]] || continue
		find "$base" -mindepth 1 -maxdepth 1 -type d
	done < <(project_bases) | sort
}

# Resolve a user-supplied target (name, relative or absolute path) to a dir.
resolve_target() {
	local target="$1" dir matches=()
	if [[ -d "$ROOT/$target" ]]; then
		(cd -- "$ROOT/$target" && pwd)
		return 0
	elif [[ -d "$target" ]]; then
		(cd -- "$target" && pwd)
		return 0
	fi

	# Allow bare project names, e.g. "helloworld" for <base>/helloworld.
	while IFS= read -r dir; do
		[[ "$(basename -- "$dir")" == "$target" ]] && matches+=("$dir")
	done < <(discover_projects)

	case "${#matches[@]}" in
	0) die "not a directory or known project: $target" ;;
	1) printf '%s\n' "${matches[0]}" ;;
	*) die "ambiguous project name: $target (${matches[*]})" ;;
	esac
}

build_one() {
	local dir="$1"
	local name parent section src bin outdir out
	name="$(basename -- "$dir")"
	parent="$(dirname -- "$dir")"
	section="${parent#"$ROOT"/}"
	if [[ "$section" == "$parent" ]]; then
		section="$(basename -- "$parent")"
	fi
	src="$name.8080.asm"
	bin="$parent/$name.bin"
	outdir="$OUT_ROOT/$section"
	out="$outdir/$name.com"

	[[ -f "$dir/$src" ]] || die "missing source: ${dir#"$ROOT"/}/$src"
	mkdir -p -- "$outdir"

	echo "==> $name"
	(
		cd -- "$dir"
		"$DOTNET" --roll-forward Major "$ASSEMBLER" "$src" "../$name.bin"
	)
	mv -f -- "$bin" "$out"
	echo "    -> $out"
}

clean() {
	local f
	local base
	shopt -s nullglob
	while IFS= read -r base; do
		[[ -d "$base" ]] || continue
		for f in "$base"/*.com "$base"/*/*.bin; do
			echo "rm $f"
			rm -f -- "$f"
		done
	done < <(project_bases)
	if [[ -d "$OUT_ROOT" ]]; then
		echo "rm -rf $OUT_ROOT"
		rm -rf -- "$OUT_ROOT"
	fi
}

main() {
	local targets=() t

	case "${1:-}" in
	-h | --help)
		usage
		return 0
		;;
	clean)
		clean
		return 0
		;;
	esac

	[[ -f "$ASSEMBLER" ]] || die "Retro Assembler not found: $ASSEMBLER (set RETROASSEMBLER=/path/to/retroassembler.dll)"

	if (($# > 0)); then
		for t in "$@"; do
			targets+=("$(resolve_target "$t")")
		done
	else
		mapfile -t targets < <(discover_projects)
	fi

	((${#targets[@]} > 0)) || die "no projects found"

	for t in "${targets[@]}"; do
		build_one "$t"
	done
}

main "$@"
