set calls 0 ;# set at the top level of the sourced file

if {![info exists made]} {
    set made 0 ;# the same, but kept when the file is sourced again
}

proc step {} {
    global count calls made
    incr calls
    incr made
    incr count
    return new
}

# Never returns until told to; calls wait each round.
proc loop {wait} {
    global stop seen
    while {!$stop} {
        lappend seen new
        {*}$wait
    }
}

# A loop written for a change: tailcall looks the name up again and takes no stack.
proc loop_again {wait} {
    global stop seen
    if {$stop} return
    lappend seen new
    {*}$wait
    tailcall loop_again $wait
}

# The class is made once, and oo::define changes it each time the file is sourced.
if {![info object isa object Cart]} {
    oo::class create Cart
}
oo::define Cart {
    variable -set price discount
    constructor {} {
        set price 5
        set discount 1
    }
    method price {} {
        return $price
    }
    method discount {} {
        return $discount
    }
}
