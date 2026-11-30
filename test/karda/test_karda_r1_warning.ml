(* Karda R1 always-accept warning KARD-W001 (lane 90 r28, ADDENDUM 13(6)).

   An R1 script (no purpose declared, nullary policy, reads no context)
   compiles to [(lam ctx (con unit ()))] and accepts every transaction.
   Every such compile and check carries one located warning [KARD-W001]
   ("this script accepts every transaction (no purpose declared)") at
   the validator header (the [validator] combinator name) on stderr,
   exit 0, with the artifact byte-identical. The CONTROLLER RULING under
   ADDENDUM 15 extends this to purpose-agnostic ([anyValidator])
   scripts whose body accepts unconditionally. Lane 90 r35 (nonblocking N1): a body that only reads the context through pure projections and accepts warns too, decided by artifact semantics (the emitter drops the unused read). (A conditional
   anyValidator body — a [require] over the context, a narrow or cast, a use of the read value — stays
   silent, as do purposeful scripts), and neither does an R1 shape that
   rejects (the gate folds the closed policy exactly, so a warning is
   present exactly where pluc accepts). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module U = Cabol_uplc.Uplc_ast
module M = Ep_karda_purpose
module Purpose = Cabol_kernel.Script_context
module Opt = Cabol_common.Optimization_level

let pluc_path =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let r1_message = "this script accepts every transaction (no purpose declared)"

(* Four-line R1 shape: the [validator] header lands on line 3, column 28. *)
let r1_of_policy policy =
  "imports:`PlutusV3;\n" ^ policy ^ "\n"
  ^ "compiledValidator:PlutusV3.validator[alwaysAccept];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let r1_basic = r1_of_policy "alwaysAccept:{[] 1b};"
let r1_shifted =
  "/ leading comment one\n/ leading comment two\n" ^ r1_basic

(* Accept-everything R1 shapes (each folds to true under the gate), with
   the expected validator-header line (two-line policies shift it). *)
let r1_shapes =
  [
    ("basic", r1_basic, 3);
    ("req-true", r1_of_policy "alwaysAccept:{[] require[\"m\";1b]; 1b};", 3);
    ("cmp", r1_of_policy "alwaysAccept:{[] 1=1};", 3);
    ("helper", r1_of_policy "ok:{[x] x};\nalwaysAccept:{[] ok[1b]};", 4);
    ("bind", r1_of_policy "alwaysAccept:{[] x:1b; x};", 3);
    ("trailing-bind", r1_of_policy "alwaysAccept:{[] x:1b};", 3);
    ("str-eq", r1_of_policy "alwaysAccept:{[] \"a\"=\"a\"};", 3);
    ("add", r1_of_policy "alwaysAccept:{[] 1+2=3};", 3);
    ("helper-req",
      r1_of_policy "ok:{[x] require[\"m\";x]; x};\nalwaysAccept:{[] ok[1b]};", 4);
    ("or", r1_of_policy "alwaysAccept:{[] 0b | 1b};", 3);
    ("or-shortcircuit",
      r1_of_policy "alwaysAccept:{[] 1b | bytes[`at(\"a\";5)]=0};", 3);
    ("in", r1_of_policy "alwaysAccept:{[] \"a\" in [\"a\";\"b\"]};", 3);
    ("slice",
      r1_of_policy "alwaysAccept:{[] bytes[`slice(\"ab\";0;1)]=\"a\"};", 3);
    ("slice-clamped",
      r1_of_policy "alwaysAccept:{[] bytes[`slice(\"ab\";0;5)]=\"ab\"};", 3);
    ("slice-negfrom",
      r1_of_policy "alwaysAccept:{[] bytes[`slice(\"abcdefg\";-2;3)]=\"abcde\"};",
      3);
    ("slice-negfrom-len",
      r1_of_policy
        "alwaysAccept:{[] bytes[`len(bytes[`slice(\"abcdefg\";-2;3)])]=5};",
      3);
    ("sha3",
      r1_of_policy "alwaysAccept:{[] sha3_256[\"a\"]=sha3_256[\"a\"]};", 3);
    ("sha3-len",
      r1_of_policy "alwaysAccept:{[] bytes[`len(sha3_256[\"abc\"])]=32};",
      3);
    ("at", r1_of_policy "alwaysAccept:{[] bytes[`at(\"ab\";1)]=98};", 3);
    ("count", r1_of_policy "alwaysAccept:{[] count[[\"a\";\"b\"]]=2};", 3);
    ("first", r1_of_policy "alwaysAccept:{[] first[[\"a\";\"b\"]]=\"a\"};", 3);
    ("len", r1_of_policy "alwaysAccept:{[] bytes[`len(\"ab\")]=2};", 3);
    ("concat",
      r1_of_policy "alwaysAccept:{[] bytes[`concat(\"a\";\"b\")]=\"ab\"};", 3);
    ("intview", r1_of_policy "alwaysAccept:{[] bytes[`int(\"a\")]=97};", 3);
    ("sha", r1_of_policy "alwaysAccept:{[] sha256[\"a\"]=sha256[\"a\"]};", 3);
    ("vec-sum",
      r1_of_policy
        "alwaysAccept:{[] v:[\"a\"] in [\"a\";\"b\"]; n:+/int[v]; n=1};", 3);
    ("vec-all",
      r1_of_policy "alwaysAccept:{[] v:[\"a\";\"b\"] in [\"a\";\"b\"]; &/v};", 3);
    ("lamval", r1_of_policy "ok:{[x] x};\nalwaysAccept:{[] f:ok; f[1b]};", 4);
    ("proj",
      r1_of_policy "ok2:{[x;y] x};\nalwaysAccept:{[] f:ok2[1b;]; f[0b]};", 4);
    ("typeref",
      "imports:`PlutusV3`VestingDatumV1;\nuseType:{[t] 1b};\n\
       alwaysAccept:{[] useType[VestingDatumV1.VestingDatum]};\n\
       compiledValidator:PlutusV3.validator[alwaysAccept];\n\
       PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n",
      4);
  ]

(* R1 shapes that reject: no warning, pluc rejects. *)
let r1_reject_shapes =
  [
    ("const-false", r1_of_policy "alwaysAccept:{[] 0b};");
    ("req-false", r1_of_policy "alwaysAccept:{[] require[\"m\";0b]; 1b};");
    ("str-ne", r1_of_policy "alwaysAccept:{[] \"a\"=\"b\"};");
    ("sha-ne", r1_of_policy "alwaysAccept:{[] sha256[\"a\"]=sha256[\"b\"]};");
    ("count-ne", r1_of_policy "alwaysAccept:{[] count[[\"a\"]]=2};");
    ("in-miss", r1_of_policy "alwaysAccept:{[] \"z\" in [\"a\"]};");
    ("len-ne", r1_of_policy "alwaysAccept:{[] bytes[`len(\"ab\")]=3};");
    ("final-false", r1_of_policy "alwaysAccept:{[] require[\"m\";1b]; 0b};");
    ("at-oob", r1_of_policy "alwaysAccept:{[] bytes[`at(\"ab\";5)]=0};");
    ("and-false",
      r1_of_policy "alwaysAccept:{[] 0b & bytes[`at(\"a\";5)]=0};");
    ("slice-neg-ne",
      r1_of_policy "alwaysAccept:{[] bytes[`slice(\"abcdefg\";-2;3)]=\"abc\"};");
    ("slice-neglen-empty-ne",
      r1_of_policy "alwaysAccept:{[] bytes[`slice(\"abcdefg\";2;-1)]=\"x\"};");
    ("sha3-ne",
      r1_of_policy "alwaysAccept:{[] sha3_256[\"a\"]=sha3_256[\"b\"]};");
    ("sha3-sha-mismatch",
      r1_of_policy "alwaysAccept:{[] sha3_256[\"a\"]=sha256[\"a\"]};");
  ]

let r2_triv =
  "imports:`PlutusV3;\np:{[ctx] 1b};\n\
   compiledValidator:PlutusV3.anyValidator[p];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let r2_timelock =
  "imports:`PlutusV3;\n" ^ "timeLock:{[ctx]\n"
  ^ "  require[\"too early\";ctx[`tx;`validity;`from]>=1790000000];\n" ^ "  1b\n"
  ^ " };\ncompiledValidator:PlutusV3.anyValidator[timeLock];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let r2_read =
  "imports:`PlutusV3;\np:{[ctx]\n  x: ctx`redeemer;\n  1b\n };\n\
   compiledValidator:PlutusV3.anyValidator[p];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let r2_read_used =
  "imports:`PlutusV3;\np:{[ctx]\n  x: ctx`redeemer;\n\
   require[\"m\"; x = 0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa];\n\
   1b\n };\n\
   compiledValidator:PlutusV3.anyValidator[p];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let purposeful =
  "imports:`PlutusV3`VestingDatumV1;\nclaimLogic:{[tx;datum]\n  1b\n };\n\
   compiledValidator:PlutusV3.spendingValidator[\n  VestingDatumV1.VestingDatum;\n  claimLogic\n ];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let compile_ok ?level ~label src =
  let outcome =
    try
      match level with
      | None -> Surface.compile_auto ~path:(label ^ ".karda") src
      | Some l ->
          Surface.compile_auto_with ~requested_optimization:l
            ~path:(label ^ ".karda") src
    with Invalid_argument message ->
      assert_failure (label ^ ": refused: " ^ message)
  in
  assert_bool
    (label ^ ": no Error diagnostics: "
    ^ String.concat "; "
        (List.map Diagnostic.to_string outcome.Compile.diagnostics))
    (not (Diagnostic.has_error outcome.Compile.diagnostics));
  (match outcome.Compile.artifacts with
  | Some _ -> ()
  | None ->
      assert_failure
        (label ^ ": no artifacts: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string outcome.Compile.diagnostics)));
  outcome

let r1_warnings diags =
  List.filter (fun (d : Diagnostic.t) -> String.equal d.Diagnostic.code "KARD-W001") diags

let assert_warns ~label ?(line = 3) ?(col = 28) src =
  let outcome = compile_ok ~label src in
  let warns = r1_warnings outcome.Compile.diagnostics in
  assert_equal ~msg:(label ^ ": exactly one KARD-W001") 1 (List.length warns);
  let w = List.hd warns in
  assert_equal ~msg:(label ^ ": warning message") r1_message w.Diagnostic.message;
  (match w.Diagnostic.primary with
  | None -> assert_failure (label ^ ": warning has no location")
  | Some loc ->
      assert_equal ~msg:(label ^ ": warning line") line loc.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": warning col") col loc.Diagnostic.col_start;
      assert_equal
        ~msg:(label ^ ": exact stderr line")
        (Printf.sprintf "%s:%d:%d: warning: [KARD-W001] %s" (label ^ ".karda")
           line col r1_message)
        (Diagnostic.to_string
           {
             w with
             Diagnostic.primary =
               Some { loc with Diagnostic.filename = label ^ ".karda" };
           }));
  outcome

let assert_silent ~label src =
  let outcome = compile_ok ~label src in
  let warns = r1_warnings outcome.Compile.diagnostics in
  assert_equal ~msg:(label ^ ": no KARD-W001") [] warns;
  outcome

let norm s =
  String.concat ""
    (String.split_on_char ' '
       (String.concat "" (String.split_on_char '\n' (String.trim s))))

let artifacts_of ~label outcome =
  match outcome.Compile.artifacts with
  | Some a -> a
  | None -> assert_failure (label ^ ": no artifacts")

let with_uplc ~label:_ uplc_text f =
  let path = Filename.temp_file "karda_r1_warn_" ".uplc" in
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc uplc_text);
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () -> f path)

