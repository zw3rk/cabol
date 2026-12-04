(** Lane 48 (G1/G2): policy-aware purpose gate for CardaLog
    purpose-gated always-accept programs.

    The shared backend gate ([Cabol_backend.Purpose_gate]) checks the
    ScriptInfo tag and the exact field count but not the payload shape,
    and its tail walk faults on short field lists. This module emits a
    CardaLog-side gate that additionally validates the ScriptInfo payload
    against the Plutus V3 shape for the declared purpose, honouring the
    check classes (ruling 20):

    - [ledger-context] on: tag, exact arity, and payload shapes are
      checked. Every failure is the script error term.
    - [ledger-context] off: only the purpose tag is checked; kind and
      arity checks are dropped exactly as in the other languages (a
      fault or an acceptance there is then allowed, matching the
      family). The purpose class itself is never optional on this
      route: [--unchecked=purpose] stays refused upstream.

    Lane 57 (gate-cost attribution): the five fine classes each drop
    one family while the rest stay ([purpose-tag] the ScriptInfo tag
    equality, [scriptinfo-payload] the payload checks,
    [txinfo-arity] the ScriptContext/TxInfo envelope,
    [txoutref-walk] the nested TxOutRef walk, [field-kinds] the
    chooseData kind probes). All-on output is unchanged.
    Lane 78r2 B2: [fault-guards] off drops the structural guards a
    faulting builtin follows ([with_pair]'s kind test before
    [PUnConstrData], the per-step null tests before
    [PHeadList]/[PTailList]), so a malformed shape faults instead of
    failing a named check; verdicts are unchanged. Tag equalities, the
    end surplus tests and the payload [expect_kind] probes stay: no
    faulting builtin follows them.

    The payload law per purpose (ledger on): the constructor tags the
    ledger fixes plus the first-level Data kind of every field. Nested
    constructor tags are checked where the Plutus V3 (Conway) ledger
    fixes the enumeration (Credential 0|1, TxOutRef 0, Maybe 0|1,
    TxCert 0..10, Voter 0..2, ProposalProcedure 0 around a 0..6
    governance action); per-variant field arities inside
    TxCert/Voter/GovernanceAction are the readers' business (the gate
    checks the envelope). Datum and redeemer contents are user data and
    never checked. The TxInfo envelope (tag 0, exactly 16 Conway
    fields) is checked the same way; TxInfo field contents stay
    readers' business. No byte widths are checked (the family checks
    kinds only; lengths stay readers' business). *)

module B = Cabol_backend.Cps_builder
module C = Cabol_cps.Cps_ast
module CP = Cabol_common.Check_policy
module K = Cabol_kernel.Script_context
module PP = Cabol_common.Purpose_payload

type payload =
  | P_bytes
  | P_txoutref_maybe
  | P_credential
  | P_index_cert
  | P_voter
  | P_index_proposal

