(** OX-E11 — PasCard general-purpose non-goal negatives.

    FAM-1 retirement ARMED (lane 88 r22, ADDENDUM 12(3)(7)): only the
    locked surface ships at the product route. Precise-error rule for the
    surviving internal leg: non-goal sources parse nowhere, so the V1
    host leg still reports the precise located [PASC-E24xx]: pointers,
    [file of], [type … = object|class], exception/[raise], and direct
    unrestricted recursion fail with one located [PASC-E24xx] there.
    Every product-route leg ([Pascard.compile_source],
    [Pascard.compile_file], [pascard check], [pascard compile
    --source-map]) instead refuses with the single located
    [PASC-SURFACE-RETIRED] (1:1-1:2) and no artifact.
    Multiple hits report the earliest source span (V1 host leg).
    Adjacent accepted Wirth (V1) fixtures cover each lexical neighborhood.
    Lane 88 r22 pass-2: the bridge ([Surface_bridge.of_v2_string]) and
    internal ([Canonical_v2.compile_source], [Canonical_v2.compile_file])
    legs went with the retired route, with the canonical accept-neighborhood
    and exact-word boundary tests (their verdicts exist only via the
    retired classifier; see the pass-2 report for the GAP note). *)

open OUnit2

module Smoke = Cabol_pascard.Pascard
module Pascard = Cabol_pascard.Pascard
module D = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile

let compile_host source = Pascard_legacy_regression.Pascard_legacy.compile_source_v1 source

let contains ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i = i + m <= n && (String.sub s i m = sub || scan (i + 1)) in
  m = 0 || scan 0

let count_sub ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i acc =
    if i + m > n then acc
    else if String.sub s i m = sub then scan (i + 1) (acc + 1)
    else scan (i + 1) acc
  in
  if m = 0 then 0 else scan 0 0

(** Prefer the Dune-injected CLI path. Source-root discovery runs only when
    [PASCARD_OX_E11_CLI] is absent — so an absolute injected CLI works without
    a [.git] checkout. Fallback walks for [dune-project] + [.git] (not
    [_build/default], which copies [dune-project] alone). *)
let find_project_root () =
  let rec search dir =
    let dune_project = Filename.concat dir "dune-project" in
    let git_dir = Filename.concat dir ".git" in
    if Sys.file_exists dune_project && Sys.file_exists git_dir then dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then
        failwith
          "ox_e11 test: could not find source root (dune-project + .git); set \
           PASCARD_OX_E11_CLI"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let cli_path =
  match Sys.getenv_opt "PASCARD_OX_E11_CLI" with
  | Some path -> path
  | None ->
      Filename.concat (find_project_root ())
        "_build/default/src/pascard/pascard_main.exe"

let require_cli () =
  assert_bool
    ("pascard CLI missing at " ^ cli_path
   ^ " (build src/pascard/pascard_main.exe or set PASCARD_OX_E11_CLI)")
    (Sys.file_exists cli_path)

(** Canonical V2-shaped wrapper ([params Context]). *)
let wrap body =
  String.concat "\n" [ "program OxE11;"; "params Context"; body; "end."; "" ]

(** Accepted Wirth / Menhir line-oriented wrapper (no program semicolon). *)
let wrap_v1 body =
  String.concat "\n"
    [ "program OxE11"; "params ctx"; "purpose spending"; body; "" ]

type expect = {
  code : string;
  line : int;
  column : int;
  filename : string;
}

let loc_token expect =
  Printf.sprintf "%s:%d:%d:" expect.filename expect.line expect.column

(** Lane 88 r22: the product route compiles ONLY locked-surface sources;
    every other source refuses with ONE located [PASC-SURFACE-RETIRED]
    (primary 1:1-1:2) and no artifact. *)
let retire_code = "PASC-SURFACE-RETIRED"

let retire_expect ~filename = { code = retire_code; line = 1; column = 1; filename }

let with_temp_source ~prefix source f =
  let path = Filename.temp_file prefix ".pascard" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  Fun.protect ~finally:(fun () -> try Sys.remove path with _ -> ()) (fun () ->
      f path)

let assert_compile_reject ~msg ~route expect
    (outcome : Compile.compile_outcome) =
  assert_bool (msg ^ ": " ^ route ^ " no artifacts") (outcome.artifacts = None);
  let errors =
    List.filter (fun d -> d.D.severity = D.Error) outcome.diagnostics
  in
  assert_equal ~msg:(msg ^ ": " ^ route ^ " exactly one error")
    ~printer:string_of_int 1 (List.length errors);
  let text = D.to_string (List.hd errors) in
  assert_equal ~msg:(msg ^ ": " ^ route ^ " single code occurrence")
    ~printer:string_of_int 1 (count_sub ~sub:expect.code text);
  assert_bool
    (msg ^ ": " ^ route ^ " located " ^ loc_token expect ^ " in " ^ text)
    (contains ~sub:(loc_token expect) text)

