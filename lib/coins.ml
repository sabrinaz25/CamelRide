(* AF: [{ x; y }] is a coin centered at [(x, y)].
   RI: none. *)
type t = {
  x : float;
  y : float;
}

let radius = World.coin_radius

let of_spawn : World.spawn -> t option = function
  | Coin { y } -> Some { x = World.screen_width +. radius; y }
  | Beam _ | Missile _ | Letter _ -> None

let update c ~speed ~dt = { c with x = c.x -. (speed *. dt) }
let is_offscreen c = c.x +. radius < 0.
let position c = (c.x, c.y)

(* [touches (bx, by, bw, bh) c] is true if the circle [c] overlaps the
   rectangle: the point of the rectangle closest to the center is inside the
   circle. *)
let touches (bx, by, bw, bh) c =
  let nx = Float.max bx (Float.min c.x (bx +. bw)) in
  let ny = Float.max by (Float.min c.y (by +. bh)) in
  let dx = c.x -. nx and dy = c.y -. ny in
  (dx *. dx) +. (dy *. dy) < radius *. radius

let update_all cs ~speed ~dt =
  cs
  |> List.map (fun c -> update c ~speed ~dt)
  |> List.filter (fun c -> not (is_offscreen c))

let collect ~player cs =
  let box = Player.hitbox player in
  let taken, left = List.partition (touches box) cs in
  (left, List.length taken)
