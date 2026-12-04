(** Fixture-backed eval/cost honesty for the Karda CLI.

    Residual validators read [ScriptContext Data]; dummy [Unit] is not a
    truthful execution input.  This module selects a teaching fixture for the
    compiled route or refuses with an explicit honesty stamp.

    GEN-9: a source [karda compile FILE] accepts must eval/cost without
    [--flagship]. When no factory specialization is supplied, the teaching
    fixture is [Teaching_vector] (from the source), not a catalog demand.

    Specialization amounts stay [Z.t] end-to-end: this file never truncates
    [Z.t] to host [int]. Map-ADA TxOut values and interval bounds are built
    locally from [Z.t]. FC05 datums are the exact four-field teaching product
    [Constr 0 [B beneficiary; B custodian; I amount; I deadline]]. *)

open Cabol_uplc.Uplc_ast
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fix = Cabol_kernel.Sc_fixture
module P = Locked_prim.Schema
(* M4: teaching-context shapes route through the primitive table. *)

type route =
  | Teaching_vector
  | Teaching_vector_source of data
  | Teaching_fc03
  | Teaching_fc01 of Fc01_live.specialization
  | Teaching_fc05 of Fc05_live.specialization
  | Teaching_locked of data
      (** M1 (EP-KARDA): the locked-surface teaching ScriptContext (an R1,
          R2 or spendingValidator program evaluated on a spending-shaped
          context). *)
  | Teaching_locked_source of data
      (** D2 (r2): the locked-surface teaching ScriptContext derived from
          the source's own [0x] key literals — the signatories carry the
          keys the policy checks, so a source-faithful fixture decides
          truthfully (mirrors [Teaching_vector_source] for canonical
          sources). *)
  | Unsupported of string

let pluc_apply_of_data (data : data) : string =
  (* GEN-12 (lane47, K2): pluc 0.2.0 spells the five Data constructors with
     initial capitals, so the --arg must go through the shared
     subprocess-boundary normalizer instead of the raw pretty-printer. *)
  Cabol_backend.Pluc_process.data_constant data

let constr tag fields = Constr (Z.of_int tag, fields)
let nothing = constr P.Maybe.nothing_tag []
let no_output_datum = constr P.OutputDatum.no_datum_tag []

(** Chain-shaped ADA-only Value from [Z.t] lovelace — host [int] truncation forbidden. *)
let map_value_ada ~(lovelace : Z.t) : data =
  let tn_map = Map [ (B (Bytes.of_string ""), I lovelace) ] in
  Map [ (B (Bytes.of_string ""), tn_map) ]

let ledger_address ~(pkh : string) : data =
  constr 0 [ constr 0 [ B (Bytes.of_string pkh) ]; nothing ]

let teaching_txout ~(address : string) ~(lovelace : Z.t) : data =
  constr P.TxOut.constr_tag
    [ ledger_address ~pkh:address; map_value_ada ~lovelace; no_output_datum;
      nothing ]

(** [Interval] with Finite bounds carrying [Z.t] endpoints; closed lower /
    strict upper, matching teaching fixtures. *)
let teaching_valid_range ~(lower : Z.t) : data =
  let upper = Z.add lower (Z.of_int 1_000_000) in
  let finite t = constr P.Interval.Extended.finite_tag [ I t ] in
  let bound extended closed =
    constr P.Interval.Bound.constr_tag [ extended; closed ]
  in
  let closure true_tag = constr (if true_tag then 1 else 0) [] in
  constr P.Interval.constr_tag
    [ bound (finite lower) (closure true);
      bound (finite upper) (closure false) ]

let teaching_vector_context () : data =
  Fix.to_script_context_data ~value_encoding:Fix.Map_ada
    ~signatories:[ "cust"; "ben" ] ~validity_lower:2000
    ~output_addrs:[ ("other", 10); ("ben", 50) ]
    (Fix.c01_accept_fixture ())

let teaching_fc03_context () : data =
  Fix.to_script_context_data ~signatories:[ "alice"; "bob" ]
    (Fix.c01_accept_fixture ())