let run_pluc ~label uplc_path arg =
  if not (Sys.file_exists pluc_path) then
    skip_if true (label ^ ": pinned pluc missing: " ^ pluc_path);
  let cmd =
    Printf.sprintf "%s %s --arg '%s' >/dev/null 2>&1" pluc_path
      (Filename.quote uplc_path) arg
  in
  Sys.command cmd

let data_arg d =
  Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data d

let spending_ctx =
  lazy
    (M.context_of_purpose
       ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
       ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000) Purpose.Spending)

let minting_ctx = lazy (M.context_of_purpose Purpose.Minting)

let assert_pluc_accept ~label uplc_text arg =
  with_uplc ~label uplc_text (fun path ->
      let rc = run_pluc ~label path arg in
      assert_equal ~msg:(label ^ ": pluc accepts") 0 rc)

let assert_pluc_reject ~label uplc_text arg =
  with_uplc ~label uplc_text (fun path ->
      let rc = run_pluc ~label path arg in
      assert_bool
        (label ^ ": pluc rejects (exit " ^ string_of_int rc ^ ")")
        (rc <> 0))

let test_basic_warns _ =
  let outcome = assert_warns ~label:"r1-basic" r1_basic in
  let arts = artifacts_of ~label:"r1-basic" outcome in
  assert_equal ~msg:"r1-basic artifact is the accept-everything lambda"
    "(program1.1.0(lamctx_0(conunit())))"
    (norm arts.Cabol_backend.Backend_artifacts.uplc_text)

