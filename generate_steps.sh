#!/bin/bash
# generate_steps.sh: Convert the wrapper_test.sh step archive into JSON.
#


echo "["
FIRST=true   
STEP=0       

# Iterate over all captured C source files in sorted (i.e. chronological) order.
for CFILE in $(ls /tmp/perses_steps/step_*.c | sort); do

    # Derive the companion .result filename by stripping the .c extension.
    RESULT_FILE="${CFILE%.c}.result"

    # Read the numeric exit code saved by wrapper_test.sh.
    # Fall back to "1" (FAIL) if the file is missing, to handle partial runs.
    RESULT=$(cat "$RESULT_FILE" 2>/dev/null || echo "1")


    #   0 = PASS  (candidate was interesting; Perses kept it)
    #   1 = FAIL  (candidate was not interesting; Perses discarded it)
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

    # Emit the JSON object for this step.
    echo "  {"
    echo "    \"stepId\": $STEP,"
    echo "    \"status\": \"$STATUS\","
    echo "    \"program\": \"$PROGRAM\""
    echo -n "  }"   

    STEP=$((STEP + 1))
done

echo ""
echo "]"