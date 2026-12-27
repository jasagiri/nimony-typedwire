\ version new
marker -newer
begin-structure cart  field: cart-price  field: cart-discount  end-structure
\ a counter that this file itself starts at 0; [UNDEFINED] keeps the one there is
[undefined] own [if]  variable own  [then]
: current-word-new ( -- c-addr u ) 1 own +!  s" new" ;
' current-word-new is current-word
\ the body of the loop is written into the word itself
: run ( -- ) begin  s" new" saw-body  current-word saw-call  tick until ;
