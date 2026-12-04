let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type limits = {
  max_required_occurrences : Z.t;
  max_actual_occurrences : Z.t;
  max_present_occurrences : Z.t;
  max_threshold : Z.t;
  max_threshold_result : Z.t;
  max_byte_length : Z.t;
  max_code_size : Z.t;
}

let default_limits =
  {
    max_required_occurrences = Z.of_int 8;
    max_actual_occurrences = Z.of_int 8;
    max_present_occurrences = Z.of_int 8;
    max_threshold = Z.of_int 256;
    max_threshold_result = Z.one;
    max_byte_length = Z.of_int 64;
    max_code_size = Z.of_int 20000;
  }

type fixture = {
  required : Cabol_kernel.Types.Pub_key_hash.t list;
  actual : Cabol_kernel.Types.Pub_key_hash.t list;
  threshold : Z.t;
  limits : limits;
}

type raw_fixture = fixture

type source_row = {
  occurrence : Z.t;
  raw : Cabol_kernel.Types.Pub_key_hash.t;
  encoded : string;
  span : Syntax.span;
  admitted_row_id : string option;
  duplicate_of : string option;
}

type t = {
  fixture : fixture;
  filename : string;
  source : string;
  bounds : Planner.finite_bound list;
  required_rows : source_row list;
  actual_rows : source_row list;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  reference_count : Z.t;
  reference_accepted : bool;
}

type candidate = t

let source_encoding_note =
  "FC03 bridge-only nominal source encoding: the emitted required_signer " ^
  "facts use the validated double-quoted lowercase-hex key spelling " ^
  "(28-byte keys); the pkh_<lowercase-even-hex> codec below stays the " ^
  "injective bridge-local encoding of raw key bytes for row evidence. " ^
  "Neither is general CardaLog syntax"

let default_span filename =
  {
    Syntax.start_pos = { filename; line = 1; column = 1 };
    end_pos = { filename; line = 1; column = 1 };
  }

let error code span message = Error { code; span; message }

let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span) error.message

let string_of_error = format_error

let validate_nonnegative span name value =
  if Z.sign value < 0 then
    error "CLOG-E2702" span
      (Printf.sprintf "%s must be non-negative, found %s" name
         (Z.to_string value))
  else Ok ()

let validate_limits span limits =
  let fields =
    [ ("max_required_occurrences", limits.max_required_occurrences);
      ("max_actual_occurrences", limits.max_actual_occurrences);
      ("max_present_occurrences", limits.max_present_occurrences);
      ("max_threshold", limits.max_threshold);
      ("max_threshold_result", limits.max_threshold_result);
      ("max_byte_length", limits.max_byte_length);
      ("max_code_size", limits.max_code_size) ]
  in
  let rec loop = function
    | [] -> Ok ()
    | (name, value) :: rest ->
        let* () = validate_nonnegative span name value in
        loop rest
  in
  let* () = loop fields in
  let caps =
    [ ("max_required_occurrences", limits.max_required_occurrences, Z.of_int 8);
      ("max_actual_occurrences", limits.max_actual_occurrences, Z.of_int 8);
      ("max_present_occurrences", limits.max_present_occurrences, Z.of_int 8);
      ("max_threshold", limits.max_threshold, Z.of_int 256);
      ("max_threshold_result", limits.max_threshold_result, Z.one);
      ("max_byte_length", limits.max_byte_length, Z.of_int 64);
      ("max_code_size", limits.max_code_size, Z.of_int 20000) ]
  in
  let rec cap_loop = function
    | [] -> Ok ()
    | (name, value, cap) :: rest ->
        if Z.compare value cap > 0 then
          error "CLOG-E2701" span
            (Printf.sprintf "%s exceeds hard cap %s" name (Z.to_string cap))
        else cap_loop rest
  in
  cap_loop caps

let hex_digit value =
  if value < 10 then Char.chr (Char.code '0' + value)
  else Char.chr (Char.code 'a' + value - 10)

let hex_value = function
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0')
  | 'a' .. 'f' as c -> Some (Char.code c - Char.code 'a' + 10)
  | _ -> None

