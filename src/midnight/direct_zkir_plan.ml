open Midnight_ir

(* MZK-O R9: the balanced-paren strip chain lives at the top (moved
   verbatim from below) so the atomic decl/synthetic lookups can
   strip-and-retry on parenthesized atoms. *)
let trim = String.trim

let strip_wrapping left right text =
  let text = trim text in
  let len = String.length text in
  if len >= 2 && text.[0] = left && text.[len - 1] = right then
    Some (String.sub text 1 (len - 2))
  else None

let find_matching_paren text open_idx =
  let len = String.length text in
  let rec loop i depth in_string escaped =
    if i >= len then None
    else
      let ch = text.[i] in
      if in_string then
        if escaped then loop (i + 1) depth true false
        else if ch = '\\' then loop (i + 1) depth true true
        else if ch = '"' then loop (i + 1) depth false false
        else loop (i + 1) depth true false
      else
        match ch with
        | '"' -> loop (i + 1) depth true false
        | '(' -> loop (i + 1) (depth + 1) false false
        | ')' ->
            let depth = depth - 1 in
            if depth = 0 then Some i else loop (i + 1) depth false false
        | _ -> loop (i + 1) depth false false
  in
  if open_idx < len && text.[open_idx] = '(' then
    loop open_idx 0 false false
  else None

let rec strip_balanced_outer_parens text =
  let text = trim text in
  match strip_wrapping '(' ')' text with
  | None -> text
  | Some inner -> (
      match find_matching_paren text 0 with
      | Some idx when idx = String.length text - 1 ->
          strip_balanced_outer_parens inner
      | _ -> text)

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let unique_strings values =
  let seen = Hashtbl.create 16 in
  values
  |> List.filter (fun value ->
         if Hashtbl.mem seen value then false
         else (
           Hashtbl.add seen value ();
           true))

let names_for_storage storage (ir : t) =
  let names = Hashtbl.create 16 in
  ir.declarations
  |> List.iter (fun (decl : declaration) ->
         if decl.storage = storage then
           Hashtbl.replace names decl.compact_name ());
  names

(* MZK-O R9: parenthesized atoms. The Compact producer wraps some
   operands in redundant parens (dynamic_loop_and emits
   (__active && (__cond))); the decl/synthetic tables are keyed by bare
   name, so both atomic lookups strip one layer of balanced outer
   parens and retry before reporting a miss. *)
let find_decl_by_compact (ir : t) name : declaration option =
  match
    List.find_opt
      (fun (decl : declaration) -> String.equal decl.compact_name name)
      ir.declarations
  with
  | Some _ as hit -> hit
  | None -> (
      let stripped = strip_balanced_outer_parens name in
      if String.equal stripped name then None
      else
        List.find_opt
          (fun (decl : declaration) -> String.equal decl.compact_name stripped)
          ir.declarations)

let string_starts_with text prefix =
  let text_len = String.length text in
  let prefix_len = String.length prefix in
  text_len >= prefix_len && String.sub text 0 prefix_len = prefix

let index_of_char_from text start needle =
  let rec loop idx =
    if idx >= String.length text then None
    else if text.[idx] = needle then Some idx
    else loop (idx + 1)
  in
  loop start

let decimal_int text =
  let len = String.length text in
  if len = 0 then None
  else
    let rec all_digits idx =
      if idx >= len then true
      else
        let ch = text.[idx] in
        ch >= '0' && ch <= '9' && all_digits (idx + 1)
    in
    if all_digits 0 then int_of_string_opt text else None

type decimal_integer_literal = {
  literal_text : string;
  literal_negative : bool;
  literal_digits : string;
}

let all_decimal_digits text =
  let len = String.length text in
  len > 0
  &&
  let rec loop idx =
    if idx >= len then true
    else
      let ch = text.[idx] in
      ch >= '0' && ch <= '9' && loop (idx + 1)
  in
  loop 0

let normalize_decimal_digits digits =
  let len = String.length digits in
  let rec first_nonzero idx =
    if idx >= len then None
    else if digits.[idx] = '0' then first_nonzero (idx + 1)
    else Some idx
  in
  match first_nonzero 0 with
  | None -> "0"
  | Some idx -> String.sub digits idx (len - idx)

let parse_decimal_integer_literal text =
  let text = String.trim text in
  let len = String.length text in
  if len = 0 then None
  else
    let negative = text.[0] = '-' in
    let digits =
      if negative then String.sub text 1 (len - 1) else text
    in
    if all_decimal_digits digits then
      let literal_digits = normalize_decimal_digits digits in
      let literal_text =
        if negative then "-" ^ literal_digits else literal_digits
      in
      Some { literal_text; literal_negative = negative; literal_digits }
    else None

let uint64_max_decimal = "18446744073709551615"

let decimal_digits_leq left right =
  let left = normalize_decimal_digits left in
  let right = normalize_decimal_digits right in
  let left_len = String.length left in
  let right_len = String.length right in
  left_len < right_len || (left_len = right_len && String.compare left right <= 0)

let decimal_literal_fits_uint64 literal =
  (not literal.literal_negative)
  && decimal_digits_leq literal.literal_digits uint64_max_decimal

let uint_literal_json literal =
  match int_of_string_opt literal.literal_text with
  | Some value -> `Int value
  | None -> `Intlit literal.literal_text

let compute_occurs_index_pairs (ir : t) =
  let seen = Hashtbl.create 16 in
  let add source_name =
    let compact_name = compact_name_of_identifier source_name in
    if Hashtbl.mem seen compact_name then None
    else (
      Hashtbl.add seen compact_name ();
      Some (source_name, compact_name))
  in
  let declaration_entries =
    ir.declarations
    |> List.concat_map (fun (decl : declaration) ->
           match decl.occurs with
           | Some (_, indexed_by) ->
               let default_index_name = decl.source_name ^ "-IDX" in
               [ indexed_by; Some default_index_name ]
               |> List.filter_map (function
                    | None -> None
                    | Some index_name -> add index_name)
           | None -> [])
  in
  let source_search_entries =
    ir.synthetic_values
    |> List.filter_map (fun (value : synthetic_value) ->
           match value.synthetic_kind with
           | OccursIndex -> add value.synthetic_source_name
  | LoopTemp -> None)
  in
  declaration_entries @ source_search_entries

type synthetic_value_entry = {
  synthetic_entry_source_name : string;
  synthetic_entry_compact_name : string;
  synthetic_entry_type : string;
  synthetic_entry_storage : string;
  synthetic_entry_kind : string;
}

let synthetic_occurs_index_value_entry (source_name, compact_name) =
  {
    synthetic_entry_source_name = source_name;
    synthetic_entry_compact_name = compact_name;
    synthetic_entry_type = "Uint<64>";
    synthetic_entry_storage = "working";
    synthetic_entry_kind = "occurs-index";
  }

let occurs_snapshot_entry_for_name (ir : t) name =
  ir.declarations
  |> List.find_map (fun (decl : declaration) ->
         match decl.occurs with
         | Some (count, _indexed_by)
           when decl.storage = Working && decl.map_of = None ->
             let prefix = decl.compact_name ^ "__occurs_" in
             if not (string_starts_with name prefix) then None
             else
               let rest =
                 String.sub name (String.length prefix)
                   (String.length name - String.length prefix)
               in
               (match index_of_char_from rest 0 '_' with
               | None -> None
               | Some slot_end -> (
                   let slot_text = String.sub rest 0 slot_end in
                   let marker = "_snapshot_" in
                   let after_slot =
                     String.sub rest slot_end
                       (String.length rest - slot_end)
                   in
                   if not (string_starts_with after_slot marker) then None
                   else
                     let counter_text =
                       String.sub after_slot (String.length marker)
                         (String.length after_slot - String.length marker)
                     in
                     match (decimal_int slot_text, decimal_int counter_text) with
                     | Some slot, Some _counter when slot >= 1 && slot <= count ->
                         Some
                           {
                             synthetic_entry_source_name =
                               Printf.sprintf "%s(%d)-SNAPSHOT" decl.source_name
                                 slot;
                             synthetic_entry_compact_name = name;
                             synthetic_entry_type = decl.value_type.compact_type;
                             synthetic_entry_storage = "working";
                             synthetic_entry_kind = "occurs-snapshot";
                           }
                     | _ -> None))
         | _ -> None)

let expression_identifier_candidates expr =
  expr.compact :: Compact_gen.identifiers_in_compact expr.compact

let rec snapshot_name_candidates_of_statement = function
  | Assign { target; source; _ } ->
      expression_identifier_candidates target
      @ expression_identifier_candidates source
  | MapInsert { map_name; key; value; _ } ->
      map_name
      :: (expression_identifier_candidates key
         @ expression_identifier_candidates value)
  | If { condition; then_body; else_body; _ } ->
      expression_identifier_candidates condition
      @ List.concat_map snapshot_name_candidates_of_statement then_body
      @ List.concat_map snapshot_name_candidates_of_statement else_body
  | HostCall { args; returning; _ } ->
      List.concat_map expression_identifier_candidates args
      @ Option.value
          (Option.map expression_identifier_candidates returning)
          ~default:[]
  | Display { message; _ } -> expression_identifier_candidates message
  | Return { value; _ } -> expression_identifier_candidates value
  | Reject _ | ExitCircuit _ -> []

let synthetic_occurs_snapshot_entries_for_circuit ir (circuit : circuit) =
  let seen = Hashtbl.create 16 in
  circuit.body
  |> List.concat_map snapshot_name_candidates_of_statement
  |> List.filter_map (fun name ->
         if Hashtbl.mem seen name then None
         else (
           Hashtbl.add seen name ();
           occurs_snapshot_entry_for_name ir name))

(* MZK-O S2/S3: loop/inspect temporaries minted by fresh_loop_temp and
   registered in ir.synthetic_values with kind LoopTemp. Declared here as
   working-storage synthetic values so temp references classify as
   "reference", temp targets get exact types, and type hints propagate
   from the registered target types. *)
let compute_loop_temp_entries (ir : t) =
  (* Counters restart per entry point, so two circuits can mint the same
     temp name; dedup first-wins to match the table lookup below. A
     same-name/different-type collision mis-types at worst, which the
     plan's type-equality checks turn into a named deferral, never a
     silent lowering. *)
  let seen = Hashtbl.create 32 in
  ir.synthetic_values
  |> List.filter_map (fun (value : synthetic_value) ->
         match value.synthetic_kind with
         | LoopTemp
           when not (Hashtbl.mem seen value.synthetic_compact_name) ->
             Hashtbl.add seen value.synthetic_compact_name ();
             Some
               {
                 synthetic_entry_source_name = value.synthetic_source_name;
                 synthetic_entry_compact_name = value.synthetic_compact_name;
                 synthetic_entry_type = value.synthetic_type;
                 synthetic_entry_storage =
                   storage_to_string value.synthetic_storage;
                 synthetic_entry_kind = "loop-temp";
               }
         | LoopTemp | OccursIndex -> None)

(* MZK-O S2/S3 perf: the builders above run in the expression-
   classification hot loop (expression_type / is_known_value_name) and
   each rebuild scans the whole synthetic_values list. With hundreds of
   registered loop temps a fresh rebuild per lookup turns planning
   quadratic (dynamic VARYING probes never finished). Cache the tables
   per physical IR; IRs are immutable after lowering, so physical
   identity is a sound cache key, and every fresh compile misses exactly
   once. *)
type synthetic_entry_tables = {
  occurs_index_pairs : (string * string) list;
  loop_temp_entries : synthetic_value_entry list;
  loop_temp_by_compact : (string, synthetic_value_entry) Hashtbl.t;
}

let synthetic_entry_tables_cache : (t * synthetic_entry_tables) option ref =
  ref None

let synthetic_entry_tables (ir : t) =
  match !synthetic_entry_tables_cache with
  | Some (cached_ir, tables) when cached_ir == ir -> tables
  | _ ->
      let loop_temp_entries = compute_loop_temp_entries ir in
      let loop_temp_by_compact = Hashtbl.create (max 16 (List.length loop_temp_entries)) in
      loop_temp_entries
      |> List.iter (fun entry ->
             Hashtbl.replace loop_temp_by_compact
               entry.synthetic_entry_compact_name entry);
      let tables =
        {
          occurs_index_pairs = compute_occurs_index_pairs ir;
          loop_temp_entries;
          loop_temp_by_compact;
        }
      in
      synthetic_entry_tables_cache := Some (ir, tables);
      tables

let synthetic_occurs_index_entries ir =
  (synthetic_entry_tables ir).occurs_index_pairs

let synthetic_loop_temp_entries ir =
  (synthetic_entry_tables ir).loop_temp_entries

let synthetic_value_entry_by_compact ir name =
  let find name =
    match
      synthetic_occurs_index_entries ir
      |> List.find_opt (fun (_source_name, compact_name) ->
             String.equal compact_name name)
    with
    | Some entry -> Some (synthetic_occurs_index_value_entry entry)
    | None -> (
        match
          Hashtbl.find_opt (synthetic_entry_tables ir).loop_temp_by_compact
            name
        with
        | Some entry -> Some entry
        | None -> occurs_snapshot_entry_for_name ir name)
  in
  match find name with
  | Some _ as hit -> hit
  | None -> (
      let stripped = strip_balanced_outer_parens name in
      if String.equal stripped name then None else find stripped)

let is_known_value_name ir name =
  Option.is_some (find_decl_by_compact ir name)
  || Option.is_some (synthetic_value_entry_by_compact ir name)

let expression_references_names names expr =
  Compact_gen.identifiers_in_compact expr.compact
  |> List.filter (fun name -> Hashtbl.mem names name)
  |> unique_strings

let expr_read_reasons _witness_names _expr =
  []

let host_call_return_reasons ledger_names witness_names = function
  | None -> [ "witness-callback" ]
  | Some returning ->
      let ledger_refs = expression_references_names ledger_names returning in
      let witness_refs = expression_references_names witness_names returning in
      if ledger_refs <> [] then [ "ledger-state" ]
      else if witness_refs <> [] then []
      else [ "witness-callback" ]

let assignment_target_reasons ledger_names _witness_names ~disclosure target =
  let ledger_refs = expression_references_names ledger_names target in
  if ledger_refs = [] then
    if disclosure then [ "disclosure-boundary" ] else []
  else if disclosure then []
  else [ "ledger-state" ]

let map_insert_target_reasons ledger_names ~disclosure map_name =
  if Hashtbl.mem ledger_names map_name then
    if disclosure then [] else [ "ledger-state" ]
  else if disclosure then [ "disclosure-boundary" ]
  else []

let rec statement_reasons ledger_names witness_names = function
  | Assign { target; source; disclosure; _ } ->
      assignment_target_reasons ledger_names witness_names ~disclosure target
      @ expr_read_reasons witness_names source
  | MapInsert { map_name; key; value; disclosure; _ } ->
      map_insert_target_reasons ledger_names ~disclosure map_name
      @ expr_read_reasons witness_names key
      @ expr_read_reasons witness_names value
  | If { condition; then_body; else_body; _ } ->
      expr_read_reasons witness_names condition
      @ (then_body |> List.concat_map (statement_reasons ledger_names witness_names))
      @ (else_body |> List.concat_map (statement_reasons ledger_names witness_names))
  | HostCall { args; returning; _ } ->
      (args |> List.concat_map (expr_read_reasons witness_names))
      @ host_call_return_reasons ledger_names witness_names returning
  | Display { message; _ } -> expr_read_reasons witness_names message
  | Return { value; _ } -> expr_read_reasons witness_names value
  | Reject _ -> []
  | ExitCircuit _ -> []

let reasons_for_circuit ledger_names witness_names (circuit : circuit) =
  circuit.body
  |> List.concat_map (statement_reasons ledger_names witness_names)
  |> unique_strings

let eligibility_rows (ir : t) =
  let ledger_names = names_for_storage Ledger ir in
  let witness_names = names_for_storage Witness ir in
  ir.circuits
  |> List.map (fun circuit ->
         ( circuit,
           reasons_for_circuit ledger_names witness_names circuit ))

let eligible_circuit_names (rows : (circuit * string list) list) =
  rows
  |> List.filter_map (fun ((circuit : circuit), reasons) ->
         if reasons = [] then Some circuit.compact_name else None)

let ineligible_circuit_names (rows : (circuit * string list) list) =
  rows
  |> List.filter_map (fun ((circuit : circuit), reasons) ->
         if reasons = [] then None else Some circuit.compact_name)

