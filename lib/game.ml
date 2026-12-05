
type status =
  | Running
  | Game_over

type t = {
  player_state : Player.t;
  world_state : World.t;
  obstacle_list : Obstacles.t list;
  coin_list : Coins.t list;
  collision_state : Collision.t;
  game_status : status;
  score_value : int;
}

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
    collision_state = Collision.create ();
    game_status = Running;
    score_value = 0;
  }

let status game = game.game_status
let player game = game.player_state
let coins game = game.coin_list
let world game = game.world_state
let obstacles game = game.obstacle_list
let collision game = game.collision_state

(* Score = distance traveled + coins collected. *)
let score game =
  int_of_float (World.distance game.world_state)
  + game.score_value

let update ~thrusting ~dt game =
  match game.game_status with
  | Game_over -> game

  | Running ->
      (* Advance world and update player. *)
      let new_world, spawns =
        World.advance game.world_state ~dt
      in

      let new_player =
        Player.update ~thrusting ~dt game.player_state
      in

      (* Separate obstacle spawns from coin spawns. *)
      let obstacle_spawns =
        List.filter
          (function
            | World.Beam _ | World.Missile _ -> true
            | World.Coin _ -> false)
          spawns
      in

      let coin_spawns =
        List.filter
          (function
            | World.Coin _ -> true
            | World.Beam _ | World.Missile _ -> false)
          spawns
      in

      (* Update existing obstacles and add new ones. *)
      let updated_obstacles =
        Obstacles.update_all game.obstacle_list
          ~speed:(World.speed new_world)
          ~target_y:(Player.y new_player)
          ~dt
      in

      let new_obstacles =
        List.map Obstacles.of_spawn obstacle_spawns
      in

      let all_obstacles =
        updated_obstacles @ new_obstacles
        |> List.filter
             (fun obstacle ->
               not (Obstacles.is_offscreen obstacle))
      in

      (* Update existing coins and add new ones. *)
      let updated_coins =
        Coins.update_all game.coin_list
          ~speed:(World.speed new_world)
          ~dt
      in

      let new_coins =
        List.filter_map Coins.of_spawn coin_spawns
      in

      let all_coins = updated_coins @ new_coins in

      (* Collect coins that touch the player. *)
      let remaining_coins, collected =
        Coins.collect ~player:new_player all_coins
      in

      (* Check obstacle collisions. *)
      let new_collision =
        Collision.check
          ~player:new_player
          ~obstacles:all_obstacles
          game.collision_state
      in

      let new_status =
        if Collision.is_alive new_collision then
          Running
        else
          Game_over
      in

      {
        player_state = new_player;
        world_state = new_world;
        obstacle_list = all_obstacles;
        coin_list = remaining_coins;
        collision_state = new_collision;
        game_status = new_status;
        score_value = game.score_value + collected;
      }

let restart ~seed _game =
  init ~seed
