# One process for all questions. source runs shop.tcl again in the same interpreter.
proc say {key answer saw} {
    puts "$key\t$answer\t$saw"
}

# Saves another version over shop.tcl, sources it and checks that a call runs it.
proc save {version} {
    file copy -force $version/shop.tcl shop.tcl
    uplevel #0 {source shop.tcl}
    set word [string map {v1 old v2 new} $version]
    set got [step]
    if {$got ne $word} {
        puts stderr "the new code did not arrive: $version answers $got"
        exit 1
    }
}

file copy -force v1/shop.tcl shop.tcl
source shop.tcl
puts "tcl: [info patchlevel]"
set count 0
set stop 0
set seen {}
set round 0
Cart create cart
if {[step] ne "old"} {
    puts stderr "v1 does not answer old"
    exit 1
}

# The loop runs here and the new version is sourced from inside it.
proc wait {} {
    global round count calls made before calls_before made_before made_after own from_new seen stop
    if {[incr round] == 1} {
        set before $count
        set calls_before $calls
        set made_before $made
        save v2
        set made_after $made
        if {$calls > $calls_before} {
            set own "went on"
        } else {
            set own "started again ($calls_before before, $calls after)"
        }
        set from_new [llength $seen]
    }
    if {$round > 20} {
        set stop 1
    }
}
loop wait
if {[llength $seen] <= 20} {
    puts stderr "the loop did not run"
    exit 1
}

set kept [expr {$count > $before && [cart price] == 5}]
say keeps-state [expr {!$kept ? "no" : $made_after > $made_before ? "yes" : "partly"}] \
    "the counter elsewhere went on from $before to $count, price [cart price]; the counter of the file, set only if info exists says it is not there, went from $made_before to $made_after; one set with a plain set $own"

Cart create fresh
if {[fresh discount] != 1} {
    puts stderr "a new object has no discount"
    exit 1
}
set has [expr {![catch {cart discount} got]}]
say new-fields [expr {$has ? "yes" : "no"}] "a new object has discount 1; the old one has the method and answers: $got"

set after [lsort -unique [lrange $seen $from_new end]]
# The same change under a loop that ends each round with tailcall.
save v1
set again_from 0
set rounds 0
set stop 0
set seen {}
proc wait_again {} {
    global rounds again_from seen stop
    if {[incr rounds] == 1} {
        save v2
        set again_from [llength $seen]
    }
    if {$rounds >= 5000} {
        set stop 1
    }
}
loop_again wait_again
if {[llength $seen] != 5000} {
    puts stderr "the loop with tailcall did not run"
    exit 1
}
set moved [expr {"new" in [lrange $seen $again_from end]}]
say loop-moves-on [expr {"new" in $after ? "yes" : $moved ? "partly" : "no"}] \
    "the loop goes on with \[$after\]; one written with tailcall [expr {$moved ? "moves on, and ran $rounds rounds" : "stays"}]"
save v2

save misfit
Cart create other
say refuses-misfit [expr {[cart price] eq [other price] ? "yes" : "no"}] \
    "accepted: price is \"[cart price]\" in the old object and \"[other price]\" in a new one"

save v2
set before $count
save v1
say way-back [expr {$count > $before ? "partly" : "no"}] \
    "sourcing the old file again runs the old code with the count of now ($count); there is no command for it"
