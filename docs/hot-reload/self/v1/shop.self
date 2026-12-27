"Version 1: the objects and their first methods."
_AddSlots: (| cartProto = (| parent* = traits clonable. price <- 5 |) |).
_AddSlots: (| shopT = (| parent* = traits clonable. fileCount <- 0.
    step = ( fileCount: fileCount succ. 'old' ).
    loop = ( [ driver loopWord: 'old'. process this sleep: 10 ] loop ).
    tail = ( driver tailWord: 'old'. process this sleep: 10. tail ).
    down: n = ( n = 0 ifTrue: [ 'bottom' ] False: [ down: n - 1 ] ) |) |).
