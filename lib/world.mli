(** The direction a beam points. [Diagonal_up] rises from left to right, and
    [Diagonal_down] falls from left to right. *)
type orientation =
  | Vertical
  | Horizontal
  | Diagonal_up
  | Diagonal_down

(** The four letters of the HUMP mission, collected in the order H, U, M, P. *)
type letter =
  | H
  | U
  | M
  | P

(** Something new to create at the right edge of the screen: a beam or missile
    for [Obstacles], a coin for [Coins], or a HUMP letter for [Hump]. *)
type spawn =
  | Beam of {
      y : float;  (** highest point of the beam *)
      length : float;  (** length along the beam, including diagonals *)
      orientation : orientation;
    }
  | Missile of { y : float  (** height the warning first appears at *) }
  | Coin of { y : float  (** height of the coin's center *) }
  | Letter of {
      y : float;  (** height of the letter's center *)
      letter : letter;
    }

type t
(** Abstract type of world *)

val screen_width : float
(** The width of the screen *)

val screen_height : float
(** The height of the screen *)

val coin_radius : float
(** The radius of a coin, in pixels *)

val letter_size : float
(** The width and height of a HUMP letter pickup, in pixels *)

val init : seed:int -> t
(** [init ~seed] initializes the world with a given random seed. The same seed
    will produce the same world state. *)

val advance : t -> dt:float -> t * spawn list
(** [advance world ~dt] advances the world state by [dt] seconds, ramping up the
    speed and scheduling new obstacles. Returns obstacles that should appear in
    next frame. *)

val letter_collected : t -> letter -> t
(** [letter_collected world l] records that the player collected [l]. If [l]
    is the letter [world] is waiting for, later letter spawns move on to the
    next letter in HUMP (or stop after P); until then, the same letter keeps
    being spawned. Any other letter has no effect. *)

val speed : t -> float
(** [speed world] returns the current speed of the world. *)

val distance : t -> float
(** [distance world] returns the total distance traveled in the world. *)

val background_offset : t -> float
(** [background_offset world] returns the current offset of the background,
    which ranges [0, [screen_width]]. Used for parallax scrolling. *)
