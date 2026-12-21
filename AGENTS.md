# AGENTS.md

## Build

- Build all projects: `./build.sh`; single project: `./build.sh <name>` (e.g. `./build.sh helloworld`, `./build.sh utility/cpudiag`); clean artifacts: `./build.sh clean`.
- Underlying invocation, run from the project directory:
  `dotnet --roll-forward Major ~/tools/retroassembler/retroassembler.dll <name>.8080.asm ../<name>.bin`
- `dotnet --version` fails because no .NET SDK is installed; only the `--roll-forward Major` DLL invocation works. Do not call `retroassembler` directly.
- The output file extension is forced by the source's `.format` directive (all current sources use `"bin"`), not by the filename passed. `build.sh` then renames the `.bin` to `<name>.com` in the parent directory, matching the legacy `compile.bat` scripts.
- Override the assembler path with `RETROASSEMBLER=/path/to/retroassembler.dll`.
- Generated `.bin` / `.com` / `.prg` files are gitignored; never commit them.

## Project layout

- Each buildable program is `prog/<name>/<name>.8080.asm` or `utility/<name>/<name>.8080.asm`; directory name must equal the main assembly base name (that is how `build.sh` and `compile.bat` discover it).
- Program entry point: `Main` at `.org PROGSTART`, exiting via `App_Exit(...)`.
- The per-project `compile.bat` files are legacy Windows build scripts; `build.sh` is their Linux equivalent.

## Shared libraries and assembler dialect

- Sources are RetroAssembler syntax (not z80asm/pasmo): tab size 10; `.target "8080"`, `.include` paths are relative to the including file, `.var`, `.equ`, `.macro`/`.endmacro`, `.function`/`.endfunction` (library functions), `.lib` marker, `@local` labels.
- `lib/libApp.8080.asm` is the app framework and pulls in `libUtils`, `libDebug`, `libText`, `libZx`; including `lib/CPM/libCPM.8080.asm` + `libCPMext.8080.asm` sets `IS_CPM=1` (`PROGSTART = $0100`) and provides CP/M BDOS and `App_HW*` hooks. `lib/DAI/*` is the DAI platform alternative (`IS_DAI=1`), not currently used by any built project.
- Projects set `.setting "OmitUnusedFunctions", true`: unreferenced library functions/macros are silently dropped from the binary, so adding dead code to a lib does not change output size.
- Exerciser test tables live in `utility/exerciser/testlist/`; only `CPM-testlist.8080.asm` is included by `exerciser.8080.asm`, `DAI-testlist.8080.asm` is currently unused.

## Licensing

- Programs and libraries carry AGPL-3.0-or-later headers; exerciser files retain GPL-2.0-or-later (upstream Cringle/Bartholomew code). Preserve the existing header style in files you edit.
