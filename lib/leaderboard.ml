
type run = {
  score : float;
  date : string;
}

(* AF: [[r1; ...; rn]] is a leaderboard holding the runs [r1] through [rn],
   most recently added first.
   RI: none. *)
type t = run list

let empty = []

let add_run leaderboard ~score ~date =
  { score; date } :: leaderboard

let player_scores leaderboard =
  List.sort
    (fun a b -> Float.compare b.score a.score)
    leaderboard

let personal_best leaderboard =
  match player_scores leaderboard with
  | [] -> None
  | best :: _ -> Some best.score

let save filename leaderboard =
  let channel = open_out filename in
  Fun.protect ~finally:(fun () -> close_out channel)
    (fun () ->
      output_string channel "score,date\n";
      List.iter
        (fun run ->
          Printf.fprintf channel "%.2f,%s\n"
            run.score run.date)
        (List.rev leaderboard))

let load filename =
  if not (Sys.file_exists filename) then empty
  else
    let channel = open_in filename in
    Fun.protect ~finally:(fun () -> close_in channel)
      (fun () ->
        let rec read_runs acc =
          match input_line channel with
          | line ->
              (match String.split_on_char ',' line with
               | ["score"; "date"] ->
                   read_runs acc
               | [score; date] ->
                   (try
                      let run =
                        { score = float_of_string score; date }
                      in
                      read_runs (run :: acc)
                    with Failure _ ->
                      read_runs acc)
               | [_old_name; score; date] ->
                   (try
                      let run =
                        { score = float_of_string score; date }
                      in
                      read_runs (run :: acc)
                    with Failure _ ->
                      read_runs acc)
               | _ ->
                   read_runs acc)
          | exception End_of_file ->
              List.rev acc
        in
        read_runs [])
