# Perses Visualisation Tool — End to End Workflow Guide

This guide walks you through every command required to go from a failing C program all the way through to a visualised program reduction session in the browser. Every command below can be copied and pasted directly into your terminal.

---

## Prerequisites

Make sure you have the following installed and available on your system before starting:

- Java (for running Perses)
- GCC (for compiling C candidates)
- Bash

---

## Step 1 — Set Up Your Working Directory

Create a dedicated folder for your Perses test session and navigate into it.

```bash
mkdir ~/perses-test
cd ~/perses-test
```

---

## Step 2 — Create the Failing Program

Create the C source file that contains the bug you want to preserve during reduction. This file is named `failing.c`.

```bash
cat > failing.c << 'EOF'
#include <stdio.h>

int add(int a, int b) {
    return a + b;
}

int multiply(int a, int b) {
    return a * b;
}

int helper_one(int x) {
    int temp = multiply(x, 2);
    return temp + 1;
}

int helper_two(int x) {
    int temp = add(x, 10);
    return temp - 5;
}

int unused_function(int x) {
    return x * x * x;
}

int main() {
    int a = 5;
    int b = helper_one(a);
    int c = helper_two(b);
    int d = add(a, b);
    int e = multiply(c, d);
    printf("result: %d\n", e);
    // This division by zero is the "bug" we want to preserve
    int bad = a / 0;
    return 0;
}
EOF
```

---

## Step 3 — Create the Interestingness Test Script

Create `test.sh`. This is the script Perses calls on every candidate program to decide whether the bug is still present. It exits `0` (keep) if the bug is preserved, or a non-zero code (discard) if the bug is gone.

```bash
cat > test.sh << 'EOF'
#!/bin/bash
# test.sh
# Perses runs this script from the temp directory
# where failing.c already exists -- so just use it directly

gcc -w -O0 -o /tmp/perses_candidate_bin failing.c 2>/dev/null
if [ $? -ne 0 ]; then
    exit 1
fi

/tmp/perses_candidate_bin 2>/dev/null
EXIT=$?

if [ $EXIT -eq 136 ] || [ $EXIT -eq 8 ]; then
    exit 0
else
    exit 1
fi
EOF
```

Make `test.sh` executable:

```bash
chmod +x test.sh
```

Verify that `test.sh` correctly identifies the bug in `failing.c` before proceeding. A result of `0` means the bug was detected successfully:

```bash
cp failing.c /tmp/failing.c && cd /tmp && bash ~/perses-test/test.sh; echo "Exit code: $?"; cd ~/perses-test
```

---

## Step 4 — Create the Wrapper Script

Create `wrapper_test.sh`. This script intercepts every single candidate test call that Perses makes and saves a snapshot of the current candidate program at that moment. This is what generates the step by step history that feeds into the visualisation tool.

```bash
cat > wrapper_test.sh << 'EOF'
#!/bin/bash
# wrapper_test.sh -- Logging wrapper around test.sh for Perses reduction sessions.

mkdir -p /tmp/perses_steps

# Assign a sequential step number.
# Count how many *.c snapshots are already in the archive.
STEP_NUM=$(ls /tmp/perses_steps/*.c 2>/dev/null | wc -l)

# Zero-pad the step number to four digits (e.g. 0007)
PADDED=$(printf '%04d' $STEP_NUM)

# Snapshot the candidate source.
# Perses places the current candidate in `failing.c` in its temp working directory.
cp failing.c "/tmp/perses_steps/step_${PADDED}.c"

# Run the real interestingness test.
bash ~/perses-test/test.sh
RESULT=$?

# Record the outcome.
# 0 = interesting / PASS, 1 = not interesting / FAIL
echo $RESULT > "/tmp/perses_steps/step_${PADDED}.result"

# Propagate test.sh's exit code so Perses sees the correct verdict.
exit $RESULT
EOF
```

Make `wrapper_test.sh` executable:

```bash
chmod +x wrapper_test.sh
```

---

## Step 5 — Create the JSON Generation Script

Create `generate_steps.sh`. This script reads all the saved step snapshots from `/tmp/perses_steps/` and converts them into a single `steps.json` file that the visualisation tool accepts.

