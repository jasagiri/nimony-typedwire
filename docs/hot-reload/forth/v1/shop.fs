\ version old
begin-structure cart  field: cart-price  end-structure
\ a counter that this file itself starts at 0; [UNDEFINED] keeps the one there is
[undefined] own [if]  variable own  [then]
: current-word-old ( -- c-addr u ) 1 own +!  s" old" ;
' current-word-old is current-word
\ the body of the loop is written into the word itself
: run ( -- ) begin  s" old" saw-body  current-word saw-call  tick until ;
