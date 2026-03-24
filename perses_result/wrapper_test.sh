#!/bin/bash

# wrapper_test.sh — Logging wrapper around test.sh for Perses reduction sessions.
#

mkdir -p /tmp/perses_steps

# --- Assign a sequential step number ---
# Count how many *.c snapshots are already in the archive.  The result becomes
# the index for this invocation.  `2>/dev/null` prevents an error message when
# the glob matches nothing (first ever call).
STEP_NUM=$(ls /tmp/perses_steps/*.c 2>/dev/null | wc -l)

# Zero-pad the step number to four digits (e.g. 0007) so that lexicographic
# and numeric sort order agree when listing files later.
PADDED=$(printf '%04d' $STEP_NUM)

# --- Snapshot the candidate source ---
# Perses places the current candidate in `failing.c` in its temp working
# directory.  Copy it into the archive under the padded step name.
cp failing.c "/tmp/perses_steps/step_${PADDED}.c"

# --- Run the real interestingness test ---
# Delegate to test.sh, which compiles and runs the candidate and returns 0 if
# the target bug (SIGFPE) is still present, or 1 if it has been reduced away.
bash /home/skai0008/perses-test/test.sh
RESULT=$?

# --- Record the outcome ---
# Write the numeric exit code (0 = interesting / PASS, 1 = not interesting / FAIL)
# to a companion .result file so generate_steps.sh can reconstruct the history.
echo $RESULT > "/tmp/perses_steps/step_${PADDED}.result"

# Propagate test.sh's exit code so Perses sees the correct interestingness verdict.
exit $RESULT