(* D-L (gap-closure 2026-10-03) — output-datum / continuation reads for
   cardalog.

   Every new reserved relation ships the evidence classes the work order
   requires: (a) a check-positive test on a minimal module file, (b)
   value-level semantic tests on concrete continuation cases through
   Reference_executor — including the fail-closed matrix (missing datum,
   wrong tag, out-of-arity index, wrong field type, policy bound not met)
   — and (c) located diagnostics for malformed uses: declaration shapes,
   malformed fixtures, and negative tag/index literals in reads.

   The fail-closed law under test: the datum tables materialize one typed
   Set row per datum (tag view) or per typed field (field reads), so a read
   demanding a datum shape the output does not carry has NO row — the goal
   fails and the policy fails closed at the read, never a silent default. *)

open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types
module C = Cabol_cardalog.Checked

(* FAM-2 (lane 91): on the typed route a key position takes only a
   56-hex string literal or a declared key — never a free atom. Short
   fixture names are zero-padded to 28 bytes; rows use the padded bytes
   and sources spell the same bytes as hex strings. *)
let pad28 name =
  let length = String.length name in
  if length = 0 || length >= 28 then
    failwith "output-datum fixture key must be 1-27 bytes";
  name ^ String.make (28 - length) '\000'

let hex_of_bytes bytes =
  let buffer = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buffer (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buffer

let pkh name = T.Pub_key_hash.of_string (pad28 name)
let key_lit name = "\"" ^ hex_of_bytes (pad28 name) ^ "\""
let contract_lit = key_lit "contract"

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."

(* The outputs ledger view declaration: required whenever the outputs
   fixture is supplied (the exact-declaration law, CLOG-E2512). *)
let output_decl = "pred tx_output(payment_key_hash::out, integer::out) is nondet."

let datum_module =
  signatory_decl ^ "\n" ^ output_decl ^ "\n\
   pred tx_output_datum(payment_key_hash::out, integer::out) is nondet.\n"

let datum_integer_module =
  signatory_decl ^ "\n" ^ output_decl ^ "\n\
   pred tx_output_datum_integer(payment_key_hash::in, integer::in, \
   integer::in, integer::out) is semidet.\n"

let datum_bytes_module =
  signatory_decl ^ "\n" ^ output_decl ^ "\n\
   pred tx_output_datum_bytes(payment_key_hash::in, integer::in, \
   integer::in, string::out) is semidet.\n"

let declared_bounds source =
  (* Every declaration needs a finite bound, and a bound may not name an
     undeclared predicate — so derive the bound list from the source. *)
  let names =
    match S.parse ~filename:"dl.clog" source with
    (* Sources that intentionally fail the parse later carry their own
       located diagnostic; the derived bounds are irrelevant then. *)
    | Error _ -> []
    | Ok program ->
        List.filter_map
          (fun (statement : S.statement S.located) ->
            match statement.S.node with
            | S.Predicate declaration ->
                Some
                  { P.predicate = declaration.S.name.S.node;
                    maximum = Z.of_int 8 }
            | S.Fact _ | S.Rule _ | S.Query _ -> None)
          program
  in
  let seen = Hashtbl.create 8 in
  List.filter
    (fun (bound : P.finite_bound) ->
      if Hashtbl.mem seen bound.P.predicate then false
      else (
        Hashtbl.add seen bound.P.predicate ();
        true))
    names

let analyze ?(filename = "dl.clog") ?bounds ?outputs ?output_datums source =
  let bounds =
    match bounds with
    | Some bounds -> bounds
    | None -> declared_bounds source
  in
  match
    R.analyze_source ~filename ~bounds ?outputs ?output_datums source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let expect_error ?outputs ?output_datums source code =
  match
    R.analyze_source ~filename:"dl.clog" ~bounds:(declared_bounds source)
      ?outputs ?output_datums source
  with
  | Ok _ -> assert_failure ("accepted source: " ^ source)
  | Error error ->
      assert_equal ~msg:(Printf.sprintf "diagnostic code for %S" source) code
        error.R.code;
      error

let assert_contains label haystack needle =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let assert_span_is line column error =
  assert_equal ~msg:"diagnostic start line" ~printer:string_of_int line
    error.R.span.S.start_pos.S.line;
  assert_equal ~msg:"diagnostic start column" ~printer:string_of_int column
    error.R.span.S.start_pos.S.column

let relation_of result name =
  match
    List.find_opt
      (fun (relation : E.relation) ->
        String.equal relation.declaration.C.name name)
      result.E.relations
  with
  | Some relation -> relation
  | None -> assert_failure ("missing relation " ^ name)

let rows_of result name =
  let relation = relation_of result name in
  List.map (fun (row : E.row) -> row.E.values) relation.E.rows

let execute analysis =
  match E.execute analysis with
  | Ok result -> result
  | Error error -> assert_failure (E.format_error error)

(* (line, column) of the first occurrence of [needle] in [source] — the
   diagnostic start the located tests assert. *)
let locate source needle =
  let substring_index text =
    let needle_length = String.length needle in
    let rec go index =
      if index + needle_length > String.length text then None
      else if String.sub text index needle_length = needle then Some index
      else go (index + 1)
    in
    if needle_length = 0 then Some 0 else go 0
  in
  let rec go line = function
    | [] -> assert_failure ("no " ^ needle ^ " in source")
    | text :: rest -> (
        match substring_index text with
        | Some column -> (line, column + 1)
        | None -> go (line + 1) rest)
  in
  go 1 (String.split_on_char '\n' source)

(* ------------------------------------------------------------------ *)
(* {1 (a) Check-positive: each relation on a minimal module file} *)

let test_check_positive_minimal_modules _ =
  let modules =
    [ ("tx_output_datum", datum_module);
      ("tx_output_datum_integer", datum_integer_module);
      ("tx_output_datum_bytes", datum_bytes_module) ]
  in
  List.iter
    (fun (name, module_source) ->
      let analysis = analyze module_source in
      assert_bool
        (name ^ " is a reserved declaration of the analysis")
        (List.exists
           (fun (reserved : R.reserved_declaration) ->
             String.equal reserved.declaration.C.name name)
           analysis.R.reserved_relations))
    modules

(* ------------------------------------------------------------------ *)
(* {1 (b) Semantic evidence on concrete continuation cases} *)

(* The escrow-ladder vesting pattern: the tx pays a continuation output
   that carries the next state as a raw Constr datum
   [Constr 0 [B next_owner, I next_deadline]]; the policy demands the next
   deadline at or beyond the policy bound. *)

let continuation_source =
  datum_module ^ "\
   pred tx_output_datum_integer(payment_key_hash::in, integer::in, \
   integer::in, integer::out) is semidet.\n\
   pred advance(integer::out) is semidet.\n\
   advance(NextDeadline) :-\n\
     tx_output_datum(Continuation, Tag),\n\
     tx_output_datum_integer(Continuation, Tag, 1, NextDeadline),\n\
     NextDeadline >= 2000.\n"

let contract_party = pkh "contract"

let continuation_output_datums deadline =
  [ (contract_party, Z.of_int 0,
     [ R.Datum_bytes (pkh "next_owner" |> T.Pub_key_hash.to_string);
       R.Datum_integer deadline ]) ]

let test_escrow_ladder_continuation_accepts_concrete_next_state _ =
  let analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:(continuation_output_datums (Z.of_int 2500))
      continuation_source
  in
  let result = execute analysis in
  match rows_of result "advance" with
  | [ [ F.Integer deadline ] ] ->
      (* The concrete next state (Constr 0, next-deadline field 2500)
         satisfies the policy bound and binds the field value. *)
      assert_equal (Z.of_int 2500) deadline
  | rows ->
      assert_failure
        ("advance is not the single next-deadline solution: "
         ^ String.concat "; "
             (List.map (fun tuple -> "(" ^ F.string_of_tuple tuple ^ ")") rows))

let test_escrow_ladder_continuation_rejects_bound_not_met _ =
  let analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:(continuation_output_datums (Z.of_int 1500))
      continuation_source
  in
  let result = execute analysis in
  (* The read succeeded but the policy comparison failed: fail-closed, no
     advance solution. *)
  assert_equal [] (rows_of result "advance");
  let comparison =
    List.find_opt
      (fun (check : E.comparison_check) -> not check.E.passed)
      result.E.comparison_checks
  in
  assert_bool
    "the failed next-deadline comparison is observed evidence"
    (Option.is_some comparison)

let test_missing_datum_fails_the_read_closed _ =
  (* The same policy against an output with NO datum (a Nothing datum): the
     tag enumeration has no row, the field read never runs, the policy
     fails at the read — never a silent default. *)
  let analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ] continuation_source
  in
  let result = execute analysis in
  assert_equal [] (rows_of result "advance");
  (* The tag enumeration is observed empty for the concrete key. *)
  let relation = relation_of result "tx_output_datum" in
  assert_equal 0 (List.length relation.E.rows)

