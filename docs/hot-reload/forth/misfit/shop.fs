\ version misfit
begin-structure cart  2field: cart-price  end-structure
\ a counter that this file itself starts at 0; [UNDEFINED] keeps the one there is
[undefined] own [if]  variable own  [then]
: current-word-misfit ( -- c-addr u ) 1 own +!  s" misfit" ;
' current-word-misfit is current-word
\ the body of the loop is written into the word itself
: run ( -- ) begin  s" misfit" saw-body  current-word saw-call  tick until ;
