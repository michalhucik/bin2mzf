#!/bin/bash
# CLI test pro režim --validate nástroje mzf-info.
#
# Pokrývá: validní MZF (rc=0, no stdout), truncated MZF (méně než
# 128 + fsize), oversized MZF (filesize větší než 128 + fsize - validate
# vyžaduje exact match), warning hlášky v non-validate režimu pro truncated
# a trailing bytes, pole jména bez 0x0d (kontrola nad syrovými bajty,
# ne nad hlavičkou po mzf_load) a 0x0d uvnitř jména.

source "$(dirname "$0")/helpers.sh"
echo "=== $0 ==="

# Pomocná funkce: vytvoř validní MZF s 8 bajty body.
make_valid_mzf() {
    printf 'ABCDEFGH' > "$TEST_TMPDIR/in.bin"
    "$BIN2MZF" -n VALID -l 0x1200 -o "$1" "$TEST_TMPDIR/in.bin"
}

# 1. validní MZF: --validate -> rc=0, žádný stdout výstup
test_validate_ok_silent() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    local out
    out=$("$MZF_INFO" --validate "$TEST_TMPDIR/v.mzf" 2>/dev/null)
    local rc=$?
    assert_eq "$rc" "0" "validate ok exit 0" || return 1
    assert_eq "$out" "" "validate ok: no stdout" || return 1
}

# 2. truncated MZF (jen 100 bajtů celkem - menší než 128 hlavička) -> rc!=0
test_validate_truncated_below_header() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    # Vyrobíme MZF s pouze 100 bajty (méně než 128 = celá hlavička)
    head -c 100 "$TEST_TMPDIR/v.mzf" > "$TEST_TMPDIR/trunc_short.mzf"
    "$MZF_INFO" --validate "$TEST_TMPDIR/trunc_short.mzf" >/dev/null 2>&1
    local rc=$?
    assert_neq "$rc" "0" "truncated below header must fail" || return 1
}

# 3. truncated MZF (130 bajtů = hlavička + 2 bajty, ale fsize=8) -> validate selhává
test_validate_truncated_body() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    # Originál má 128 + 8 = 136 bajtů. Ořežeme na 130 (hlavička + 2 bajty body
    # < fsize=8) - validate musí selhat.
    head -c 130 "$TEST_TMPDIR/v.mzf" > "$TEST_TMPDIR/trunc.mzf"
    local err
    err=$("$MZF_INFO" --validate "$TEST_TMPDIR/trunc.mzf" 2>&1)
    local rc=$?
    assert_neq "$rc" "0" "truncated body validate must fail" || return 1
    assert_contains "$err" "truncated" "stderr contains 'truncated' marker" || return 1
}

# 4. oversized MZF (136 + 50 trailing) -> validate selhává (vyžaduje exact match)
test_validate_oversized_trailing() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    cp "$TEST_TMPDIR/v.mzf" "$TEST_TMPDIR/over.mzf"
    printf '\x00%.0s' $(seq 1 50) >> "$TEST_TMPDIR/over.mzf"
    "$MZF_INFO" --validate "$TEST_TMPDIR/over.mzf" >/dev/null 2>&1
    local rc=$?
    assert_neq "$rc" "0" "oversized validate must fail (exact match required)" || return 1
}

# 5. truncated MZF v non-validate režimu produkuje "ERROR (truncated:" hlášku
test_truncated_warning_in_default_mode() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    head -c 130 "$TEST_TMPDIR/v.mzf" > "$TEST_TMPDIR/trunc.mzf"
    local out
    out=$("$MZF_INFO" "$TEST_TMPDIR/trunc.mzf" 2>&1)
    # Neptáme se na rc - default režim může skončit OK ze samotného mzf_load
    # (nečte víc bajtů, než si fsize říká). Důležité je, že hlášku "truncated"
    # uvidíme ve výstupu jako součást validace.
    assert_contains "$out" "truncated" "default mode: warning contains 'truncated'" || return 1
}