let hex_of_raw raw =
  let bytes = Cabol_kernel.Types.Pub_key_hash.to_string raw in
  let length = String.length bytes in
  let hex = Bytes.create (length * 2) in
  for index = 0 to length - 1 do
    let value = Char.code (String.get bytes index) in
    Bytes.set hex (index * 2) (hex_digit (value lsr 4));
    Bytes.set hex (index * 2 + 1) (hex_digit (value land 15))
  done;
  Bytes.to_string hex

let encode_raw raw = "pkh_" ^ hex_of_raw raw

let encode_source_atom ?(filename = "<fc03-encoding>") raw =
  let span = default_span filename in
  let byte_length = String.length (Cabol_kernel.Types.Pub_key_hash.to_string raw) in
  if byte_length = 0 then
    error "CLOG-E2703" span "payment key hash bytes must be non-empty"
  else if Z.compare (Z.of_int byte_length) default_limits.max_byte_length > 0 then
    error "CLOG-E2703" span "payment key hash exceeds the default encoding byte bound"
  else Ok (encode_raw raw)

let decode_source_atom ?(filename = "<fc03-encoding>") source =
  let span = default_span filename in
  let prefix = "pkh_" in
  let prefix_length = String.length prefix in
  let length = String.length source in
  if length < prefix_length then
    error "CLOG-E2704" span "nominal atom must begin with `pkh_`"
  else if String.sub source 0 prefix_length <> prefix then
    error "CLOG-E2704" span "nominal atom must begin with exact lower-case `pkh_`"
  else
    let hex_length = length - prefix_length in
    if hex_length = 0 then
      error "CLOG-E2705" span "nominal pkh hex payload must be non-empty"
    else if hex_length mod 2 <> 0 then
      error "CLOG-E2705" span "nominal pkh hex payload must have even length"
    else if Z.compare (Z.of_int (hex_length / 2)) default_limits.max_byte_length > 0 then
      error "CLOG-E2708" span "nominal pkh payload exceeds the hard byte bound"
    else
      let rec valid index =
        if index = hex_length then Ok ()
        else
          match hex_value (String.get source (prefix_length + index)) with
          | Some _ -> valid (index + 1)
          | None ->
              error "CLOG-E2706" span
                "nominal pkh payload must use lower-case hexadecimal digits"
      in
      let* () = valid 0 in
      let bytes = Bytes.create (hex_length / 2) in
      let rec fill index =
        if index = hex_length then Ok ()
        else
          match
            ( hex_value (String.get source (prefix_length + index)),
              hex_value (String.get source (prefix_length + index + 1)) )
          with
          | Some high, Some low ->
              Bytes.set bytes (index / 2) (Char.chr ((high lsl 4) lor low));
              fill (index + 2)
          | _ ->
              error "CLOG-E2706" span
                "nominal pkh payload must use lower-case hexadecimal digits"
      in
      let* () = fill 0 in
      let raw = Cabol_kernel.Types.Pub_key_hash.of_string (Bytes.to_string bytes) in
      if String.equal (encode_raw raw) source then Ok raw
      else error "CLOG-E2707" span "nominal pkh atom is not canonical"

let validate_occurrences ~span ~name ~maximum ~max_byte_length values =
  let rec loop occurrence = function
    | [] -> Ok ()
    | raw :: rest ->
        if Z.compare (Z.add occurrence Z.one) maximum > 0 then
          error "CLOG-E2708" span
            (Printf.sprintf "%s occurrences exceed finite bound %s" name
               (Z.to_string maximum))
        else
          let bytes =
            Cabol_kernel.Types.Pub_key_hash.to_string raw |> String.length
          in
          if bytes = 0 then
            error "CLOG-E2703" span
              (Printf.sprintf "%s contains an empty payment key hash" name)
          else if Z.compare (Z.of_int bytes) max_byte_length > 0 then
            error "CLOG-E2703" span
              (Printf.sprintf "%s contains a value beyond the byte bound" name)
          else loop (Z.add occurrence Z.one) rest
  in
  loop Z.zero values

