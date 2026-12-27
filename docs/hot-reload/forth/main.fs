\ One Gforth for all questions. The word that changes is deferred (DEFER and
\ IS), and each new version is loaded into the running system while the loop
\ of the first version is on the return stack.

defer current-word
variable counter
variable body-new
variable call-new
variable rounds

: tab ( -- ) 9 emit ;
: swap? ( -- flag ) s" NO_SWAP" getenv nip 0= ;
: saw-body ( c-addr u -- ) s" new" str= if true body-new ! then ;
: saw-call ( c-addr u -- ) s" new" str= if true call-new ! then ;
\ called by the loop on every round; on the tenth it loads the new version
: tick ( -- flag )
  1 rounds +!
  rounds @ 10 = swap? and if s" v2/shop.fs" included then
  rounds @ 40 >= ;
: step ( -- c-addr u ) 1 counter +!  current-word ;
: yes/no ( flag -- ) if ." yes" else ." no" then ;

s" v1/shop.fs" included
action-of current-word constant first-action
cart constant first-size
create the-cart cart allot
5 the-cart cart-price !

." gforth: " version-string type cr
step s" old" str= 0= [if] ." not the first version" cr 1 (bye) [then]
variable before  counter @ before !
variable own-before  own @ own-before !
run
step s" new" str= 0= [if] ." the new code did not arrive: v2" cr 1 (bye) [then]

counter @ before @ >  the-cart cart-price @ 5 =  and constant outside-on
own @ own-before @ > constant own-on
." keeps-state" tab  outside-on own-on and [if] ." yes" [else] outside-on [if] ." partly" [else] ." no" [then] [then] tab
." the counter outside went on from " before @ . ." to " counter @ . ." , the one that the replaced file declares under [UNDEFINED] from " own-before @ . ." to " own @ . ." (the loop calls the word on every round), price " the-cart cart-price @ . cr

." new-fields" tab  first-size cart >= yes/no tab
." the object made before is " first-size . ." bytes, the new structure " cart . ." bytes; nothing was allocated for the new field in the old object" cr

." loop-moves-on" tab  body-new @ yes/no tab
." the body of the running loop says " body-new @ [if] ." new" [else] ." old" [then]
." , the deferred word it calls says " call-new @ [if] ." new" [else] ." old" [then] cr

\ way back: MARKER removes the newer words
-newer
action-of current-word first-action = constant restored
restored 0= [if]  first-action is current-word  [then]
counter @ before !
step s" old" str=  counter @ before @ >  and constant back
." way-back" tab  back [if] ." partly" [else] ." no" [then] tab
." MARKER removed the newer words and "
restored [if] ." set the deferred word back" [else] ." left the deferred word on the removed one, it was set back with IS" [then]
." ; the old code ran with the counter at " counter @ . cr

: load-misfit ( -- ) s" misfit/shop.fs" included ;
swap? [if]  ' load-misfit catch  [else]  0  [then] constant refused
refused 0= step s" misfit" str= 0= and [if] ." the new code did not arrive: misfit" cr 1 (bye) [then]
." refuses-misfit" tab  refused yes/no tab
refused [if] ." refused with error " refused .
[else] ." accepted: the field is now " cart . ." bytes, the old object " first-size . ." , its price still reads " the-cart @ . [then] cr