let test_wrong_tag_read_fails_closed _ =
  (* A policy that demands the continuation datum's tag to be 1 against an
     output whose datum is Constr 0: the keyed read has no row. *)
  let analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:(continuation_output_datums (Z.of_int 2500))
      (datum_integer_module ^ "\
        pred advance_tag_1(integer::out) is semidet.\n\
        advance_tag_1(NextDeadline) :-\n\
          tx_output_datum_integer("
       ^ contract_lit ^ ", 1, 1, NextDeadline).\n")
  in
  let result = execute analysis in
  assert_equal [] (rows_of result "advance_tag_1");
  let call_check =
    List.find_opt
      (fun (check : E.call_check) ->
        String.equal check.E.predicate "tx_output_datum_integer")
      result.E.call_checks
  in
  (match call_check with
   | Some check ->
       (* semidet tolerates zero matches, so the OBSERVED read is the
          fail-closed evidence: one keyed call, zero matching rows. *)
       assert_bool "the semidet read passes with zero matches" check.E.passed;
       assert_equal ~msg:"the wrong-tag key matched no row"
         ~printer:Z.to_string Z.zero check.E.match_count
   | None -> assert_failure "the keyed read has no observed call check")

let test_out_of_arity_index_read_fails_closed _ =
  (* The datum is Constr 0 with two fields (indices 0 and 1); index 2 has
     no field, so the read has no row. *)
  let analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:(continuation_output_datums (Z.of_int 2500))
      (datum_integer_module ^ "\
        pred read_third_field(integer::out) is semidet.\n\
        read_third_field(Value) :-\n\
          tx_output_datum_integer("
       ^ contract_lit ^ ", 0, 2, Value).\n")
  in
  assert_equal [] (rows_of (execute analysis) "read_third_field")