(** Conway TxInfo with field classes matching {!Fix.data_txinfo_stub}:
    lists at 0,1,5,13; outputs at 2; fee Integer at 3; Maps at 4,6,9,10,12;
    interval at 7; signer list at 8; TxId bytes at 11; Nothing at 14,15. *)
let teaching_txinfo ~(outputs : data list) ~(signatories : string list)
    ~(validity_lower : Z.t) : data =
  let empty_list = DataList [] in
  let empty_map = Map [] in
  Constr
    ( Z.of_int P.TxInfo.constr_tag,
      [ empty_list;
        (* 0 inputs *)
        empty_list;
        (* 1 reference_inputs *)
        DataList outputs;
        (* 2 outputs *)
        I Z.zero;
        (* 3 fee *)
        empty_map;
        (* 4 mint *)
        empty_list;
        (* 5 tx_certs *)
        empty_map;
        (* 6 wdrl *)
        teaching_valid_range ~lower:validity_lower;
        (* 7 valid_range *)
        DataList (List.map (fun s -> B (Bytes.of_string s)) signatories);
        (* 8 signatories *)
        empty_map;
        (* 9 redeemers *)
        empty_map;
        (* 10 datums *)
        B (Bytes.of_string "karda-cli-honesty-txid");
        (* 11 tx id *)
        empty_map;
        (* 12 votes *)
        empty_list;
        (* 13 proposal_procedures *)
        nothing;
        (* 14 current_treasury_amount *)
        nothing
        (* 15 treasury_donation *)
      ] )

let teaching_fc01_context (spec : Fc01_live.specialization) : data =
  let beneficiary =
    Cabol_kernel.Types.Pub_key_hash.to_string spec.Fc01_live.beneficiary
  in
  let minimum = spec.Fc01_live.minimum in
  let deadline = spec.Fc01_live.deadline in
  let datum =
    Constr (Z.zero, [ B (Bytes.of_string beneficiary); I minimum; I deadline ])
  in
  let txinfo =
    teaching_txinfo
      ~outputs:[ teaching_txout ~address:beneficiary ~lovelace:minimum ]
      ~signatories:[] ~validity_lower:deadline
  in
  let script_info =
    Constr
      (Z.one,
       [ Constr (Z.zero, [ B (Bytes.of_string "karda-cli-fc01"); I Z.zero ]);
         Constr (Z.zero, [ datum ]) ])
  in
  Constr (Z.zero, [ txinfo; I Z.zero; script_info ])

let teaching_fc05_context (spec : Fc05_live.specialization) : data =
  let beneficiary =
    Cabol_kernel.Types.Pub_key_hash.to_string spec.Fc05_live.beneficiary
  in
  let custodian =
    Cabol_kernel.Types.Pub_key_hash.to_string spec.Fc05_live.custodian
  in
  let minimum = spec.Fc05_live.minimum in
  let deadline = spec.Fc05_live.deadline in
  (* Exact four-field teaching datum matching Fc05_live_core ABI. *)
  let datum =
    Constr
      (Z.zero,
       [ B (Bytes.of_string beneficiary); B (Bytes.of_string custodian);
         I minimum; I deadline ])
  in
  let txinfo =
    teaching_txinfo
      ~outputs:[ teaching_txout ~address:beneficiary ~lovelace:minimum ]
      ~signatories:[ beneficiary ] ~validity_lower:deadline
  in
  let script_info =
    Constr
      (Z.one,
       [ Constr (Z.zero, [ B (Bytes.of_string "karda-cli-fc05"); I Z.zero ]);
         Constr (Z.zero, [ datum ]) ])
  in
  Constr (Z.zero, [ txinfo; I (Z.of_int 1); script_info ])

(* LD-K4: a teaching fixture built from the source's own printed literals —
   the authorized keys, the validity lower bound, and the paid-to leg the
   program itself states — so a source-faithful fixture makes the program's
   business decision truthfully decidable. [None] when the source does not
   state the recognizable family shape. *)
