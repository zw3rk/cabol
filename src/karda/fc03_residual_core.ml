(** Private FC03 residual core — prepared {!lower_checked} and
    {!extract_from_lowered} live here. The installed {!Fc03_residual}
    facade re-exports only the HEAD-safe public surface. *)

module S = Syntax
module T = Typed
module I = Array_ir
module AC = Array_core

type error = T.error

type extracted = {
  plan : I.plan;
  authorized : string list;
  threshold : Z.t;
  message : string;
  source_span : S.span;
}

type compiled_artifact = {
  extracted : extracted;
  artifact : Cabol_backend.Backend_artifacts.t;
}

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let error code span message = Error { T.code; span; message }

let plan value = value.plan
let authorized value = value.authorized
let threshold value = value.threshold
let require_message value = value.message
let source_span value = value.source_span
let backend_artifact value = value.artifact
let compiled_plan value = value.extracted

let expected_type operation typ =
  String.equal (T.string_of_type (I.typ operation)) (T.string_of_type typ)

let static_shape element axis maximum =
  T.Shaped_array
    (element, { T.axis = axis; bound = T.Static maximum })

let checked_string = function
  | { T.form = T.Checked_string_literal value;
      typ = T.Scalar T.String; source; _ } ->
      Some (value, source.S.span)
  | _ -> None

let rec checked_authorized_strings = function
  | [] -> Ok []
  | value :: rest -> (
      match checked_string value with
      | None -> Error `Not_strings
      | Some (raw, span) -> (
          match Hex_literal.decode_payment_key_hash ~span raw with
          | Error err -> Error (`Decode err)
          | Ok decoded -> (
              match checked_authorized_strings rest with
              | Error _ as e -> e
              | Ok rest -> Ok (decoded :: rest))))

let checked_integer = function
  | { T.form = T.Checked_integer_literal value;
      typ = T.Scalar T.Integer; _ } -> Some value
  | _ -> None

let dynamic_signer_type ?guard_id ?guard_source ?maximum operation =
  match I.typ operation, maximum with
  | T.Array (T.Payment_key_hash, T.Signer), None -> true
  | T.Shaped_array
      (T.Payment_key_hash, { T.axis = T.Signer; bound = T.Unbounded }),
    None -> true
  | T.Shaped_array
      (T.Payment_key_hash, { T.axis = T.Signer; bound = T.Dynamic guard }),
    _ ->
      Option.fold ~none:true ~some:(String.equal guard.guard_id) guard_id
      && Option.fold ~none:true ~some:(String.equal guard.source) guard_source
      && Option.fold ~none:true ~some:(Z.equal guard.maximum) maximum
  | _ -> false

let constant_integer operation =
  match I.node operation with
  | I.Constant checked -> checked_integer checked
  | _ -> None

let canonical_error operation message =
  error "KARD-E2213" (I.span operation) message

let equal_type left right =
  String.equal (T.string_of_type left) (T.string_of_type right)

let equal_span left right =
  String.equal (S.string_of_span left) (S.string_of_span right)

let rec equal_strings left right =
  match left, right with
  | [], [] -> true
  | left :: left_rest, right :: right_rest ->
      String.equal left right && equal_strings left_rest right_rest
  | _ -> false

let rec equal_checked_constant left right =
  match left.T.form, right.T.form with
  | T.Checked_string_literal left, T.Checked_string_literal right ->
      String.equal left right
  | T.Checked_integer_literal left, T.Checked_integer_literal right ->
      Z.equal left right
  | T.Checked_array_literal left, T.Checked_array_literal right ->
      let rec loop left right =
        match left, right with
        | [], [] -> true
        | left :: left_rest, right :: right_rest ->
            equal_checked_constant left right && loop left_rest right_rest
        | _ -> false
      in
      loop left right
  | _ -> false

