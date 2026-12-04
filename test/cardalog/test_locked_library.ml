(* EP-F1 M1 — the CardaLog standard library: embedded texts resolve,
   schema files parse, closedness holds, and the shipped declarations
   pin the ledger's indices. *)

open OUnit2

module Schema = Cabol_cardalog.Locked_schema

let expect_schema_ok ~module_name source =
  match Schema.parse_schema ~filename:(module_name ^ ".clog") ~module_name source with
  | Ok file -> file
  | Error error ->
      assert_failure
        (Printf.sprintf "expected schema acceptance, got %s: %s" error.Schema.code
           error.Schema.message)

let expect_schema_refusal code ~module_name source =
  match Schema.parse_schema ~filename:(module_name ^ ".clog") ~module_name source with
  | Ok _ -> assert_failure (Printf.sprintf "expected %s refusal, got acceptance" code)
  | Error error ->
      assert_equal ~msg:"refusal code" code error.Schema.code;
      error

let test_embedded_cardano_parses _ =
  let file =
    match Schema.embedded "cardano_plutus_v3" with
    | Ok file -> file
    | Error error -> assert_failure ("embedded cardano: " ^ error.Schema.message)
  in
  assert_equal ~msg:"module name" "cardano_plutus_v3" file.Schema.module_name

let test_embedded_vesting_parses _ =
  let file =
    match Schema.embedded "vesting_datum_v1" with
    | Ok file -> file
    | Error error -> assert_failure ("embedded vesting: " ^ error.Schema.message)
  in
  assert_equal ~msg:"module name" "vesting_datum_v1" file.Schema.module_name

let test_embedded_unknown_is_missing _ =
  assert_equal None (Schema.embedded_text "no_such_module")

let script_info_shapes =
  [ ("minting_script", 0, 1);
    ("spending_script", 1, 2);
    ("rewarding_script", 2, 1);
    ("certifying_script", 3, 2);
    ("voting_script", 4, 1);
    ("proposing_script", 5, 2) ]

let test_script_info_shapes_at_ledger_indices _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  List.iter
    (fun (name, index, arity) ->
      match Schema.find_constructor_in file name arity with
      | None -> assert_failure (Printf.sprintf "missing %s/%d" name arity)
      | Some decl ->
          assert_equal ~msg:(name ^ " index") index decl.Schema.index;
          assert_equal ~msg:(name ^ " type") "script_info" decl.Schema.type_head;
          assert_equal ~msg:(name ^ " arity") arity
            (List.length decl.Schema.field_types))
    script_info_shapes

let test_spending_shape_field_types _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  let decl = Option.get (Schema.find_constructor_in file "spending_script" 2) in
  match decl.Schema.field_types with
  | [ SNamed "tx_out_ref"; SApp ("maybe", [ SNamed "datum" ]) ] -> ()
  | _ -> assert_failure "spending_script fields must be (tx_out_ref, maybe(datum))"

(* The spent output reference is a declared record, so every spending
   head checks it. TxId is bytes of any length; the index is any integer. *)
let test_tx_out_ref_record _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  (match Schema.find_scalar_in file "tx_out_id" with
  | Some Schema.Scalar_bytes -> ()
  | _ -> assert_failure "tx_out_id must be a bytes scalar");
  let decl = Option.get (Schema.find_constructor_in file "tx_out_ref" 2) in
  assert_equal ~msg:"tx_out_ref index" 0 decl.Schema.index;
  assert_equal ~msg:"tx_out_ref type" "tx_out_ref" decl.Schema.type_head;
  assert_equal ~msg:"tx_out_ref fields"
    [ Schema.SNamed "tx_out_id"; Schema.SInteger ]
    decl.Schema.field_types

let test_maybe_declaration _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  let just = Option.get (Schema.find_constructor_in file "just" 1) in
  assert_equal ~msg:"just index" 0 just.Schema.index;
  assert_equal ~msg:"just type" "maybe" just.Schema.type_head;
  assert_equal ~msg:"just params" [ "T" ] just.Schema.type_args;
  let nothing = Option.get (Schema.find_constructor_in file "nothing" 0) in
  assert_equal ~msg:"nothing index" 1 nothing.Schema.index;
  assert_equal ~msg:"nothing type" "maybe" nothing.Schema.type_head

let test_scalars _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  (match Schema.find_scalar_in file "payment_key_hash" with
  | Some (Schema.Scalar_bytes_width 28) -> ()
  | _ -> assert_failure "payment_key_hash must be bytes(28)");
  List.iter
    (fun name ->
      match Schema.find_scalar_in file name with
      | Some Schema.Scalar_bytes -> ()
      | _ -> assert_failure (Printf.sprintf "missing bytes scalar %s" name))
    [ "currency_symbol"; "token_name"; "script_hash" ];
  let zero =
    expect_schema_refusal "CLOG-E3100" ~module_name:"width_zero"
      ":- scalar(payment_key_hash, bytes(0)).\n"
  in
  assert_bool "a zero byte width is refused"
    (let needle = "a byte width must be positive" in
     let message = zero.Schema.message in
     let rec contains from =
       let n = String.length needle in
       from + n <= String.length message
       && (String.sub message from n = needle || contains (from + 1))
     in
     contains 0)

let imported_arities =
  [ ("tx_signer", 2); ("tx_validity_start", 2); ("tx_validity_end", 2);
    ("tx_validity_strict_after", 1); ("tx_redeemer_constr", 1);
    ("tx_output", 2); ("tx_output_value", 4); ("tx_output_lovelace", 2);
    ("tx_input_value", 4); ("tx_mint", 3); ("sum_output_asset", 4);
    ("sum_input_asset", 4); ("own_script_hash", 1);
    ("tx_output_at_script", 2); ("tx_output_lovelace_at_script", 2);
    ("tx_output_value_at_script", 4); ("tx_input_value_at_script", 4);
    ("sum_output_asset_at_script", 4); ("sum_input_asset_at_script", 4);
    ("tx_output_datum", 2); ("tx_output_datum_integer", 4);
    ("tx_output_datum_bytes", 4); ("mint_policy_id", 1);
    ("tx_mint_asset", 3) ]

let test_imported_relations_declared _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  assert_equal ~msg:"relation count" 24 (List.length imported_arities);
  List.iter
    (fun (name, arity) ->
      match Schema.find_relation_in file name with
      | None -> assert_failure (Printf.sprintf "missing relation %s" name)
      | Some signature ->
          assert_equal ~msg:(name ^ " arity") arity
            (List.length signature.Schema.rargs))
    imported_arities

let test_tx_signer_signature _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  let signature = Option.get (Schema.find_relation_in file "tx_signer") in
  assert_equal [ (Schema.SNamed "tx_info", Schema.LIn);
                 (Schema.SNamed "payment_key_hash", Schema.LOut) ]
    signature.Schema.rargs;
  assert_equal Schema.LNondet signature.Schema.rdet

let test_vesting_datum_declaration _ =
  let file = expect_schema_ok ~module_name:"vesting_datum_v1"
      (Option.get (Schema.embedded_text "vesting_datum_v1")) in
  let decl = Option.get (Schema.find_constructor_in file "vesting_datum" 2) in
  assert_equal ~msg:"vesting index" 0 decl.Schema.index;
  assert_equal
    [ Schema.SNamed "payment_key_hash"; Schema.SInteger ]
    decl.Schema.field_types

(* EP-F1 M3: the compiler-primitive table is empty — every imported
   relation is library clauses over the primitives now. *)
let test_primitives_cover_library_relations _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  List.iter
    (fun (name, arity) ->
      assert_bool
        (Printf.sprintf "%s/%d has library clauses" name arity)
        (List.exists
           (fun (clause : Cabol_cardalog.Locked_parse.clause) ->
             String.equal clause.head.node.predicate.node name)
           file.Schema.clauses))
    imported_arities;
  assert_equal
    ~msg:"signatories_member is the list_member primitive"
    (Some Cabol_cardalog.Locked_primitive.List_member)
    (Schema.find_primitive_in file "signatories_member")

let test_mint_policy_id_signature _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  let signature = Option.get (Schema.find_relation_in file "mint_policy_id") in
  assert_equal [ (Schema.SNamed "currency_symbol", Schema.LOut) ]
    signature.Schema.rargs;
  assert_equal Schema.LSemidet signature.Schema.rdet

let test_duplicate_index_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_datum"
    ":- constructor(thing, 0, one).\n:- constructor(thing, 0, two).\n"
  |> ignore

let test_duplicate_constructor_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_datum"
    ":- constructor(thing, 0, one).\n:- constructor(thing, 1, one).\n"
  |> ignore

let test_incomplete_relation_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    ":- predicate(partial/1).\n:- argument(partial/1, 1, integer, in).\n"
  |> ignore

(* EP-F1 M3: schema files hold directives and library clauses. A
   clause for a declared relation parses and lands in the file; a clause
   for anything else is a located refusal. *)
let test_library_clause_accepted _ =
  let file =
    expect_schema_ok ~module_name:"tiny_lib"
      (":- predicate(next/2).\n\
       :- argument(next/2, 1, integer, in).\n\
       :- argument(next/2, 2, integer, out).\n\
       :- determinism(next/2, det).\n\
       next(A, B) :- int_add(A, 1, B).\n")
  in
  assert_equal ~msg:"clause count" 1 (List.length file.Schema.clauses);
  let clause = List.hd file.Schema.clauses in
  assert_equal ~msg:"clause head" "next" clause.head.node.predicate.node

let test_library_clause_undeclared_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib" "fact(1).\n" |> ignore

let test_library_clause_reserved_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    (":- predicate(sum/3).\n\
     :- argument(sum/3, 1, integer, in).\n\
     :- argument(sum/3, 2, integer, in).\n\
     :- argument(sum/3, 3, integer, out).\n\
     :- determinism(sum/3, det).\n\
     sum(A, B, C).\n")
  |> ignore

let primitive_decls =
  ":- predicate(members/2).\n\
   :- argument(members/2, 1, list(integer), in).\n\
   :- argument(members/2, 2, integer, out).\n\
   :- determinism(members/2, nondet).\n"

let test_primitive_accepted _ =
  let file =
    expect_schema_ok ~module_name:"tiny_lib"
      (primitive_decls ^ ":- primitive(members/2, list_member).\n")
  in
  assert_equal
    ~msg:"primitive binding"
    (Some Cabol_cardalog.Locked_primitive.List_member)
    (Schema.find_primitive_in file "members")

let test_primitive_unknown_builtin_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    (primitive_decls ^ ":- primitive(members/2, no_such_builtin).\n")
  |> ignore

let test_primitive_undeclared_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    ":- primitive(ghost/1, list_member).\n"
  |> ignore

let test_primitive_duplicate_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    (primitive_decls
    ^ ":- primitive(members/2, list_member).\n:- primitive(members/2, map_member).\n")
  |> ignore

let test_primitive_with_clauses_refused _ =
  (* The locked term grammar has no list syntax; a plain clause trips the
     clauses-or-primitive law. *)
  let error =
    expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
      (primitive_decls
      ^ ":- primitive(members/2, list_member).\n\
         members(A, B).\n")
  in
  assert_bool "names the conflict"
    (try ignore (Str.search_forward (Str.regexp_string "never both") error.Schema.message 0); true
     with Not_found -> false)

let test_list_map_argument_types _ =
  let file =
    expect_schema_ok ~module_name:"tiny_lib"
      (":- predicate(pairs/3).\n\
       :- argument(pairs/3, 1, map(integer, list(integer)), in).\n\
       :- argument(pairs/3, 2, integer, out).\n\
       :- argument(pairs/3, 3, list(integer), out).\n\
       :- determinism(pairs/3, nondet).\n")
  in
  let signature = Option.get (Schema.find_relation_in file "pairs") in
  assert_equal
    [ (Schema.SApp ("map", [ Schema.SInteger; Schema.SApp ("list", [ Schema.SInteger ]) ]), Schema.LIn);
      (Schema.SInteger, Schema.LOut);
      (Schema.SApp ("list", [ Schema.SInteger ]), Schema.LOut) ]
    signature.Schema.rargs;
  let checked = Schema.signature_of_schema signature in
  assert_equal
    [ (Cabol_cardalog.Locked_core.LMap
          (Cabol_cardalog.Locked_core.LInteger, Cabol_cardalog.Locked_core.LList
             Cabol_cardalog.Locked_core.LInteger), Cabol_cardalog.Locked_core.LIn);
      (Cabol_cardalog.Locked_core.LInteger, Cabol_cardalog.Locked_core.LOut);
      (Cabol_cardalog.Locked_core.LList Cabol_cardalog.Locked_core.LInteger, Cabol_cardalog.Locked_core.LOut)
    ]
    checked.Cabol_cardalog.Locked_core.sargs

let test_list_arity_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    (":- predicate(bad/1).\n:- argument(bad/1, 1, list(integer, integer), in).\n")
  |> ignore

let test_map_arity_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    (":- predicate(bad/1).\n:- argument(bad/1, 1, map(integer), in).\n")
  |> ignore

let test_unground_argument_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    (":- predicate(bad/1).\n:- argument(bad/1, 1, list(T), in).\n")
  |> ignore

let test_unbound_constructor_variable_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    ":- constructor(maybe(T), 0, just(U)).\n"
  |> ignore

let test_list_constructor_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    ":- constructor(list(T), 0, nil).\n"
  |> ignore

let test_unknown_schema_directive_refused _ =
  expect_schema_refusal "CLOG-E3100" ~module_name:"bad_lib"
    ":- module(bad_lib, []).\n"
  |> ignore

let write_temp_file directory name contents =
  let path = Filename.concat directory name in
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents);
  path

