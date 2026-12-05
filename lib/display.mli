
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
(** [draw_coin c] draws [c] on its current spin frame ([Coins.frame]): a gold
    circle with an orange outline, a narrower ellipse, a thin orange bar seen
    edge-on, then the narrower ellipse again. *)

val draw_letter : Hump.pickup -> unit
(** [draw_letter l] draws [l] as a purple square with its letter in white. *)

val draw_suit : Player.t -> unit
(** [draw_suit p] draws a thick blue outline around the camel to show she is
    wearing the HUMP suit. Call after [draw_player]. *)

val draw_hump : Hump.progress -> suit:bool -> unit
(** [draw_hump prog ~suit] draws H U M P in the top-right corner, with the
    collected letters in purple and the rest in light gray, and "SUIT ON" below
    them while [suit] is [true]. *)

val draw_stats : distance:float -> speed:float -> score:int -> unit
(** Draws the current distance, speed, and coin score. *)

val draw_leaderboard : Leaderboard.t -> unit
(** Displays a player's run history, ranked by score, and their personal best. *)

val present : unit -> unit
(** Shows the completed frame. *)

val close : unit -> unit
(** Closes the game window. *)


val draw_game_over_overlay : unit -> unit
val draw_restart_prompt : unit -> unit
