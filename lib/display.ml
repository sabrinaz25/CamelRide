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
  draw_text (Printf.sprintf "DISTANCE %05.0f" distance) 20 20 24 Color.black;
  draw_text (Printf.sprintf "SPEED %03.0f" speed) 20 50 24 Color.black;
  draw_text (Printf.sprintf "SCORE %d" score) 20 80 24 Color.black

let present () = end_drawing ()
let close () = close_window ()
