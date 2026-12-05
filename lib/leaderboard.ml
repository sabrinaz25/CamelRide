
(* A single completed game run. *)
type run = {
  player_name : string;
  score : float;
  date : string;
}

(* The leaderboard stores all completed runs. *)
type t = run list

(* Start with an empty leaderboard. *)
let empty = []

(* Add a completed run to the leaderboard. *)
let add_run leaderboard ~player_name ~score ~date =
  {
    player_name;
    score;
    date;
  } :: leaderboard

(* Get all runs belonging to a particular player,
   sorted from highest score to lowest score. *)
let player_scores leaderboard player_name =
  leaderboard
  |> List.filter (fun run ->
         String.lowercase_ascii run.player_name
         = String.lowercase_ascii player_name)
  |> List.sort (fun a b -> Float.compare b.score a.score)

(* Get a player's highest score. *)
let personal_best leaderboard player_name =
  match player_scores leaderboard player_name with
  | [] -> None
  | best :: _ -> Some best.score

(* Save all runs to a CSV file. *)
let save filename leaderboard =
  let channel = open_out filename in
  Fun.protect
    ~finally:(fun () -> close_out channel)
    (fun () ->
      output_string channel "player_name,score,date\n";
      List.iter
        (fun run ->
          Printf.fprintf channel "%s,%.2f,%s\n"
            run.player_name run.score run.date)
        (List.rev leaderboard))

(* Load runs from a CSV file. *)
let load filename =
  if not (Sys.file_exists filename) then
    empty
  else
    let channel = open_in filename in
    Fun.protect
      ~finally:(fun () -> close_in channel)
      (fun () ->
        let rec read_runs acc =
          match input_line channel with
          | line ->
              if line = "player_name,score,date" || line = "" then
                read_runs acc
              else
                (match String.split_on_char ',' line with
                 | [player_name; score; date] ->
                     (try
                        let run = {
                          player_name;
                          score = float_of_string score;
                          date;
                        } in
                        read_runs (run :: acc)
                      with Failure _ ->
                        read_runs acc)
                 | _ -> read_runs acc)
          | exception End_of_file -> List.rev acc
        in
        read_runs [])
