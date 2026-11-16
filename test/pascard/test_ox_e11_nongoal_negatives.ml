(** OX-E11 — PasCard general-purpose non-goal negatives.

    FAM-1 retirement (lane 88 r9) + precise-error rule (lane 88 r10
    item 4): the canonical v2 surface is retired, so canonical-shaped
    WELL-FORMED sources retire at the product route with located 1:1
    [PASC-SURFACE-RETIRED] naming the canonical v2 surface and the locked
    form, and no artifact. Non-goal sources parse nowhere, so every leg —
    including the product route ([Pascard.compile_source],
    [Pascard.compile_file], [pascard check], [pascard compile
    --source-map]) — reports the precise located [PASC-E24xx]: pointers,
    [file of], [type … = object|class], exception/[raise], and direct
    unrestricted recursion fail with one located [PASC-E24xx] through the
    internal [Surface_bridge.of_v2_string], [Canonical_v2.compile_source],
    [Canonical_v2.compile_file], the V1 host, and the product route alike.
    Multiple hits report the earliest source span (bridge leg).
    Adjacent accepted Wirth (V1) fixtures cover each lexical neighborhood;
    exact-word binders/callees prove syntax-context detection. Canonical
    accept-neighborhoods still bridge-accept through the internals and
    (parsing on the retired route) retire at the product route. *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module V2 = Cabol_pascard.Canonical_v2
module Smoke = Cabol_pascard.Pascard
module Pascard = Cabol_pascard.Pascard
module S = Cabol_pascard.Surface_ast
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

let sample_pkh = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

type expect = {
  code : string;
  line : int;
  column : int;
  filename : string;
}

let loc_token expect =
  Printf.sprintf "%s:%d:%d:" expect.filename expect.line expect.column

let with_temp_source ~prefix source f =
  let path = Filename.temp_file prefix ".pascard" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  Fun.protect ~finally:(fun () -> try Sys.remove path with _ -> ()) (fun () ->
      f path)

let assert_bridge_reject ~msg expect source =
  match B.of_v2_string ~filename:expect.filename source with
  | Ok _ -> assert_failure (msg ^ ": expected Surface_bridge rejection")
  | Error (B.Diagnostics [ d ]) ->
      assert_equal ~msg:(msg ^ ": bridge code") ~printer:(fun s -> s) expect.code
        d.S.code;
      assert_equal ~msg:(msg ^ ": bridge filename") ~printer:(fun s -> s)
        expect.filename d.S.primary.filename;
      assert_equal ~msg:(msg ^ ": bridge line") ~printer:string_of_int expect.line
        d.S.primary.start_pos.line;
      assert_equal ~msg:(msg ^ ": bridge column") ~printer:string_of_int
        expect.column d.S.primary.start_pos.column
  | Error (B.Diagnostics ds) ->
      assert_failure
        (msg ^ ": expected exactly one diagnostic, got "
       ^ string_of_int (List.length ds))
  | Error e ->
      assert_failure (msg ^ ": unexpected bridge error " ^ B.error_to_string e)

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

let assert_canonical_reject ~msg expect source =
  let outcome = V2.compile_source ~filename:expect.filename source in
  assert_compile_reject ~msg ~route:"Canonical_v2.compile_source" expect
    outcome

let retire_code = "PASC-SURFACE-RETIRED"

(** FAM-1 retirement pin for a product-route outcome: no artifact, carries
    [PASC-SURFACE-RETIRED] located at [filename]:1:1 naming [route_label]
    and the locked form. Canonical-shaped sources name the canonical v2
    surface; non-goal inputs belong to no route and name the nongoal
    surface. *)
let assert_outcome_retired ~msg ~route ~filename ~route_label
    (outcome : Compile.compile_outcome) =
  assert_bool (msg ^ ": " ^ route ^ " no artifacts") (outcome.artifacts = None);
  assert_bool
    (msg ^ ": " ^ route ^ " has error")
    (D.has_error outcome.diagnostics);
  match
    List.find_opt (fun d -> d.D.code = retire_code) outcome.diagnostics
  with
  | None -> assert_failure (msg ^ ": " ^ route ^ " missing " ^ retire_code)
  | Some d -> (
      (match d.D.primary with
      | None ->
          assert_failure (msg ^ ": " ^ route ^ " retire diagnostic unlocated")
      | Some loc ->
          assert_equal ~msg:(msg ^ ": " ^ route ^ " retire line")
            ~printer:string_of_int 1 loc.D.line_start;
          assert_equal ~msg:(msg ^ ": " ^ route ^ " retire column")
            ~printer:string_of_int 1 loc.D.col_start;
          assert_bool (msg ^ ": " ^ route ^ " retire filename")
            (String.equal loc.D.filename filename));
      assert_bool (msg ^ ": " ^ route ^ " names " ^ route_label)
        (contains ~sub:route_label d.D.message);
      assert_bool (msg ^ ": " ^ route ^ " names the locked form")
        (contains ~sub:"locked surface" d.D.message))

let assert_smoke_retired ~msg ~route_label source =
  (* Smoke's public [compile_source] stamps locations as [<input>]. *)
  assert_outcome_retired ~msg ~route:"Smoke.compile_source" ~filename:"<input>"
    ~route_label (Smoke.compile_source source)

let assert_v1_source_reject ~msg expect source =
  let expect = { expect with filename = "<input>" } in
  assert_compile_reject ~msg ~route:"host Parse.of_string" expect
    (compile_host source)

(** Located [compile_file] routes on a fresh temp path: the internal
    canonical route and the public route keep the same precise E24xx pin
    (r10 item 4: the source parses nowhere, so nothing retires). *)
let assert_compile_file_reject ~msg expect ~route_label:_ source =
  with_temp_source ~prefix:"ox_e11_lib_" source (fun path ->
      let expect = { expect with filename = path } in
      assert_compile_reject ~msg ~route:"Canonical_v2.compile_file" expect
        (V2.compile_file path);
      assert_compile_reject ~msg ~route:"Pascard.compile_file" expect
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

let assert_cli_check_reject ~msg expect source =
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

(** Product-route expectation for a source that parses nowhere (r10
    item 4): the product route reports the same precise located
    exclusion diagnostic as the internal legs (Smoke stamps [<input>];
    the file/CLI legs name the temp path). No retirement: the source
    never parsed on a retired older route. *)
let assert_smoke_reject ~msg expect source =
  let expect = { expect with filename = "<input>" } in
  assert_compile_reject ~msg ~route:"Smoke.compile_source" expect
    (Smoke.compile_source source)

let assert_reject_all_routes ~msg expect source =
  (* Non-goal inputs belong to no route and parse nowhere: every leg,
     including the product route and the CLI, reports the precise
     located exclusion diagnostic. *)
  assert_bridge_reject ~msg expect source;
  assert_canonical_reject ~msg expect source;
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
  let joined =
    match B.of_v2_string ~filename:"ox-e11-boundary.pascard" source with
    | Ok _ -> ""
    | Error (B.Diagnostics ds) ->
        String.concat "\n" (List.map S.diagnostic_to_string ds)
    | Error e -> B.error_to_string e
  in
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
  let text = joined ^ "\n" ^ smoke_text ^ "\n" ^ file_text in
  List.iter
    (fun code ->
      assert_bool (msg ^ ": must not classify " ^ code)
        (not (contains ~sub:code text)))
    codes

type accept_surface = Canonical_v2 | Wirth_v1

(** Public library accept. [Canonical_v2] uses bridge + internal canonical
    compile routes; the public [Smoke]/[Pascard] routes retire
    canonical-shaped sources (FAM-1). [Wirth_v1] uses the accepted
    Menhir/[function combine…] surface via V1 [compile_source]/[compile_file].
    Both exercise located [compile_file]. *)
let assert_library_accept ?(surface = Canonical_v2) ~msg source =
  match surface with
  | Canonical_v2 ->
      (match B.of_v2_string ~filename:"ox-e11-ok.pascard" source with
       | Ok _ -> ()
       | Error e ->
           assert_failure
             (msg ^ ": bridge reject " ^ B.error_to_string e));
      (* FAM-1 retirement: the public routes retire instead of accepting.
         Well-formed canonical neighborhoods name the canonical v2
         surface. *)
      assert_smoke_retired ~msg ~route_label:"canonical v2 surface is retired"
        source;
      assert_outcome_accept ~msg ~route:"Canonical_v2.compile_source"
        (V2.compile_source ~filename:"ox-e11-ok.pascard" source);
      with_temp_source ~prefix:"ox_e11_ok_" source (fun path ->
          assert_outcome_retired ~msg ~route:"Pascard.compile_file"
            ~filename:path ~route_label:"canonical v2 surface is retired"
            (Pascard.compile_file path);
          assert_outcome_accept ~msg ~route:"Canonical_v2.compile_file"
            (V2.compile_file path))
  | Wirth_v1 ->
      assert_outcome_accept ~msg ~route:"host Parse.of_string"
        (compile_host source);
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
  assert_library_accept ~surface:Wirth_v1
    ~msg:"Wirth record/schema (not pointer ^)" source

let test_wirth_adjacent_file_neighborhood _ =
  let source = wrap_v1 "require-eq 1 1\naccept\n" in
  assert_library_accept ~surface:Wirth_v1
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
  assert_library_accept ~surface:Wirth_v1
    ~msg:"Wirth variant (not object/class)" source

let test_wirth_adjacent_raise_neighborhood _ =
  let source = wrap_v1 "reject closed\n" in
  assert_library_accept ~surface:Wirth_v1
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
  assert_library_accept ~surface:Wirth_v1
    ~msg:"Wirth nonrecursive combine neighborhood" source

let test_adjacent_set_type _ =
  let source =
    wrap
      (String.concat "\n"
         [ "type AuthorizerSet = set of PaymentKeyHash max 3;";
           "const Authorizers: AuthorizerSet = set(\"" ^ sample_pkh ^ "\");";
           "begin";
           "require Context.Tx.SignedBy(\"" ^ sample_pkh ^ "\");";
           "accept";
           "" ])
  in
  assert_library_accept ~msg:"V2 set-of neighborhood (not file of)" source

let test_adjacent_require_reject _ =
  let source =
    wrap
      (String.concat "\n"
         [ "begin";
           "require Context.Tx.SignedBy(\"" ^ sample_pkh ^ "\");";
           "accept";
           "" ])
  in
  assert_library_accept ~msg:"V2 require/accept (not raise/exception)" source

let test_adjacent_action_type _ =
  let source =
    wrap
      (String.concat "\n"
         [ "type Act = (Claim, Cancel);"; "begin"; "accept"; "" ])
  in
  assert_library_accept ~msg:"V2 action type (not object/class)" source

(* Exact words as ordinary binders / callees — not prefix-only.
   FAM-2 (user decision 2026-11-03): the words are declared consts spelling
   the file's sample key, so the cells still prove the words lex as usable
   identifiers rather than keywords. *)
let const_of word =
  Printf.sprintf "const %s: PaymentKeyHash = \"%s\";" word sample_pkh

let test_exact_object_as_callee_arg _ =
  let source =
    wrap
      (const_of "object"
      ^ "\nbegin\nrequire Context.Tx.SignedBy(object);\naccept\n")
  in
  assert_library_accept ~msg:"SignedBy(object) exact binder" source;
  assert_not_codes ~msg:"SignedBy(object)" ~codes:[ "PASC-E2403" ] source

let test_exact_class_as_callee_arg _ =
  let source =
    wrap
      (const_of "class"
      ^ "\nbegin\nrequire Context.Tx.SignedBy(class);\naccept\n")
  in
  assert_library_accept ~msg:"SignedBy(class) exact binder" source;
  assert_not_codes ~msg:"SignedBy(class)" ~codes:[ "PASC-E2403" ] source

let test_exact_raise_as_callee_arg _ =
  let source =
    wrap
      (const_of "raise"
      ^ "\nbegin\nrequire Context.Tx.SignedBy(raise);\naccept\n")
  in
  assert_library_accept ~msg:"SignedBy(raise) exact binder" source;
  assert_not_codes ~msg:"SignedBy(raise)" ~codes:[ "PASC-E2404" ] source

let test_exact_exception_as_callee_arg _ =
  let source =
    wrap
      (const_of "exception"
      ^ "\nbegin\nrequire Context.Tx.SignedBy(exception);\naccept\n")
  in
  assert_library_accept ~msg:"SignedBy(exception) exact binder" source;
  assert_not_codes ~msg:"SignedBy(exception)" ~codes:[ "PASC-E2404" ] source

let test_exact_object_as_type_binder _ =
  let source =
    wrap
      (String.concat "\n"
         [ "type object = set of PaymentKeyHash max 3;";
           "const Keys: object = set(\"" ^ sample_pkh ^ "\");";
           "begin";
           "require Context.Tx.SignedBy(\"" ^ sample_pkh ^ "\");";
           "accept";
           "" ])
  in
  assert_library_accept ~msg:"type object = set … binder" source;
  assert_not_codes ~msg:"type object binder" ~codes:[ "PASC-E2403" ] source

let test_exact_raise_as_type_binder _ =
  let source =
    wrap
      (String.concat "\n"
         [ "type raise = set of PaymentKeyHash max 3;";
           "const Keys: raise = set(\"" ^ sample_pkh ^ "\");";
           "begin";
           "require Context.Tx.SignedBy(\"" ^ sample_pkh ^ "\");";
           "accept";
           "" ])
  in
  assert_library_accept ~msg:"type raise = set … binder" source;
  assert_not_codes ~msg:"type raise binder" ~codes:[ "PASC-E2404" ] source

let test_exact_exception_as_type_binder _ =
  let source =
    wrap
      (String.concat "\n"
         [ "type exception = set of PaymentKeyHash max 3;";
           "const Keys: exception = set(\"" ^ sample_pkh ^ "\");";
           "begin";
           "require Context.Tx.SignedBy(\"" ^ sample_pkh ^ "\");";
           "accept";
           "" ])
  in
  assert_library_accept ~msg:"type exception = set … binder" source;
  assert_not_codes ~msg:"type exception binder" ~codes:[ "PASC-E2404" ] source

let test_exact_class_as_type_binder _ =
  let source =
    wrap
      (String.concat "\n"
         [ "type class = set of PaymentKeyHash max 3;";
           "const Keys: class = set(\"" ^ sample_pkh ^ "\");";
           "begin";
           "require Context.Tx.SignedBy(\"" ^ sample_pkh ^ "\");";
           "accept";
           "" ])
  in
  assert_library_accept ~msg:"type class = set … binder" source;
  assert_not_codes ~msg:"type class binder" ~codes:[ "PASC-E2403" ] source

let test_exact_words_as_set_elements _ =
  let source =
    wrap
      (String.concat "\n"
         [ "type S = set of PaymentKeyHash max 4;";
           const_of "object";
           const_of "class";
           const_of "raise";
           const_of "exception";
           "const C: S = set(object, class, raise, exception);";
           "begin";
           "accept";
           "" ])
  in
  assert_library_accept ~msg:"set(object, class, raise, exception)" source;
  assert_not_codes ~msg:"set elements"
    ~codes:[ "PASC-E2403"; "PASC-E2404" ]
    source

(** Prefix-only names are not a substitute for exact-word positives. *)
let test_prefix_alone_not_sufficient_boundary _ =
  let source =
    wrap
      (String.concat "\n"
         [ "type S = set of PaymentKeyHash max 4;";
           const_of "objectid";
           const_of "classname";
           const_of "raised";
           const_of "exceptional";
           "const C: S = set(objectid, classname, raised, exceptional);";
           "begin";
           "accept";
           "" ])
  in
  assert_library_accept ~msg:"prefix identifiers compile" source;
  assert_not_codes ~msg:"prefixes"
    ~codes:[ "PASC-E2403"; "PASC-E2404" ]
    source

(** Non-recursive Wirth [function] later called from main: accepted, not E2405. *)
let test_nonrecursive_later_call_not_e2405 _ =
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
  assert_library_accept ~surface:Wirth_v1
    ~msg:"function combine(left, right) = left + right; + main call" source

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
         "wirth_adjacent_nonrecursive" >:: test_wirth_adjacent_nonrecursive_routine;
         "adjacent_set_type" >:: test_adjacent_set_type;
         "adjacent_require_reject" >:: test_adjacent_require_reject;
         "adjacent_action_type" >:: test_adjacent_action_type;
         "exact_object_callee" >:: test_exact_object_as_callee_arg;
         "exact_class_callee" >:: test_exact_class_as_callee_arg;
         "exact_raise_callee" >:: test_exact_raise_as_callee_arg;
         "exact_exception_callee" >:: test_exact_exception_as_callee_arg;
         "exact_object_type_binder" >:: test_exact_object_as_type_binder;
         "exact_class_type_binder" >:: test_exact_class_as_type_binder;
         "exact_raise_type_binder" >:: test_exact_raise_as_type_binder;
         "exact_exception_type_binder" >:: test_exact_exception_as_type_binder;
         "exact_words_set_elements" >:: test_exact_words_as_set_elements;
         "prefix_not_boundary_proof" >:: test_prefix_alone_not_sufficient_boundary;
         "nonrecursive_later_call" >:: test_nonrecursive_later_call_not_e2405 ]

let () = run_test_tt_main suite