let fixture_from_source_literals (src : string) : data option =
  match Syntax.parse src with
  | Error _ -> None
  | Ok program -> (
      (* Authorized entries may be names bound to string literals
         (e.g. [ben: "070..."; authorized: [ben]]); substitute the
         literals so the fixture carries the source's own keys. *)
      let string_bindings =
        List.filter_map
          (fun (statement : Syntax.statement Syntax.located) ->
            match statement.Syntax.node with
            | Syntax.Binding binding -> (
                match binding.Syntax.value.Syntax.node with
                | Syntax.String_literal value ->
                    Some (binding.Syntax.name.Syntax.node, value)
                | _ -> None)
            | _ -> None)
          program
      in
      let resolve_key key = Option.value (List.assoc_opt key string_bindings) ~default:key in
      match Family_policy.recognise program with
      | Some legs when legs.authorized <> [] ->
          (* The residual compares decoded key hashes (56-hex literals
             decode to 28 bytes on the public located route), so the
             fixture signs with the same decoded keys. A key the decoder
             refuses keeps its raw spelling here; the compile already
             refused that source, so this arm is unreachable for it. *)
          let dummy_span : Syntax.span =
            { start_pos = { line = 1; column = 1 };
              end_pos = { line = 1; column = 1 } }
          in
          let decode_key raw =
            match Hex_literal.decode_payment_key_hash ~span:dummy_span raw with
            | Ok decoded -> decoded
            | Error _ -> raw
          in
          let authorized =
            List.map (fun key -> decode_key (resolve_key key)) legs.authorized
          in
          let validity_lower =
            match legs.deadline with Some d -> d | None -> 2000
          in
          let output_addrs =
            match legs.paid with
            | Some (addr, need) -> [ (addr, need); ("other", 10) ]
            | None -> [ ("other", 10); ("ben", 50) ]
          in
          Some
            (Fix.to_script_context_data ~value_encoding:Fix.Map_ada
               ~signatories:authorized ~validity_lower ~output_addrs
               (Fix.c01_accept_fixture ()))
      | _ -> None)

(** RT-K2: does [src] itself own the named flagship's product? A
    --flagship request never retargets a program: the canonical flagship
    graph owns it, or the family shape that delivers the same product
    (FC01 vesting = threshold+paid family; FC03 multisig = plain
    threshold family; FC05 vault = the two-arm dispatch family). *)
let classifies_as_flagship (flag : string) (src : string) : bool =
  match Syntax.parse src with
  | Error _ -> false
  | Ok program -> (
      match Semantic_specialization.classify program with
      | Some Semantic_specialization.Fc01 -> flag = "fc01"
      | Some Semantic_specialization.Fc03 -> flag = "fc03"
      | Some Semantic_specialization.Fc05 -> flag = "fc05"
      | None -> (
          match Family_policy.recognise program with
          | Some legs -> (
              match flag with
              | "fc01" ->
                  legs.Family_policy.dispatch = None
                  && legs.Family_policy.paid <> None
              | "fc03" ->
                  legs.Family_policy.dispatch = None
                  && legs.Family_policy.paid = None
              | "fc05" -> legs.Family_policy.dispatch <> None
              | _ -> false)
          | None -> false))

(** R3 (controller decision): does [src] take the FC01 live route that
    consumes a [--beneficiary/--minimum/--deadline] specialization? This is
    exactly the consume condition of the [Auto] hint in
    [Surface.compile_auto] (coarse FC01 shape, scalar-schema check, and
    [normalize_checked Fc01] recognition): the family ports take the
    datum-bound route, which never reads the specialization. *)
let consumes_fc01_specialization (src : string) : bool =
  match Syntax.parse src with
  | Error _ -> false
  | Ok program -> (
      match Semantic_specialization.classify_coarse program with
      | Some Semantic_specialization.Fc01 -> (
          match
            Typed.fc01_scalar_schema ~guard_id:Surface.public_fc01_guard_id
              ~source:"tx.outputs length" ()
          with
          | Error _ -> false
          | Ok schema -> (
              match Typed.check_program ~schema program with
              | Error _ -> false
              | Ok checked -> (
                  match
                    Semantic_specialization.normalize_checked
                      Semantic_specialization.Fc01 checked
                  with
                  | Some _ -> true
                  | None -> false)))
      | Some _ | None -> false)

(** R3 (controller decision): does [src] take the FC05 vault route that
    consumes a [--flagship fc05 --beneficiary/--custodian/--minimum/--deadline]
    specialization? Mirror of {!consumes_fc01_specialization} for the [Auto]
    FC05 hint. *)
let consumes_fc05_specialization (src : string) : bool =
  match Syntax.parse src with
  | Error _ -> false
  | Ok program -> (
      match Semantic_specialization.classify_coarse program with
      | Some Semantic_specialization.Fc05 -> (
          match
            Typed.fc05_schema
              ~output_guard_id:Surface.public_fc05_output_guard_id
              ~signer_guard_id:Surface.public_fc05_signer_guard_id
              ~output_source:"tx.outputs length"
              ~signer_source:"tx.signatories length" ()
          with
          | Error _ -> false
          | Ok schema -> (
              match Typed.check_program ~schema program with
              | Error _ -> false
              | Ok checked -> (
                  match
                    Semantic_specialization.normalize_checked
                      Semantic_specialization.Fc05 checked
                  with
                  | Some _ -> true
                  | None -> false)))
      | Some _ | None -> false)

(* M1 (EP-KARDA): locked sources classify here, from what the real parser
   and checker made of them (the combinator, its library-declared purpose
   and the declared Module.Type) — never from the source text. R1 ignores
   its argument and R2 reads only the transaction, so the spending teaching
   context establishes both verdicts; a spending-purpose program evaluates
   against the same context carrying its declared datum shape. The other
   five named purposes stay [Unsupported]. *)

(* A declared PubKeyHash is 28 bytes. The teaching signatory list carries
   the same hash, so a beneficiary-membership leg accepts. Plain bytes
   stay the short teaching value "ben"; they are not key hashes. *)
let teaching_pub_key_hash = String.make 28 'a'

(** Teaching datum for locked spending eval: the declared Constr tag with
    one teaching value per declared field (a PubKeyHash reads the 28-byte
    teaching key; other byte fields read [B "ben"]; integer fields read 0;
    a PubKeyHash list reads that teaching key; anything else reads 0 and
    fails closed at use). Falls back to the vesting shape when the
    declaration is unreadable. *)
let locked_teaching_datum (declared : (string * string) option) : data =
  let key = B (Bytes.of_string teaching_pub_key_hash) in
  let vesting = constr 0 [ key; I Z.zero ] in
  let field_value (ftype : Family_datums.plutus_type) : data =
    match ftype with
    | Family_datums.T_pub_key_hash -> key
    | Family_datums.T_bytes | Family_datums.T_string
    | Family_datums.T_script_hash ->
        B (Bytes.of_string "ben")
    | Family_datums.T_int | Family_datums.T_posix_time -> I Z.zero
    | Family_datums.T_list Family_datums.T_pub_key_hash -> DataList [ key ]
    | Family_datums.T_list
        (Family_datums.T_bytes | Family_datums.T_script_hash
       | Family_datums.T_string) ->
        DataList [ B (Bytes.of_string "ben") ]
    | Family_datums.T_list _ -> DataList []
    | Family_datums.T_bool | Family_datums.T_data | Family_datums.T_value
    | Family_datums.T_map _ | Family_datums.T_pair _
    | Family_datums.T_option _ | Family_datums.T_unrecorded ->
        I Z.zero
  in
  match declared with
  | None -> vesting
  | Some (module_name, type_name) -> (
      match Family_datums.find module_name with
      | None -> vesting
      | Some schema -> (
          match
            List.find_opt
              (fun (c : Family_datums.constructor) ->
                c.Family_datums.cname = type_name)
              schema.Family_datums.constructors
          with
          | None -> vesting
          | Some ctor ->
              constr ctor.Family_datums.ctag
                (List.map
                   (fun (f : Family_datums.field) ->
                     field_value f.Family_datums.ftype)
                   ctor.Family_datums.cfields)))

(** The locked teaching ScriptContext: a spending shape carrying the
    declared datum, the signatories (by default two 28-byte keys: the
    teaching key, then another), validity lower bound 2000 (closed),
    redeemer [I 0]. *)
let teaching_locked_context ?(signatories : string list option)
    (declared : (string * string) option) : data =
  let signatories =
    match signatories with
    | Some keys when keys <> [] -> keys
    | _ -> [ teaching_pub_key_hash; String.make 28 'b' ]
  in
  let datum = locked_teaching_datum declared in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ B (Bytes.of_string "in_tx"); I Z.zero ];
        constr P.Maybe.just_tag [ datum ] ]
  in
  let txinfo =
    teaching_txinfo
      ~outputs:[ teaching_txout ~address:"ben" ~lovelace:(Z.of_int 50) ]
      ~signatories ~validity_lower:(Z.of_int 2000)
  in
  constr P.ScriptContext.constr_tag [ txinfo; I Z.zero; script_info ]

