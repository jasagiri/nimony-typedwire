## What the compute example passes around.

type
  Vec* = object
    x*, y*: float32
  Body* = object
    pos*, speed*: Vec
  Scene* = object
    dt*: float32
    bodies*: seq[Body]
  Moved* = object
    by*: string               ## what did the work
    at*: seq[Vec]
