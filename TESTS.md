# Test Cases and Results

All results below come from the real run of the harness on
19 December 2026 (log: `evidence/harness-run-1.log`). Nothing here is
made up — every number was printed by the harness itself.

## The sample assignment

Every sample program solves the same small task, so the results are
easy to compare:

> The first integer `T` says how many numbers follow. Read the next
> `T` integers and print their sum.

## Test cases

| ID | Purpose | Input (`*.in`) | Expected output (`*.expected`) |
|---|---|---|---|
| T1 | Basic sum | `3`, then `10 20 30` | `60` |
| T2 | Several numbers | `5`, then `1 2 3 4 5` | `15` |
| T3 | Negative number | `1`, then `-7` | `-7` |
| T4 | **Edge case 1:** zero numbers (`T = 0`) | `0` | `0` |
| T5 | **Edge case 2:** large input, 1000 numbers `1..1000` | `1000`, then `1 2 ... 1000` | `500500` |
| T6 | Large values | `4`, then `1000000 2000000 3000000 4000000` | `10000000` |

That is 6 test cases, including the 2 required edge cases (T4: empty
input, T5: large input).

## Sample submissions

| Program | What it is | Expected outcome |
|---|---|---|
| `correct.cpp` | Correct solution | 6/6, 12 marks |
| `wrong_output.cpp` | Off-by-one: adds all numbers except the last | 1/6, 2 marks |
| `no_compile.cpp` | Missing semicolon — does not compile | COMPILE_ERROR, 0 marks |
| `timeout.cpp` | Endless loop after reading the input | TIMEOUT on all tests, 0 marks |
| `crash.cpp` | Null pointer dereference (segfault) | RUNTIME_ERROR on all tests, 0 marks |
| `whitespace.cpp` | Correct sum, but prints a space before and after it | WHITESPACE_DIFF on all tests, 0 marks |

## Results — the real run

Command:

```
./src/test_harness.sh -c src/harness.conf -o output submissions tests
```

Timeout 2 s per test, 2 marks per test. The whole run took about
22 seconds (12 of those are the six 2-second timeouts of the program
that hangs). The harness exited with code 1, which is correct: not
every program passed.

### correct.cpp — 6/6 tests, 12/12 marks

| Test | Result | Time |
|---|---|---|
| T1 | PASS | 7 ms |
| T2 | PASS | 10 ms |
| T3 | PASS | 13 ms |
| T4 | PASS | 70 ms |
| T5 | PASS | 18 ms |
| T6 | PASS | 80 ms |

### wrong_output.cpp — 1/6 tests, 2/12 marks

| Test | Result | Time | Note |
|---|---|---|---|
| T1 | FAIL | 6 ms | expected `60`, got `30` |
| T2 | FAIL | 8 ms | expected `15`, got `10` |
| T3 | FAIL | 51 ms | expected `-7`, got `0` |
| T4 | PASS | 5 ms | `T = 0`, so "all but the last" is still `0` |
| T5 | FAIL | 67 ms | expected `500500`, got `499500` |
| T6 | FAIL | 5 ms | expected `10000000`, got `6000000` |

The real diff for T1 (saved in `evidence/diff-wrong_output-t1.txt`):

```
--- tests/t1.expected
+++ output/work/wrong_output/t1.stdout
@@ -1 +1 @@
-60
+30
```

### no_compile.cpp — COMPILE_ERROR, 0/12 marks

The compiler refused the program (log in
`evidence/compile-error-no_compile.log`):

```
submissions/no_compile.cpp: In function 'int main()':
submissions/no_compile.cpp:11:5: error: expected ',' or ';' before 'long'
```

No test was run for this program, which is the correct behaviour: a
program that does not build cannot be tested.

### timeout.cpp — TIMEOUT on all 6 tests, 0/12 marks

Every test took just over 2 seconds and was then killed by the
harness (T1 2005 ms, T2 2010 ms, T3 2023 ms, T4 2078 ms, T5 2005 ms,
T6 2006 ms). Without the timeout, this one program would have hung
the whole grading run.

### crash.cpp — RUNTIME_ERROR on all 6 tests, 0/12 marks

Every test ended with exit code 139, which is 128 + 11 (SIGSEGV):
the program crashed with a segmentation fault before printing
anything. The harness records the crash instead of treating the
empty output as a normal wrong answer.

### whitespace.cpp — WHITESPACE_DIFF on all 6 tests, 0/12 marks

The sums were all correct, but every line had an extra space before
and after the number (for example ` 60 ` instead of `60`). The exact
diff fails, so no marks are given, but the harness notes
"differs only in whitespace", so the teacher can see the logic was
right.

## Grading summary (from `output/report.txt`)

```
correct      | PASS | 6/6 tests | 12/12 marks
crash        | FAIL | 0/6 tests | 0/12 marks
no_compile   | COMPILE_ERROR | 0/6 tests | 0/12 marks
timeout      | FAIL | 0/6 tests | 0/12 marks
whitespace   | FAIL | 0/6 tests | 0/12 marks
wrong_output | FAIL | 1/6 tests | 2/12 marks
------------------------------------------------------------
Programs graded: 6
Fully passed:    1
```

## What the results show

- The harness gives full marks to a correct program and partial
  marks (2/12) to a program with one small logic error — exactly the
  behaviour a teacher wants.
- Compile errors, hangs and crashes are each reported in their own
  way instead of all being lumped together as "wrong".
- The whitespace case shows the harness can tell a formatting slip
  apart from a wrong answer, which is useful when deciding marks.
- One run covers all six programs, so grading a whole class is a
  single command instead of a separate manual check per student.