(** Lane 48r2 S1: tags, arities and kinds come from the shared
    [Purpose_payload] table; the [payload] dispatch below is this
    route's own lowering over that table. *)
let shared_of_purpose (purpose : K.purpose) : PP.purpose =
  match purpose with
  | K.Spending -> PP.Spending
  | K.Minting -> PP.Minting
  | K.Rewarding -> PP.Rewarding
  | K.Certifying -> PP.Certifying
  | K.Voting -> PP.Voting
  | K.Proposing -> PP.Proposing

let payload_of_shared : PP.purpose -> payload = function
  | PP.Minting -> P_bytes
  | PP.Spending -> P_txoutref_maybe
  | PP.Rewarding -> P_credential
  | PP.Certifying -> P_index_cert
  | PP.Voting -> P_voter
  | PP.Proposing -> P_index_proposal

let spec_of_purpose (purpose : K.purpose) : int * payload =
  let shared = shared_of_purpose purpose in
  ((PP.spec shared).PP.tag, payload_of_shared shared)

(* Data-kind branch indices for the on-chain chooseData order
   (constr, map, list, integer, bytes), mirroring the locked lowering. *)
let kind_constr = 0
let kind_int = 3
let kind_bytes = 4

(** Lane 48r2 S1: branch index for a shared-table kind. *)
let kind_code : PP.kind -> int = function
  | PP.Data_constr -> kind_constr
  | PP.Data_map -> 1
  | PP.Data_list -> 2
  | PP.Data_int -> kind_int
  | PP.Data_bytes -> kind_bytes

(* Fresh gate names that cannot collide with the wrapped body. The
   prefix is compiler-reserved; a collision fails closed. *)
let prefix = "clog_psg_"

let is_gate_name name =
  String.length name >= String.length prefix
  && String.sub name 0 (String.length prefix) = prefix

(** All gate binders in a gate term, for source-map evidence. Note: the
    [shared_k_clog_join_*] join binders have no source site; harmless
    while the FC05/FC06 routes refuse [cardalog map]. *)
let binder_names term =
  let acc = Hashtbl.create 64 in
  let record name = if is_gate_name name then Hashtbl.replace acc name true in
  let rec walk = function
    | C.TVar x -> record x
    | C.TLet (x, v, b) ->
        record x;
        walk v;
        walk b
    | C.TLetCont (k, params, kbody, b) ->
        record k;
        List.iter record params;
        walk kbody;
        walk b
    | C.TApp (f, args) ->
        walk f;
        List.iter walk args
    | C.TContApp (k, args) ->
        record k;
        List.iter walk args
    | C.TPrimApp (_, args, k) ->
        record k;
        List.iter walk args
    | C.TIf (c, t, e) ->
        walk c;
        walk t;
        walk e
    | C.TLocated (_, t) -> walk t
    | C.TValue _ | C.TSelect _ | C.THalt _ | C.TError _ -> ()
  in
  walk term;
  Hashtbl.fold (fun name _ acc -> name :: acc) acc []

let bound_names term =
  let bound = Hashtbl.create 64 in
  let rec walk = function
    | C.TVar x -> Hashtbl.replace bound x true
    | C.TLet (x, v, b) ->
        Hashtbl.replace bound x true;
        walk v;
        walk b
    | C.TLetCont (k, params, kbody, b) ->
        Hashtbl.replace bound k true;
        List.iter (fun x -> Hashtbl.replace bound x true) params;
        walk kbody;
        walk b
    | C.TApp (f, args) ->
        walk f;
        List.iter walk args
    | C.TContApp (k, args) ->
        Hashtbl.replace bound k true;
        List.iter walk args
    | C.TPrimApp (_, args, k) ->
        Hashtbl.replace bound k true;
        List.iter walk args
    | C.TIf (c, t, e) ->
        walk c;
        walk t;
        walk e
    | C.TLocated (_, t) -> walk t
    | C.TValue _ | C.TSelect _ | C.THalt _ | C.TError _ -> ()
  in
  walk term;
  bound

let gate_term ?(skip_txinfo_envelope = false) ~policy ~purpose
    ~context_var ~reject ~body ~sp () =
  let shared = shared_of_purpose purpose in
  let tag, payload = spec_of_purpose purpose in
  let si_arity = List.length (PP.spec shared).PP.fields in
  let ledger = CP.class_on policy CP.Ledger_context in
  (* Lane 57 (gate-cost attribution): the fine families. Every check
     below keeps its [ledger] condition and additionally consults its
     fine family, so all-on output is unchanged. *)
  let purpose_tag_on = CP.class_on policy CP.Purpose_tag in
  let si_payload_on = CP.class_on policy CP.Scriptinfo_payload in
  let txinfo_arity_on = CP.class_on policy CP.Txinfo_arity in
  let txoutref_on = CP.class_on policy CP.Txoutref_walk in
  let kinds_on = CP.class_on policy CP.Field_kinds in
  (* Lane 78r2 B2: fault-guards off drops the structural guards below
     so the following builtin faults; the checked default (class on)
     keeps every named guard, byte-identical to before. *)
  let fault_guards = CP.class_on policy CP.Fault_guards in
  (* constr_skips terminal rule, specialised: tag checks are never
     skipped on this route (purpose stays on); arity and kind checks
     follow ledger-context. Lane 78r2 B2: with fault-guards off the
     structural guards drop so the following builtin faults (ruling
     18): the [with_pair] kind test before [PUnConstrData] and the
     per-step null tests before [PHeadList]/[PTailList]. Payload
     [expect_kind] probes and tag equalities stay: no faulting builtin
     follows them. *)
  let check_kind = ledger && kinds_on in
  let check_envelope_arity = ledger && txinfo_arity_on in
  let check_payload_arity = ledger && si_payload_on in
  let taken = bound_names body in
  Hashtbl.replace taken context_var true;
  let counter = ref 0 in
  let fresh () =
    let rec loop () =
      incr counter;
      let name = Printf.sprintf "%s%d" prefix !counter in
      if Hashtbl.mem taken name then loop ()
      else (
        Hashtbl.replace taken name true;
        name)
    in
    loop ()
  in
  let error () = B.error sp reject in
  let var = B.var sp in
  (* One checked primitive application: [letcont k (v) = body in
     op(args; k)]. Continuation and value names are always distinct. *)
  let bind1 op args k_body =
    let k = fresh () in
    let v = fresh () in
    B.letcont sp k [ v ] (k_body v) (B.prim sp op args k)
  in
  (* Lane 67r2 B1(a): join point. [k] is an OCaml-level continuation
     whose term is the rest of the program; calling it once per
     alternative emits the whole body once per alternative (the
     pre-existing Just/Nothing duplication), which the CPS
     continuation sweep can no longer re-share once the TxInfo walk
     pushes depth past [sweep_depth_cap]. Bind the body once under a
     unit-parameter continuation and enter it from every alternative,
     so the CPS tree holds the body once regardless of the sweep budget.
     The binder name carries the sweep's [shared_k_] prefix on
     purpose: codegen emits a multi-use continuation once as a UPLC
     lambda only for that prefix (lane-42 W4,
     src/uplc/codegen_textual.ml), and otherwise inlines a freshened
     copy per use, which would undo this join. Sharing is strictly
     profitable here ((uses-1)*|body| dwarfs the two unit
     applications), so the shape is stable at every level including
     -O0, where no sweep runs. This is the second producer of the
     prefix besides [sweep_shared_continuations]. *)
  let fresh_shared () =
    let rec loop () =
      incr counter;
      let name = Printf.sprintf "shared_k_clog_join_%d" !counter in
      if Hashtbl.mem taken name then loop ()
      else (
        Hashtbl.replace taken name true;
        name)
    in
    loop ()
  in
  let join k rest =
    let j = fresh_shared () in
    let u = fresh () in
    B.letcont sp j [ u ] (k ()) (rest (fun () -> B.cont_app sp j [ B.unit sp ]))
  in
  (* Kind test: [chooseData] with [true] only in the wanted branch. *)
  let expect_kind name (want : PP.kind) k =
    if not check_kind then k ()
    else
      let want = kind_code want in
      let branches = List.init 6 (fun i -> B.bool sp (i = want)) in
      bind1 C.PChooseData (var name :: branches) (fun b ->
          B.if_ sp (var b) (k ()) (error ()))
  in
  (* [unConstrData] guarded by a kind test when kinds are checked. The
     guarded unwrap sits in the [then] branch, which the evaluator
     enters only for a constructor, so a non-constructor never reaches
     the builtin.
     D2 (user decision 2026-11-05): with the D2 bit set (default/O3
     level) the kind test drops — the unguarded [PUnConstrData] faults
     on a non-Constr, so the reject kind moves from check to evaluator
     with the verdict unchanged; -O0/-O1 keep every named check. Lane
     78r2 B2: [--unchecked=fault-guards] drops it at every level for
     the same reason. The [expect_kind] probes below stay regardless:
     no builtin follows a field-kind test on this route (ruling 18),
     so dropping one would be fail-open. *)
  let with_pair name k =
    if (not check_kind) || CP.d2_on policy || not fault_guards then
      bind1 C.PUnConstrData [ var name ] (fun pair -> k pair)
    else
      let constrs = List.init 6 (fun i -> B.bool sp (i = kind_constr)) in
      bind1 C.PChooseData (var name :: constrs) (fun is_c ->
          B.if_ sp (var is_c)
            (bind1 C.PUnConstrData [ var name ] (fun pair -> k pair))
            (error ()))
  in
  let expect_tag name want k =
    bind1 C.PEq [ var name; B.int sp want ] (fun ok ->
        B.if_ sp (var ok) (k ()) (error ()))
  in
  let expect_tag_lt name bound k =
    bind1 C.PLt [ var name; B.int sp bound ] (fun ok ->
        B.if_ sp (var ok) (k ()) (error ()))
  in
  let expect_tag_in name wants k =
    match wants with
    | [] -> error ()
    | _ ->
        join k (fun enter ->
            let rec loop = function
              | [] -> error ()
              | [ want ] -> expect_tag name want enter
              | want :: rest ->
                  bind1 C.PEq [ var name; B.int sp want ] (fun ok ->
                      B.if_ sp (var ok) (enter ()) (loop rest))
            in
            loop wants)
  in
  (* Field projection: null-checked walk when arities are checked, raw
     head/tail chain when the owning family is off (faults allowed).
     Envelope positions (ScriptContext, TxInfo) take
     [~strict:check_envelope_arity]; payload positions take
     [~strict:check_payload_arity].
     D2 (user decision 2026-11-05): with the D2 bit set (default/O3
     level) the per-step null tests drop — [PHeadList]/[PTailList]
     fault on an empty list, so a short list is still rejected (by the
     evaluator instead of the named check); -O0/-O1 keep every named
     check. Lane 78r2 B2: [--unchecked=fault-guards] drops them at
     every level for the same reason. The end surplus test stays under
     both: no builtin faults on a long list. *)
  let rec take_fields ~strict fields n acc k =
    if n = 0 then
      if not strict then k (List.rev acc)
      else
        bind1 C.PNullList [ var fields ] (fun is_null ->
            B.if_ sp (var is_null) (k (List.rev acc)) (error ()))
    else if (not strict) || CP.d2_on policy || not fault_guards then
      bind1 C.PHeadList [ var fields ] (fun head ->
          bind1 C.PTailList [ var fields ] (fun tail ->
              take_fields ~strict tail (n - 1) (head :: acc) k))
    else
      bind1 C.PNullList [ var fields ] (fun is_null ->
          B.if_ sp (var is_null) (error ())
            (bind1 C.PHeadList [ var fields ] (fun head ->
                 bind1 C.PTailList [ var fields ] (fun tail ->
                     take_fields ~strict tail (n - 1) (head :: acc) k))))
  in
  let expect_credential name k =
    with_pair name (fun pair ->
        bind1 C.PFstPair [ var pair ] (fun tag_n ->
            bind1 C.PSndPair [ var pair ] (fun fields_n ->
                expect_tag_in tag_n PP.credential_tags (fun () ->
                    take_fields ~strict:check_payload_arity fields_n PP.credential_arity [] (function
                      | [ hash ] ->
                          expect_kind hash PP.credential_field_kind k
                      | _ -> error ())))))
  in
  let expect_txoutref name k =
    let txid_kind, idx_kind =
      match PP.txoutref_field_kinds with
      | [ txid_kind; idx_kind ] -> (txid_kind, idx_kind)
      | _ -> (PP.Data_bytes, PP.Data_int)
    in
    with_pair name (fun pair ->
        bind1 C.PFstPair [ var pair ] (fun tag_n ->
            bind1 C.PSndPair [ var pair ] (fun fields_n ->
                expect_tag tag_n PP.txoutref_tag (fun () ->
                    take_fields ~strict:check_payload_arity fields_n PP.txoutref_arity [] (function
                      | [ txid; idx ] ->
                          expect_kind txid txid_kind (fun () ->
                              expect_kind idx idx_kind k)
                      | _ -> error ())))))
  in
  let expect_maybe_datum name k =
    join k (fun enter ->
        with_pair name (fun pair ->
            bind1 C.PFstPair [ var pair ] (fun tag_n ->
                bind1 C.PSndPair [ var pair ] (fun fields_n ->
                    bind1 C.PEq [ var tag_n; B.int sp PP.maybe_just_tag ]
                      (fun is_just ->
                        B.if_ sp (var is_just)
                          (take_fields ~strict:check_payload_arity fields_n PP.maybe_just_arity []
                             (function
                             | [ _datum ] -> enter ()
                             | _ -> error ()))
                          (expect_tag tag_n PP.maybe_nothing_tag (fun () ->
                               take_fields ~strict:check_payload_arity fields_n PP.maybe_nothing_arity []
                                 (fun _ -> enter ()))))))))
  in
  let expect_txcert name k =
    with_pair name (fun pair ->
        bind1 C.PFstPair [ var pair ] (fun tag_n ->
            (* TxCert (Conway): tags 0..10. Per-variant arities are the
               readers' business; the gate checks the envelope. *)
            expect_tag_lt tag_n PP.txcert_tag_bound (fun () -> k ())))
  in
  let expect_voter name k =
    with_pair name (fun pair ->
        bind1 C.PFstPair [ var pair ] (fun tag_n ->
            (* Voter: Committee 0 | DRep 1 | StakePool 2. *)
            expect_tag_lt tag_n PP.voter_tag_bound (fun () -> k ())))
  in
  let expect_gov_action name k =
    with_pair name (fun pair ->
        bind1 C.PFstPair [ var pair ] (fun tag_n ->
            (* GovernanceAction: tags 0..6. *)
            expect_tag_lt tag_n PP.gov_action_tag_bound (fun () -> k ())))
  in
  let expect_proposal name k =
    with_pair name (fun pair ->
        bind1 C.PFstPair [ var pair ] (fun tag_n ->
            bind1 C.PSndPair [ var pair ] (fun fields_n ->
                expect_tag tag_n PP.proposal_procedure_tag (fun () ->
                    take_fields ~strict:check_payload_arity fields_n PP.proposal_procedure_arity []
                      (function
                      | [ deposit; return_addr; action ] ->
                          expect_kind deposit PP.proposal_deposit_kind
                            (fun () ->
                              expect_credential return_addr (fun () ->
                                  expect_gov_action action k))
                      | _ -> error ())))))
  in
  (* Ledger off drops the payload checks entirely: after the purpose
     tag, the body runs. (The ScriptContext/ScriptInfo unwraps below
     stay raw, so a fault there is allowed, matching the family.)
     Lane 57: scriptinfo-payload off drops them the same way, and
     txoutref-walk off drops just the nested TxOutRef walk. *)
  let check_payload fields k =
    if (not ledger) || (not si_payload_on) then k ()
    else
      match payload with
      | P_bytes -> (
          match fields with
          | [ currency ] -> expect_kind currency PP.Data_bytes k
          | _ -> error ())
      | P_txoutref_maybe -> (
          match fields with
          | [ outref; datum ] ->
              if not txoutref_on then expect_maybe_datum datum k
              else
                expect_txoutref outref (fun () ->
                    expect_maybe_datum datum k)
          | _ -> error ())
      | P_credential -> (
          match fields with
          | [ cred ] -> expect_credential cred k
          | _ -> error ())
      | P_index_cert -> (
          match fields with
          | [ index; cert ] ->
              expect_kind index PP.index_kind (fun () ->
                  expect_txcert cert k)
          | _ -> error ())
      | P_voter -> (
          match fields with
          | [ voter ] -> expect_voter voter k
          | _ -> error ())
      | P_index_proposal -> (
          match fields with
          | [ index; proposal ] ->
              expect_kind index PP.index_kind (fun () ->
                  expect_proposal proposal k)
          | _ -> error ())
  in
  (* TxInfo (Conway) is ledger-built: tag 0 with exactly 16 fields.
     Under ledger on the envelope is validated (tag + arity, as the
     family does); the fields themselves stay readers' business. Under
     ledger off the unwrap stays raw. Lane 57: txinfo-arity off drops
     the envelope check the same way. *)
  let check_tx_info name k =
    if (not ledger) || (not txinfo_arity_on) then k ()
    else
      with_pair name (fun pair ->
          bind1 C.PFstPair [ var pair ] (fun tag_n ->
              bind1 C.PSndPair [ var pair ] (fun fields_n ->
                  expect_tag tag_n PP.txinfo_tag (fun () ->
                      take_fields ~strict:check_envelope_arity fields_n PP.txinfo_arity []
                        (fun _ -> k ())))))
  in
  (* ScriptContext field 2 is the ScriptInfo. Under ledger on the
     context envelope is validated (Constr tag 0, exactly 3 fields);
     under ledger off the unwraps stay raw. Lane 57: txinfo-arity off
     drops the envelope tag the same way. *)
  let check_script_context k =
    with_pair context_var (fun pair ->
        bind1 C.PFstPair [ var pair ] (fun tag_n ->
            bind1 C.PSndPair [ var pair ] (fun fields_n ->
                (if ledger && txinfo_arity_on then
                   expect_tag tag_n PP.script_context_tag (fun () ->
                       k fields_n)
                 else k fields_n))))
  in
  check_script_context (fun ctx_fields ->
      take_fields ~strict:check_envelope_arity ctx_fields PP.script_context_arity [] (function
        | [ tx_info; _redeemer; script_info ] ->
            (* A route that binds the transaction to [_] never decodes
               TxInfo: only the ScriptInfo payload is proven here. *)
            (if skip_txinfo_envelope then fun k -> k ()
             else check_tx_info tx_info)
              (fun () ->
                with_pair script_info (fun si_pair ->
                bind1 C.PFstPair [ var si_pair ] (fun si_tag_n ->
                    bind1 C.PSndPair [ var si_pair ] (fun si_fields_n ->
                        (* Lane 57: purpose-tag off drops the tag
                           equality; the arity walk and payload checks
                           still follow their own families. *)
                        (if purpose_tag_on then
                           expect_tag si_tag_n tag
                         else fun k -> k ())
                          (fun () ->
                            take_fields ~strict:check_payload_arity si_fields_n
                              (if ledger then si_arity else 0)
                              [] (fun si_fields ->
                                check_payload si_fields (fun () -> body)))))))
        | _ -> error ()))
