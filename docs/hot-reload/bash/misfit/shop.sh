# The price is a list here, not a number.
calls=0 # set at the top level of the sourced file

: "${made:=0}" # the same, but kept when the file is sourced again

new_cart() {
    declare -gA "$1=()"
    local -n cart=$1
    cart[price]="5 EUR"
}

step() {
    calls=$((calls + 1))
    made=$((made + 1))
    count=$((count + 1))
    word=misfit
}