let with_temp_dir f =
  let directory =
    Filename.temp_file "epf1-schema-" ""
  in
  Sys.remove directory;
  Unix.mkdir directory 0o700;
  Fun.protect ~finally:(fun () ->
      Array.iter
        (fun entry ->
          if entry <> "." && entry <> ".." then
            Sys.remove (Filename.concat directory entry))
        (Sys.readdir directory);
      Unix.rmdir directory)
    (fun () -> f directory)

let test_sibling_resolution_wins _ =
  with_temp_dir (fun directory ->
      let sibling =
        write_temp_file directory "my_datum.clog"
          ":- constructor(my_datum, 0, my_datum(integer)).\n"
      in
      let importing = Filename.concat directory "validator.clog" in
      (match Schema.resolve_import ~importing_file:importing "my_datum" with
      | Schema.File path -> assert_equal sibling path
      | _ -> assert_failure "sibling file must win");
      match Schema.load_import ~importing_file:importing "my_datum" with
      | Ok (Some file) ->
          assert_bool "sibling datum loads"
            (Option.is_some (Schema.find_constructor_in file "my_datum" 1))
      | _ -> assert_failure "sibling datum must load")

let test_library_fallback _ =
  with_temp_dir (fun directory ->
      let importing = Filename.concat directory "validator.clog" in
      (match Schema.resolve_import ~importing_file:importing "cardano_plutus_v3" with
      | Schema.Embedded name -> assert_equal "cardano_plutus_v3" name
      | _ -> assert_failure "cardano_plutus_v3 must resolve embedded");
      match Schema.load_import ~importing_file:importing "vesting_datum_v1" with
      | Ok (Some file) ->
          assert_bool "embedded vesting loads"
            (Option.is_some (Schema.find_constructor_in file "vesting_datum" 2))
      | _ -> assert_failure "vesting_datum_v1 must resolve embedded")