(** D2 (r2): the source's own [0x] key literals, lexed (so [/] comments
    never contribute) and decoded to 28-byte keys, deduplicated. The
    checker already validated every literal on a classified source, so a
    literal that fails to decode here is dropped rather than refused.
    Lane 90 r2 item 4: teaching-label credentials. A locked teaching
    fragment states its signers as quoted strings in membership lists
    (["cust"], ["ben"]) rather than [0x] keys; the retired array fixture
    always signed cust+ben, so a fixture without them cannot establish
    the program's decision (LD-K4 K19). Harvest those labels lexically:
    a quoted string at bracket depth, excluding diagnostic message
    positions (the string after [require[] and after [reject]). Message
    strings never match a credential, so the exclusion only keeps the
    fixture readable; verdicts are unaffected either way. *)
let locked_source_keys (src : string) : string list =
  let dummy_span : Syntax.span =
    { start_pos = { line = 1; column = 1 };
      end_pos = { line = 1; column = 1 } }
  in
  match Locked_lex.lex src with
  | Error _ -> []
  | Ok tokens ->
      let _, _, _, rev =
        List.fold_left
          (fun (depth, prev2, prev, acc) (t : Locked_lex.ltoken) ->
            let acc =
              match t.Locked_lex.tok with
              | Locked_lex.THash hex when String.length hex = 56 -> (
                  match Hex_literal.decode_payment_key_hash ~span:dummy_span hex with
                  | Ok decoded -> decoded :: acc
                  | Error _ -> acc)
              | Locked_lex.TStr label
                when depth > 0
                     && not
                          (prev2 = Some (Locked_lex.TIdent "require")
                          && prev = Some Locked_lex.TLbrack)
                     && prev <> Some (Locked_lex.TIdent "reject") ->
                  label :: acc
              | _ -> acc
            in
            let depth =
              match t.Locked_lex.tok with
              | Locked_lex.TLbrack -> depth + 1
              | Locked_lex.TRbrack -> max 0 (depth - 1)
              | _ -> depth
            in
            (depth, prev, Some t.Locked_lex.tok, acc))
          (0, None, None, []) tokens
      in
      List.sort_uniq String.compare rev

