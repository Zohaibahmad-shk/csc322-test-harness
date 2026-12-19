# Automated Test Harness for C++ Programs

A Bash script framework that compiles student C++ programs, runs them
against predefined test inputs, compares their output with the expected
output using `diff`, assigns scores, and writes a grading summary report.

Course: CSC322 Operating Systems — Class Project
Student: Zohaib Ahmad Tariq (FA23-BCT-054)
Date: December 2026

## What you need

- Ubuntu 24.04 LTS — tested with Bash 5.2 and g++ 13.3.0. On a Windows
  machine, run it inside WSL Ubuntu (it is a Bash script, so it does not
  run in cmd or PowerShell).
- `g++` (C++ compiler) — install it once in WSL Ubuntu with:
  `sudo apt install build-essential`
- `bash`, `diff`, `timeout` (all standard on Linux)

Check with:

```
g++ --version
```

## Files in this package

| File / folder | What it is |
|---|---|
| `src/test_harness.sh` | The harness itself (Bash, commented) |
| `src/harness.conf` | Settings: timeout, marks per test, compiler flags |
| `tests/` | Test cases: `t1.in` ... `t6.in` and matching `t1.expected` ... |
| `submissions/` | Six sample student programs (see TESTS.md) |
| `output/` | Results of the last run: `report.txt`, `grades.csv`, `work/` |
| `evidence/` | Terminal logs from the real runs |
| `diagrams/` | Architecture and data-flow diagrams (PNG) |
| `README.md` | This file |
| `DESIGN.md` | System design document |
| `TESTS.md` | Test-case documentation with real results |
| `report/` | The project report (DOCX + PDF) |

## How to run it

From the project folder (in WSL Ubuntu on Windows, or any Linux
terminal):

```
./src/test_harness.sh submissions tests
```

That grades every `.cpp` file in `submissions/` against the tests in
`tests/` and writes the results to `output/`. The full run takes about
20 seconds (most of it is the sample program that hangs — the harness
kills it after the 2-second timeout, six times).

Useful options:

```
./src/test_harness.sh --help                 # show all options
./src/test_harness.sh -t 5 submissions tests  # 5-second timeout per test
./src/test_harness.sh -v submissions tests    # also print diffs for failures
./src/test_harness.sh -o my_results submissions tests   # different output folder
```

Exit codes: `0` = every program passed every test; `1` = at least one
failure; `2` = usage error (for example, a missing directory).

## How to add a new student program

Drop the `.cpp` file into `submissions/` (one file = one student) and
run the harness again. The file name (without `.cpp`) is used as the
program name in the report.

## How to add a new test case

Add two files to `tests/` with the same base name:

- `t7.in` — the input fed to the program on stdin
- `t7.expected` — the exact output the program should print

The harness picks up every `*.in` file automatically. Marks per test
are set in `src/harness.conf` (`MARKS_PER_TEST`, default 2).

## How to read the results

`output/report.txt` — plain-text summary, one line per program:

```
correct      | PASS | 6/6 tests | 12/12 marks
wrong_output | FAIL | 1/6 tests | 2/12 marks
```

`output/grades.csv` — the same data as a spreadsheet:

```
program,status,tests_passed,tests_total,score,max_score
correct,PASS,6,6,12,12
```

`output/work/<program>/` — per-program working files: the compiled
binary, `compile.log`, and for every test the captured `stdout`,
`stderr` and the `diff` (only created when the output differed).

## How the harness decides a result

| Result | Meaning |
|---|---|
| `PASS` | stdout matches the expected output exactly |
| `FAIL` | stdout is different (the diff is saved) |
| `WHITESPACE_DIFF` | only spaces/tabs/newlines differ — logic is right, format is not; 0 marks, reason noted |
| `TIMEOUT` | the program ran longer than the limit and was killed |
| `RUNTIME_ERROR` | the program crashed (for example exit code 139 = segfault) |
| `COMPILE_ERROR` | g++ could not build it — 0 marks, no tests run |

Only an exact match earns marks. A program that writes to stderr but
produces the right stdout still passes; the stderr text is kept in
`work/<program>/` for the teacher to look at.

## The sample assignment used here

The six sample programs all solve the same small task: the first
integer `T` says how many numbers follow; read the next `T` integers
and print their sum. The samples show every outcome the harness can
produce — see TESTS.md for the full table.

## Cleaning up

The harness only writes inside the output directory (`output/` by
default). To remove all results:

```
rm -rf output
```

Binaries built from the sample programs live in `output/work/` and
are removed with it. Nothing is installed on the system.
