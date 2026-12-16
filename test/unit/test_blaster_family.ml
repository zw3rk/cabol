(** Lane A2 Wave 1: shared [Blaster_family] argv, authentic-lineage theorem
    surfaces, zero-perturbation UPLC, and one emit smoke.

    Exits 0 on success. Does not invoke [pluc] or the CABOL generator
    identity corpus. *)

module BF = Cabol_blaster.Blaster_family
module D = Cabol_backend.Diagnostic
module Art = Cabol_backend.Backend_artifacts

let fail msg =
  prerr_endline ("FAIL: " ^ msg);
  exit 1

let check cond msg = if not cond then fail msg

let diag_text ds =
  String.concat "\n" (List.map D.to_string ds)

let uplc_of ~what (out : Cabol_backend.Compile.compile_outcome) =
  if D.has_error out.diagnostics then
    fail (what ^ ":\n" ^ diag_text out.diagnostics)
  else
    match out.artifacts with
    | Some a -> a.Art.uplc_text
    | None -> fail (what ^ ": no UPLC\n" ^ diag_text out.diagnostics)

let extract ~language ~filename src =
  match BF.extract_surface ~language ~filename src with
  | Ok s -> s
  | Error msg -> fail msg

let no_theorem_word s =
  let lower = String.lowercase_ascii s in
  let needle = "theorem" in
  let n = String.length needle in
  let rec at i =
    if i + n > String.length lower then true
    else if String.sub lower i n = needle then false
    else at (i + 1)
  in
  at 0

let argv () =
  let open BF in
  let must = function
    | Ok a -> a
    | Error n -> fail (Printf.sprintf "argv rejected with status %d" n)
  in
  let before =
    must
      (parse_blaster_argv ~language:Pascard
         [ "-O1"; "-o"; "out"; "--unchecked"; "ledger-context"; "-I"; "inc";
           "a.pascard" ])
  in
  check (before.ba_file = "a.pascard") "file before flags";
  check (before.ba_output_dir = "out") "output before file";
  check (before.ba_optimization = Some Cabol_common.Optimization_level.O1) "-O1";
  check (before.ba_copy_dirs = [ "inc" ]) "-I";
  check (before.ba_prep_fuel = 10000) "default prep fuel";
  let after =
    must
      (parse_blaster_argv ~language:Karda
         [ "b.karda"; "--output"; "dir"; "-O0"; "--blaster-prep-fuel"; "20";
           "--blaster-solver-timeout"; "3" ])
  in
  check (after.ba_file = "b.karda") "file after flags";
  check (after.ba_output_dir = "dir") "output after file";
  check (after.ba_optimization = Some Cabol_common.Optimization_level.O0) "-O0";
  check (after.ba_prep_fuel = 20) "prep fuel";
  check (after.ba_solver_timeout = 3) "solver timeout";
  (match parse_blaster_argv ~language:Cabol [ "file.cabol" ] with
  | Error 2 -> ()
  | Ok _ -> fail "missing -o was accepted"
  | Error n -> fail (Printf.sprintf "missing -o status %d" n));
  (match parse_blaster_argv ~language:Adabasic [ "-o"; "out" ] with
  | Error 2 -> ()
  | Ok _ -> fail "missing FILE was accepted"
  | Error n -> fail (Printf.sprintf "missing FILE status %d" n));
  (match
     parse_blaster_argv ~language:Cardalog [ "a.clog"; "--stdout"; "-o"; "out" ]
   with
  | Error 2 -> ()
  | Ok _ -> fail "--stdout was accepted"
  | Error n -> fail (Printf.sprintf "--stdout status %d" n));
  match parse_blaster_argv ~language:Cabol [ "--help" ] with
  | Error 0 -> ()
  | Ok _ -> fail "help returned args"
  | Error n -> fail (Printf.sprintf "help status %d" n)

let conclusion_implies surface =
  match (List.hd surface.BF.theorems).Cabol_common.Ast.node.conclusion with
  | Cabol_common.Ast.BlasterPredicatesImplyAccepts ps ->
      check (ps <> []) "empty predicate list"
  | Cabol_common.Ast.BlasterAcceptsImplies _ ->
      fail "expected predicates-imply-accepts"

let conclusion_accepts surface =
  match (List.hd surface.BF.theorems).Cabol_common.Ast.node.conclusion with
  | Cabol_common.Ast.BlasterAcceptsImplies ps ->
      check (ps <> []) "empty accepts-implies list"
  | Cabol_common.Ast.BlasterPredicatesImplyAccepts _ ->
      fail "expected accepts-implies-predicates"

