#!/bin/sh
# Check the command's own input diagnostics, including the position.
set -eu
test "$#" -eq 1 && test -x "$1" || { echo 'Usage: sh tools/verify-wave-inputs.sh WAVES_EXECUTABLE' >&2; exit 2; }
waves=$1
reject_wave() {
    field=$1
    shift
    if result=$("$waves" "$@" 2>&1); then
        echo "Unexpectedly accepted $*" >&2
        exit 1
    else
        status=$?
    fi
    if [ "$status" -ne 1 ] || [ "$result" != "waves: malformed input at $field" ]; then
        printf 'Expected rejection at %s for %s, got exit %s and %s\n' "$field" "$*" "$status" "$result" >&2
        exit 1
    fi
}
reject_wave 1 transfer 24 1 0 1 1
reject_wave 2 transfer 16 17 0 1 1 192 0.02 capillary
reject_wave 4 transfer 16 1 0 -0.5 0
reject_wave 5 transfer 16 1 0 apic 1
reject_wave 5 transfer 16 1 0 0 1
reject_wave 5 transfer 16 1 0 1 1.1
reject_wave 5 transfer 16 1 0 1 nan
reject_wave 6 transfer 16 1 0 1 0 22
reject_wave 7 transfer 16 1 0 1 1 96 0.2
reject_wave 8 transfer 16 1 0 1 1 96 0.02 mixed
reject_wave 1 balance 24 1 apic
reject_wave 3 balance 32 1 unknown
reject_wave 1 modes 24 1 0 apic
reject_wave 2 modes 16 4 0 apic
reject_wave 4 modes 32 1 0 unknown
reject_wave 1 reference 7 1 192 0.01
reject_wave 1 reference 33 1 192 0.01
reject_wave 2 reference 12 101 192 0.01
reject_wave 3 reference 12 1 95 0.01
reject_wave 4 reference 12 1 192 0.04
reject_wave 4 reference 12 1 192 nan
echo 'Rejected 21 malformed wave commands at the expected positions.'
