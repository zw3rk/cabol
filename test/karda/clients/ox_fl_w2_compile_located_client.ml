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

let () =
  (* Lane 84 item 4: the legacy CLI text names the compiling file (G2 style);
     the vector message body is unchanged. *)
  (try
     ignore (Surface.compile_auto ~path:"client.karda" "");
     prerr_endline "ox_fl_w2_karda: empty did not raise";
     exit 1
   with Invalid_argument s when s = "client.karda:" ^ legacy_empty -> ());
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
  let indented_out =
    Surface.compile_located ~path:"sa-indented.karda" indented_sa
  in
  (match indented_out.artifacts with
   | Some _ ->
       prerr_endline "ox_fl_w2_karda: indented missing-version produced artifact";
       exit 1
   | None -> ());
  (match indented_out.diagnostics with
   | [] ->
       prerr_endline "ox_fl_w2_karda: indented missing-version missing diagnostics";
       exit 1
   | d :: _ -> (
       if d.code <> "KARD-E2501" then (
         prerr_endline ("ox_fl_w2_karda: indented unexpected code " ^ d.code);
         exit 1);
       match d.primary with
       | None ->
           prerr_endline "ox_fl_w2_karda: indented missing primary";
           exit 1
       | Some loc ->
           if
             loc.line_start <> 1 || loc.col_start <> 3 || loc.col_end <> 10
           then (
             prerr_endline
               (Printf.sprintf
                  "ox_fl_w2_karda: indented span expected 1:3-1:10 got %d:%d-%d:%d"
                  loc.line_start loc.col_start loc.line_end loc.col_end);
             exit 1)));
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
  let ok_src = "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\n" in
  let ok = Surface.compile_located ~path:"ok.karda" ok_src in
  (match ok.artifacts with
   | None ->
       prerr_endline "ox_fl_w2_karda: success path missing artifacts";
       exit 1
   | Some art ->
       if String.length art.Artifacts.uplc_text = 0 then (
         prerr_endline "ox_fl_w2_karda: empty pretty UPLC";
         exit 1);
       (match art.Artifacts.uplc_compact_text with
        | None -> ()
        | Some c when String.length c = 0 ->
            prerr_endline "ox_fl_w2_karda: empty compact UPLC";
            exit 1
        | Some _ -> ());
       ignore art.Artifacts.source_map_v3);
  let auto_ok = Surface.compile_auto ~path:"ok.karda" ok_src in
  (match (auto_ok.artifacts, ok.artifacts) with
   | Some a, Some b when a.Artifacts.uplc_text = b.Artifacts.uplc_text -> ()
   | _ ->
       prerr_endline "ox_fl_w2_karda: auto/located success parity failed";
       exit 1);
  (* Malformed header declarations: Parser origin + value token span. *)
  let module Diag = Cabol_backend.Diagnostic in
  let assert_parser_header ~path ~code ~line ~col_start ~col_end src =
    let out = Surface.compile_located ~path src in
    match out.diagnostics with
    | d :: _ when d.code = code && d.origin = Diag.Parser -> (
        match d.primary with
        | Some loc
          when loc.filename = path && loc.line_start = line
               && loc.col_start = col_start && loc.col_end = col_end ->
            ()
        | Some loc ->
            prerr_endline
              (Printf.sprintf
                 "ox_fl_w2_karda: %s span expected %d:%d-%d got %d:%d-%d"
                 code line col_start col_end loc.line_start loc.col_start
                 loc.col_end);
            exit 1
        | None ->
            prerr_endline ("ox_fl_w2_karda: " ^ code ^ " missing primary");
            exit 1)
    | d :: _ ->
        prerr_endline
          (Printf.sprintf "ox_fl_w2_karda: %s expected Parser got code=%s"
             code d.code);
        exit 1
    | [] ->
        prerr_endline ("ox_fl_w2_karda: " ^ code ^ " missing diagnostics");
        exit 1
  in
  assert_parser_header ~path:"narrow-bad-plutus.karda" ~code:"KARD-E2602"
    ~line:1 ~col_start:9 ~col_end:11
    "plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n";
  assert_parser_header ~path:"narrow-bad-plutus-indented.karda" ~code:"KARD-E2602"
    ~line:1 ~col_start:11 ~col_end:13
    "  plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n";
  assert_parser_header ~path:"sa-bad-purpose.karda" ~code:"KARD-E2502" ~line:2
    ~col_start:10 ~col_end:14
    "plutus: v3\npurpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n";
  assert_parser_header ~path:"sa-bad-purpose-indented.karda" ~code:"KARD-E2502"
    ~line:2 ~col_start:12 ~col_end:16
    "plutus: v3\n  purpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n";
  assert_parser_header ~path:"sa-purpose-after-body-indented.karda"
    ~code:"KARD-E2504" ~line:6 ~col_start:3 ~col_end:10
    "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\n\
     signed: \"ben\" in tx`signatories\n  purpose: minting\n\
     require[\"x\"] signed\n";
  assert_parser_header ~path:"sa-missing-purpose-indented.karda"
    ~code:"KARD-E2505" ~line:1 ~col_start:3 ~col_end:9
    "  plutus: v3\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n";
  assert_parser_header ~path:"narrow-missing-arg-indented.karda"
    ~code:"KARD-E2605" ~line:1 ~col_start:3 ~col_end:9
    "  plutus: v3\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n";
  assert_parser_header ~path:"narrow-removed-purpose-indented.karda"
    ~code:"KARD-E2617" ~line:2 ~col_start:3 ~col_end:10
    "plutus: v3\n  purpose: spending\nctx: ScriptContext\n\
     s: Spending $ ctx`script\nrequire[\"x\"] \"ben\" in ctx`tx`signatories\n";
  (* MODE conflict: native MODE token span; compile_auto keeps historical 1:1.
     G2 (class 5, DEBT-DEFECTS-4): the bridge legacy string names the file. *)
  let legacy_mode_conflict =
    "mode-conflict.karda:KARD-E2470 line 1, column 1-line 1, column 1: the \
     source declares MODE residual (line 1) but the caller requested mode \
     fixture-residual; remove one of them"
  in
  let mode_src = "  MODE RESIDUAL\nASSERT \"ben\" IN SIGNERS\n" in
  (try
     ignore
       (Surface.compile_auto ~path:"mode-conflict.karda"
          ~residual_mode:Artifacts.Fixture_residual mode_src);
     prerr_endline "ox_fl_w2_karda: MODE conflict auto did not raise";
     exit 1
   with Invalid_argument s when s = legacy_mode_conflict -> ()
      | Invalid_argument s ->
          prerr_endline ("ox_fl_w2_karda: MODE conflict legacy mismatch: " ^ s);
          exit 1);
  (match
     Surface.compile_located ~path:"mode-conflict.karda"
       ~residual_mode:Artifacts.Fixture_residual mode_src
   with
   | { diagnostics = d :: _; _ }
     when d.code = "KARD-E2470" && d.origin = Diag.Lowering -> (
       match d.primary with
       | Some loc
         when loc.filename = "mode-conflict.karda" && loc.line_start = 1
              && loc.col_start = 3 && loc.col_end = 7 ->
           ()
       | Some loc ->
           prerr_endline
             (Printf.sprintf
                "ox_fl_w2_karda: MODE conflict span expected 1:3-7 got %d:%d-%d"
                loc.line_start loc.col_start loc.col_end);
           exit 1
       | None ->
           prerr_endline "ox_fl_w2_karda: MODE conflict missing primary";
           exit 1)
   | _ ->
       prerr_endline "ox_fl_w2_karda: MODE conflict located mismatch";
       exit 1);
  print_endline "ox_fl_w2_karda install client ok"
