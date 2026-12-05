
(* display.ml *)

open Raylib

(* Sprites from the assets folder, loaded the first time they are used. *)
let textures : (string, Texture.t) Hashtbl.t = Hashtbl.create 64

let texture name =
  match Hashtbl.find_opt textures name with
  | Some t -> t
  | None ->
      let t = load_texture ("assets/" ^ name ^ ".png") in
      Hashtbl.replace textures name t;
      t

let draw_sprite name x y =
  draw_texture (texture name) (int_of_float x) (int_of_float y) Color.white

(* Every animation runs at 12 frames a second. [frame ~count] is the current
   frame of an animation with [count] images, from 1. *)
let frame ~count = (int_of_float (get_time () *. 12.) mod count) + 1

(* [draw_on_line name x cy] draws [name] with its left edge at [x], centered
   up and down on the line [cy]. *)
let draw_on_line name x cy =
  draw_sprite name x (cy -. (float_of_int (Texture.height (texture name)) /. 2.))

(* The same, with the image's right edge at [x]. *)
let draw_on_line_right name x cy =
  draw_on_line name (x -. float_of_int (Texture.width (texture name))) cy

let init () =
  init_window
    (int_of_float World.screen_width)
    (int_of_float World.screen_height)
    "CamelRide";
  set_target_fps 60

let clear () =
  begin_drawing ();
  clear_background Color.white

(* The hallway image repeats every screen width. *)
let draw_background ~offset =
  draw_sprite "background_lab/background" (-.offset) 0.;
  draw_sprite "background_lab/background" (World.screen_width -. offset) 0.

(* The camel sprites line up with her hitbox. Her jets fire while she is off
   the floor. *)
let draw_camel folder p =
  let x, y, _, _ = Player.hitbox p in
  let name =
    if Player.on_floor p then "camel_idle"
    else Printf.sprintf "camel_fly_%d" (frame ~count:3)
  in
  draw_sprite (folder ^ "/" ^ name) x y

let draw_player p = draw_camel "camel_gun" p

let draw_obstacle o =
  match Obstacles.kind o with
  | Obstacles.Beam -> (
      match Obstacles.beam_ends o with
      | Some ((x1, y1), (x2, y2)) ->
          (* The 48 px beam tile repeated from end to end, turned to the beam's
             angle, with a 72 px node centered on each end. *)
          let k = frame ~count:2 in
          let tile = texture (Printf.sprintf "lasers_zapper/beam_tile_h_%d" k) in
          let len = Float.hypot (x2 -. x1) (y2 -. y1) in
          let angle = Float.atan2 (y2 -. y1) (x2 -. x1) *. 180. /. Float.pi in
          let rec draw_tiles start =
            if start < len then begin
              let l = Float.min 48. (len -. start) in
              let t = (start +. (l /. 2.)) /. len in
              draw_texture_pro tile
                (Rectangle.create 0. 0. l 48.)
                (Rectangle.create
                   (x1 +. ((x2 -. x1) *. t))
                   (y1 +. ((y2 -. y1) *. t))
                   l 48.)
                (Vector2.create (l /. 2.) 24.)
                angle Color.white;
              draw_tiles (start +. 48.)
            end
          in
          draw_tiles 0.;
          let node = Printf.sprintf "lasers_zapper/node_%d" k in
          draw_sprite node (x1 -. 36.) (y1 -. 36.);
          draw_sprite node (x2 -. 36.) (y2 -. 36.)
      | None -> ())
  | Obstacles.Missile -> (
      match Obstacles.missile_position o with
      | Some (x, y) ->
          (* smoke puffs trail behind the flame *)
          let cy = y +. (Obstacles.missile_height /. 2.) in
          let tail = x +. Obstacles.missile_width in
          draw_on_line "missiles_color/smoke_small" tail cy;
          draw_on_line "missiles_color/smoke_small" (tail +. 24.) cy;
          draw_sprite
            (Printf.sprintf "missiles_color/missile_%d" (frame ~count:2))
            x y
      | None -> ())
  | Obstacles.Missile_warning { time_left } -> (
      (* A blinking "!" first, then the spiky badge right before the missile
         fires, at the right end of the missile's box. *)
      match Obstacles.missile_position o with
      | Some (x, y) ->
          let right = x +. Obstacles.missile_width in
          let cy = y +. (Obstacles.missile_height /. 2.) in
          (* on for 2 frames, off for 2 *)
          if time_left > Obstacles.warning_time /. 2. then begin
            if frame ~count:4 <= 2 then
              draw_on_line_right "missiles_color/warning_far" right cy
          end
          else draw_on_line_right "missiles_color/warning_close" right cy
      | None -> ())

(* A coin spins through four sprites, one per spin frame. *)
let draw_coin c =
  let x, y = Coins.position c in
  let r = Coins.radius in
  draw_sprite
    (Printf.sprintf "coins_gold/coin_%d" (Coins.frame c + 1))
    (x -. r) (y -. r)

(* The puzzle piece's body is centered 30 px from the left and 42 px from the
   top of its sprite. *)
let draw_letter l =
  let x, y = Hump.position l in
  draw_sprite
    ("letters_hump/letter_" ^ Hump.to_string (Hump.letter l))
    (x -. 30.) (y -. 42.)

(* The silver suit sprites cover the plain camel. *)
let draw_suit p = draw_camel "camel_suit" p

(* The HUMP pieces snap together every 33 px, blue once collected. *)
let draw_hump prog ~suit =
  let step = 33 in
  let left = int_of_float World.screen_width - (4 * step) - 34 in
  List.iteri
    (fun i l ->
      let state = if Hump.has prog l then "on" else "off" in
      draw_sprite
        (Printf.sprintf "letters_hump/hud_%s_%s" (Hump.to_string l) state)
        (float_of_int (left + (i * step))) 10.)
    Hump.all_letters;
  if suit then draw_text "SUIT ON" left 66 20 Color.blue

let draw_stats ~distance ~score =
  draw_text
    (Printf.sprintf "DISTANCE %05.0f" distance)
    20 20 24 Color.white;
  draw_text
    (Printf.sprintf "SCORE %d" score)
    20 50 24 Color.white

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
  Hashtbl.iter (fun _ t -> unload_texture t) textures;
  close_window ()
