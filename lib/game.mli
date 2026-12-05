
type t

type status =
  | Running
  | Game_over

val init : seed:int -> t

val status : t -> status

val player : t -> Player.t

val world : t -> World.t

val obstacles : t -> Obstacles.t list

val coins : t -> Coins.t list

val collision : t -> Collision.t

val score : t -> int

val update : thrusting:bool -> dt:float -> t -> t

val restart : seed:int -> t -> t
