(** Copybook cache mtime contract (CORRECTNESS-2: a failed [stat] used
    to cache as mtime 0.0, so bytes read while [stat] was failing were
    served from the cache on the next failed stat — and a real on-disk
    0.0 mtime collided with the same sentinel). Pins that an unstattable
    path reports no mtime at all, and that a failed read neither serves
    nor stores anything. *)

open OUnit2

module Cache = Cabol_preprocessor.Preprocessor_cache

let mk_temp_dir prefix =
  let base = Filename.get_temp_dir_name () in
  let dir = Filename.concat base (prefix ^ string_of_int (Unix.getpid ())) in
  if not (Sys.file_exists dir) then Unix.mkdir dir 0o755;
  dir

let test_get_mtime_none_on_missing _ =
  assert_equal ~printer:(function
      | None -> "None"
      | Some m -> Printf.sprintf "Some %f" m)
    None
    (Cache.get_mtime
       (Filename.concat (mk_temp_dir "reg-c2-mtime-") "no-such-book.cpy"))

let test_get_mtime_some_on_present _ =
  let dir = mk_temp_dir "reg-c2-mtime-" in
  let book = Filename.concat dir "present.cpy" in
  let oc = open_out book in
  output_string oc "01 X PIC 9.\n";
  close_out oc;
  match Cache.get_mtime book with
  | None -> assert_failure "stattable file must report a time"
  | Some m ->
      assert_equal ~printer:string_of_float
        (Unix.stat book).Unix.st_mtime m

let test_failed_read_neither_serves_nor_stores _ =
  let cache = Cache.create () in
  let missing =
    Filename.concat (mk_temp_dir "reg-c2-mtime-") "no-such-book.cpy"
  in
  (match
    (try Some (Cache.read_file_cached cache missing) with Sys_error _ -> None)
  with
  | Some content ->
      assert_failure
        (Printf.sprintf "missing copybook must raise, served [%s]" content)
  | None -> ());
  assert_equal ~printer:(fun s -> s) "Copybook cache: 0 entries"
    (Cache.stats cache)

let () =
  run_test_tt_main
    ("cache-mtime"
    >::: [
           "get_mtime is None on missing path"
           >:: test_get_mtime_none_on_missing;
           "get_mtime is Some on present file"
           >:: test_get_mtime_some_on_present;
           "failed read neither serves nor stores"
           >:: test_failed_read_neither_serves_nor_stores;
         ])
