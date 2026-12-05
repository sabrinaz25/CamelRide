(* AF: [{ x; y; letter }] is the letter [letter] drawn as a square centered at
   [(x, y)].
   RI: none. *)
type pickup = {
  x : float;
  y : float;
  letter : World.letter;
}

let size = World.letter_size

let of_spawn : World.spawn -> pickup option = function
  | Letter { y; letter } -> Some { x = World.screen_width +. (size /. 2.); y; letter }
  | Beam _ | Missile _ | Coin _ -> None

let update l ~speed ~dt = { l with x = l.x -. (speed *. dt) }
let is_offscreen l = l.x +. (size /. 2.) < 0.

let update_all ls ~speed ~dt =
  ls
  |> List.map (fun l -> update l ~speed ~dt)
  |> List.filter (fun l -> not (is_offscreen l))

let position l = (l.x, l.y)
let letter l = l.letter

(* [touches (bx, by, bw, bh) l] is true if the square of [l] overlaps the
   rectangle [(bx, by, bw, bh)]. *)
let touches (bx, by, bw, bh) l =
  let half = size /. 2. in
  bx < l.x +. half && l.x -. half < bx +. bw && by < l.y +. half
  && l.y -. half < by +. bh

let collect ~player ls =
  let box = Player.hitbox player in
  let taken, left = List.partition (touches box) ls in
  (left, List.map (fun l -> l.letter) taken)

let to_string : World.letter -> string = function
  | H -> "H"
  | U -> "U"
  | M -> "M"
  | P -> "P"

let all_letters : World.letter list = [ H; U; M; P ]

(* AF: [{ h; u; m; p }] has collected each letter whose field is [true].
   RI: none. *)
type progress = {
  h : bool;
  u : bool;
  m : bool;
  p : bool;
}

let no_letters = { h = false; u = false; m = false; p = false }

let add prog ls =
  List.fold_left
    (fun prog (l : World.letter) ->
      match l with
      | H -> { prog with h = true }
      | U -> { prog with u = true }
      | M -> { prog with m = true }
      | P -> { prog with p = true })
    prog ls

let has prog : World.letter -> bool = function
  | H -> prog.h
  | U -> prog.u
  | M -> prog.m
  | P -> prog.p

let complete prog = prog.h && prog.u && prog.m && prog.p
