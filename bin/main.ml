
open Raylib
open Camelride

let player_name = "Player"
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

  while not (window_should_close () || is_key_pressed Key.Q) do
    let dt = Float.min 0.05 (get_frame_time ()) in

    (* Update the game while it is running. *)
    (match Game.status !game with
     | Game.Running ->
         let previous_game = !game in

         game :=
           Game.update
             ~thrusting:(is_key_down Key.Space)
             ~dt
             !game;

         (* Record the run only once, when the game ends. *)
         if
           Game.status previous_game = Game.Running
           && Game.status !game = Game.Game_over
           && not !run_recorded
         then (
           let final_score = float_of_int (Game.score !game) in

           leaderboard :=
             Leaderboard.add_run !leaderboard
               ~player_name
               ~score:final_score
               ~date:(current_date ());

           Leaderboard.save leaderboard_file !leaderboard;
           run_recorded := true
         )

     | Game.Game_over ->
         if is_key_pressed Key.R then (
           game := Game.init ~seed:(Random.bits ());
           run_recorded := false
         ));

    (* Draw the current frame. *)
    Display.clear ();

    List.iter Display.draw_obstacle (Game.obstacles !game);
    List.iter Display.draw_coin (Game.coins !game);
    Display.draw_player (Game.player !game);

    let current_world = Game.world !game in
    let distance = World.distance current_world in
    let speed = World.speed current_world in

    Display.draw_stats
      ~distance
      ~speed
      ~score:(Game.score !game);

    (* Display the leaderboard after the run ends. *)
    (match Game.status !game with
     | Game.Running -> ()
     | Game.Game_over ->
         draw_text "GAME OVER" 350 120 35 Color.red;
         draw_text "Press R to restart" 350 170 20 Color.black;

         Display.draw_leaderboard
           ~player_name
           !leaderboard);

    Display.present ()
  done;

  Display.close ()

let () = main ()
