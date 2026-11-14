(* External installed-library client for FL-W2 diagnostic continuation.
   Lives under test/karda/clients (Karda ACL). Built against [cabol.karda]
   after [dune build @install] inside a fresh temp directory by the
   installed-client suite. Pins public Surface/Narrowing/Script_argument
   legacy behavior plus additive Surface.compile_located. *)

module Surface = Cabol_karda.Surface
module Narrowing = Cabol_karda.Narrowing
module Script_argument = Cabol_karda.Script_argument
module Typed = Cabol_karda.Typed
module Compile = Cabol_backend.Compile
module Artifacts = Cabol_backend.Backend_artifacts

(* Exact installed compile_auto type (exception contract preserved).
       R4P1K capability flip (KRD-29): ?params_sidecar joined the type. *)
let (_ :
      ?name:string ->
      ?path:string ->
      ?fc01_specialization:Cabol_karda.Fc01_live.specialization ->
      ?fc05_specialization:Cabol_karda.Fc05_live.specialization ->
      ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
      ?params_sidecar:string * string ->
      string ->
      Compile.compile_outcome) =
  Surface.compile_auto

let (_ :
      ?name:string ->
      ?path:string ->
      ?fc01_specialization:Cabol_karda.Fc01_live.specialization ->
      ?fc05_specialization:Cabol_karda.Fc05_live.specialization ->
      ?residual_mode:Cabol_backend.Backend_artifacts.residual_mode ->
      string ->
      Compile.compile_outcome) =
  Surface.compile_located

let legacy_empty = "karda vector: empty"

let legacy_narrow =
  "KARD-E2601 line 1, column 1-line 1, column 1: a narrowing source must \
   state its Plutus version: `plutus: v3`"

let legacy_sa =
  "KARD-E2501 line 1, column 1-line 1, column 1: a source with a declaration \
   header must state its Plutus version: `plutus: v3`"

let contains_sub ~sub text =
  let n = String.length sub in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = sub || loop (i + 1))
  in
  n = 0 || loop 0

(* FAM-1: source-level routes retire — compile_auto raises Invalid_argument
   carrying KARD-SURFACE-RETIRED plus the shape phrase. *)
let expect_retired_auto ~label ~shape src =
  (try
     ignore (Surface.compile_auto ~path:"client.karda" src);
     prerr_endline ("ox_fl_w2_karda: " ^ label ^ " retired route compiled");
     exit 1
   with Invalid_argument s
     when contains_sub ~sub:"KARD-SURFACE-RETIRED" s
          && contains_sub ~sub:shape s -> ()
      | Invalid_argument s ->
          prerr_endline ("ox_fl_w2_karda: " ^ label ^ " wrong retirement: " ^ s);
          exit 1)

(* FAM-1: compile_located reports the retired route as a located
   KARD-SURFACE-RETIRED diagnostic with no artifacts. *)
let expect_retired_located ~label ~path ~shape src =
  (match Surface.compile_located ~path src with
   | { Compile.artifacts = None; diagnostics = [ d ]; _ }
     when d.code = "KARD-SURFACE-RETIRED"
          && contains_sub ~sub:shape (Cabol_backend.Diagnostic.to_string d) ->
       ()
   | out ->
       prerr_endline
         ("ox_fl_w2_karda: " ^ label ^ " expected one retired diagnostic, got: "
         ^ String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string out.diagnostics));
       exit 1)