let test_wrong_field_type_read_fails_closed _ =
  (* Field 0 is raw bytes; an integer read at that field has no row. The
     bytes twin at field 1 (an integer field) fails closed the same way. *)
  let analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:(continuation_output_datums (Z.of_int 2500))
      (datum_integer_module ^ "\
        pred owner_as_integer(integer::out) is semidet.\n\
        owner_as_integer(Value) :-\n\
          tx_output_datum_integer("
       ^ contract_lit ^ ", 0, 0, Value).\n")
  in
  let bytes_analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:(continuation_output_datums (Z.of_int 2500))
      (datum_bytes_module ^ "\
        pred deadline_as_bytes(string::out) is semidet.\n\
        deadline_as_bytes(Value) :-\n\
          tx_output_datum_bytes("
       ^ contract_lit ^ ", 0, 1, Value).\n")
  in
  assert_equal []
    (rows_of (execute analysis) "owner_as_integer");
  assert_equal []
    (rows_of (execute bytes_analysis) "deadline_as_bytes")

let test_datum_tag_enumeration_materializes_concrete_rows _ =
  let analysis =
    analyze ~outputs:
      [ (pkh "contract", Z.of_int 100); (pkh "vault", Z.of_int 40) ]
      ~output_datums:
        [ (pkh "contract", Z.of_int 0,
           [ R.Datum_bytes "aabb"; R.Datum_integer (Z.of_int 2500) ]);
          (pkh "vault", Z.of_int 2, [ R.Datum_integer (Z.of_int 7) ]) ]
      (datum_module ^ "\
        pred tags(payment_key_hash::out, integer::out) is nondet.\n\
        tags(P, T) :- tx_output_datum(P, T).\n")
  in
  let result = execute analysis in
  let rows = rows_of result "tags" in
  assert_equal 2 (List.length rows);
  let has_party_tag party tag =
    List.exists
      (function
        | [ F.Named { type_name = "payment_key_hash"; atom };
            F.Integer found_tag ] ->
            String.equal atom party && Z.equal found_tag tag
        | _ -> false)
      rows
  in
  assert_bool "contract carries Constr 0"
    (has_party_tag (pad28 "contract") Z.zero);
  assert_bool "vault carries Constr 2"
    (has_party_tag (pad28 "vault") (Z.of_int 2));
  let relation = relation_of result "tx_output_datum" in
  (match relation.E.rows with
   | row :: _ ->
       (match row.E.proof with
        | E.External_typed { relation = name; _ } ->
            assert_equal "tx_output_datum" name
        | _ -> assert_failure "tag row lost its external provenance")
   | [] -> assert_failure "tag table is empty")

