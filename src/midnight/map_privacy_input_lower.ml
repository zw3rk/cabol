(* The one lowering boundary for the checked privacy + map composition. Each
   typed half is rendered by its established lowerer, then the private guard
   circuit is ordered before the selected map entry. *)
module M = Midnight_ir

let same_declaration (a : M.declaration) (b : M.declaration) =
  (* Privacy_input does not model CABOL group paths. Keep the map lowering's
     source-derived path for a shared public key, while requiring all typed
     declaration identity and ABI fields to agree. *)
  a.source_name = b.source_name && a.compact_name = b.compact_name
  && a.storage = b.storage
  && a.value_type = b.value_type && a.map_of = b.map_of
  && a.occurs = b.occurs && a.value = b.value && a.loc = b.loc

let lower checked =
  let c = Map_privacy_input.contract checked in
  let checked_map = Map_privacy_input.checked_map checked in
  let map_contract = Map_input.contract checked_map in
  let privacy_native_name privacy_id =
    let shared_public_argument =
      List.find_opt (fun (privacy_decl : Privacy_input.declaration) ->
        privacy_decl.id = privacy_id
        && privacy_decl.storage = Privacy_input.Public_argument)
        c.privacy.Privacy_input.declarations
    in
    match shared_public_argument with
    | None -> Privacy_input.compact_name
        (List.find (fun (decl : Privacy_input.declaration) -> decl.id = privacy_id)
           c.privacy.Privacy_input.declarations).name
    | Some privacy_decl ->
        (match List.find_opt (fun (map_decl : Map_input.declaration) ->
           map_decl.name = privacy_decl.Privacy_input.name
           && map_decl.span.Map_input.filename = privacy_decl.Privacy_input.span.filename
           && map_decl.span.Map_input.line_start = privacy_decl.Privacy_input.span.line_start
           && map_decl.span.Map_input.col_start = privacy_decl.Privacy_input.span.col_start
           && map_decl.span.Map_input.line_end = privacy_decl.Privacy_input.span.line_end
           && map_decl.span.Map_input.col_end = privacy_decl.Privacy_input.span.col_end
           && map_decl.value_type = Map_input.Bytes32
           && map_decl.storage = Map_input.Public_argument) map_contract.Map_input.declarations with
         | Some map_decl -> Map_input.native_name checked_map map_decl.Map_input.id
         | None -> Privacy_input.compact_name privacy_decl.Privacy_input.name)
  in
  let privacy_ir =
    Privacy_input_lower.lower_contract ~native_name:privacy_native_name
      ~normalize_not_equal:true c.privacy
  in
  (* Seed the map lowering's fresh-local namespace with every privacy-side
     compact name, so generated __c4_/__c5_ locals can never collide with
     a privacy declaration that the merge below folds into the same IR. *)
  let map_ir =
    Map_input_lower.lower
      ~extra_used_names:
        (List.map (fun (d : M.declaration) -> d.compact_name) privacy_ir.declarations)
      checked_map
  in
  (* Composition failures are typed Midnight_ir diagnostics (Error), never
     uncaught Failure: prepare_legacy refuses Error-diagnosed IR before any
     tooling runs. The affected circuit/declaration is left unmerged so the
     diagnostic is the only new information. *)
  let composition_diagnostics = ref [] in
  let composition_fail loc code message =
    composition_diagnostics :=
      M.diagnostic M.Error loc code message :: !composition_diagnostics
  in
  let privacy_entries =
    List.map (fun (circuit : M.circuit) -> circuit.compact_name, circuit)
      privacy_ir.circuits
  in
  let protected = Map_privacy_input.protected_map_entry_names checked in
  let circuits = List.map (fun (circuit : M.circuit) ->
    if not (List.mem circuit.compact_name protected) then circuit
    else match List.assoc_opt circuit.compact_name privacy_entries with
      | None ->
          composition_fail circuit.loc "MIDNIGHT-MAP-PRIVACY-001"
            ("map privacy lowering: missing guard entry " ^ circuit.compact_name);
          circuit
      | Some guard ->
          if guard.body = [] then (
            composition_fail circuit.loc "MIDNIGHT-MAP-PRIVACY-002"
              ("map privacy lowering: empty guard entry " ^ circuit.compact_name);
            circuit)
          else { circuit with body = guard.body @ circuit.body }) map_ir.circuits
  in
  let declarations =
    List.fold_left (fun declarations (candidate : M.declaration) ->
      match List.find_opt (fun (existing : M.declaration) ->
        existing.compact_name = candidate.compact_name) declarations with
      | None -> declarations @ [candidate]
      | Some existing when same_declaration existing candidate -> declarations
      | Some _ ->
          composition_fail candidate.loc "MIDNIGHT-MAP-PRIVACY-003"
            ("map privacy lowering: conflicting declaration " ^ candidate.compact_name);
          declarations)
      map_ir.declarations privacy_ir.declarations
  in
  { map_ir with
    declarations;
    circuits;
    diagnostics =
      List.rev !composition_diagnostics
      @ privacy_ir.diagnostics @ map_ir.diagnostics }