let test_sibling_shadows_library _ =
  with_temp_dir (fun directory ->
      ignore
        (write_temp_file directory "vesting_datum_v1.clog"
           ":- constructor(vesting_datum, 7, vesting_datum(integer, integer)).\n");
      let importing = Filename.concat directory "validator.clog" in
      (match Schema.resolve_import ~importing_file:importing "vesting_datum_v1" with
      | Schema.File _ -> ()
      | _ -> assert_failure "sibling must shadow the library");
      (match Schema.load_import ~importing_file:importing "vesting_datum_v1" with
      | Ok (Some file) -> (
          match Schema.find_constructor_in file "vesting_datum" 2 with
          | Some decl -> assert_equal ~msg:"shadow index" 7 decl.Schema.index
          | None -> assert_failure "shadow datum must load")
      | _ -> assert_failure "shadow datum must load"))

let test_missing_import _ =
  with_temp_dir (fun directory ->
      let importing = Filename.concat directory "validator.clog" in
      assert_equal Schema.Missing
        (Schema.resolve_import ~importing_file:importing "no_such_datum");
      (match Schema.load_import ~importing_file:importing "no_such_datum" with
      | Ok None -> ()
      | _ -> assert_failure "missing import must load as None"))

let test_broken_sibling_is_an_error _ =
  with_temp_dir (fun directory ->
      ignore (write_temp_file directory "broken.clog" ":- constructor(.\n");
      let importing = Filename.concat directory "validator.clog" in
      (match Schema.load_import ~importing_file:importing "broken" with
      | Error error -> assert_equal "CLOG-E3100" error.Schema.code
      | _ -> assert_failure "broken sibling must be a schema error"))

