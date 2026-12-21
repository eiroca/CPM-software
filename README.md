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
resulting `<project>.com` in the parent directory, like the Windows
`compile.bat` scripts do. Override the assembler location with
`RETROASSEMBLER=/path/to/retroassembler.dll` if needed.
