type run = {
  score : float;
  date : string;
}

type t

val empty : t

val add_run : t -> score:float -> date:string -> t

val player_scores : t -> run list

val personal_best : t -> float option

val save : string -> t -> unit

val load : string -> t