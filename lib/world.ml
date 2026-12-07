type orientation =
  | Vertical
  | Horizontal
  | Diagonal_up
  | Diagonal_down

type letter =
  | H
  | U
  | M
  | P

type spawn =
  | Beam of {
      y : float;
      length : float;
      orientation : orientation;
    }
  | Missile of { y : float }
  | Coin of { y : float }
  | Letter of {
      y : float;
      letter : letter;
    }

(* An obstacle that has been generated but not yet released. [at] is the
   distance at which [spawn] appears at the right edge of the screen. *)
type planned = {
  at : float;
  spawn : spawn;
}

(* AF: [{ distance; speed; generated_until; upcoming; rng; next_letter;
   next_letter_at; letters_placed; letter_rng }] is a run that has scrolled
   [distance] pixels
   at [speed] pixels/s. The level has been generated up to [generated_until],
   and [upcoming] holds what has been generated but is not yet on screen.
   [rng] produces the rest of the level. The HUMP letter the player still
   needs is [next_letter] ([None] once all four are collected); it is placed
   in a chunk of its own each time the level reaches [next_letter_at], again
   and again until it is collected. [letters_placed] letters have been placed
   so far, and [letter_rng] chooses where.

   RI: [distance >= 0.], [base_speed <= speed <= max_speed], [upcoming] is
   sorted by [at], and every [at] in [upcoming] is [> distance]. *)
type t = {
  distance : float;
  speed : float;
  generated_until : float;
  upcoming : planned list;
  rng : Random.State.t;
  next_letter : letter option;
  next_letter_at : float;
  letters_placed : int;
  letter_rng : Random.State.t;
}

let screen_width = 1000.
let screen_height = 640.

(* Tunable constants. Starting guesses; adjust them while playtesting. *)
let base_speed = 240.
let max_speed = 900.
let ramp = 0.01 (* speed gained per pixel traveled *)
let first_spawn = 800.
let lookahead = 2. *. screen_width
let margin = 40. (* keep obstacles off the top and bottom edges *)
let zigzag_after = 1500.
let slant_after = 2000.
let corridor_after = 3000.
let missiles_after = 3000.

(* Missiles keep getting more frequent the farther a run goes, even after the
   speed stops increasing: every [missile_growth] pixels past
   [missiles_after], missile waves get more likely and can hold one more
   missile, up to the caps below. *)
let missile_growth = 30000.
let max_extra_weight = 6.
let max_wave = 6
let coin_radius = 18.
let coin_spacing = 40.
let coin_rush_after = 2000.
let letter_size = 66.
let first_letter = 5000. (* about 20 seconds into a run *)
let letter_clearance = 300. (* empty pixels on each side of a letter *)

(* Time between one letter and the next, in seconds of flight: a random amount
   in [letter_gap_min, letter_gap_max], plus [letter_gap_growth] for every
   letter already placed, so the letters spread out as the run goes on. *)
let letter_gap_min = 22.
let letter_gap_max = 30.
let letter_gap_growth = 5.
let speed_at d = Float.min max_speed (base_speed +. (ramp *. d))

(* [difficulty speed] is 0. at the start of a run and 1. at max speed. *)
let difficulty speed = (speed -. base_speed) /. (max_speed -. base_speed)

(* How far a 45-degree beam of [length] reaches across and down. *)
let diagonal_extent length = length /. Float.sqrt 2.

(* Screen height a beam covers. Its [y] is the top of that space. *)
let beam_height length = function
  | Vertical -> length
  | Horizontal -> 0.
  | Diagonal_up | Diagonal_down -> diagonal_extent length

(* Screen width a beam covers. *)
let beam_width length = function
  | Vertical -> 0.
  | Horizontal -> length
  | Diagonal_up | Diagonal_down -> diagonal_extent length

(* Letters are needed in order H, U, M, P. A missed letter is placed again
   until it is collected, and only then does the next one appear. *)
let following = function
  | H -> Some U
  | U -> Some M
  | M -> Some P
  | P -> None

(* Letters use their own random state, so adding them does not change which
   obstacle patterns a seed produces. *)
let init ~seed =
  {
    distance = 0.;
    speed = base_speed;
    generated_until = first_spawn;
    upcoming = [];
    rng = Random.State.make [| seed |];
    next_letter = Some H;
    next_letter_at = first_letter;
    letters_placed = 0;
    letter_rng = Random.State.make [| seed; 4867 |];
  }

let rand rng lo hi = lo +. Random.State.float rng (hi -. lo)

(* [random_beam rng ~length orientation] is a beam at a random height that fits
   between the top and bottom margins. *)