let test_instantiate_just _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  let just = Option.get (Schema.find_constructor_in file "just" 1) in
  match
    Schema.instantiate_fields just (Schema.SApp ("maybe", [ Schema.SNamed "datum" ]))
  with
  | Some [ Schema.SNamed "datum" ] -> ()
  | _ -> assert_failure "just(T) at maybe(datum) must give [datum]"

let test_instantiate_mismatched_head _ =
  let file = expect_schema_ok ~module_name:"cardano_plutus_v3"
      (Option.get (Schema.embedded_text "cardano_plutus_v3")) in
  let just = Option.get (Schema.find_constructor_in file "just" 1) in
  assert_equal None
    (Schema.instantiate_fields just (Schema.SNamed "script_info"))

let test_purpose_lattice _ =
  assert_bool "any allows tx reads"
    (Schema.purpose_allows Schema.Purpose_any (Schema.Req_any));
  assert_bool "none refuses tx reads"
    (not (Schema.purpose_allows Schema.Purpose_none Schema.Req_any));
  assert_bool "any refuses named reads"
    (not (Schema.purpose_allows Schema.Purpose_any Schema.Req_named));
  assert_bool "named allows named reads"
    (Schema.purpose_allows
       (Schema.Purpose_named "spending_script")
       Schema.Req_named);
  assert_bool "matching specific allows"
    (Schema.purpose_allows
       (Schema.Purpose_named "minting_script")
       (Schema.Req_specific "minting_script"));
  assert_bool "cross-purpose refuses"
    (not
       (Schema.purpose_allows
          (Schema.Purpose_named "spending_script")
          (Schema.Req_specific "minting_script")));
  assert_equal Schema.Req_named
    (Schema.purpose_requirement_of_relation "own_script_hash");
  assert_equal Schema.Req_any
    (Schema.purpose_requirement_of_relation "tx_signer");
  assert_equal (Schema.Req_specific "minting_script")
    (Schema.purpose_requirement_of_relation "mint_policy_id")

