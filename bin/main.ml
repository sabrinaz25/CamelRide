
open Raylib
open Camelride

let leaderboard_file = "leaderboard.csv"

let current_date () =
  let tm = Unix.localtime (Unix.time ()) in
  Printf.sprintf "%04d-%02d-%02d"
    (tm.tm_year + 1900)
    (tm.tm_mon + 1)
    tm.tm_mday

let main () =
  Random.self_init ();

  Display.init ();

  let game = ref (Game.init ~seed:(Random.bits ())) in
  let leaderboard = ref (Leaderboard.load leaderboard_file) in
  let run_recorded = ref false in
  (* The game waits on the start screen until S is pressed. *)
  let started = ref false in
  (* When the suit broke and when the camel crashed, for their animations. *)
  let suit_broke_at = ref neg_infinity in
  let crashed_at = ref 0. in

  while not (window_should_close () || is_key_pressed Key.Q) do
    let dt = Float.min 0.05 (get_frame_time ()) in

    (* Update the game while it is running. *)
    (match Game.status !game with
     | Game.Running when not !started ->
         if is_key_pressed Key.S then started := true

     | Game.Running ->
         let previous_game = !game in

         game :=
           Game.update
             ~thrusting:(is_key_down Key.Space)
             ~dt
             !game;

         if Game.has_suit previous_game && not (Game.has_suit !game) then
           suit_broke_at := get_time ();

         (* Save the score once when the player loses. *)
         if
           Game.status previous_game = Game.Running
           && Game.status !game = Game.Game_over
           && not !run_recorded
         then (
           let final_score =
             float_of_int (Game.score !game)
           in

           leaderboard :=
             Leaderboard.add_run !leaderboard
               ~score:final_score
               ~date:(current_date ());

           Leaderboard.save leaderboard_file !leaderboard;

           crashed_at := get_time ();
           run_recorded := true
         )

     | Game.Game_over ->
         (* Restart the game when R is pressed. *)
         if is_key_pressed Key.R then (
           game := Game.restart ~seed:(Random.bits ()) !game;
           run_recorded := false
         ));

    (* Draw the current frame. *)
    Display.clear ();
    Display.draw_background
      ~offset:(World.background_offset (Game.world !game));

    List.iter Display.draw_obstacle (Game.obstacles !game);
    List.iter Display.draw_coin (Game.coins !game);
    List.iter Display.draw_letter (Game.letters !game);

    (* Draw the player, blinking during the grace period after the HUMP suit
       breaks, with a blue outline while she wears the suit. *)
    let blink_off =
      Game.invulnerable !game && int_of_float (get_time () *. 10.) mod 2 = 0
    in
    let since_suit_broke = get_time () -. !suit_broke_at in
    if Game.status !game = Game.Game_over then
      Display.draw_crash (Game.player !game) ~since:(get_time () -. !crashed_at)
    else if since_suit_broke < Display.suit_break_time then
      Display.draw_suit_break (Game.player !game) ~since:since_suit_broke
    else begin
      if not blink_off then Display.draw_player (Game.player !game);
      if Game.has_suit !game then Display.draw_suit (Game.player !game)
    end;

    let current_world = Game.world !game in

    Display.draw_stats
      ~distance:(World.distance current_world)
      ~score:(Game.score !game);

    (* Draw the HUMP mission progress in the top-right corner. *)
    Display.draw_hump (Game.hump_progress !game) ~suit:(Game.has_suit !game);

    (* Show the leaderboard and restart prompt after game over. *)
    (match Game.status !game with
     | Game.Running -> ()
     | Game.Game_over when get_time () -. !crashed_at < Display.crash_time -> ()
     | Game.Game_over ->
         (* The score is the distance plus one point per coin. *)
         let distance = World.distance current_world in
         Display.draw_game_over_overlay ~distance
           ~coins:(Game.score !game - int_of_float distance);
         Display.draw_leaderboard !leaderboard;
         Display.draw_restart_prompt ());

    if not !started then Display.draw_start_screen ();

    Display.present ()
  done;

  Display.close ()

let () =
  main ()
