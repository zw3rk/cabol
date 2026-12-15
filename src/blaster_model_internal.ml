(** Blaster project generation for CABOL theorem annotations. *)

open Cabol_common.Ast

let rec ensure_dir dir =
  if Sys.file_exists dir then begin
    if not (Sys.is_directory dir) then
      failwith (Printf.sprintf "%s exists but is not a directory" dir)
  end else begin
    let parent = Filename.dirname dir in
    if parent <> dir && parent <> "." then ensure_dir parent;
    Sys.mkdir dir 0o755
  end

let write_text_file path content =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let write_binary_file path bytes =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_bytes oc bytes)

let sanitize_lean_name s =
  let b = Buffer.create (String.length s) in
  String.iteri
    (fun i c ->
      let ok =
        (c >= 'A' && c <= 'Z')
        || (c >= 'a' && c <= 'z')
        || (c >= '0' && c <= '9')
        || c = '_'
      in
      let c = if ok then c else '_' in
      if i = 0 && c >= '0' && c <= '9' then Buffer.add_char b '_';
      Buffer.add_char b c)
    s;
  let out = Buffer.contents b in
  if out = "" then "cabol_contract" else out

let lower_lean_name s = sanitize_lean_name (String.lowercase_ascii s)

(* WO-D3: Lean keywords a generated DECLARATION name could collide with.
   The list is explicit by frozen design — Lean's parser stays the final
   arbiter; escaping known keywords + sanitization is the scope (no
   unknown-future-keyword safety). `#eval`/`#check` can never survive
   sanitization (`#` → `_` yields `_eval`/`_check`), they are listed for
   explicitness. *)
let lean_decl_keywords =
  [ "theorem"; "def"; "lemma"; "example"; "instance"; "axiom"; "sorry";
    "match"; "end"; "private"; "section"; "namespace"; "mutual";
    "partial"; "noncomputable"; "unsafe"; "macro"; "syntax"; "set_option";
    "open"; "import"; "structure"; "inductively"; "fun"; "let"; "#eval";
    "#check" ]

let is_lean_decl_keyword s = List.mem s lean_decl_keywords

(* WO-D3: the generated Lean DECLARATION identifier for a CABOL-level
   name. When the sanitized lowered name coincides with a Lean keyword,
   the whole identifier is emitted guillemet-escaped («def») — Lean
   reference §5.2.3 allows identifier components to be surrounded by
   guillemets — so `theorem «theorem» :` parses.

   Escaping is only sound when EVERY consumer of the declaration name
   (Theorems.lean decl and references, manifest `leanTheorem.name`)
   records the same escaped form. The manifest emission lives outside the
   D3 write boundary, so an escaped name cannot round-trip today; per the
   frozen WO fallback, [validate_theorem_names] below therefore rejects
   keyword-colliding theorem names with a source-located error instead of
   emitting them inconsistently. For every name that passes validation,
   [lean_decl_name] is identical to [lower_lean_name].

   Apply ONLY at the bare declaration-name emission boundary. Never fold
   this into `lower_lean_name`/`sanitize_lean_name`: prefixed names
   (`cabolInteger_…`, `cabolBlasterDiagnostic_…`, `applied_…`) are
   already keyword-safe as full identifiers, and an embedded
   `cabolBytes_«end»` would be a token form Lean does not define. *)
let lean_decl_name s =
  let lowered = lower_lean_name s in
  if is_lean_decl_keyword lowered then "«" ^ lowered ^ "»" else lowered

(* DEF-G-13: Lean 4 string literals do not accept OCaml %S escaping
   (decimal backslash-escapes, and raw non-ASCII bytes pass through
   unescaped). Emit only the escapes Lean defines — escaped quote,
   escaped backslash, newline, tab, carriage return — printable ASCII
   verbatim, and two-digit hex escapes for every other byte, so generated
   Spec.lean always parses. *)
let lean_string s =
  let b = Buffer.create (String.length s + 2) in
  Buffer.add_char b '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | '\t' -> Buffer.add_string b "\\t"
      | '\r' -> Buffer.add_string b "\\r"
      | c when Char.code c >= 32 && Char.code c <= 126 -> Buffer.add_char b c
      | c -> Buffer.add_string b (Printf.sprintf "\\x%02X" (Char.code c)))
    s;
  Buffer.add_char b '"';
  Buffer.contents b