let random_beam rng ~length orientation =
  let y =
    rand rng margin (screen_height -. margin -. beam_height length orientation)
  in
  Beam { y; length; orientation }

(* Patterns. Each returns [(pieces, length)]: [pieces] are [(offset, spawn)]
   pairs placed relative to the start of the chunk, and [length] is how much
   distance the chunk takes up. [sec s] converts [s] seconds of flight at the
   current speed into pixels, so gaps shrink in reaction time as the run speeds
   up but never become impossible. *)

(* One straight beam at a random height. *)
let single rng ~sec ~d =
  let orientation = if Random.State.bool rng then Vertical else Horizontal in
  let length = rand rng 120. 280. in
  ( [ (0., random_beam rng ~length orientation) ],
    beam_width length orientation
    +. sec (rand rng (1.6 -. (0.7 *. d)) (2.1 -. (0.7 *. d))) )

(* A run of vertical beams, each with its own random length, height, and gap
   before the next, so the player has to weave up and down between them. *)
let zigzag rng ~sec ~d =
  let n = 2 + Random.State.int rng 3 in
  let rec build i at acc =
    if i = n then (List.rev acc, at +. sec 0.8)
    else
      let length = rand rng 180. 320. in
      let beam = random_beam rng ~length Vertical in
      let gap = sec (rand rng (0.9 -. (0.3 *. d)) (1.4 -. (0.3 *. d))) in
      build (i + 1) (at +. gap) ((at, beam) :: acc)
  in
  build 0 0. []

(* Diagonal beams alternating up and down slopes. *)
let slant rng ~sec ~d =
  let n = 2 + Random.State.int rng 2 in
  let length = 260. in
  let spacing = diagonal_extent length +. sec (1.0 -. (0.3 *. d)) in
  let pieces =
    List.init n (fun i ->
        let orientation = if i mod 2 = 0 then Diagonal_up else Diagonal_down in
        (float_of_int i *. spacing, random_beam rng ~length orientation))
  in
  (pieces, (float_of_int n *. spacing) +. sec 0.6)

(* Two horizontal beams forming a channel that narrows with difficulty but stays
   much taller than the camel. *)
let corridor rng ~sec ~d =
  let gap = 220. -. (60. *. d) in
  let center =
    rand rng (margin +. (gap /. 2.)) (screen_height -. margin -. (gap /. 2.))
  in
  let length = sec 1.2 in
  ( [
      (0., Beam { y = center -. (gap /. 2.); length; orientation = Horizontal });
      (0., Beam { y = center +. (gap /. 2.); length; orientation = Horizontal });
    ],
    length +. sec 0.9 )

(* How far past [missiles_after] the run is, in units of [missile_growth] *)
let missile_progress distance =
  Float.max 0. ((distance -. missiles_after) /. missile_growth)

(* Two or more missiles in a row. Early waves have two; the longest possible
   wave grows by one every [missile_growth] pixels, up to [max_wave]. *)
let missile_wave ~distance rng ~sec ~d:_ =
  let longest = min max_wave (2 + int_of_float (missile_progress distance)) in
  let n = 2 + Random.State.int rng (longest - 1) in
  let spacing = sec 0.6 in
  let pieces =
    List.init n (fun i ->
        ( float_of_int i *. spacing,
          Missile { y = rand rng margin (screen_height -. margin) } ))
  in
  (pieces, (float_of_int n *. spacing) +. sec 1.0)

(* A chain of coins: a horizontal line, or a 45-degree line rising or falling
   from left to right. Coins are placed by their centers. *)
let coin_chain rng ~sec ~d:_ =
  let n = 5 + Random.State.int rng 4 in
  let span = float_of_int (n - 1) *. coin_spacing in
  let rise =
    match Random.State.int rng 3 with
    | 0 -> 0.
    | 1 -> -.coin_spacing
    | _ -> coin_spacing
  in
  let height = Float.abs rise *. float_of_int (n - 1) in
  let top =
    rand rng (margin +. coin_radius)
      (screen_height -. margin -. coin_radius -. height)
  in
  let start = if rise < 0. then top +. height else top in
  let pieces =
    List.init n (fun i ->
        let i = float_of_int i in
        (i *. coin_spacing, Coin { y = start +. (i *. rise) }))
  in
  (pieces, span +. sec 0.7)

(* A long obstacle-free stretch filled with one winding chain of coins. The
   chain runs in segments that go flat, up, or down at 45 degrees, turning back
   when it would leave the screen. It starts after a short gap so a missile
   from the previous chunk has time to clear. *)