let test_integer_field_read_materializes_the_typed_field _ =
  let analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:(continuation_output_datums (Z.of_int 2500))
      (datum_integer_module ^ "\
        pred deadline(integer::out) is semidet.\n\
        deadline(Value) :-\n\
          tx_output_datum_integer("
       ^ contract_lit ^ ", 0, 1, Value).\n")
  in
  match rows_of (execute analysis) "deadline" with
  | [ [ F.Integer deadline ] ] -> assert_equal (Z.of_int 2500) deadline
  | rows ->
      assert_failure
        ("the integer field read is not the concrete deadline: "
         ^ String.concat "; " (List.map F.string_of_tuple rows))

let test_bytes_field_join_verifies_the_next_owner _ =
  (* The state-machine read: the continuation output's owner field must be
     the agreed next owner. Out columns must be fresh variables (the mode
     discipline), so the equality join runs through the In position of the
     agreed-owner fact relation — the CLG-10 constant-fact pattern, not a
     rebound Out variable. *)
  let module_source =
    datum_bytes_module ^ "\
      pred agreed_next_owner(string::in) is semidet.\n\
      agreed_next_owner(\"aabb\").\n\
      pred pays_to_agreed_owner(string::out) is semidet.\n\
      pays_to_agreed_owner(Owner) :-\n\
        tx_output_datum_bytes(" ^ contract_lit ^ ", 0, 0, Owner),\n\
        agreed_next_owner(Owner).\n"
  in
  let owners_match =
    analyze ~outputs:[ (pkh "contract", Z.of_int 100) ]
      ~output_datums:
        [ (pkh "contract", Z.of_int 0, [ R.Datum_bytes "aabb" ]) ]
      module_source
  in
  (match rows_of (execute owners_match) "pays_to_agreed_owner" with
   | [ [ F.String owner ] ] -> assert_equal "aabb" owner
   | rows ->
       assert_failure
         ("the agreeing owner did not derive the join: "
          ^ String.concat "; " (List.map F.string_of_tuple rows)));
  let owners_differ =
    analyze ~outputs:[ (pkh "contract", Z.of_int 100) ]
      ~output_datums:
        [ (pkh "contract", Z.of_int 0, [ R.Datum_bytes "ccdd" ]) ]
      module_source
  in
  assert_equal [] (rows_of (execute owners_differ) "pays_to_agreed_owner")

let test_duplicate_identical_datum_rows_follow_set_semantics _ =
  let fixture = continuation_output_datums (Z.of_int 2500) in
  let analysis =
    analyze
      ~outputs:[ (contract_party, Z.of_int 100); (contract_party, Z.of_int 100) ]
      ~output_datums:(fixture @ fixture)
      datum_module
  in
  assert_equal (Z.of_int 2) analysis.R.output_datums.R.source_occurrence_count;
  assert_equal (Z.of_int 1) analysis.R.output_datums.R.admitted_count;
  assert_equal 1 (List.length analysis.R.output_datums.R.duplicates)

