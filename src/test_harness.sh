#!/usr/bin/env bash
#
# test_harness.sh -- Automated Test Harness for C++ Programs
#
# CSC322 Operating Systems -- Class Project
# Student: Zohaib Ahmad Tariq (FA23-BCT-054)
#
# What it does:
#   Takes a directory of student C++ programs, compiles each one with g++,
#   runs it against a set of predefined test inputs, captures stdout and
#   stderr separately, compares the actual output with the expected output
#   using diff, assigns a score, and writes a grading summary report
#   (plain text + CSV).
#
# Usage:
#   ./test_harness.sh [options] <submissions_dir> [tests_dir]
#
# Options:
#   -t SECONDS, --timeout SECONDS   Max run time per test (default: 2)
#   -c FILE,    --config FILE       Config file (default: ./harness.conf)
#   -o DIR,     --output DIR        Output directory (default: ./output)
#   -v,         --verbose           Show diff output for failed tests
#   -h,         --help              Show this help and exit
#
# Test layout (in tests_dir):
#   t1.in, t1.expected, t2.in, t2.expected, ...
#   Every .in file must have a matching .expected file.
#
# Exit codes:
#   0  all submissions passed every test
#   1  at least one submission failed a test / did not compile / timed out
#   2  usage error (bad arguments, missing directory, ...)
#
# Scoring:
#   Each test is worth MARKS_PER_TEST marks (default 2, set in the config
#   file). A test only earns marks when the program's stdout matches the
#   expected output exactly (diff finds no difference). A program that
#   does not compile scores 0 for every test.
#

set -u   # fail on use of an unset variable (but do NOT set -e: a failing
         # student program must not kill the harness)

# ---------------------------------------------------------------------------
# Defaults (may be overridden by the config file or command-line options)
# ---------------------------------------------------------------------------
TIMEOUT=2                 # seconds allowed per test case
MARKS_PER_TEST=2          # marks awarded for one passed test
COMPILER="g++"            # C++ compiler to use
CXXFLAGS="-std=c++17 -O2 -Wall"   # flags passed to the compiler
VERBOSE=0

CONFIG_FILE="./harness.conf"
OUTPUT_DIR="./output"
TESTS_DIR="./tests"

# Counters used for the final summary
TOTAL_PROGRAMS=0
TOTAL_PASSED_PROGRAMS=0
ANY_FAILURE=0

# ---------------------------------------------------------------------------
# Helper functions
# ---------------------------------------------------------------------------

# Print a message to stdout with a timestamp.
log_msg() {
    echo "[$(date '+%H:%M:%S')] $*"
}

# Print an error message to stderr.
log_err() {
    echo "[$(date '+%H:%M:%S')] ERROR: $*" >&2
}

# Show usage information and exit.
usage() {
    # Print the header comment of this file (everything up to the first
    # blank line after the shebang) as the help text, then the short usage.
    sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
    echo "Usage: $0 [options] <submissions_dir> [tests_dir]"
    echo "Try '$0 --help' for the full description."
}

# Load key=value settings from a config file, if the file exists.
# Unknown keys are ignored so the file stays easy to extend.
load_config() {
    local cfg="$1"
    [ -f "$cfg" ] || return 0
    log_msg "Loading config from $cfg"
    while IFS='=' read -r key value; do
        # Skip blank lines and comments.
        case "$key" in
            ''|'#'*) continue ;;
        esac
        # Trim surrounding spaces from the value.
        value="$(echo "$value" | sed 's/^ *//;s/ *$//')"
        case "$key" in
            TIMEOUT)        TIMEOUT="$value" ;;
            MARKS_PER_TEST) MARKS_PER_TEST="$value" ;;
            COMPILER)       COMPILER="$value" ;;
            CXXFLAGS)       CXXFLAGS="$value" ;;
        esac
    done < "$cfg"
}

# ---------------------------------------------------------------------------
# Core stages
# ---------------------------------------------------------------------------

# Compile one student program.
# Arguments: $1 = source file (.cpp), $2 = output binary path,
#            $3 = file where compiler output is saved.
# Returns 0 on success, 1 on compile failure.
compile_program() {
    local src="$1" bin="$2" clog="$3"
    # Word-splitting of CXXFLAGS is intended here (it holds several flags).
    # shellcheck disable=SC2086
    "$COMPILER" $CXXFLAGS -o "$bin" "$src" > "$clog" 2>&1
    return $?
}

