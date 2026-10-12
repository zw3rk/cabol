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
  | Unsupported of string

let pluc_apply_of_data (data : data) : string =
  Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data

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
          let authorized = List.map resolve_key legs.authorized in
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

(** M1 (EP-KARDA): locked sources classify here. R1 ignores its argument
    and R2 reads only the transaction, so the spending teaching context
    establishes both verdicts; a spendingValidator program evaluates
    against the same context carrying its declared datum shape. The other
    four named purposes stay [Unsupported]. [None] means "not locked". *)
let locked_combinators =
  [ "spendingValidator"; "rewardingValidator"; "mintingValidator";
    "certifyingValidator"; "votingValidator"; "proposingValidator";
    "validator"; "anyValidator" ]

(** Strip q slash comments (KRD-02: [/] at a line head comments to EOL, as
    does [//] anywhere) so names in comments cannot classify. *)
let strip_locked_comments (src : string) : string =
  let n = String.length src in
  let buf = Buffer.create n in
  let head = ref true in
  let i = ref 0 in
  while !i < n do
    let c = src.[!i] in
    if c = '\n' then (
      Buffer.add_char buf c;
      head := true;
      incr i)
    else if c = '/' && (!head || (!i + 1 < n && src.[!i + 1] = '/')) then
      while !i < n && src.[!i] <> '\n' do
        incr i
      done
    else (
      (match c with ' ' | '\t' | '\r' -> () | _ -> head := false);
      Buffer.add_char buf c;
      incr i)
  done;
  Buffer.contents buf

let find_sub ~sub text =
  let sl = String.length sub and n = String.length text in
  let rec loop i =
    if i + sl > n then None
    else if String.sub text i sl = sub then Some i
    else loop (i + 1)
  in
  loop 0

(** The locked purpose combinator applied in the source, if any. *)
let locked_combinator (src : string) : string option =
  let code = strip_locked_comments src in
  let best = ref None in
  List.iter
    (fun name ->
      match find_sub ~sub:("PlutusV3." ^ name ^ "[") code with
      | Some pos -> (
          match !best with
          | Some (_, p) when p <= pos -> ()
          | _ -> best := Some (name, pos))
      | None -> ())
    locked_combinators;
  Option.map fst !best

(** The [Module.Type] the spendingValidator application declares, when the
    spelling is intact. *)
let locked_declared_type (src : string) : (string * string) option =
  let code = strip_locked_comments src in
  match find_sub ~sub:"PlutusV3.spendingValidator[" code with
  | None -> None
  | Some pos ->
      let i = ref (pos + String.length "PlutusV3.spendingValidator[") in
      let n = String.length code in
      let is_start c =
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'
      in
      let is_char c = is_start c || (c >= '0' && c <= '9') in
      let skip_ws () =
        while !i < n
              && (match code.[!i] with
                 | ' ' | '\t' | '\r' | '\n' -> true
                 | _ -> false) do
          incr i
        done
      in
      let read_ident () =
        skip_ws ();
        let s = !i in
        if s < n && is_start code.[s] then (
          incr i;
          while !i < n && is_char code.[!i] do
            incr i
          done;
          Some (String.sub code s (!i - s)))
        else None
      in
      (match read_ident () with
       | None -> None
       | Some m ->
           skip_ws ();
           if !i < n && code.[!i] = '.' then (
             incr i;
             match read_ident () with
             | Some t -> Some (m, t)
             | None -> None)
           else None)

(** Teaching datum for locked spending eval: the declared Constr tag with
    one teaching value per declared field (byte fields read [B "ben"] so
    the beneficiary-membership leg accepts under the teaching
    signatories; integer fields read 0; byte-list fields read [[B
    "ben"]]; anything else reads 0 and fails closed at use). Falls back
    to the vesting shape when the declaration is unreadable. *)
let locked_teaching_datum (src : string) : data =
  let vesting = constr 0 [ B (Bytes.of_string "ben"); I Z.zero ] in
  let field_value (ftype : Family_datums.plutus_type) : data =
    match ftype with
    | Family_datums.T_bytes | Family_datums.T_string
    | Family_datums.T_pub_key_hash | Family_datums.T_script_hash ->
        B (Bytes.of_string "ben")
    | Family_datums.T_int | Family_datums.T_posix_time -> I Z.zero
    | Family_datums.T_list
        (Family_datums.T_bytes | Family_datums.T_pub_key_hash
       | Family_datums.T_script_hash | Family_datums.T_string) ->
        DataList [ B (Bytes.of_string "ben") ]
    | Family_datums.T_list _ -> DataList []
    | Family_datums.T_bool | Family_datums.T_data | Family_datums.T_value
    | Family_datums.T_map _ | Family_datums.T_pair _
    | Family_datums.T_option _ | Family_datums.T_unrecorded ->
        I Z.zero
  in
  match locked_declared_type src with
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
    declared datum, signatories [ben; cust], validity lower bound 2000
    (closed), redeemer [I 0]. *)
let teaching_locked_context (src : string) : data =
  let datum = locked_teaching_datum src in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ B (Bytes.of_string "in_tx"); I Z.zero ];
        constr P.Maybe.just_tag [ datum ] ]
  in
  let txinfo =
    teaching_txinfo
      ~outputs:[ teaching_txout ~address:"ben" ~lovelace:(Z.of_int 50) ]
      ~signatories:[ "ben"; "cust" ] ~validity_lower:(Z.of_int 2000)
  in
  constr P.ScriptContext.constr_tag [ txinfo; I Z.zero; script_info ]

let locked_classification (src : string) : route option =
  if not (Locked_surface.owns src) then None
  else
    match locked_combinator src with
    | Some ("validator" | "anyValidator" | "spendingValidator") ->
        Some (Teaching_locked (teaching_locked_context src))
    | Some other ->
        Some
          (Unsupported
             ("the locked " ^ other
            ^ " purpose has no teaching fixture in M1; eval and cost refuse \
               it"))
    | None ->
        Some
          (Unsupported
             "no locked purpose combinator found; eval and cost have no \
              truthful teaching fixture for it")

let classify_route ?fc01_specialization ?fc05_specialization (src : string) :
    route =
  match locked_classification src with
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
  | Teaching_fc03 | Teaching_fc01 _ | Teaching_fc05 _ -> "[FIXTURE-RESIDUAL]"
  | Unsupported _ -> "[RESIDUAL-SC:NO-BUSINESS-DECISION]"

let evaluate_artifact route (artifact : Arts.t) : Eval.t =
  Eval.evaluate_validator_with_data artifact (fixture_data route)

let pluc_apply route =
  match route with
  | Unsupported _ -> None
  | route -> Some (pluc_apply_of_data (fixture_data route))
