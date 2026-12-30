#!/bin/sh
# Print the jobs in a stable order. A worker receives one complete line.
set -eu
export LC_ALL=C
case "${1:-}" in
    rest)
        for q in 2 4; do
            for base in 32 64 96; do
                for z in 0 1 2 3 4 5 6 7; do
                    for method in apic filtered; do
                        echo "rest $q $((base+z)) $method"
                    done
                done
            done
        done ;;
    turn)
        for n in 16 32; do
            for depth in 1 2 3; do
                for method in apic filtered; do
                    echo "turn $n $depth $method lattice 0"
                    for seed in 6791 45007 90731; do
                        for kind in ordinary mirrored; do
                            echo "turn $n $depth $method $kind $seed"
                        done
                    done
                done
            done
        done ;;
    mixref)
        for low in 1 2; do
            for sign in plus minus; do echo "mixref $low $sign"; done
        done ;;
    mix|double)
        intervals=192
        seeds='45007 90731 1046527'
        if test "$1" = double; then intervals=384; seeds=45007; fi
        for n in 16 32; do
            for low in 1 2; do
                for sign in plus minus; do
                    for method in apic filtered; do
                        echo "mix $low $sign $n $method lattice 0 $intervals"
                        for seed in $seeds; do
                            for kind in ordinary mirrored; do
                                echo "mix $low $sign $n $method $kind $seed $intervals"
                            done
                        done
                    done
                done
            done
        done ;;
    sweep)
        for height in 4 8 12; do
            for mm in 10 1000; do
                for q in 2 4; do
                    for method in apic filtered; do echo "sweep $height $mm $q $method"; done
                done
            done
        done ;;
    scale)
        for height in 8 16 32 64 128 256; do
            for mm in 10 73 1000; do
                for q in 2 4; do
                    for method in apic filtered; do echo "scale $height $mm $q $method"; done
                done
            done
        done ;;
    limit)
        for k in 4 8 12; do
            for method in apic filtered; do
                for solver in mic mg; do echo "limit $k $method $solver"; done
            done
        done ;;
    partial)
        for base in 32 64; do
            for z in 0 1 2 3 4 5 6 7; do
                for method in apic filtered; do echo "partial $((base+z)) $method"; done
            done
        done ;;
    shelf)
        for n in 16 32; do
            for mm in 10 25 100; do
                for method in apic filtered; do echo "shelf $n $mm $method"; done
            done
        done ;;
    held)
        for n in 24 48; do
            for low in 1 2; do
                for sign in plus minus; do
                    for method in apic filtered; do
                        for seed in 2449003 3661019; do
                            echo "mix $low $sign $n $method ordinary $seed 192"
                        done
                    done
                done
            done
        done ;;
    *) exit 2 ;;
esac
