(** reg_ERROR — ERROR-1/2/3: parser file channels close on every path,
    and [Parse.parse_file] keeps its documented [Result] contract.

    Original repros (all confirmed against HEAD before the fix; the probe
    script lives beside the defects scratchpad, not in the repo):
    + ERROR-1: [Error_report.read_line] on a directory opened the channel,
      [input_line] raised [Sys_error] (not [End_of_file]), [close_in] was
      skipped and the outer [with _ -> None] swallowed it — 25 reads
      grew /dev/fd from 5 to 30 fds.
    + ERROR-2: [Parse.parse_file] read with a straight-line
      [open_in]/[really_input_string]/[close_in]; any read failure
      skipped the close (same directory case leaks one fd per call),
      and only [Sys_error] mapped to [Error] — [End_of_file] (a file
      that shrinks between sizing and reading) and any other exception
      escaped a function whose .mli promises [Ok]/[Error].
    + ERROR-3: [Parse.parse_file_raw] closed the channel only after the
      locked parse returned; an exception from [Lexer.from_channel] or
      any non-parser exception left it open (same directory case leaks).

    The fix wraps every channel in [Fun.protect]/[close_in_noerr] and
    adds [End_of_file] and catch-all [Error] arms to [parse_file], so:
    + every one of these reads renders an [Error]/fallback instead of
      raising, and the process fd count does not grow;
    + missing files still map to [CABOL-FILE-ERROR].

    The suite drives [read_line] through the public renderer
    ([format_error_with_context], its only caller), so no .mli change
    was needed to cover it.

    The [End_of_file]-shrink arm and the catch-all arm are defensive:
    no committed input reaches them (only a file truncated mid-read or
    a future preprocessor/type-expansion raise would), so they are
    pinned structurally here by the directory/missing cases going
    through the same [Fun.protect] close path, not by a direct trigger. *)

open OUnit2

let tmp = Filename.get_temp_dir_name ()

let unique prefix = Printf.sprintf "%s-%d" prefix (Unix.getpid ())

let write_file name content =
  let path = Filename.concat tmp name in
  let oc = open_out path in
  output_string oc content;
  close_out oc;
  path

let is_error = function
  | Cabol_parser.Parse.Error _ -> true
  | Cabol_parser.Parse.Ok _ -> false

let no_raise f arg =
  try f arg
  with e ->
    assert_failure
      (Printf.sprintf "raised instead of returning None/Error: %s"
         (Printexc.to_string e))

let error_of = function
  | Cabol_parser.Parse.Error e -> e
  | Cabol_parser.Parse.Ok _ -> assert_failure "expected Error, got Ok"

(* A minimal valid program (mirrors test/contracts/tiny.cabol) so the
   success paths below do not depend on corpus fixtures. *)
let tiny_program =
  "       IDENTIFICATION DIVISION.\n\
   \       CONTRACT-ID. TINY.\n\
   \       AUTHOR. \"CABOL-TEST-SUITE\".\n\
   \       DATE-WRITTEN. \"2025-11-10\".\n\
   \      *\n\
   \       ENVIRONMENT DIVISION.\n\
   \       CONFIGURATION SECTION.\n\
   \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
   \      *\n\
   \       DATA DIVISION.\n\
   \      *\n\
   \       PROCEDURE DIVISION.\n\
   \       MAIN-LOGIC.\n\
   \           REJECT.\n\
   \      *\n\
   \       END CONTRACT TINY.\n"

(* ---- ERROR-1: read_line, via the public renderer ---- *)

let error_info filename line column message =
  { Cabol_parser.Error_report.filename; line; column; message }

let render filename line column message =
  Cabol_parser.Error_report.format_error_with_context
    (error_info filename line column message)

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let test_read_line_basic _ =
  let path = write_file (unique "reg-error-basic") "first\nsecond\nthird\n" in
  (* Line 2 renders with its own source line only. *)
  let out = render path 2 0 "X" in
  assert_bool "shows line 2" (contains out "2 | second\n");
  assert_bool "does not show line 1" (not (contains out "first"));
  assert_bool "does not show line 3" (not (contains out "third"));
  (* Past the edges the renderer falls back to the single basic line. *)
  (* D4 (user decision 2026-10-27): printed columns are 1-based. *)
  assert_equal
    (Printf.sprintf "%s:4:1: X" path)
    (render path 4 0 "X");
  assert_equal (Printf.sprintf "%s:0:1: X" path) (render path 0 0 "X");
  Sys.remove path