let locked_classification ~(dir : string) (src : string) : route option =
  if not (Locked_surface.owns src) then None
  else
    match Locked_surface.inspect ~dir src with
    | Some (_, (Locked_ast.KSpending | Locked_ast.KNoPurpose
               | Locked_ast.KAnyPurpose), declared) ->
        let declared =
          Option.bind declared (fun spelling ->
              match String.index_opt spelling '.' with
              | Some i ->
                  Some
                    ( String.sub spelling 0 i,
                      String.sub spelling (i + 1)
                        (String.length spelling - i - 1) )
              | None -> None)
        in
        (match locked_source_keys src with
         | [] -> Some (Teaching_locked (teaching_locked_context declared))
         | keys ->
             Some
               (Teaching_locked_source
                  (teaching_locked_context ~signatories:keys declared)))
    | Some (combinator, _, _) ->
        Some
          (Unsupported
             ("the locked " ^ combinator
            ^ " purpose has no teaching fixture in M1; eval and cost refuse \
               it"))
    | None ->
        Some
          (Unsupported
             "no locked purpose combinator found; eval and cost have no \
              truthful teaching fixture for it")

let classify_route ?(dir = ".") ?fc01_specialization ?fc05_specialization
    (src : string) : route =
  match locked_classification ~dir src with
  | Some route -> route
  | None -> (
      let from_source = fixture_from_source_literals src in
  match Narrowing.split src with
  | Ok (Some _) -> Teaching_vector
  | Ok None | Error _ -> (
      match Script_argument.split src with
      | Ok (Some _) -> Teaching_vector
      | Ok None | Error _ -> (
          match Syntax.parse src with
          | Ok program -> (
              match Semantic_specialization.classify program with
              | Some Semantic_specialization.Fc03 -> (
                  (* LD-K4: the FC03 residual's authorized keys are the
                     source's own literals; a static fixture cannot match a
                     source that named different keys. *)
                  match from_source with
                  | Some data -> Teaching_vector_source data
                  | None -> Teaching_fc03)
              | Some Semantic_specialization.Fc01 -> (
                  match fc01_specialization with
                  | Some spec -> Teaching_fc01 spec
                  | None ->
                      (* GEN-9: compile FILE does not require factory flags.
                         LD-K4: the fixture comes from the source's own
                         literals when it states a family shape. *)
                      match from_source with
                      | Some data -> Teaching_vector_source data
                      | None -> Teaching_vector)
              | Some Semantic_specialization.Fc05 -> (
                  match fc05_specialization with
                  | Some spec -> Teaching_fc05 spec
                  | None ->
                      (* GEN-9: eval/cost of a compile-FILE-accepted source
                         must not demand --flagship. *)
                      match from_source with
                      | Some data -> Teaching_vector_source data
                      | None -> Teaching_vector)
              | None -> (
                  match from_source with
                  | Some data -> Teaching_vector_source data
                  | None -> Teaching_vector))
          (* L40: the parse-error arm is its own verdict, not a collapse
             into [Teaching_vector] — an unparsable source has no truthful
             fixture, so eval/cost refuse (RT-K1 exit-3 machinery). *)
          | Error _ -> (
              match Surface.parse_vector_sc_legs src with
              | Ok _ -> Teaching_vector
              | Error _ ->
                  Unsupported
                    ("the source does not parse as a Karda program; "
                    ^ "eval and cost have no truthful teaching fixture for it")))))

