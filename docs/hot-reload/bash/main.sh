#!/bin/bash
# One shell process for all questions. source runs shop.sh again in the same shell.
set -u

say() {
    printf '%s\t%s\t%s\n' "$1" "$2" "$3"
}

fail() {
    echo "$1" >&2
    exit 1
}

# Saves another version over shop.sh, sources it and checks that a call runs it.
save() {
    local expected=$1
    case $1 in v1) expected=old ;; v2) expected=new ;; esac
    cp "$1/shop.sh" shop.sh
    source ./shop.sh
    step
    [[ $word == "$expected" ]] || fail "the new code did not arrive: $1 answers $word"
}

cp v1/shop.sh shop.sh
source ./shop.sh
echo "bash: $BASH_VERSION"
pid=$BASHPID
count=0 stop=0 round=0 seen=()
new_cart old_cart
step
[[ $word == old ]] || fail "v1 does not answer old"

# The loop runs here and the new version is sourced from inside it.
wait_round() {
    round=$((round + 1))
    if ((round == 1)); then
        before=$count calls_before=$calls made_before=$made
        save v2
        made_after=$made
        if ((calls > calls_before)); then
            own="went on"
        else
            own="started again ($calls_before before, $calls after)"
        fi
        from_new=${#seen[@]}
    fi
    ((round <= 20)) || stop=1
}
run_loop
((${#seen[@]} > 20)) || fail "the loop did not run"
[[ $BASHPID == "$pid" ]] || fail "not the same process"

if ((count > before)) && [[ ${old_cart[price]} == 5 ]]; then kept=yes; else kept=no; fi
if [[ $kept == yes ]] && ((made_after <= made_before)); then kept=partly; fi
say keeps-state "$kept" "the counter elsewhere went on from $before to $count, price ${old_cart[price]}; the counter of the file, set with : \"\${made:=0}\", went from $made_before to $made_after; one set with a plain = $own"

new_cart fresh_cart
[[ ${fresh_cart[discount]-} == 1 ]] || fail "a new record has no discount"
got=${old_cart[discount]-nothing}
[[ $got == 1 ]] && has=yes || has=no
say new-fields "$has" "a new array has discount 1, the old one holds $got; Bash has no types, the record is an associative array"

after=$(printf '%s\n' "${seen[@]:$from_new}" | sort -u | paste -sd,)
[[ $after == *new* ]] && moved=yes || moved=no
say loop-moves-on "$moved" "the loop goes on with [$after]"

save misfit
new_cart other_cart
[[ ${old_cart[price]} == "${other_cart[price]}" ]] && refused=yes || refused=no
say refuses-misfit "$refused" "accepted: price is '${old_cart[price]}' in the old array and '${other_cart[price]}' in a new one"

save v2
before=$count
save v1
((count > before)) && back=partly || back=no
say way-back "$back" "sourcing the old file again runs the old code with the count of now ($count); there is no command for it"
