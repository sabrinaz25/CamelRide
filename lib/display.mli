
(** Drawing the game on screen with the OCaml [Raylib] library.

    Sprites are loaded from the [assets] folder the first time they are drawn,
    so the game must be started from the project root. Each frame,
    the game loop calls [clear], the draw functions for whatever is on screen,
    then [present] to show the finished frame. *)

val init : unit -> unit
(** Opens the game window and sets the title. *)

val clear : unit -> unit
(** Fills the whole window with white. *)

val draw_background : offset:float -> unit
(** [draw_background ~offset] draws the lab hallway scrolled left by [offset]
    pixels. Call right after [clear]. *)

val draw_player : Player.t -> unit
(** Draws the camel on her jet board at her hitbox. *)

val draw_obstacle : Obstacles.t -> unit
(** Draws beams, missiles, and missile warnings. *)

val draw_coin : Coins.t -> unit
(** [draw_coin c] draws [c] on its current spin frame ([Coins.frame]). *)

val draw_letter : Hump.pickup -> unit
(** [draw_letter l] draws [l] as a blue puzzle piece. *)

val draw_suit : Player.t -> unit
(** [draw_suit p] draws the camel in the silver HUMP suit. Call after
    [draw_player]. *)

val suit_break_time : float
(** How long, in seconds, the suit takes to break apart. *)

val draw_suit_break : Player.t -> since:float -> unit
(** [draw_suit_break p ~since] draws the suit breaking off the camel, [since]
    seconds after it broke. Use it in place of [draw_player] for
    [suit_break_time] seconds. *)

val crash_time : float
(** How long, in seconds, the crash animation lasts. *)

val draw_crash : Player.t -> since:float -> unit
(** [draw_crash p ~since] draws the crash [since] seconds after it happened: a
    flash, an explosion, and the camel dropping to the floor. Use it in place of
    [draw_player] once the game is over. *)

val draw_hump : Hump.progress -> suit:bool -> unit
(** [draw_hump prog ~suit] draws H U M P in the top-right corner, with the
    collected letters in blue and the rest in gray, and "SUIT ON" below
    them while [suit] is [true]. *)

val draw_stats : distance:float -> score:int -> unit
(** Draws the current distance and coin score. *)

val draw_leaderboard : Leaderboard.t -> unit
(** Displays the top 5 runs, ranked by score, with their dates. *)

val present : unit -> unit
(** Shows the completed frame. *)

val close : unit -> unit
(** Closes the game window. *)


val draw_game_over_overlay : distance:float -> coins:int -> unit
(** Darkens the screen and shows the distance flown and the coins collected. *)

val draw_restart_prompt : unit -> unit

val draw_start_screen : unit -> unit
(** Darkens the screen and shows the title and "PRESS S TO START". *)
