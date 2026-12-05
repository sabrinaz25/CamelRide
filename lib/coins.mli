(** Coins that scroll across the screen with the world. [World] decides when
    they appear. Flying through one collects it and adds to the score. *)

type t
(** Abstract type of a coin *)

val radius : float
(** The radius of a coin, in pixels *)

val of_spawn : World.spawn -> t option
(** [of_spawn s] creates the coin described by [s] just off the right edge of
    the screen, or returns [None] if [s] is not a coin. *)

val update : t -> speed:float -> dt:float -> t
(** [update c ~speed ~dt] moves [c] left with the world scrolling at [speed]
    for [dt] seconds. *)

val update_all : t list -> speed:float -> dt:float -> t list
(** [update_all cs ~speed ~dt] updates every coin in [cs] and removes the ones
    that have left the screen. *)

val is_offscreen : t -> bool
(** [is_offscreen c] returns whether [c] has fully left the left edge of the
    screen. *)

val position : t -> float * float
(** [position c] returns the center of [c]. *)

val collect : player:Player.t -> t list -> t list * int
(** [collect ~player cs] removes every coin that touches the camel's hitbox.
    Returns the coins left and how many were collected. *)