let test_datum_tables_round_trip_through_the_fail_closed_seam _ =
  (* validate_external_tables rebuilds every table from its raw origins;
     the datum tables must be exact materializations. *)
  let analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:(continuation_output_datums (Z.of_int 2500))
      (datum_module ^ "\
        pred tx_output_datum_integer(payment_key_hash::in, integer::in, \
        integer::in, integer::out) is semidet.\n")
  in
  match R.validate_external_tables analysis with
  | Ok () -> ()
  | Error error -> assert_failure (R.format_error error)

(* ------------------------------------------------------------------ *)
(* {1 (c) Located diagnostics} *)

let test_declaration_signature_diagnostics _ =
  let cases =
    [ ( "tx_output_datum wrong arity",
        signatory_decl
        ^ "\npred tx_output_datum(payment_key_hash::out) is nondet.\n",
        "CLOG-E2954" );
      ( "tx_output_datum wrong type",
        signatory_decl
        ^ "\npred tx_output_datum(string::out, integer::out) is nondet.\n",
        "CLOG-E2955" );
      ( "tx_output_datum wrong mode",
        signatory_decl
        ^ "\npred tx_output_datum(payment_key_hash::in, integer::out) \
           is nondet.\n",
        "CLOG-E2956" );
      ( "tx_output_datum wrong determinism",
        signatory_decl
        ^ "\npred tx_output_datum(payment_key_hash::out, integer::out) \
           is det.\n",
        "CLOG-E2957" );
      ( "tx_output_datum bag multiplicity",
        signatory_decl
        ^ "\npred tx_output_datum(payment_key_hash::out, integer::out) \
           is nondet bag.\n",
        "CLOG-E2958" );
      ( "tx_output_datum_integer wrong arity",
        signatory_decl
        ^ "\npred tx_output_datum_integer(payment_key_hash::in, \
           integer::in, integer::out) is semidet.\n",
        "CLOG-E2959" );
      ( "tx_output_datum_integer wrong type",
        signatory_decl
        ^ "\npred tx_output_datum_integer(payment_key_hash::in, \
           string::in, integer::in, integer::out) is semidet.\n",
        "CLOG-E2960" );
      ( "tx_output_datum_integer wrong mode",
        signatory_decl
        ^ "\npred tx_output_datum_integer(payment_key_hash::out, \
           integer::in, integer::in, integer::out) is semidet.\n",
        "CLOG-E2597" );
      ( "tx_output_datum_integer wrong determinism",
        signatory_decl
        ^ "\npred tx_output_datum_integer(payment_key_hash::in, \
           integer::in, integer::in, integer::out) is det.\n",
        "CLOG-E2598" );
      ( "tx_output_datum_integer bag multiplicity",
        signatory_decl
        ^ "\npred tx_output_datum_integer(payment_key_hash::in, \
           integer::in, integer::in, integer::out) is semidet bag.\n",
        "CLOG-E2599" );
      ( "tx_output_datum_bytes wrong arity",
        signatory_decl
        ^ "\npred tx_output_datum_bytes(payment_key_hash::in, integer::in, \
           string::out) is semidet.\n",
        "CLOG-E2927" );
      ( "tx_output_datum_bytes wrong type",
        signatory_decl
        ^ "\npred tx_output_datum_bytes(payment_key_hash::in, integer::in, \
           integer::in, integer::out) is semidet.\n",
        "CLOG-E2928" );
      ( "tx_output_datum_bytes wrong mode",
        signatory_decl
        ^ "\npred tx_output_datum_bytes(payment_key_hash::out, integer::in, \
           integer::in, string::out) is semidet.\n",
        "CLOG-E2929" );
      ( "tx_output_datum_bytes wrong determinism",
        signatory_decl
        ^ "\npred tx_output_datum_bytes(payment_key_hash::in, integer::in, \
           integer::in, string::out) is nondet.\n",
        "CLOG-E2930" );
      ( "tx_output_datum_bytes bag multiplicity",
        signatory_decl
        ^ "\npred tx_output_datum_bytes(payment_key_hash::in, integer::in, \
           integer::in, string::out) is semidet bag.\n",
        "CLOG-E2931" ) ]
  in
  List.iter
    (fun (label, source, code) ->
      let error = expect_error source code in
      (* Every relation name in this family carries the tx_output_datum
         prefix; the arity/type/mode/determinism/bag diagnostics name it. *)
      assert_contains (label ^ " names the relation") error.R.message
        "tx_output_datum")
    cases

