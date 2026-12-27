@tool
class_name PinPose
extends Resource
## Where the foe ends up on the floor in the cyborg's Reactor Bomb. Edit cyborg_pin.tres next to cyborg.gd in the inspector and
## save it: the game reads it again each time the move starts. Only looks, nothing about who is hit.

## Metres to his side; below 0 is his left, where the head is. Grows with the height of the foe.
@export_range(-0.8, -0.2, 0.01, "suffix:m") var side := -0.5
## Metres in front of him.
@export_range(0.2, 0.8, 0.01, "suffix:m") var ahead := 0.46
## Metres from the floor to the middle of their body.
@export_range(0.0, 0.5, 0.01, "suffix:m") var up := 0.17
## 90 lies straight across in front of him.
@export_range(60.0, 120.0, 0.5, "suffix:°") var turn := 90.0
## Raises the shoulders (below 0) or the legs (above 0).
@export_range(-15.0, 15.0, 0.5, "suffix:°") var lean := 0.0