let validate_fixture ?(filename = "<fc03-fixture>") fixture =
  let span = default_span filename in
  let* () = validate_limits span fixture.limits in
  let* () =
    validate_occurrences ~span ~name:"required signer"
      ~maximum:fixture.limits.max_required_occurrences
      ~max_byte_length:fixture.limits.max_byte_length fixture.required
  in
  let* () =
    validate_occurrences ~span ~name:"actual signer"
      ~maximum:fixture.limits.max_actual_occurrences
      ~max_byte_length:fixture.limits.max_byte_length fixture.actual
  in
  if Z.sign fixture.threshold < 0 then
    error "CLOG-E2709" span "threshold must be non-negative"
  else if Z.compare fixture.threshold fixture.limits.max_threshold > 0 then
    error "CLOG-E2710" span
      (Printf.sprintf "threshold %s exceeds finite threshold bound %s"
         (Z.to_string fixture.threshold)
         (Z.to_string fixture.limits.max_threshold))
  else Ok ()

let make_fixture ?(limits = default_limits) ~required ~actual ~threshold () =
  let fixture = { required; actual; threshold; limits } in
  let* () = validate_fixture fixture in
  Ok fixture

let make = make_fixture

(* FAM-2 (lane 91 r7): the bridge emits a validated key spelling — the
   double-quoted lowercase hex literal the checked route decodes in a
   payment_key_hash position — so fixtures with 28-byte keys build and
   assert behaviour. Any other length refuses at check with CLOG-E2013,
   the same code the raw atom spelling produced. *)
let pkh_line raw = "required_signer(\"" ^ hex_of_raw raw ^ "\")."

let source_for fixture =
  let required_lines = List.map pkh_line fixture.required in
  let threshold = Z.to_string fixture.threshold in
  String.concat "\n"
    ([ "pred tx_signatory(payment_key_hash::out) is nondet.";
       "pred required_signer(payment_key_hash::in) is semidet.";
       "pred present(payment_key_hash::out) is nondet.";
       "pred threshold_met(integer::out) is semidet." ]
    @ required_lines
    @ [ "present(Pkh) :- required_signer(Pkh), tx_signatory(Pkh).";
        "threshold_met(Count) :- count(present(_), Count), Count >= " ^
        threshold ^ "." ])

let canonical_source fixture =
  let filename = "<fc03-fixture>" in
  let* () = validate_fixture ~filename fixture in
  Ok (source_for fixture)

let bounds_for limits =
  [ { Planner.predicate = "tx_signatory";
      maximum = limits.max_actual_occurrences };
    { Planner.predicate = "required_signer";
      maximum = limits.max_required_occurrences };
    { Planner.predicate = "present";
      maximum = limits.max_present_occurrences };
    { Planner.predicate = "threshold_met";
      maximum = limits.max_threshold_result } ]

let statement_span = function
  | (statement : Checked.statement) -> statement.span

let required_source_spans checked =
  let rec loop occurrence acc = function
    | [] -> Ok (List.rev acc)
    | (statement : Checked.statement) :: rest ->
        (match statement.form with
        | Checked.Fact atom when atom.predicate = "required_signer" ->
            (match atom.arguments with
            | [ term ] ->
                let encoded =
                  match term.source with
                  | Syntax.Atom value -> Some value
                  | Syntax.String_literal value -> (
                      (* FAM-2 (lane 91 r7): the bridge emits the validated
                         double-quoted key spelling. The checked layer
                         already pinned it to a 28-byte key; record the
                         canonical bridge encoding of the decoded key so
                         downstream row evidence keeps its form. *)
                      match Cabol_common.Hex.decode value with
                      | Some bytes
                        when String.length value = 56
                             && Bytes.length bytes = 28 ->
                          Some
                            (encode_raw
                               (Cabol_kernel.Types.Pub_key_hash.of_string
                                  (Bytes.to_string bytes)))
                      | _ -> None)
                  | _ -> None
                in
                (match encoded with
                | Some value ->
                    loop (Z.add occurrence Z.one)
                      ((occurrence, value, statement_span statement) :: acc)
                      rest
                | None ->
                    error "CLOG-E2711" term.span
                      "required signer source fact is not a canonical key spelling"
                      |> fun result -> result)
            | _ ->
                error "CLOG-E2711" atom.span
                  "required signer source fact has unexpected arity")
        | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ ->
            loop occurrence acc rest)
  in
  loop Z.zero [] checked