let test_read_line_missing_and_dir _ =
  (* A missing file renders the single basic line, never raises. *)
  let missing = Filename.concat tmp (unique "reg-error-no-such-file") in
  assert_equal (missing ^ ":3:1: X") (render missing 3 0 "X");
  (* A directory: open succeeds, the read fails — still the single
     basic line, never a raise. *)
  assert_equal (tmp ^ ":3:1: X") (render tmp 3 0 "X")

(* ---- fd neutrality (ERROR-1/2/3) ---- *)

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

let test_no_fd_leak_on_unreadable _ =
  skip_if (not have_dev_fd) "/dev/fd is unavailable on this platform";
  Gc.full_major ();
  let before = count_fds () in
  for _ = 1 to 25 do
    ignore (no_raise (fun () -> render tmp 3 0 "X") ())
  done;
  for _ = 1 to 10 do
    ignore
      (no_raise
         (fun () ->
           Cabol_parser.Parse.parse_file (Filename.concat tmp "."))
         ())
  done;
  for _ = 1 to 10 do
    ignore
      (no_raise
         (fun () ->
           Cabol_parser.Parse.parse_file_raw (Filename.concat tmp "."))
         ())
  done;
  let after = count_fds () in
  assert_bool
    (Printf.sprintf "fd leak: %d fds before, %d after" before after)
    (after <= before)

(* ---- ERROR-2: parse_file contract ---- *)

let test_parse_file_missing _ =
  let err =
    error_of
      (no_raise Cabol_parser.Parse.parse_file
         (Filename.concat tmp (unique "reg-error-no-such-file")))
  in
  assert_equal ~printer:(fun o ->
      match o with Some s -> s | None -> "<none>")
    (Some "CABOL-FILE-ERROR") err.Cabol_parser.Parse.diagnostic_code

let test_parse_file_directory _ =
  (* open_in succeeds on a directory; the sized read fails — an [Error],
     never a raise, and (see fd test) no leaked descriptor. *)
  let err =
    error_of (no_raise Cabol_parser.Parse.parse_file tmp)
  in
  assert_equal (Some "CABOL-FILE-ERROR") err.Cabol_parser.Parse.diagnostic_code

let test_parse_file_garbage _ =
  let path = write_file (unique "reg-error-garbage") "HELLO WORLD @@@\n" in
  let result = no_raise Cabol_parser.Parse.parse_file path in
  assert_bool "garbage must parse to Error" (is_error result);
  Sys.remove path

let test_parse_file_valid _ =
  let path = write_file (unique "reg-error-tiny") tiny_program in
  (match no_raise Cabol_parser.Parse.parse_file path with
  | Cabol_parser.Parse.Ok _ -> ()
  | Cabol_parser.Parse.Error e ->
      assert_failure ("valid file parsed to Error: " ^ e.Cabol_parser.Parse.message));
  Sys.remove path

(* ---- ERROR-3: parse_file_raw ---- *)

let test_parse_file_raw_missing _ =
  let err =
    error_of
      (no_raise Cabol_parser.Parse.parse_file_raw
         (Filename.concat tmp (unique "reg-error-no-such-file")))
  in
  assert_equal (Some "CABOL-FILE-ERROR") err.Cabol_parser.Parse.diagnostic_code

let test_parse_file_raw_directory _ =
  let result = no_raise Cabol_parser.Parse.parse_file_raw tmp in
  assert_bool "directory must parse to Error" (is_error result)

let test_parse_file_raw_valid _ =
  let path = write_file (unique "reg-error-tiny-raw") tiny_program in
  (match no_raise Cabol_parser.Parse.parse_file_raw path with
  | Cabol_parser.Parse.Ok _ -> ()
  | Cabol_parser.Parse.Error e ->
      assert_failure ("valid file parsed to Error: " ^ e.Cabol_parser.Parse.message));
  Sys.remove path

let suite =
  "ERROR channel safety"
  >::: [
        "renderer serves the requested line and falls back past the edges"
        >:: test_read_line_basic;
        "renderer on missing file and directory is one line, never raises"
        >:: test_read_line_missing_and_dir;
        "unreadable reads leak no file descriptors"
        >:: test_no_fd_leak_on_unreadable;
        "parse_file on a missing file is CABOL-FILE-ERROR"
        >:: test_parse_file_missing;
        "parse_file on a directory is Error, never raises"
        >:: test_parse_file_directory;
        "parse_file on garbage is Error, never raises"
        >:: test_parse_file_garbage;
        "parse_file still parses a valid file"
        >:: test_parse_file_valid;
        "parse_file_raw on a missing file is CABOL-FILE-ERROR"
        >:: test_parse_file_raw_missing;
        "parse_file_raw on a directory is Error, never raises"
        >:: test_parse_file_raw_directory;
        "parse_file_raw still parses a valid file"
        >:: test_parse_file_raw_valid;
      ]

let () = run_test_tt_main suite