let coin_rush rng ~sec ~d:_ =
  let lead_in = sec 1.0 in
  let n = int_of_float (sec (rand rng 4. 6.) /. coin_spacing) in
  let lo = margin +. coin_radius in
  let hi = screen_height -. margin -. coin_radius in
  let new_slope () =
    coin_spacing *. float_of_int (Random.State.int rng 3 - 1)
  in
  let rec build i y slope left acc =
    if i = n then List.rev acc
    else
      let slope, left =
        if left = 0 then (new_slope (), 4 + Random.State.int rng 5)
        else (slope, left)
      in
      let slope =
        if y +. slope < lo || y +. slope > hi then -.slope else slope
      in
      let piece = (lead_in +. (float_of_int i *. coin_spacing), Coin { y }) in
      build (i + 1) (y +. slope) slope (left - 1) (piece :: acc)
  in
  let pieces = build 0 (rand rng lo hi) 0. 0 [] in
  (pieces, lead_in +. (float_of_int n *. coin_spacing) +. sec 0.8)

(* An empty stretch so the player can recover. *)
let breather _ ~sec ~d:_ = ([], sec 0.8)

(* An empty stretch with one HUMP letter in the middle, so it can always be
   reached without flying into an obstacle. The space on each side is at least
   [letter_clearance] pixels, even early in a run when the world is slow. *)
let letter_chunk rng ~sec letter =
  let lead_in = Float.max letter_clearance (sec 0.7) in
  let lead_out = Float.max letter_clearance (sec 0.9) in
  let half = letter_size /. 2. in
  let y = rand rng (margin +. half) (screen_height -. margin -. half) in
  ([ (lead_in, Letter { y; letter }) ], lead_in +. lead_out)

(* [pick_pattern rng ~distance ~speed] picks a pattern with weights that shift
   toward harder ones as the run goes on, and generates it. [distance] decides
   which patterns are unlocked yet. *)
let pick_pattern rng ~distance ~speed =
  let d = difficulty speed in
  let sec s = s *. speed in
  let unlocked after w = if distance > after then w else 0. in
  let options =
    [
      (4. -. (2. *. d), single);
      (1., breather);
      (3.5, coin_chain);
      (unlocked coin_rush_after 0.6, coin_rush);
      (unlocked zigzag_after (1. +. (2. *. d)), zigzag);
      (unlocked slant_after (1. +. (1.5 *. d)), slant);
      (unlocked corridor_after (0.5 +. (2. *. d)), corridor);
      ( unlocked missiles_after
          (1. +. (2. *. d)
          +. Float.min max_extra_weight (missile_progress distance)),
        missile_wave ~distance );
    ]
  in
  let total = List.fold_left (fun acc (w, _) -> acc +. w) 0. options in
  let rec choose roll = function
    | [] -> single
    | [ (_, p) ] -> p
    | (w, p) :: others -> if roll < w then p else choose (roll -. w) others
  in
  let pattern = choose (Random.State.float rng total) options in
  pattern rng ~sec ~d

(* [fill w] generates chunks until the level reaches [lookahead] pixels past the
   player. *)
let rec fill w =
  if w.generated_until >= w.distance +. lookahead then w
  else
    let (pieces, length), w =
      match w.next_letter with
      | Some letter when w.generated_until >= w.next_letter_at ->
        let chunk =
          letter_chunk w.letter_rng ~sec:(fun s -> s *. w.speed) letter
        in
        let seconds =
          rand w.letter_rng letter_gap_min letter_gap_max
          +. (letter_gap_growth *. float_of_int w.letters_placed)
        in
        let gap = seconds *. w.speed in
        ( chunk,
          {
            w with
            letters_placed = w.letters_placed + 1;
            next_letter_at = w.generated_until +. snd chunk +. gap;
          } )
      | _ -> (pick_pattern w.rng ~distance:w.generated_until ~speed:w.speed, w)
    in
    let planned =
      pieces
      |> List.map (fun (dx, spawn) -> { at = w.generated_until +. dx; spawn })
      |> List.sort (fun a b -> Float.compare a.at b.at)
    in
    fill
      {
        w with
        upcoming = w.upcoming @ planned;
        generated_until = w.generated_until +. length;
      }

let advance w ~dt =
  let distance = w.distance +. (w.speed *. dt) in
  let w =
    fill
      {
        w with
        distance;
        speed = speed_at distance;
        rng = Random.State.copy w.rng;
        letter_rng = Random.State.copy w.letter_rng;
      }
  in
  let ready, later = List.partition (fun p -> p.at <= distance) w.upcoming in
  ({ w with upcoming = later }, List.map (fun p -> p.spawn) ready)

let letter_collected w l =
  if w.next_letter = Some l then { w with next_letter = following l } else w

let speed w = w.speed
let distance w = w.distance
let background_offset w = Float.rem (w.distance *. 0.5) screen_width
