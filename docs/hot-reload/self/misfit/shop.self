"A change in the way of Self: only the slots that change are named, so fileCount stays."
shopT _AddSlots: (| step = ( fileCount: fileCount succ. 'misfit' ).
    loop = ( [ driver loopWord: 'misfit'. process this sleep: 10 ] loop ).
    tail = ( driver tailWord: 'misfit'. process this sleep: 10. tail ) |).
cartProto _AddSlots: (| price <- 'five' |).