let test_shifted_span _ =
  ignore (assert_warns ~label:"r1-shifted" ~line:5 r1_shifted)

let test_warn_battery _ =
  List.iter
    (fun (name, src, line) ->
      let outcome = assert_warns ~label:("r1-warn-" ^ name) ~line src in
      let arts = artifacts_of ~label:("r1-warn-" ^ name) outcome in
      assert_pluc_accept ~label:("r1-warn-" ^ name)
        arts.Cabol_backend.Backend_artifacts.uplc_text "(con unit ())")
    (List.filter (fun (name, _, _) -> not (String.equal name "basic")) r1_shapes)

let test_reject_battery _ =
  List.iter
    (fun (name, src) ->
      let outcome = assert_silent ~label:("r1-silent-" ^ name) src in
      let arts = artifacts_of ~label:("r1-silent-" ^ name) outcome in
      assert_pluc_reject ~label:("r1-silent-" ^ name)
        arts.Cabol_backend.Backend_artifacts.uplc_text "(con unit ())")
    r1_reject_shapes

let test_r2_unconditional_warns _ =
  (* CONTROLLER RULING under ADDENDUM 15: the purpose-agnostic body
     accepts unconditionally, so it warns exactly like R1 — and pluc
     accepts every well-formed context (the combinator still decodes
     the ScriptInfo first, so a non-data argument is not a context and
     stays rejected). *)
  let outcome = assert_warns ~label:"r2-triv" r2_triv in
  let arts = artifacts_of ~label:"r2-triv" outcome in
  let uplc = arts.Cabol_backend.Backend_artifacts.uplc_text in
  assert_pluc_accept ~label:"r2-triv-spending" uplc
    (data_arg (Lazy.force spending_ctx));
  assert_pluc_accept ~label:"r2-triv-minting" uplc
    (data_arg (Lazy.force minting_ctx))