let rec compare_operation supplied canonical =
  let mismatch message = Error (I.span supplied, message) in
  if not (equal_type (I.typ supplied) (I.typ canonical)) then
    mismatch "canonical FC03 operation type does not match its checked term"
  else if not (equal_span (I.span supplied) (I.span canonical)) then
    mismatch "canonical FC03 operation span does not match its checked term"
  else
    match I.node supplied, I.node canonical with
    | I.Constant left, I.Constant right when equal_checked_constant left right -> Ok ()
    | I.Constant _, I.Constant _ ->
        mismatch "canonical FC03 constant does not match its checked form"
    | I.Projection left, I.Projection right when equal_strings left right -> Ok ()
    | I.Projection _, I.Projection _ ->
        mismatch "canonical FC03 projection does not match its checked path"
    | I.Reference left, I.Reference right when String.equal left right -> Ok ()
    | I.Reference _, I.Reference _ ->
        mismatch "canonical FC03 reference does not match its checked name"
    | I.Let (left_name, left_body), I.Let (right_name, right_body) ->
        if not (String.equal left_name right_name) then
          mismatch "canonical FC03 let name does not match its checked binding"
        else compare_operation left_body right_body
    | I.Membership_each (left_a, left_b), I.Membership_each (right_a, right_b) ->
        (match compare_operation left_a right_a with
         | Error _ as error -> error
         | Ok () -> compare_operation left_b right_b)
    | I.Bool_to_int_each left, I.Bool_to_int_each right ->
        compare_operation left right
    | I.Sum left, I.Sum right ->
        compare_operation left right
    | I.Greater_equal (left_a, left_b), I.Greater_equal (right_a, right_b) ->
        (match compare_operation left_a right_a with
         | Error _ as error -> error
         | Ok () -> compare_operation left_b right_b)
    | I.Require (left_message, left_predicate),
      I.Require (right_message, right_predicate) ->
        if not (String.equal left_message right_message) then
          mismatch "canonical FC03 require message does not match its checked term"
        else compare_operation left_predicate right_predicate
    | _ ->
        mismatch "canonical FC03 operation node does not match its checked term"

let compare_operations supplied canonical =
  let rec loop = function
    | [], [] -> Ok ()
    | supplied :: _, [] ->
        Error (I.span supplied, "canonical FC03 graph contains an extra operation")
    | [], canonical :: _ ->
        Error (I.span canonical, "canonical FC03 graph is missing an operation")
    | supplied :: supplied_rest, canonical :: canonical_rest ->
        (match compare_operation supplied canonical with
         | Error _ as error -> error
         | Ok () -> loop (supplied_rest, canonical_rest))
  in
  loop (supplied, canonical)

(** FC03-local Array-IR lower: emit {!Compile_stage_probe.Lower_fc03} for every
    real [I.lower] so rebuilds are counted and one-pass stays exactly one. *)
let lower_array_checked (checked : T.checked_program) =
  Compile_stage_probe.emit Lower_fc03;
  I.lower checked