# 6. oversized MZF v non-validate režimu produkuje hlášku "trailing bytes"
test_trailing_warning_in_default_mode() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    cp "$TEST_TMPDIR/v.mzf" "$TEST_TMPDIR/over.mzf"
    printf '\x00%.0s' $(seq 1 50) >> "$TEST_TMPDIR/over.mzf"
    local out
    out=$("$MZF_INFO" "$TEST_TMPDIR/over.mzf" 2>&1) || return 1
    assert_contains "$out" "trailing bytes" "default mode: warning contains 'trailing bytes'" || return 1
}


# Pomocná funkce: přepíše pole jména (offsety 0x01..0x11, 17 bajtů)
# zadanými bajty. $1 = soubor, $2 = printf formát se 17 bajty.
overwrite_fname_field() {
    printf "$2" | dd of="$1" bs=1 seek=1 conv=notrunc 2>/dev/null
}

# 7. pole jména bez jediného 0x0D (ani na offsetu 0x11) -> validate selhává.
#    Regrese: mzf_load nastaví fname.terminator na 0x0D, kontrola nad
#    načtenou hlavičkou proto dřív nikdy neselhala.
test_validate_missing_terminator() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    cp "$TEST_TMPDIR/v.mzf" "$TEST_TMPDIR/noterm.mzf"
    overwrite_fname_field "$TEST_TMPDIR/noterm.mzf" 'AAAAAAAAAAAAAAAAA'
    local err
    err=$("$MZF_INFO" --validate "$TEST_TMPDIR/noterm.mzf" 2>&1)
    local rc=$?
    assert_neq "$rc" "0" "missing terminator validate must fail" || return 1
    assert_contains "$err" "missing fname terminator" "stderr names the terminator" || return 1
}

# 8. totéž s bajtem 0x00 na offsetu 0x11 (jak ho může zapsat ROM SAVE)
test_validate_missing_terminator_zero_at_11h() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    cp "$TEST_TMPDIR/v.mzf" "$TEST_TMPDIR/noterm0.mzf"
    overwrite_fname_field "$TEST_TMPDIR/noterm0.mzf" 'AAAAAAAAAAAAAAAA\x00'
    "$MZF_INFO" --validate "$TEST_TMPDIR/noterm0.mzf" >/dev/null 2>&1
    local rc=$?
    assert_neq "$rc" "0" "no 0x0D in name field must fail" || return 1
}

# 9. 0x0D uvnitř jména a 0x00 na offsetu 0x11 -> validní (stačí 0x0D
#    kdekoli v poli jména, stejné pravidlo jako mzf_header_validate)
test_validate_terminator_inside_name() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    cp "$TEST_TMPDIR/v.mzf" "$TEST_TMPDIR/inner.mzf"
    overwrite_fname_field "$TEST_TMPDIR/inner.mzf" 'ABC\x0d\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00'
    "$MZF_INFO" --validate "$TEST_TMPDIR/inner.mzf" >/dev/null 2>&1
    local rc=$?
    assert_eq "$rc" "0" "0x0D inside name field is enough" || return 1
}

# 10. chybějící terminátor v textovém a JSON výstupu
test_missing_terminator_reported_in_output() {
    make_valid_mzf "$TEST_TMPDIR/v.mzf" || return 1
    cp "$TEST_TMPDIR/v.mzf" "$TEST_TMPDIR/noterm.mzf"
    overwrite_fname_field "$TEST_TMPDIR/noterm.mzf" 'AAAAAAAAAAAAAAAAA'
    local out
    out=$("$MZF_INFO" "$TEST_TMPDIR/noterm.mzf" 2>&1)
    assert_contains "$out" "Header terminator (0x0d):  MISSING" "text output reports MISSING" || return 1
    out=$("$MZF_INFO" --format json "$TEST_TMPDIR/noterm.mzf" 2>&1)
    assert_json_eq "$out" "header_terminator_ok" "false" || return 1
    assert_json_eq "$out" "valid" "false" || return 1
}

run_test test_validate_ok_silent
run_test test_validate_truncated_below_header
run_test test_validate_truncated_body
run_test test_validate_oversized_trailing
run_test test_truncated_warning_in_default_mode
run_test test_trailing_warning_in_default_mode
run_test test_validate_missing_terminator
run_test test_validate_missing_terminator_zero_at_11h
run_test test_validate_terminator_inside_name
run_test test_missing_terminator_reported_in_output

test_summary
