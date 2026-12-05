
type run = {
  player_name : string;
  score : float;
  date : string;
}

type t

val empty : t

val add_run :
  t -> player_name:string -> score:float -> date:string -> t

val player_scores : t -> string -> run list

val personal_best : t -> string -> float option

val save : string -> t -> unit

val load : string -> t
