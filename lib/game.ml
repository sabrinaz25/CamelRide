
type status =
  | Running
  | Game_over

type t = {
  player_state : Player.t;
  world_state : World.t;
  obstacle_list : Obstacles.t list;
  coin_list : Coins.t list;
  score : int;  (* coins collected this run *)
  collision_state : Collision.t;
  game_status : status;
  letter_list : Hump.pickup list;  (* HUMP letters on screen *)
  hump_progress : Hump.progress;  (* letters collected this run *)
  suit : bool;  (* whether Carrie is wearing the HUMP suit *)
  grace : float;  (* seconds left where obstacles cannot hurt Carrie *)
}

(* Tunable constants for the HUMP suit. *)
let suit_slowdown = 0.75 (* the world moves at this fraction of its speed *)
let grace_time = 1.5 (* seconds of safety after the suit breaks *)

(* Creates a new game. *)
let init ~seed =
  let world = World.init ~seed in

  let player =
    Player.create
      ~x:100.0
      ~ceiling:0.0
      ~floor:(World.screen_height -. Player.height)
  in

  {
    player_state = player;
    world_state = world;
    obstacle_list = [];
    coin_list = [];
    score = 0;
    collision_state = Collision.create ();
    game_status = Running;
    letter_list = [];
    hump_progress = Hump.no_letters;
    suit = false;
    grace = 0.;
  }

(* Returns the current game status. *)
let status game =
  game.game_status

(* Returns the current player. *)
let player game =
  game.player_state

(* Returns the current world. *)
let world game =
  game.world_state

(* Returns the current obstacles. *)
let obstacles game =
  game.obstacle_list

(* Returns the coins currently on screen. *)
let coins game =
  game.coin_list

(* Score = distance traveled + coins collected. *)
let score game =
  int_of_float (World.distance game.world_state) + game.score

(* Returns the current collision state. *)
let collision game =
  game.collision_state

let letters game = game.letter_list
let hump_progress game = game.hump_progress
let has_suit game = game.suit
let invulnerable game = game.grace > 0.

(* Updates the game by one frame. *)
let update ~thrusting ~dt game =
  match game.game_status with
  | Game_over ->
      game

  | Running ->
      (* 0. The suit slows the run: the world, obstacles, coins and letters
         move on [world_dt], while Carrie's own physics use [dt]. *)
      let world_dt = if game.suit then dt *. suit_slowdown else dt in

      (* 1. Update the world and get new obstacle spawns. *)
      let new_world, spawns =
        World.advance game.world_state ~dt:world_dt
      in

      (* 2. Update player physics. *)
      let new_player =
        Player.update ~thrusting ~dt game.player_state
      in

      (* 3. Update existing obstacles. *)
      let updated_obstacles =
        Obstacles.update_all
          game.obstacle_list
          ~speed:(World.speed new_world)
          ~target_y:(Player.y new_player +. (Player.height /. 2.))
          ~dt:world_dt
      in

      (* 4. Split new spawns into coins, letters and obstacles. *)
      let spawned_coins = List.filter_map Coins.of_spawn spawns in
      (* A letter already collected this run does not appear again, so once
         HUMP is complete no more letters appear. *)
      let spawned_letters =
        spawns
        |> List.filter_map Hump.of_spawn
        |> List.filter (fun l ->
               not (Hump.has game.hump_progress (Hump.letter l)))
      in
      let new_obstacles =
        spawns
        |> List.filter (function
             | World.Coin _ | World.Letter _ -> false
             | World.Beam _ | World.Missile _ -> true)
        |> List.map Obstacles.of_spawn
      in

      (* 5. Combine obstacles and remove offscreen ones. *)
      let all_obstacles =
        updated_obstacles @ new_obstacles
        |> List.filter (fun o -> not (Obstacles.is_offscreen o))
      in

      (* 5b. Move coins, add new ones, and collect any the camel touches. *)
      let remaining_coins, collected =
        Coins.update_all game.coin_list ~speed:(World.speed new_world)
          ~dt:world_dt
        @ spawned_coins
        |> Coins.collect ~player:new_player
      in

      (* 5c. Move letters, add new ones, and collect any the camel touches.
         Completing HUMP puts on the suit. This happens once per run, since
         the letters never reset. *)
      let remaining_letters, new_letters =
        Hump.update_all game.letter_list ~speed:(World.speed new_world)
          ~dt:world_dt
        @ spawned_letters
        |> Hump.collect ~player:new_player
      in
      let progress = Hump.add game.hump_progress new_letters in
      (* Tell the world, so the next letter only appears once this one is
         collected. *)
      let new_world =
        List.fold_left World.letter_collected new_world new_letters
      in
      let suit =
        game.suit
        || (Hump.complete progress && not (Hump.complete game.hump_progress))
      in

      (* 6. Check for collisions. A hit during the grace period does
         nothing, and a hit while wearing the suit breaks the suit instead of
         ending the run. *)
      let grace = Float.max 0. (game.grace -. dt) in
      let checked =
        Collision.check
          ~player:new_player
          ~obstacles:all_obstacles
          game.collision_state
      in
      let new_collision, suit, grace =
        if Collision.is_alive checked then (checked, suit, grace)
        else if grace > 0. then (game.collision_state, suit, grace)
        else if suit then (game.collision_state, false, grace_time)
        else (checked, suit, grace)
      in

      (* 7. Determine whether the game is still running. *)
      let new_status =
        if Collision.is_alive new_collision then
          Running
        else
          Game_over
      in

      (* 8. Return the updated game state. *)
      {
        player_state = new_player;
        world_state = new_world;
        obstacle_list = all_obstacles;
        coin_list = remaining_coins;
        score = game.score + collected;
        collision_state = new_collision;
        game_status = new_status;
        letter_list = remaining_letters;
        hump_progress = progress;
        suit;
        grace;
      }

(* Starts a fresh game using a new random seed. *)
let restart ~seed _game =
  init ~seed
