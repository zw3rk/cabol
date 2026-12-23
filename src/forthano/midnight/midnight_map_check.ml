(** Forthano map source admission over the shared typed
    {!Cabol_midnight.Map_input} boundary. *)

module S = Midnight_map_syntax
module M = Cabol_midnight.Map_input
type diagnostic = Cabol_midnight.Checked_input.diagnostic

let frontend = "forthano"
let prefix = "FORTHANO-MIDNIGHT-MAP"

let diag code message (span : S.span) : diagnostic =
  { Cabol_midnight.Checked_input.code; message; span }

let ms (s : S.span) : M.span =
  { filename = s.filename; line_start = s.line_start; col_start = s.col_start;
    line_end = s.line_end; col_end = s.col_end }

let normalize s =
  let b = Buffer.create (String.length s) in
  String.iter (fun c -> if c <> ' ' && c <> '\t' then Buffer.add_char b c) s;
  String.lowercase_ascii (Buffer.contents b)

let check (program : S.program) =
  let errors = ref [] in
  let fail code message span = errors := diag code message span :: !errors in
  let ordinal = ref 0 in
  let fresh () = let id = { M.frontend; ordinal = !ordinal } in incr ordinal; id in
  let target =
    let norm =
      let b = Buffer.create 16 in
      String.iter (fun c ->
        if c <> '-' && c <> '_' && c <> '#' && c <> ' ' then Buffer.add_char b c) program.S.target;
      String.uppercase_ascii (Buffer.contents b)
    in
    if norm = "MIDNIGHTZKIRV1" then M.Midnight_zkir_v1
    else (fail (prefix ^ "-TARGET") "Forthano Midnight map source requires a Midnight ZKIR V1 target" program.S.span;
          M.Unsupported_target program.S.target)
  in
  let ledger = program.S.ledger in
  if normalize ledger.S.typ <> "map<bytes32,uint64>" then
    fail (prefix ^ "-TYPE") "The public map cell is Map<Bytes32, Uint64>" ledger.S.span;
  List.iter (fun (d : S.decl) ->
    fail (prefix ^ "-TYPE") "Only one public map cell is admitted on this route" d.S.span)
    program.S.additional_ledgers;
  let map_id = fresh () in
  let declarations = ref [
    { M.id = map_id; name = ledger.S.name; value_type = M.Map_bytes32_uint64;
      storage = M.Public_ledger; initial_value = M.Empty_map;
      source_metadata = None; span = ms ledger.S.span } ] in
  let add_param params (d : S.decl) id value_type =
    params := (d.S.name, id, value_type) :: !params;
    declarations := { M.id; name = d.S.name; value_type;
                      storage = M.Public_argument; initial_value = M.No_initial_value;
                      source_metadata = None; span = ms d.S.span } :: !declarations
  in
  let entries =
    List.map (fun (circuit : S.circuit) ->
      let params = ref [] in
      let arguments =
        List.map (fun (d : S.decl) ->
          let id = fresh () in
          (match normalize d.S.typ with
           | "bytes32" ->
               add_param params d id M.Bytes32
           | "uint64" ->
               add_param params d id M.Uint64
           | _ ->
               fail (prefix ^ "-TYPE") "Map parameters are Bytes32 or Uint64" d.S.span;
               add_param params d id M.Bytes32);
          id) circuit.S.params
      in
      let find_param name span want =
        match List.find_opt (fun (n, _, _t) -> String.lowercase_ascii n = String.lowercase_ascii name) !params with
        | Some (_, id, t) when t = want -> Some id
        | Some (_, _, _) ->
            fail (prefix ^ "-PARAMETER") "Map parameter has the wrong type" span; None
        | None ->
            fail (prefix ^ "-UNKNOWN-REFERENCE") ("Unknown parameter " ^ name) span; None
      in
      let check_map name span =
        if String.lowercase_ascii name <> String.lowercase_ascii ledger.S.name then
          fail (prefix ^ "-MAP") "Statement must target the declared public map cell" span
      in
      let effects =
        List.map (fun stmt ->
          match stmt with
          | S.Insert_disc ins ->
              check_map ins.S.map ins.S.span;
              let key =
                match find_param ins.S.key ins.S.span M.Bytes32 with
                | Some id -> M.Reference (id, ms ins.S.span)
                | None -> M.Uint64_literal ("0", ms ins.S.span)
              in
              let value =
                match find_param ins.S.value ins.S.span M.Uint64 with
                | Some id -> M.Reference (id, ms ins.S.span)
                | None -> M.Uint64_literal ("0", ms ins.S.span)
              in
              M.Insert_disclosed { map = map_id; key; value; span = ms ins.S.span }
          | S.Return_read ret ->
              check_map ret.S.map ret.S.span;
              let key =
                match find_param ret.S.key ret.S.span M.Bytes32 with
                | Some id -> M.Reference (id, ms ret.S.span)
                | None -> M.Uint64_literal ("0", ms ret.S.span)
              in
              M.Return_uint64 { value = M.Map_read { map = map_id; key; span = ms ret.S.span };
                                span = ms ret.S.span }) circuit.S.body
      in
      let result_type =
        match List.rev circuit.S.body with
        | S.Return_read _ :: _ -> M.Uint64
        | _ -> M.Unit
      in
      { M.id = fresh (); name = circuit.S.name; arguments;
        effects; result_type; span = ms circuit.S.span }) program.S.circuits
  in
  if !errors <> [] then Error (List.rev !errors)
  else
    let contract =
      { M.frontend; name = program.S.name; target; map = map_id;
        additional_maps = []; declarations = List.rev !declarations; entries;
        span = ms program.S.span }
    in
    (match M.check contract with
     | Ok checked -> Ok checked
     | Error ds ->
         Error (List.map (fun (d : M.diagnostic) ->
           { Cabol_midnight.Checked_input.code = d.code; Cabol_midnight.Checked_input.message = d.message;
             span = { filename = d.span.filename; line_start = d.span.line_start;
                      col_start = d.span.col_start; line_end = d.span.line_end;
                      col_end = d.span.col_end } }) ds))

let check_source ~filename ~source =
  match S.parse ~filename source with
  | Ok program -> check program
  | Error ds -> Error ds

let claims_source ~filename ~source = S.claims_source ~filename ~source
