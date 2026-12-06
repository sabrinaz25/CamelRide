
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
let fps = 12.
let frame ~count = (int_of_float (get_time () *. fps) mod count) + 1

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
    if Player.velocity p<0. then 
      Printf.sprintf "camel_fly_%d" (frame ~count:3)
    else 
      "camel_idle"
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

(* The crash animations count in the same frames as the others, [since]
   seconds after they started. Each of their images shows for [crash_step]
   frames. *)
let crash_step = 2
let frames_since since = since *. fps

(* Image [k] of a crash animation with [count] images, from 1. *)
let crash_image ~count since =
  min count (1 + (int_of_float (frames_since since) / crash_step))

(* [draw_centered_on name (x, y, w, h)] draws [name] centered on that box. *)
let draw_centered_on name (x, y, w, h) =
  let t = texture name in
  draw_sprite name
    (x +. ((w -. float_of_int (Texture.width t)) /. 2.))
    (y +. ((h -. float_of_int (Texture.height t)) /. 2.))

(* The suit breaks apart in two images, centered on the camel. *)
let suit_break_time = float_of_int (2 * crash_step) /. fps

let draw_suit_break p ~since =
  draw_centered_on
    (Printf.sprintf "crash/camel_suit_break_%d" (crash_image ~count:2 since))
    (Player.hitbox p)

(* A one-frame white flash, then the camel falls onto her back over
   [fall_frames] frames while a three-image explosion plays on her. The end
   screen comes up after a second. *)
let fall_frames = 6.
let crash_time = 1.0

let draw_crash p ~since =
  let x, y, _, h = Player.hitbox p in
  let n = frames_since since in
  if n < 1. then draw_sprite "crash/camel_hit_flash" x y
  else begin
    let floor_y = World.screen_height -. Player.height -. h in
    let fall = Float.min 1. ((n -. 1.) /. fall_frames) in
    draw_sprite "crash/camel_dead" x (y +. ((floor_y -. y) *. fall))
  end;
  if n < float_of_int (3 * crash_step) then
    draw_centered_on
      (Printf.sprintf "crash/explosion_%d" (crash_image ~count:3 since))
      (Player.hitbox p)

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

(* The end screen is a column of pieces stacked from the top, [gap] px apart.
   The column is as wide as the row images and centered on screen. Text is
   [text_size] px tall and sits [pad] px in from a panel's edges. *)
let gap = 10
let pad = 24
let text_size = 30
let dim = Color.create 14 16 30 205
let gray_text = Color.create 176 186 212 255
let gold_text = Color.create 255 214 36 255

let width name = Texture.width (texture name)
let height name = Texture.height (texture name)
let column_x () = (int_of_float World.screen_width - width "end_screen/row") / 2

(* The top of each piece, from the top of the screen down. *)
let you_flew_y = 2 * gap
let distance_y = you_flew_y + text_size + gap
let collected_y = distance_y + (2 * text_size) + gap
let coins_y = collected_y + text_size + gap
let header_y () = coins_y + height "end_screen/panel_coins" + gap
let row_y index = header_y () + ((index + 1) * (height "end_screen/row" + gap))

(* [text_top name y] is where text goes to sit in the middle of image [name]
   drawn at [y]. *)
let text_top name y = y + ((height name - text_size) / 2)

let draw_centered text y size color =
  let w = measure_text text size in
  draw_text text ((int_of_float World.screen_width - w) / 2) y size color

(* Darken the gameplay screen when the player loses and show how far she flew
   and how many coins she collected. *)
let draw_game_over_overlay ~distance ~coins =
  draw_rectangle
    0 0
    (int_of_float World.screen_width)
    (int_of_float World.screen_height)
    dim;

  draw_centered "YOU FLEW" you_flew_y text_size Color.white;
  draw_centered (Printf.sprintf "%.0fM" distance) distance_y (2 * text_size)
    gold_text;
  draw_centered "AND COLLECTED" collected_y text_size Color.white;

  (* the coins panel: label on the left, count and coin icon on the right *)
  let panel = "end_screen/panel_coins" and icon = "end_screen/coin_icon" in
  let x = column_x () and y = text_top panel coins_y in
  draw_sprite panel (float_of_int x) (float_of_int coins_y);
  draw_text "COINS :" (x + pad) y text_size gray_text;
  let icon_x = x + width panel - pad - width icon in
  draw_sprite icon (float_of_int icon_x)
    (float_of_int (coins_y + ((height panel - height icon) / 2)));
  let n = string_of_int coins in
  draw_text n (icon_x - pad - measure_text n text_size) y text_size gold_text

(* One leaderboard row: rank and score on the left, date on the right. *)
let draw_row_text ~y ~color rank score date =
  let x = column_x () and y = text_top "end_screen/row" y in
  draw_text rank (x + pad) y text_size color;
  draw_text score (x + (4 * pad)) y text_size color;
  draw_text date
    (x + width "end_screen/row" - pad - measure_text date text_size)
    y text_size gray_text

(* The top 5 runs below the coins panel. *)
let draw_leaderboard leaderboard =
  let x = float_of_int (column_x ()) in
  draw_sprite "end_screen/row_header" x (float_of_int (header_y ()));
  draw_row_text ~y:(header_y ()) ~color:gray_text "#" "SCORE" "DATE";

  Leaderboard.player_scores leaderboard
  |> List.mapi (fun index run -> (index, run))
  |> List.filter (fun (index, _) -> index < 5)
  |> List.iter (fun (index, run) ->
       let y = row_y index in
       draw_sprite "end_screen/row" x (float_of_int y);
       draw_row_text ~y ~color:Color.white
         (string_of_int (index + 1))
         (Printf.sprintf "%.0f" run.Leaderboard.score)
         run.Leaderboard.date)

(* Below the fifth row. *)
let draw_restart_prompt () =
  draw_centered "PRESS R TO RESTART" (row_y 5) text_size gray_text

(* The title in gold, three times the text size, with the start prompt below
   it. Both sit around the middle of the darkened screen. *)
let draw_start_screen () =
  let w = int_of_float World.screen_width
  and h = int_of_float World.screen_height in
  draw_rectangle 0 0 w h dim;
  draw_centered "CAMELRIDE" ((h / 2) - (3 * text_size)) (3 * text_size) gold_text;
  draw_centered "HOLD SPACE BAR TO FLY UP" ((h / 2) + (2 * gap)) text_size gray_text;
  draw_centered "PRESS S TO START" ((7 * h/12) + (2 * gap)) text_size gray_text

let present () =
  end_drawing ()

let close () =
  Hashtbl.iter (fun _ t -> unload_texture t) textures;
  close_window ()
