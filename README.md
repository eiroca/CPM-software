# CPM-software
CP/M software

## Build (Linux)

Requires the .NET runtime and Retro Assembler (`retroassembler.dll`).

```bash
./build.sh                      # build every project
./build.sh helloworld           # build a single project
./build.sh prog/helloworld utility/cpudiag
./build.sh clean                # remove generated .com files
```

`build.sh` assembles each `<project>/<project>.8080.asm` and places the
resulting `<project>.com` in `$BUILD_PATH/<section>/`
(e.g. `./dist/prog/helloworld.com`).
`BUILD_PATH` defaults to `./dist`. Override the assembler location with
`RETROASSEMBLER=/path/to/retroassembler.dll` if needed.

Project base directories default to `prog utility`; override them with the
whitespace-separated `PROJECT_DIRS` environment variable (absolute paths are
also accepted).

On Windows, use the single root `build.bat` script with the same arguments,
`BUILD_PATH`, and `PROJECT_DIRS` behavior.