(** Lane 88 r22: the V1 host is an internal/teaching route and keeps the
    precise E24xx for sources that parse nowhere. *)
let assert_v1_source_reject ~msg expect source =
  let expect = { expect with filename = "<input>" } in
  assert_compile_reject ~msg ~route:"host Parse.of_string" expect
    (compile_host source)

(** Located [compile_file] on a fresh temp path: the public product route
    retires (lane 88 r22: single located [PASC-SURFACE-RETIRED] at 1:1, no
    artifact). The internal canonical leg went with the retired route. *)
let assert_compile_file_reject ~msg _expect ~route_label:_ source =
  with_temp_source ~prefix:"ox_e11_lib_" source (fun path ->
      assert_compile_reject ~msg ~route:"Pascard.compile_file"
        (retire_expect ~filename:path)
        (Pascard.compile_file path))

type cli_result = { status : int; stdout : string; stderr : string }

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let run_cli ~command ~source ?(extra = "") () =
  let path = Filename.temp_file "ox_e11_" ".pascard" in
  let out_path = Filename.temp_file "ox_e11_out" ".txt" in
  let err_path = Filename.temp_file "ox_e11_err" ".txt" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  let status =
    Sys.command
      (Printf.sprintf "%s %s %s%s >%s 2>%s" (Filename.quote cli_path) command
         (Filename.quote path)
         (if extra = "" then "" else " " ^ extra)
         (Filename.quote out_path) (Filename.quote err_path))
  in
  let result =
    { status; stdout = read_text out_path; stderr = read_text err_path }
  in
  ( path,
    result,
    fun () ->
      List.iter (fun p -> try Sys.remove p with _ -> ())
        [ path; out_path; err_path ] )

(** Lane 88 r22: the CLI is the product route — a non-locked source
    refuses with the single located [PASC-SURFACE-RETIRED] at 1:1. *)
let assert_cli_check_reject ~msg expect source =
  let expect = { expect with code = retire_code; line = 1; column = 1 } in
  require_cli ();
  let path, result, cleanup = run_cli ~command:"check" ~source () in
  Fun.protect ~finally:cleanup (fun () ->
      assert_bool (msg ^ ": check nonzero exit") (result.status <> 0);
      assert_bool (msg ^ ": check empty stdout") (String.trim result.stdout = "");
      assert_equal ~msg:(msg ^ ": check single code") ~printer:string_of_int 1
        (count_sub ~sub:expect.code result.stderr);
      assert_bool (msg ^ ": check names path") (contains ~sub:path result.stderr);
      assert_bool (msg ^ ": check line:column")
        (contains
           ~sub:(Printf.sprintf ":%d:%d:" expect.line expect.column)
           result.stderr))

let assert_no_artifacts ~msg paths =
  List.iter
    (fun path ->
      assert_bool (msg ^ ": no artifact " ^ path) (not (Sys.file_exists path)))
    paths

(** CLI [compile -o … --source-map]: one located code on stderr, exact temp
    path + line:column, and neither the UPLC nor its [.map] may remain. *)
let assert_cli_compile_no_artifact ~msg expect source =
  let expect = { expect with code = retire_code; line = 1; column = 1 } in
  require_cli ();
  let path = Filename.temp_file "ox_e11_src" ".pascard" in
  let uplc = path ^ ".uplc" in
  let map = uplc ^ ".map" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ path; uplc; map ])
    (fun () ->
      let out_path = Filename.temp_file "ox_e11_cout" ".txt" in
      let err_path = Filename.temp_file "ox_e11_cerr" ".txt" in
      Fun.protect
        ~finally:(fun () ->
          List.iter (fun p -> try Sys.remove p with _ -> ())
            [ out_path; err_path ])
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf
                 "%s compile %s -o %s --source-map >%s 2>%s"
                 (Filename.quote cli_path) (Filename.quote path)
                 (Filename.quote uplc) (Filename.quote out_path)
                 (Filename.quote err_path))
          in
          let stderr = read_text err_path in
          let stdout = read_text out_path in
          assert_bool (msg ^ ": compile nonzero exit") (status <> 0);
          assert_bool (msg ^ ": compile empty stdout") (String.trim stdout = "");
          assert_equal ~msg:(msg ^ ": compile single code") ~printer:string_of_int
            1 (count_sub ~sub:expect.code stderr);
          assert_bool (msg ^ ": compile stderr names temp path")
            (contains ~sub:path stderr);
          assert_bool (msg ^ ": compile stderr line:column")
            (contains
               ~sub:(Printf.sprintf ":%d:%d:" expect.line expect.column)
               stderr);
          assert_no_artifacts ~msg [ uplc; map ]))

