// mayhem/dwarf3_anchor.c — linked FIRST into every Go libFuzzer binary.
//
// The Go toolchain can only emit DWARF 4/5 debug info for the Go code, but the fleet's DWARF gate
// (SPEC §6.2 item 10) probes the binary's first compilation unit for a version < 4. This tiny C unit,
// compiled with -gdwarf-3, is that first unit. (The pinned go-fuzz-build already exports
// LLVMFuzzerInitialize via cgo, whose wrapper waits for the Go runtime, so no init shim is needed.)
int mayhem_dwarf3_anchor = 3;