```bash
cat > generate_steps.sh << 'EOF'
#!/bin/bash
# generate_steps.sh: Convert the wrapper_test.sh step archive into JSON.

echo "["

FIRST=true
STEP=0

# Iterate over all captured C source files in sorted (chronological) order.
for CFILE in $(ls /tmp/perses_steps/step_*.c | sort); do

    # Derive the companion .result filename.
    RESULT_FILE="${CFILE%.c}.result"

    # Read the numeric exit code saved by wrapper_test.sh.
    # Fall back to "1" (FAIL) if the file is missing.
    RESULT=$(cat "$RESULT_FILE" 2>/dev/null || echo "1")

    if [ "$RESULT" = "0" ]; then
        STATUS="PASS"
    else
        STATUS="FAIL"
    fi

    PROGRAM=$(cat "$CFILE" | sed 's/\\/\\\\/g' | sed 's/"/\\"/g' | awk '{printf "%s\\n", $0}')

    if [ "$FIRST" = true ]; then
        FIRST=false
    else
        echo ","
    fi

    echo "  {"
    echo "    \"stepId\": $STEP,"
    echo "    \"status\": \"$STATUS\","
    echo "    \"program\": \"$PROGRAM\""
    echo -n "  }"

    STEP=$((STEP + 1))
done

echo ""
echo "]"
EOF
```

Make `generate_steps.sh` executable:

```bash
chmod +x generate_steps.sh
```

---

## Step 6 — Clean Any Previous Runs

Clear out any leftover step snapshots from a previous session before starting a fresh run:

```bash
rm -rf /tmp/perses_steps
mkdir -p /tmp/perses_steps
```

---

## Step 7 — Run Perses with the Wrapper Script

Run Perses using `wrapper_test.sh` as the interestingness test. This will intercept every candidate and save all intermediate steps. Make sure `perses_deploy.jar` is in your working directory, or adjust the path accordingly.

```bash
java -jar perses_deploy.jar --input-file failing.c --test-script wrapper_test.sh --verbosity INFO 2>&1 | tee perses.log
```

This command will take a few minutes to complete depending on the complexity of `failing.c`. You will see live Perses log output in your terminal, which is also saved to `perses.log`.

---

## Step 8 — Verify the Steps Were Captured

Once Perses finishes, verify that the step snapshots were saved correctly.

View all captured step files:

```bash
ls /tmp/perses_steps/
```

Count how many steps were captured:

```bash
ls /tmp/perses_steps/*.c | wc -l
```

Inspect the original program (step 0):

```bash
cat /tmp/perses_steps/step_0000.c
```

Check the result of step 0 (0 = PASS, 1 = FAIL):

```bash
cat /tmp/perses_steps/step_0000.result
```

Inspect a later step, for example step 5:

```bash
cat /tmp/perses_steps/step_0005.c
```

---

## Step 9 — Generate the JSON File

Run `generate_steps.sh` to convert all captured steps into `steps.json`:

```bash
bash generate_steps.sh > steps.json
```

Verify the file was created and is not empty:

```bash
wc -l steps.json
```

Preview the first 30 lines to confirm the JSON structure looks correct:

```bash
head -30 steps.json
```

The JSON structure for each step looks like this:

```json
{
  "stepId": 0,
  "status": "PASS",
  "program": "#include <stdio.h>\nint main() { ... }"
}
```

---

## Step 10 — Upload to the Visualisation Tool

Your `steps.json` file is now ready. Navigate to the visualisation tool and upload the file:

[https://perses-visualizer.vercel.app/](https://perses-visualizer.vercel.app/)

Use the drag and drop upload area on the homepage to upload your `steps.json` file.

---

## Quick Reference — Full Command Sequence

If you have already set everything up and just want to run a fresh session from scratch, use this sequence:

```bash
cd ~/perses-test
rm -rf /tmp/perses_steps
mkdir -p /tmp/perses_steps
java -jar perses_deploy.jar --input-file failing.c --test-script wrapper_test.sh --verbosity INFO 2>&1 | tee perses.log
bash generate_steps.sh > steps.json
```

Then upload `steps.json` to [https://perses-visualizer.vercel.app/](https://perses-visualizer.vercel.app/).

---

## Troubleshooting

**Perses is not finding `test.sh`**

Make sure the path inside `wrapper_test.sh` to `test.sh` matches your actual directory. If you used a different folder name than `~/perses-test`, update this line in `wrapper_test.sh`:

```bash
bash ~/perses-test/test.sh
```

**No steps were captured after the run**

Check that `/tmp/perses_steps/` exists and that `wrapper_test.sh` was used (not `test.sh` directly). Re-run the clean command and try again:

```bash
rm -rf /tmp/perses_steps
mkdir -p /tmp/perses_steps
```

**`steps.json` is empty or malformed**

Check that the step files exist before running the generator:

```bash
ls /tmp/perses_steps/*.c | wc -l
```

If the count is 0, Perses did not use the wrapper. Ensure you passed `--test-script wrapper_test.sh` to the Perses command, not `--test-script test.sh`.

**GCC compilation errors during the run**

Ensure GCC is installed and accessible on your PATH:

```bash
gcc --version
```

**Java not found**

Ensure Java is installed and accessible on your PATH:

```bash
java -version
```