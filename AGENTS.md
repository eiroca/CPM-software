# AGENTS.md

## Build

- Build all projects: `./build.sh`; single project: `./build.sh <name>` (e.g. `./build.sh helloworld`, `./build.sh utility/cpudiag`); clean artifacts: `./build.sh clean`. `build.bat` is the Windows counterpart. Project base directories default to `prog utility` and can be overridden via the `PROJECT_DIRS` environment variable (space-separated, relative to the repo root or absolute).
- Output goes to `$BUILD_PATH/<section>/<project>.com` (e.g. `./dist/prog/helloworld.com`; `BUILD_PATH` defaults to `./dist`).
- Underlying invocation, run from the project directory:
  `dotnet --roll-forward Major ~/tools/retroassembler/retroassembler.dll <name>.8080.asm ../<name>.bin`
- `dotnet --version` fails because no .NET SDK is installed; only the `--roll-forward Major` DLL invocation works. Do not call `retroassembler` directly.
- The output file extension is forced by the source's `.format` directive (all current sources use `"bin"`), not by the filename passed. `build.sh` / `build.bat` then move the `.bin` to `<project>.com` under `$BUILD_PATH/<section>/`.
- Override the assembler path with `RETROASSEMBLER=/path/to/retroassembler.dll`.
- Generated `.bin` / `.com` / `.prg` files are gitignored; never commit them.

## Project layout

- Each buildable program is `prog/<name>/<name>.8080.asm` or `utility/<name>/<name>.8080.asm`; directory name must equal the main assembly base name (that is how `build.sh` and `build.bat` discover it).
- Program entry point: `Main` at `.org PROGSTART`, exiting via `App_Exit(...)`.
- `build.bat` is the single Windows build script at the repo root; `build.sh` is its Linux equivalent.

## Shared libraries and assembler dialect

- Sources are RetroAssembler syntax (not z80asm/pasmo): tab size 10; `.target "8080"`, `.include` paths are relative to the including file, `.var`, `.equ`, `.macro`/`.endmacro`, `.function`/`.endfunction` (library functions), `.lib` marker, `@local` labels.
- `lib/libApp.8080.asm` is the app framework and pulls in `libUtils`, `libDebug`, `libText`, `libZx`; including `lib/CPM/libCPM.8080.asm` + `libCPMext.8080.asm` sets `IS_CPM=1` (`PROGSTART = $0100`) and provides CP/M BDOS and `App_HW*` hooks. `lib/DAI/*` is the DAI platform alternative (`IS_DAI=1`), not currently used by any built project.
- Projects set `.setting "OmitUnusedFunctions", true`: unreferenced library functions/macros are silently dropped from the binary, so adding dead code to a lib does not change output size.
- Exerciser test tables live in `utility/exerciser/testlist/`; only `CPM-testlist.8080.asm` is included by `exerciser.8080.asm`, `DAI-testlist.8080.asm` is currently unused.

## Licensing

- Programs and libraries carry AGPL-3.0-or-later headers; exerciser files retain GPL-2.0-or-later (upstream Cringle/Bartholomew code). Preserve the existing header style in files you edit.