let json_string s = Yojson.Safe.to_string (`String s)

let hex_char_value = function
  | '0' .. '9' as c -> Char.code c - Char.code '0'
  | 'a' .. 'f' as c -> Char.code c - Char.code 'a' + 10
  | 'A' .. 'F' as c -> Char.code c - Char.code 'A' + 10
  | c ->
      failwith
        (Printf.sprintf
           "Invalid hexadecimal character in Blaster byte literal: %c" c)

let hex_byte_values hex =
  let len = String.length hex in
  if len mod 2 <> 0 then
    failwith
      (Printf.sprintf
         "Invalid hexadecimal byte literal for Blaster: odd length %d" len);
  List.init (len / 2) (fun i ->
    let hi = hex_char_value hex.[i * 2] in
    let lo = hex_char_value hex.[(i * 2) + 1] in
    (hi lsl 4) lor lo)

let lean_byte_string_literal bytes =
  let b = Buffer.create ((List.length bytes * 4) + 2) in
  Buffer.add_char b '"';
  List.iter
    (fun byte ->
      if byte < 0 || byte > 255 then
        invalid_arg
          (Printf.sprintf "Lean byte literal out of UInt8 range: %d" byte);
      Buffer.add_string b (Printf.sprintf "\\x%02X" byte))
    bytes;
  Buffer.add_char b '"';
  Buffer.contents b

let lean_bytes_from_hex hex =
  Printf.sprintf "{ data := %s }"
    (lean_byte_string_literal (hex_byte_values hex))

let lean_selected_byte_constant kind value =
  match kind with
  | SelectAssetName -> lean_string value
  | SelectPolicyId | SelectDatumHash -> lean_bytes_from_hex value

let show_script_purpose = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

let named_contract_purpose program =
  match program.identification.node.script_purpose with
  | Named purpose -> purpose
  | No_context | Any_purpose ->
      failwith
        "Blaster models named script purposes only; this program declares no \
         purpose (R1) or ANY (R2)"

let theorem_effective_purpose program theorem =
  match theorem.node.theorem_purpose with
  | Some purpose -> purpose
  | None -> named_contract_purpose program

let current_policy_id_operand = function
  | OpIdentifier id ->
      String.equal (String.uppercase_ascii id) "CURRENT-POLICY-ID"
  | _ -> false

let show_source_location loc =
  if loc.filename = "" then
    "unknown source location"
  else
    Printf.sprintf "%s:%d:%d-%d:%d"
      loc.filename
      loc.line_start
      loc.col_start
      loc.line_end
      loc.col_end

let loc_filename loc =
  if loc.filename = "" then None else Some loc.filename

let program_source_filename program =
  let theorem_locs =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem -> theorem.loc)
  in
  [
    program.identification.loc;
    program.environment.loc;
    program.data.loc;
    program.verification.loc;
    program.procedure.loc;
  ]
  @ theorem_locs
  |> List.find_map loc_filename
  |> Option.value ~default:""

let with_source_location loc message =
  Printf.sprintf "%s (at %s)" message (show_source_location loc)

let validate_theorem_purposes program =
  let contract_purpose = named_contract_purpose program in
  program.verification.node.blaster_theorems
  |> List.iter (fun theorem ->
       match theorem.node.theorem_purpose with
       | None -> ()
       | Some purpose when purpose = contract_purpose -> ()
       | Some purpose ->
           failwith
             (with_source_location theorem.loc
                (Printf.sprintf
                   "Blaster theorem %s targets %s, but contract purpose is %s"
                   theorem.node.theorem_name
                   (show_script_purpose purpose)
                   (show_script_purpose contract_purpose))))

let lean_input_constructor = function
  | Spending -> "spendingInputs"
  | Minting -> "mintingInputs"
  | Certifying -> "certifyingInputs"
  | Rewarding -> "rewardingInputs"
  | Voting -> "votingInputs"
  | Proposing -> "proposingInputs"

let rec show_operand = function
  | OpIdentifier id -> id
  | OpQualified (field, record) -> Printf.sprintf "%s OF %s" field record
  | OpQualifiedMulti (field, records) ->
      Printf.sprintf "%s OF %s" field (String.concat " OF " records)
  | OpLiteral lit -> Printf.sprintf "%S" lit
  | OpInteger n -> string_of_int n
  | OpDecimal (v, s) -> Cabol_common.Ast_pp.decimal_literal_text v s
  | OpBool true -> "TRUE"
  | OpBool false -> "FALSE"
  | OpArrayAccess (arr, indices) ->
      Printf.sprintf "%s(%s)" arr
        (String.concat ", " (List.map show_operand indices))
  | OpQualifiedArray (field, record, indices) ->
      Printf.sprintf "%s OF %s(%s)" field record
        (String.concat ", " (List.map show_operand indices))
  | OpFunctionCall (name, args) ->
      Printf.sprintf "FUNCTION %s(%s)" name
        (String.concat ", " (List.map show_operand args))

let operand_sort_key operand = String.uppercase_ascii (show_operand operand)

let unique_operands xs =
  List.sort_uniq
    (fun a b -> String.compare (operand_sort_key a) (operand_sort_key b))
    xs

let rec operand_function_depth = function
  | OpFunctionCall (_, args) ->
      1 + List.fold_left
            (fun max_depth operand ->
               max max_depth (operand_function_depth operand))
            0 args
  | _ -> 0

let dependency_order_operands xs =
  xs
  |> unique_operands
  |> List.sort
       (fun a b ->
          match compare (operand_function_depth a) (operand_function_depth b) with
          | 0 -> String.compare (operand_sort_key a) (operand_sort_key b)
          | n -> n)

let show_theorem_comparison_op = function
  | LessThan -> "IS LESS THAN"
  | GreaterThan -> "IS GREATER THAN"
  | NotLessThan -> "IS NOT LESS THAN"
  | NotGreaterThan -> "IS NOT GREATER THAN"
  | Equal -> "IS EQUAL TO"
  | NotEqual -> "IS NOT EQUAL TO"

let show_count_expectation = function
  | BlasterCountExactly expected -> show_operand expected
  | BlasterCountAtLeast expected ->
      Printf.sprintf "AT LEAST %s" (show_operand expected)

let show_predicate = function
  | BlasterFunctionBoolIs (operand, expected) ->
      Printf.sprintf "%s IS %s"
        (show_operand operand)
        (if expected then "TRUE" else "FALSE")
  | BlasterTransactionSignedBy operand ->
      Printf.sprintf "TRANSACTION SIGNED BY %s" (show_operand operand)
  | BlasterTransactionSignedByAtLeast (signers, threshold) ->
      Printf.sprintf "TRANSACTION SIGNED BY %s AT LEAST %s"
        (String.concat ", " (List.map show_operand signers))
        (show_operand threshold)
  | BlasterTransactionFeeIs expected ->
      Printf.sprintf "TRANSACTION FEE IS %s" (show_operand expected)
  | BlasterTransactionFeeCompare (op, expected) ->
      Printf.sprintf "TRANSACTION FEE %s %s"
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterValidityRangeStartAfter operand ->
      Printf.sprintf "VALIDITY-RANGE START IS AFTER %s" (show_operand operand)
  | BlasterValidityRangeStartBefore operand ->
      Printf.sprintf "VALIDITY-RANGE START IS BEFORE %s" (show_operand operand)
  | BlasterValidityRangeEndAfter operand ->
      Printf.sprintf "VALIDITY-RANGE END IS AFTER %s" (show_operand operand)
  | BlasterValidityRangeEndBefore operand ->
      Printf.sprintf "VALIDITY-RANGE END IS BEFORE %s" (show_operand operand)
  | BlasterInputsContainCount (target, expected) ->
      Printf.sprintf "INPUTS CONTAIN %s COUNT %s"
        (show_operand target) (show_count_expectation expected)
  | BlasterReferenceInputsContainCount (target, expected) ->
      Printf.sprintf "REFERENCE-INPUTS CONTAIN %s COUNT %s"
        (show_operand target) (show_count_expectation expected)
  | BlasterInputsAtScriptHashCount (script_hash, expected) ->
      Printf.sprintf "INPUTS AT SCRIPT-HASH %s COUNT %s"
        (show_operand script_hash) (show_count_expectation expected)
  | BlasterReferenceInputsAtScriptHashCount (script_hash, expected) ->
      Printf.sprintf "REFERENCE-INPUTS AT SCRIPT-HASH %s COUNT %s"
        (show_operand script_hash) (show_count_expectation expected)
  | BlasterInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashCount (script_hash, expected) ->
      Printf.sprintf "OUTPUTS AT SCRIPT-HASH %s COUNT %s"
        (show_operand script_hash) (show_count_expectation expected)
  | BlasterInputAtScriptHash (index, script_hash) ->
      Printf.sprintf "INPUT %d AT SCRIPT-HASH %s"
        index
        (show_operand script_hash)
  | BlasterInputAtScriptHashDatumFieldEquals
      (input_index, script_hash, field_index, expected) ->
      Printf.sprintf
        "INPUT %d AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s"
        input_index
        (show_operand script_hash)
        field_index
        (show_operand expected)
  | BlasterInputAtScriptHashLovelaceTotalQuantity
      (input_index, script_hash, expected) ->
      Printf.sprintf
        "INPUT %d AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        input_index
        (show_operand script_hash)
        (show_operand expected)
  | BlasterInputAtScriptHashAssetTotalQuantity
      (input_index, script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUT %d AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        input_index
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputAtScriptHash (index, script_hash) ->
      Printf.sprintf "OUTPUT %d AT SCRIPT-HASH %s"
        index
        (show_operand script_hash)
  | BlasterOutputAtScriptHashDatumFieldEquals
      (output_index, script_hash, field_index, expected) ->
      Printf.sprintf
        "OUTPUT %d AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s"
        output_index
        (show_operand script_hash)
        field_index
        (show_operand expected)
  | BlasterOutputAtScriptHashLovelaceTotalQuantity
      (output_index, script_hash, expected) ->
      Printf.sprintf
        "OUTPUT %d AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        output_index
        (show_operand script_hash)
        (show_operand expected)
  | BlasterOutputAtScriptHashAssetTotalQuantity
      (output_index, script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUT %d AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        output_index
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputAtAddress (index, address) ->
      Printf.sprintf "OUTPUT %d AT ADDRESS %s"
        index
        (show_operand address)
  | BlasterOutputAtAddressLovelaceAtLeast
      (output_index, address, minimum) ->
      Printf.sprintf
        "OUTPUT %d AT ADDRESS %s WITH LOVELACE AT LEAST %s"
        output_index
        (show_operand address)
        (show_operand minimum)
  | BlasterOutputAtAddressAssetTotalQuantity
      (output_index, address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUT %d AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        output_index
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterReferenceInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterOutputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterReferenceInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand expected)
  | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand expected)
  | BlasterOutputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand expected)
  | BlasterInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand script_hash)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand script_hash)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterInputsAtAddressCount (address, expected) ->
      Printf.sprintf "INPUTS AT ADDRESS %s COUNT %s"
        (show_operand address) (show_count_expectation expected)
  | BlasterReferenceInputsAtAddressCount (address, expected) ->
      Printf.sprintf "REFERENCE-INPUTS AT ADDRESS %s COUNT %s"
        (show_operand address) (show_count_expectation expected)
  | BlasterOutputsAtAddressCount (address, expected) ->
      Printf.sprintf "OUTPUTS AT ADDRESS %s COUNT %s"
        (show_operand address) (show_count_expectation expected)
  | BlasterCurrentDatumIs expected ->
      Printf.sprintf "CURRENT-DATUM IS %s"
        (show_operand expected)
  | BlasterCurrentRedeemerIs expected ->
      Printf.sprintf "CURRENT-REDEEMER IS %s"
        (show_operand expected)
  | BlasterOutputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand script_hash)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand script_hash)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand script_hash)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand script_hash)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-HASH %s COUNT %s"
        (show_operand script_hash)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-HASH %s COUNT %s"
        (show_operand script_hash)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-HASH %s COUNT %s"
        (show_operand script_hash)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand address)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand address)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterInputsAtAddressLovelaceTotalQuantity (address, expected) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand expected)
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity
      (address, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand expected)
  | BlasterInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterReferenceInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterReferenceInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand address)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterOutputsAtAddressLovelaceTotalQuantity (address, expected) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand expected)
  | BlasterOutputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterOutputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterInputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand address)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand address)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand address)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand address)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand address)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand address)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumHashCount
      (address, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-HASH %s COUNT %s"
        (show_operand address)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumHashCount
      (address, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-HASH %s COUNT %s"
        (show_operand address)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumHashCount
      (address, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-HASH %s COUNT %s"
        (show_operand address)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterCurrentDatumConstrTagIs expected ->
      Printf.sprintf "CURRENT-DATUM CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentDatumDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-DATUM DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentDatumDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-DATUM DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentDatumDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-DATUM DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentRedeemerConstrTagIs expected ->
      Printf.sprintf "CURRENT-REDEEMER CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentRedeemerDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-REDEEMER DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentRedeemerDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-REDEEMER DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentRedeemerDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-REDEEMER DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentPolicyIdIs expected ->
      Printf.sprintf "CURRENT-POLICY-ID IS %s" (show_operand expected)
  | BlasterCurrentSpendingUtxoIs expected ->
      Printf.sprintf "CURRENT-SPENDING-UTXO IS %s" (show_operand expected)
  | BlasterCurrentSpendingUtxoIsInput index ->
      Printf.sprintf "CURRENT-SPENDING-UTXO IS INPUT %d" index
  | BlasterCurrentCertificateIs expected ->
      Printf.sprintf "CURRENT-CERTIFICATE IS %s" (show_operand expected)
  | BlasterCurrentCertificateConstrTagIs expected ->
      Printf.sprintf "CURRENT-CERTIFICATE CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentCertificateDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-CERTIFICATE DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentCertificateDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-CERTIFICATE DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentCertificateDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-CERTIFICATE DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentCertIndexIs expected ->
      Printf.sprintf "CURRENT-CERT-INDEX IS %s" (show_operand expected)
  | BlasterCurrentCertIndexCompare (op, expected) ->
      Printf.sprintf "CURRENT-CERT-INDEX %s %s"
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentProposalActionIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL-ACTION IS %s"
        (show_operand expected)
  | BlasterCurrentProposalActionConstrTagIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL ACTION CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentProposalActionDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL ACTION DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalActionDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL ACTION DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentProposalActionDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "CURRENT-PROPOSAL ACTION DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL IS %s" (show_operand expected)
  | BlasterCurrentProposalConstrTagIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentProposalDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentProposalDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalIndexIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL-INDEX IS %s" (show_operand expected)
  | BlasterCurrentProposalIndexCompare (op, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL-INDEX %s %s"
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentStakeCredentialIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED IS %s" (show_operand expected)
  | BlasterCurrentStakeCredentialConstrTagIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialKeyHashIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED KEY-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialScriptHashIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED SCRIPT-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-STAKE-CRED DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentStakeCredentialDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-STAKE-CRED DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentStakeCredentialDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-STAKE-CRED DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentVoterIs expected ->
      Printf.sprintf "CURRENT-VOTER IS %s" (show_operand expected)
  | BlasterCurrentVoterConstrTagIs expected ->
      Printf.sprintf "CURRENT-VOTER CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentVoterDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-VOTER DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentVoterDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-VOTER DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentVoterDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-VOTER DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentVoterCommitteeKeyHashIs expected ->
      Printf.sprintf "CURRENT-VOTER COMMITTEE KEY-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterCommitteeScriptHashIs expected ->
      Printf.sprintf "CURRENT-VOTER COMMITTEE SCRIPT-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterDRepKeyHashIs expected ->
      Printf.sprintf "CURRENT-VOTER DREP KEY-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterDRepScriptHashIs expected ->
      Printf.sprintf "CURRENT-VOTER DREP SCRIPT-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterStakePoolKeyHashIs expected ->
      Printf.sprintf "CURRENT-VOTER STAKE-POOL KEY-HASH IS %s"
        (show_operand expected)
  | BlasterMintCurrentPolicyAssetCount expected ->
      Printf.sprintf "MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT %s"
        (show_count_expectation expected)
  | BlasterMintPolicyAssetCount (policy_id, expected) ->
      Printf.sprintf "MINT CONTAINS %s ASSET-COUNT %s"
        (show_operand policy_id)
        (show_count_expectation expected)
  | BlasterMintCurrentPolicyTotalQuantity expected ->
      Printf.sprintf "MINT CONTAINS CURRENT-POLICY-ID TOTAL-QUANTITY %s"
        (show_operand expected)
  | BlasterMintCurrentPolicyAssetTotalQuantity (asset_name, expected) ->
      Printf.sprintf
        "MINT CONTAINING ASSET CURRENT-POLICY-ID %s TOTAL-QUANTITY %s"
        (show_operand asset_name)
        (show_operand expected)
  | BlasterMintAssetTotalQuantity (policy_id, asset_name, expected) ->
      Printf.sprintf
        "MINT CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)

let show_conclusion = function
  | BlasterAcceptsImplies [] -> "SCRIPT ACCEPTS THEN TRUE"
  | BlasterAcceptsImplies predicates ->
      Printf.sprintf "SCRIPT ACCEPTS THEN %s"
        (String.concat " AND " (List.map show_predicate predicates))
  | BlasterPredicatesImplyAccepts predicates ->
      Printf.sprintf "%s THEN SCRIPT ACCEPTS"
        (String.concat " AND " (List.map show_predicate predicates))

let conclusion_direction = function
  | BlasterAcceptsImplies _ -> "accepts-implies"
  | BlasterPredicatesImplyAccepts _ -> "predicates-imply-accepts"

let conclusion_predicates = function
  | BlasterAcceptsImplies predicates
  | BlasterPredicatesImplyAccepts predicates ->
      predicates

let source_location_json loc =
  Printf.sprintf
    {|{
        "filename": %s,
        "lineStart": %d,
        "lineEnd": %d,
        "columnStart": %d,
        "columnEnd": %d
      }|}
    (json_string loc.filename)
    loc.line_start
    loc.line_end
    loc.col_start
    loc.col_end

let source_file_json filename =
  Printf.sprintf
    {|{
    "filename": %s
  }|}
    (json_string filename)

let predicate_required_purpose = function
  | BlasterCurrentDatumIs _
  | BlasterCurrentDatumConstrTagIs _
  | BlasterCurrentDatumDataFieldEquals _
  | BlasterCurrentDatumDataFieldCompare _
  | BlasterCurrentDatumDataFieldConstrTagIs _
  | BlasterCurrentSpendingUtxoIs _
  | BlasterCurrentSpendingUtxoIsInput _ ->
      Some Spending
  | BlasterCurrentPolicyIdIs _
  | BlasterMintCurrentPolicyAssetCount _
  | BlasterMintCurrentPolicyTotalQuantity _
  | BlasterMintCurrentPolicyAssetTotalQuantity _ ->
      Some Minting
  | BlasterCurrentCertificateIs _
  | BlasterCurrentCertificateConstrTagIs _
  | BlasterCurrentCertificateDataFieldEquals _
  | BlasterCurrentCertificateDataFieldCompare _
  | BlasterCurrentCertificateDataFieldConstrTagIs _
  | BlasterCurrentCertIndexIs _
  | BlasterCurrentCertIndexCompare _ ->
      Some Certifying
  | BlasterCurrentProposalActionIs _
  | BlasterCurrentProposalActionConstrTagIs _
  | BlasterCurrentProposalActionDataFieldEquals _
  | BlasterCurrentProposalActionDataFieldCompare _
  | BlasterCurrentProposalActionDataFieldConstrTagIs _
  | BlasterCurrentProposalIs _
  | BlasterCurrentProposalConstrTagIs _
  | BlasterCurrentProposalDataFieldEquals _
  | BlasterCurrentProposalDataFieldCompare _
  | BlasterCurrentProposalDataFieldConstrTagIs _
  | BlasterCurrentProposalIndexIs _
  | BlasterCurrentProposalIndexCompare _ ->
      Some Proposing
  | BlasterCurrentStakeCredentialIs _
  | BlasterCurrentStakeCredentialConstrTagIs _
  | BlasterCurrentStakeCredentialKeyHashIs _
  | BlasterCurrentStakeCredentialScriptHashIs _
  | BlasterCurrentStakeCredentialDataFieldEquals _
  | BlasterCurrentStakeCredentialDataFieldCompare _
  | BlasterCurrentStakeCredentialDataFieldConstrTagIs _ ->
      Some Rewarding
  | BlasterCurrentVoterIs _
  | BlasterCurrentVoterConstrTagIs _
  | BlasterCurrentVoterDataFieldEquals _
  | BlasterCurrentVoterDataFieldCompare _
  | BlasterCurrentVoterDataFieldConstrTagIs _
  | BlasterCurrentVoterCommitteeKeyHashIs _
  | BlasterCurrentVoterCommitteeScriptHashIs _
  | BlasterCurrentVoterDRepKeyHashIs _
  | BlasterCurrentVoterDRepScriptHashIs _
  | BlasterCurrentVoterStakePoolKeyHashIs _ ->
      Some Voting
  | BlasterTransactionSignedBy _
  | BlasterFunctionBoolIs _
  | BlasterTransactionSignedByAtLeast _
  | BlasterTransactionFeeIs _
  | BlasterTransactionFeeCompare _
  | BlasterValidityRangeStartAfter _
  | BlasterValidityRangeStartBefore _
  | BlasterValidityRangeEndAfter _
  | BlasterValidityRangeEndBefore _
  | BlasterInputsContainCount _
  | BlasterReferenceInputsContainCount _
  | BlasterInputsAtScriptHashCount _
  | BlasterReferenceInputsAtScriptHashCount _
  | BlasterInputsAtScriptHashDatumFieldEqualsCount _
  | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount _
  | BlasterInputsAtScriptHashDatumFieldCompareCount _
  | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount _
  | BlasterInputsAtScriptHashDatumFieldConstrTagCount _
  | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount _
  | BlasterInputsAtScriptHashDatumFromCount _
  | BlasterReferenceInputsAtScriptHashDatumFromCount _
  | BlasterOutputsAtScriptHashCount _
  | BlasterInputAtScriptHash _
  | BlasterInputAtScriptHashDatumFieldEquals _
  | BlasterInputAtScriptHashLovelaceTotalQuantity _
  | BlasterInputAtScriptHashAssetTotalQuantity _
  | BlasterOutputAtScriptHash _
  | BlasterOutputAtScriptHashDatumFieldEquals _
  | BlasterOutputAtScriptHashLovelaceTotalQuantity _
  | BlasterOutputAtScriptHashAssetTotalQuantity _
  | BlasterOutputAtAddress _
  | BlasterOutputAtAddressLovelaceAtLeast _
  | BlasterOutputAtAddressAssetTotalQuantity _
  | BlasterInputsAtScriptHashAssetCount _
  | BlasterReferenceInputsAtScriptHashAssetCount _
  | BlasterOutputsAtScriptHashAssetCount _
  | BlasterInputsAtScriptHashAssetTotalQuantity _
  | BlasterReferenceInputsAtScriptHashAssetTotalQuantity _
  | BlasterOutputsAtScriptHashAssetTotalQuantity _
  | BlasterInputsAtScriptHashLovelaceTotalQuantity _
  | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity _
  | BlasterOutputsAtScriptHashLovelaceTotalQuantity _
  | BlasterInputsAtScriptHashLovelaceAtLeastCount _
  | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount _
  | BlasterOutputsAtScriptHashLovelaceAtLeastCount _
  | BlasterMintAssetTotalQuantity _
  | BlasterMintPolicyAssetCount _
  | BlasterOutputsAtScriptHashDatumFieldEqualsCount _
  | BlasterOutputsAtScriptHashDatumFieldCompareCount _
  | BlasterOutputsAtScriptHashDatumFieldConstrTagCount _
  | BlasterOutputsAtScriptHashDatumFromCount _
  | BlasterInputsAtScriptHashDatumHashCount _
  | BlasterReferenceInputsAtScriptHashDatumHashCount _
  | BlasterOutputsAtScriptHashDatumHashCount _
  | BlasterOutputsAtAddressLovelaceAtLeastCount _
  | BlasterInputsAtAddressLovelaceAtLeastCount _
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount _
  | BlasterOutputsAtAddressCount _
  | BlasterInputsAtAddressCount _
  | BlasterReferenceInputsAtAddressCount _
  | BlasterOutputsAtAddressLovelaceTotalQuantity _
  | BlasterInputsAtAddressLovelaceTotalQuantity _
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity _
  | BlasterCurrentRedeemerConstrTagIs _
  | BlasterCurrentRedeemerDataFieldEquals _
  | BlasterCurrentRedeemerDataFieldCompare _
  | BlasterCurrentRedeemerIs _
  | BlasterCurrentRedeemerDataFieldConstrTagIs _
  | BlasterInputsAtAddressAssetCount _
  | BlasterReferenceInputsAtAddressAssetCount _
  | BlasterInputsAtAddressAssetTotalQuantity _
  | BlasterReferenceInputsAtAddressAssetTotalQuantity _
  | BlasterOutputsAtAddressAssetCount _
  | BlasterOutputsAtAddressAssetTotalQuantity _
  | BlasterInputsAtAddressDatumFieldEqualsCount _
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount _
  | BlasterInputsAtAddressDatumFieldCompareCount _
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount _
  | BlasterInputsAtAddressDatumFieldConstrTagCount _
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount _
  | BlasterInputsAtAddressDatumFromCount _
  | BlasterReferenceInputsAtAddressDatumFromCount _
  | BlasterOutputsAtAddressDatumFieldEqualsCount _
  | BlasterOutputsAtAddressDatumFieldCompareCount _
  | BlasterOutputsAtAddressDatumFieldConstrTagCount _
  | BlasterOutputsAtAddressDatumFromCount _
  | BlasterInputsAtAddressDatumHashCount _
  | BlasterReferenceInputsAtAddressDatumHashCount _
  | BlasterOutputsAtAddressDatumHashCount _ ->
      None

let validate_theorem_predicate_purposes program =
  let contract_purpose = named_contract_purpose program in
  let check_predicate theorem pred =
    let theorem_purpose =
      Option.value theorem.node.theorem_purpose ~default:contract_purpose
    in
    match predicate_required_purpose pred with
    | None -> ()
    | Some required when required = theorem_purpose -> ()
    | Some required ->
        failwith
          (with_source_location theorem.loc
             (Printf.sprintf
                "Blaster theorem %s uses %s, but that predicate requires %s and theorem targets %s"
                theorem.node.theorem_name
                (show_predicate pred)
                (show_script_purpose required)
                (show_script_purpose theorem_purpose)))
  in
  let check_conclusion theorem = function
    | BlasterAcceptsImplies predicates ->
        List.iter (check_predicate theorem) predicates
    | BlasterPredicatesImplyAccepts predicates ->
        List.iter (check_predicate theorem) predicates
  in
  List.iter
    (fun theorem -> check_conclusion theorem theorem.node.conclusion)
    program.verification.node.blaster_theorems

let validate_theorem_names program =
  let seen = Hashtbl.create 16 in
  program.verification.node.blaster_theorems
  |> List.iter (fun theorem ->
       let source_name = theorem.node.theorem_name in
       let lowered = lower_lean_name source_name in
       (* WO-D3 fallback: a theorem whose name lowers onto a Lean keyword
          cannot be emitted consistently — the declaration would have to
          be guillemet-escaped while the project manifest records the
          plain sanitized form. Reject loudly at the shared validation
          gate (runs before every generation entry point) instead of
          emitting an unparseable declaration or a manifest that names no
          real declaration. The CABOL surface is untouched; renaming the
          theorem is the fix. *)
       if is_lean_decl_keyword lowered then
         failwith
           (with_source_location theorem.loc
              (Printf.sprintf
                 "Blaster theorem %s lowers to Lean keyword %s; theorem names that collide with Lean keywords are rejected because the generated declaration and the project manifest could not record the same (escaped) name; rename the theorem"
                 source_name lowered));
       (* Uniqueness operates on the name that will actually be emitted
          (identical to the sanitized form for every name that passes the
          keyword gate above). *)
       let lean_name = lean_decl_name source_name in
       match Hashtbl.find_opt seen lean_name with
       | None -> Hashtbl.add seen lean_name (source_name, theorem.loc)
       | Some (previous, previous_loc) ->
           failwith
             (with_source_location theorem.loc
                (Printf.sprintf
                   "Blaster theorem %s lowers to Lean name %s, already used by theorem %s at %s; theorem names must be unique after Lean sanitization"
                   source_name
                   lean_name
                   previous
                   (show_source_location previous_loc))))

let validate_theorems program =
  validate_theorem_names program;
  validate_theorem_purposes program;
  validate_theorem_predicate_purposes program

let split_once c s =
  match String.index_opt s c with
  | None -> None
  | Some i ->
      let left = String.sub s 0 i in
      let right = String.sub s (i + 1) (String.length s - i - 1) in
      Some (left, right)

let string_has_prefix ~prefix s =
  let prefix_len = String.length prefix in
  String.length s >= prefix_len
  && String.sub s 0 prefix_len = prefix

let string_has_suffix ~suffix s =
  let suffix_len = String.length suffix in
  let len = String.length s in
  len >= suffix_len
  && String.sub s (len - suffix_len) suffix_len = suffix

let string_contains ~needle s =
  let needle_len = String.length needle in
  let len = String.length s in
  if needle_len = 0 then true
  else if needle_len > len then false
  else
    let rec loop i =
      i + needle_len <= len
      && (String.sub s i needle_len = needle || loop (i + 1))
    in
    loop 0

let lean_identifier_char = function
  | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' | '\'' -> true
  | _ -> false

let string_contains_lean_identifier ~needle s =
  let needle_len = String.length needle in
  let len = String.length s in
  if needle_len = 0 then true
  else if needle_len > len then false
  else
    let rec loop i =
      if i + needle_len > len then
        false
      else if String.sub s i needle_len = needle then
        let before_ok =
          i = 0 || not (lean_identifier_char s.[i - 1])
        in
        let after_index = i + needle_len in
        let after_ok =
          after_index = len || not (lean_identifier_char s.[after_index])
        in
        (before_ok && after_ok) || loop (i + 1)
      else
        loop (i + 1)
    in
    loop 0

let count_substring ~needle s =
  let needle_len = String.length needle in
  let len = String.length s in
  if needle_len = 0 || needle_len > len then 0
  else
    let rec loop i acc =
      if i + needle_len > len then acc
      else if String.sub s i needle_len = needle then
        loop (i + needle_len) (acc + 1)
      else
        loop (i + 1) acc
    in
    loop 0 0

let count_lines s =
  let len = String.length s in
  if len = 0 then 0
  else
    let rec loop i acc =
      if i >= len then acc
      else
        loop (i + 1) (if s.[i] = '\n' then acc + 1 else acc)
    in
    loop 0 1

let entry_paragraph_is_unconditional_accept program =
  match program.procedure.node.paragraphs with
  | [] -> false
  | entry :: _ ->
      (match List.concat entry.node.sentences with
       | [{ node = AcceptStmt; _ }] -> true
       | _ -> false)

let txinfo_occurs_bound program target =
  let rec search_entries entries =
    match entries with
    | [] -> None
    | entry :: rest ->
        (match entry.node with
         | DataDescription desc ->
             let here =
               match desc.field_index, desc.occurs with
               | Some idx, Some (count, _) when idx = target -> Some count
               | _ -> search_entries desc.subordinates
             in
             (match here with Some _ -> here | None -> search_entries rest)
         | ConditionName _ -> search_entries rest)
  in
  let rec search_records = function
    | [] -> None
    | (_, _, entries) :: rest ->
        (match search_entries entries with
         | Some _ as found -> found
         | None -> search_records rest)
  in
  search_records program.data.node.linkage_records

let signatories_occurs_bound program =
  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.signatories

let inputs_occurs_bound program =
  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.inputs

let reference_inputs_occurs_bound program =
  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.reference_inputs

let outputs_occurs_bound program =
  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.outputs

(* The theorem domain follows the positional ScriptContext, just as
   Cabol_cir.ty_datum does. Never infer a width from the fields mentioned
   by a theorem. Physical fields include FILLER but exclude REDEFINES and
   condition names. A filler-only placeholder supplies no typed payload
   and a sum of tagged alternatives has no single record width. *)
let linkage_record_arity program role =
  let module L = Cabol_common.Linkage_role in
  let records = program.data.node.linkage_records in
  let skip =
    List.filter_map
      (function SelectReferenceInput (name, _, _) -> Some name | _ -> None)
      program.environment.node.reference_inputs
  in
  let pieces = L.of_records ~skip records in
  let roots =
    match pieces.context with
    | None -> []
    | Some name ->
        (match L.find_group name records with
        | Some (_, _, entries) -> L.groups entries
        | None -> [])
  in
  let name, candidates =
    match role with
    | `Datum -> pieces.datum, L.si_child_descs records pieces
    | `Redeemer -> pieces.redeemer, roots
  in
  let payload =
    Option.bind name (fun n ->
      List.find_opt (fun (d : data_description) -> L.same d.name n) candidates)
  in
  match payload with
  | Some d when d.occurs = None && not d.occurs_dynamic &&
                d.declared_type = None && d.map_of = None ->
      let children = L.groups d.subordinates in
      let physical = List.filter (fun (f : data_description) -> f.redefines = None) children in
      let named = List.filter L.named children in
      if not (List.exists L.named physical)
         || (List.length named >= 2 &&
             List.for_all (fun (f : data_description) -> f.tag <> None) named)
      then None
      else Some (List.length physical)
  | _ -> None

let linkage_occurs_bound_by_name linkage_records names =
  let normalized = List.map String.uppercase_ascii names in
  let same name =
    let upper = String.uppercase_ascii name in
    List.exists
      (fun expected ->
         upper = expected
         || string_has_suffix ~suffix:("-" ^ expected) upper)
      normalized
  in
  let rec scan_entries entries =
    match entries with
    | [] -> None
    | entry :: rest ->
        (match entry.node with
         | DataDescription desc ->
             let here =
               if same desc.name then
                 match desc.occurs with
                 | Some (count, _) -> Some count
                 | None -> None
               else
                 scan_entries desc.subordinates
             in
             (match here with Some _ -> here | None -> scan_entries rest)
         | ConditionName _ -> scan_entries rest)
  in
  let rec scan_records = function
    | [] -> None
    | (_, _, entries) :: rest ->
        (match scan_entries entries with
         | Some _ as found -> found
         | None -> scan_records rest)
  in
  scan_records linkage_records

let output_value_map_bounds program =
  match
    ( linkage_occurs_bound_by_name program.data.node.linkage_records
        [ "OUTPUT-VALUE-POLICIES"; "OUTPUT-ASSET-POLICIES" ],
      linkage_occurs_bound_by_name program.data.node.linkage_records
        [ "OUTPUT-VALUE-TOKENS"; "OUTPUT-ASSET-TOKENS" ] )
  with
  | Some policy_limit, Some token_limit ->
      Some (policy_limit, token_limit)
  | _ -> None

let input_value_map_bounds program =
  match
    ( linkage_occurs_bound_by_name program.data.node.linkage_records
        [ "INPUT-VALUE-POLICIES"; "INPUT-ASSET-POLICIES" ],
      linkage_occurs_bound_by_name program.data.node.linkage_records
        [ "INPUT-VALUE-TOKENS"; "INPUT-ASSET-TOKENS" ] )
  with
  | Some policy_limit, Some token_limit ->
      Some (policy_limit, token_limit)
  | _ -> None

let mint_value_map_bounds program =
  match
    ( linkage_occurs_bound_by_name program.data.node.linkage_records
        [
          "MINT-VALUE-POLICIES";
          "MINT-ASSET-POLICIES";
          "MINTED-VALUE-POLICIES";
          "MINTED-ASSET-POLICIES";
        ],
      linkage_occurs_bound_by_name program.data.node.linkage_records
        [
          "MINT-VALUE-TOKENS";
          "MINT-ASSET-TOKENS";
          "MINTED-VALUE-TOKENS";
          "MINTED-ASSET-TOKENS";
        ] )
  with
  | Some policy_limit, Some token_limit ->
      Some (policy_limit, token_limit)
  | _ -> None

type proof_preparation_profile = {
  recursive_uplc : bool;
  recursive_list_walker : bool;
  uplc_text_bytes : int;
  uplc_text_lines : int;
  uplc_builtin_count : int;
}

let nonrecursive_proof_preparation_profile =
  {
    recursive_uplc = false;
    recursive_list_walker = false;
    uplc_text_bytes = 0;
    uplc_text_lines = 0;
    uplc_builtin_count = 0;
  }

(* Profile the emitted syntax, including standalone term fragments. Ignore
   comments and strings, and skip constant payloads as a single group. *)
type uplc_token =
  | Uplc_atom of string
  | Uplc_string
  | Uplc_open
  | Uplc_close
  | Uplc_bopen
  | Uplc_bclose

let uplc_tokens text =
  let len = String.length text in
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec loop i acc =
    if i >= len then List.rev acc
    else
      match text.[i] with
      | c when is_space c -> loop (i + 1) acc
      | '-' when i + 1 < len && text.[i + 1] = '-' ->
          let rec skip j =
            if j >= len || text.[j] = '\n' then j else skip (j + 1)
          in
          loop (skip i) acc
      | '"' ->
          let rec skip j =
            if j >= len then len
            else
              match text.[j] with
              | '\\' -> skip (j + 2)
              | '"' -> j + 1
              | _ -> skip (j + 1)
          in
          loop (skip (i + 1)) (Uplc_string :: acc)
      | '(' -> loop (i + 1) (Uplc_open :: acc)
      | ')' -> loop (i + 1) (Uplc_close :: acc)
      | '[' -> loop (i + 1) (Uplc_bopen :: acc)
      | ']' -> loop (i + 1) (Uplc_bclose :: acc)
      | _ ->
          let is_delim c =
            is_space c
            || (match c with '(' | ')' | '[' | ']' | '"' -> true | _ -> false)
          in
          let rec find j = if j >= len || is_delim text.[j] then j else find (j + 1) in
          let j = find i in
          loop j (Uplc_atom (String.sub text i (j - i)) :: acc)
  in
  loop 0 []

let proof_preparation_profile_of_uplc_text uplc_text =
  (* In a self-passing call the head and first argument name the same
     binder. Packing can move the head behind its arguments in a single
     branch of a constructor case. Also covers the old Z combinator. *)
  let rec after_group depth = function
    | [] -> []
    | Uplc_close :: rest when depth = 1 -> rest
    | Uplc_close :: rest -> after_group (depth - 1) rest
    | Uplc_open :: rest -> after_group (depth + 1) rest
    | _ :: rest -> after_group depth rest
  in
  let rec scan names recursive = function
    | [] -> names, recursive
    | Uplc_open :: Uplc_atom "con" :: rest ->
        scan names recursive (after_group 1 rest)
    | Uplc_open :: Uplc_atom "builtin" :: Uplc_atom name :: Uplc_close :: rest ->
        scan (name :: names) recursive rest
    | Uplc_bopen :: Uplc_atom fn :: Uplc_atom arg :: rest ->
        scan names (recursive || String.equal fn arg) rest
    | Uplc_open :: Uplc_atom "case" ::
      (Uplc_open :: Uplc_atom "constr" :: Uplc_atom "0" :: Uplc_atom arg :: args as body)
      when not recursive ->
        let self = match after_group 1 args with
          | Uplc_atom fn :: Uplc_close :: _ -> String.equal fn arg
          | _ -> false
        in
        scan names self body
    | _ :: rest -> scan names recursive rest
  in
  let builtin_names, recursive_uplc = scan [] false (uplc_tokens uplc_text) in
  let has_builtin name = List.mem name builtin_names in
  let recursive_list_walker =
    recursive_uplc
    && has_builtin "nullList"
    && has_builtin "headList"
    && has_builtin "tailList"
  in
  {
    recursive_uplc;
    recursive_list_walker;
    uplc_text_bytes = String.length uplc_text;
    uplc_text_lines = count_lines uplc_text;
    uplc_builtin_count = List.length builtin_names;
  }

let same_identifier a b =
  String.uppercase_ascii a = String.uppercase_ascii b

let assoc_identifier name entries =
  entries
  |> List.find_map (fun (entry_name, value) ->
       if same_identifier entry_name name then Some value else None)

let selected_utxo_refs program =
  program.environment.node.reference_inputs
  |> List.filter_map (function
       | SelectUtxo (name, ref_id) -> Some (name, ref_id)
       | SelectScript _ | SelectKeyHash _ | SelectBytes _ | SelectData _
       | SelectAddress _ | SelectReferenceInput _ -> None)

let find_selected_utxo program name =
  selected_utxo_refs program |> assoc_identifier name

let selected_script_hashes program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectScript (name, hash) -> Some (name, hash)
       | SelectKeyHash _ | SelectBytes _ | SelectData _ | SelectAddress _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_script_hash program name =
  selected_script_hashes program |> assoc_identifier name

let selected_key_hashes program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectKeyHash (name, hash) -> Some (name, hash)
       | SelectScript _ | SelectBytes _ | SelectData _ | SelectAddress _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_key_hash program name =
  selected_key_hashes program |> assoc_identifier name

let selected_byte_constants program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectBytes (name, kind, value) -> Some (name, kind, value)
       | SelectScript _ | SelectKeyHash _ | SelectData _ | SelectAddress _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_byte_constant program name =
  selected_byte_constants program
  |> List.find_opt (fun (selected_name, _, _) ->
       same_identifier selected_name name)

let selected_data_constants program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectData (name, value) -> Some (name, value)
       | SelectScript _ | SelectKeyHash _ | SelectBytes _ | SelectAddress _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_data_constant program name =
  selected_data_constants program |> assoc_identifier name

let selected_address_constants program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectAddress (name, kind, hash) -> Some (name, kind, hash)
       | SelectScript _ | SelectKeyHash _ | SelectBytes _ | SelectData _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_address_constant program name =
  selected_address_constants program
  |> List.find_opt (fun (selected_name, _, _) ->
       same_identifier selected_name name)

let selected_reference_inputs program =
  program.environment.node.reference_inputs
  |> List.filter_map (function
       | SelectReferenceInput (name, script_hash, filters) ->
           Some (name, script_hash, filters)
       | SelectScript _ | SelectKeyHash _ | SelectBytes _ | SelectData _
       | SelectAddress _ | SelectUtxo _ -> None)

let find_selected_reference_input program name =
  selected_reference_inputs program
  |> List.find_opt (fun (selected_name, _, _) ->
       String.uppercase_ascii selected_name = String.uppercase_ascii name)

let show_select_bytes_kind = function
  | SelectPolicyId -> "POLICY-ID"
  | SelectAssetName -> "ASSET-NAME"
  | SelectDatumHash -> "DATUM-HASH"

let show_select_address_kind = function
  | SelectScriptAddress -> "ADDRESS AT SCRIPT-HASH"
  | SelectKeyAddress -> "ADDRESS AT KEY-HASH"

let selected_binding_declarations program =
  let from_selector = function
    | SelectScript (name, _) -> Some (name, "SCRIPT-HASH")
    | SelectKeyHash (name, _) -> Some (name, "KEY-HASH")
    | SelectBytes (name, kind, _) -> Some (name, show_select_bytes_kind kind)
    | SelectData (name, _) -> Some (name, "DATUM")
    | SelectAddress (name, kind, _) ->
        Some (name, show_select_address_kind kind)
    | SelectUtxo (name, _) -> Some (name, "UTXO-REFERENCE")
    | SelectReferenceInput (name, _, _) -> Some (name, "REFERENCE-INPUT")
  in
  List.filter_map from_selector program.environment.node.reference_scripts
  @ List.filter_map from_selector program.environment.node.reference_inputs

let validate_unique_selected_bindings program =
  let seen = Hashtbl.create 16 in
  selected_binding_declarations program
  |> List.iter (fun (name, kind) ->
       let key = String.uppercase_ascii name in
       match Hashtbl.find_opt seen key with
       | None -> Hashtbl.add seen key (name, kind)
       | Some (first_name, first_kind) ->
           failwith
             (Printf.sprintf
                "Blaster theorem selected binding %s is declared more than once (%s as %s, %s as %s); selected theorem operands must be unambiguous"
                key first_name first_kind name kind))

let selected_binding_lean_names name kind =
  let stem = lower_lean_name name in
  let prefixed prefix = prefix ^ stem in
  match kind with
  | "SCRIPT-HASH" ->
      [ prefixed "cabolScriptHash_"; prefixed "cabolBytes_" ]
  | "KEY-HASH" ->
      [ prefixed "cabolPubKeyHash_"; prefixed "cabolBytes_" ]
  | "POLICY-ID" -> [ prefixed "cabolBytes_" ]
  | "ASSET-NAME" ->
      [ prefixed "cabolBytes_"; prefixed "cabolTokenName_" ]
  | "DATUM-HASH" ->
      [ prefixed "cabolBytes_"; prefixed "cabolDatumHash_" ]
  | "DATUM" -> [ prefixed "cabolData_" ]
  | "ADDRESS AT SCRIPT-HASH" | "ADDRESS AT KEY-HASH" ->
      [ prefixed "cabolData_" ]
  | "UTXO-REFERENCE" -> [ prefixed "cabolUtxoRef_" ]
  | "REFERENCE-INPUT" ->
      [ prefixed "cabolReferenceInput_"; prefixed "cabolData_" ]
  | _ -> []

let validate_unique_selected_binding_lean_names program =
  let seen = Hashtbl.create 16 in
  selected_binding_declarations program
  |> List.iter (fun (name, kind) ->
       selected_binding_lean_names name kind
       |> List.iter (fun lean_name ->
            match Hashtbl.find_opt seen lean_name with
            | None -> Hashtbl.add seen lean_name (name, kind)
            | Some (first_name, _first_kind)
              when same_identifier first_name name ->
                ()
            | Some (first_name, first_kind) ->
                failwith
                  (Printf.sprintf
                     "Blaster theorem selected binding %s as %s lowers to Lean name %s, already used by selected binding %s as %s; rename one selected binding"
                     name kind lean_name first_name first_kind)))

type selected_binding_kind =
  | SelectedUtxoRef
  | SelectedReferenceInput
  | SelectedScriptHash
  | SelectedKeyHash
  | SelectedByteConstant of select_bytes_kind
  | SelectedData
  | SelectedAddress of select_address_kind

let show_selected_binding_kind = function
  | SelectedUtxoRef -> "UTXO-REFERENCE"
  | SelectedReferenceInput -> "REFERENCE-INPUT"
  | SelectedScriptHash -> "SCRIPT-HASH"
  | SelectedKeyHash -> "KEY-HASH"
  | SelectedByteConstant kind -> show_select_bytes_kind kind
  | SelectedData -> "DATUM"
  | SelectedAddress kind -> show_select_address_kind kind

let selected_binding_kind program name =
  match find_selected_utxo program name with
  | Some _ -> Some SelectedUtxoRef
  | None ->
      match find_selected_script_hash program name with
      | Some _ -> Some SelectedScriptHash
      | None ->
          match find_selected_key_hash program name with
          | Some _ -> Some SelectedKeyHash
          | None ->
              match find_selected_byte_constant program name with
              | Some (_, kind, _) -> Some (SelectedByteConstant kind)
              | None ->
                  match find_selected_data_constant program name with
                  | Some _ -> Some SelectedData
                  | None ->
                      match find_selected_address_constant program name with
                      | Some (_, kind, _) -> Some (SelectedAddress kind)
                      | None ->
                          Option.map
                            (fun _ -> SelectedReferenceInput)
                            (find_selected_reference_input program name)

let selected_binding_kind_of_operand program = function
  | OpIdentifier id -> selected_binding_kind program id
  | _ -> None

let lean_utxo_ref_literal name ref_id =
  match split_once '#' ref_id with
  | Some (tx_id, idx) ->
      let idx =
        match int_of_string_opt idx with
        | Some n -> n
        | None ->
            failwith
              (Printf.sprintf
                 "Invalid UTXO reference index for Blaster theorem %s: %s"
                 name ref_id)
      in
      Printf.sprintf
        "def %s : TxOutRef := { txOutRefId := %s, txOutRefIdx := %d }"
        ("cabolUtxoRef_" ^ lower_lean_name name)
        (lean_bytes_from_hex tx_id)
        idx
  | None ->
      failwith
        (Printf.sprintf
           "Invalid UTXO reference for Blaster theorem %s: %s" name ref_id)

let placeholder_integer_name label =
  "cabolInteger_" ^ lower_lean_name label

let placeholder_pubkey_name label =
  "cabolPubKeyHash_" ^ lower_lean_name label

let placeholder_bytes_name label =
  "cabolBytes_" ^ lower_lean_name label

let placeholder_token_name_name label =
  "cabolTokenName_" ^ lower_lean_name label

let placeholder_data_name label =
  "cabolData_" ^ lower_lean_name label

let placeholder_script_hash_name label =
  "cabolScriptHash_" ^ lower_lean_name label

let placeholder_datum_hash_name label =
  "cabolDatumHash_" ^ lower_lean_name label

let placeholder_utxo_name label =
  "cabolUtxoRef_" ^ lower_lean_name label

let placeholder_integer_operand_name operand =
  placeholder_integer_name (show_operand operand)

let placeholder_pubkey_operand_name operand =
  placeholder_pubkey_name (show_operand operand)

let placeholder_bytes_operand_name operand =
  placeholder_bytes_name (show_operand operand)

let placeholder_token_name_operand_name operand =
  placeholder_token_name_name (show_operand operand)

let placeholder_data_operand_name operand =
  placeholder_data_name (show_operand operand)

let placeholder_script_hash_operand_name operand =
  placeholder_script_hash_name (show_operand operand)

let placeholder_datum_hash_operand_name operand =
  placeholder_datum_hash_name (show_operand operand)

let placeholder_utxo_operand_name operand =
  placeholder_utxo_name (show_operand operand)
