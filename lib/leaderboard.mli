(** A local leaderboard of past runs, saved to and loaded from a CSV file. *)

type run = {
  score : float;  (** the run's final score *)
  date : string;  (** the date the run was played *)
}
(** One finished run. *)

type t
(** Abstract type of a leaderboard: every run recorded so far. *)

val empty : t
(** [empty] is a leaderboard with no runs. *)

val add_run : t -> score:float -> date:string -> t
(** [add_run lb ~score ~date] is [lb] with a run of [score] played on [date]
    added. *)

val player_scores : t -> run list
(** [player_scores lb] is every run in [lb], highest score first. *)

val personal_best : t -> float option
(** [personal_best lb] is [Some s] where [s] is the highest score in [lb], or
    [None] if [lb] has no runs. *)

val save : string -> t -> unit
(** [save filename lb] writes [lb] to [filename] as CSV, with a [score,date]
    header row and one row per run, replacing anything already in the file. *)

val load : string -> t
(** [load filename] is the leaderboard saved in [filename], or [empty] if the
    file does not exist. Rows that cannot be read are skipped. Rows from the
    older three-column format, which included a player name, are still loaded
    with the name ignored. *)