# Run one test case against a compiled binary.
# Arguments: $1 = binary, $2 = input file, $3 = expected output file,
#            $4 = directory where this test's outputs are written.
# Prints one line: TEST_ID|RESULT|TIME_MS|NOTE
# RESULT is one of: PASS, FAIL, WHITESPACE_DIFF, TIMEOUT, RUNTIME_ERROR
run_test() {
    local bin="$1" input="$2" expected="$3" workdir="$4"
    local test_id stdout_file stderr_file diff_file
    local start_ms end_ms elapsed_ms rc result note=""

    test_id="$(basename "$input" .in)"
    stdout_file="$workdir/$test_id.stdout"
    stderr_file="$workdir/$test_id.stderr"
    diff_file="$workdir/$test_id.diff"

    # Run the program with a hard time limit. stdin comes from the test
    # input file; stdout and stderr are captured in separate files so a
    # program that prints errors to stderr can still pass on stdout.
    start_ms=$(date +%s%N)
    timeout "$TIMEOUT" "$bin" < "$input" > "$stdout_file" 2> "$stderr_file"
    rc=$?
    end_ms=$(date +%s%N)
    elapsed_ms=$(( (end_ms - start_ms) / 1000000 ))

    if [ "$rc" -eq 124 ]; then
        # 124 is the exit code `timeout` uses when it had to kill the program.
        result="TIMEOUT"
        note="exceeded ${TIMEOUT}s limit"
    elif [ "$rc" -ne 0 ]; then
        # Crashed (segfault, abort, non-zero exit, ...). 128+signal is the
        # usual shape, e.g. 139 = killed by SIGSEGV.
        result="RUNTIME_ERROR"
        note="exit code $rc"
    elif diff -u "$expected" "$stdout_file" > "$diff_file" 2>&1; then
        result="PASS"
    elif diff -q -b -w "$expected" "$stdout_file" > /dev/null 2>&1; then
        # Output only differs in spaces/tabs/newlines. The program's logic
        # is right, but exact output matters, so this is still a fail --
        # just a friendlier, more precise one.
        result="WHITESPACE_DIFF"
        note="differs only in whitespace"
    else
        result="FAIL"
        note="output mismatch (see $test_id.diff)"
    fi

    # A program that writes to stderr but produces the right stdout still
    # passes the test; the stderr text is kept for the teacher to see.
    if [ "$result" = "PASS" ] && [ -s "$stderr_file" ]; then
        note="passed, but wrote to stderr"
    fi

    echo "$test_id|$result|$elapsed_ms|$note"
}