let test_duplicate_declaration_diagnostics _ =
  (* A duplicate declaration is rejected at the same located parse seam as
     the tx_signatory duplicate (CLOG-E2100): the source grammar owns the
     duplicate diagnostic; the registry's own duplicate codes
     (CLOG-E2932..E2627) guard the pre-checked context seam, which
     analyze_source cannot reach with a duplicated source. *)
  List.iter
    (fun module_source ->
      ignore
        (expect_error (module_source ^ module_source) "CLOG-E2100"))
    [ datum_module; datum_integer_module; datum_bytes_module ]

let test_fixture_malformation_diagnostics _ =
  let outputs = [ (contract_party, Z.of_int 100) ] in
  let expect_datum_error code output_datums =
    match
      R.analyze_source ~filename:"dl.clog" ~bounds:(declared_bounds datum_module)
        ~outputs ~output_datums datum_module
    with
    | Ok _ -> assert_failure ("accepted malformed datum fixture: " ^ code)
    | Error error -> assert_equal code error.R.code;
      error
  in
  (* Negative constructor tag. *)
  ignore
    (expect_datum_error "CLOG-E2935"
       [ (contract_party, Z.of_int (-1), [ R.Datum_integer (Z.of_int 5) ]) ]);
  (* Unbounded field count: the ninth field is refused. *)
  ignore
    (expect_datum_error "CLOG-E2936"
       [ (contract_party, Z.of_int 0,
          List.init 9 (fun index -> R.Datum_integer (Z.of_int index))) ]);
  (* A datum without the outputs fixture has no output to attach to. *)
  (match
     R.analyze_source ~filename:"dl.clog"
       ~bounds:(declared_bounds datum_module)
       ~output_datums:
         [ (contract_party, Z.of_int 0, [ R.Datum_integer (Z.of_int 5) ]) ]
       datum_module
   with
   | Ok _ -> assert_failure "accepted a datum fixture without outputs"
   | Error error -> assert_equal "CLOG-E2937" error.R.code);
  (* A datum party that is not an outputs fixture party. *)
  ignore
    (expect_datum_error "CLOG-E2938"
       [ (pkh "stranger", Z.of_int 0, [ R.Datum_integer (Z.of_int 5) ]) ]);
  (* More datum rows than outputs for the party. *)
  ignore
    (expect_datum_error "CLOG-E2939"
       [ (contract_party, Z.of_int 0, [ R.Datum_integer (Z.of_int 1) ]);
         (contract_party, Z.of_int 1, [ R.Datum_integer (Z.of_int 2) ]) ]);
  (* An ambiguous repeated (party, tag) with different fields. *)
  ignore
    (expect_datum_error "CLOG-E2942"
       [ (contract_party, Z.of_int 0, [ R.Datum_integer (Z.of_int 1) ]);
         (contract_party, Z.of_int 0, [ R.Datum_integer (Z.of_int 2) ]) ])

let test_interleaved_datum_rows_are_totaled_across_the_fixture_list _ =
  (* Order-insensitivity: a party's datum rows are totaled across the whole
     fixture list, never per contiguous run. The interleaved listing
     [(aaa,..); (bbb,..); (aaa,..)] states the same fixtures as the grouped
     one — with two aaa outputs it is accepted, and with one aaa output it
     states an impossible chain state (two datums on one output) and is
     rejected with the same located CLOG-E2939 as the grouped control. *)
  let outputs_one_aaa =
    [ (pkh "aaa", Z.of_int 100); (pkh "bbb", Z.of_int 40) ]
  in
  let outputs_two_aaa =
    [ (pkh "aaa", Z.of_int 100);
      (pkh "aaa", Z.of_int 60);
      (pkh "bbb", Z.of_int 40) ]
  in
  let interleaved =
    [ (pkh "aaa", Z.of_int 0, [ R.Datum_integer (Z.of_int 1) ]);
      (pkh "bbb", Z.of_int 0, [ R.Datum_integer (Z.of_int 2) ]);
      (pkh "aaa", Z.of_int 1, [ R.Datum_integer (Z.of_int 3) ]) ]
  in
  let accepted =
    analyze ~outputs:outputs_two_aaa ~output_datums:interleaved datum_module
  in
  assert_equal ~msg:"the legal interleaved fixture admits all three rows"
    (Z.of_int 3) accepted.R.output_datums.R.admitted_count;
  ignore
    (expect_error ~outputs:outputs_one_aaa ~output_datums:interleaved
       datum_module "CLOG-E2939")