let () =
  (* FAM-1: the empty source retires before the legacy vector diagnostic. *)
  expect_retired_auto ~label:"empty" ~shape:"not the locked module form" "";
  (try
     ignore (Surface.compile_auto ~path:"client.karda" "TABLE t\n");
     prerr_endline "ox_fl_w2_karda: compile_auto did not raise";
     exit 1
   with Invalid_argument _ -> ());
  (match Narrowing.split "ctx: ScriptContext\nrequire[\"x\"] 1\n" with
   | Error e ->
       if Typed.string_of_error e <> legacy_narrow then (
         prerr_endline ("ox_fl_w2_karda: narrowing split mismatch: " ^ Typed.string_of_error e);
         exit 1)
   | Ok _ ->
       prerr_endline "ox_fl_w2_karda: narrowing split expected Error";
       exit 1);
  (match
     Script_argument.split
       "purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
   with
   | Error e when Typed.string_of_error e = legacy_sa -> ()
   | Error e ->
       prerr_endline
         ("ox_fl_w2_karda: script_argument mismatch: " ^ Typed.string_of_error e);
       exit 1
   | Ok _ ->
       prerr_endline "ox_fl_w2_karda: script_argument.split expected Error";
       exit 1);
  (* Indented first declaration: native purpose token cols 3–10; legacy 1:1. *)
  let indented_sa =
    "  purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
  in
  (match Script_argument.split indented_sa with
   | Error e when Typed.string_of_error e = legacy_sa -> ()
   | Error e ->
       prerr_endline
         ("ox_fl_w2_karda: indented sa legacy mismatch: " ^ Typed.string_of_error e);
       exit 1
   | Ok _ ->
       prerr_endline "ox_fl_w2_karda: indented sa split expected Error";
       exit 1);
  (* FAM-1: the malformed script-argument source retires before the old
     E2501 missing-version diagnostic runs. *)
  expect_retired_located ~label:"indented-sa" ~path:"sa-indented.karda"
    ~shape:"retired script-argument surface" indented_sa;
  let out = Surface.compile_located ~path:"client.karda" "TABLE t\n" in
  (match out.artifacts with
   | Some _ ->
       prerr_endline "ox_fl_w2_karda: compile_located produced artifact";
       exit 1
   | None -> ());
  (match out.diagnostics with
   | [] ->
       prerr_endline "ox_fl_w2_karda: compile_located missing diagnostics";
       exit 1
   | d :: _ ->
       if d.code <> "KARD-E1008" then (
         prerr_endline ("ox_fl_w2_karda: unexpected code " ^ d.code);
         exit 1));
  (* FAM-1: the residual-vector success path retires on both entries. *)
  let ok_src = "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\n" in
  expect_retired_located ~label:"vector-success" ~path:"ok.karda"
    ~shape:"retired residual-vector route" ok_src;
  expect_retired_auto ~label:"vector-success-auto"
    ~shape:"retired residual-vector route" ok_src;
  (* FAM-1: malformed retired-route headers retire before the old
     Parser/Lowering leg diagnostics run. *)
  expect_retired_located ~label:"narrow-bad-plutus"
    ~path:"narrow-bad-plutus.karda" ~shape:"retired narrowing surface"
    "plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n";
  expect_retired_located ~label:"narrow-bad-plutus-indented"
    ~path:"narrow-bad-plutus-indented.karda" ~shape:"retired narrowing surface"
    "  plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n";
  expect_retired_located ~label:"sa-bad-purpose" ~path:"sa-bad-purpose.karda"
    ~shape:"retired script-argument surface"
    "plutus: v3\npurpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n";
  expect_retired_located ~label:"sa-bad-purpose-indented"
    ~path:"sa-bad-purpose-indented.karda"
    ~shape:"retired script-argument surface"
    "plutus: v3\n  purpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n";
  expect_retired_located ~label:"sa-purpose-after-body-indented"
    ~path:"sa-purpose-after-body-indented.karda"
    ~shape:"retired script-argument surface"
    "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\n\
     signed: \"ben\" in tx`signatories\n  purpose: minting\n\
     require[\"x\"] signed\n";
  expect_retired_located ~label:"sa-missing-purpose-indented"
    ~path:"sa-missing-purpose-indented.karda"
    ~shape:"retired script-argument surface"
    "  plutus: v3\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n";
  expect_retired_located ~label:"narrow-missing-arg-indented"
    ~path:"narrow-missing-arg-indented.karda"
    ~shape:"retired narrowing surface"
    "  plutus: v3\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n";
  expect_retired_located ~label:"narrow-removed-purpose-indented"
    ~path:"narrow-removed-purpose-indented.karda"
    ~shape:"retired narrowing surface"
    "plutus: v3\n  purpose: spending\nctx: ScriptContext\n\
     s: Spending $ ctx`script\nrequire[\"x\"] \"ben\" in ctx`tx`signatories\n";
  (* FAM-1: the MODE-conflict vector source retires before the old E2470
     leg diagnostic runs, on both entries. *)
  let mode_src = "  MODE RESIDUAL\nASSERT \"ben\" IN SIGNERS\n" in
  (try
     ignore
       (Surface.compile_auto ~path:"mode-conflict.karda"
          ~residual_mode:Artifacts.Fixture_residual mode_src);
     prerr_endline "ox_fl_w2_karda: MODE conflict auto compiled";
     exit 1
   with Invalid_argument s
     when contains_sub ~sub:"KARD-SURFACE-RETIRED" s
          && contains_sub ~sub:"retired residual-vector route" s -> ()
      | Invalid_argument s ->
          prerr_endline ("ox_fl_w2_karda: MODE conflict wrong retirement: " ^ s);
          exit 1);
  expect_retired_located ~label:"mode-conflict" ~path:"mode-conflict.karda"
    ~shape:"retired residual-vector route" mode_src;
  print_endline "ox_fl_w2_karda install client ok"
