
(* display.ml *)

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
    (int_of_float x)
    (int_of_float y)
    (int_of_float w)
    (int_of_float h)
    Color.black

let draw_obstacle o =
  match Obstacles.kind o with
  | Obstacles.Beam -> (
      match Obstacles.beam_ends o with
      | Some ((x1, y1), (x2, y2)) ->
          draw_line_ex
            (Vector2.create x1 y1)
            (Vector2.create x2 y2)
            Obstacles.beam_thickness
            Color.black
      | None -> ())
  | Obstacles.Missile -> (
      match Obstacles.missile_position o with
      | Some (x, y) ->
          draw_rectangle
            (int_of_float x)
            (int_of_float y)
            (int_of_float Obstacles.missile_width)
            (int_of_float Obstacles.missile_height)
            Color.black
      | None -> ())
  | Obstacles.Missile_warning _ -> (
      match Obstacles.missile_position o with
      | Some (x, y) ->
          draw_rectangle_lines
            (int_of_float x)
            (int_of_float y)
            (int_of_float Obstacles.missile_width)
            (int_of_float Obstacles.missile_height)
            Color.black
      | None -> ())

(* A coin is drawn as an ellipse that narrows and widens to look like it is
   spinning. Each frame of the spin is a separate case, so a sprite can replace
   any one of them later. *)
let draw_coin c =
  let x, y = Coins.position c in
  let cx = int_of_float x and cy = int_of_float y in
  let r = Coins.radius in
  let spin_ellipse width =
    draw_ellipse cx cy (r *. width) r Color.gold;
    draw_ellipse_lines cx cy (r *. width) r Color.orange
  in
  match Coins.frame c with
  | 0 -> spin_ellipse 1.0 (* facing the camera *)
  | 1 -> spin_ellipse 0.6 (* turned partway *)
  | 2 ->
      (* edge-on: a thin bar *)
      draw_rectangle (cx - 2) (cy - int_of_float r) 4
        (2 * int_of_float r) Color.orange
  | _ -> spin_ellipse 0.6 (* turned partway back *)

let draw_letter l =
  let x, y = Hump.position l in
  let half = Hump.size /. 2. in
  let size = int_of_float Hump.size in
  draw_rectangle
    (int_of_float (x -. half)) (int_of_float (y -. half))
    size size Color.purple;
  let text = Hump.to_string (Hump.letter l) in
  let font = 32 in
  let w = measure_text text font in
  draw_text text
    (int_of_float x - (w / 2))
    (int_of_float y - (font / 2))
    font Color.white

let draw_suit p =
  let x, y, w, h = Player.hitbox p in
  (* Three nested outlines make one thick border. *)
  List.iter
    (fun pad ->
      draw_rectangle_lines
        (int_of_float x - pad) (int_of_float y - pad)
        (int_of_float w + (2 * pad)) (int_of_float h + (2 * pad))
        Color.blue)
    [ 3; 4; 5 ]

let draw_hump prog ~suit =
  let font = 32 and step = 36 in
  let left = int_of_float World.screen_width - (4 * step) - 20 in
  List.iteri
    (fun i l ->
      let color = if Hump.has prog l then Color.purple else Color.lightgray in
      draw_text (Hump.to_string l) (left + (i * step)) 20 font color)
    Hump.all_letters;
  if suit then draw_text "SUIT ON" left 58 20 Color.blue

let draw_stats ~distance ~speed ~score =
  draw_text
    (Printf.sprintf "DISTANCE %05.0f" distance)
    20 20 24 Color.black;
  draw_text
    (Printf.sprintf "SPEED %03.0f" speed)
    20 50 24 Color.black;
  draw_text
    (Printf.sprintf "SCORE %d" score)
    20 80 24 Color.black

(* Darken the gameplay screen when the player loses. *)
let draw_game_over_overlay () =
  draw_rectangle
    0 0
    (int_of_float World.screen_width)
    (int_of_float World.screen_height)
    (Color.create 0 0 0 150);

  draw_text "GAME OVER" 350 45 40 Color.red

let draw_leaderboard leaderboard =
  draw_text "PERSONAL LEADERBOARD" 300 115 30 Color.black;

  (match Leaderboard.personal_best leaderboard with
   | Some best ->
       draw_text
         (Printf.sprintf "PERSONAL BEST: %.0f" best)
         300 165 22 Color.black
   | None ->
       draw_text
         "PERSONAL BEST: No runs yet"
         300 165 22 Color.black);

  let scores = Leaderboard.player_scores leaderboard in

  draw_text "RUN HISTORY" 300 220 22 Color.black;

  if scores = [] then
    draw_text "No completed runs yet!" 300 260 20 Color.black
  else
    scores
    |> List.mapi (fun index run -> (index, run))
    |> List.filter (fun (index, _) -> index < 5)
    |> List.iter (fun (index, run) ->
         let y = 260 + (index * 32) in
         draw_text
           (Printf.sprintf
              "%d. Score: %.0f    Date: %s"
              (index + 1)
              run.Leaderboard.score
              run.Leaderboard.date)
           300 y 18 Color.black)

let draw_restart_prompt () =
  draw_text
    "Press R to restart"
    390 570 20 Color.black

let present () =
  end_drawing ()

let close () =
  close_window ()
