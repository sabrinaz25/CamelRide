open OUnit2
open Camelride

let coin y =
  match Coins.of_spawn (World.Coin { y }) with
  | Some c -> c
  | None -> failwith "coin spawn did not make a coin"

(* A camel resting on the floor, matching [Game.init]. *)
let camel =
  Player.create ~x:100. ~ceiling:0.
    ~floor:(World.screen_height -. Player.height)

(* [slide c x] moves [c] left until its center is at [x]. *)
let slide c x =
  let cx, _ = Coins.position c in
  Coins.update c ~speed:(cx -. x) ~dt:1.

let tests =
  "Coins"
  >::: [
         ( "a coin spawns just off the right edge" >:: fun _ ->
           assert_equal
             (World.screen_width +. Coins.radius, 200.)
             (Coins.position (coin 200.)) );
         ( "beams and missiles are not coins" >:: fun _ ->
           assert_equal None (Coins.of_spawn (World.Missile { y = 10. }));
           assert_equal None
             (Coins.of_spawn
                (World.Beam
                   { y = 10.; length = 100.; orientation = World.Vertical })) );
         ( "coins scroll left with the world" >:: fun _ ->
           let x, y = Coins.position (Coins.update (coin 200.) ~speed:300. ~dt:0.5) in
           assert_equal (World.screen_width +. Coins.radius -. 150., 200.) (x, y) );
         ( "a new coin starts facing the camera" >:: fun _ ->
           assert_equal 0 (Coins.frame (coin 200.)) );
         ( "a coin moves through its four spin frames in order" >:: fun _ ->
           (* 8 frames per second, so each frame lasts 1/8 of a second *)
           let after t = Coins.frame (Coins.update (coin 200.) ~speed:0. ~dt:t) in
           assert_equal [ 0; 1; 2; 3; 0 ]
             (List.map after [ 0.06; 0.19; 0.31; 0.44; 0.56 ]) );
         ( "the spin frame always stays in range" >:: fun _ ->
           let rec go c n =
             if n > 0 then (
               let f = Coins.frame c in
               assert_bool "out of range" (f >= 0 && f < Coins.spin_frames);
               go (Coins.update c ~speed:100. ~dt:0.016) (n - 1))
           in
           go (coin 200.) 1000 );
         ( "offscreen coins are removed" >:: fun _ ->
           assert_equal []
             (Coins.update_all [ coin 200. ] ~speed:10_000. ~dt:1.) );
         ( "touching the camel collects a coin" >:: fun _ ->
           let _, cy, _, _ = Player.hitbox camel in
           let c = slide (coin (cy +. 5.)) 120. in
           let left, n = Coins.collect ~player:camel [ c; coin 100. ] in
           assert_equal 1 n;
           assert_equal 1 (List.length left) );
         ( "a coin away from the camel stays" >:: fun _ ->
           let c = slide (coin 100.) 120. in
           assert_equal ([ c ], 0) (Coins.collect ~player:camel [ c ]) );
         ( "coin chains appear in a long run" >:: fun _ ->
           let rec go w n count =
             if n = 0 then count
             else
               let w, spawns = World.advance w ~dt:0.016 in
               let coins =
                 List.length (List.filter_map Coins.of_spawn spawns)
               in
               go w (n - 1) (count + coins)
           in
           assert_bool "no coins" (go (World.init ~seed:1) 10_000 0 > 0) );
         ( "long obstacle-free coin rushes appear" >:: fun _ ->
           (* Longest run of coin spawns in a row with no beam or missile. *)
           let rec go w n run best =
             if n = 0 then best
             else
               let w, spawns = World.advance w ~dt:0.016 in
               let run =
                 List.fold_left
                   (fun run s ->
                     match s with World.Coin _ -> run + 1 | _ -> 0)
                   run spawns
               in
               go w (n - 1) run (max best run)
           in
           assert_bool "no coin rush"
             (go (World.init ~seed:1) 30_000 0 0 >= 25) );
         ( "score starts at zero" >:: fun _ ->
           assert_equal 0 (Game.score (Game.init ~seed:1)) );
       ]

let _ = run_test_tt_main tests