let surfaces () =
  let pas =
    extract ~language:BF.Pascard ~filename:"t.pascard"
      "program AlwaysAccept; plutus v3;\n\
       theorem Owner for spending assume valid context\n\
       parameter owner usage pubkeyhash\n\
       when signed by owner\n\
       and validity start >= 10\n\
       and datum owner = owner\n\
       and outputs at script treasury count = 1\n\
       and mint current asset \"tok\" quantity = 1\n\
       accepts;\n\
       begin accept end.\n"
  in
  check (List.length pas.theorems = 1) "pascard theorem count";
  check (pas.purpose = Some Cabol_common.Ast.Spending) "pascard purpose";
  check (no_theorem_word pas.stripped) "pascard stripped still names theorem";
  conclusion_implies pas;
  let pas_rev =
    extract ~language:BF.Pascard ~filename:"t.pascard"
      "theorem Rev when accepts implies signed by owner end;"
  in
  conclusion_accepts pas_rev;
  let pas_same =
    extract ~language:BF.Pascard ~filename:"t.pascard" pas.stripped
  in
  check (pas_same.stripped = pas.stripped) "pascard extract is not idempotent";
  check (pas_same.theorems = []) "pascard re-extract kept a theorem";
  let bare = "theorem;\nprogram AlwaysAccept; plutus v3; begin accept end.\n" in
  let bare_s = extract ~language:BF.Pascard ~filename:"t.pascard" bare in
  check (bare_s.stripped = bare) "bare theorem ident was rewritten";
  check (bare_s.theorems = []) "bare theorem ident became a theorem";
  let ab =
    extract ~language:BF.Adabasic ~filename:"t.abas"
      "CONTRACT T\n\
       THEOREM Owner\n\
       FOR SPENDING\n\
       WHEN SIGNED BY Owner ACCEPTS\n\
       END THEOREM\n"
  in
  check (List.length ab.theorems = 1) "adabasic theorem count";
  check (no_theorem_word ab.stripped) "adabasic stripped still names theorem";
  conclusion_implies ab;
  let clog =
    extract ~language:BF.Cardalog ~filename:"t.clog"
      "theorem(Owner, spending) :- signed_by(owner), accepts.\n"
  in
  check (List.length clog.theorems = 1) "cardalog theorem count";
  check (no_theorem_word clog.stripped) "cardalog stripped still names theorem";
  conclusion_implies clog;
  let clog_rev =
    extract ~language:BF.Cardalog ~filename:"t.clog"
      "theorem(Rev) :- accepts, signed_by(owner).\n"
  in
  conclusion_accepts clog_rev;
  let untouched = "spend(script_context(_, _, _)).\n" in
  let clog_bare = extract ~language:BF.Cardalog ~filename:"t.clog" untouched in
  check (clog_bare.stripped = untouched) "cardalog fact was rewritten";
  let k =
    extract ~language:BF.Karda ~filename:"t.karda"
      "/theorem[Owner; spending; signed_by owner; implies_accepts]\n"
  in
  check (List.length k.theorems = 1) "karda theorem count";
  check (k.purpose = Some Cabol_common.Ast.Spending) "karda purpose";
  check (no_theorem_word k.stripped) "karda stripped still names theorem";
  conclusion_implies k;
  let k_rev =
    extract ~language:BF.Karda ~filename:"t.karda"
      "/theorem[Rev; accepts_implies; signed_by owner]\n"
  in
  conclusion_accepts k_rev;
  (match
     BF.extract_surface ~language:BF.Karda ~filename:"t.karda" "/theorem[Owner\n"
   with
   | Error _ -> ()
   | Ok _ -> fail "unterminated /theorem[ was accepted");
  (* Non-theorem lex errors pass through untouched so the language's own
     lexer reports its standard diagnostic (regression: Wave 1 stripper
     masked ABAS-E2101 with a theorem-surface E2103). *)
  let bad_string = "CONTRACT T\n  REJECT \"unterminated\n" in
  let bad_s =
    extract ~language:BF.Adabasic ~filename:"g.abas" bad_string
  in
  check (bad_s.stripped = bad_string) "adabasic lex error was rewritten";
  check (bad_s.theorems = []) "adabasic lex error became a theorem";
  let bad_pas =
    extract ~language:BF.Pascard ~filename:"t.pascard"
      "program T; begin accept := 'unterminated end.\n"
  in
  check (bad_pas.theorems = []) "pascard lex error became a theorem";
  (* The same lex error INSIDE a theorem stays a theorem diagnostic. *)
  (match
     BF.extract_surface ~language:BF.Adabasic ~filename:"t.abas"
       "THEOREM Owner FOR SPENDING WHEN SIGNED BY \"unterminated END THEOREM\n"
   with
  | Error _ -> ()
  | Ok _ -> fail "unterminated string inside a theorem was accepted")