let extract_from_lowered ?(guard_id = "fc03-signers")
    ?(guard_source = "tx.signatories length") ?maximum (plan : I.plan) =
  (* Structural extraction from an already-lowered Array IR plan. Never calls
     [I.lower]; one-pass {!lower_checked} and live compile use this path. *)
  let checked = I.checked_program plan in
  let operations = I.operations plan in
                let reject operation message = canonical_error operation message in
                match operations with
                | [ authorized_let; signed_let; votes_let; count_let;
                    enough_let; require ] ->
      let expect_let operation name =
        match I.node operation with
        | I.Let (actual, body) when String.equal actual name -> Ok body
        | _ -> reject operation (Printf.sprintf "expected canonical let `%s`" name)
      in
      let expect_reference operation name =
        match I.node operation with
        | I.Reference actual when String.equal actual name -> Ok ()
        | _ -> reject operation
                 (Printf.sprintf "expected reference `%s` in canonical FC03 graph"
                    name)
      in
      let authorized_body =
        match expect_let authorized_let "authorized" with
        | Error _ as e -> e
        | Ok body ->
            (match I.node body, I.typ body with
             | I.Constant checked,
               T.Shaped_array
                 (T.String,
                  { T.axis = T.Declared_row "authorized";
                    bound = T.Static maximum }) ->
                 (match checked.form with
                  | T.Checked_array_literal values -> (
                      match checked_authorized_strings values with
                      | Error `Not_strings ->
                          reject body "authorized must contain only strings"
                      | Error (`Decode err) -> Error err
                      | Ok values ->
                          if Z.equal maximum (Z.of_int (List.length values))
                          then Ok (values, maximum)
                          else
                            reject body
                              "authorized static bound is not cardinality")
                  | _ -> reject body "authorized must be a literal array")
             | _ -> reject body "authorized has the wrong constant type")
      in
      (match authorized_body with
       | Error _ as e -> e
       | Ok (authorized, authorized_maximum) ->
           let signed_body =
             match expect_let signed_let "signed" with
             | Error _ as e -> e
             | Ok body ->
                 (match I.node body with
                  | I.Membership_each (left, right) ->
                      (match expect_reference left "authorized" with
                       | Error _ as e -> e
                       | Ok () ->
                           (match I.node right, I.typ right with
                            | I.Projection [ "tx"; "signatories" ], _
                              when dynamic_signer_type ~guard_id ~guard_source
                                      ?maximum right ->
                                if expected_type left
                                     (static_shape T.String
                                        (T.Declared_row "authorized")
                                        authorized_maximum)
                                then Ok right
                                else reject left "authorized reference type mismatch"
                            | _ -> reject right "signatories projection is not dynamically guarded"))
                  | _ -> reject body "signed is not membership-each")
           in
           let votes_body =
             match signed_body with
             | Error _ as e -> e
             | Ok _ ->
                 (match expect_let votes_let "votes" with
                  | Error _ as e -> e
                  | Ok body ->
                      (match I.node body with
                       | I.Bool_to_int_each operand ->
                           (match expect_reference operand "signed" with
                            | Error _ as e -> e
                            | Ok () ->
                                if expected_type operand
                                     (static_shape T.Boolean
                                        (T.Declared_row "authorized")
                                        authorized_maximum)
                                then Ok ()
                                else reject operand "signed reference type mismatch")
                       | _ -> reject body "votes is not bool-to-int-each"))
           in
           let count_body =
             match votes_body with
             | Error _ as e -> e
             | Ok () ->
                 (match expect_let count_let "count" with
                  | Error _ as e -> e
                  | Ok body ->
                      (match I.node body with
                       | I.Sum operand ->
                           (match expect_reference operand "votes" with
                            | Error _ as e -> e
                            | Ok () ->
                                if expected_type operand
                                     (static_shape T.Integer
                                        (T.Declared_row "authorized")
                                        authorized_maximum)
                                then Ok ()
                                else reject operand "votes reference type mismatch")
                       | _ -> reject body "count is not sum"))
           in
           let enough_body =
             match count_body with
             | Error _ as e -> e
             | Ok () ->
                 (match expect_let enough_let "enough" with
                  | Error _ as e -> e
                  | Ok body ->
                      (match I.node body with
                       | I.Greater_equal (left, right) ->
                           (match expect_reference left "count" with
                            | Error _ as e -> e
                            | Ok () ->
                                (match constant_integer right, I.typ right with
                                 | Some threshold, T.Scalar T.Integer ->
                                     if expected_type left (T.Scalar T.Integer)
                                     then Ok threshold
                                     else reject left "count reference type mismatch"
                                 | _ -> reject right "threshold is not an integer constant"))
                       | _ -> reject body "enough is not greater-equal"))
           in
           let require_result =
             match enough_body with
             | Error _ as e -> e
             | Ok threshold ->
                 (match I.node require with
                  | I.Require (message, predicate) ->
                      (match expect_reference predicate "enough" with
                       | Error _ as e -> e
                       | Ok () ->
                           if equal_type (I.typ predicate) (T.Scalar T.Boolean)
                              && equal_type (I.typ require) (T.Scalar T.Boolean)
                           then
                             let source_span =
                               match checked with
                               | [] -> point
                               | first :: rest ->
                                   let statement_span = function
                                     | T.Checked_binding b -> b.source_binding.span
                                     | T.Checked_require r -> r.source_require.span
                                     | T.Checked_require_always_accept m -> m.span
                                     | T.Checked_params names -> (List.hd names).span
                                   in
                                   List.fold_left
                                     (fun span statement ->
                                       let next = statement_span statement in
                                       let start_pos =
                                         if span.S.start_pos.line < next.start_pos.line
                                            || (span.start_pos.line = next.start_pos.line
                                                && span.start_pos.column
                                                   <= next.start_pos.column)
                                         then span.start_pos else next.start_pos
                                       in
                                       let end_pos =
                                         if span.end_pos.line > next.end_pos.line
                                            || (span.end_pos.line = next.end_pos.line
                                                && span.end_pos.column
                                                   >= next.end_pos.column)
                                         then span.end_pos else next.end_pos
                                       in
                                       { S.start_pos; end_pos })
                                     (statement_span first) rest
                             in
                             Ok { plan; authorized; threshold; message;
                                  source_span }
                           else reject predicate "require predicate type mismatch")
                  | _ -> reject require "canonical FC03 root is not require")
           in
           require_result)
               | operation :: _ ->
                   canonical_error operation
                     "canonical FC03 graph must contain exactly six operations"
               | [] -> error "KARD-E2213" point "canonical FC03 graph is empty"


