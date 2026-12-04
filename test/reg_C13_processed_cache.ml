(** reg_C13 — packet DEF-C-13: the preprocessor's processed-text cache
    keyed expansions by (content, seen) only.

    Original repro: [Preprocessor.preprocess_content] memoized results in
    [Preprocessor_cache] under a key that omitted [copy_dirs] (and could
    not capture copybook edits), so within one process a second
    preprocessing of the same text with different [--copy-dir]s — or
    after a copybook changed on disk — could return the FIRST run's
    expansion.

    Fix: the processed-text cache is dropped (the packet's sanctioned
    alternative); copybook READS stay mtime-cached. Behavior:

    + the same content under different copy_dirs expands against the
      right copybook each time;
    + an identical repeat call is still consistent;
    − a copybook edit is picked up by the next call. *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let mk_temp_dir prefix =
  let base = Filename.get_temp_dir_name () in
  let dir = Filename.concat base (prefix ^ string_of_int (Unix.getpid ())) in
  if not (Sys.file_exists dir) then Unix.mkdir dir 0o755;
  dir

let write path content =
  let oc = open_out path in
  output_string oc content;
  close_out oc

let source = "    COPY PAY-BOOK.\n"

let test_different_copy_dirs_different_expansion _ =
  (* Same source content, same seen, two different copy dirs holding two
     different PAY-BOOK copybooks: each call must expand against its own
     directory's copybook. The old (content, seen) key returned the
     first run's expansion for both. *)
  let dir_a = mk_temp_dir "reg-c13-a-" in
  let dir_b = mk_temp_dir "reg-c13-b-" in
  write (Filename.concat dir_a "PAY-BOOK.cpy") "01 FROM-DIR-A PIC 9.\n";
  write (Filename.concat dir_b "PAY-BOOK.cpy") "01 FROM-DIR-B PIC 9.\n";
  let expanded_a =
    Cabol_preprocessor.Preprocessor.preprocess_file
      ~copy_dirs:[ dir_a ] ~filename:"reg-c13.cabol" ~content:source
  in
  let expanded_b =
    Cabol_preprocessor.Preprocessor.preprocess_file
      ~copy_dirs:[ dir_b ] ~filename:"reg-c13.cabol" ~content:source
  in
  assert_bool
    (Printf.sprintf "dir A expansion missing, got [%s]" expanded_a)
    (contains expanded_a "FROM-DIR-A");
  assert_bool
    (Printf.sprintf "dir B expansion missing (stale cache?), got [%s]"
       expanded_b)
    (contains expanded_b "FROM-DIR-B");
  assert_bool "the two expansions must differ"
    (expanded_a <> expanded_b)

let test_repeat_call_is_consistent _ =
  let dir = mk_temp_dir "reg-c13-c-" in
  write (Filename.concat dir "PAY-BOOK.cpy") "01 STABLE-FIELD PIC 9.\n";
  let once =
    Cabol_preprocessor.Preprocessor.preprocess_file
      ~copy_dirs:[ dir ] ~filename:"reg-c13.cabol" ~content:source
  in
  let twice =
    Cabol_preprocessor.Preprocessor.preprocess_file
      ~copy_dirs:[ dir ] ~filename:"reg-c13.cabol" ~content:source
  in
  assert_equal ~printer:(fun s -> s) once twice

let test_copybook_edit_is_picked_up _ =
  let dir = mk_temp_dir "reg-c13-d-" in
  let book = Filename.concat dir "PAY-BOOK.cpy" in
  write book "01 VERSION-ONE PIC 9.\n";
  let before =
    Cabol_preprocessor.Preprocessor.preprocess_file
      ~copy_dirs:[ dir ] ~filename:"reg-c13.cabol" ~content:source
  in
  assert_bool (Printf.sprintf "expected V1, got [%s]" before)
    (contains before "VERSION-ONE");
  (* Touch with a distinguishably later mtime. *)
  Unix.sleep 1;
  write book "01 VERSION-TWO PIC 9.\n";
  let after =
    Cabol_preprocessor.Preprocessor.preprocess_file
      ~copy_dirs:[ dir ] ~filename:"reg-c13.cabol" ~content:source
  in
  assert_bool
    (Printf.sprintf "expected the edit to be picked up, got [%s]" after)
    (contains after "VERSION-TWO")

(** RESOURCE-2 (defects batch): [Preprocessor_cache.read_whole] used a
    straight-line [open_in]/[really_input_string]/[close_in], so a read
    failure (e.g. a file truncated after sizing — or, deterministically,
    a directory, whose sized read fails) skipped [close_in], leaking the
    descriptor. The fix wraps the read in [Fun.protect]. A directory
    exercises the failing-read path on every platform: [open_in] and
    sizing succeed, the read raises [Sys_error], which must still reach
    the caller — the channel just has to be closed first. *)

let have_dev_fd =
  try
    let dh = Unix.opendir "/dev/fd" in
    Unix.closedir dh;
    true
  with Unix.Unix_error _ -> false

let count_fds () =
  let dh = Unix.opendir "/dev/fd" in
  let n = ref 0 in
  (try
     while true do
       let e = Unix.readdir dh in
       let len = String.length e in
       if len > 0 && e.[0] >= '0' && e.[0] <= '9' then incr n
     done
   with End_of_file -> ());
  Unix.closedir dh;
  !n

let test_failed_copybook_read_closes_channel _ =
  skip_if (not have_dev_fd) "/dev/fd is unavailable on this platform";
  let cache = Cabol_preprocessor.Preprocessor_cache.create () in
  let dir = mk_temp_dir "reg-c13-res-" in
  (* The read error still reaches the caller ... *)
  (try
     ignore (Cabol_preprocessor.Preprocessor_cache.read_file_cached cache dir);
     assert_failure "reading a directory should fail"
   with Sys_error _ -> ());
  (* ... but no descriptor leaks, however often it is retried. *)
  Gc.full_major ();
  let before = count_fds () in
  for _ = 1 to 25 do
    (try
       ignore
         (Cabol_preprocessor.Preprocessor_cache.read_file_cached cache dir)
     with Sys_error _ -> ())
  done;
  let after = count_fds () in
  assert_bool
    (Printf.sprintf "copybook read leak: %d fds before, %d after" before after)
    (after <= before)

let () =
  run_test_tt_main
    ("reg-c13-processed-cache"
    >::: [
           "same content, different copy_dirs, different expansion"
           >:: test_different_copy_dirs_different_expansion;
           "repeat call stays consistent" >:: test_repeat_call_is_consistent;
           "copybook edit is picked up" >:: test_copybook_edit_is_picked_up;
           "failed copybook read closes the channel"
           >:: test_failed_copybook_read_closes_channel;
         ])
