"A change in the way of Self: only the slots that change are named, so fileCount stays."
shopT _AddSlots: (| step = ( fileCount: fileCount succ. 'new' ).
    loop = ( [ driver loopWord: 'new'. process this sleep: 10 ] loop ).
    tail = ( driver tailWord: 'new'. process this sleep: 10. tail ) |).
cartProto _AddSlots: (| discount <- 1 |).
