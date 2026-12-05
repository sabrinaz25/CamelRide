(* display.ml is explained by everything in display.mli, this is the code execution*)

open Raylib

let init () =
  init_window
    (int_of_float World.screen_width)
    (int_of_float World.screen_height)
    "CamelRide";
  set_target_fps 60

let clear () =
  begin_drawing ();
  clear_background Color.white

let draw_player p =
  let x, y, w, h = Player.hitbox p in
  draw_rectangle
    (int_of_float x) (int_of_float y)
    (int_of_float w) (int_of_float h)
    Color.black

let draw_obstacle o =
  match Obstacles.kind o with
  | Obstacles.Beam -> (
      (* One thick black line between the beam's two ends. *)
      match Obstacles.beam_ends o with
      | Some ((x1, y1), (x2, y2)) ->
          draw_line_ex
            (Vector2.create x1 y1)
            (Vector2.create x2 y2)
            Obstacles.beam_thickness Color.black
      | None -> ())
  | Obstacles.Missile -> (
      (* Fired missile: solid black rectangle. *)
      match Obstacles.missile_position o with
      | Some (x, y) ->
          draw_rectangle
            (int_of_float x) (int_of_float y)
            (int_of_float Obstacles.missile_width)
            (int_of_float Obstacles.missile_height)
            Color.black
      | None -> ())
  | Obstacles.Missile_warning _ -> (
      (* Warning: black outline only, so it looks harmless. *)
      match Obstacles.missile_position o with
      | Some (x, y) ->
          draw_rectangle_lines
            (int_of_float x) (int_of_float y)
            (int_of_float Obstacles.missile_width)
            (int_of_float Obstacles.missile_height)
            Color.black
      | None -> ())

let draw_coin c =
  let x, y = Coins.position c in
  let center = Vector2.create x y in
  draw_circle_v center Coins.radius Color.gold;
  draw_circle_lines (int_of_float x) (int_of_float y) Coins.radius Color.orange

let draw_stats ~distance ~speed ~score =
  draw_text (Printf.sprintf "DISTANCE %05.0f" distance) 20 20 24 Color.black;
  draw_text (Printf.sprintf "SPEED %03.0f" speed) 20 50 24 Color.black;
  draw_text (Printf.sprintf "SCORE %d" score) 20 80 24 Color.black

let present () = end_drawing ()

let draw_leaderboard ~player_name leaderboard =
  draw_text "PERSONAL LEADERBOARD" 300 80 30 Color.black;

  draw_text
    (Printf.sprintf "PLAYER: %s" player_name)
    300 130 22 Color.black;

  (match Leaderboard.personal_best leaderboard player_name with
   | Some best ->
       draw_text
         (Printf.sprintf "PERSONAL BEST: %.0f" best)
         300 170 22 Color.black
   | None ->
       draw_text "PERSONAL BEST: No runs yet"
         300 170 22 Color.black);

  let scores = Leaderboard.player_scores leaderboard player_name in

  draw_text "RUN HISTORY" 300 230 22 Color.black;

  if scores = [] then
    draw_text "No completed runs yet!" 300 275 20 Color.black
  else
    scores
    |> List.mapi (fun index run -> (index, run))
    |> List.filter (fun (index, _) -> index < 8)
    |> List.iter (fun (index, run) ->
           let y = 275 + (index * 35) in
           draw_text
             (Printf.sprintf
                "%d. Score: %.0f    Date: %s"
                (index + 1)
                run.Leaderboard.score
                run.Leaderboard.date)
             300 y 18 Color.black)
let close () = close_window ()