let extract ?(guard_id = "fc03-signers")
    ?(guard_source = "tx.signatories length") ?maximum (plan : I.plan) =
  (* Public adversarial-plan API: re-lower the checked program, compare the
     complete canonical graph, then structurally extract. Counts as a real
     [I.lower] (probe {!Compile_stage_probe.Lower_fc03}). *)
  let checked = I.checked_program plan in
  match T.validate_checked_plan checked with
  | Error error -> Error error
  | Ok () ->
      match lower_array_checked checked with
      | Error error -> Error error
      | Ok canonical ->
          match compare_operations (I.operations plan)
                   (I.operations canonical),
                 compare_operation (I.root plan) (I.root canonical) with
           | Error (span, message), _ | _, Error (span, message) ->
               error "KARD-E2213" span message
           | Ok (), Ok () ->
               extract_from_lowered ~guard_id ~guard_source ?maximum plan


let validate_layout (program : S.program) =
  let requires =
    List.filter
      (fun (statement : S.statement S.located) ->
        match statement.S.node with
        | S.Require _ -> true
        | S.Purpose _ | S.Params _ | S.Binding _
        | S.Require_always_accept _ -> false)
      program
  in
  match requires with
  | [] ->
      Some
        { T.code = "KARD-E2203";
          span =
            (match program with
             | first :: _ -> first.span
             | [] -> point);
          message = "FC03 plan requires exactly one terminal require" }
  | first :: _ :: _ ->
      Some
        { T.code = "KARD-E2204"; span = first.S.span;
          message = "FC03 plan requires exactly one require statement" }
  | [ require ]
    when (match List.rev program with
          | { node = S.Require _; _ } :: _ -> false
          | _ -> true) ->
      Some
        { T.code = "KARD-E2205"; span = require.span;
          message = "require must be the terminal statement" }
  | [ _ ] -> None

let lower_checked ~guard_id ?maximum (program : S.program)
    (checked : T.checked_program) =
  match validate_layout program with
  | Some error -> Error error
  | None ->
      let checked =
        match
          Semantic_specialization.normalize_checked Semantic_specialization.Fc03
            checked
        with
        | Some normalized -> normalized
        | None -> checked
      in
      (match T.validate_checked_plan checked with
       | Error error -> Error error
       | Ok () ->
           (match lower_array_checked checked with
            | Error error -> Error error
            | Ok plan ->
                extract_from_lowered ~guard_id
                  ~guard_source:"tx.signatories length" ?maximum plan))

(** FAM-1 retirement (ADDENDUM 12(3)(7), lane 90 r30): the FC03
    canonical surface is deleted — [lower_source] never produces an
    extraction. Every source refuses with the located
    KARD-SURFACE-RETIRED diagnostic naming the locked forward surface;
    [compile_source] and [compile_artifact] funnel through here, so no
    older-surface artifact ships through any entry. *)
let lower_source ~guard_id:_ ?maximum:_ _source =
  error "KARD-SURFACE-RETIRED" point
    "this source uses the retired FC03 canonical surface (a canonical \
     array of authorized signer keys for the flagship residual route). \
     Karda's one forward surface is the locked module form: an imports: \
     header, a policy lambda over checked values, the purpose \
     combinator for the script's purpose, and a \
     PlutusV3.exportValidator entry. Rewrite the policy on the locked \
     surface, keeping the accept/reject verdicts; a payment key hash \
     spells 0x followed by 56 hex characters (FAM-2)."

let default_config () =
  let c = Cabol_backend.Backend_config.default () in
  { c with
    language_id = "karda";
    language_version = "0.0.0";
    compiler_version = "karda-fc03-residual";
    deterministic_seed = "karda-fc03-residual";
    residual_mode = Some Cabol_backend.Backend_artifacts.Fixture_residual;
    emit_source_map = true }

let residual_config = function
  | None -> default_config ()
  | Some config ->
      { config with
        language_id = "karda";
        language_version = "0.0.0";
        compiler_version = "karda-fc03-residual";
        deterministic_seed = "karda-fc03-residual";
        residual_mode = Some Cabol_backend.Backend_artifacts.Fixture_residual;
        emit_source_map = true }

let full_source_loc ~path span =
  { Cabol_common.Ast.filename = path;
    line_start = span.S.start_pos.line;
    line_end = span.S.end_pos.line;
    (* Karda spans are one-based; [Ast.loc] source-map columns are zero-based. *)
    col_start = span.S.start_pos.column - 1;
    col_end = span.S.end_pos.column - 1 }