(** Product-route expectation (lane 88 r22): a non-locked source retires
    with the single located [PASC-SURFACE-RETIRED] (Smoke stamps
    [<input>]; the file/CLI legs name the temp path) and no artifact —
    same assertion strength as the precise pins, never weaker. *)
let assert_smoke_reject ~msg _expect source =
  assert_compile_reject ~msg ~route:"Smoke.compile_source"
    (retire_expect ~filename:"<input>")
    (Smoke.compile_source source)

let assert_reject_all_routes ~msg expect source =
  (* Non-goal inputs parse nowhere: the V1 host leg reports the precise
     located exclusion diagnostic, while every product-route leg (Smoke,
     public compile_file, CLI check and CLI compile) retires with the
     single located [PASC-SURFACE-RETIRED]. The bridge and internal
     canonical legs went with the retired route. *)
  assert_smoke_reject ~msg expect source;
  assert_v1_source_reject ~msg expect source;
  assert_compile_file_reject ~msg expect
    ~route_label:"nongoal surface is retired" source;
  assert_cli_check_reject ~msg expect source;
  assert_cli_compile_no_artifact ~msg expect source

let assert_outcome_accept ~msg ~route (outcome : Compile.compile_outcome) =
  assert_bool (msg ^ ": " ^ route ^ " artifacts")
    (Option.is_some outcome.artifacts);
  assert_bool (msg ^ ": " ^ route ^ " no errors")
    (not (D.has_error outcome.diagnostics));
  let text = String.concat "\n" (List.map D.to_string outcome.diagnostics) in
  assert_bool (msg ^ ": " ^ route ^ " not E2405")
    (not (contains ~sub:"PASC-E2405" text))

let assert_not_codes ~msg ~codes source =
  (* Lane 88 r22 pass-2: the bridge leg went with the retired route; the
     product-route legs below still pin the exclusion. *)
  let smoke = Smoke.compile_source source in
  let smoke_text =
    String.concat "\n" (List.map D.to_string smoke.diagnostics)
  in
  let file_text =
    with_temp_source ~prefix:"ox_e11_boundary_" source (fun path ->
        let outs = [ Pascard.compile_file path ] in
        String.concat "\n"
          (List.concat_map
             (fun (o : Compile.compile_outcome) ->
               List.map D.to_string o.diagnostics)
             outs))
  in
  let text = smoke_text ^ "\n" ^ file_text in
  List.iter
    (fun code ->
      assert_bool (msg ^ ": must not classify " ^ code)
        (not (contains ~sub:code text)))
    codes

(** Accepted Wirth / Menhir line-oriented surface via the V1 host
    [compile_source]/[compile_file]. Lane 88 r22 pass-2: the [Canonical_v2]
    accept branch (bridge + internal canonical legs) went with the retired
    route. *)
let assert_library_accept ~msg source =
  assert_outcome_accept ~msg ~route:"host Parse.of_string" (compile_host source);
  assert_not_codes ~msg:(msg ^ " no E2405") ~codes:[ "PASC-E2405" ] source

(* ------------------------------------------------------------------ *)
(* Five dedicated negatives                                              *)
(* ------------------------------------------------------------------ *)

let neg_pointer = wrap "type P = ^Integer;\nbegin\naccept\n"
let neg_file_of = wrap "type F = file of Integer;\nbegin\naccept\n"
let neg_object = wrap "type T = object;\nbegin\naccept\n"
let neg_class = wrap "type T = class;\nbegin\naccept\n"
let neg_raise = wrap "begin\nraise;\naccept\n"
let neg_exception = wrap "exception E;\nbegin\naccept\n"

let neg_recursion =
  wrap
    "function Fact(n: Integer): Integer;\n\
     begin\n\
     Fact := Fact(n-1)\n\
     end;\n\
     begin\n\
     accept\n"

let test_pointer _ =
  assert_reject_all_routes ~msg:"pointer"
    { code = "PASC-E2401"; line = 3; column = 11; filename = "pointer.pascard" }
    neg_pointer

let test_file_of _ =
  assert_reject_all_routes ~msg:"file-of"
    { code = "PASC-E2402"; line = 3; column = 10; filename = "file-of.pascard" }
    neg_file_of

let test_object _ =
  assert_reject_all_routes ~msg:"object"
    { code = "PASC-E2403"; line = 3; column = 10; filename = "object.pascard" }
    neg_object

let test_class _ =
  assert_reject_all_routes ~msg:"class"
    { code = "PASC-E2403"; line = 3; column = 10; filename = "class.pascard" }
    neg_class