let find_required_catalog analysis span =
  match
    List.find_opt
      (fun (catalog : Fact_catalog.predicate_catalog) ->
        catalog.predicate = "required_signer")
      analysis.Cardano_relations.planner.catalog.predicates
  with
  | Some catalog -> Ok catalog
  | None -> error "CLOG-E2712" span "required_signer catalog is missing"

let source_rows_from_catalog ~span ~required ~catalog =
  let admitted_by_span (row_span : Syntax.span) =
    List.find_opt
      (fun (row : Fact_catalog.admitted_row) -> row.span = row_span)
      catalog.Fact_catalog.admitted_rows
  in
  let duplicate_by_span (row_span : Syntax.span) =
    List.find_opt
      (fun (duplicate : Fact_catalog.deduplication) ->
        duplicate.duplicate_span = row_span)
      catalog.Fact_catalog.deduplications
  in
  let rec loop expected acc = function
    | [] ->
        if Z.equal expected (Z.of_int (List.length required)) then Ok (List.rev acc)
        else error "CLOG-E2713" span "required source row count is inconsistent"
    | (occurrence, encoded, (row_span : Syntax.span)) :: rest ->
        let* raw = decode_source_atom ~filename:row_span.start_pos.filename encoded in
        let admitted_row_id =
          match admitted_by_span row_span with
          | Some row -> Some row.id
          | None -> None
        in
        let duplicate_of =
          match duplicate_by_span row_span with
          | Some duplicate -> Some duplicate.retained_row_id
          | None -> None
        in
        let row = { occurrence; raw; encoded; span = row_span; admitted_row_id; duplicate_of } in
        loop (Z.add expected Z.one) (row :: acc) rest
  in
  loop Z.zero [] required

let actual_rows_from_fixture ~filename
    ~(signatories : Cardano_relations.external_relation) fixture =
  let span = default_span filename in
  let admitted_row_id occurrence =
    match
      List.find_opt
        (fun (row : Cardano_relations.external_row) ->
          Z.equal row.origin.fixture_index occurrence)
        signatories.Cardano_relations.rows
    with
    | Some row -> Some row.id
    | None -> None
  in
  let duplicate_of occurrence =
    match
      List.find_opt
        (fun (duplicate : Cardano_relations.external_duplicate) ->
          Z.equal duplicate.origin.fixture_index occurrence)
        signatories.Cardano_relations.duplicates
    with
    | Some duplicate -> Some duplicate.retained_row_id
    | None -> None
  in
  let rec loop occurrence acc = function
    | [] -> Ok (List.rev acc)
    | raw :: rest ->
        let encoded = encode_raw raw in
        let row =
          { occurrence; raw; encoded; span;
            admitted_row_id = admitted_row_id occurrence;
            duplicate_of = duplicate_of occurrence }
        in
        loop (Z.add occurrence Z.one) (row :: acc) rest
  in
  loop Z.zero [] fixture.actual

let convert_cardano_error error =
  Error { code = error.Cardano_relations.code; span = error.span; message = error.message }

let convert_reference_error error =
  Error { code = error.Reference_types.code; span = error.span; message = error.message }

let reference_count span (reference : Reference_executor.t) =
  match
    List.find_opt
      (fun (check : Reference_executor.aggregate_check) ->
        check.relation = "present" && check.result_name = "Count")
      reference.aggregate_checks
  with
  | Some check -> Ok check.count
  | None -> error "CLOG-E2714" span "Reference execution did not produce FC03 Count evidence"

