# System Design Document

## Automated Test Harness for C++ Programs

Course: CSC322 Operating Systems — Class Project
Student: Zohaib Ahmad Tariq (FA23-BCT-054)
Date: December 2026

## 1. Problem

In a programming course, a teacher has to check many student programs
by hand: compile each one, run it with several inputs, compare the
output with the expected answer, and add up the marks. That is slow,
and two students with the same mistake can easily get different marks.
This project is a small framework that does the whole job the same way
every time: compile, run, compare, score, report.

## 2. What the system does

Given a folder of student `.cpp` files and a folder of test cases, the
harness:

1. Compiles each program with `g++`.
2. Runs the compiled program once per test case, feeding it the test
   input on stdin.
3. Captures stdout and stderr in separate files.
4. Compares stdout with the expected output using `diff`.
5. Gives marks (2 per passed test, set in the config file).
6. Writes a grading summary (`report.txt`) and a CSV (`grades.csv`).

A program that does not compile scores 0 and is not run. A program
that hangs is killed after a time limit. A program that crashes is
reported as a crash, not as a wrong answer.

## 3. Components

See Figure 1 (architecture diagram) in the report and in `diagrams/`.

| Component | Job | How it is built |
|---|---|---|
| Command-line parser | Reads options (`-t`, `-c`, `-o`, `-v`) and the two directories | `main()` in `test_harness.sh` |
| Config loader | Reads `harness.conf` (timeout, marks, compiler, flags) | `load_config()` |
| Compiler stage | Builds one program with g++, saves compiler output | `compile_program()` |
| Test runner | Runs the binary under `timeout`, captures stdout/stderr, times it | `run_test()` |
| Comparator | Exact `diff` first; if that fails, a whitespace-insensitive `diff -b -w` to tell a formatting slip apart from a wrong answer | inside `run_test()` |
| Scorer | Adds marks per passed test, writes one line per program | `grade_program()` |
| Report generator | Appends the per-program lines to `report.txt` and `grades.csv` | `grade_program()` + `main()` |

The whole harness is one Bash script (about 300 lines, commented).
Bash was chosen because the job is mostly "run a program, redirect
files, compare files" — exactly what the shell is for. No extra
libraries or services are needed.

## 4. Data flow

See Figure 2 (data-flow diagram) in the report and in `diagrams/`.

```
student .cpp ──► compile (g++) ──► binary ──► run with tN.in
                                                        │
                                   expected tN.expected ──┘
                                                        ▼
                                              diff actual vs expected
                                                        │
                                                        ▼
                                     PASS / FAIL / WHITESPACE_DIFF /
                                     TIMEOUT / RUNTIME_ERROR
                                                        │
                                                        ▼
                                              score ──► report.txt
                                                        └─► grades.csv
```

Each program gets its own working directory (`output/work/<name>/`)
with the binary, the compiler log, and one `.stdout`, `.stderr` and
`.diff` file per test. Nothing is shared between programs, so a bad
program cannot affect the grading of the next one.

## 5. Test-case format

A test case is two files in the tests directory with the same base
name:

- `t1.in` — input given to the program on stdin.
- `t1.expected` — the exact output the program must print.

The harness finds every `*.in` file on its own, so adding a test is
just adding two files. If an `.expected` file is missing, the harness
prints an error and skips that test instead of crashing.

## 6. Scoring rules

- Each test is worth `MARKS_PER_TEST` marks (default 2).
- A test earns marks only when stdout matches the expected output
  exactly (`diff` finds no difference).
- `WHITESPACE_DIFF` earns 0 marks, but the report says the logic was
  right and only the spacing was wrong, so the teacher can decide.
- A program that fails to compile gets 0 for all tests.
- A program that writes to stderr but prints the right stdout still
  passes; the stderr text is kept for the teacher.

## 7. Error handling

| Situation | What happens |
|---|---|
| Missing submissions or tests directory | Error message, exit code 2 |
| No `.cpp` files in the submissions directory | Error message, exit code 2 |
| Compiler not found | Error message, exit code 2 |
| Program does not compile | `COMPILE_ERROR`, 0 marks, tests skipped |
| Program hangs | Killed after the timeout, `TIMEOUT` |
| Program crashes (segfault, abort, ...) | `RUNTIME_ERROR` with the exit code |
| Missing `.expected` file | Error message, that test skipped |
| A student program fails | Only that program is affected; the harness keeps going |

The script uses `set -u` (unset variables are an error) but deliberately
does not use `set -e`: a failing student program must never stop the
whole grading run.

## 8. Limits of this design

- The harness compares exact text output. Programs with a graphical
  interface, random output, or several acceptable answers do not fit
  this model.
- Tests run one after another, not in parallel, so a large class takes
  longer (about 3–4 seconds per program plus any timeouts).
- There is no sandbox: a student program runs with the same rights as
  the teacher. For untrusted code it should be run in a container or
  under a restricted user. This is listed as future work in the report.
