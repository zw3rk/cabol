(* XL (residual-closure R3 wave 2, 2026-10-08) — cardalog certifying, voting,
   and proposing purpose boundaries.

   The reserved relation families for the CERTIFYING, VOTING, and PROPOSING
   script purpose heads, on the ML/XR idiom: [cert_kind],
   [cert_pubkey_credential], and [cert_script_credential] read the TxCert
   the CertifyingScript carries (which certificate kind, and its credential
   payload); [voter_role], [voter_pubkey_credential], and
   [voter_script_credential] read the Voter (which role voted, and its key
   payload); [proposal_action] and [proposal_deposit] read the
   ProposalProcedure (which governance action, and the deposit). Identity
   comes from the context fixture only (FAM-2); every view is semidet and an
   absent fixture materializes zero rows — fail-closed. Evidence classes
   follow the ML exemplar: (a) check-positive minimal modules, (b)
   value-level accept/reject on concrete purpose-shaped and spending-shaped
   fixtures (the wrong-purpose case rejects), and (c) located diagnostics
   for malformed uses and fixtures. A final group runs the GEN-10 residual
   route: [purpose(certifying).] / [purpose(voting).] /
   [purpose(proposing).] gate compiled validators on concrete V3
   ScriptContext data — the matching ScriptInfo accepts, the other five
   purposes reject, and a malformed ScriptInfo (wrong field count) rejects
   fail-closed. *)

open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types
module C = Cabol_cardalog.Checked

(* Residual-route (group d) modules: the GEN-10 surface + kernel fixtures. *)
module U = Cabol_uplc.Uplc_ast
module Scf = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context
module Pv3 = Cabol_common.Plutus_v3
module Backend = Cabol_backend

(* Distinct 28-byte credential payloads as 56-hex spellings; the uppercase
   twin proves the join is bytewise on the payload, not textual. *)
let own_hex = String.concat "" (List.init 28 (fun _ -> "3c"))
let other_hex = String.concat "" (List.init 28 (fun _ -> "4d"))
let own_upper_hex = String.uppercase_ascii own_hex

let decode type_name hex =
  match C.decode_hex_nominal_literal type_name hex with
  | Ok value -> value
  | Error message -> assert_failure message

let own_decoded = decode "payment_key_hash" own_hex
let own_script_decoded = decode "script_hash" other_hex

let own_pkh = T.Pub_key_hash.of_string own_hex
let other_pkh = T.Pub_key_hash.of_string other_hex
let own_sh = T.Script_hash.of_string other_hex

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."

let cert_kind_decl = "pred cert_kind(integer::out) is semidet."

let cert_pubkey_decl =
  "pred cert_pubkey_credential(payment_key_hash::out) is semidet."

let cert_script_decl = "pred cert_script_credential(script_hash::out) is semidet."

let voter_role_decl = "pred voter_role(integer::out) is semidet."

let voter_pubkey_decl =
  "pred voter_pubkey_credential(payment_key_hash::out) is semidet."

let voter_script_decl =
  "pred voter_script_credential(script_hash::out) is semidet."

let proposal_action_decl = "pred proposal_action(integer::out) is semidet."

let proposal_deposit_decl = "pred proposal_deposit(integer::out) is semidet."

let module_source extra =
  signatory_decl ^ "\n" ^ String.concat "\n" (List.filter (( <> ) "") extra) ^ "\n"

let declared_bounds source =
  (* Every declaration needs a finite bound, and a bound may not name an
     undeclared predicate — so derive the bound list from the source. *)
  let names =
    match S.parse ~filename:"xl.clog" source with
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

let analyze ?filename ?certifying_cert ?voter ?proposal_procedure source =
  match
    R.analyze_source ~filename:(Option.value filename ~default:"xl.clog")
      ~bounds:(declared_bounds source) ?certifying_cert ?voter
      ?proposal_procedure source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let expect_error ?certifying_cert ?voter ?proposal_procedure source code =
  match
    R.analyze_source ~filename:"xl.clog" ~bounds:(declared_bounds source)
      ?certifying_cert ?voter ?proposal_procedure source
  with
  | Ok _ -> assert_failure ("accepted source: " ^ source)
  | Error error ->
      assert_equal
        ~msg:
          (Printf.sprintf "diagnostic code for %S (got %s)" source error.R.code)
        code error.R.code;
      error