let test_r2_conditional_silent _ =
  ignore (assert_silent ~label:"r2-timelock" r2_timelock)

let test_r2_read_accept_warns _ =
  (* Lane 90 r35 (nonblocking N1): the body only reads the context and
     accepts, so it warns at the [anyValidator] header (line 6) — and
     pluc accepts every well-formed context, the artifact deciding it. *)
  let outcome = assert_warns ~label:"r2-read" ~line:6 r2_read in
  let arts = artifacts_of ~label:"r2-read" outcome in
  let uplc = arts.Cabol_backend.Backend_artifacts.uplc_text in
  assert_pluc_accept ~label:"r2-read-spending" uplc
    (data_arg (Lazy.force spending_ctx));
  assert_pluc_accept ~label:"r2-read-minting" uplc
    (data_arg (Lazy.force minting_ctx))

let test_r2_read_conditional_silent _ =
  (* The read value reaches a [require]: conditional, so silent. *)
  ignore (assert_silent ~label:"r2-read-used" r2_read_used)

let test_purposeful_silent _ =
  ignore (assert_silent ~label:"purposeful" purposeful)

let test_levels_warn _ =
  List.iter
    (fun (name, level) ->
      let label = "r1-basic-" ^ name in
      let outcome = compile_ok ~level ~label r1_basic in
      let warns = r1_warnings outcome.Compile.diagnostics in
      assert_equal ~msg:(label ^ ": exactly one KARD-W001") 1
        (List.length warns);
      let arts = artifacts_of ~label outcome in
      assert_pluc_accept ~label
        arts.Cabol_backend.Backend_artifacts.uplc_text "(con unit ())")
    [ ("o1", Opt.O1); ("o0", Opt.O0) ]

let test_pluc_contexts _ =
  let outcome = compile_ok ~label:"r1-ctx" r1_basic in
  let arts = artifacts_of ~label:"r1-ctx" outcome in
  let uplc = arts.Cabol_backend.Backend_artifacts.uplc_text in
  assert_pluc_accept ~label:"r1-unit" uplc "(con unit ())";
  assert_pluc_accept ~label:"r1-spending" uplc (data_arg (Lazy.force spending_ctx));
  assert_pluc_accept ~label:"r1-minting" uplc (data_arg (Lazy.force minting_ctx))

let suite =
  "karda-r1-warning"
  >::: [
         "basic-warns" >:: test_basic_warns;
         "shifted-span" >:: test_shifted_span;
         "warn-battery" >:: test_warn_battery;
         "reject-battery" >:: test_reject_battery;
         "r2-unconditional-warns" >:: test_r2_unconditional_warns;
         "r2-conditional-silent" >:: test_r2_conditional_silent;
         "r2-read-accept-warns" >:: test_r2_read_accept_warns;
         "r2-read-conditional-silent" >:: test_r2_read_conditional_silent;
         "purposeful-silent" >:: test_purposeful_silent;
         "levels-warn" >:: test_levels_warn;
         "pluc-contexts" >:: test_pluc_contexts;
       ]

let () = run_test_tt_main suite