(** The [ScriptContext] fixture bytes for a classified route. Precondition:
    [route] is not [Unsupported _] — every caller routes that verdict to the
    exit-3 honesty machinery first ([cmd_eval] / [cmd_cost]), and
    [pluc_apply] guards it internally. The [invalid_arg] below asserts the
    precondition; it is an internal contract check, not a user-reachable
    error path (DEF-J-06). *)
let fixture_data = function
  | Teaching_vector -> teaching_vector_context ()
  | Teaching_vector_source data -> data
  | Teaching_locked data -> data
  | Teaching_locked_source data -> data
  | Teaching_fc03 -> teaching_fc03_context ()
  | Teaching_fc01 spec -> teaching_fc01_context spec
  | Teaching_fc05 spec -> teaching_fc05_context spec
  | Unsupported _ ->
      invalid_arg
        "karda_cli_honesty.fixture_data: route is Unsupported; callers must \
         route Unsupported to the exit-3 honesty machinery before asking for \
         a fixture (internal precondition)"

let honesty_stamp = function
  | Teaching_vector -> "[FIXTURE-RESIDUAL]"
  | Teaching_vector_source _ -> "[FIXTURE-FROM-SOURCE]"
  | Teaching_locked _ -> "[FIXTURE-LOCKED]"
  | Teaching_locked_source _ -> "[FIXTURE-FROM-SOURCE]"
  | Teaching_fc03 | Teaching_fc01 _ | Teaching_fc05 _ -> "[FIXTURE-RESIDUAL]"
  | Unsupported _ -> "[RESIDUAL-SC:NO-BUSINESS-DECISION]"

let evaluate_artifact route (artifact : Arts.t) : Eval.t =
  Eval.evaluate_validator_with_data artifact (fixture_data route)

let pluc_apply route =
  match route with
  | Unsupported _ -> None
  | route -> Some (pluc_apply_of_data (fixture_data route))