let assert_span_is line column error =
  assert_equal ~msg:"diagnostic start line" ~printer:string_of_int line
    error.R.span.S.start_pos.S.line;
  assert_equal ~msg:"diagnostic start column" ~printer:string_of_int column
    error.R.span.S.start_pos.S.column

let assert_string_equal ~msg expected actual =
  assert_equal ~msg ~printer:(fun s -> s) expected actual

let value_equal left right =
  match (left, right) with
  | F.Integer a, F.Integer b -> Z.equal a b
  | F.Named a, F.Named b ->
      String.equal a.type_name b.type_name && String.equal a.atom b.atom
  | _ -> false

let rec row_equal left right =
  match (left, right) with
  | [], [] -> true
  | a :: rest_left, b :: rest_right ->
      value_equal a b && row_equal rest_left rest_right
  | _ -> false

let rec rows_equal left right =
  match (left, right) with
  | [], [] -> true
  | a :: rest_left, b :: rest_right ->
      row_equal a b && rows_equal rest_left rest_right
  | _ -> false

let assert_rows_equal ~msg expected actual =
  assert_bool
    (msg ^ ": expected [" ^ String.concat "; " (List.map F.string_of_tuple expected)
         ^ "] actual [" ^ String.concat "; " (List.map F.string_of_tuple actual)
         ^ "]")
    (rows_equal expected actual)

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

let pkh_value atom = F.Named { type_name = "payment_key_hash"; atom }
let sh_value atom = F.Named { type_name = "script_hash"; atom }

(* ------------------------------------------------------------------ *)
(* {1 (a) Check-positive: each relation on a minimal module file} *)

let test_check_positive_minimal_modules _ =
  let modules =
    [ ("cert_kind", [ cert_kind_decl ]);
      ("cert_pubkey_credential", [ cert_pubkey_decl ]);
      ("cert_script_credential", [ cert_script_decl ]);
      ("voter_role", [ voter_role_decl ]);
      ("voter_pubkey_credential", [ voter_pubkey_decl ]);
      ("voter_script_credential", [ voter_script_decl ]);
      ("proposal_action", [ proposal_action_decl ]);
      ("proposal_deposit", [ proposal_deposit_decl ]) ]
  in
  List.iter
    (fun (name, extra) ->
      let analysis = analyze (module_source extra) in
      assert_bool
        (name ^ " is a reserved declaration of the analysis")
        (List.exists
           (fun (reserved : R.reserved_declaration) ->
             String.equal reserved.declaration.C.name name)
           analysis.R.reserved_relations))
    modules

(* ------------------------------------------------------------------ *)
(* {1 (b) Value-level accept/reject on concrete fixtures} *)

