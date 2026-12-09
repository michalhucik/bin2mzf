# Changelog

## 2026-12-09

### bin2mzf-cli v1.0.3 - name terminator check

- `mzf-info`: the name terminator check (`--validate`, the
  `Header terminator (0x0d)` line, the `header_terminator_ok` key) never
  failed, because the `mzf` library writes `0x0D` to offset 0x11 itself
  when it loads the header. It now checks the file bytes: a file whose
  name field (offsets 0x01..0x11) contains no `0x0D` is invalid
  (`--validate` returns 1, `valid` = `"false"`). Versions up to and
  including 1.0.2 reported such files as valid.
- `mzf-paste --from-mzf`: an input MZF without `0x0D` in the name field
  is rejected (`missing filename terminator`), as the documentation
  promised.
- `mzf-paste`, `mzf-hdr`: the message for a file shorter than the MZF
  header reads `file '...' shorter than MZF header` instead of
  `target file ...`; with `mzf-paste --from-mzf` it referred to the
  input, not the target.
- `mzf-info` documentation: the JSON sample matches the real output
  (indented, not single-line; `comment` padded with spaces to 104
  characters), the terminator condition is stated precisely.
- Tool versions: `mzf-info` 0.2.3, `mzf-paste` 0.1.3, `mzf-hdr` 0.1.3;
  `bin2mzf` 0.2.2, `mzf-strip` 0.1.2 and `mzf-cat` 0.1.2 unchanged.

### bin2mzf-cli v1.0.2 - shared library update

Maintenance release. The options of the tools are unchanged.

- The `generic_driver` library was updated from version 2.1.5 to 2.2.0
  and the `mzf` library from version 2.0.2 to 2.1.2 (`mzf_tools` 2.2.1).
  Both were taken from the mz800emu emulator, which holds the newest
  version of the shared libraries. The `--lib-versions` output reports
  the new numbers.
- The `mzf` library error texts that the tools append to their own
  message (e.g. `Error: cannot parse MZF: ...`) now start with
  a lowercase letter (`invalid MZF header` instead of
  `Invalid MZF header`).
- Help and documentation: the numeric file type range of `-t` was
  corrected to `0x00..0xFF` (the tools already accepted `0x00`).
- Documentation: added the ordering of options and positional
  arguments, escape sequences in `mzf-hdr`, the short options `-V` and
  `-L`, and type `0x22` (CP/M) in the file type tables.
- Tool versions: `bin2mzf` 0.2.2, `mzf-info` 0.2.2, `mzf-hdr` 0.1.2,
  `mzf-strip` 0.1.2, `mzf-cat` 0.1.2, `mzf-paste` 0.1.2.

## 2026-11-10

### bin2mzf-cli v1.0.1 - sharpmz_ascii library update, documentation fixes

Maintenance release. The behaviour of the tools and their options is
unchanged.

- The `sharpmz_ascii` library was updated from version 2.1.1 to 2.2.1
  (taken from the canonical repository of the library). The
  `--lib-versions` output now reports `sharpmz_ascii 2.2.1`.
- Documentation: fixed the descriptions of the `BTX`, `BSD`, `BRD` and
  `RB` file types in `mzf-info.md` and in the examples of `bin2mzf.md`
  and `mzf-hdr.md`. Numeric codes and symbolic names are unchanged.
- Tool versions: `bin2mzf` 0.2.1, `mzf-info` 0.2.1, `mzf-hdr` 0.1.1,
  `mzf-strip` 0.1.1, `mzf-cat` 0.1.1, `mzf-paste` 0.1.1.

## 2026-04-29

### bin2mzf-cli v1.0.0 - first public release

The first public release of the family of CLI tools for creating,
inspecting and manipulating files in the MZF format of Sharp MZ
computers (MZ-700, MZ-800, MZ-1500).

Includes six tools:

- **`bin2mzf`** v0.2.0 - create an MZF file from a binary. Header
  fields (type, name, load/exec address, comment), character set
  conversion (EU/JP), C-style escapes in name and comment, body
  alignment (`--align-block`, `--align-to`, `-s/--size`), filler
  (`--filler`), header-only mode (`--header-only`), CP/M convention
  with SOKODI attributes (`--cpm`, `--cpm-name`, `--cpm-ext`,
  `--cpm-attr`).
- **`mzf-info`** v0.2.0 - read-only inspection of an existing MZF.
  Textual header dump, body hexdump, validation, CP/M decoding when
  `ftype == 0x22`. Structured output for automation
  (`--format text|json|csv`).
- **`mzf-hdr`** v0.1.0 - modify the header of an existing MZF
  without touching the body. Selective field update, in-place atomic
  operation with `-o` support for a new file, full CP/M mode
  support, raw 104-byte comment (`--cmnt-bin`).
- **`mzf-strip`** v0.1.0 - extract the body from an MZF (inverse of
  `bin2mzf`). Strict bilateral size check.
- **`mzf-cat`** v0.1.0 - join several binaries into a single MZF
  with a shared load address. Variadic positional arguments,
  inter-input padding (`--pad-between`), final body alignment.
- **`mzf-paste`** v0.1.0 - insert or overwrite a block of binary
  data at a given offset of the body of an existing MZF. Operation
  modes (`--insert`, `--overwrite`, `--extend`), offset parser
  (decimal/hex/keyword `end`), MZF input
  (`--from-mzf`).

Distribution: installation via `make install` (default prefix
`/usr/local/`, configurable via `PREFIX=...`). Documentation in
`docs/cz/` and `docs/en/`.

License: GPLv3.
