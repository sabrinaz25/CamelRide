
open OUnit2
open Camelride

let test_empty_leaderboard _ =
  let leaderboard = Leaderboard.empty in
  assert_equal [] (Leaderboard.player_scores leaderboard);
  assert_equal None (Leaderboard.personal_best leaderboard)

let test_add_run _ =
  let leaderboard =
    Leaderboard.empty
    |> fun lb ->
       Leaderboard.add_run lb ~score:100.0 ~date:"2026-12-01"
    |> fun lb ->
       Leaderboard.add_run lb ~score:200.0 ~date:"2026-12-02"
  in

  let scores = Leaderboard.player_scores leaderboard in

  assert_equal 2 (List.length scores);
  assert_equal 200.0 (List.hd scores).Leaderboard.score

let test_scores_sorted_descending _ =
  let leaderboard =
    Leaderboard.empty
    |> fun lb ->
       Leaderboard.add_run lb ~score:150.0 ~date:"2026-12-01"
    |> fun lb ->
       Leaderboard.add_run lb ~score:300.0 ~date:"2026-12-02"
    |> fun lb ->
       Leaderboard.add_run lb ~score:100.0 ~date:"2026-12-03"
  in

  let scores = Leaderboard.player_scores leaderboard in

  assert_equal
    [300.0; 150.0; 100.0]
    (List.map (fun run -> run.Leaderboard.score) scores)

let test_personal_best _ =
  let leaderboard =
    Leaderboard.empty
    |> fun lb ->
       Leaderboard.add_run lb ~score:150.0 ~date:"2026-12-01"
    |> fun lb ->
       Leaderboard.add_run lb ~score:450.0 ~date:"2026-12-02"
    |> fun lb ->
       Leaderboard.add_run lb ~score:250.0 ~date:"2026-12-03"
  in

  assert_equal
    (Some 450.0)
    (Leaderboard.personal_best leaderboard)

let test_save_and_load _ =
  let filename = Filename.temp_file "leaderboard" ".csv" in

  Fun.protect
    ~finally:(fun () ->
      if Sys.file_exists filename then
        Sys.remove filename)
    (fun () ->
      let leaderboard =
        Leaderboard.empty
        |> fun lb ->
           Leaderboard.add_run lb
             ~score:100.0 ~date:"2026-12-01"
        |> fun lb ->
           Leaderboard.add_run lb
             ~score:300.0 ~date:"2026-12-02"
      in

      Leaderboard.save filename leaderboard;

      let loaded = Leaderboard.load filename in

      let scores = Leaderboard.player_scores loaded in

      assert_equal 2 (List.length scores);
      assert_equal
        [300.0; 100.0]
        (List.map (fun run -> run.Leaderboard.score) scores);

      assert_equal
        (Some 300.0)
        (Leaderboard.personal_best loaded))

let test_load_missing_file _ =
  let filename = Filename.temp_file "missing_leaderboard" ".csv" in
  Sys.remove filename;

  let leaderboard = Leaderboard.load filename in

  assert_equal [] (Leaderboard.player_scores leaderboard);
  assert_equal None (Leaderboard.personal_best leaderboard)

let suite =
  "Leaderboard Tests" >::: [
    "empty leaderboard" >:: test_empty_leaderboard;
    "add run" >:: test_add_run;
    "scores sorted descending" >:: test_scores_sorted_descending;
    "personal best" >:: test_personal_best;
    "save and load" >:: test_save_and_load;
    "load missing file" >:: test_load_missing_file;
  ]

let () =
  run_test_tt_main suite
