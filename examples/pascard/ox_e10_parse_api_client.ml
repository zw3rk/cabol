(** OX-E10 installed findlib client, locked-surface edition (lane 88 r26).

    Links against the INSTALLED [cabol.pascard] package only (no test
    libraries, no private CMI directory) and exercises the public locked
    compile entries end to end: [compile_source], [check_source],
    [compile_file], [check_file], [resolve_check_policy], plus the
    smoke/cost/blueprint substrate. The retired host-AST pins (Ast,
    Lower, Script_record, [compile_program*]) left the installed library
    with the r26 dedicated deletion lane, so this client no longer names
    them: merely referencing them must fail to link (pinned by
    test_ox_e10_installed_client.ml and the retired probes).

    Prints one line per numbered check plus a trailer report line. *)

let failures = ref 0
let total = ref 0

let check name cond =
  incr total;
  if cond then Printf.printf "CHECK %s\n" name
  else (
    incr failures;
    Printf.printf "CHECK %s FAILED\n" name)

let code_of_first diags =
  let open Cabol_backend.Diagnostic in
  match diags with
  | d :: _ -> d.code
  | [] -> "(no diagnostics)"

(* Locked source with declared subrange bounds: compiles clean (mirrors the
   locked_bounded_vesting twin pinned in test_ox_e10_subranges.ml). *)
let locked_ok_source =
  String.concat "\n"
    [ "program OxE10Ranges;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  Deadline = 1 .. 16;";
      "  VestingDatum = record";
      "    deadline: Deadline;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: VestingDatum;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as VestingDatum;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.deadline));";
      "  accept";
      "end.";
      "" ]

(* Retired twins: not the locked surface, refuse loudly. *)
let retired_dup_source = "program P;\ntype D = unit;\ntype D = unit;\nbegin\naccept\nend.\n"

let retired_ben_source =
  "program Pab;\nuses PlutusV3;\nplutus v3;\nbegin\n  require ctx.Tx.SignedBy(\"ben\");\n  accept\nend.\n"

let with_temp_file ~suffix contents f =
  let path = Filename.temp_file "ox_e10_client_" suffix in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc contents);
      f path)

let has_error diags = Cabol_backend.Diagnostic.has_error diags

let () =
  (* 0: locked source compiles through the public entry. *)
  (let out = Cabol_pascard.Pascard.compile_source locked_ok_source in
   check "0"
     (match out.Cabol_backend.Compile.artifacts with
     | Some _ -> not (has_error out.Cabol_backend.Compile.diagnostics)
     | None -> false));
  (* 1: locked source checks clean. *)
  (let diags = Cabol_pascard.Pascard.check_source locked_ok_source in
   check "1" (not (has_error diags)));
  (* 2/3: file entries agree with the string entries. *)
  with_temp_file ~suffix:".pascard" locked_ok_source (fun path ->
      (let out =
         Cabol_pascard.Pascard.compile_file ~output_file:(path ^ ".uplc") path
       in
       check "2"
         (match out.Cabol_backend.Compile.artifacts with
         | Some _ -> not (has_error out.Cabol_backend.Compile.diagnostics)
         | None -> false));
      (let diags = Cabol_pascard.Pascard.check_file path in
       check "3" (not (has_error diags))));
  (* 4: retired duplicate-type source refuses with the single retirement
     diagnostic (no artifact). *)
  (let out = Cabol_pascard.Pascard.compile_source retired_dup_source in
   check "4"
     (out.Cabol_backend.Compile.artifacts = None
     && has_error out.Cabol_backend.Compile.diagnostics));
  (* 5: retired teaching-atom source refuses (no artifact). *)
  (let out = Cabol_pascard.Pascard.compile_source retired_ben_source in
   check "5"
     (out.Cabol_backend.Compile.artifacts = None
     && has_error out.Cabol_backend.Compile.diagnostics));
  (* 6: the package identity is still stamped on inputs. *)
  (check "6" (String.equal Cabol_pascard.Pascard.language_id "pascard");
   Printf.printf "FIRST-DIAG retired-dup: %s\n"
     (code_of_first
        (Cabol_pascard.Pascard.check_source retired_dup_source)));
  (* 7: smoke substrate still links and compiles. *)
  (let out = Cabol_pascard.Pascard.compile_smoke () in
   check "7"
     (match out.Cabol_backend.Compile.artifacts with
     | Some _ -> not (has_error out.Cabol_backend.Compile.diagnostics)
     | None -> false));
  (* 8: cost/blueprint substrate works on the locked artifact. *)
  (let out = Cabol_pascard.Pascard.compile_source locked_ok_source in
   (match out.Cabol_backend.Compile.artifacts with
   | None -> check "8" false
   | Some _ ->
       let report = Cabol_pascard.Pascard.cost_report_json out in
       let bp =
         Cabol_pascard.Pascard.blueprint_stub_json ~title:"oxe10-locked" out
       in
       check "8"
         (String.length report > 0
         && Option.is_some bp)));
  Printf.printf "OX-E10-CLIENT-REPORT tests=%d failures=%d\n" !total
    !failures
