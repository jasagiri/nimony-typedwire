"A change in the way of Self: only the slots that change are named, so fileCount stays."
shopT _AddSlots: (| step = ( fileCount: fileCount succ. 'old' ).
    loop = ( [ driver loopWord: 'old'. process this sleep: 10 ] loop ).
    tail = ( driver tailWord: 'old'. process this sleep: 10. tail ) |).
