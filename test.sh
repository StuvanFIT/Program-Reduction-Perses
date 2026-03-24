#!/bin/bash

# test.sh — Perses interestingness test for C program reduction.
#
# Perses calls this script once per candidate program to decide whether the
# candidate is "interesting" (i.e. still exhibits the target bug).  Perses
# invokes the script from a temporary working directory where it has already
# written the current candidate as `failing.c`.  The script must exit 0 to
# keep the candidate and exit non-zero to discard it.

# --- Compilation step ---
# Compile the candidate with:
#   -w            suppress all warnings (keeps stderr clean; only real errors matter)
#   -O0           disable optimisations so the crash is not compiled away
#   2>/dev/null   discard compiler diagnostics — we only care about the exit code
# The binary is placed in /tmp so it is writable from any working directory.
gcc -w -O0 -o /tmp/perses_candidate_bin failing.c 2>/dev/null

# If compilation failed the candidate is structurally invalid (e.g. Perses
# removed a declaration that was still needed).  Discard it immediately.
if [ $? -ne 0 ]; then
    exit 1
fi

# --- Execution step ---
# Run the compiled binary.  stderr is suppressed so that crash messages
# (e.g. "Floating point exception") do not pollute Perses' output.
/tmp/perses_candidate_bin 2>/dev/null
EXIT=$?

# --- Interestingness check ---
# We are reducing a program that triggers a floating-point exception (SIGFPE).
#   Exit code 136 = 128 + 8 = process killed by signal 8 (SIGFPE) — reported
#                   by the shell when the signal is delivered to the process.
#   Exit code   8 = SIGFPE signal number, returned directly in some environments.
# Either value means the crash is still present → candidate is interesting → exit 0.
# Any other exit code means the bug is gone → discard the candidate → exit 1.
if [ $EXIT -eq 136 ] || [ $EXIT -eq 8 ]; then
    exit 0
else
    exit 1
fi