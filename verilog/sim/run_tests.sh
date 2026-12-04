#!/usr/bin/env bash
# Assemble every program in sw/programs, build the expected state with the
# ISS, then simulate both CPUs with Icarus Verilog.
#   cd sim && ./run_tests.sh
set -e
cd "$(dirname "$0")"

RTL="-I ../rtl/common ../rtl/common/*.v ../rtl/single_cycle/*.v ../rtl/pipeline/*.v"
status=0

for src in ../sw/programs/*.s; do
    name=$(basename "$src" .s)
    python3 ../sw/asm16.py "$src" -o "../sw/programs/$name.hex" > /dev/null
    python3 ../sw/iss16.py "../sw/programs/$name.hex" --expect "../sw/programs/$name.expect" > /dev/null
    for pipe in 0 1; do
        vvp_file="tb_${name}_${pipe}.vvp"
        iverilog -g2005 -o "$vvp_file" \
            -P tb_cpu16.PIPELINE=$pipe \
            -P tb_cpu16.TRACE=0 \
            -P "tb_cpu16.ROM_FILE=\"../sw/programs/$name.hex\"" \
            -P "tb_cpu16.EXPECT_FILE=\"../sw/programs/$name.expect\"" \
            tb_cpu16.v $RTL
        out=$(vvp -n "$vvp_file")
        echo "$out" | grep -E "^---|PASS|FAIL|stall"
        echo "$out" | grep -q "^PASS" || status=1
        rm -f "$vvp_file"
    done
done
exit $status