let test_raise _ =
  assert_reject_all_routes ~msg:"raise"
    { code = "PASC-E2404"; line = 4; column = 1; filename = "raise.pascard" }
    neg_raise

let test_exception _ =
  assert_reject_all_routes ~msg:"exception"
    { code = "PASC-E2404"; line = 3; column = 1; filename = "exception.pascard" }
    neg_exception

let test_recursion _ =
  assert_reject_all_routes ~msg:"recursion"
    {
      code = "PASC-E2405";
      line = 5;
      column = 9;
      filename = "recursion.pascard";
    }
    neg_recursion

(* ------------------------------------------------------------------ *)
(* Adjacent accepted neighborhoods                                     *)
(* ------------------------------------------------------------------ *)

(** Acceptance item 4: Wirth/V1 positives for each lexical neighborhood. *)
let test_wirth_adjacent_pointer_neighborhood _ =
  (* Valid typed surface without [^] — record schema + require-eq. *)
  let source =
    wrap_v1
      "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime\n\
       schema VestingLock 1 datum:VestingDatum\n\
       require-eq 0 0\n\
       accept\n"
  in
  assert_library_accept
    ~msg:"Wirth record/schema (not pointer ^)" source

let test_wirth_adjacent_file_neighborhood _ =
  let source = wrap_v1 "require-eq 1 1\naccept\n" in
  assert_library_accept
    ~msg:"Wirth require-eq (not file of)" source

let test_wirth_adjacent_object_neighborhood _ =
  let source =
    wrap_v1
      "type Act variant Claim Refund\n\
       redeemer 0\n\
       case redeemer_tag\n\
       when Claim\n\
       accept\n\
       when Refund\n\
       reject no\n\
       otherwise\n\
       reject bad\n\
       end-case\n"
  in
  assert_library_accept
    ~msg:"Wirth variant (not object/class)" source

let test_wirth_adjacent_raise_neighborhood _ =
  let source = wrap_v1 "reject closed\n" in
  assert_library_accept
    ~msg:"Wirth reject (not raise/exception)" source

let test_wirth_adjacent_nonrecursive_routine _ =
  let source =
    String.concat "\n"
      [ "program OxE11;";
        "params ctx";
        "function combine(left, right) = left + right;";
        "begin";
        "const total = combine(1, 2);";
        "accept";
        "end.";
        "";
      ]
  in
  assert_library_accept
    ~msg:"Wirth nonrecursive combine neighborhood" source

(* Lane 88 r22 pass-2: the Canonical_v2 accept-neighborhood and
   exact-word boundary tests went with the retired classifier route
   (their accept verdicts exist only via bridge + internal canonical
   legs). The Wirth (V1) neighborhood tests above are unchanged. *)

(** Category priority would prefer [file of] over earlier [object]; earliest-span
    policy must still report [PASC-E2403] at the first construct. *)
let test_earliest_hit_object_before_file_of _ =
  let source =
    wrap "type T = object;\ntype F = file of Integer;\nbegin\naccept\n"
  in
  assert_reject_all_routes ~msg:"earliest-hit object before file-of"
    { code = "PASC-E2403"; line = 3; column = 10; filename = "earliest.pascard" }
    source

(** Pointer lexing must not short-circuit: earlier [object] beats later [^]. *)
let test_earliest_hit_object_before_pointer _ =
  let source =
    wrap "type T = object;\ntype P = ^Integer;\nbegin\naccept\n"
  in
  assert_reject_all_routes ~msg:"earliest-hit object before pointer"
    {
      code = "PASC-E2403";
      line = 3;
      column = 10;
      filename = "earliest-ptr.pascard";
    }
    source

let suite =
  "ox_e11_nongoal_negatives"
  >::: [ "pointer" >:: test_pointer;
         "file_of" >:: test_file_of;
         "object" >:: test_object;
         "class" >:: test_class;
         "raise" >:: test_raise;
         "exception" >:: test_exception;
         "recursion" >:: test_recursion;
         "earliest_hit_object_before_file" >:: test_earliest_hit_object_before_file_of;
         "earliest_hit_object_before_pointer"
         >:: test_earliest_hit_object_before_pointer;
         "wirth_adjacent_pointer" >:: test_wirth_adjacent_pointer_neighborhood;
         "wirth_adjacent_file" >:: test_wirth_adjacent_file_neighborhood;
         "wirth_adjacent_object" >:: test_wirth_adjacent_object_neighborhood;
         "wirth_adjacent_raise" >:: test_wirth_adjacent_raise_neighborhood;
         "wirth_adjacent_nonrecursive" >:: test_wirth_adjacent_nonrecursive_routine ]

let () = run_test_tt_main suite
