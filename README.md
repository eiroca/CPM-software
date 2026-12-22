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
resulting `<project>.com` in `$BUILD_PATH/CPM-software/<project>/`.
`BUILD_PATH` defaults to `./output`. Override the assembler location with
`RETROASSEMBLER=/path/to/retroassembler.dll` if needed.

On Windows, use the single root `build.bat` script with the same arguments
and `BUILD_PATH` behavior.
