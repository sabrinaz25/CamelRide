(** The HUMP mission. The letters H, U, M and P scroll across the screen with
    the world, and [World] decides when they appear: one at a time, in order,
    each repeating until it is collected. Collecting all four earns Carrie a powered-up suit; [Game] decides what the suit
    does. *)

type pickup
(** Abstract type of a letter on screen *)

val size : float
(** The width and height of a letter pickup, in pixels *)

val of_spawn : World.spawn -> pickup option
(** [of_spawn s] creates the letter described by [s] just off the right edge of
    the screen, or returns [None] if [s] is not a letter. *)

val update : pickup -> speed:float -> dt:float -> pickup
(** [update l ~speed ~dt] moves [l] left with the world scrolling at [speed]
    for [dt] seconds. *)

val update_all : pickup list -> speed:float -> dt:float -> pickup list
(** [update_all ls ~speed ~dt] updates every letter in [ls] and removes the
    ones that have left the screen. *)

val position : pickup -> float * float
(** [position l] returns the center of [l]. *)

val letter : pickup -> World.letter
(** [letter l] returns which letter [l] is. *)

val collect : player:Player.t -> pickup list -> pickup list * World.letter list
(** [collect ~player ls] removes every letter that touches the camel's hitbox.
    Returns the letters left on screen and the letters collected. *)

val to_string : World.letter -> string
(** [to_string l] is ["H"], ["U"], ["M"] or ["P"]. *)

val all_letters : World.letter list
(** [all_letters] is [[H; U; M; P]], in the order they spell HUMP. *)

type progress
(** Which letters have been collected toward the next suit *)

val no_letters : progress
(** [no_letters] is the progress at the start of a run: nothing collected. *)

val add : progress -> World.letter list -> progress
(** [add p ls] is [p] with every letter in [ls] marked as collected. Collecting
    a letter twice has no extra effect. *)

val has : progress -> World.letter -> bool
(** [has p l] is whether [l] has been collected in [p]. *)

val complete : progress -> bool
(** [complete p] is whether all four letters have been collected. *)