let reference_outcome span (reference : Reference_executor.t) threshold =
  match
    List.find_opt
      (fun (check : Reference_executor.comparison_check) ->
        check.right = threshold && check.source_index >= 0)
      reference.comparison_checks
  with
  | Some check -> Ok check.passed
  | None -> error "CLOG-E2715" span "Reference execution did not produce FC03 comparison evidence"

let build_internal ?(filename = "fc03_fixture.clog") fixture =
  let anchor = default_span filename in
  let* () = validate_fixture ~filename fixture in
  let source = source_for fixture in
  if Z.compare (Z.of_int (String.length source)) fixture.limits.max_code_size > 0 then
    error "CLOG-E2716" anchor "generated canonical source exceeds the configured code-size bound"
  else
    let bounds = bounds_for fixture.limits in
    (* FAM-2 (lane 91 r7): signatories are raw key bytes — the same space
       the validated required_signer facts decode to (the catalog stores
       the 56-hex literal's 28-byte payload), so present/2 joins
       bytewise exactly as the retired atom spelling joined in atom
       space. *)
    let signatories = fixture.actual in
    let* analysis =
      match
        Cardano_relations.analyze_source ~filename ~bounds ~signatories source
      with
      | Ok analysis -> Ok analysis
      | Error error -> convert_cardano_error error
    in
    let* reference =
      match Reference_executor.execute analysis with
      | Ok reference -> Ok reference
      | Error error -> convert_reference_error error
    in
    let* required_catalog = find_required_catalog analysis anchor in
    let* source_locations =
      required_source_spans analysis.Cardano_relations.checked_program
    in
    let* required_rows =
      source_rows_from_catalog ~span:anchor ~required:source_locations
        ~catalog:required_catalog
    in
    let* actual_rows =
      actual_rows_from_fixture ~filename ~signatories:analysis.Cardano_relations.signatories
        fixture
    in
    let* reference_count = reference_count anchor reference in
    let* reference_accepted = reference_outcome anchor reference fixture.threshold in
    Ok
      { fixture;
        filename;
        source;
        bounds;
        required_rows;
        actual_rows;
        analysis;
        reference;
        reference_count;
        reference_accepted }

let build ?(filename = "fc03_fixture.clog") fixture = build_internal ~filename fixture

let plan = build

let raw_string raw =
  let bytes = Cabol_kernel.Types.Pub_key_hash.to_string raw in
  let escaped = String.escaped bytes in
  Printf.sprintf "%S" escaped

let explain plan =
  let required =
    List.map
      (fun row ->
        Printf.sprintf "fc03-required occurrence=%s encoded=%s raw=%s span=%s admitted=%s duplicate_of=%s"
          (Z.to_string row.occurrence) row.encoded (raw_string row.raw)
          (Syntax.string_of_span row.span)
          (match row.admitted_row_id with Some id -> id | None -> "none")
          (match row.duplicate_of with Some id -> id | None -> "none"))
      plan.required_rows
  in
  let actual =
    List.map
      (fun row ->
        Printf.sprintf "fc03-actual occurrence=%s encoded=%s raw=%s admitted=%s duplicate_of=%s"
          (Z.to_string row.occurrence) row.encoded (raw_string row.raw)
          (match row.admitted_row_id with Some id -> id | None -> "none")
          (match row.duplicate_of with Some id -> id | None -> "none"))
      plan.actual_rows
  in
  String.concat "\n"
    ([ source_encoding_note;
       Printf.sprintf "fc03-reference-count=%s accepted=%b"
         (Z.to_string plan.reference_count) plan.reference_accepted ]
    @ required @ actual
    @ [ Cardano_relations.explain plan.analysis;
        Reference_executor.explain plan.reference ])

let validate ~fixture candidate =
  let filename = candidate.filename in
  let anchor = default_span filename in
  let* () = validate_fixture ~filename fixture in
  let* expected = build_internal ~filename fixture in
  if candidate = expected then Ok ()
  else
    error "CLOG-E2717" anchor
      "candidate FC03 plan is not structurally equal to the rebuilt authoritative plan"

let validate_candidate = validate