let compile_extracted_with ?requested_optimization ?config ~path ~guard_id:_ ?maximum ~signers ~source extracted =
  if
    match maximum with
    | Some maximum -> not (Z.fits_int maximum)
    | None -> false
  then
    error "KARD-E2214" (source_span extracted)
      "FC03 dynamic signer guard exceeds the host fixture bound"
  else if not (Z.fits_int (threshold extracted)) then
    error "KARD-E2214" (source_span extracted)
      "FC03 threshold exceeds the residual integer bound"
  else
    let over_guard =
      match maximum with
      | None -> false
      | Some maximum -> List.length signers > Z.to_int maximum
    in
    if over_guard then
      error "KARD-E2113" (source_span extracted)
        "runtime signer data exceeds the FC03 dynamic signer guard"
    else if
      let rec duplicate seen = function
        | [] -> false
        | signer :: rest ->
            List.mem signer seen || duplicate (signer :: seen) rest
      in
      duplicate [] signers
    then
      error "KARD-E2114" (source_span extracted)
        "runtime signer data contains a duplicate signer"
    else
      let signer_present name = List.exists (String.equal name) signers in
      let amounts =
        List.map (fun name -> if signer_present name then 1 else 0)
          (authorized extracted)
      in
      if List.length amounts > AC.max_bulk_residual_n then
        error "KARD-E2214" (source_span extracted)
          "FC03 authorized cardinality exceeds the residual list-walk bound"
      else
        let program =
          Array_live_impl.Residual_cps.bulk_sum_list_walk_residual_program
            ~max_bulk_residual_n:AC.max_bulk_residual_n
            ~sp:(Array_live_impl.Residual_cps.span_of_loc
              (full_source_loc ~path (I.span (List.nth (I.operations extracted.plan) 3))))
            ~threshold_sp:(Array_live_impl.Residual_cps.span_of_loc
              (full_source_loc ~path (I.span (List.nth (I.operations extracted.plan) 4))))
            ~name:"karda-fc03-residual" ~amounts
            ~threshold:(Z.to_int (threshold extracted))
            ~reject_message:(require_message extracted)
        in
        let input =
          { Cabol_backend.Backend_input.program;
            source_files = [ { path; content = Some source } ];
            field_strategy = Cabol_backend.Backend_input.No_fields;
            language_id = "karda";
            language_version = "0.0.0";
            purpose = Some Cabol_kernel.Script_context.Spending;
            source_map_locs =
              Some
                { loc_map =
                    [ ("_program", full_source_loc ~path
                                    (source_span extracted)) ];
                  use_locs = [];
                  use_site_names = [];
                  output_file = path ^ ".uplc" } }
        in
        Ok (Cabol_backend.Compile.compile_from_cps ?requested_optimization
              (residual_config config) input)

let compile_extracted ?config ~path ~guard_id:__p1 ?maximum ~signers ~source __p2 =
  compile_extracted_with ?config ~path ~guard_id:__p1 ?maximum ~signers ~source __p2

let compile_source_with ?requested_optimization ?config ~path ~guard_id ?maximum ~signers source =
  match lower_source ~guard_id ?maximum source with
  | Error _ as e -> e
  | Ok extracted ->
      compile_extracted_with ?requested_optimization ?config ~path ~guard_id ?maximum ~signers ~source extracted

let compile_source ?config ~path ~guard_id ?maximum ~signers __p1 =
  compile_source_with ?config ~path ~guard_id ?maximum ~signers __p1

let compile_artifact_with ?requested_optimization ?config ~path ~guard_id ?maximum ~signers source =
  match lower_source ~guard_id ?maximum source with
  | Error _ as error -> error
  | Ok extracted ->
      (match compile_extracted_with ?requested_optimization ?config ~path ~guard_id ?maximum ~signers ~source
               extracted with
       | Error _ as error -> error
       | Ok outcome ->
           match outcome.Cabol_backend.Compile.artifacts with
           | Some artifact -> Ok { extracted; artifact }
           | None ->
               error "KARD-E2417" (source_span extracted)
                 "FC03 residual compiler produced no compiler artifacts")
let compile_artifact ?config ~path ~guard_id ?maximum ~signers __p1 =
  compile_artifact_with ?config ~path ~guard_id ?maximum ~signers __p1

