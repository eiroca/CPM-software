#!/usr/bin/env bash
#
# Build CP/M binaries with Retro Assembler.
# Linux counterpart of the per-project compile.bat files.
#
# Usage:
#   ./build.sh                 build every project (prog/* and utility/*)
#   ./build.sh helloworld      build only the given project(s)
#   ./build.sh prog/helloworld utility/cpudiag
#   ./build.sh clean           remove generated .com files
#   ./build.sh -h|--help       show this help
#
# Environment:
#   RETROASSEMBLER  path to retroassembler.dll
#                   (default: ~/tools/retroassembler/retroassembler.dll)
#   DOTNET          dotnet executable (default: dotnet)
#
# Each project directory <name>/ must contain <name>.8080.asm. The assembler
# writes <name>.bin next to it, which is then renamed to <name>.com in the
# parent directory, exactly like compile.bat does.
#
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ASSEMBLER="${RETROASSEMBLER:-$HOME/tools/retroassembler/retroassembler.dll}"
DOTNET="${DOTNET:-dotnet}"

usage() {
	sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

die() {
	echo "error: $*" >&2
	exit 1
}

# Print the project directories to build (top-level dirs of prog/ and utility/).
discover_projects() {
	local base
	for base in "$ROOT/prog" "$ROOT/utility"; do
		[[ -d "$base" ]] || continue
		find "$base" -mindepth 1 -maxdepth 1 -type d
	done | sort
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

	# Allow bare project names, e.g. "helloworld" for prog/helloworld.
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
	local name parent src bin out
	name="$(basename -- "$dir")"
	parent="$(dirname -- "$dir")"
	src="$name.8080.asm"
	bin="$parent/$name.bin"
	out="$parent/$name.com"

	[[ -f "$dir/$src" ]] || die "missing source: ${dir#"$ROOT"/}/$src"

	echo "==> $name"
	(
		cd -- "$dir"
		"$DOTNET" --roll-forward Major "$ASSEMBLER" "$src" "../$name.bin"
	)
	mv -f -- "$bin" "$out"
	echo "    -> ${out#"$ROOT"/}"
}

clean() {
	local f
	shopt -s nullglob
	for f in "$ROOT"/prog/*.com "$ROOT"/utility/*.com "$ROOT"/prog/*/*.bin "$ROOT"/utility/*/*.bin; do
		echo "rm $f"
		rm -f -- "$f"
	done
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
