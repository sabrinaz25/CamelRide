open OUnit2
open Camelride

let letter_at y l =
  match Hump.of_spawn (World.Letter { y; letter = l }) with
  | Some p -> p
  | None -> failwith "letter spawn did not make a letter"

(* A camel resting on the floor, matching [Game.init]. *)
let camel =
  Player.create ~x:100. ~ceiling:0. ~floor:(World.screen_height -. Player.height)

(* [slide l x] moves [l] left until its center is at [x]. *)
let slide l x =
  let lx, _ = Hump.position l in
  Hump.update l ~speed:(lx -. x) ~dt:1.

(* [letters seed n] runs a world for [n] frames and returns each letter it
   spawns with the distance it appeared at. *)
let letters seed n =
  let rec go w n acc =
    if n = 0 then List.rev acc
    else
      let w, spawns = World.advance w ~dt:0.016 in
      let found =
        List.filter_map
          (function
            | World.Letter { letter; _ } -> Some (World.distance w, letter)
            | World.Beam _ | World.Missile _ | World.Coin _ -> None)
          spawns
      in
      go w (n - 1) (List.rev_append found acc)
  in
  go (World.init ~seed) n []

(* [letter_times seed n] runs a world for [n] frames of 0.016 seconds and
   returns the time in seconds at which each letter appeared. *)
let letter_times seed n =
  let rec go w i acc =
    if i = n then List.rev acc
    else
      let w, spawns = World.advance w ~dt:0.016 in
      let t = float_of_int (i + 1) *. 0.016 in
      let found =
        List.filter_map
          (function World.Letter _ -> Some t | _ -> None)
          spawns
      in
      go w (i + 1) (List.rev_append found acc)
  in
  go (World.init ~seed) 0 []

(* Every spawn of a run, with the distance it appeared at *)
let all_spawns seed n =
  let rec go w n acc =
    if n = 0 then List.rev acc
    else
      let w, spawns = World.advance w ~dt:0.016 in
      go w (n - 1)
        (List.rev_append (List.map (fun s -> (World.distance w, s)) spawns) acc)
  in
  go (World.init ~seed) n []

let camel_y = Player.y camel +. (Player.height /. 2.)

let tests =
  "HUMP"
  >::: [
         ( "a letter spawn makes a letter just off screen" >:: fun _ ->
           let l = letter_at 300. World.M in
           let x, y = Hump.position l in
           assert_equal World.M (Hump.letter l);
           assert_equal 300. y;
           assert_bool "on screen" (x -. (Hump.size /. 2.) >= World.screen_width) );
         ( "other spawns are not letters" >:: fun _ ->
           assert_equal None (Hump.of_spawn (World.Coin { y = 10. }));
           assert_equal None (Hump.of_spawn (World.Missile { y = 10. })) );
         ( "the camel collects a letter it touches" >:: fun _ ->
           let l = slide (letter_at camel_y World.H) (Player.x camel) in
           let left, got = Hump.collect ~player:camel [ l ] in
           assert_equal [] left;
           assert_equal [ World.H ] got );
         ( "a letter above the camel is not collected" >:: fun _ ->
           let l = slide (letter_at 100. World.H) (Player.x camel) in
           let left, got = Hump.collect ~player:camel [ l ] in
           assert_equal 1 (List.length left);
           assert_equal [] got );
         ( "letters leave the screen" >:: fun _ ->
           let l = letter_at 300. World.U in
           assert_equal []
             (Hump.update_all [ l ] ~speed:(World.screen_width +. 100.) ~dt:1.)
         );
         ( "progress starts empty" >:: fun _ ->
           List.iter
             (fun l -> assert_bool "has letter" (not (Hump.has Hump.no_letters l)))
             Hump.all_letters;
           assert_bool "complete" (not (Hump.complete Hump.no_letters)) );
         ( "all four letters, in any order, complete HUMP" >:: fun _ ->
           let p = Hump.add Hump.no_letters World.[ P; H ] in
           assert_bool "too early" (not (Hump.complete p));
           let p = Hump.add p World.[ M; H; U ] in
           assert_bool "not complete" (Hump.complete p) );
         ( "a repeated letter does not count twice" >:: fun _ ->
           let p = Hump.add Hump.no_letters World.[ H; H; H; U; M ] in
           assert_bool "complete without P" (not (Hump.complete p));
           assert_bool "missing H" (Hump.has p World.H) );
         ( "a missed letter repeats until it is collected" >:: fun _ ->
           let ls = List.map snd (letters 1 20_000) in
           assert_bool "too few letters" (List.length ls >= 3);
           List.iter (fun l -> assert_equal World.H l) ls );
         ( "collected letters come in the order H, U, M, P, then stop" >:: fun _ ->
           let rec go w n acc =
             if n = 0 then List.rev acc
             else
               let w, spawns = World.advance w ~dt:0.016 in
               let found =
                 List.filter_map
                   (function World.Letter { letter; _ } -> Some letter | _ -> None)
                   spawns
               in
               let w = List.fold_left World.letter_collected w found in
               go w (n - 1) (List.rev_append found acc)
           in
           assert_equal ~printer:(fun ls -> String.concat "" (List.map Hump.to_string ls))
             World.[ H; U; M; P ]
             (go (World.init ~seed:1) 40_000 []) );
         ( "collecting a letter out of turn does not skip ahead" >:: fun _ ->
           let w = World.letter_collected (World.init ~seed:1) World.U in
           let rec first w n =
             if n = 0 then None
             else
               let w, spawns = World.advance w ~dt:0.016 in
               match
                 List.find_map
                   (function World.Letter { letter; _ } -> Some letter | _ -> None)
                   spawns
               with
               | Some l -> Some l
               | None -> first w (n - 1)
           in
           assert_equal (Some World.H) (first w 20_000) );
         ( "the first letter comes after the start" >:: fun _ ->
           match letters 2 20_000 with
           | (d, _) :: _ -> assert_bool "too early" (d >= 5000.)
           | [] -> assert_failure "no letters" );
         ( "letters spread out as the run goes on" >:: fun _ ->
           List.iter
             (fun seed ->
               match letter_times seed 30_000 with
               | t1 :: t2 :: t3 :: t4 :: _ ->
                   assert_bool "later gap not longer" (t4 -. t3 > t2 -. t1)
               | _ -> assert_failure "fewer than four letters")
             [ 1; 2; 3 ] );
         ( "letters stay on screen and away from obstacles" >:: fun _ ->
           List.iter
             (fun seed ->
               let spawns = all_spawns seed 15_000 in
               List.iter
                 (fun (d, s) ->
                   match s with
                   | World.Letter { y; _ } ->
                       let half = World.letter_size /. 2. in
                       assert_bool "off screen"
                         (y -. half >= 0. && y +. half <= World.screen_height);
                       List.iter
                         (fun (d', s') ->
                           match s' with
                           | World.Beam _ | World.Missile _ ->
                               assert_bool "obstacle next to a letter"
                                 (Float.abs (d' -. d) > 250.)
                           | World.Coin _ | World.Letter _ -> ())
                         spawns
                   | World.Beam _ | World.Missile _ | World.Coin _ -> ())
                 spawns)
             [ 1; 2; 3 ] );
         ( "a new game has no suit and no letters" >:: fun _ ->
           let g = Game.init ~seed:1 in
           assert_bool "suit" (not (Game.has_suit g));
           assert_bool "invulnerable" (not (Game.invulnerable g));
           assert_equal [] (Game.letters g);
           assert_bool "progress"
             (not (List.exists (Hump.has (Game.hump_progress g)) Hump.all_letters))
         );
       ]

let _ = run_test_tt_main tests