let test_fixture_without_declaration_diagnostic _ =
  match
    R.analyze_source ~filename:"dl.clog" ~bounds:(declared_bounds signatory_decl)
      ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:
        [ (contract_party, Z.of_int 0, [ R.Datum_integer (Z.of_int 5) ]) ]
      signatory_decl
  with
  | Ok _ -> assert_failure "accepted a datum fixture with no datum declaration"
  | Error error -> assert_equal "CLOG-E2512" error.R.code

let test_negative_tag_literal_is_a_located_malformed_read _ =
  let source =
    datum_integer_module ^ "\
      pred bad(integer::out) is semidet.\n\
      bad(Value) :- tx_output_datum_integer("
       ^ contract_lit ^ ", -1, 0, Value).\n"
  in
  let error = expect_error source "CLOG-E2940" in
  let line, column = locate source "-1" in
  assert_span_is line column error;
  assert_contains "the diagnostic names the read position" error.R.message
    "constructor tag"

let test_negative_index_literal_is_a_located_malformed_read _ =
  let source =
    datum_integer_module ^ "\
      pred bad(integer::out) is semidet.\n\
      bad(Value) :- tx_output_datum_integer("
       ^ contract_lit ^ ", 0, -2, Value).\n"
  in
  let error = expect_error source "CLOG-E2941" in
  let line, column = locate source "-2" in
  assert_span_is line column error;
  assert_contains "the diagnostic names the read position" error.R.message
    "field index"

let test_negative_tag_literal_in_bytes_read_is_located _ =
  let source =
    datum_bytes_module ^ "\
      pred bad(string::out) is semidet.\n\
      bad(Value) :- tx_output_datum_bytes("
       ^ contract_lit ^ ", -3, 0, Value).\n"
  in
  let error = expect_error source "CLOG-E2940" in
  let line, column = locate source "-3" in
  assert_span_is line column error

let test_negative_tag_literal_in_a_query_goal_is_located _ =
  (* The goal walk covers top-level query statements too: a negative tag
     literal in a ?- goal gets the same located malformed-read diagnostic
     as a rule body's (execution alone would fail closed without naming
     the literal). *)
  let source =
    datum_integer_module ^ "?- tx_output_datum_integer(" ^ contract_lit
    ^ ", -1, 0, V).\n"
  in
  let error = expect_error source "CLOG-E2940" in
  let line, column = locate source "-1" in
  assert_span_is line column error;
  assert_contains "the diagnostic names the read position" error.R.message
    "constructor tag"

let test_fixture_malformation_span_names_the_declared_read_relation _ =
  (* Only the field-read relation is declared: the fixture law is still
     located at the declared datum relation's span, never at the internal
     default span. *)
  let source = datum_integer_module in
  match
    R.analyze_source ~filename:"dl.clog" ~bounds:(declared_bounds source)
      ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:
        [ (contract_party, Z.of_int (-1), [ R.Datum_integer (Z.of_int 5) ]) ]
      source
  with
  | Ok _ -> assert_failure "accepted a negative-tag datum fixture"
  | Error error ->
      assert_equal "CLOG-E2935" error.R.code;
      let line, column = locate source "pred tx_output_datum_integer" in
      assert_span_is line column error;
      assert_equal ~msg:"the diagnostic names the declared module's file"
        "dl.clog" error.R.span.S.start_pos.S.filename