let suite =
  "epf1-locked-library" >::: [
      "embedded cardano parses" >:: test_embedded_cardano_parses;
      "embedded vesting parses" >:: test_embedded_vesting_parses;
      "embedded unknown is missing" >:: test_embedded_unknown_is_missing;
      "script-info shapes at ledger indices" >:: test_script_info_shapes_at_ledger_indices;
      "spending field types" >:: test_spending_shape_field_types;
      "tx out ref record" >:: test_tx_out_ref_record;
      "maybe declaration" >:: test_maybe_declaration;
      "scalars" >:: test_scalars;
      "imported relations declared" >:: test_imported_relations_declared;
      "tx_signer signature" >:: test_tx_signer_signature;
      "mint_policy_id signature" >:: test_mint_policy_id_signature;
      "vesting datum declaration" >:: test_vesting_datum_declaration;
      "primitives cover library relations" >:: test_primitives_cover_library_relations;
      "duplicate index refused" >:: test_duplicate_index_refused;
      "duplicate constructor refused" >:: test_duplicate_constructor_refused;
      "incomplete relation refused" >:: test_incomplete_relation_refused;
      "library clause accepted" >:: test_library_clause_accepted;
      "library clause undeclared refused" >:: test_library_clause_undeclared_refused;
      "library clause reserved refused" >:: test_library_clause_reserved_refused;
      "primitive accepted" >:: test_primitive_accepted;
      "primitive unknown builtin refused" >:: test_primitive_unknown_builtin_refused;
      "primitive undeclared refused" >:: test_primitive_undeclared_refused;
      "primitive duplicate refused" >:: test_primitive_duplicate_refused;
      "primitive with clauses refused" >:: test_primitive_with_clauses_refused;
      "list map argument types" >:: test_list_map_argument_types;
      "list arity refused" >:: test_list_arity_refused;
      "map arity refused" >:: test_map_arity_refused;
      "unground argument refused" >:: test_unground_argument_refused;
      "unbound constructor variable refused" >:: test_unbound_constructor_variable_refused;
      "list constructor refused" >:: test_list_constructor_refused;
      "unknown schema directive refused" >:: test_unknown_schema_directive_refused;
      "sibling resolution wins" >:: test_sibling_resolution_wins;
      "library fallback" >:: test_library_fallback;
      "sibling shadows library" >:: test_sibling_shadows_library;
      "missing import" >:: test_missing_import;
      "broken sibling is an error" >:: test_broken_sibling_is_an_error;
      "instantiate just" >:: test_instantiate_just;
      "instantiate mismatched head" >:: test_instantiate_mismatched_head;
      "purpose lattice" >:: test_purpose_lattice;
    ]

let () = run_test_tt_main suite
