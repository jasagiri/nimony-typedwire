# The functions of the program. The program sources this file again after a change.
calls=0 # set at the top level of the sourced file

: "${made:=0}" # the same, but kept when the file is sourced again

new_cart() {
    declare -gA "$1=()"
    local -n cart=$1
    cart[price]=5
    cart[discount]=1
}

step() {
    calls=$((calls + 1))
    made=$((made + 1))
    count=$((count + 1))
    word=new
}

# Never returns until told to; calls wait_round each round.
run_loop() {
    while ((!stop)); do
        seen+=(new)
        wait_round
    done
}
