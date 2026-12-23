## Three versions of what the two programs of this example say to each other.

type
  Priority* = enum low, normal, high

  JobV1* = object
    id*: int
    name*: string
    numbers*: seq[int]

  JobV2* = object             ## v1 and two new fields
    id*: int
    name*: string
    numbers*: seq[int]
    priority*: Priority
    tags*: seq[string]

  JobV3* = object             ## `id` is a string now, `name` is called `title`
    id*: string
    title*: string
    numbers*: seq[int]
    priority*: Priority

  Answer* = object
    server*: string           ## who did it
    title*: string
    sum*: int

func upgrade*(old: JobV2): JobV3 =
  ## What a server of version 3 makes of the jobs of older clients.
  JobV3(id: "job-" & $old.id, title: old.name, numbers: old.numbers, priority: old.priority)