let circuit_eligibility_json (circuit, reasons) =
  `Assoc
    [
      ("sourceName", `String circuit.source_name);
      ("compactName", `String circuit.compact_name);
      ("eligible", `Bool (reasons = []));
      ("reasons", string_list_json reasons);
      ( "publicArgs",
        string_list_json
          (List.map
             (fun (decl : declaration) -> decl.compact_name)
             circuit.public_args) );
      ("returnType", `String circuit.return_type);
    ]

let eligibility_json ?plan_artifact ?boundary_artifact ?draft_artifact
    ?wire_program_artifact ?encoder_input_artifact ?raw_preview_artifact
    ?raw_encoder_artifact ?raw_text_candidate_artifact ?raw_artifact_artifact
    ?comparison_artifact ir =
  let rows = eligibility_rows ir in
  let eligible_names = eligible_circuit_names rows in
  let ineligible_names = ineligible_circuit_names rows in
  let candidate_available = eligible_names <> [] in
  let opt_string name = function
    | None -> []
    | Some value -> [ (name, `String value) ]
  in
  let artifact_or_null = function
    | None -> `Null
    | Some value -> `String value
  in
  let stage_availability =
    `Assoc
      [
        ("plan", `Bool candidate_available);
        ("boundary", `Bool candidate_available);
        ("draft", `Bool candidate_available);
        ("wireProgram", `Bool candidate_available);
        ("encoderInput", `Bool candidate_available);
        ("rawPreview", `Bool candidate_available);
        ("rawEncoder", `Bool candidate_available);
        ("rawTextCandidate", `Bool candidate_available);
        ("rawArtifact", `Bool candidate_available);
        ("comparison", `Bool candidate_available);
      ]
  in
  `Assoc
    ([
       ("version", `Int 1);
       ("analysisScope", `String "deterministic-boundary-circuit");
       ("directEmitterAvailable", `Bool false);
       ("directHandoffStage", `String "experimental-raw-artifact");
       ("directHandoffArtifact", artifact_or_null raw_artifact_artifact);
       ("directHandoffStageAvailable", `Bool candidate_available);
       ("stageAvailability", stage_availability);
       ("planAvailable", `Bool candidate_available);
       ("draftAvailable", `Bool candidate_available);
       ("wireProgramAvailable", `Bool candidate_available);
       ("encoderInputAvailable", `Bool candidate_available);
       ("rawPreviewAvailable", `Bool candidate_available);
       ("rawEncoderAvailable", `Bool candidate_available);
       ("rawTextCandidateAvailable", `Bool candidate_available);
       ("rawArtifactAvailable", `Bool candidate_available);
       ("comparisonAvailable", `Bool candidate_available);
       ("eligibleCircuits", string_list_json eligible_names);
       ("ineligibleCircuits", string_list_json ineligible_names);
     ]
    @ opt_string "planArtifact" plan_artifact
    @ opt_string "boundaryArtifact" boundary_artifact
    @ opt_string "draftArtifact" draft_artifact
    @ opt_string "wireProgramArtifact" wire_program_artifact
    @ opt_string "encoderInputArtifact" encoder_input_artifact
    @ opt_string "rawPreviewArtifact" raw_preview_artifact
    @ opt_string "rawEncoderArtifact" raw_encoder_artifact
    @ opt_string "rawTextCandidateArtifact" raw_text_candidate_artifact
    @ opt_string "rawArtifactArtifact" raw_artifact_artifact
    @ opt_string "comparisonArtifact" comparison_artifact
    @ [ ("circuits", `List (List.map circuit_eligibility_json rows)) ])

let compact_type_starts_with compact_type prefix =
  let prefix_len = String.length prefix in
  String.length compact_type >= prefix_len
  && String.sub compact_type 0 prefix_len = prefix

let split_pad_args text =
  let len = String.length text in
  let rec loop idx in_string escaped =
    if idx >= len then None
    else
      let ch = text.[idx] in
      if in_string then
        if escaped then loop (idx + 1) true false
        else if ch = '\\' then loop (idx + 1) true true
        else if ch = '"' then loop (idx + 1) false false
        else loop (idx + 1) true false
      else
        match ch with
        | '"' -> loop (idx + 1) true false
        | ',' ->
            let left = String.sub text 0 idx |> String.trim in
            let right =
              String.sub text (idx + 1) (len - idx - 1) |> String.trim
            in
            Some (left, right)
        | _ -> loop (idx + 1) false false
  in
  loop 0 false false

let is_digit ch = ch >= '0' && ch <= '9'

let compact_string_literal_payload compact =
  let compact = String.trim compact in
  let len = String.length compact in
  if len < 2 || compact.[0] <> '"' || compact.[len - 1] <> '"' then None
  else
    let payload = Buffer.create (len - 2) in
    let add ch =
      Buffer.add_char payload ch;
      true
    in
    let rec loop idx =
      if idx >= len - 1 then Some (Buffer.contents payload)
      else
        match compact.[idx] with
        | '"' -> None
        | '\\' ->
            if idx + 1 >= len - 1 then None
            else (
              match compact.[idx + 1] with
              | 'n' -> if add '\n' then loop (idx + 2) else None
              | 't' -> if add '\t' then loop (idx + 2) else None
              | 'r' -> if add '\r' then loop (idx + 2) else None
              | 'b' -> if add '\b' then loop (idx + 2) else None
              | '\\' -> if add '\\' then loop (idx + 2) else None
              | '"' -> if add '"' then loop (idx + 2) else None
              | '\'' -> if add '\'' then loop (idx + 2) else None
              | d
                when is_digit d && idx + 3 < len - 1
                     && is_digit compact.[idx + 2]
                     && is_digit compact.[idx + 3] -> (
                  let code =
                    int_of_string
                      (String.sub compact (idx + 1) 3)
                  in
                  match Char.chr code with
                  | ch -> if add ch then loop (idx + 4) else None
                  | exception Invalid_argument _ -> None)
              | _ -> None)
        | ch ->
            if add ch then loop (idx + 1) else None
    in
    loop 1

let parse_pad_bytes compact =
  let compact = String.trim compact in
  let prefix = "pad(" in
  let prefix_len = String.length prefix in
  if
    String.length compact > prefix_len
    && String.sub compact 0 prefix_len = prefix
    && compact.[String.length compact - 1] = ')'
  then
    let args_text =
      String.sub compact prefix_len
        (String.length compact - prefix_len - 1)
    in
    match split_pad_args args_text with
    | Some (width_text, payload) -> (
        match int_of_string_opt width_text with
        | None -> None
        | Some width ->
            let payload_len = String.length payload in
            let payload =
              if
                payload_len >= 2
                && payload.[0] = '"'
                && payload.[payload_len - 1] = '"'
              then Option.value (compact_string_literal_payload payload) ~default:payload
              else payload
            in
            Some (width, payload))
    | None -> None
  else None

let split_top_level_commas text =
  let len = String.length text in
  let pieces = ref [] in
  let start = ref 0 in
  let paren_depth = ref 0 in
  let bracket_depth = ref 0 in
  let angle_depth = ref 0 in
  let in_string = ref false in
  let escaped = ref false in
  let push_piece end_idx =
    let piece = String.sub text !start (end_idx - !start) |> trim in
    if piece <> "" then pieces := piece :: !pieces;
    start := end_idx + 1
  in
  for i = 0 to len - 1 do
    let ch = text.[i] in
    if !in_string then (
      if !escaped then escaped := false
      else if ch = '\\' then escaped := true
      else if ch = '"' then in_string := false)
    else (
      match ch with
      | '"' -> in_string := true
      | '(' -> incr paren_depth
      | ')' -> decr paren_depth
      | '[' -> incr bracket_depth
      | ']' -> decr bracket_depth
      | '<' -> incr angle_depth
      | '>' -> decr angle_depth
      | ','
        when !paren_depth = 0 && !bracket_depth = 0 && !angle_depth = 0 ->
          push_piece i
      | _ -> ())
  done;
  push_piece len;
  List.rev !pieces

let split_compact_vector_items text =
  match split_top_level_commas text with
  | [ single ] when String.contains single ',' ->
      single |> String.split_on_char ',' |> List.map trim
      |> List.filter (fun item -> item <> "")
  | items -> items

let strip_spread_prefix item =
  let item = trim item in
  if String.length item >= 3 && String.sub item 0 3 = "..." then
    Some (String.sub item 3 (String.length item - 3) |> trim)
  else None

type bytes_concat_parse = {
  bytes_concat_components : string list;
  bytes_concat_component_shapes_supported : bool;
}

let parse_bytes_concat compact =
  let compact = trim compact in
  let prefix = "Bytes[" in
  let prefix_len = String.length prefix in
  if
    String.length compact > prefix_len
    && String.sub compact 0 prefix_len = prefix
    && compact.[String.length compact - 1] = ']'
  then
    let inner =
      String.sub compact prefix_len
        (String.length compact - prefix_len - 1)
    in
    let items = split_top_level_commas inner in
    let components =
      items
      |> List.map (fun item ->
             match strip_spread_prefix item with
             | Some component -> (component, true)
             | None -> (trim item, false))
    in
    Some
      {
        bytes_concat_components = List.map fst components;
        bytes_concat_component_shapes_supported =
          List.for_all snd components;
      }
  else None

let find_matching_angle text open_idx =
  let len = String.length text in
  let depth = ref 0 in
  let result = ref None in
  let i = ref open_idx in
  while !i < len && !result = None do
    (match text.[!i] with
    | '<' -> incr depth
    | '>' ->
        decr depth;
        if !depth = 0 then result := Some !i
    | _ -> ());
    incr i
  done;
  !result

let parse_persistent_hash compact =
  let prefix = "persistentHash<" in
  let prefix_len = String.length prefix in
  if
    String.length compact > prefix_len
    && String.sub compact 0 prefix_len = prefix
  then
    match find_matching_angle compact (prefix_len - 1) with
    | None -> None
    | Some close_angle ->
        let type_text =
          String.sub compact prefix_len (close_angle - prefix_len)
        in
        let rest_start = close_angle + 1 in
        if
          rest_start >= String.length compact
          || compact.[rest_start] <> '('
          || compact.[String.length compact - 1] <> ')'
        then None
        else
          let args_text =
            String.sub compact (rest_start + 1)
              (String.length compact - rest_start - 2)
            |> trim
          in
          let type_args =
            match strip_wrapping '[' ']' type_text with
            | Some inner -> split_compact_vector_items inner
            | None -> [ trim type_text ]
          in
          let arg_values =
            match strip_wrapping '[' ']' args_text with
            | Some inner -> split_compact_vector_items inner
            | None -> [ args_text ]
          in
          Some (type_args, arg_values)
  else None

let find_matching_bracket text open_idx =
  let len = String.length text in
  let rec loop i depth in_string escaped =
    if i >= len then None
    else
      let ch = text.[i] in
      if in_string then
        if escaped then loop (i + 1) depth true false
        else if ch = '\\' then loop (i + 1) depth true true
        else if ch = '"' then loop (i + 1) depth false false
        else loop (i + 1) depth true false
      else
        match ch with
        | '"' -> loop (i + 1) depth true false
        | '[' -> loop (i + 1) (depth + 1) false false
        | ']' ->
            let depth = depth - 1 in
            if depth = 0 then Some i else loop (i + 1) depth false false
        | _ -> loop (i + 1) depth false false
  in
  if open_idx < len && text.[open_idx] = '[' then
    loop open_idx 0 false false
  else None

let parse_compact_call compact =
  let compact = strip_balanced_outer_parens compact in
  match String.index_opt compact '(' with
  | None -> None
  | Some paren_start -> (
      match find_matching_paren compact paren_start with
      | Some close_paren when close_paren = String.length compact - 1 ->
          let name = String.sub compact 0 paren_start |> trim in
          let args =
            String.sub compact (paren_start + 1)
              (close_paren - paren_start - 1)
            |> split_top_level_commas
          in
          if name = "" then None else Some (name, args)
      | _ -> None)

type argument_type_policy = Exact_type of string | Bytes_type
type data_constr_index_policy = No_index | Literal_non_negative_index

let data_constr_signature = function
  | "data_constr_tag" ->
      Some ("Uint<64>", [ Exact_type "Field" ], No_index)
  | "data_constr_field_int" ->
      Some ("Uint<64>", [ Exact_type "Field"; Exact_type "Uint<64>" ], Literal_non_negative_index)
  | "data_constr_field_bytes" ->
      Some ("Bytes<32>", [ Exact_type "Field"; Exact_type "Uint<64>" ], Literal_non_negative_index)
  | "data_constr_field_data" ->
      Some ("Field", [ Exact_type "Field"; Exact_type "Uint<64>" ], Literal_non_negative_index)
  | _ -> None

let data_constr_result_type name =
  data_constr_signature name |> Option.map (fun (result_type, _, _) -> result_type)

let parse_data_constr_call compact =
  match parse_compact_call compact with
  | Some (name, args) -> (
      match data_constr_result_type name with
      | Some result_type -> Some (name, result_type, args)
      | None -> None)
  | None -> None

let compact_type_is_bytes type_name =
  let prefix = "Bytes<" in
  let prefix_len = String.length prefix in
  String.length type_name > prefix_len
  && String.sub type_name 0 prefix_len = prefix
  && type_name.[String.length type_name - 1] = '>'

let direct_identity_type_supported compact_type =
  String.equal compact_type "Boolean"
  || String.equal compact_type "Uint<64>"
  || String.equal compact_type "Field"
  || compact_type_is_bytes compact_type

let identity_type_argument name =
  let prefix = "identity<" in
  let prefix_len = String.length prefix in
  if
    String.length name > prefix_len
    && String.sub name 0 prefix_len = prefix
    && name.[String.length name - 1] = '>'
  then
    match find_matching_angle name (prefix_len - 1) with
    | Some close_idx when close_idx = String.length name - 1 ->
        let typ =
          String.sub name prefix_len (close_idx - prefix_len) |> String.trim
        in
        if typ = "" then None else Some typ
    | _ -> None
  else None

let argument_type_matches policy actual =
  match policy with
  | Exact_type expected -> String.equal expected actual
  | Bytes_type -> compact_type_is_bytes actual

let argument_types_match policies actuals =
  List.length policies = List.length actuals
  && List.for_all2 argument_type_matches policies actuals

let data_constr_call_unsupported_reasons name args arg_types =
  match data_constr_signature name with
  | None -> [ "unsupported-data-constr-call" ]
  | Some (_result_type, arg_policies, index_policy) ->
      if List.length args <> List.length arg_policies then
        [ "unsupported-data-constr-call-arity" ]
      else if not (argument_types_match arg_policies arg_types) then
        [ "unsupported-data-constr-argument-type" ]
      else
        match index_policy with
        | No_index -> []
        | Literal_non_negative_index -> (
            match args with
            | [ _data; index ] -> (
                match int_of_string_opt (trim index) with
                | Some index when index >= 0 -> []
                | _ -> [ "unsupported-data-constr-field-index" ])
            | _ -> [ "unsupported-data-constr-call-arity" ])

let data_constr_byte_width_context_reasons ~has_type_hint name =
  if String.equal name "data_constr_field_bytes" && not has_type_hint then
    [ "unsupported-data-constr-byte-width-context" ]
  else []

let parse_map_lookup compact =
  let suffix = ".lookup" in
  let suffix_len = String.length suffix in
  match parse_compact_call compact with
  | Some (name, [ key ]) ->
      let name_len = String.length name in
      if
        name_len > suffix_len
        && String.sub name (name_len - suffix_len) suffix_len = suffix
      then
        let receiver = String.sub name 0 (name_len - suffix_len) |> trim in
        if receiver = "" then None else Some (receiver, key)
      else None
  | _ -> None

let parse_property_access property compact =
  let compact = strip_balanced_outer_parens compact in
  let suffix = "." ^ property in
  let suffix_len = String.length suffix in
  let compact_len = String.length compact in
  if
    compact_len > suffix_len
    && String.sub compact (compact_len - suffix_len) suffix_len = suffix
  then
    let receiver = String.sub compact 0 (compact_len - suffix_len) |> trim in
    if receiver = "" then None else Some receiver
  else None

let parse_length_property compact = parse_property_access "length" compact

let parse_includes_call compact =
  let suffix = ".includes" in
  let suffix_len = String.length suffix in
  match parse_compact_call compact with
  | Some (name, [ needle ]) ->
      let name_len = String.length name in
      if
        name_len > suffix_len
        && String.sub name (name_len - suffix_len) suffix_len = suffix
      then
        let receiver = String.sub name 0 (name_len - suffix_len) |> trim in
        if receiver = "" then None else Some (receiver, needle)
      else None
  | _ -> None

let parse_function_call compact =
  match parse_compact_call compact with
  | Some (name, args) when not (String.contains name '.') -> Some (name, args)
  | _ -> None

let function_call_signature name =
  match identity_type_argument name with
  | Some typ when direct_identity_type_supported typ ->
      Some (typ, [ Exact_type typ ])
  | Some _ -> None
  | None -> (
      match name with
      | "sha256" | "sha_256" | "sha2_256" | "sha3_256" | "blake2b_256"
      | "keccak_256" ->
          Some ("Bytes<32>", [ Bytes_type ])
      | "blake2b_224" -> Some ("Bytes<28>", [ Bytes_type ])
      | "verify_ed25519" | "verify_ed25519_signature"
      | "verify_ecdsa_secp256k1" | "verify_ecdsa_secp256k1_signature"
      | "verify_schnorr_secp256k1" | "verify_schnorr_secp256k1_signature" ->
          Some ("Boolean", [ Bytes_type; Bytes_type; Bytes_type ])
      | _ -> None)

let function_call_result_type name =
  function_call_signature name |> Option.map fst

let function_call_unsupported_reasons name args arg_types =
  match function_call_signature name with
  | None -> [ "unsupported-function-call" ]
  | Some (_result_type, arg_policies) ->
      if List.length args <> List.length arg_policies then
        [ "unsupported-function-call-arity" ]
      else if argument_types_match arg_policies arg_types then []
      else [ "unsupported-function-call-argument-type" ]

let parse_index_access compact =
  let compact = strip_balanced_outer_parens compact in
  let len = String.length compact in
  if len < 3 || compact.[len - 1] <> ']' then None
  else
    let rec loop i in_string escaped paren_depth angle_depth =
      if i >= len - 1 then None
      else
        let ch = compact.[i] in
        if in_string then
          if escaped then
            loop (i + 1) true false paren_depth angle_depth
          else if ch = '\\' then
            loop (i + 1) true true paren_depth angle_depth
          else if ch = '"' then
            loop (i + 1) false false paren_depth angle_depth
          else loop (i + 1) true false paren_depth angle_depth
        else
          match ch with
          | '"' -> loop (i + 1) true false paren_depth angle_depth
          | '(' ->
              loop (i + 1) false false (paren_depth + 1) angle_depth
          | ')' ->
              loop (i + 1) false false
                (max 0 (paren_depth - 1))
                angle_depth
          | '<' when paren_depth = 0 ->
              loop (i + 1) false false paren_depth (angle_depth + 1)
          | '>' when paren_depth = 0 ->
              loop (i + 1) false false paren_depth
                (max 0 (angle_depth - 1))
          | '[' when paren_depth = 0 && angle_depth = 0 -> (
              match find_matching_bracket compact i with
              | Some close_idx when close_idx = len - 1 ->
                  let receiver = String.sub compact 0 i |> trim in
                  let index =
                    String.sub compact (i + 1) (len - i - 2) |> trim
                  in
                  if receiver = "" || index = "" || receiver = "Bytes" then
                    None
                  else Some (receiver, index)
              | Some close_idx ->
                  loop (close_idx + 1) false false paren_depth angle_depth
              | None -> None)
          | _ -> loop (i + 1) false false paren_depth angle_depth
    in
    loop 0 false false 0 0

let map_lookup_result_type ir receiver =
  match find_decl_by_compact ir receiver with
  | Some { map_of = Some map_decl; _ } ->
      compact_type_of_map_type map_decl.value_type
  | _ -> "Field"

let map_lookup_key_type ir receiver =
  match find_decl_by_compact ir receiver with
  | Some { map_of = Some map_decl; _ } ->
      Some (compact_type_of_map_type map_decl.key_type)
  | _ -> None

let map_lookup_unsupported_reasons ir receiver key_type =
  match map_lookup_key_type ir receiver with
  | Some expected_key_type ->
      if String.equal expected_key_type key_type then []
      else [ "unsupported-map-lookup-key-type" ]
  | None -> [ "unsupported-map-lookup-receiver" ]

let vector_element_type compact_type =
  let prefix = "Vector<" in
  let prefix_len = String.length prefix in
  if
    String.length compact_type > prefix_len
    && String.sub compact_type 0 prefix_len = prefix
    && compact_type.[String.length compact_type - 1] = '>'
  then
    Some
      (String.sub compact_type prefix_len
         (String.length compact_type - prefix_len - 1)
      |> trim)
  else None

let vector_length_for_receiver ir receiver =
  match find_decl_by_compact ir receiver with
  | Some decl -> (
      match (decl.occurs, vector_element_type decl.value_type.compact_type) with
      | Some (count, _), Some _ when count > 0 -> Some count
      | _ -> None)
  | None -> None

let bytes_width_of_type compact_type =
  let prefix = "Bytes<" in
  let prefix_len = String.length prefix in
  if
    String.length compact_type > prefix_len
    && String.sub compact_type 0 prefix_len = prefix
    && compact_type.[String.length compact_type - 1] = '>'
  then
    String.sub compact_type prefix_len
      (String.length compact_type - prefix_len - 1)
    |> int_of_string_opt
  else None

let index_access_result_type_from_receiver receiver_type =
  match vector_element_type receiver_type with
  | Some element_type -> element_type
  | None ->
      if compact_type_is_bytes receiver_type then "Bytes<1>"
      else "Field"

type slice_parse = {
  slice_width_text : string option;
  slice_width : int option;
  slice_source : string option;
  slice_offset_text : string option;
  slice_offset : int option;
  slice_call_shape_supported : bool;
}

let parse_slice compact =
  let compact = trim compact in
  let prefix = "slice<" in
  let prefix_len = String.length prefix in
  let rec next_non_space_idx idx =
    if idx >= String.length compact then None
    else
      match compact.[idx] with
      | ' ' | '\t' | '\r' | '\n' -> next_non_space_idx (idx + 1)
      | _ -> Some idx
  in
  let trailing_starts_with_operator idx =
    let operators =
      [ "||"; "&&"; "=="; "!="; ">="; "<="; "+"; "-"; "*"; "/"; "<"; ">" ]
    in
    List.exists
      (fun op ->
        let len = String.length op in
        idx + len <= String.length compact
        && String.sub compact idx len = op)
      operators
  in
  if
    String.length compact > prefix_len
    && String.sub compact 0 prefix_len = prefix
  then
    match find_matching_angle compact (prefix_len - 1) with
    | None ->
        Some
          {
            slice_width_text = None;
            slice_width = None;
            slice_source = None;
            slice_offset_text = None;
            slice_offset = None;
            slice_call_shape_supported = false;
          }
    | Some close_angle -> (
        let width_text =
          String.sub compact prefix_len (close_angle - prefix_len) |> trim
        in
        let width = int_of_string_opt width_text in
        let base =
          {
            slice_width_text = Some width_text;
            slice_width = width;
            slice_source = None;
            slice_offset_text = None;
            slice_offset = None;
            slice_call_shape_supported = false;
          }
        in
        let paren_start = close_angle + 1 in
        if
          paren_start >= String.length compact
          || compact.[paren_start] <> '('
        then Some base
        else
          match find_matching_paren compact paren_start with
          | Some close_paren
            when close_paren = String.length compact - 1 -> (
              let args =
                String.sub compact (paren_start + 1)
                  (close_paren - paren_start - 1)
                |> split_top_level_commas
              in
              match args with
              | [ source; offset_text ] ->
                  let offset_text = trim offset_text in
                  Some
                    {
                      base with
                      slice_source = Some (trim source);
                      slice_offset_text = Some offset_text;
                      slice_offset = int_of_string_opt offset_text;
                      slice_call_shape_supported = true;
                    }
              | _ -> Some base)
          | Some close_paren -> (
              match next_non_space_idx (close_paren + 1) with
              | Some bracket_start when compact.[bracket_start] = '[' -> (
                  match find_matching_bracket compact bracket_start with
                  | Some close_bracket
                    when close_bracket = String.length compact - 1 ->
                      None
                  | _ -> Some base)
              | Some op_start when trailing_starts_with_operator op_start ->
                  None
              | _ -> Some base)
          | _ -> Some base)
  else None

let parse_conditional compact =
  let text = strip_balanced_outer_parens compact in
  let len = String.length text in
  let paren_depth = ref 0 in
  let bracket_depth = ref 0 in
  let in_string = ref false in
  let escaped = ref false in
  let question_idx = ref None in
  let colon_idx = ref None in
  let nested_conditional_depth = ref 0 in
  let i = ref 0 in
  while !i < len && !colon_idx = None do
    let ch = text.[!i] in
    if !in_string then (
      if !escaped then escaped := false
      else if ch = '\\' then escaped := true
      else if ch = '"' then in_string := false)
    else (
      match ch with
      | '"' -> in_string := true
      | '(' -> incr paren_depth
      | ')' -> paren_depth := max 0 (!paren_depth - 1)
      | '[' -> incr bracket_depth
      | ']' -> bracket_depth := max 0 (!bracket_depth - 1)
      | '?'
        when !paren_depth = 0 && !bracket_depth = 0 && !question_idx = None
        ->
          question_idx := Some !i
      | '?' when !paren_depth = 0 && !bracket_depth = 0 ->
          incr nested_conditional_depth
      | ':'
        when !paren_depth = 0 && !bracket_depth = 0 && !question_idx <> None
        ->
          if !nested_conditional_depth = 0 then colon_idx := Some !i
          else decr nested_conditional_depth
      | _ -> ());
    incr i
  done;
  match (!question_idx, !colon_idx) with
  | Some q_idx, Some c_idx ->
      let condition = String.sub text 0 q_idx |> trim in
      let then_branch =
        String.sub text (q_idx + 1) (c_idx - q_idx - 1) |> trim
      in
      let else_branch =
        String.sub text (c_idx + 1) (len - c_idx - 1) |> trim
      in
      if condition = "" || then_branch = "" || else_branch = "" then None
      else Some (condition, then_branch, else_branch)
  | _ -> None

let parse_unary_not compact =
  let text = strip_balanced_outer_parens compact in
  let len = String.length text in
  if len > 1 && text.[0] = '!' then
    let operand =
      String.sub text 1 (len - 1) |> strip_balanced_outer_parens
    in
    if operand = "" then None else Some operand
  else None

let compact_binary_operators =
  [ "||"; "&&"; "=="; "!="; ">="; "<="; "+"; "-"; "*"; "/"; "<"; ">" ]

let compact_operator_precedence = function
  | "||" -> 1
  | "&&" -> 2
  | "==" | "!=" -> 3
  | "<" | "<=" | ">" | ">=" -> 4
  | "+" | "-" -> 5
  | "*" | "/" -> 6
  | _ -> max_int

let compact_operator_kind = function
  | "||" -> "or"
  | "&&" -> "and"
  | "==" -> "equal"
  | "!=" -> "not-equal"
  | ">=" -> "greater-or-equal"
  | "<=" -> "less-or-equal"
  | "+" -> "add"
  | "-" -> "subtract"
  | "*" -> "multiply"
  | "/" -> "divide"
  | "<" -> "less-than"
  | ">" -> "greater-than"
  | op -> op

let starts_with_at text idx prefix =
  let prefix_len = String.length prefix in
  idx + prefix_len <= String.length text
  && String.sub text idx prefix_len = prefix

let is_space = function ' ' | '\t' | '\r' | '\n' -> true | _ -> false

let previous_non_space_char text idx =
  let rec loop i =
    if i < 0 then None
    else if is_space text.[i] then loop (i - 1)
    else Some text.[i]
  in
  loop (idx - 1)

let invalid_binary_left_end = function
  | '(' | '[' | '{' | ',' | '?' | ':' | '+' | '-' | '*' | '/' | '<' | '>'
  | '=' | '!' | '&' | '|' ->
      true
  | _ -> false

let expression_left_can_end_at text idx =
  match previous_non_space_char text idx with
  | Some ch -> not (invalid_binary_left_end ch)
  | None -> false

let looks_like_type_argument_open text idx =
  match find_matching_angle text idx with
  | Some close_idx ->
      let rec next_non_space i =
        if i >= String.length text then None
        else if is_space text.[i] then next_non_space (i + 1)
        else Some text.[i]
      in
      next_non_space (close_idx + 1) = Some '('
  | None -> false

let find_operator_at text idx operators =
  operators |> List.find_opt (starts_with_at text idx)

let binary_at text len idx operators =
  match find_operator_at text idx operators with
  | None -> None
  | Some op when expression_left_can_end_at text idx ->
      let left = String.sub text 0 idx |> trim in
      let right =
        String.sub text (idx + String.length op)
          (len - idx - String.length op)
        |> trim
      in
      if left = "" || right = "" then None else Some (left, op, right)
  | Some _ -> None

let better_binary_candidate current candidate =
  match current with
  | None -> Some candidate
  | Some (_idx, _left, current_op, _right) ->
      let _idx, _left, candidate_op, _right = candidate in
      let current_prec = compact_operator_precedence current_op in
      let candidate_prec = compact_operator_precedence candidate_op in
      if candidate_prec <= current_prec then Some candidate
      else current

let parse_top_level_binary compact =
  let text = strip_balanced_outer_parens compact in
  let len = String.length text in
  let rec loop i paren_depth bracket_depth angle_depth in_string escaped candidate =
    if i >= len then
      Option.map (fun (_idx, left, op, right) -> (left, op, right)) candidate
    else
      let ch = text.[i] in
      if in_string then
        if escaped then loop (i + 1) paren_depth bracket_depth angle_depth true false candidate
        else if ch = '\\' then
          loop (i + 1) paren_depth bracket_depth angle_depth true true candidate
        else if ch = '"' then
          loop (i + 1) paren_depth bracket_depth angle_depth false false candidate
        else loop (i + 1) paren_depth bracket_depth angle_depth true false candidate
      else
        match ch with
        | '"' -> loop (i + 1) paren_depth bracket_depth angle_depth true false candidate
        | '(' ->
            loop (i + 1) (paren_depth + 1) bracket_depth angle_depth false false
              candidate
        | ')' ->
            loop (i + 1) (paren_depth - 1) bracket_depth angle_depth false false
              candidate
        | '[' ->
            loop (i + 1) paren_depth (bracket_depth + 1) angle_depth false false
              candidate
        | ']' ->
            loop (i + 1) paren_depth (bracket_depth - 1) angle_depth false false
              candidate
        | '<' when paren_depth = 0 && bracket_depth = 0 -> (
            match
              if angle_depth > 0 || looks_like_type_argument_open text i then None
              else binary_at text len i [ "<="; "<" ]
            with
            | Some (left, op, right) ->
                let candidate =
                  better_binary_candidate candidate (i, left, op, right)
                in
                loop (i + String.length op) paren_depth bracket_depth angle_depth
                  false false candidate
            | None ->
                loop (i + 1) paren_depth bracket_depth (angle_depth + 1) false
                  false candidate)
        | '>' when paren_depth = 0 && bracket_depth = 0 -> (
            match
              if angle_depth > 0 then None else binary_at text len i [ ">="; ">" ]
            with
            | Some (left, op, right) ->
                let candidate =
                  better_binary_candidate candidate (i, left, op, right)
                in
                loop (i + String.length op) paren_depth bracket_depth angle_depth
                  false false candidate
            | None ->
                let angle_depth = if angle_depth > 0 then angle_depth - 1 else 0 in
                loop (i + 1) paren_depth bracket_depth angle_depth false false
                  candidate)
        | _ when paren_depth = 0 && bracket_depth = 0 && angle_depth = 0 -> (
            match binary_at text len i compact_binary_operators with
            | Some (left, op, right) ->
                let candidate =
                  better_binary_candidate candidate (i, left, op, right)
                in
                loop (i + String.length op) paren_depth bracket_depth angle_depth
                  false false candidate
            | None ->
                loop (i + 1) paren_depth bracket_depth angle_depth false false
                  candidate)
        | _ ->
            loop (i + 1) paren_depth bracket_depth angle_depth false false
              candidate
  in
  loop 0 0 0 0 false false None

let compact_text_has_identifier text =
  Compact_gen.identifiers_in_compact text <> []

let slice_unsupported_reasons parse ~source_type =
  let call_shape_reasons =
    if parse.slice_call_shape_supported then []
    else [ "unsupported-slice-call-shape" ]
  in
  let width_shape_reasons =
    match (parse.slice_width, parse.slice_width_text) with
    | Some _, _ -> []
    | None, Some _ -> [ "unsupported-slice-width-shape" ]
    | None, None -> []
  in
  let offset_shape_reasons =
    match (parse.slice_offset, parse.slice_offset_text) with
    | Some _, _ -> []
    | None, Some text ->
        if compact_text_has_identifier text then
          [ "unsupported-slice-dynamic-offset" ]
        else [ "unsupported-slice-offset-shape" ]
    | None, None -> []
  in
  let range_reasons =
    (match parse.slice_width with
    | Some width when width < 0 -> [ "unsupported-slice-width" ]
    | _ -> [])
    @
    match parse.slice_offset with
    | Some offset when offset < 0 -> [ "unsupported-slice-offset" ]
    | _ -> []
  in
  let source_reasons =
    match source_type with
    | Some source_type when Option.is_none (bytes_width_of_type source_type) ->
        [ "unsupported-slice-source-type" ]
    | _ -> []
  in
  let bounds_reasons =
    match (source_type, parse.slice_width, parse.slice_offset) with
    | Some source_type, Some width, Some offset -> (
        match bytes_width_of_type source_type with
        | Some source_width
          when range_reasons = [] && offset + width > source_width ->
            [ "unsupported-slice-bounds" ]
        | _ -> [])
    | _ -> []
  in
  call_shape_reasons @ width_shape_reasons @ offset_shape_reasons
  @ range_reasons @ source_reasons @ bounds_reasons

let bytes_concat_unsupported_reasons parse component_types =
  let shape_reasons =
    if parse.bytes_concat_component_shapes_supported then []
    else [ "unsupported-bytes-concat-component-shape" ]
  in
  let type_reasons =
    if
      List.for_all
        (fun typ -> Option.is_some (bytes_width_of_type typ))
        component_types
    then []
    else [ "unsupported-bytes-concat-component-type" ]
  in
  shape_reasons @ type_reasons

let pad_bytes_unsupported_reasons ~width ~payload =
  (if width < 0 then [ "unsupported-pad-bytes-width" ] else [])
  @
  if String.length payload <= width then []
  else [ "unsupported-pad-bytes-payload-width" ]

let uint_literal_unsupported_reasons literal =
  if decimal_literal_fits_uint64 literal then []
  else [ "unsupported-uint-literal-value" ]

let field_literal_in_scalar_range literal =
  (not literal.literal_negative)
  && Field_policy.decimal_string_in_scalar_field_range literal.literal_digits

let decimal_literal_unsupported_reasons ~expression_type literal =
  if String.equal expression_type "Field" then
    if field_literal_in_scalar_range literal then []
    else [ "unsupported-field-literal-value" ]
  else uint_literal_unsupported_reasons literal

let persistent_hash_unsupported_reasons type_args args arg_types =
  let arity_reasons =
    if type_args = [] || args = [] || List.length type_args <> List.length args
    then [ "unsupported-persistent-hash-arity" ]
    else []
  in
  let type_arg_reasons =
    if List.for_all (fun typ -> Option.is_some (bytes_width_of_type typ)) type_args
    then []
    else [ "unsupported-persistent-hash-type-argument" ]
  in
  let arg_type_reasons =
    if
      List.length type_args = List.length arg_types
      && List.for_all2
           (fun type_arg arg_type ->
             Option.is_some (bytes_width_of_type arg_type)
             && String.equal type_arg arg_type)
           type_args arg_types
    then []
    else [ "unsupported-persistent-hash-argument-type" ]
  in
  arity_reasons @ type_arg_reasons @ arg_type_reasons

let length_property_unsupported_reasons receiver_type =
  if
    Option.is_some (bytes_width_of_type receiver_type)
    || Option.is_some (vector_element_type receiver_type)
  then []
  else [ "unsupported-length-receiver-type" ]

let includes_call_unsupported_reasons receiver_type needle_type =
  match vector_element_type receiver_type with
  | None -> [ "unsupported-includes-receiver-type" ]
  | Some element_type ->
      if String.equal element_type needle_type then []
      else [ "unsupported-includes-needle-type" ]

let index_access_unsupported_reasons receiver_type index_type =
  let receiver_reasons =
    if
      Option.is_some (vector_element_type receiver_type)
      || Option.is_some (bytes_width_of_type receiver_type)
    then []
    else [ "unsupported-index-access-receiver-type" ]
  in
  let index_reasons =
    if String.equal index_type "Uint<64>" then []
    else [ "unsupported-index-access-index-type" ]
  in
  receiver_reasons @ index_reasons

let unary_not_unsupported_reasons operand_type =
  if String.equal operand_type "Boolean" then []
  else [ "unsupported-unary-operand-type" ]

let conditional_unsupported_reasons condition_type then_type else_type =
  (if String.equal condition_type "Boolean" then []
   else [ "unsupported-conditional-condition-type" ])
  @
  if String.equal then_type else_type then []
  else [ "unsupported-conditional-branch-type" ]

let binary_equality_type_supported typ =
  String.equal typ "Boolean"
  || String.equal typ "Uint<64>"
  || String.equal typ "Field"
  || Option.is_some (bytes_width_of_type typ)

let binary_op_unsupported_reasons op left_type right_type =
  match op with
  | "&&" | "||" ->
      if String.equal left_type "Boolean" && String.equal right_type "Boolean"
      then []
      else [ "unsupported-binary-boolean-operand-type" ]
  | "+" | "-" | "*" | "/" | "<" | "<=" | ">" | ">=" ->
      if String.equal left_type "Uint<64>" && String.equal right_type "Uint<64>"
      then []
      else [ "unsupported-binary-numeric-operand-type" ]
  | "==" | "!=" ->
      if String.equal left_type right_type && binary_equality_type_supported left_type
      then []
      else [ "unsupported-binary-equality-operand-type" ]
  | _ -> [ "unsupported-binary-operator" ]

(* DEF-E-21 (D-5): the emitter lowers Uint<64> arithmetic only in the
   constant-fold shape (both operands literal) and the bounded ±delta shape
   (+/- with a literal right operand); generic arithmetic is refused with
   the range-policy blocker. The plan must not report support beyond those
   shapes, so the readiness walk composes these reasons on top of the
   type-level reasons. *)
let uint64_arithmetic_shape_reasons ~left ~op ~right left_type right_type =
  if
    String.equal left_type "Uint<64>"
    && String.equal right_type "Uint<64>"
    && List.mem op [ "+"; "-"; "*"; "/" ]
  then
    let is_uint_literal expr =
      let text = String.trim expr.Midnight_ir.compact in
      let n = String.length text in
      n > 0 && String.for_all (fun ch -> ch >= '0' && ch <= '9') text
    in
    let left_literal = is_uint_literal left in
    let right_literal = is_uint_literal right in
    let constant_fold = left_literal && right_literal in
    let bounded_delta =
      (String.equal op "+" || String.equal op "-") && right_literal
    in
    if constant_fold || bounded_delta then []
    else
      [ "official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:"
        ^ (match op with
          | "+" -> "add"
          | "-" -> "subtract"
          | "*" -> "multiply"
          | _ -> "divide") ]
  else []

let rec expression_type ir expr =
  match find_decl_by_compact ir expr.compact with
  | Some decl -> decl.value_type.compact_type
  | None ->
      (match synthetic_value_entry_by_compact ir expr.compact with
      | Some entry -> entry.synthetic_entry_type
      | None ->
          let compact = expr.compact in
          if compact = "true" || compact = "false" then "Boolean"
          else if compact_type_starts_with compact "persistentHash<" then
            "Bytes<32>"
          else
            match parse_pad_bytes compact with
            | Some (width, _payload) -> Printf.sprintf "Bytes<%d>" width
            | None -> (
                match parse_map_lookup compact with
                | Some (receiver, _key) -> map_lookup_result_type ir receiver
                | None -> (
                    match parse_length_property compact with
                    | Some _receiver -> "Uint<64>"
                    | None -> (
                        match parse_includes_call compact with
                        | Some (_receiver, _needle) -> "Boolean"
                        | None -> (
                            match parse_data_constr_call compact with
                            | Some (_name, result_type, _args) -> result_type
                            | None -> (
                                match parse_unary_not compact with
                                | Some _operand -> "Boolean"
                                | None -> (
                                    match parse_conditional compact with
                                    | Some (_condition, then_branch, else_branch) ->
                                        let then_type =
                                          expression_type ir
                                            { source = then_branch;
                                              compact = then_branch;
                                              compact_checked = then_branch }
                                        in
                                        let else_type =
                                          expression_type ir
                                            { source = else_branch;
                                              compact = else_branch;
                                              compact_checked = else_branch }
                                        in
                                        if String.equal then_type else_type then
                                          then_type
                                        else "Field"
                                    | None -> (
                                        match parse_slice compact with
                                        | Some { slice_width = Some width; _ } ->
                                            Printf.sprintf "Bytes<%d>" width
                                        | Some _ -> "Field"
                                        | None -> (
                                            match parse_bytes_concat compact with
                                            | Some parse -> (
                                                parse.bytes_concat_components
                                                |> List.map (fun compact ->
                                                       expression_type ir
                                                         { source = compact;
                                                           compact;
                                                           compact_checked = compact }
                                                       |> bytes_width_of_type)
                                                |> List.fold_left
                                                     (fun acc width ->
                                                       match (acc, width) with
                                                       | Some total, Some width ->
                                                           Some (total + width)
                                                       | _ -> None)
                                                     (Some 0)
                                                |> function
                                                | Some width ->
                                                    Printf.sprintf "Bytes<%d>" width
                                                | None -> "Field")
                                            | None -> (
                                                match
                                                  parse_top_level_binary compact
                                                with
                                                | Some (_left, op, _right)
                                                  when List.mem op
                                                         [
                                                           "||";
                                                           "&&";
                                                           "==";
                                                           "!=";
                                                           ">=";
                                                           "<=";
                                                           "<";
                                                           ">";
                                                         ] ->
                                                    "Boolean"
                                                | Some _ -> "Uint<64>"
                                                | None -> (
                                                    match
                                                      parse_index_access compact
                                                    with
                                                    | Some (receiver, _index) ->
                                                        expression_type ir
                                                          { source = receiver;
                                                            compact = receiver;
                                                            compact_checked = receiver }
                                                        |> index_access_result_type_from_receiver
                                                    | None -> (
                                                        match
                                                          parse_function_call
                                                            compact
                                                        with
                                                        | Some (name, _args) ->
                                                            Option.value
                                                              (function_call_result_type
                                                                 name)
                                                              ~default:"Field"
                                                        | None -> (
                                                            match
                                                              compact_string_literal_payload
                                                                compact
                                                            with
                                                            | Some payload ->
                                                                Printf.sprintf
                                                                  "Bytes<%d>"
                                                                  (String.length
                                                                     payload)
                                                            | None -> (
                                                                match
                                                                  parse_decimal_integer_literal
                                                                    compact
                                                                with
                                                                | Some _ ->
                                                                    "Uint<64>"
                                                                | None -> "Field"))
                                                        ))))))))))))

let known_value_names ir circuit =
  let names = Hashtbl.create 32 in
  ir.declarations
  |> List.iter (fun (decl : declaration) ->
         Hashtbl.replace names decl.compact_name ());
  synthetic_occurs_index_entries ir
  |> List.iter (fun (_source_name, compact_name) ->
         Hashtbl.replace names compact_name ());
  synthetic_occurs_snapshot_entries_for_circuit ir circuit
  |> List.iter (fun entry ->
         Hashtbl.replace names entry.synthetic_entry_compact_name ());
  synthetic_loop_temp_entries ir
  |> List.iter (fun entry ->
         Hashtbl.replace names entry.synthetic_entry_compact_name ());
  circuit.public_args
  |> List.iter (fun (decl : declaration) ->
         Hashtbl.replace names decl.compact_name ());
  names

let dependencies_for_expr known_names expr =
  Compact_gen.identifiers_in_compact expr.compact
  |> List.filter (fun name -> Hashtbl.mem known_names name)
  |> unique_strings

type expression_context = {
  ir : t;
  contract_name : string;
  circuit_name : string;
  circuit_source_name : string;
  circuit_return_type : string;
  known_names : (string, unit) Hashtbl.t;
  type_hints : (string, string) Hashtbl.t;
  ids : (string, string) Hashtbl.t;
  locs : (string, Cabol_common.Ast.loc) Hashtbl.t;
  mutable rows : (string * expression) list;
  mutable next_id : int;
  mutable next_op_id : int;
  mutable gen_clock : int;
  multi_names : (string, unit) Hashtbl.t;
  (* A read of a map participating in checked RMW is occurrence-sensitive:
     the old-value lookup and the read after insertion name the same source
     expression, but observe different map versions. Keep the narrower set
     separate from multi_names so existing map plans remain byte-identical. *)
  rmw_map_names : (string, unit) Hashtbl.t;
  row_gen : (string, int) Hashtbl.t;
  mutable gen_override : int option;
}

let expression_type_with_hints ctx expr =
  match Hashtbl.find_opt ctx.type_hints expr.compact with
  | Some typ -> typ
  | None -> expression_type ctx.ir expr

let effective_gen ctx =
  match ctx.gen_override with Some gen -> gen | None -> ctx.gen_clock

(* Generation suffix (R7 unroller fix): an expression whose text mentions a
   reassigned name is keyed per program-point generation, so the 512
   unrolled tests each get a distinct plan node. Circuits without
   reassignment keep byte-identical keys: the suffix is always empty. *)
let generation_suffix ctx expr =
  let mentions_multi =
    List.exists
      (Hashtbl.mem ctx.multi_names)
      (expression_identifier_candidates expr)
  in
  let is_rmw_map_read =
    match parse_map_lookup expr.compact with
    | Some (receiver, _key) -> Hashtbl.mem ctx.rmw_map_names receiver
    | None -> false
  in
  if mentions_multi || is_rmw_map_read then
    "\031g" ^ string_of_int (effective_gen ctx)
  else ""

let expression_key ctx expr =
  expression_type_with_hints ctx expr ^ "\031" ^ expr.compact
  ^ generation_suffix ctx expr

let note_expression_loc ctx expr loc =
  Hashtbl.replace ctx.locs (expression_key ctx expr) loc

let source_location_for_expr ctx expr =
  match Hashtbl.find_opt ctx.locs (expression_key ctx expr) with
  | Some loc -> loc
  | None -> Cabol_common.Ast.dummy_loc

let expression_emitter_kind ctx expr =
  let compact = expr.compact in
  let compact_expr compact = { source = compact; compact; compact_checked = compact } in
  let compact_type compact = expression_type_with_hints ctx (compact_expr compact) in
  let fallback_basic () =
    match parse_length_property compact with
    | Some receiver ->
        ("length-property", length_property_unsupported_reasons (compact_type receiver))
    | None -> (
        match parse_includes_call compact with
        | Some (receiver, needle) ->
            ( "includes-call",
              includes_call_unsupported_reasons (compact_type receiver)
                (compact_type needle) )
        | None -> (
            match parse_unary_not compact with
            | Some operand ->
                ( "unary-op",
                  unary_not_unsupported_reasons (compact_type operand) )
            | None -> (
                match parse_conditional compact with
                | Some (condition, then_branch, else_branch) ->
                    ( "conditional",
                      conditional_unsupported_reasons (compact_type condition)
                        (compact_type then_branch) (compact_type else_branch) )
                | None -> (
                    match parse_top_level_binary compact with
                    | Some (left, op, right) ->
                        ( "binary-op",
                          binary_op_unsupported_reasons op (compact_type left)
                            (compact_type right) )
                    | None -> (
                        match parse_index_access compact with
                        | Some (receiver, index) ->
                            ( "index-access",
                              index_access_unsupported_reasons
                                (compact_type receiver) (compact_type index) )
                        | None -> (
                            match parse_function_call compact with
                            | Some (name, args) ->
                                let arg_types = List.map compact_type args in
                                ( "function-call",
                                  function_call_unsupported_reasons name args
                                    arg_types )
                            | None -> (
                                match compact with
                                | "true" | "false" ->
                                    ("boolean-literal", [])
                                | compact
                                  when String.length compact > 0
                                       && compact.[0] = '"' ->
                                    ( "bytes-literal",
                                      match
                                        compact_string_literal_payload compact
                                      with
                                      | Some _ -> []
                                      | None ->
                                          [ "unsupported-bytes-literal-syntax" ]
                                    )
                                | compact -> (
                                    match parse_decimal_integer_literal compact with
                                    | Some literal ->
                                        let expression_type =
                                          expression_type_with_hints ctx expr
                                        in
                                        ( "uint-literal",
                                          decimal_literal_unsupported_reasons
                                            ~expression_type literal )
                                    | None ->
                                        ( "compact-expression",
                                          [
                                            "unsupported-compact-expression-shape";
                                          ] )))))))))
  in
  match parse_persistent_hash compact with
  | Some (type_args, args) ->
      let arg_types = List.map compact_type args in
      ( "persistent-hash",
        persistent_hash_unsupported_reasons type_args args arg_types )
  | None ->
  match parse_pad_bytes compact with
  | Some (width, payload) ->
      ("pad-bytes-literal", pad_bytes_unsupported_reasons ~width ~payload)
  | None ->
  if is_known_value_name ctx.ir compact then
    ("reference", [])
  else match parse_map_lookup compact with
  | Some (receiver, key) ->
      ("map-lookup", map_lookup_unsupported_reasons ctx.ir receiver (compact_type key))
  | None -> (
      match parse_data_constr_call compact with
      | Some (name, _result_type, args) ->
          let arg_types = List.map compact_type args in
          let has_type_hint = Hashtbl.mem ctx.type_hints compact in
          ( "data-constr-call",
            data_constr_call_unsupported_reasons name args arg_types
            @ data_constr_byte_width_context_reasons ~has_type_hint name )
      | None -> (
          match parse_slice compact with
          | Some parse ->
              let source_type =
                Option.map compact_type parse.slice_source
              in
              ( "slice",
                slice_unsupported_reasons parse ~source_type )
          | None -> (
              match parse_bytes_concat compact with
              | Some parse ->
                  let components = parse.bytes_concat_components in
                  let component_types = List.map compact_type components in
                  ( "bytes-concat",
                    bytes_concat_unsupported_reasons parse component_types )
              | None -> fallback_basic ())))

(* DEF-E-21 (D-5): the plan's staging reasons deliberately stay optimistic —
   circuits whose emit-side irsource candidate will be refused must still be
   staged so the official-text/wire-program artifacts can record the honest
   emit blockers. What the readiness report must not do is claim full emit
   alignment. expression_emit_refusal_reasons reports, per expression, the
   reasons the real emitter would refuse unconditionally:
   - every data-constr call (official-irsource-data-constr-semantics-not-
     lowered is unconditional in the emit-side static blockers);
   - Uint<64> + - * / outside the constant-fold and bounded +/-delta shapes
     the emitter lowers (official-irsource-binary-op-uint-arithmetic-range-
     policy-not-pinned:<op>). *)
let expression_emit_refusal_reasons ctx expr =
  let compact = expr.compact in
  let compact_expr c = { source = c; compact = c; compact_checked = c } in
  let compact_type c = expression_type_with_hints ctx (compact_expr c) in
  match parse_data_constr_call compact with
  | Some (_name, _result_type, _args) ->
      [ "official-irsource-data-constr-semantics-not-lowered" ]
  | None -> (
      match parse_top_level_binary compact with
      | Some (left, op, right) ->
          uint64_arithmetic_shape_reasons ~left:(compact_expr left) ~op
            ~right:(compact_expr right) (compact_type left) (compact_type right)
      | None -> [])

let emitter_unsupported_phase = "emitter-unsupported"

let direct_plan_target = "MIDNIGHT-ZKIR-V1"

let direct_plan_backend_mode = "experimental-direct-handoff"

let direct_plan_artifact = "contract.direct-zkir-plan.json"

let diagnostic_code_of_unsupported_reason reason =
  let normalized =
    reason
    |> String.map (fun ch ->
           match ch with
           | 'a' .. 'z' -> Char.uppercase_ascii ch
           | 'A' .. 'Z' | '0' .. '9' -> ch
           | _ -> '-')
  in
  "MIDNIGHT-DIRECT-" ^ normalized

let unsupported_reason_diagnostic_json ctx ~source_location ~subject_kind
    ~subject ~emitter_kind reason =
  `Assoc
    [
      ("failurePhase", `String emitter_unsupported_phase);
      ("target", `String direct_plan_target);
      ("backendMode", `String direct_plan_backend_mode);
      ("contract", `String ctx.contract_name);
      ("circuit", `String ctx.circuit_name);
      ("circuitSourceName", `String ctx.circuit_source_name);
      ("artifactPath", `String direct_plan_artifact);
      ("sourceLocation", loc_to_yojson source_location);
      ( "diagnosticCode",
        `String (diagnostic_code_of_unsupported_reason reason) );
      ("unsupportedReason", `String reason);
      ("subjectKind", `String subject_kind);
      ("subject", `String subject);
      ("emitterKind", `String emitter_kind);
      ("redactionStatus", `String "public-metadata-only");
      ( "message",
        `String
          (Printf.sprintf
             "MIDNIGHT-ZKIR-V1 direct emitter does not support %s %s (%s): %s."
             subject_kind subject emitter_kind reason) );
    ]

let unsupported_diagnostic_rows ctx ~source_location ~subject_kind ~subject
    ~emitter_kind unsupported_reasons =
  unsupported_reasons
  |> List.map
       (unsupported_reason_diagnostic_json ctx ~source_location ~subject_kind
          ~subject ~emitter_kind)

let unsupported_diagnostic_codes unsupported_reasons =
  unsupported_reasons
  |> List.map diagnostic_code_of_unsupported_reason
  |> unique_strings

let unsupported_support_fields ctx ~source_location ~subject_kind ~subject
    ~emitter_kind unsupported_reasons =
  [
    ( "failurePhase",
      if unsupported_reasons = [] then `Null
      else `String emitter_unsupported_phase );
    ( "diagnosticCodes",
      string_list_json (unsupported_diagnostic_codes unsupported_reasons) );
    ( "diagnostics",
      `List
        (unsupported_diagnostic_rows ctx ~source_location ~subject_kind
           ~subject ~emitter_kind unsupported_reasons)
    );
  ]

let expression_emitter_support_json ctx expr =
  let emitter_kind, unsupported_reasons = expression_emitter_kind ctx expr in
  `Assoc
    ([
       ("supported", `Bool (unsupported_reasons = []));
       ("emitterKind", `String emitter_kind);
       ("unsupportedReasons", string_list_json unsupported_reasons);
     ]
    @ unsupported_support_fields ctx
        ~source_location:(source_location_for_expr ctx expr)
        ~subject_kind:"expression" ~subject:expr.compact ~emitter_kind
        unsupported_reasons)

let expression_context ir ~circuit_name ~circuit_source_name
    ~circuit_return_type ~type_hints known_names =
  {
    ir;
    contract_name = ir.contract_name;
    circuit_name;
    circuit_source_name;
    circuit_return_type;
    known_names;
    type_hints;
    ids = Hashtbl.create 32;
    locs = Hashtbl.create 32;
    rows = [];
    next_id = 1;
    next_op_id = 1;
    gen_clock = 0;
    multi_names = Hashtbl.create 16;
    rmw_map_names = Hashtbl.create 8;
    row_gen = Hashtbl.create 32;
    gen_override = None;
  }

(* Names written more than once in a circuit body (R7: unrolled loop state).
   Write inventory mirrors the valueWrites conventions of operation_json:
   Assign targets, MapInsert map names, HostCall returning names. *)
let assigned_name_counts body =
  let counts = Hashtbl.create 16 in
  let bump name =
    Hashtbl.replace counts name
      (1 + (Hashtbl.find_opt counts name |> Option.value ~default:0))
  in
  let rec walk = function
    | Assign { target; _ } -> bump target.compact
    | MapInsert { map_name; _ } -> bump map_name
    | HostCall { returning = Some expr; _ } -> bump expr.compact
    | HostCall { returning = None; _ } -> ()
    | If { then_body; else_body; _ } ->
        List.iter walk then_body;
        List.iter walk else_body
    | Display _ | Return _ | Reject _ | ExitCircuit _ -> ()
  in
  List.iter walk body;
  counts

let multi_assigned_names body =
  let multi = Hashtbl.create 16 in
  Hashtbl.iter
    (fun name count -> if count > 1 then Hashtbl.add multi name ())
    (assigned_name_counts body);
  multi

(* Any write at all (Wave 1B D3): a VALUE-seeded name with even one
   producer — conditional or not — reads the producer's value after
   the write, never the stale VALUE initializer. *)
let assigned_names body =
  let assigned = Hashtbl.create 16 in
  Hashtbl.iter (fun name _ -> Hashtbl.add assigned name ())
    (assigned_name_counts body);
  assigned

(* Names that need generation stamps / version threading (Wave 1B D3):
   multi-assigned names, plus VALUE-seeded Working names with at
   least one write. The VALUE initializer is version 0 (the seed);
   the single producer mints version 1, so reads before the write
   observe the seed and reads after observe the produced value —
   exactly the FU1 seed split, extended from >=2 writes to
   seed+1 write. *)
let versioned_names ir body =
  let names = multi_assigned_names body in
  let seeded =
    ir.declarations
    |> List.filter (fun (d : declaration) ->
           d.storage = Working && d.value <> None)
  in
  seeded
  |> List.iter (fun (d : declaration) ->
         if Hashtbl.mem (assigned_names body) d.compact_name then
           Hashtbl.replace names d.compact_name ());
  names

let target_typed_data_constr_bytes expr =
  match parse_data_constr_call expr.compact with
  | Some ("data_constr_field_bytes", _result_type, _args) -> true
  | _ -> false

let target_typed_unknown_function_call expr =
  match parse_data_constr_call expr.compact with
  | Some _ -> false
  | None -> (
      match parse_function_call expr.compact with
      | Some (name, _args) -> Option.is_none (function_call_result_type name)
      | None -> false)

let add_type_hint hints expr typ =
  match Hashtbl.find_opt hints expr.compact with
  | Some existing when not (String.equal existing typ) -> ()
  | _ -> Hashtbl.replace hints expr.compact typ

let compact_expr compact = { source = compact; compact; compact_checked = compact }

let expression_type_from_hints ir hints expr =
  match Hashtbl.find_opt hints expr.compact with
  | Some typ -> typ
  | None -> expression_type ir expr

let rec add_type_hints_for_target_type ir hints expr typ =
  add_expression_internal_type_hints ir hints expr;
  if
    target_typed_unknown_function_call expr
  then add_type_hint hints expr typ
  else if
    String.equal typ "Field"
    && Option.is_some (parse_decimal_integer_literal expr.compact)
  then add_type_hint hints expr typ
  else
  match bytes_width_of_type typ with
  | None -> ()
  | Some target_width ->
      if target_typed_data_constr_bytes expr then add_type_hint hints expr typ
      else
        match parse_bytes_concat expr.compact with
        | Some parse ->
            add_bytes_concat_type_hints ir hints expr typ target_width
              parse.bytes_concat_components
        | None -> (
            match parse_conditional expr.compact with
            | Some (_condition, then_branch, else_branch) ->
                add_conditional_type_hints ir hints expr typ then_branch
                  else_branch
            | None -> ())

and add_bytes_concat_type_hints ir hints expr typ target_width components =
  let unknown_components = ref [] in
  let known_width = ref 0 in
  components
  |> List.iter (fun component ->
         let component_expr = compact_expr component in
         if target_typed_data_constr_bytes component_expr then
           unknown_components := component_expr :: !unknown_components
         else
           (add_expression_internal_type_hints ir hints component_expr;
            match
              expression_type_from_hints ir hints component_expr
              |> bytes_width_of_type
            with
           | Some width -> known_width := !known_width + width
           | None ->
               unknown_components := component_expr :: !unknown_components));
  match List.rev !unknown_components with
  | [] ->
      if !known_width = target_width then add_type_hint hints expr typ
  | [ component_expr ] ->
      let remaining_width = target_width - !known_width in
      if remaining_width >= 0 then (
        let component_type = Printf.sprintf "Bytes<%d>" remaining_width in
        add_type_hints_for_target_type ir hints component_expr component_type;
        match
          expression_type_from_hints ir hints component_expr
          |> bytes_width_of_type
        with
        | Some width when width = remaining_width -> add_type_hint hints expr typ
        | _ -> ())
  | _ -> ()

and add_conditional_type_hints ir hints expr typ then_branch else_branch =
  let then_expr = compact_expr then_branch in
  let else_expr = compact_expr else_branch in
  add_type_hints_for_target_type ir hints then_expr typ;
  add_type_hints_for_target_type ir hints else_expr typ;
  if
    String.equal (expression_type_from_hints ir hints then_expr) typ
    && String.equal (expression_type_from_hints ir hints else_expr) typ
  then add_type_hint hints expr typ

and add_expression_internal_type_hints ir hints expr =
  match parse_persistent_hash expr.compact with
  | Some (type_args, args) when List.length type_args = List.length args ->
      List.iter2
        (fun typ arg -> add_type_hints_for_target_type ir hints (compact_expr arg) typ)
        type_args args
  | _ -> (
      match parse_top_level_binary expr.compact with
      | Some (left, ("==" | "!="), right) ->
          add_binary_equality_type_hints ir hints left right
      | Some (left, _op, right) ->
          add_expression_internal_type_hints ir hints (compact_expr left);
          add_expression_internal_type_hints ir hints (compact_expr right)
      | None -> (
          match parse_unary_not expr.compact with
          | Some operand ->
              add_expression_internal_type_hints ir hints (compact_expr operand)
          | None -> (
              match parse_conditional expr.compact with
              | Some (condition, then_branch, else_branch) ->
                  add_expression_internal_type_hints ir hints
                    (compact_expr condition);
                  add_expression_internal_type_hints ir hints
                    (compact_expr then_branch);
                  add_expression_internal_type_hints ir hints
                    (compact_expr else_branch)
              | None -> (
                  match parse_includes_call expr.compact with
                  | Some (receiver, needle) ->
                      add_includes_call_type_hints ir hints receiver needle
                  | None -> (
                      match parse_map_lookup expr.compact with
                      | Some (receiver, key) ->
                          add_map_lookup_type_hints ir hints receiver key
                      | None -> (
                          match parse_bytes_concat expr.compact with
                          | Some parse ->
                              List.iter
                                (fun component ->
                                  add_expression_internal_type_hints ir hints
                                    (compact_expr component))
                                parse.bytes_concat_components
                          | None -> ())))))
      )

and add_includes_call_type_hints ir hints receiver needle =
  let receiver_expr = compact_expr receiver in
  let needle_expr = compact_expr needle in
  add_expression_internal_type_hints ir hints receiver_expr;
  add_expression_internal_type_hints ir hints needle_expr;
  match expression_type_from_hints ir hints receiver_expr |> vector_element_type with
  | Some element_type -> add_type_hints_for_target_type ir hints needle_expr element_type
  | None -> ()

and add_map_lookup_type_hints ir hints receiver key =
  let receiver_expr = compact_expr receiver in
  let key_expr = compact_expr key in
  add_expression_internal_type_hints ir hints receiver_expr;
  add_expression_internal_type_hints ir hints key_expr;
  match map_lookup_key_type ir receiver with
  | Some key_type -> add_type_hints_for_target_type ir hints key_expr key_type
  | None -> ()

and add_binary_equality_type_hints ir hints left right =
  let left_expr = compact_expr left in
  let right_expr = compact_expr right in
  add_expression_internal_type_hints ir hints left_expr;
  add_expression_internal_type_hints ir hints right_expr;
  let left_type = expression_type_from_hints ir hints left_expr in
  let right_type = expression_type_from_hints ir hints right_expr in
  if
    target_typed_data_constr_bytes left_expr
    && Option.is_some (bytes_width_of_type right_type)
  then add_type_hint hints left_expr right_type
  else if
    target_typed_data_constr_bytes right_expr
    && Option.is_some (bytes_width_of_type left_type)
  then add_type_hint hints right_expr left_type

let target_compact_type ir target =
  match find_decl_by_compact ir target.compact with
  | Some decl -> Some decl.value_type.compact_type
  | None ->
      Option.map
        (fun entry -> entry.synthetic_entry_type)
        (synthetic_value_entry_by_compact ir target.compact)

let map_key_value_types ir map_name =
  match find_decl_by_compact ir map_name with
  | Some { map_of = Some map_decl; _ } ->
      Some
        ( compact_type_of_map_type map_decl.key_type,
          compact_type_of_map_type map_decl.value_type )
  | _ -> None

let rec collect_type_hints_for_operation ir hints = function
  | Assign { target; source; _ } ->
      target_compact_type ir target
      |> Option.iter (add_type_hints_for_target_type ir hints source)
  | If { condition; then_body; else_body; _ } ->
      add_expression_internal_type_hints ir hints condition;
      List.iter (collect_type_hints_for_operation ir hints) then_body;
      List.iter (collect_type_hints_for_operation ir hints) else_body
  | Return { value; value_type; _ } ->
      add_type_hints_for_target_type ir hints value value_type
  | MapInsert { map_name; key; value; _ } -> (
      match map_key_value_types ir map_name with
      | Some (key_type, value_type) ->
          add_type_hints_for_target_type ir hints key key_type;
          add_type_hints_for_target_type ir hints value value_type
      | None -> ())
  | HostCall _ | Display _ | Reject _ | ExitCircuit _ -> ()

let type_hints_for_circuit ir circuit =
  let hints = Hashtbl.create 16 in
  List.iter (collect_type_hints_for_operation ir hints) circuit.body;
  hints

let expression_id ctx expr =
  let key = expression_key ctx expr in
  match Hashtbl.find_opt ctx.ids key with
  | Some id -> id
  | None ->
      let id = Printf.sprintf "expr-%04d" ctx.next_id in
      ctx.next_id <- ctx.next_id + 1;
      Hashtbl.add ctx.ids key id;
      Hashtbl.add ctx.row_gen id (effective_gen ctx);
      ctx.rows <- (id, expr) :: ctx.rows;
      id

let expression_ref_json ctx expr =
  `Assoc
    [
      ("id", `String (expression_id ctx expr));
      ("source", `String expr.source);
      ("compact", `String expr.compact);
      ("type", `String (expression_type_with_hints ctx expr));
    ]

let rec expression_node_json ctx expr =
  let compact = expr.compact in
  let compact_expr compact = { source = compact; compact; compact_checked = compact } in
  match parse_persistent_hash compact with
  | Some (type_args, args) ->
      let arg_exprs = List.map compact_expr args in
      let arg_ids = List.map (expression_id ctx) arg_exprs in
      `Assoc
        [
          ("kind", `String "persistent-hash");
          ("resultType", `String "Bytes<32>");
          ("typeArguments", string_list_json type_args);
          ("argumentExpressionIds", string_list_json arg_ids);
          ("arguments", `List (List.map (expression_ref_json ctx) arg_exprs));
        ]
  | None -> (
      match parse_pad_bytes compact with
      | Some (width, payload) ->
          `Assoc
            [
              ("kind", `String "pad-bytes-literal");
              ("width", `Int width);
              ("value", `String payload);
              ("type", `String (Printf.sprintf "Bytes<%d>" width));
            ]
      | None -> (
          match find_decl_by_compact ctx.ir compact with
          | Some decl ->
              `Assoc
                [
                  ("kind", `String "reference");
                  ("name", `String decl.compact_name);
                  ("sourceName", `String decl.source_name);
                  ("type", `String decl.value_type.compact_type);
                  ("storage", `String (storage_to_string decl.storage));
                ]
          | None -> (
              match synthetic_value_entry_by_compact ctx.ir compact with
              | Some entry ->
                  `Assoc
                    [
                      ("kind", `String "reference");
                      ("name", `String entry.synthetic_entry_compact_name);
                      ("sourceName", `String entry.synthetic_entry_source_name);
                      ("type", `String entry.synthetic_entry_type);
                      ("storage", `String entry.synthetic_entry_storage);
                      ("synthetic", `Bool true);
                      ("syntheticKind", `String entry.synthetic_entry_kind);
                    ]
              | None -> (
                  match parse_map_lookup compact with
              | Some (receiver, key) ->
                  let receiver_expr = compact_expr receiver in
                  let key_expr = compact_expr key in
                  let receiver_id = expression_id ctx receiver_expr in
                  let key_id = expression_id ctx key_expr in
                  let receiver_type = expression_type_with_hints ctx receiver_expr in
                  let key_type = expression_type_with_hints ctx key_expr in
                  `Assoc
                    [
                      ("kind", `String "map-lookup");
                      ( "resultType",
                        `String (map_lookup_result_type ctx.ir receiver) );
                      ("mapExpressionId", `String receiver_id);
                      ("mapType", `String receiver_type);
                      ("keyExpressionId", `String key_id);
                      ("keyType", `String key_type);
                      ("map", expression_ref_json ctx receiver_expr);
                      ("key", expression_ref_json ctx key_expr);
                    ]
              | None -> (
                  match parse_length_property compact with
                  | Some receiver ->
                      let receiver_expr = compact_expr receiver in
                      let receiver_id = expression_id ctx receiver_expr in
                      let receiver_type =
                        expression_type_with_hints ctx receiver_expr
                      in
                      let receiver_vector_element_type =
                        vector_element_type receiver_type
                      in
                      let receiver_vector_length =
                        vector_length_for_receiver ctx.ir receiver
                      in
                      `Assoc
                        [
                          ("kind", `String "length-property");
                          ("property", `String "length");
                          ("resultType", `String "Uint<64>");
                          ("receiverExpressionId", `String receiver_id);
                          ("receiverType", `String receiver_type);
                          ( "receiverVectorElementType",
                            (match receiver_vector_element_type with
                            | Some typ -> `String typ
                            | None -> `Null) );
                          ( "receiverVectorLength",
                            (match receiver_vector_length with
                            | Some count -> `Int count
                            | None -> `Null) );
                          ("receiver", expression_ref_json ctx receiver_expr);
                        ]
                  | None -> (
                      match parse_includes_call compact with
                      | Some (receiver, needle) ->
                          let receiver_expr = compact_expr receiver in
                          let needle_expr = compact_expr needle in
                          let receiver_id = expression_id ctx receiver_expr in
                          let needle_id = expression_id ctx needle_expr in
                          let receiver_type =
                            expression_type_with_hints ctx receiver_expr
                          in
                          let receiver_vector_element_type =
                            vector_element_type receiver_type
                          in
                          let receiver_vector_length =
                            vector_length_for_receiver ctx.ir receiver
                          in
                          let needle_type =
                            expression_type_with_hints ctx needle_expr
                          in
                          `Assoc
                            [
                              ("kind", `String "includes-call");
                              ("method", `String "includes");
                              ("resultType", `String "Boolean");
                              ("receiverExpressionId", `String receiver_id);
                              ("receiverType", `String receiver_type);
                              ( "receiverVectorElementType",
                                (match receiver_vector_element_type with
                                | Some typ -> `String typ
                                | None -> `Null) );
                              ( "receiverVectorLength",
                                (match receiver_vector_length with
                                | Some count -> `Int count
                                | None -> `Null) );
                              ("needleExpressionId", `String needle_id);
                              ("needleType", `String needle_type);
                              ("receiver", expression_ref_json ctx receiver_expr);
                              ("needle", expression_ref_json ctx needle_expr);
                            ]
                      | None -> (
                          match parse_data_constr_call compact with
                          | Some (name, _result_type, args) ->
                              let arg_exprs = List.map compact_expr args in
                              let arg_ids = List.map (expression_id ctx) arg_exprs in
                              let arg_types =
                                List.map (expression_type_with_hints ctx) arg_exprs
                              in
                              `Assoc
                                [
                                  ("kind", `String "data-constr-call");
                                  ("functionName", `String name);
                                  ( "resultType",
                                    `String (expression_type_with_hints ctx expr) );
                                  ( "argumentExpressionIds",
                                    string_list_json arg_ids );
                                  ( "argumentTypes",
                                    string_list_json arg_types );
                                  ( "arguments",
                                    `List
                                      (List.map (expression_ref_json ctx) arg_exprs)
                                  );
                                ]
                          | None -> (
                              match parse_unary_not compact with
                              | Some operand ->
                                  let operand_expr = compact_expr operand in
                                  let operand_id = expression_id ctx operand_expr in
                                  let operand_type =
                                    expression_type_with_hints ctx operand_expr
                                  in
                                  `Assoc
                                    [
                                      ("kind", `String "unary-op");
                                      ("operator", `String "!");
                                      ("operatorKind", `String "not");
                                      ("resultType", `String "Boolean");
                                      ("operandExpressionId", `String operand_id);
                                      ("operandType", `String operand_type);
                                      ("operand", expression_ref_json ctx operand_expr);
                                    ]
                              | None -> (
                                  match parse_conditional compact with
                                  | Some (condition, then_branch, else_branch) ->
                                      let condition_expr = compact_expr condition in
                                      let then_expr = compact_expr then_branch in
                                      let else_expr = compact_expr else_branch in
                                      let condition_id =
                                        expression_id ctx condition_expr
                                      in
                                      let then_id = expression_id ctx then_expr in
                                      let else_id = expression_id ctx else_expr in
                                      let condition_type =
                                        expression_type_with_hints ctx condition_expr
                                      in
                                      let then_type =
                                        expression_type_with_hints ctx then_expr
                                      in
                                      let else_type =
                                        expression_type_with_hints ctx else_expr
                                      in
                                      `Assoc
                                        [
                                          ("kind", `String "conditional");
                                          ( "resultType",
                                            `String (expression_type_with_hints ctx expr)
                                          );
                                          ( "conditionExpressionId",
                                            `String condition_id );
                                          ( "conditionType",
                                            `String condition_type );
                                          ( "thenExpressionId",
                                            `String then_id );
                                          ("thenType", `String then_type);
                                          ( "elseExpressionId",
                                            `String else_id );
                                          ("elseType", `String else_type);
                                          ( "condition",
                                            expression_ref_json ctx condition_expr );
                                          ( "thenBranch",
                                            expression_ref_json ctx then_expr );
                                          ( "elseBranch",
                                            expression_ref_json ctx else_expr );
                                        ]
                                          | None -> (
                                              match parse_slice compact with
                                              | Some parse ->
                                                  let width_fields =
                                                    match parse.slice_width with
                                                    | Some width -> [ ("width", `Int width) ]
                                                    | None -> []
                                                  in
                                                  let offset_fields =
                                                    match parse.slice_offset with
                                                    | Some offset ->
                                                        [ ("offset", `Int offset) ]
                                                    | None -> []
                                                  in
                                                  let width_text_fields =
                                                    match parse.slice_width_text with
                                                    | Some width_text ->
                                                        [
                                                          ( "widthText",
                                                            `String width_text );
                                                        ]
                                                    | None -> []
                                                  in
                                                  let offset_text_fields =
                                                    match parse.slice_offset_text with
                                                    | Some offset_text ->
                                                        [
                                                          ( "offsetText",
                                                            `String offset_text );
                                                        ]
                                                    | None -> []
                                                  in
                                                  let source_fields =
                                                    match parse.slice_source with
                                                    | Some source ->
                                                        let source_expr =
                                                          compact_expr source
                                                        in
                                                        let source_id =
                                                          expression_id ctx
                                                            source_expr
                                                        in
                                                        let source_type =
                                                          expression_type_with_hints
                                                            ctx source_expr
                                                        in
                                                        [
                                                          ( "sourceExpressionId",
                                                            `String source_id );
                                                          ( "sourceType",
                                                            `String source_type );
                                                          ( "sourceExpression",
                                                            expression_ref_json ctx
                                                              source_expr );
                                                        ]
                                                    | None -> []
                                                  in
                                                  `Assoc
                                                    ([
                                                       ("kind", `String "slice");
                                                       ( "resultType",
                                                         `String
                                                           (expression_type_with_hints
                                                              ctx expr) );
                                                       ( "callShapeSupported",
                                                         `Bool
                                                           parse
                                                             .slice_call_shape_supported
                                                       );
                                                     ]
                                                    @ width_fields @ offset_fields
                                                    @ width_text_fields
                                                    @ offset_text_fields
                                                    @ source_fields)
                                              | None -> (
                                          match parse_bytes_concat compact with
                                          | Some parse ->
                                              let components =
                                                parse.bytes_concat_components
                                              in
                                              let component_exprs =
                                                List.map compact_expr components
                                              in
                                              let component_ids =
                                                List.map (expression_id ctx)
                                                  component_exprs
                                              in
                                              let component_types =
                                                List.map
                                                  (expression_type_with_hints ctx)
                                                  component_exprs
                                              in
                                              `Assoc
                                                [
                                                  ( "kind",
                                                    `String "bytes-concat" );
                                                  ( "resultType",
                                                    `String
                                                      (expression_type_with_hints ctx expr)
                                                  );
                                                  ( "componentExpressionIds",
                                                    string_list_json
                                                      component_ids );
                                                  ( "componentTypes",
                                                    string_list_json
                                                      component_types );
                                                  ( "components",
                                                    `List
                                                      (List.map
                                                         (expression_ref_json ctx)
                                                         component_exprs) );
                                                ]
                                          | None -> (
                                              match parse_top_level_binary compact with
                                              | Some (left, op, right) ->
                                                  let left_expr =
                                                    compact_expr left
                                                  in
                                                  let right_expr =
                                                    compact_expr right
                                                  in
                                                  let left_id =
                                                    expression_id ctx left_expr
                                                  in
                                                  let right_id =
                                                    expression_id ctx right_expr
                                                  in
                                                  let left_type =
                                                    expression_type_with_hints ctx
                                                      left_expr
                                                  in
                                                  let right_type =
                                                    expression_type_with_hints ctx
                                                      right_expr
                                                  in
                                                  `Assoc
                                                    [
                                                      ( "kind",
                                                        `String "binary-op" );
                                                      ("operator", `String op);
                                                      ( "operatorKind",
                                                        `String
                                                          (compact_operator_kind
                                                             op) );
                                                      ( "resultType",
                                                        `String
                                                          (expression_type_with_hints ctx
                                                             expr) );
                                                      ( "leftExpressionId",
                                                        `String left_id );
                                                      ( "leftType",
                                                        `String left_type );
                                                      ( "rightExpressionId",
                                                        `String right_id );
                                                      ( "rightType",
                                                        `String right_type );
                                                      ( "left",
                                                        expression_ref_json ctx
                                                          left_expr );
                                                      ( "right",
                                                        expression_ref_json ctx
                                                          right_expr );
                                                    ]
                                              | None -> (
                                                  match parse_index_access compact with
                                                  | Some (receiver, index) ->
                                                      let receiver_expr =
                                                        compact_expr receiver
                                                      in
                                                      let index_expr =
                                                        compact_expr index
                                                      in
                                                      let receiver_id =
                                                        expression_id ctx
                                                          receiver_expr
                                                      in
                                                      let index_id =
                                                        expression_id ctx
                                                          index_expr
                                                      in
                                                      let receiver_type =
                                                        expression_type_with_hints ctx
                                                          receiver_expr
                                                      in
                                                      let receiver_vector_element_type =
                                                        vector_element_type
                                                          receiver_type
                                                      in
                                                      let receiver_vector_length =
                                                        vector_length_for_receiver
                                                          ctx.ir receiver
                                                      in
                                                      let index_type =
                                                        expression_type_with_hints ctx
                                                          index_expr
                                                      in
                                                      `Assoc
                                                        [
                                                          ( "kind",
                                                            `String
                                                              "index-access" );
                                                          ( "resultType",
                                                            `String
                                                              (expression_type_with_hints ctx
                                                                 expr) );
                                                          ( "receiverExpressionId",
                                                            `String receiver_id );
                                                          ( "receiverType",
                                                            `String receiver_type
                                                          );
                                                          ( "receiverVectorElementType",
                                                            (match
                                                               receiver_vector_element_type
                                                             with
                                                            | Some typ ->
                                                                `String typ
                                                            | None -> `Null)
                                                          );
                                                          ( "receiverVectorLength",
                                                            (match
                                                               receiver_vector_length
                                                             with
                                                            | Some count ->
                                                                `Int count
                                                            | None -> `Null)
                                                          );
                                                          ( "indexExpressionId",
                                                            `String index_id );
                                                          ( "indexType",
                                                            `String index_type );
                                                          ( "receiver",
                                                            expression_ref_json ctx
                                                              receiver_expr );
                                                          ( "index",
                                                            expression_ref_json ctx
                                                              index_expr );
                                                        ]
                                                  | None -> (
                                                  match parse_function_call compact with
                                                  | Some (name, args) ->
                                                      let arg_exprs =
                                                        List.map compact_expr args
                                                      in
                                                      let arg_ids =
                                                        List.map
                                                          (expression_id ctx)
                                                          arg_exprs
                                                      in
                                                      let arg_types =
                                                        List.map
                                                          (expression_type_with_hints ctx)
                                                          arg_exprs
                                                      in
                                                      `Assoc
                                                        [
                                                          ( "kind",
                                                            `String
                                                              "function-call" );
                                                          ( "functionName",
                                                            `String name );
                                                          ( "resultType",
                                                            `String
                                                              (expression_type_with_hints ctx
                                                                 expr) );
                                                          ( "argumentExpressionIds",
                                                            string_list_json
                                                              arg_ids );
                                                          ( "argumentTypes",
                                                            string_list_json
                                                              arg_types );
                                                          ( "arguments",
                                                            `List
                                                              (List.map
                                                                 (expression_ref_json
                                                                    ctx)
                                                                 arg_exprs) );
                                                        ]
                                                  | None -> (
                                                  match compact with
                                                  | "true" | "false" ->
                                                      `Assoc
                                                        [
                                                          ( "kind",
                                                            `String
                                                              "boolean-literal"
                                                          );
                                                          ( "value",
                                                            `Bool
                                                              (String.equal
                                                                 compact "true")
                                                          );
                                                        ]
                                                  | compact
                                                    when String.length compact > 0
                                                         && compact.[0] = '"' ->
                                                      let payload =
                                                        Option.value
                                                          (compact_string_literal_payload
                                                             compact)
                                                          ~default:compact
                                                      in
                                                      `Assoc
                                                        [
                                                          ( "kind",
                                                            `String
                                                              "bytes-literal"
                                                          );
                                                          ("value", `String payload);
                                                          ( "type",
                                                            `String
                                                              (expression_type
                                                                 ctx.ir expr) );
                                                        ]
                                                  | compact -> (
                                                      match
                                                        parse_decimal_integer_literal
                                                          compact
                                                      with
                                                      | Some literal ->
                                                          `Assoc
                                                            [
                                                              ( "kind",
                                                                `String
                                                                  "uint-literal"
                                                              );
                                                              ( "value",
                                                                uint_literal_json
                                                                  literal );
                                                              ( "type",
                                                                `String
                                                                  (expression_type_with_hints
                                                                     ctx expr)
                                                              );
                                                            ]
                                                      | None ->
                                                          `Assoc
                                                            [
                                                              ( "kind",
                                                                `String
                                                                  "compact-expression"
                                                              );
                                                              ( "compact",
                                                                `String compact );
                                                              ( "type",
                                                                `String
                                                                  (expression_type
                                                                     ctx.ir expr)
                                                              );
                                                            ]))))))))))))))))

and expression_json ctx expr =
  let id = expression_id ctx expr in
  let parent_loc = source_location_for_expr ctx expr in
  let child_id compact =
    let child_expr = { source = compact; compact; compact_checked = compact } in
    note_expression_loc ctx child_expr parent_loc;
    expression_id ctx child_expr
  in
  let child_ids =
    match parse_persistent_hash expr.compact with
    | Some (_type_args, args) ->
        List.map child_id args
    | None -> (
        match parse_map_lookup expr.compact with
        | Some (receiver, key) -> [ child_id receiver; child_id key ]
        | None -> (
            match parse_length_property expr.compact with
            | Some receiver -> [ child_id receiver ]
            | None -> (
                match parse_includes_call expr.compact with
                | Some (receiver, needle) -> [ child_id receiver; child_id needle ]
                | None -> (
                    match parse_data_constr_call expr.compact with
                    | Some (_name, _result_type, args) -> List.map child_id args
                    | None -> (
                        match parse_unary_not expr.compact with
                        | Some operand -> [ child_id operand ]
                        | None -> (
                            match parse_conditional expr.compact with
                            | Some (condition, then_branch, else_branch) ->
                                [
                                  child_id condition;
                                  child_id then_branch;
                                  child_id else_branch;
                                ]
                                    | None -> (
                                        match parse_slice expr.compact with
                                        | Some { slice_source = Some source; _ } ->
                                            [ child_id source ]
                                        | Some _ -> []
                                        | None -> (
                                    match parse_bytes_concat expr.compact with
                                    | Some parse ->
                                        List.map child_id
                                          parse.bytes_concat_components
                                    | None -> (
                                        match parse_top_level_binary expr.compact with
                                        | Some (left, _op, right) ->
                                            [ child_id left; child_id right ]
                                        | None -> (
                                            match parse_index_access expr.compact with
                                            | Some (receiver, index) ->
                                                [ child_id receiver; child_id index ]
                                            | None -> (
                                                match parse_function_call expr.compact with
                                                | Some (_name, args) ->
                                                    List.map child_id args
                                                | None -> [])))))))))))
  in
  `Assoc
    [
      ("id", `String id);
      ("source", `String expr.source);
      ("compact", `String expr.compact);
      ("sourceLocation", loc_to_yojson parent_loc);
      ("type", `String (expression_type_with_hints ctx expr));
      ("childExpressionIds", string_list_json child_ids);
      ( "dependencies",
        string_list_json (dependencies_for_expr ctx.known_names expr) );
      ("emitterSupport", expression_emitter_support_json ctx expr);
      ("node", expression_node_json ctx expr);
    ]

(* Expand a row's node under its captured generation, so children register
   with the program-point clock of their registering operation rather than
   the post-walk clock. Fails closed if the captured key does not reproduce
   the row's own id (generation threading bug, never silent sharing). *)
let with_row_generation ctx id expr f =
  let saved = ctx.gen_override in
  (match Hashtbl.find_opt ctx.row_gen id with
  | Some gen -> ctx.gen_override <- Some gen
  | None -> ());
  (match Hashtbl.find_opt ctx.ids (expression_key ctx expr) with
  | Some found when found = id -> ()
  | _ ->
      ctx.gen_override <- saved;
      failwith
        ("direct-zkir-plan: generation mismatch expanding " ^ id));
  let result = f () in
  ctx.gen_override <- saved;
  result

let rec expression_rows ctx =
  let before = List.length ctx.rows in
  let rows = List.rev ctx.rows in
  rows
  |> List.iter (fun (id, expr) ->
         ignore (with_row_generation ctx id expr (fun () -> expression_json ctx expr)));
  if List.length ctx.rows = before then rows else expression_rows ctx

let expression_order_json rows =
  rows |> List.map fst |> string_list_json

let insert_after_id fields field =
  let rec loop acc = function
    | [] -> List.rev acc @ [ field ]
    | (("id", _) as id_field) :: rest ->
        List.rev_append acc (id_field :: field :: rest)
    | other :: rest -> loop (other :: acc) rest
  in
  loop [] fields

(* R7-FOLLOWUP: stamp each expression row with its program-point
   generation (row_gen, set at registration), so the draft can thread
   SSA value versions without re-deriving the clock. Gated on
   multi-assigned names: circuits without reassignment keep
   byte-identical rows. A row missing its generation keeps no stamp;
   the draft falls back to collapsed wires when stamps are absent. *)
let expression_table_json rows ctx =
  let before = ctx.next_id in
  let stamp = Hashtbl.length ctx.multi_names > 0 in
  let table =
    rows
    |> List.map (fun (id, expr) ->
           let row =
             with_row_generation ctx id expr (fun () ->
                 expression_json ctx expr)
           in
           match row with
           | `Assoc fields when stamp -> (
               match Hashtbl.find_opt ctx.row_gen id with
               | Some gen ->
                   `Assoc (insert_after_id fields ("generation", `Int gen))
               | None -> row)
           | _ -> row)
  in
  if ctx.next_id <> before then
    failwith "direct-zkir-plan: expression table did not converge";
  table

(* R7-FOLLOWUP: stamp each planned operation with its program-point
   generation. The clock advances exactly once per operation_json call
   (gen_clock starts at 0), and the call order is the nested pre-order
   (if, then arms, else arms), so a pre-order walk reproduces gens
   1..N exactly — cross-checked against the clock. Gated by the
   caller on multi-assigned names (byte-identity otherwise). *)
let stamp_operation_generations ctx operations =
  let counter = ref 0 in
  let rec stamp = function
    | `Assoc fields ->
        incr counter;
        let gen_field = ("generation", `Int !counter) in
        let stamp_list = function
          | `List rows -> `List (List.map stamp rows)
          | other -> other
        in
        `Assoc
          (insert_after_id fields gen_field
          |> List.map (fun (name, value) ->
                 if String.equal name "then" || String.equal name "else" then
                   (name, stamp_list value)
                 else (name, value)))
    | other -> other
  in
  let stamped = List.map stamp operations in
  if !counter <> ctx.gen_clock then
    failwith
      (Printf.sprintf
         "direct-zkir-plan: generation stamp count %d <> clock %d" !counter
         ctx.gen_clock);
  stamped

let operation_id ctx =
  let id = Printf.sprintf "op-%04d" ctx.next_op_id in
  ctx.next_op_id <- ctx.next_op_id + 1;
  id

let operation_graph_fields_for_id id ?(reads = []) ?(writes = [])
    ?(value_reads = []) () =
  [
    ("id", `String id);
    ("reads", string_list_json reads);
    ("writes", string_list_json writes);
    ("expressionReads", string_list_json reads);
    ("valueReads", string_list_json value_reads);
    ("valueWrites", string_list_json writes);
  ]

let operation_graph_fields ?(reads = []) ?(writes = []) ?(value_reads = [])
    ctx =
  operation_graph_fields_for_id (operation_id ctx) ~reads ~writes ~value_reads
    ()

let assoc_string name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with Some (`String value) -> Some value | _ -> None)
  | _ -> None

let assoc_int name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some (`Int value) -> Some value
      | _ -> None)
  | _ -> None

let assoc_json name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string_list name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some (`List values) ->
          values
          |> List.filter_map (function `String value -> Some value | _ -> None)
      | _ -> [])
  | _ -> []

let assoc_bool name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let loc_of_json json =
  {
    Cabol_common.Ast.filename =
      Option.value (assoc_string "filename" json) ~default:"";
    line_start = Option.value (assoc_int "line_start" json) ~default:0;
    line_end = Option.value (assoc_int "line_end" json) ~default:0;
    col_start = Option.value (assoc_int "col_start" json) ~default:0;
    col_end = Option.value (assoc_int "col_end" json) ~default:0;
  }

let operation_source_location op =
  match assoc_json "sourceLocation" op with
  | Some loc_json -> loc_of_json loc_json
  | None -> Cabol_common.Ast.dummy_loc

let circuit_plan_compact_name row =
  Option.value (assoc_string "compactName" row) ~default:"<unknown>"

let circuit_plan_emitter_ready row =
  match assoc_json "emitterReadiness" row with
  | Some readiness ->
      assoc_bool "allOperationsSupported" readiness
      && assoc_bool "allExpressionsSupported" readiness
  | None -> false

let rec operation_order_json op =
  let current = match assoc_string "id" op with None -> [] | Some id -> [ id ] in
  let nested name =
    match op with
    | `Assoc fields -> (
        match List.assoc_opt name fields with
        | Some (`List ops) -> List.concat_map operation_order_json ops
        | _ -> [])
    | _ -> []
  in
  current @ nested "then" @ nested "else"

let operation_id_list_json ops =
  ops |> List.concat_map operation_order_json |> string_list_json

let operation_table_entry_json = function
  | `Assoc fields ->
      `Assoc
        (fields
        |> List.filter (fun (name, _value) ->
               not (String.equal name "then" || String.equal name "else")))
  | value -> value

let rec operation_table_rows op =
  let nested name =
    match op with
    | `Assoc fields -> (
        match List.assoc_opt name fields with
        | Some (`List ops) -> List.concat_map operation_table_rows ops
        | _ -> [])
    | _ -> []
  in
  operation_table_entry_json op :: (nested "then" @ nested "else")

let operation_table_json ops =
  ops |> List.concat_map operation_table_rows

let declaration_ref_json (decl : declaration) =
  `Assoc
    [
      ("sourceName", `String decl.source_name);
      ("compactName", `String decl.compact_name);
      ("type", `String decl.value_type.compact_type);
      ( "usage",
        match decl.value_type.usage with
        | None -> `Null
        | Some usage -> `String (Cabol_common.Ast.string_of_usage usage) );
      ("storage", `String (storage_to_string decl.storage));
    ]

let target_type ir target =
  match find_decl_by_compact ir target.compact with
  | Some decl -> Some decl.value_type.compact_type
  | None ->
      Option.map
        (fun entry -> entry.synthetic_entry_type)
        (synthetic_value_entry_by_compact ir target.compact)

let target_type_json ir target =
  match target_type ir target with
  | Some typ -> `String typ
  | None -> `String "unknown"

let map_value_type_json ir map_name =
  match find_decl_by_compact ir map_name with
  | Some { map_of = Some map_decl; _ } ->
      `String (compact_type_of_map_type map_decl.value_type)
  | _ -> `String "unknown"

let operation_emitter_support_json ctx ~source_location op unsupported_reasons =
  `Assoc
    ([
       ("supported", `Bool (unsupported_reasons = []));
       ("emitterKind", `String op);
       ("unsupportedReasons", string_list_json unsupported_reasons);
     ]
    @ unsupported_support_fields ctx ~source_location
        ~subject_kind:"operation" ~subject:op ~emitter_kind:op
        unsupported_reasons)

let target_storage ir target =
  match find_decl_by_compact ir target.compact with
  | Some decl -> Some decl.storage
  | None -> None

let assignment_unsupported_reasons ~disclosure ~target_storage ~target_type
    ~source_type =
  (if disclosure then
     match target_storage with
     | Some Ledger -> []
     | _ -> [ "disclosure-boundary" ]
   else [])
  @
  match target_type with
  | None -> [ "unsupported-assignment-target" ]
  | Some target_type ->
      if String.equal target_type source_type then []
      else [ "unsupported-assignment-type" ]

let return_unsupported_reasons ~circuit_return_type ~statement_value_type
    ~inferred_value_type =
  (if String.equal statement_value_type inferred_value_type then []
   else [ "unsupported-return-value-type" ])
  @
  if String.equal circuit_return_type statement_value_type then []
  else [ "unsupported-return-circuit-type" ]

let return_unit_unsupported_reasons ~circuit_return_type =
  if String.equal circuit_return_type "[]" then []
  else [ "unsupported-return-unit-circuit-type" ]

let if_unsupported_reasons condition_type =
  if String.equal condition_type "Boolean" then []
  else [ "unsupported-if-condition-type" ]

let map_insert_unsupported_reasons ir ~map_name ~key_type ~value_type
    ~disclosure =
  match find_decl_by_compact ir map_name with
  | Some ({ map_of = Some map_decl; _ } as decl) ->
      (if disclosure then
         if decl.storage = Ledger then [] else [ "disclosure-boundary" ]
       else if decl.storage = Ledger then [ "ledger-state" ]
       else [])
      @
      let expected_key_type = compact_type_of_map_type map_decl.key_type in
      let expected_value_type = compact_type_of_map_type map_decl.value_type in
      (if String.equal expected_key_type key_type then []
       else [ "unsupported-map-insert-key-type" ])
      @
      if String.equal expected_value_type value_type then []
      else [ "unsupported-map-insert-value-type" ]
  | _ ->
      (if disclosure then [ "disclosure-boundary" ] else [])
      @ [ "unsupported-map-insert-receiver" ]

let rec operation_json_inner ctx = function
  | Assign { target; source; disclosure; loc } ->
      note_expression_loc ctx source loc;
      let source_id = expression_id ctx source in
      let value_reads = dependencies_for_expr ctx.known_names source in
      let source_type = expression_type_with_hints ctx source in
      let target_type = target_type ctx.ir target in
      let target_storage = target_storage ctx.ir target in
      let unsupported_reasons =
        assignment_unsupported_reasons ~disclosure ~target_storage ~target_type
          ~source_type
      in
      `Assoc
        (operation_graph_fields ~reads:[ source_id ]
           ~writes:[ target.compact ] ~value_reads ctx
        @ [
            ("op", `String "assign");
            ("sourceLocation", loc_to_yojson loc);
            ("target", `String target.compact);
            ("targetSource", `String target.source);
            ("targetType", target_type_json ctx.ir target);
            ("sourceType", `String source_type);
            ("disclosure", `Bool disclosure);
            ( "emitterSupport",
              operation_emitter_support_json ctx ~source_location:loc "assign"
                unsupported_reasons );
            ("expression", expression_ref_json ctx source);
          ])
  | If { condition; then_body; else_body; loc } ->
      note_expression_loc ctx condition loc;
      let id = operation_id ctx in
      let condition_id = expression_id ctx condition in
      let value_reads = dependencies_for_expr ctx.known_names condition in
      let condition_type = expression_type_with_hints ctx condition in
      let then_operations = List.map (operation_json ctx) then_body in
      let else_operations = List.map (operation_json ctx) else_body in
      `Assoc
        (operation_graph_fields_for_id id ~reads:[ condition_id ] ~value_reads
           ()
        @ [
            ("op", `String "if");
            ("sourceLocation", loc_to_yojson loc);
            ("condition", expression_ref_json ctx condition);
            ("thenOperationIds", operation_id_list_json then_operations);
            ("elseOperationIds", operation_id_list_json else_operations);
            ( "conditionType",
              `String condition_type );
            ( "emitterSupport",
              operation_emitter_support_json ctx ~source_location:loc "if"
                (if_unsupported_reasons condition_type) );
            ("then", `List then_operations);
            ("else", `List else_operations);
          ])
  | Return { value; value_type; loc } ->
      note_expression_loc ctx value loc;
      let value_id = expression_id ctx value in
      let value_reads = dependencies_for_expr ctx.known_names value in
      let inferred_value_type = expression_type_with_hints ctx value in
      let unsupported_reasons =
        return_unsupported_reasons
          ~circuit_return_type:ctx.circuit_return_type
          ~statement_value_type:value_type ~inferred_value_type
      in
      `Assoc
        (operation_graph_fields ~reads:[ value_id ] ~value_reads ctx
        @ [
            ("op", `String "return");
            ("sourceLocation", loc_to_yojson loc);
            ("value", expression_ref_json ctx value);
            ("returnType", `String value_type);
            ("inferredValueType", `String inferred_value_type);
            ( "emitterSupport",
              operation_emitter_support_json ctx ~source_location:loc "return"
                unsupported_reasons );
          ])
  | ExitCircuit loc ->
      `Assoc
        (operation_graph_fields ctx
        @ [
            ("op", `String "return-unit");
            ("sourceLocation", loc_to_yojson loc);
            ("returnType", `String "[]");
            ( "emitterSupport",
              operation_emitter_support_json ctx ~source_location:loc "return-unit"
                (return_unit_unsupported_reasons
                   ~circuit_return_type:ctx.circuit_return_type) );
          ])
  | MapInsert { map_name; key; value; operation; disclosure; loc } ->
      note_expression_loc ctx key loc;
      note_expression_loc ctx value loc;
      let key_id = expression_id ctx key in
      let value_id = expression_id ctx value in
      let key_type = expression_type_with_hints ctx key in
      let value_type = expression_type_with_hints ctx value in
      let value_reads =
        (dependencies_for_expr ctx.known_names key
        @ dependencies_for_expr ctx.known_names value)
        |> unique_strings
      in
      let unsupported_reasons =
        map_insert_unsupported_reasons ctx.ir ~map_name ~key_type ~value_type
          ~disclosure
      in
      `Assoc
        (operation_graph_fields ~reads:[ key_id; value_id ] ~writes:[ map_name ]
           ~value_reads ctx
        @ [
            ("op", `String "map-insert");
            ("sourceLocation", loc_to_yojson loc);
            ("mapName", `String map_name);
            ("mapValueType", map_value_type_json ctx.ir map_name);
            ("keyExpression", expression_ref_json ctx key);
            ("keyExpressionId", `String key_id);
            ("keyType", `String key_type);
            ("valueExpression", expression_ref_json ctx value);
            ("valueExpressionId", `String value_id);
            ("valueType", `String value_type);
            ( "mapWriteOperation",
              `String (map_write_operation_to_string operation) );
            ( "mapWriteSourceOperation",
              `String (map_write_source_operation_to_string operation) );
            ( "mapWriteSemantics",
              `String (map_write_operation_semantics operation) );
            ( "mapReadModifyWrite",
              `Bool (map_write_operation_is_read_modify operation) );
            ("disclosure", `Bool disclosure);
            ( "emitterSupport",
              operation_emitter_support_json ctx ~source_location:loc "map-insert"
                unsupported_reasons );
          ]
        @ optional_string_field "mapReadModifyOperator"
            (map_write_operation_operator operation))
  | HostCall { target; compact_target; args; arg_types; returning; loc } ->
      List.iter (fun arg -> note_expression_loc ctx arg loc) args;
      Option.iter (fun expr -> note_expression_loc ctx expr loc) returning;
      let arg_ids = List.map (expression_id ctx) args in
      let value_reads =
        args
        |> List.concat_map (dependencies_for_expr ctx.known_names)
        |> unique_strings
      in
      let value_writes =
        match returning with None -> [] | Some expr -> [ expr.compact ]
      in
      `Assoc
        (operation_graph_fields ~reads:arg_ids ~writes:value_writes ~value_reads
           ctx
        @ [
            ("op", `String "host-call");
            ("sourceLocation", loc_to_yojson loc);
            ("target", `String target);
            ("compactTarget", `String compact_target);
            ("argumentExpressionIds", string_list_json arg_ids);
            ( "arguments",
              `List (List.map (expression_ref_json ctx) args) );
            ("argumentTypes", string_list_json arg_types);
            ( "returning",
              match returning with
              | None -> `Null
              | Some expr -> expression_ref_json ctx expr );
            ( "emitterSupport",
              operation_emitter_support_json ctx ~source_location:loc "host-call"
                [] );
          ])
  | Display { message; loc } ->
      note_expression_loc ctx message loc;
      let message_id = expression_id ctx message in
      let value_reads = dependencies_for_expr ctx.known_names message in
      `Assoc
        (operation_graph_fields ~reads:[ message_id ] ~value_reads ctx
        @ [
            ("op", `String "display");
            ("sourceLocation", loc_to_yojson loc);
            ("message", expression_ref_json ctx message);
            ("messageExpressionId", `String message_id);
            ( "emitterSupport",
              operation_emitter_support_json ctx ~source_location:loc "display"
                [] );
          ])
  | Reject { code; reason; loc } ->
      `Assoc
        (operation_graph_fields ctx
        @ [
            ("op", `String "reject");
            ("sourceLocation", loc_to_yojson loc);
            ("code", `String code);
            ( "reason",
              match reason with None -> `Null | Some text -> `String text );
            ( "emitterSupport",
              operation_emitter_support_json ctx ~source_location:loc "reject"
                [] );
          ])

(* Each planned operation advances the generation clock, so expressions
   mentioning reassigned names key distinctly per program point (R7). *)
and operation_json ctx op =
  ctx.gen_clock <- ctx.gen_clock + 1;
  operation_json_inner ctx op

let working_constant_json ir (decl : declaration) =
  match Compact_gen.compact_value_for_decl ir decl with
  | None -> None
  | Some value ->
      Some
        (`Assoc
          [
            ("sourceName", `String decl.source_name);
            ("compactName", `String decl.compact_name);
            ("type", `String decl.value_type.compact_type);
            ("value", `String value);
          ])

let working_constants_json ir =
  ir.declarations
  |> List.filter (fun (decl : declaration) ->
         decl.storage = Working && decl.value <> None)
  |> List.filter_map (working_constant_json ir)

let unique_declarations_by_compact declarations =
  let seen = Hashtbl.create 32 in
  declarations
  |> List.filter (fun (decl : declaration) ->
         if Hashtbl.mem seen decl.compact_name then false
         else (
           Hashtbl.add seen decl.compact_name ();
           true))

let public_arg_names (circuit : circuit) =
  let names = Hashtbl.create 16 in
  circuit.public_args
  |> List.iter (fun (decl : declaration) ->
         Hashtbl.replace names decl.compact_name ());
  names

(* R7-FOLLOWUP + Wave 1B D3: a Working name carrying an initial value
   is "constant" only while NEVER written. Any producer — single or
   multi, conditional or not — makes it "working": reads after the
   write observe the produced value, and the VALUE initializer is
   only a version-0 seed (see the emitter's Bind_seed path), never a
   substitute for the wire's value. Public args keep "public-input"
   (checked first; the exec line matches them singleton by name+role). *)
let role_for_value public_names assigned_names constant_value
    (decl : declaration) =
  if Hashtbl.mem public_names decl.compact_name then "public-input"
  else
    match decl.storage with
    | Working -> (
        match constant_value with
        | Some _ when not (Hashtbl.mem assigned_names decl.compact_name) ->
            "constant"
        | _ -> "working")
    | Ledger | Witness | Linkage -> storage_to_string decl.storage

let value_json ir public_names assigned_names (decl : declaration) =
  let constant_value = Compact_gen.compact_value_for_decl ir decl in
  let vector_element_type =
    vector_element_type decl.value_type.compact_type
  in
  `Assoc
    [
      ("sourceName", `String decl.source_name);
      ("compactName", `String decl.compact_name);
      ("type", `String decl.value_type.compact_type);
      ( "usage",
        match decl.value_type.usage with
        | None -> `Null
        | Some usage -> `String (Cabol_common.Ast.string_of_usage usage) );
      ( "occursCount",
        match decl.occurs with
        | Some (count, _) -> `Int count
        | None -> `Null );
      ( "vectorElementType",
        match vector_element_type with
        | Some typ -> `String typ
        | None -> `Null );
      ("storage", `String (storage_to_string decl.storage));
      ( "role",
        `String (role_for_value public_names assigned_names constant_value decl)
      );
      ( "constantValue",
        match constant_value with None -> `Null | Some value -> `String value
      );
    ]

let synthetic_value_entry_json entry =
  `Assoc
    [
      ("sourceName", `String entry.synthetic_entry_source_name);
      ("compactName", `String entry.synthetic_entry_compact_name);
      ("type", `String entry.synthetic_entry_type);
      ("storage", `String entry.synthetic_entry_storage);
      ("role", `String "working");
      ("constantValue", `Null);
      ("synthetic", `Bool true);
      ("syntheticKind", `String entry.synthetic_entry_kind);
    ]

let value_table_json ir (circuit : circuit) =
  let public_names = public_arg_names circuit in
  let assigned_names = assigned_names circuit.body in
  let declarations =
    unique_declarations_by_compact (circuit.public_args @ ir.declarations)
  in
  let declared_names =
    let names = Hashtbl.create 32 in
    declarations
    |> List.iter (fun (decl : declaration) ->
           Hashtbl.replace names decl.compact_name ());
    names
  in
  let synthetic_entries =
    (synthetic_occurs_index_entries ir
    |> List.map synthetic_occurs_index_value_entry)
    @ synthetic_occurs_snapshot_entries_for_circuit ir circuit
    @ synthetic_loop_temp_entries ir
  in
  let synthetic_values =
    let seen = Hashtbl.copy declared_names in
    synthetic_entries
    |> List.filter (fun entry ->
           let compact_name = entry.synthetic_entry_compact_name in
           if Hashtbl.mem seen compact_name then false
           else (
             Hashtbl.add seen compact_name ();
             true))
    |> List.map synthetic_value_entry_json
  in
  List.map (value_json ir public_names assigned_names) declarations
  @ synthetic_values

let build_value_lookup values =
  let lookup = Hashtbl.create 32 in
  values
  |> List.iter (fun value ->
         match assoc_string "compactName" value with
         | Some name -> Hashtbl.replace lookup name value
         | None -> ());
  lookup

let value_ref_json lookup name =
  match Hashtbl.find_opt lookup name with
  | Some value -> value
  | None ->
      `Assoc
        [
          ("compactName", `String name);
          ("known", `Bool false);
        ]

let operation_value_flow_entry_json lookup op =
  let operation_id =
    match assoc_string "id" op with Some id -> id | None -> "<unknown>"
  in
  let reads = assoc_string_list "valueReads" op in
  let writes = assoc_string_list "valueWrites" op in
  `Assoc
    [
      ("operationId", `String operation_id);
      ("reads", `List (List.map (value_ref_json lookup) reads));
      ("writes", `List (List.map (value_ref_json lookup) writes));
    ]

let value_flow_json lookup operation_table =
  operation_table |> List.map (operation_value_flow_entry_json lookup)

let operation_emitter_status op =
  let fallback =
    match assoc_string "op" op with
    | Some
        ( "assign" | "if" | "return" | "return-unit" | "reject" | "display" as
        kind ) ->
        (kind, [])
    | Some kind -> (kind, [ "unsupported-operation" ])
    | None -> ("<missing>", [ "missing-operation-kind" ])
  in
  match assoc_json "emitterSupport" op with
  | Some support ->
      let emitter_kind =
        Option.value (assoc_string "emitterKind" support) ~default:(fst fallback)
      in
      (emitter_kind, assoc_string_list "unsupportedReasons" support)
  | None -> fallback

let unsupported_expression_json ctx (id, expr) =
  let emitter_kind, unsupported_reasons = expression_emitter_kind ctx expr in
  `Assoc
    ([
       ("expressionId", `String id);
       ("emitterKind", `String emitter_kind);
       ("unsupportedReasons", string_list_json unsupported_reasons);
     ]
    @ unsupported_support_fields ctx
        ~source_location:(source_location_for_expr ctx expr)
        ~subject_kind:"expression" ~subject:id
        ~emitter_kind unsupported_reasons)

let unsupported_operation_json ctx op =
  let operation_id =
    match assoc_string "id" op with Some id -> id | None -> "<unknown>"
  in
  let emitter_kind, unsupported_reasons = operation_emitter_status op in
  `Assoc
    ([
       ("operationId", `String operation_id);
       ("emitterKind", `String emitter_kind);
       ("unsupportedReasons", string_list_json unsupported_reasons);
     ]
    @ unsupported_support_fields ctx
        ~source_location:(operation_source_location op)
        ~subject_kind:"operation"
        ~subject:operation_id
        ~emitter_kind unsupported_reasons)

let emitter_readiness_json ctx expression_rows operation_table =
  let expression_status =
    expression_rows
    |> List.map (fun ((id, expr) as row) ->
           let _kind, reasons = expression_emitter_kind ctx expr in
           (id, row, reasons))
  in
  let operation_status =
    operation_table
    |> List.map (fun op ->
           let id = Option.value (assoc_string "id" op) ~default:"<unknown>" in
           let _kind, reasons = operation_emitter_status op in
           (id, op, reasons))
  in
  let unsupported_expressions =
    expression_status
    |> List.filter_map (fun (_id, row, reasons) ->
           if reasons = [] then None else Some (unsupported_expression_json ctx row))
  in
  let unsupported_operations =
    operation_status
    |> List.filter_map (fun (_id, op, reasons) ->
           if reasons = [] then None
           else Some (unsupported_operation_json ctx op))
  in
  let supported_expression_ids =
    expression_status
    |> List.filter_map (fun (id, _row, reasons) ->
           if reasons = [] then Some id else None)
  in
  let supported_operation_ids =
    operation_status
    |> List.filter_map (fun (id, _op, reasons) ->
           if reasons = [] then Some id else None)
  in
  let unsupported_reasons =
    (expression_status |> List.concat_map (fun (_id, _row, reasons) -> reasons))
    @ (operation_status |> List.concat_map (fun (_id, _op, reasons) -> reasons))
    |> unique_strings
  in
  let unsupported_diagnostics =
    (expression_status
    |> List.concat_map (fun (id, (_row_id, expr), reasons) ->
           let emitter_kind, _reasons = expression_emitter_kind ctx expr in
           unsupported_diagnostic_rows ctx
             ~source_location:(source_location_for_expr ctx expr)
             ~subject_kind:"expression" ~subject:id ~emitter_kind reasons))
    @ (operation_status
      |> List.concat_map (fun (id, op, reasons) ->
             let emitter_kind, _reasons = operation_emitter_status op in
             unsupported_diagnostic_rows ctx
               ~source_location:(operation_source_location op)
               ~subject_kind:"operation" ~subject:id ~emitter_kind reasons))
  in
  (* DEF-E-21 (D-5): staged reasons stay optimistic (they decide which
     circuits are staged), but the readiness report must also carry the
     refusals the real emitter would issue, so consumers can tell a
     staged-but-refused circuit from an actually supported one. *)
  let emit_refusal_reasons =
    expression_status
    |> List.concat_map (fun (_id, (_row_id, expr), _staging_reasons) ->
           expression_emit_refusal_reasons ctx expr)
    |> unique_strings
  in
  `Assoc
    [
      ("allOperationsSupported", `Bool (unsupported_operations = []));
      ("allExpressionsSupported", `Bool (unsupported_expressions = []));
      ( "emitAlignedAllExpressionsSupported",
        `Bool
          ( unsupported_expressions = [] && emit_refusal_reasons = [] ) );
      ("emitAlignedUnsupportedReasons", string_list_json emit_refusal_reasons);
      ("supportedOperationIds", string_list_json supported_operation_ids);
      ("unsupportedOperations", `List unsupported_operations);
      ("supportedExpressionIds", string_list_json supported_expression_ids);
      ("unsupportedExpressions", `List unsupported_expressions);
      ("unsupportedReasons", string_list_json unsupported_reasons);
      ( "failurePhases",
        if unsupported_reasons = [] then `List []
        else string_list_json [ emitter_unsupported_phase ] );
      ( "diagnosticCodes",
        string_list_json (unsupported_diagnostic_codes unsupported_reasons) );
      ("unsupportedDiagnostics", `List unsupported_diagnostics);
    ]

let circuit_plan_json ir (circuit : circuit) =
  let known_names = known_value_names ir circuit in
  let type_hints = type_hints_for_circuit ir circuit in
  let ctx =
    expression_context ir ~circuit_name:circuit.compact_name
      ~circuit_source_name:circuit.source_name
      ~circuit_return_type:circuit.return_type ~type_hints known_names
  in
  Hashtbl.iter
    (fun name () -> Hashtbl.add ctx.multi_names name ())
    (versioned_names ir circuit.body);
  let rec collect_rmw_maps = function
    | MapInsert { map_name; operation; _ }
      when map_write_operation_is_read_modify operation ->
        Hashtbl.replace ctx.rmw_map_names map_name ()
    | If { then_body; else_body; _ } ->
        List.iter collect_rmw_maps then_body;
        List.iter collect_rmw_maps else_body
    | _ -> ()
  in
  List.iter collect_rmw_maps circuit.body;
  let operations = List.map (operation_json ctx) circuit.body in
  let operations =
    if Hashtbl.length ctx.multi_names > 0 then
      stamp_operation_generations ctx operations
    else operations
  in
  let expression_rows = expression_rows ctx in
  let expressions = expression_table_json expression_rows ctx in
  let values = value_table_json ir circuit in
  let operation_table = operation_table_json operations in
  let value_lookup = build_value_lookup values in
  `Assoc
    [
      ("sourceName", `String circuit.source_name);
      ("compactName", `String circuit.compact_name);
      ("returnType", `String circuit.return_type);
      ("values", `List values);
      ("publicInputs", `List (List.map declaration_ref_json circuit.public_args));
      ("constants", `List (working_constants_json ir));
      ("expressionOrder", expression_order_json expression_rows);
      ("expressions", `List expressions);
      ("operationOrder", operation_id_list_json operations);
      ("operationTable", `List operation_table);
      ("valueFlow", `List (value_flow_json value_lookup operation_table));
      ( "emitterReadiness",
        emitter_readiness_json ctx expression_rows operation_table );
      ("operations", `List operations);
    ]

let eligible_circuit_plan_json ir circuit =
  match circuit_plan_json ir circuit with
  | `Assoc fields -> `Assoc (("eligible", `Bool true) :: fields)
  | value -> value

let blocked_circuit_plan_json ir (circuit, reasons) =
  match circuit_plan_json ir circuit with
  | `Assoc fields ->
      `Assoc
        (("eligible", `Bool false)
        :: ("blockingReasons", string_list_json reasons)
        :: fields)
  | value -> value

let skipped_circuit_json ir ((circuit, reasons) as row) =
  `Assoc
    [
      ("sourceName", `String circuit.source_name);
      ("compactName", `String circuit.compact_name);
      ("returnType", `String circuit.return_type);
      ("reasons", string_list_json reasons);
      ("blockedPlan", blocked_circuit_plan_json ir row);
    ]

let to_yojson ir =
  let rows = eligibility_rows ir in
  let eligible =
    rows
    |> List.filter_map (fun (circuit, reasons) ->
           if reasons = [] then Some circuit else None)
  in
  let eligible_plan_rows =
    List.map (eligible_circuit_plan_json ir) eligible
  in
  let emitter_ready_plan_rows =
    List.filter circuit_plan_emitter_ready eligible_plan_rows
  in
  let emitter_blocked_plan_rows =
    eligible_plan_rows
    |> List.filter (fun row -> not (circuit_plan_emitter_ready row))
  in
  let skipped =
    rows
    |> List.filter_map (fun row ->
           let _circuit, reasons = row in
           if reasons = [] then None else Some (skipped_circuit_json ir row))
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-plan");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String "plan-only");
      ("rawZkirEmitted", `Bool false);
      ("analysisScope", `String "deterministic-boundary-circuit");
      ("contract", `String ir.contract_name);
      ("eligibleCircuits", string_list_json (eligible_circuit_names rows));
      ("eligibleCircuitCount", `Int (List.length eligible_plan_rows));
      ( "emitterReadyCircuits",
        string_list_json
          (List.map circuit_plan_compact_name emitter_ready_plan_rows) );
      ("emitterReadyCircuitCount", `Int (List.length emitter_ready_plan_rows));
      ( "emitterBlockedCircuits",
        string_list_json
          (List.map circuit_plan_compact_name emitter_blocked_plan_rows) );
      ( "emitterBlockedCircuitCount",
        `Int (List.length emitter_blocked_plan_rows) );
      ("skippedCircuits", `List skipped);
      ("circuits", `List eligible_plan_rows);
    ]

let render ir = pp_json (to_yojson ir)