# Grade one student program: compile it, run every test, score it.
# Arguments: $1 = source file, $2 = tests directory, $3 = output directory.
# Appends one line to the CSV summary and prints a per-program report.
grade_program() {
    local src="$1" tests_dir="$2" out_dir="$3"
    local name bin prog_dir clog
    local passed=0 total=0 score=0 max_score=0
    local status="PASS"

    name="$(basename "$src" .cpp)"
    TOTAL_PROGRAMS=$((TOTAL_PROGRAMS + 1))

    # One working directory per program, so nothing overwrites anything.
    prog_dir="$out_dir/work/$name"
    mkdir -p "$prog_dir"
    bin="$prog_dir/$name"
    clog="$prog_dir/compile.log"

    log_msg "=== $name ==="
    log_msg "Compiling $src ..."

    if compile_program "$src" "$bin" "$clog"; then
        log_msg "Compile OK"
    else
        log_err "Compile FAILED for $name (see $clog)"
        # Count the tests so the totals still make sense, then score 0.
        total=$(ls "$tests_dir"/*.in 2>/dev/null | wc -l)
        max_score=$((total * MARKS_PER_TEST))
        printf '%-12s | COMPILE_ERROR | %d/%d tests | %d/%d marks\n' \
            "$name" 0 "$total" 0 "$max_score" | tee -a "$out_dir/report.txt"
        echo "$name,COMPILE_ERROR,0,$total,0,$max_score" >> "$out_dir/grades.csv"
        ANY_FAILURE=1
        return 0
    fi

    # Run every test: a test is one .in file plus its .expected partner.
    for input in "$tests_dir"/*.in; do
        [ -e "$input" ] || continue
        local expected="${input%.in}.expected"
        local line test_id result ms note
        if [ ! -f "$expected" ]; then
            log_err "Missing expected output for $input -- skipping test"
            continue
        fi
        total=$((total + 1))
        line="$(run_test "$bin" "$input" "$expected" "$prog_dir")"
        test_id="${line%%|*}"
        result="$(echo "$line" | cut -d'|' -f2)"
        ms="$(echo "$line" | cut -d'|' -f3)"
        note="$(echo "$line" | cut -d'|' -f4)"
        if [ "$result" = "PASS" ]; then
            passed=$((passed + 1))
            score=$((score + MARKS_PER_TEST))
        else
            ANY_FAILURE=1
        fi
        printf '  %-4s %-15s %4s ms  %s\n' "$test_id" "$result" "$ms" "$note"
        if [ "$VERBOSE" -eq 1 ] && { [ "$result" = "FAIL" ] || [ "$result" = "WHITESPACE_DIFF" ]; }; then
            sed 's/^/    | /' "$prog_dir/$test_id.diff"
        fi
    done

    max_score=$((total * MARKS_PER_TEST))
    if [ "$passed" -eq "$total" ] && [ "$total" -gt 0 ]; then
        status="PASS"
        TOTAL_PASSED_PROGRAMS=$((TOTAL_PASSED_PROGRAMS + 1))
    else
        status="FAIL"
    fi
    printf '%-12s | %-4s | %d/%d tests | %d/%d marks\n' \
        "$name" "$status" "$passed" "$total" "$score" "$max_score" \
        | tee -a "$out_dir/report.txt"
    echo "$name,$status,$passed,$total,$score,$max_score" >> "$out_dir/grades.csv"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
main() {
    # --- Parse command-line options -------------------------------------
    while [ $# -gt 0 ]; do
        case "$1" in
            -t|--timeout)
                TIMEOUT="$2"; shift 2 ;;
            -c|--config)
                CONFIG_FILE="$2"; shift 2 ;;
            -o|--output)
                OUTPUT_DIR="$2"; shift 2 ;;
            -v|--verbose)
                VERBOSE=1; shift ;;
            -h|--help)
                usage; exit 0 ;;
            --) shift; break ;;
            -*)
                log_err "Unknown option: $1"; usage; exit 2 ;;
            *)  break ;;
        esac
    done

    if [ $# -lt 1 ]; then
        log_err "Missing submissions directory."
        usage; exit 2
    fi
    SUBMISSIONS_DIR="$1"
    [ $# -ge 2 ] && TESTS_DIR="$2"

    [ -d "$SUBMISSIONS_DIR" ] || { log_err "Not a directory: $SUBMISSIONS_DIR"; exit 2; }
    [ -d "$TESTS_DIR" ] || { log_err "Not a directory: $TESTS_DIR"; exit 2; }
    command -v "$COMPILER" >/dev/null 2>&1 || { log_err "Compiler not found: $COMPILER"; exit 2; }
    command -v timeout >/dev/null 2>&1 || { log_err "The 'timeout' command is required but not found."; exit 2; }

    load_config "$CONFIG_FILE"

    # --- Prepare output --------------------------------------------------
    mkdir -p "$OUTPUT_DIR/work"
    : > "$OUTPUT_DIR/report.txt"
    echo "program,status,tests_passed,tests_total,score,max_score" > "$OUTPUT_DIR/grades.csv"

    {
        echo "Automated Test Harness -- Grading Summary Report"
        echo "Generated: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Submissions: $SUBMISSIONS_DIR"
        echo "Tests:       $TESTS_DIR"
        echo "Timeout:     ${TIMEOUT}s per test | Marks per test: $MARKS_PER_TEST"
        echo "Compiler:    $COMPILER $CXXFLAGS"
        echo "------------------------------------------------------------"
    } >> "$OUTPUT_DIR/report.txt"

    log_msg "Test harness started (timeout=${TIMEOUT}s, marks/test=$MARKS_PER_TEST)"
    log_msg "Submissions: $SUBMISSIONS_DIR | Tests: $TESTS_DIR"

    # --- Grade every .cpp file in the submissions directory --------------
    shopt -s nullglob
    local found=0
    for src in "$SUBMISSIONS_DIR"/*.cpp; do
        found=1
        grade_program "$src" "$TESTS_DIR" "$OUTPUT_DIR"
    done
    shopt -u nullglob

    if [ "$found" -eq 0 ]; then
        log_err "No .cpp files found in $SUBMISSIONS_DIR"
        exit 2
    fi

    # --- Final summary ----------------------------------------------------
    {
        echo "------------------------------------------------------------"
        echo "Programs graded: $TOTAL_PROGRAMS"
        echo "Fully passed:    $TOTAL_PASSED_PROGRAMS"
        echo "Report: $OUTPUT_DIR/report.txt"
        echo "CSV:    $OUTPUT_DIR/grades.csv"
    } | tee -a "$OUTPUT_DIR/report.txt"

    log_msg "Done. $TOTAL_PASSED_PROGRAMS/$TOTAL_PROGRAMS programs passed all tests."

    [ "$ANY_FAILURE" -eq 0 ]
}

main "$@"
