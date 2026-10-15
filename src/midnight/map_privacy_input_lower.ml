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
  let privacy_ir =
    Privacy_input_lower.lower_contract ~normalize_not_equal:true c.privacy
  in
  let map_ir = Map_input_lower.lower (Map_privacy_input.checked_map checked) in
  let privacy_entries =
    List.map (fun (circuit : M.circuit) -> circuit.compact_name, circuit)
      privacy_ir.circuits
  in
  let protected = Map_privacy_input.protected_map_entry_names checked in
  let circuits = List.map (fun (circuit : M.circuit) ->
    if not (List.mem circuit.compact_name protected) then circuit
    else match List.assoc_opt circuit.compact_name privacy_entries with
      | None -> failwith ("map privacy lowering: missing guard entry " ^ circuit.compact_name)
      | Some guard ->
          if guard.body = [] then
            failwith ("map privacy lowering: empty guard entry " ^ circuit.compact_name);
          { circuit with body = guard.body @ circuit.body }) map_ir.circuits
  in
  let declarations =
    List.fold_left (fun declarations (candidate : M.declaration) ->
      match List.find_opt (fun (existing : M.declaration) ->
        existing.compact_name = candidate.compact_name) declarations with
      | None -> declarations @ [candidate]
      | Some existing when same_declaration existing candidate -> declarations
      | Some _ -> failwith
          ("map privacy lowering: conflicting declaration " ^ candidate.compact_name))
      map_ir.declarations privacy_ir.declarations
  in
  { map_ir with
    declarations;
    circuits;
    diagnostics = privacy_ir.diagnostics @ map_ir.diagnostics }
