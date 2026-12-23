type
  Blob* = object
    id*: int
    data*: string
  BlobMore* = object          ## another type for the same: the peer has to be asked
    id*: int
    data*: string
    more*: int
  Load* = object
    rounds*: int
  Sum* = object
    sum*: uint64

func burn*(x: Load): Sum =
  var h = 14695981039346656037'u64
  for i in 0 ..< x.rounds: h = (h xor uint64(i)) * 1099511628211'u64
  result = Sum(sum: h)
