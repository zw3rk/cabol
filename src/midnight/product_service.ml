type diagnostic = Checked_input.diagnostic
type prepared = { ir : Midnight_ir.t; abi_text : string;
  circuits : Direct_executor_template.circuit list;
  map_capability : Yojson.Safe.t option }
let ir p = p.ir
let abi_text p = p.abi_text
let circuits p = p.circuits
let map_capability p = p.map_capability

let span (loc:Cabol_common.Ast.loc) : Checked_input.span = {
  filename=loc.filename;line_start=loc.line_start;line_end=loc.line_end;
  col_start=loc.col_start;col_end=loc.col_end }
let diagnostic code message loc : diagnostic = {code;message;span=span loc}

let prepare_legacy ?ir_major (ir:Midnight_ir.t) =
  (* Shared N4 promotion policy: scalar bundles validate as before; the
     narrow C1 map subset admits only with CABOL_MIDNIGHT_MAP_READS=1.
     Every other map shape fails here before tooling or network work. *)
  let errors = List.filter_map (fun (d:Midnight_ir.diagnostic) ->
    if d.severity=Midnight_ir.Error then Some(diagnostic d.code d.message d.loc)
    else None) ir.Midnight_ir.diagnostics in
  if errors <> [] then Error errors else
  let abi_text = Backend.product_abi ir in
  let abi = Yojson.Safe.from_string abi_text in
  let exec = Exec_ir_emit.to_yojson ir in
  match Midnight_map_policy.validate_for_product ~abi ~exec with
  | Error error ->
      let loc = match ir.circuits with first::_->first.loc | []->Cabol_common.Ast.dummy_loc in
      Error [diagnostic "MIDNIGHT-PRODUCT-INPUT" error.detail loc]
  | Ok (circuits, map_capability) ->
      let provable = List.filter (fun (c:Direct_executor_template.circuit) -> c.classification="provable") circuits in
      let rows = if provable=[] then [] else Yojson.Safe.Util.(Direct_zkir_emit.official_text_json ~ir_minor:0 ?ir_major ir
        |> member "circuits" |> to_list) in
      let ready = Direct_zkir_emit.official_ir_source_candidate_file_rows rows
        |> List.map (fun (name,_,_)->name) in
      let errors = List.filter_map (fun (c:Direct_executor_template.circuit) ->
        if List.mem c.compact_name ready then None else
        let reasons = List.find_opt (fun row -> Yojson.Safe.Util.member "compactName" row = `String c.compact_name) rows
          |> Option.map (fun row -> Yojson.Safe.Util.(row |> member "officialIrSourceJsonCandidateBlockers" |> to_list |> List.map to_string))
          |> Option.value ~default:["native-candidate-unavailable"]
          |> List.map (fun reason -> let prefix="official-irsource-" in
            if String.starts_with ~prefix reason then String.sub reason (String.length prefix) (String.length reason-String.length prefix) else reason) in
        let loc = match List.find_opt (fun (entry:Midnight_ir.circuit)->entry.compact_name=c.compact_name) ir.circuits with
          | Some entry->entry.loc | None->Cabol_common.Ast.dummy_loc in
        Some (diagnostic "MIDNIGHT-SOURCE-UNSUPPORTED"
          ("Circuit "^c.source_name^" cannot be lowered by direct-zkir: "^String.concat ", " reasons) loc)) provable in
      if errors=[] then Ok {ir;abi_text;circuits;map_capability} else Error errors

let prepare_checked ?ir_major checked =
  match prepare_legacy ?ir_major (Checked_input_lower.lower checked) with
  | Error errors -> Error errors
  | Ok prepared ->
      let abi=Yojson.Safe.from_string prepared.abi_text in
      let original_names = List.map (fun (d:Checked_input.declaration) ->
        Checked_input.compact_name d.name) (Checked_input.contract checked).declarations in
      let captures = List.filter (fun (d:Midnight_ir.declaration) ->
        d.storage=Midnight_ir.Working && not(List.mem d.compact_name original_names)) prepared.ir.declarations in
      let lowering = if captures=[] then [] else ["frontendLowering",`Assoc [
        "syntheticLocals",`List(List.map(fun(d:Midnight_ir.declaration)->`Assoc[
          "compactName",`String d.compact_name;"synthetic",`Bool true;
          "kind",`String "boolean-ledger-snapshot";
          "sourceSpan",Midnight_ir.loc_to_yojson d.loc]) captures)]] in
      let abi=match abi with `Assoc fields ->
        `Assoc(("frontendProvenance",Checked_input.provenance checked)::lowering @ fields)
        | _ -> assert false in
      Ok {prepared with abi_text=Yojson.Safe.pretty_to_string abi ^ "\n"}

let prepare_privacy ?ir_major checked =
  match prepare_legacy ?ir_major (Privacy_input_lower.lower checked) with
  | Error errors -> Error errors
  | Ok prepared ->
      let abi = Yojson.Safe.from_string prepared.abi_text in
      let original_names = List.map (fun (d : Privacy_input.declaration) ->
        Privacy_input.native_name checked d.id) (Privacy_input.contract checked).declarations in
      let captures = List.filter (fun (d : Midnight_ir.declaration) ->
        d.storage = Midnight_ir.Working && not (List.mem d.compact_name original_names))
        prepared.ir.declarations in
      let lowering = if captures = [] then [] else ["frontendLowering", `Assoc [
        "syntheticLocals", `List (List.map (fun (d : Midnight_ir.declaration) -> `Assoc [
          "compactName", `String d.compact_name;
          "synthetic", `Bool true;
          "kind", `String "privacy-ledger-snapshot";
          "sourceSpan", Midnight_ir.loc_to_yojson d.loc]) captures)]] in
      let abi = match abi with
        | `Assoc fields -> `Assoc (("frontendProvenance", Privacy_input.provenance checked)
            :: lowering @ fields)
        | _ -> assert false in
      Ok {prepared with abi_text=Yojson.Safe.pretty_to_string abi ^ "\n"}

let prepare_map ?ir_major checked =
  match prepare_legacy ?ir_major (Map_input_lower.lower checked) with
  | Error errors -> Error errors
  | Ok prepared ->
      let abi = Yojson.Safe.from_string prepared.abi_text in
      let abi = match abi with
        | `Assoc fields ->
            `Assoc (("frontendProvenance", Map_input.provenance checked) :: fields)
        | _ -> assert false in
      Ok {prepared with abi_text = Yojson.Safe.pretty_to_string abi ^ "\n"}

let prepare_map_privacy ?ir_major checked =
  match prepare_legacy ?ir_major (Map_privacy_input_lower.lower checked) with
  | Error errors -> Error errors
  | Ok prepared ->
      let abi = Yojson.Safe.from_string prepared.abi_text in
      let abi = match abi with
        | `Assoc fields ->
            `Assoc (("frontendProvenance", Map_privacy_input.provenance checked) :: fields)
        | _ -> assert false in
      Ok { prepared with abi_text = Yojson.Safe.pretty_to_string abi ^ "\n" }

let prepare_bounded_vector ?ir_major checked =
  match prepare_legacy ?ir_major (Bounded_vector_input_lower.lower checked) with
  | Error errors -> Error errors
  | Ok prepared ->
      let abi = Yojson.Safe.from_string prepared.abi_text in
      let abi = match abi with
        | `Assoc fields ->
            `Assoc (("frontendProvenance", Bounded_vector_input.provenance checked) :: fields)
        | _ -> assert false in
      Ok { prepared with abi_text = Yojson.Safe.pretty_to_string abi ^ "\n" }

let source_check_json p = `Assoc [
  "format",`String "cabol-source-check";"version",`Int 1;"kind",`String "source";
  "target",`String "MIDNIGHT-ZKIR-V1";"sourceChecked",`Bool true;
  "compileSucceeded",`Bool false;"artifactReady",`Bool false;
  "deploymentReady",`Bool false;"proofVerified",`String "not-requested";
  "chainOutcome",`String "not-requested";
  "circuits",`List(List.map Direct_executor_template.circuit_json p.circuits)]

exception Compile_deadline
let compile ?timeout_seconds ?on_diagnostic p ~toolchain ~source_digest ~output_dir () =
  let seconds = match timeout_seconds with Some seconds -> seconds | None ->
    let per_tool=toolchain.Direct_toolchain.profile.tool_seconds in
    let count=max 1 (List.length p.circuits) in
    if count > 86400 / max 1 per_tool then 86400 else min 86400 (per_tool*count) in
  if seconds < 1 || seconds > 86400 then
    Error {Direct_lifecycle.code="compile-timeout-invalid";detail="Compilation timeout must be between 1 and 86400 seconds"}
  else
    let handler=Sys.signal Sys.sigalrm (Sys.Signal_handle (fun _->raise Compile_deadline)) in
    let previous=Unix.setitimer Unix.ITIMER_REAL {Unix.it_interval=0.;it_value=float_of_int seconds} in
    try Fun.protect ~finally:(fun () ->
      ignore(Unix.setitimer Unix.ITIMER_REAL previous);ignore(Sys.signal Sys.sigalrm handler))
      (fun () -> Direct_lifecycle.compile ?on_diagnostic ~ir:p.ir ~abi_text:p.abi_text
        ~toolchain ~source_digest ~output_dir ())
    with Compile_deadline ->
      (* Post-commit deadlines never reach here as errors: the publication
         critical section in [Direct_lifecycle] masks SIGALRM across the
         atomic rename and, when a pending deadline is delivered only on
         mask restore after the bundle committed, swallows it and reports
         success-with-diagnostic through [on_diagnostic] (c93d9b522 atomic
         preservation kept). A deadline escaping to this catch is therefore
         pre-commit only, and the output directory holds no new bundle. *)
      Error {Direct_lifecycle.code="compile-timeout";detail="Native compilation deadline exceeded"}
