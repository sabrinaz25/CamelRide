
(** Drawing the game on screen with the OCaml [Raylib] library.

    This first version is intentionally plain with a white background, solid black
    shapes, and black text while the rest of the game is being built. Each frame,
    the game loop calls [clear], the draw functions for whatever is on screen,
    then [present] to show the finished frame. *)

val init : unit -> unit
(** Opens the game window and sets the title. *)

val clear : unit -> unit
(** Fills the whole window with white. *)

val draw_player : Player.t -> unit
(** Draws the camel using its hitbox. *)

val draw_obstacle : Obstacles.t -> unit
(** Draws beams, missiles, and missile warnings. *)

val draw_coin : Coins.t -> unit
(** Draws a coin as a yellow circle with an orange outline. *)

val draw_stats : distance:float -> speed:float -> score:int -> unit
(** Draws the current distance, speed, and coin score. *)

val draw_leaderboard :
  player_name:string -> Leaderboard.t -> unit
(** Displays a player's run history, ranked by score, and their personal best. *)

val present : unit -> unit
(** Shows the completed frame. *)

val close : unit -> unit
(** Closes the game window. *)


val draw_game_over_overlay : unit -> unit
val draw_restart_prompt : unit -> unit