let test_datum_bound_law_caps_the_materialized_table _ =
  (* The enumeration bound is source-visible policy: materializing more
     datum rows than the declared bound fails closed. *)
  let bounds =
    declared_bounds datum_module
    |> List.map (fun (bound : P.finite_bound) ->
        if String.equal bound.P.predicate "tx_output_datum" then
          { P.predicate = bound.P.predicate; maximum = Z.of_int 1 }
        else bound)
  in
  match
    R.analyze_source ~filename:"dl.clog" ~bounds
      ~outputs:
        [ (pkh "contract", Z.of_int 100); (pkh "vault", Z.of_int 40) ]
      ~output_datums:
        [ (pkh "contract", Z.of_int 0, [ R.Datum_integer (Z.of_int 1) ]);
          (pkh "vault", Z.of_int 2, [ R.Datum_integer (Z.of_int 2) ]) ]
      datum_module
  with
  | Ok _ -> assert_failure "the datum table exceeded its finite bound"
  | Error error -> assert_equal "CLOG-E2511" error.R.code

let test_explain_reports_the_datum_limitation_and_tables _ =
  let analysis =
    analyze ~outputs:[ (contract_party, Z.of_int 100) ]
      ~output_datums:(continuation_output_datums (Z.of_int 2500))
      datum_module
  in
  let explained = R.explain analysis in
  assert_contains "the explain tree names the output-datum limitation"
    explained "limitation output_datum_fixture_row_identity=Supported";
  assert_contains "the explain tree renders the tag table"
    explained "relation=tx_output_datum"

let test_registry_rejects_a_source_fact_over_a_datum_relation _ =
  ignore
    (expect_error
       (datum_module ^ "tx_output_datum(" ^ contract_lit ^ ", 0).\n")
       "CLOG-E2508")

(* ------------------------------------------------------------------ *)

let suite =
  "output-datum relations (D-L)"
  >::: [
         "check-positive minimal modules" >::
         test_check_positive_minimal_modules;
         "escrow-ladder continuation accepts the concrete next state" >::
         test_escrow_ladder_continuation_accepts_concrete_next_state;
         "escrow-ladder continuation rejects the bound not met" >::
         test_escrow_ladder_continuation_rejects_bound_not_met;
         "missing datum fails the read closed" >::
         test_missing_datum_fails_the_read_closed;
         "wrong tag read fails closed" >:: test_wrong_tag_read_fails_closed;
         "out-of-arity index read fails closed" >::
         test_out_of_arity_index_read_fails_closed;
         "wrong field type read fails closed" >::
         test_wrong_field_type_read_fails_closed;
         "tag enumeration materializes concrete rows" >::
         test_datum_tag_enumeration_materializes_concrete_rows;
         "integer field read materializes the typed field" >::
         test_integer_field_read_materializes_the_typed_field;
         "bytes field join verifies the next owner" >::
         test_bytes_field_join_verifies_the_next_owner;
         "duplicate identical datum rows follow Set semantics" >::
         test_duplicate_identical_datum_rows_follow_set_semantics;
         "datum tables round-trip through the fail-closed seam" >::
         test_datum_tables_round_trip_through_the_fail_closed_seam;
         "declaration signature diagnostics" >::
         test_declaration_signature_diagnostics;
         "duplicate declaration diagnostics" >::
         test_duplicate_declaration_diagnostics;
         "fixture malformation diagnostics" >::
         test_fixture_malformation_diagnostics;
         "interleaved datum rows are totaled across the fixture list" >::
         test_interleaved_datum_rows_are_totaled_across_the_fixture_list;
         "fixture without declaration diagnostic" >::
         test_fixture_without_declaration_diagnostic;
         "negative tag literal is a located malformed read" >::
         test_negative_tag_literal_is_a_located_malformed_read;
         "negative index literal is a located malformed read" >::
         test_negative_index_literal_is_a_located_malformed_read;
         "negative tag literal in bytes read is located" >::
         test_negative_tag_literal_in_bytes_read_is_located;
         "negative tag literal in a query goal is located" >::
         test_negative_tag_literal_in_a_query_goal_is_located;
         "fixture malformation span names the declared read relation" >::
         test_fixture_malformation_span_names_the_declared_read_relation;
         "datum bound law caps the materialized table" >::
         test_datum_bound_law_caps_the_materialized_table;
         "explain reports the datum limitation and tables" >::
         test_explain_reports_the_datum_limitation_and_tables;
         "registry rejects a source fact over a datum relation" >::
         test_registry_rejects_a_source_fact_over_a_datum_relation;
       ]

let () = run_test_tt_main suite