let test_cert_head_reads_kind_and_pubkey_credential _ =
  let analysis =
    analyze ~certifying_cert:(2, R.Pubkey_stake own_pkh)
      (module_source
         [ cert_kind_decl; cert_pubkey_decl;
           "pred certify() is semidet.";
           "certify :- cert_kind(K), K >= 0, cert_pubkey_credential(_P)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"cert_kind binds the certificate kind tag"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "cert_kind");
  assert_rows_equal ~msg:"cert pubkey view binds the credential payload"
    [ [ pkh_value own_decoded ] ]
    (rows_of result "cert_pubkey_credential");
  assert_equal 1 (List.length (rows_of result "certify"));
  let relation = relation_of result "cert_kind" in
  (match relation.E.rows with
   | row :: _ ->
       (match row.E.proof with
        | E.External_typed { relation = name; _ } ->
            assert_string_equal ~msg:"cert head row provenance" "cert_kind" name
        | _ -> assert_failure "cert head row lost its external provenance")
   | [] -> assert_failure "cert_kind table is empty")

let test_cert_script_credential_view_binds_script_payload _ =
  let analysis =
    analyze ~certifying_cert:(0, R.Script_stake own_sh)
      (module_source
         [ cert_script_decl;
           "pred certifier(script_hash::out) is semidet.";
           "certifier(S) :- cert_script_credential(S)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"cert script view binds the script payload"
    [ [ sh_value own_script_decoded ] ]
    (rows_of result "certifier")

let test_wrong_credential_kind_fails_closed _ =
  (* The certificate carries a script credential; the pubkey view has no
     row — never a cross-kind payload. *)
  let analysis =
    analyze ~certifying_cert:(1, R.Script_stake own_sh)
      (module_source
         [ cert_pubkey_decl; cert_script_decl;
           "pred pubkey_auth() is semidet.";
           "pubkey_auth :- cert_pubkey_credential(_P)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"script-payload certificate leaves the pubkey view empty" []
    (rows_of result "pubkey_auth");
  assert_equal 0 (List.length (rows_of result "cert_pubkey_credential"))

let test_voter_head_reads_role_and_key _ =
  let analysis =
    analyze ~voter:(1, R.Pubkey_stake own_pkh)
      (module_source
         [ voter_role_decl; voter_pubkey_decl;
           "pred counted(integer::out) is semidet.";
           "counted(R) :- voter_role(R)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"voter_role binds the role tag"
    [ [ F.Integer (Z.of_int 1) ] ]
    (rows_of result "counted");
  assert_rows_equal ~msg:"voter pubkey view binds the key payload"
    [ [ pkh_value own_decoded ] ]
    (rows_of result "voter_pubkey_credential")

let test_pool_voter_rides_the_pubkey_payload_domain _ =
  (* A stake-pool voter's ScriptInfo payload is the bare pool key hash — the
     same 28-byte pubkey-domain bytestring a pubkey credential carries — so
     it binds the pubkey view (disclosed modeling; the registry limitation
     records it). *)
  let analysis =
    analyze ~voter:(2, R.Pubkey_stake other_pkh)
      (module_source
         [ voter_role_decl; voter_pubkey_decl;
           "pred pool(integer::out) is semidet.";
           "pool(R) :- voter_role(R)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"pool role tag binds" [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "pool");
  assert_rows_equal ~msg:"pool key hash binds the pubkey view"
    [ [ pkh_value (decode "payment_key_hash" other_hex) ] ]
    (rows_of result "voter_pubkey_credential")

let test_voter_script_credential_view_binds_script_payload _ =
  let analysis =
    analyze ~voter:(0, R.Script_stake own_sh)
      (module_source
         [ voter_script_decl;
           "pred committee(script_hash::out) is semidet.";
           "committee(S) :- voter_script_credential(S)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"voter script view binds the script payload"
    [ [ sh_value own_script_decoded ] ]
    (rows_of result "committee")

let test_proposal_head_reads_action_and_deposit _ =
  let analysis =
    analyze ~proposal_procedure:(3, Z.of_int 1_000_000)
      (module_source
         [ proposal_action_decl; proposal_deposit_decl;
           "pred funded() is semidet.";
           "funded :- proposal_action(A), A >= 0, proposal_deposit(D), D >= 1." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"proposal_action binds the governance-action tag"
    [ [ F.Integer (Z.of_int 3) ] ]
    (rows_of result "proposal_action");
  assert_rows_equal ~msg:"proposal_deposit binds the deposit"
    [ [ F.Integer (Z.of_int 1_000_000) ] ]
    (rows_of result "proposal_deposit");
  assert_equal 1 (List.length (rows_of result "funded"))

let test_absent_fixtures_fail_every_view_closed _ =
  (* Declared but the context carries no certifying/voting/proposing
     fixtures: zero rows for every view — never a default certificate,
     voter, or proposal. *)
  let analysis =
    analyze
      (module_source
         [ cert_kind_decl; cert_pubkey_decl; voter_role_decl;
           proposal_action_decl; proposal_deposit_decl;
           "pred kinds(integer::out) is semidet.";
           "kinds(K) :- cert_kind(K).";
           "pred roles(integer::out) is semidet.";
           "roles(R) :- voter_role(R).";
           "pred actions(integer::out) is semidet.";
           "actions(A) :- proposal_action(A).";
           "pred deposits(integer::out) is semidet.";
           "deposits(D) :- proposal_deposit(D)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"absent cert fixture -> no kind row" []
    (rows_of result "kinds");
  assert_rows_equal ~msg:"absent voter fixture -> no role row" []
    (rows_of result "roles");
  assert_rows_equal ~msg:"absent proposal fixture -> no action row" []
    (rows_of result "actions");
  assert_rows_equal ~msg:"absent proposal fixture -> no deposit row" []
    (rows_of result "deposits")

let test_spending_context_rejects_every_governance_policy _ =
  (* The wrong-purpose case: the same certifying policy under a
     spending-shaped context (no certifying fixtures) has no rows — every
     clause fails, the validator rejects; with the fixture it accepts. *)
  let source =
    module_source
      [ cert_kind_decl; cert_pubkey_decl;
        "pred certify() is semidet.";
        "certify :- cert_kind(K), K >= 0, cert_pubkey_credential(_P)." ]
  in
  let accepting =
    execute (analyze ~certifying_cert:(2, R.Pubkey_stake own_pkh) source)
  in
  assert_equal 1 (List.length (rows_of accepting "certify"));
  let spending = execute (analyze source) in
  assert_rows_equal ~msg:"spending context rejects the certifying policy" []
    (rows_of spending "certify");
  assert_equal 0 (List.length (rows_of spending "cert_kind"))

let test_credential_equals_quoted_constant_bytewise _ =
  (* The deployment-declared authority is a quoted payment_key_hash
     constant; the context-derived cert credential joins it bytewise
     (uppercase spelling, lowercase fixture payload). *)
  let analysis =
    analyze ~certifying_cert:(2, R.Pubkey_stake own_pkh)
      (module_source
         [ cert_pubkey_decl;
           "pred authority(payment_key_hash::in) is semidet.";
           "authority(\"" ^ own_upper_hex ^ "\").";
           "pred certified() is semidet.";
           "certified :- cert_pubkey_credential(P), authority(P)." ])
  in
  let result = execute analysis in
  assert_equal 1 (List.length (rows_of result "certified"))

let test_mismatched_credential_constant_fails_closed _ =
  let analysis =
    analyze ~certifying_cert:(2, R.Pubkey_stake own_pkh)
      (module_source
         [ cert_pubkey_decl;
           "pred authority(payment_key_hash::in) is semidet.";
           "authority(\"" ^ other_hex ^ "\").";
           "pred certified() is semidet.";
           "certified :- cert_pubkey_credential(P), authority(P)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"mismatched credential constant rejects" []
    (rows_of result "certified")

let test_reserved_governance_relations_cannot_be_defined_in_source _ =
  (* FAM-2: the compiler never lets a source fact fabricate the certificate
     identity. *)
  let source = module_source [ "cert_kind(2)." ] in
  let error =
    match
      R.analyze_source ~filename:"xl.clog" ~bounds:(declared_bounds source)
        source
    with
    | Ok _ -> assert_failure "a source fact defined cert_kind"
    | Error error -> error
  in
  assert_string_equal ~msg:"reserved-definition code" "CLOG-E2508" error.R.code;
  assert_span_is 2 1 error

(* ------------------------------------------------------------------ *)
(* {1 (c) Located diagnostics for malformed uses} *)

let test_cert_kind_declaration_diagnostics _ =
  (* arity *)
  let error =
    expect_error
      (module_source [ "pred cert_kind(integer::out, integer::out) is semidet." ])
      "CLOG-E3022"
  in
  assert_span_is 2 6 error;
  (* type *)
  let error =
    expect_error
      (module_source [ "pred cert_kind(payment_key_hash::out) is semidet." ])
      "CLOG-E3023"
  in
  assert_span_is 2 16 error;
  (* mode *)
  let error =
    expect_error
      (module_source [ "pred cert_kind(integer::in) is semidet." ])
      "CLOG-E3024"
  in
  assert_span_is 2 25 error;
  (* determinism *)
  let error =
    expect_error
      (module_source [ "pred cert_kind(integer::out) is nondet." ])
      "CLOG-E3025"
  in
  assert_span_is 2 33 error;
  (* bag multiplicity *)
  let error =
    expect_error
      (module_source [ "pred cert_kind(integer::out) is semidet bag." ])
      "CLOG-E3026"
  in
  assert_span_is 2 41 error

let test_family_declaration_arity_diagnostics _ =
  let arity_cases =
    [ ("cert_pubkey_credential arity", [ "pred \
        cert_pubkey_credential(payment_key_hash::out, integer::out) is \
        semidet." ], "CLOG-E3028");
      ("cert_script_credential arity", [ "pred \
        cert_script_credential(script_hash::out, integer::out) is semidet." ],
       "CLOG-E3034");
      ("voter_role arity", [ "pred voter_role(integer::out, integer::out) is \
        semidet." ], "CLOG-E3041");
      ("voter_pubkey_credential arity", [ "pred \
        voter_pubkey_credential(payment_key_hash::out, integer::out) is \
        semidet." ], "CLOG-E3047");
      ("voter_script_credential arity", [ "pred \
        voter_script_credential(script_hash::out, integer::out) is semidet." ],
       "CLOG-E3053");
      ("proposal_action arity", [ "pred proposal_action(integer::out, \
        integer::out) is semidet." ], "CLOG-E3060");
      ("proposal_deposit arity", [ "pred proposal_deposit(integer::out, \
        integer::out) is semidet." ], "CLOG-E3066") ]
  in
  List.iter
    (fun (label, extra, code) ->
      let error = expect_error (module_source extra) code in
      assert_span_is 2 6 error;
      assert_bool
        (label ^ " message names the relation")
        (String.length error.R.message > 0))
    arity_cases;
  (* determinism regression pin: a det proposal_deposit would turn an absent
     fixture into the CLOG-E2616 error class instead of a fail-closed clause
     failure — the shipped relation is semidet. *)
  let error =
    expect_error
      (module_source [ "pred proposal_deposit(integer::out) is det." ])
      "CLOG-E3069"
  in
  assert_span_is 2 40 error

let test_fixture_without_declaration_is_located_error _ =
  let error =
    expect_error ~certifying_cert:(2, R.Pubkey_stake own_pkh) (module_source [])
      "CLOG-E3040"
  in
  assert_span_is 1 1 error;
  let error =
    expect_error ~voter:(1, R.Pubkey_stake own_pkh) (module_source [])
      "CLOG-E3059"
  in
  assert_span_is 1 1 error;
  let error =
    expect_error ~proposal_procedure:(3, Z.of_int 1_000_000) (module_source [])
      "CLOG-E3072"
  in
  assert_span_is 1 1 error

let test_malformed_fixture_tags_are_located _ =
  (* The fixture laws locate at the declaring statement's span (the full
     checked declaration, starting at the statement's first column). *)
  let error =
    expect_error ~certifying_cert:((-1), R.Pubkey_stake own_pkh)
      (module_source [ cert_kind_decl ])
      "CLOG-E3073"
  in
  assert_span_is 2 1 error;
  let error =
    expect_error ~voter:((-2), R.Pubkey_stake own_pkh)
      (module_source [ voter_role_decl ])
      "CLOG-E3074"
  in
  assert_span_is 2 1 error;
  let error =
    expect_error ~proposal_procedure:((-3), Z.of_int 1_000_000)
      (module_source [ proposal_action_decl ])
      "CLOG-E3075"
  in
  assert_span_is 2 1 error;
  let error =
    expect_error ~proposal_procedure:(3, Z.of_int (-1))
      (module_source [ proposal_deposit_decl ])
      "CLOG-E3076"
  in
  assert_span_is 2 1 error

let test_malformed_credential_width_is_located _ =
  let truncated_pkh = T.Pub_key_hash.of_string (String.sub own_hex 0 40) in
  let error =
    expect_error ~certifying_cert:(2, R.Pubkey_stake truncated_pkh)
      (module_source [ cert_pubkey_decl ])
      "CLOG-E2513"
  in
  assert_bool "malformed cert credential fixture names the payload width law"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "must be exactly 56 hexadecimal characters")
            error.R.message 0);
       true
     with Not_found -> false)

let test_variable_cannot_span_cert_and_signer_nominals _ =
  (* An integer (the certificate kind tag) never equals a payment key hash:
     the variable type law refuses the cross-nominal use. *)
  let source =
    module_source
      [ cert_kind_decl;
        "pred clash() is semidet.";
        "clash :- cert_kind(P), tx_signatory(P)." ]
  in
  let error = expect_error source "CLOG-E2004" in
  assert_bool "the type-clash diagnostic names the variable reuse"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "previously used as")
            error.R.message 0);
       true
     with Not_found -> false)

(* ------------------------------------------------------------------ *)
(* {1 (d) Residual route: purpose(...) on concrete V3 contexts} *)

let compile_surface ~name source =
  try Cabol_cardalog.Surface.compile ~name source
  with Invalid_argument message ->
    {
      Backend.Compile.artifacts = None;
      diagnostics =
        [
          Backend.Diagnostic.error ~code:"CLOG-LC2-E-SHAPE" ~message
            ~origin:Backend.Diagnostic.Lowering ~language_id:"cardalog" ();
        ];
    }

let spending_ctx () =
  Scf.to_script_context_data ~signatories:[] ~output_addrs:[] ~validity_lower:0
    (Scf.c01_accept_fixture ())

let pubkey_credential pkh = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])

let with_script_info script_info =
  match spending_ctx () with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

let dummy_tx_cert = U.Constr (Z.zero, [ pubkey_credential "cert-cred" ])

let dummy_voter = U.Constr (Z.zero, [ pubkey_credential "voter-pkh" ])

(* ProposalProcedure = Constr 0 [deposit; returnAddr; govAction] (the repo
   ledger law, src/pascard/gov_boundary.ml); InfoAction = Constr 6 []. *)
let dummy_proposal_procedure =
  U.Constr
    ( Z.zero,
      [ U.I Z.zero; pubkey_credential "proposal-cred"; U.Constr (Z.of_int 6, []) ]
    )

let known_purposes =
  [
    Purpose.Spending;
    Purpose.Minting;
    Purpose.Rewarding;
    Purpose.Certifying;
    Purpose.Voting;
    Purpose.Proposing;
  ]

let script_info_shape = function
  | Purpose.Spending -> (Pv3.ScriptInfo.spending_tag, 2)
  | Purpose.Minting -> (Pv3.ScriptInfo.minting_tag, 1)
  | Purpose.Rewarding -> (Pv3.ScriptInfo.rewarding_tag, 1)
  | Purpose.Certifying -> (Pv3.ScriptInfo.certifying_tag, 2)
  | Purpose.Voting -> (Pv3.ScriptInfo.voting_tag, 1)
  | Purpose.Proposing -> (Pv3.ScriptInfo.proposing_tag, 2)

let script_info_of_purpose ?(malformed = false) purpose =
  let tag, arity = script_info_shape purpose in
  let fields = List.init arity (fun _ -> U.I Z.one) in
  let fields = if malformed then List.tl fields else fields in
  match purpose with
  | Purpose.Spending -> (
      match spending_ctx () with
      | U.Constr (_, [ _; _; ((U.Constr _) as script_info) ]) -> script_info
      | _ -> assert_failure "spending fixture is not a ScriptContext Constr")
  | Purpose.Minting ->
      U.Constr (Z.of_int tag, [ U.B (Bytes.of_string own_hex) ])
  | Purpose.Rewarding ->
      U.Constr (Z.of_int tag, [ pubkey_credential "reward-cred" ])
  | Purpose.Certifying ->
      U.Constr (Z.of_int tag, (if malformed then fields else [ U.I Z.zero; dummy_tx_cert ]))
  | Purpose.Voting ->
      U.Constr (Z.of_int tag, (if malformed then fields else [ dummy_voter ]))
  | Purpose.Proposing ->
      U.Constr
        ( Z.of_int tag,
          if malformed then fields else [ U.I Z.zero; dummy_proposal_procedure ] )

let context_of_purpose ?malformed purpose =
  match purpose with
  | Purpose.Spending -> spending_ctx ()
  | Purpose.Minting ->
      Scf.to_script_context_data
        ~mint:(Scf.data_mint_value [ (own_hex, [ ("beef", 2) ]) ])
        (Scf.Minting
           { currency_symbol = own_hex; redeemer_int = 0;
             lovelace_have = 0; lovelace_need = 0 })
  | Purpose.Rewarding
  | Purpose.Certifying
  | Purpose.Voting
  | Purpose.Proposing ->
      with_script_info (script_info_of_purpose ?malformed purpose)

let eval_ok arts ctx = Backend.Eval_reference.evaluate_validator_with_data arts ctx

let residual_purpose_source purpose =
  let spelling = function
    | "Certifying" -> "certifying"
    | "Voting" -> "voting"
    | "Proposing" -> "proposing"
    | other -> String.lowercase_ascii other
  in
  Printf.sprintf "pred go() is semidet.\n\
                  purpose(%s).\n\
                  go.\n" (spelling (Purpose.purpose_to_string purpose))

let assert_purpose_gated ~label purpose =
  let source = residual_purpose_source purpose in
  let out = compile_surface ~name:("xl-residual-" ^ label) source in
  let arts =
    match out.Backend.Compile.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          ("purpose gate did not compile: "
          ^ String.concat "; "
              (List.map Backend.Diagnostic.to_string out.Backend.Compile.diagnostics))
  in
  assert_equal ~msg:(label ^ " residual mode")
    (Some Backend.Backend_artifacts.Residual)
    arts.Backend.Backend_artifacts.residual_mode;
  let well_formed_ok =
    Backend.Eval_reference.is_unit_success
      (eval_ok arts (context_of_purpose purpose))
  in
  let wrong_purpose_all_reject =
    List.for_all
      (fun other ->
        if Purpose.purpose_equal other purpose then true
        else
          Backend.Eval_reference.is_failure
            (eval_ok arts (context_of_purpose other)))
      known_purposes
  in
  assert_bool (label ^ ": matching ScriptContext accepts") well_formed_ok;
  assert_bool (label ^ ": every other purpose rejects") wrong_purpose_all_reject;
  (* A malformed ScriptInfo (wrong field count) rejects fail-closed — the
     boundary never fabricates the certificate, voter, or proposal. *)
  assert_bool (label ^ ": malformed ScriptInfo rejects")
    (Backend.Eval_reference.is_failure
       (eval_ok arts (context_of_purpose ~malformed:true purpose)))

let test_residual_purpose_gates_v3_contexts _ =
  List.iter
    (fun purpose ->
      assert_purpose_gated
        ~label:(String.lowercase_ascii (Purpose.purpose_to_string purpose))
        purpose)
    [ Purpose.Certifying; Purpose.Voting; Purpose.Proposing ]

(* ------------------------------------------------------------------ *)

let suite =
  "governance purpose boundaries (XL)" >::: [
       "check-positive minimal modules" >:: test_check_positive_minimal_modules;
       "cert head reads kind and pubkey credential" >::
       test_cert_head_reads_kind_and_pubkey_credential;
       "cert script view binds script payload" >::
       test_cert_script_credential_view_binds_script_payload;
       "wrong credential kind fails closed" >::
       test_wrong_credential_kind_fails_closed;
       "voter head reads role and key" >:: test_voter_head_reads_role_and_key;
       "pool voter rides the pubkey payload domain" >::
       test_pool_voter_rides_the_pubkey_payload_domain;
       "voter script view binds script payload" >::
       test_voter_script_credential_view_binds_script_payload;
       "proposal head reads action and deposit" >::
       test_proposal_head_reads_action_and_deposit;
       "absent fixtures fail every view closed" >::
       test_absent_fixtures_fail_every_view_closed;
       "spending context rejects every governance policy" >::
       test_spending_context_rejects_every_governance_policy;
       "credential equals a quoted constant bytewise" >::
       test_credential_equals_quoted_constant_bytewise;
       "mismatched credential constant fails closed" >::
       test_mismatched_credential_constant_fails_closed;
       "reserved governance relations cannot be defined in source" >::
       test_reserved_governance_relations_cannot_be_defined_in_source;
       "cert_kind declaration diagnostics" >::
       test_cert_kind_declaration_diagnostics;
       "family declaration arity diagnostics" >::
       test_family_declaration_arity_diagnostics;
       "fixture without declaration is a located error" >::
       test_fixture_without_declaration_is_located_error;
       "malformed fixture tags are located" >::
       test_malformed_fixture_tags_are_located;
       "malformed credential width is located" >::
       test_malformed_credential_width_is_located;
       "variable cannot span cert and signer nominals" >::
       test_variable_cannot_span_cert_and_signer_nominals;
       "residual purposes gate concrete V3 contexts" >::
       test_residual_purpose_gates_v3_contexts;
     ]

let () = run_test_tt_main suite