let identity name compile base with_theorem =
  let a = compile base in
  let b = compile with_theorem in
  if a <> b then
    fail
      (Printf.sprintf "%s UPLC differs with a theorem annotation (%d vs %d bytes)"
         name (String.length a) (String.length b))

let uplc_identity () =
  identity "pascard"
    (fun src ->
      uplc_of ~what:"pascard"
        (Cabol_pascard.Pascard.compile_source ~filename:"t.pascard" src))
    "program AlwaysAccept; plutus v3; begin accept end.\n"
    "program AlwaysAccept; plutus v3;\n\
     theorem Owner for spending when signed by owner accepts;\n\
     begin accept end.\n";
  identity "adabasic"
    (fun src ->
      match Cabol_adabasic.Adabasic.compile ~filename:"t.abas" src with
      | Error ds -> fail ("adabasic:\n" ^ diag_text ds)
      | Ok out -> uplc_of ~what:"adabasic" out)
    "CONTRACT Fc00AlwaysAccept\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR Main SPENDING CONTEXT Ctx\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    "CONTRACT Fc00AlwaysAccept\n\
     TARGET Cardano.PlutusV3\n\
     THEOREM Owner\n\
     FOR SPENDING\n\
     WHEN SIGNED BY Owner ACCEPTS\n\
     END THEOREM\n\
     VALIDATOR Main SPENDING CONTEXT Ctx\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n";
  identity "cardalog"
    (fun src ->
      match
        Cabol_cardalog.Cardalog.compile_source ~filename:"t.clog" src
      with
      | Error ds -> fail ("cardalog:\n" ^ diag_text ds)
      | Ok out -> uplc_of ~what:"cardalog" out)
    ":- module(fc00_always_accept, [spend/1]).\n\
     :- use_module(cardano_plutus_v3).\n\
     spend(script_context(_, _, spending_script(_, _))).\n"
    ":- module(fc00_always_accept, [spend/1]).\n\
     :- use_module(cardano_plutus_v3).\n\
     theorem(Owner, spending) :- signed_by(owner), accepts.\n\
     spend(script_context(_, _, spending_script(_, _))).\n";
  identity "karda"
    (fun src ->
      match
        Cabol_karda.Karda.compile_source ~path:"t.karda" src
      with
      | Error ds -> fail ("karda:\n" ^ diag_text ds)
      | Ok out -> uplc_of ~what:"karda" out)
    "imports:`PlutusV3;\n\
     accept: {[tx;d;r;own] 1b};\n\
     validator: PlutusV3.spending[`data; `data; accept];\n\
     PlutusV3.export[`validator; validator];\n"
    "/theorem[Owner; spending; signed_by owner; implies_accepts]\n\
     imports:`PlutusV3;\n\
     accept: {[tx;d;r;own] 1b};\n\
     validator: PlutusV3.spending[`data; `data; accept];\n\
     PlutusV3.export[`validator; validator];\n"

let emit_smoke () =
  let surface =
    extract ~language:BF.Pascard ~filename:"owner.pascard"
      "theorem Owner for spending parameter owner usage pubkeyhash when \
       signed by owner accepts;"
  in
  let root = "/tmp/cabol-v05-laneA2" in
  (try Unix.mkdir root 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let dir = Filename.concat root "emit-smoke" in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  (try
     BF.emit_project ~language:BF.Pascard ~contract_id:"Owner"
       ~purpose:Cabol_common.Ast.Spending ~records:surface.schema.records
       ~constants:surface.schema.constants ~occurs:surface.schema.txinfo_bounds
       ~theorems:surface.theorems ~uplc_text:"(delay (force unit))"
       ~flat_bytes:(Bytes.of_string "flat") ~output_dir:dir ~prep_fuel:10000
       ~solver_timeout:10 ()
   with Failure msg -> fail ("emit_project: " ^ msg));
  check (Sys.file_exists (Filename.concat dir "CabolBlaster/Spec.lean"))
    "Spec.lean missing";
  check (Sys.file_exists (Filename.concat dir "manifest.json"))
    "manifest.json missing";
  try
    BF.emit_project ~language:BF.Pascard ~contract_id:"Empty"
      ~purpose:Cabol_common.Ast.Spending ~records:[] ~constants:[] ~occurs:[]
      ~theorems:[] ~uplc_text:"" ~flat_bytes:Bytes.empty ~output_dir:dir
      ~prep_fuel:10000 ~solver_timeout:10 ();
    fail "empty theorem list was emitted"
  with Failure _ -> ()

let () =
  argv ();
  surfaces ();
  uplc_identity ();
  emit_smoke ();
  print_endline "ok"
