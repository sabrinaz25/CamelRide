
(** Coordinates the main Jetpack Joyride game.

    This module manages the overall game state and coordinates
    updates to the player, world, obstacles, and collision modules.
    *)

type t
(** Abstract type representing the complete game state. *)

type status =
  | Running
  | Game_over
(** The current status of the game. *)

(** Creating a game *)

val init : seed:int -> t
(** [init ~seed] creates a new game using the given random seed.
    Initializes the player, world, obstacles, and collision state. *)

(** Reading game state *)

val status : t -> status
(** [status game] returns the current game status. *)

val player : t -> Player.t
(** [player game] returns the current player state. *)

val world : t -> World.t
(** [world game] returns the current world state. *)

val obstacles : t -> Obstacles.t list
(** [obstacles game] returns the currently active obstacles. *)

val coins : t -> Coins.t list
(** [coins game] returns the coins currently on screen. *)

val score : t -> int
(** [score game] returns the score of the current run: the distance traveled
    in pixels, rounded down, plus the number of coins collected. *)

val collision : t -> Collision.t
(** [collision game] returns the current collision state. *)

val letters : t -> Hump.pickup list
(** [letters game] returns the HUMP letters currently on screen. *)

val hump_progress : t -> Hump.progress
(** [hump_progress game] returns which letters have been collected this run.
    A collected letter does not appear again in the same run. *)

val has_suit : t -> bool
(** [has_suit game] is whether Carrie is wearing the HUMP suit. While she is,
    the world moves at three quarters of its speed, and the next obstacle she
    hits breaks the suit instead of ending the run. *)

val invulnerable : t -> bool
(** [invulnerable game] is whether Carrie is in the short grace period after
    her suit breaks, when obstacles cannot hurt her. *)

(** Updating the game *)

val update : thrusting:bool -> dt:float -> t -> t
(** [update game] advances the game by [dt] seconds.

    If the game is running:
    - Updates the world and obtains newly scheduled obstacle spawns.
    - Creates new obstacles using [Obstacles.of_spawn].
    - Updates the player's physics.
    - Updates existing obstacles using [Obstacles.update_all].
    - Moves coins and collects the ones the camel touches, adding one to the
      score for each.
    - Moves HUMP letters and collects the ones the camel touches. Letters
      already collected this run are not spawned again. Completing H, U, M and
      P puts on the suit, which can happen only once per run.
    - Checks for collisions using [Collision.check]. A hit while wearing the
      suit breaks it and starts a grace period instead of ending the run.
    - Updates the game status if the player dies.

    If the game is over, the state remains unchanged.

   *)

(** Restarting the game *)

val restart : seed:int -> t -> t
(** [restart game] starts a new game using the supplied
    random seed, resetting the player, world, obstacles,
    and collision state. *)
