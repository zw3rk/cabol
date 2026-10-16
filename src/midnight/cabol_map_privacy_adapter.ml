type result =
  | Outside_subset
  | Invalid of Map_privacy_input.diagnostic list
  | Checked of Map_privacy_input.checked

module M = Midnight_ir

let of_ir ~target (ir : M.t) =
  if target <> Map_input.Midnight_zkir_v1 || ir.synthetic_values <> [] then
    Outside_subset
  else
    let maps = List.filter (fun (d : M.declaration) ->
      d.storage = M.Ledger && d.map_of <> None) ir.declarations in
    match maps with
    | map_decls when map_decls <> [] && List.length map_decls <= 2 ->
        let guarded = List.filter_map (fun (circuit : M.circuit) ->
          (* A transfer can have its own equal-key rejection before the first
             map access. Find the privacy guard by its witness and stop at the
             first following IF, leaving the complete map operation intact. *)
          let rec split saw_witness prefix = function
            | [] -> None
            | (M.If _ as statement) :: rest when saw_witness ->
                Some (List.rev (statement :: prefix), rest)
            | (M.HostCall { target; _ } as statement) :: rest ->
                let saw_witness = saw_witness ||
                  String.uppercase_ascii (String.map (function '_' -> '-' | ch -> ch) target)
                    = "GET-LOCAL-WITNESS" in
                split saw_witness (statement :: prefix) rest
            | statement :: rest -> split saw_witness (statement :: prefix) rest
          in
          match split false [] circuit.body with
          | Some (prefix, suffix) when List.exists (function M.HostCall _ -> true | _ -> false) prefix
              && suffix <> [] -> Some (circuit, prefix, suffix)
          | _ -> None) ir.circuits in
        (match guarded with
        | [ (guarded_circuit, privacy_body, map_body) ] ->
            let key_arg = match guarded_circuit.public_args with
              | key :: _ when key.value_type.compact_type = "Bytes<32>" -> Some key
              | _ -> None in
            (match key_arg with
            | None -> Outside_subset
            | Some key ->
                let map_names = List.map (fun (map_decl : M.declaration) -> map_decl.compact_name) map_decls @
                  (ir.circuits |> List.concat_map (fun (c : M.circuit) ->
                    List.map (fun (d : M.declaration) -> d.compact_name) c.public_args))
                  |> List.sort_uniq String.compare in
                let map_declarations = List.filter (fun (d : M.declaration) ->
                  List.exists (fun (map_decl : M.declaration) -> d.compact_name = map_decl.compact_name) map_decls
                  || (d.storage = M.Linkage && List.mem d.compact_name map_names)) ir.declarations in
                let map_circuits = List.map (fun (c : M.circuit) ->
                  if c.compact_name = guarded_circuit.compact_name then
                    { c with body = map_body }
                  else c) ir.circuits in
                let map_ir = { ir with declarations = map_declarations;
                  circuits = map_circuits } in
                let privacy_declarations = List.filter (fun (d : M.declaration) ->
                  not (List.exists (fun (map_decl : M.declaration) ->
                    d.compact_name = map_decl.compact_name) map_decls)
                  && (d.storage <> M.Linkage || d.compact_name = key.compact_name)) ir.declarations in
                let privacy_circuit = { guarded_circuit with
                  public_args = [ key ]; return_type = "[]"; body = privacy_body } in
                let privacy_ir = { ir with declarations = privacy_declarations;
                  circuits = [ privacy_circuit ] } in
                let map_result = Cabol_map_adapter.of_ir ~target map_ir in
                let privacy_result = Cabol_privacy_adapter.contract_of_ir privacy_ir in
                (match map_result, privacy_result with
                | Cabol_map_adapter.Checked checked_map,
                  Cabol_privacy_adapter.Typed_contract privacy ->
                    (match Map_privacy_input.check { privacy; map = Map_input.contract checked_map } with
                    | Ok checked -> Checked checked
                    | Error diagnostics -> Invalid diagnostics)
                | Cabol_map_adapter.Invalid diagnostics, _ ->
                    Invalid (List.map (fun (d : Map_input.diagnostic) ->
                      { Map_privacy_input.code = d.code; message = d.message;
                        span = { Privacy_input.filename = d.span.filename;
                          line_start = d.span.line_start; col_start = d.span.col_start;
                          line_end = d.span.line_end; col_end = d.span.col_end } }) diagnostics)
                | _, Cabol_privacy_adapter.Contract_invalid diagnostics ->
                    Invalid (List.map (fun (d : Privacy_input.diagnostic) ->
                      { Map_privacy_input.code = d.code; message = d.message; span = d.span }) diagnostics)
                | _ -> Outside_subset))
        | _ -> Outside_subset)
    | _ -> Outside_subset
