(* XR lane (gap-closure 2026-10-03) — the pascard REWARDING boundary.

   Lowers the sanctioned rewarding guards ([Context.RewardCredIs(expected)],
   [Context.RewardCredIsPubKey()], [Context.Tx.WithdrawsFrom(cred)],
   [Context.Tx.WithdrawsAtLeast(cred, min)]) and the [Context.RewardCred]
   bytes read from the typed P5 program straight to CPS terms. This lane
   lives in pascard because the backend fragment module is closed (no
   raw-term constructor is exposed) and [src/backend] is outside the lane's
   ACL — the recorded V-P/T-P posture; the walk reuses the V-P module's
   CPS builders (library-private to this tree).

   Ground truth (Plutus V3 ScriptContext):

   - ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo];
   - ScriptInfo (Rewarding) = Constr 2 [Credential] — the stake credential
     the reward is paid to, i.e. the withdrawals view's recipient;
   - Credential = Constr 0 [PubKeyHash] | Constr 1 [ScriptHash] — the
     payload bytes are the reward credential ([Context.RewardCred]);
   - TxInfo field 6 (wdrl) is the withdrawals map [Map Credential
     Lovelace] (Plutus V3: the key IS the stake credential — no
     StakingCredential wrapper; StakingCredential survives in V3 only
     inside TxOut addresses, never as a withdrawals key); Credential =
     Constr 0 [B] (PubKey) | Constr 1 [B] (Script). A key whose tag is
     outside {0, 1} is malformed and rejects; a non-bytes payload faults
     the builtin (fail closed either way).

   Laws (all fail closed, all located):

   - Purpose: the rewarding boundary is Rewarding-only. A non-Rewarding
     effective purpose refuses located (PASC-P5-E013, the purpose gate's
     code family); the compiled residual additionally carries the runtime
     S-02 purpose gate ([B.Purpose_gate], Rewarding shape), so a Spending
     fixture fed to a rewarding residual rejects at evaluation.
   - Identity from context only (FAM-2): [RewardCred] is derived from the
     ScriptInfo at run time — never a literal, never fabricated.
   - No spending datum exists under the rewarding purpose, so a
     [Datum.<field>] credential operand refuses located at check time —
     the honest posture, never a silent default (a datum-declared
     credential is structurally absent on this purpose; recorded in the
     lane report). Redeemer reads, own-hash reads and output-datum reads
     refuse too (the routes' composition posture — S-C lane scope).
   - Withdrawals probes follow the value-lane map laws: a duplicate
     matching entry rejects (the backend duplicate law — a second entry
     for the queried key is malformed, rejected rather than merged); a key
     matches as a whole Credential — its tag must equal the Rewarding
     ScriptInfo credential's variant and its payload bytes must equal the
     operand bytes (a literal/const operand resolves the variant from the
     rewarded credential; a [Ctx.RewardCred] operand is full credential
     equality). A same-bytes other-variant key cannot match (it is a
     different credential — skipped, keep walking); non-map / wrong-tag
     shapes error the UPLC builtin or reject (fail closed).
   - Flat-body only: the guards lower as ONE pascard-side residual, so a
     program carries rewarding guards only; mixing with legacy fragment
     legs, value predicates or case dispatch refuses located (PASC-P5-E025).

   Additive-only: programs without the rewarding forms never enter this
   route ([scan_program] returns [No_reward_guards]); the empty
   [purpose rewarding] accept program keeps its teaching-route residual
   byte for byte. *)

module S = Surface_ast
module P = Pascore
module C = Cabol_cps.Cps_ast
module B = Cabol_backend
module P3 = Cabol_common.Plutus_v3

open Cabol_backend

(* The V-P lane's CPS walk builders and shared diagnostics are
   library-private to this tree; the rewarding walk reuses them instead of
   duplicating the primitives (one walk idiom, one diagnostic shape). *)
module Vp = Value_predicates

let language_id = "pascard"
let language_version = "2"

(* PASC-P5-E025: route placement/composition refusals (the V-P placement
   law). Every refusal is fail-closed and located. *)
let placement_code = "PASC-P5-E025"

let is_reward_predicate = function
  | P.V2_reward_cred_is _
  | P.V2_reward_cred_is_pub_key _
  | P.V2_withdraws_from _
  | P.V2_withdraws_at_least _ ->
      true
  | _ -> false

type scan = No_reward_guards | Route_reward | Refuse of S.span * string

(* [R-P posture] message helpers: the operand reads this route cannot
   consume name themselves in the refusal. *)
let unsupported_redeemer ~(field : int option) : string =
  match field with
  | Some index ->
      Printf.sprintf
        "the redeemer field %d is unsupported in this position: rewarding \
         boundary guards cannot consume redeemer operands (unsupported \
         teaching lowering)"
        index
  | None ->
      "the redeemer tag is unsupported in this position: rewarding boundary \
       guards cannot consume redeemer operands (unsupported teaching \
       lowering)"

let unsupported_output_datum ~what : string =
  Printf.sprintf
    "the output-datum read (%s) is unsupported in this position: rewarding \
     boundary guards cannot consume output-datum operands (composition \
     needs the fragment seam — the recorded S-C lane scope)"
    what

(* Operand checks (check time). The bytes/int slots accept exactly: quoted
   hex literals / declared consts ([Bytes_lit]) and the context-derived
   [Bytes_reward_cred] read; integer bounds are literal (the surface folds
   literal arithmetic at resolve; anything dynamic carries a refused atom).
   Everything else refuses located. *)
let bytes_operand_problem span (op : P.bytes_operand) : B.Diagnostic.t option =
  let refuse ?code ?(at = span) message =
    Some (Vp.located_diagnostic
            ~code:(Option.value code ~default:placement_code)
            ~span:at ~message)
  in
  match op with
  | P.Bytes_lit _ | P.Bytes_reward_cred _ -> None
  | P.Bytes_datum _ ->
      refuse "a rewarding residual has no spending datum to read: the \
              Rewarding ScriptInfo carries only the stake credential, so \
              the credential operand takes a quoted hex literal, a \
              declared const, or the context-derived Ctx.RewardCred read"
  | P.Bytes_redeemer_field { index; index_span; _ } ->
      (* The R-P posture: locate the refusal at the read itself. *)
      refuse ~code:"PASC-P5-E022" ~at:index_span
        (unsupported_redeemer ~field:(Some index))
  | P.Bytes_own_hash _ ->
      refuse "Ctx.OwnHash is the spending identity read — a rewarding \
              guard's credential operand takes Ctx.RewardCred, a quoted \
              hex literal, or a declared const"
  | P.Bytes_output_datum_field { output; field; _ } ->
      refuse
        (unsupported_output_datum
           ~what:(Printf.sprintf "read of output %d field %d" output field))

let int_operand_problem span (op : P.int_operand) : B.Diagnostic.t option =
  let refuse ?code ?(at = span) message =
    Some (Vp.located_diagnostic
            ~code:(Option.value code ~default:placement_code)
            ~span:at ~message)
  in
  match op with
  | P.Int_lit _ -> None
  | P.Int_datum _ ->
      refuse "a rewarding residual has no spending datum to read: the \
              withdrawal minimum takes an integer literal (the rewarding \
              ScriptInfo carries only the stake credential)"
  | P.Int_redeemer_field { index; index_span; _ } ->
      refuse ~code:"PASC-P5-E022" ~at:index_span
        (unsupported_redeemer ~field:(Some index))
  | P.Int_redeemer_tag index_span ->
      refuse ~code:"PASC-P5-E022" ~at:index_span
        (unsupported_redeemer ~field:None)
  | P.Int_arith { span = arith_span; _ } ->
      refuse ~at:arith_span
        "arithmetic operands are unsupported in withdrawal minimums: a \
         dynamic tree needs a datum or redeemer atom, and this route \
         carries neither — the minimum takes an integer literal"
  | P.Int_output_datum_field { output_span; _ }
  | P.Int_output_datum_tag { output_span; _ } ->
      refuse ~at:output_span
        (unsupported_output_datum ~what:"an output-datum read")

(* Operand demands per predicate, for the check pass and the prologue
   scan. [uses_reward_cred] decides the once-decoded RewardCred prologue. *)
let predicate_operands (pred : P.v2_predicate) :
    (P.bytes_operand list * P.int_operand list) =
  match pred with
  | P.V2_reward_cred_is { expected; _ } -> ([ expected ], [])
  | P.V2_reward_cred_is_pub_key _ -> ([], [])
  | P.V2_withdraws_from { cred; _ } -> ([ cred ], [])
  | P.V2_withdraws_at_least { cred; minimum; _ } -> ([ cred ], [ minimum ])
  | _ -> ([], [])

let uses_reward_cred (pred : P.v2_predicate) : bool =
  let bytes, _ = predicate_operands pred in
  List.exists
    (function P.Bytes_reward_cred _ -> true | _ -> false)
    bytes

(* ------------------------------------------------------------------ *)
(* Route scan — the T-P fence-lane shape                               *)
(* ------------------------------------------------------------------ *)

(** Route decision for the rewarding lane: any rewarding guard anywhere in
    the program claims the program (so a misplaced use gets this lane's
    located refusal instead of a generic downstream failure); only a flat
    body of rewarding guards + accept is [Route_reward]. Mirrors
    [Value_predicates.scan_program]. *)
let scan_program (program : P.v2_program) : scan =
  let rec first_reward_pred = function
    | [] -> None
    | P.V2_require (pred, span) :: rest ->
        if is_reward_predicate pred then Some span else first_reward_pred rest
    | P.V2_accept _ :: rest -> first_reward_pred rest
    | P.V2_case { arms; default; _ } :: rest -> (
        let in_body stmts = first_reward_pred stmts in
        let arm_hit =
          List.find_map (fun (arm : P.v2_case_arm) -> in_body arm.P.body) arms
        in
        (match arm_hit with
         | Some span -> Some span
         | None -> (
             match in_body default with
             | Some span -> Some span
             | None -> first_reward_pred rest)))
  in
  let anywhere = first_reward_pred program.P.body in
  match anywhere with
  | None -> No_reward_guards
  | Some _ -> (
      (* The program claims the rewarding route. Refuse anything but a
         flat guards-only body. *)
      let nested_hit =
        let rec walk = function
          | [] -> None
          | P.V2_case { arms; default; _ } :: rest -> (
              let in_stmts stmts = first_reward_pred stmts in
              let arm_hit =
                List.find_map
                  (fun (arm : P.v2_case_arm) -> in_stmts arm.P.body)
                  arms
              in
              (match arm_hit with
               | Some hit -> Some hit
               | None -> (
                   match in_stmts default with
                   | Some hit -> Some hit
                   | None -> walk rest)))
          | _ :: rest -> walk rest
        in
        walk program.P.body
      in
      match nested_hit with
      | Some span ->
          Refuse
            ( span,
              "rewarding boundary guards are flat-body require guards: this \
               use sits under case dispatch, which the rewarding route does \
               not wire (PASC-P5-E025); place the require at the program's \
               top level" )
      | None -> (
          let rec offending = function
            | [] -> None
            | P.V2_require (pred, _rspan) :: rest when is_reward_predicate pred
              ->
                offending rest
            | P.V2_require (pred, rspan) :: rest -> (
                (* Name the kind of leg that cannot compose, so the refusal
                   is actionable. *)
                let what =
                  match pred with
                  | P.V2_output_pays_asset_at_least _
                  | P.V2_asset_paid_to_at_least _
                  | P.V2_output_pays_lovelace_at_least _
                  | P.V2_mints_asset_at_least _
                  | P.V2_mints_asset_exactly _
                  | P.V2_spends_asset_at_least _ ->
                      "a value predicate"
                  | _ -> "a legacy predicate leg"
                in
                match offending rest with
                | Some other -> Some other
                | None -> Some (rspan, what))
            | P.V2_case { span = cspan; _ } :: _ ->
                Some (cspan, "a case dispatch")
            | P.V2_accept _ :: rest -> offending rest
          in
          match offending program.P.body with
          | Some (ospan, what) ->
              Refuse
                ( ospan,
                  Printf.sprintf
                    "%s cannot compose with rewarding boundary guards on \
                     this route: the guards lower as one pascard-side \
                     residual, so a program carries rewarding guards only \
                     (composition needs the backend fragment seam — the \
                     W1-recorded lane-ACL finding, S-C scope)" what )
          | None -> Route_reward))

(* ------------------------------------------------------------------ *)
(* Diagnostics                                                         *)
(* ------------------------------------------------------------------ *)

let error_outcome diagnostics : B.Compile.compile_outcome =
  { B.Compile.artifacts = None; diagnostics }

(** The effective purpose under the repo's source-wins convention (DEF-H-07)
    — shared with the V-P route. *)
let effective_purpose = Vp.effective_purpose

(** The rewarding boundary is Rewarding-only (the E013 family law, mirrored):
    a non-Rewarding effective purpose refuses located, so a rewarding guard
    never compiles into a residual its own runtime gate can never satisfy. *)
let purpose_diagnostics
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    (program : P.v2_program) : B.Diagnostic.t list =
  match effective_purpose ~purpose program with
  | Cabol_kernel.Script_context.Rewarding -> []
  | other ->
      [
        Vp.located_diagnostic ~code:"PASC-P5-E013" ~span:program.P.span
          ~message:
            (Printf.sprintf
               "rewarding boundary guards require purpose rewarding (the \
                effective purpose is %s)"
               (Cabol_kernel.Script_context.purpose_to_string other));
      ]

(** Every operand must be in the rewarding slots' closed set (see
    [bytes_operand_problem] / [int_operand_problem]). *)
let check_guard_operands (body : (P.v2_predicate * S.span) list) :
    B.Diagnostic.t list =
  List.concat_map
    (fun (pred, span) ->
      let bytes, ints = predicate_operands pred in
      List.filter_map (bytes_operand_problem span) bytes
      @ List.filter_map (int_operand_problem span) ints)
    body

(* ------------------------------------------------------------------ *)
(* The CPS walks                                                       *)
(* ------------------------------------------------------------------ *)

(** [k payload_bytes] — the Rewarding ScriptInfo's credential payload: the
    ScriptInfo must be Constr 2 with the credential at field 0, and the
    credential must be the PubKey (Constr 0) or Script (Constr 1) variant;
    its payload bytes are the reward credential. Wrong shapes reject.
    [fail_variant], when [Some t], runs [t] on the well-formed-but-wrong
    variant instead (leg-false routing for connectives). *)
let reward_cred_payload b ~context_var ~reject ?fail_variant
    (k : string -> C.term) : C.term
    =
  (* Lane 88 (B1): [fail_variant], when [Some t], runs [t] where the
     credential variant is outside {PubKey, Script} — the leg cannot
     hold, so it honors [or]/[not]/[if] like the signer leg. The
     ScriptContext envelope check keeps [reject]; so does the
     Rewarding tag check (ADDENDUM 6(3): the checked program carries
     the Rewarding cast, whose gate dominates the leg, so a
     non-Rewarding ScriptInfo is unreachable and rejects). *)
  let variant_mismatch =
    match fail_variant with None -> reject | Some t -> t
  in
  Vp.expect_constr b ~scrut:context_var
    ~tag:0 (* ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo] *)
    ~reject (fun c_fields ->
      Vp.proj_field b ~fields:c_fields ~index:2 (fun si_d ->
        Vp.expect_constr b ~scrut:si_d ~tag:P3.ScriptInfo.rewarding_tag
          (* Rewarding = Constr 2 [Credential] *)
          ~reject (fun si_fields ->
            Vp.proj_field b ~fields:si_fields
              ~index:P3.ScriptInfo.Rewarding.credential_idx (fun cred_d ->
                Vp.un_constr b ~scrut:cred_d (fun cred_tag cred_fields ->
                  let tag0_k = Vp.fresh b "rc0" in
                  let tag0 = Vp.fresh b "rc0v" in
                  let tag1_k = Vp.fresh b "rc1" in
                  let tag1 = Vp.fresh b "rc1v" in
                  let pay_k = Vp.fresh b "rcp" in
                  let payload = Vp.fresh b "rcpv" in
                  let payload_branch () =
                    Vp.proj_field b ~fields:cred_fields ~index:0 (fun cd ->
                      Vp.un_bytes b ~d:cd (fun cb ->
                        C.TContApp (pay_k, [ Vp.v b cb ])))
                  in
                  let eq0 =
                    C.TPrimApp
                      (C.PEq, [ Vp.v b cred_tag; Vp.i b 0 ], tag0_k)
                  in
                  let eq1 =
                    C.TPrimApp
                      (C.PEq, [ Vp.v b cred_tag; Vp.i b 1 ], tag1_k)
                  in
                  (* pay_k binds around the tag dispatch so both credential
                     variants can jump to it (the own-hash decode's
                     shape). *)
                  Vp.lc b pay_k [ payload ] (k payload)
                    (Vp.lc b tag1_k [ tag1 ]
                       (C.TIf
                          ( Vp.v b tag1,
                            payload_branch (),
                            Vp.lc b tag0_k [ tag0 ]
                              (C.TIf
                                 (Vp.v b tag0, payload_branch (), variant_mismatch))
                              eq0 ))
                       eq1))))))

(** [k tag payload_bytes] — the credential constructor with its variant tag
    exposed ([RewardCredIsPubKey] needs the tag, not just the payload). *)
let reward_cred_constr b ~context_var ~reject
    (k : string -> string -> C.term) : C.term =
  Vp.expect_constr b ~scrut:context_var ~tag:0 ~reject (fun c_fields ->
      Vp.proj_field b ~fields:c_fields ~index:2 (fun si_d ->
        Vp.expect_constr b ~scrut:si_d ~tag:P3.ScriptInfo.rewarding_tag
          ~reject (fun si_fields ->
            Vp.proj_field b ~fields:si_fields
              ~index:P3.ScriptInfo.Rewarding.credential_idx (fun cred_d ->
                Vp.un_constr b ~scrut:cred_d (fun cred_tag cred_fields ->
                  Vp.proj_field b ~fields:cred_fields ~index:0 (fun cd ->
                    Vp.un_bytes b ~d:cd (fun cb -> k cred_tag cb)))))))

(** [k tag payload_bytes] — the Rewarding ScriptInfo credential with its
    variant tag validated: only the ledger Credential variants (tag 0 or
    1) reach [k]; any other tag rejects (fail closed). The withdrawals
    probes need the tag (whole-credential match), not just the payload. *)
let reward_cred_tag_payload b ~context_var ~reject
    (k : string -> string -> C.term) : C.term =
  reward_cred_constr b ~context_var ~reject (fun cred_tag payload ->
      let tag0_k = Vp.fresh b "rct0" in
      let tag0 = Vp.fresh b "rct0v" in
      let tag1_k = Vp.fresh b "rct1" in
      let tag1 = Vp.fresh b "rct1v" in
      let eq0 = C.TPrimApp (C.PEq, [ Vp.v b cred_tag; Vp.i b 0 ], tag0_k) in
      let eq1 = C.TPrimApp (C.PEq, [ Vp.v b cred_tag; Vp.i b 1 ], tag1_k) in
      Vp.lc b tag1_k [ tag1 ]
        (C.TIf
           ( Vp.v b tag1,
             k cred_tag payload,
             Vp.lc b tag0_k [ tag0 ]
               (C.TIf (Vp.v b tag0, k cred_tag payload, reject))
               eq0 ))
        eq1)

(** The withdrawals-map entry-key match. [key_d] is a V3 Credential Data:
    Constr 0 [B] (PubKey) | Constr 1 [B] (Script) — the tag and the payload
    bytes compare as a whole against the rewarded credential: [cred_tag]
    is the Rewarding ScriptInfo credential's variant (the tag check) and
    [cred_val] is the operand bytes (a
    literal/const, or the rewarded payload for [Ctx.RewardCred] — which
    collapses to full credential equality). [matched] runs when both
    compare equal; [unmatched] continues the walk. A key tag outside
    {0, 1} rejects; a non-bytes payload faults the builtin (fail closed
    either way). *)
let credential_key_match b ~key_d ~cred_tag ~cred_val ~reject ~matched
    ~unmatched : C.term =
  let check_payload key_tag key_fields =
    Vp.proj_field b ~fields:key_fields ~index:0 (fun cd ->
        Vp.un_bytes b ~d:cd (fun cb ->
            let tag_k = Vp.fresh b "wct" in
            let tag_eq = Vp.fresh b "wctv" in
            let pay_k = Vp.fresh b "wcp" in
            let pay_eq = Vp.fresh b "wcpv" in
            Vp.lc b tag_k [ tag_eq ]
              (C.TIf
                 ( Vp.v b tag_eq,
                   Vp.lc b pay_k [ pay_eq ]
                     (C.TIf (Vp.v b pay_eq, matched (), unmatched ()))
                     (C.TPrimApp
                        (C.PEqualsByteString, [ Vp.v b cb; cred_val ], pay_k)),
                   unmatched () ))
              (C.TPrimApp (C.PEq, [ Vp.v b key_tag; Vp.v b cred_tag ], tag_k))))
  in
  Vp.un_constr b ~scrut:key_d (fun key_tag key_fields ->
      let tag0_k = Vp.fresh b "wck0" in
      let tag0 = Vp.fresh b "wck0v" in
      let tag1_k = Vp.fresh b "wck1" in
      let tag1 = Vp.fresh b "wck1v" in
      let eq0 = C.TPrimApp (C.PEq, [ Vp.v b key_tag; Vp.i b 0 ], tag0_k) in
      let eq1 = C.TPrimApp (C.PEq, [ Vp.v b key_tag; Vp.i b 1 ], tag1_k) in
      let tag0_dispatch =
        C.TLetCont
          ( tag0_k,
            [ tag0 ],
            C.TIf (Vp.v b tag0, check_payload key_tag key_fields, reject),
            eq0 )
      in
      C.TLetCont
        ( tag1_k,
          [ tag1 ],
          C.TIf (Vp.v b tag1, check_payload key_tag key_fields, tag0_dispatch),
          eq1 ))

(** Presence walk over TxInfo.wdrl (field 6, a flat [Map Credential
    Lovelace]): accept iff some entry's whole credential matches ([cred_tag]
    is the rewarded variant's bound variable, [cred_val] the operand bytes);
    a duplicate matching entry rejects (the value-lane duplicate law).
    A walk that exhausts the map with no match runs [leg_false] (the B1
    verdict site); malformed shapes stay located rejects. *)
let withdraws_from_core b ~context_var ~cred_tag ~cred_val ~reject ~leg_false
    ~success : C.term =
  Vp.txinfo_fields b ~context_var ~reject (fun ti_fields ->
    Vp.proj_field b ~fields:ti_fields ~index:P3.TxInfo.wdrl (fun wdrl_d ->
      let umap_k = Vp.fresh b "wum" in
      let map_list = Vp.fresh b "wm" in
      let params = [ Vp.fresh b "wxs"; Vp.fresh b "wfd" ] in
      let xs = List.nth params 0 in
      let found = List.nth params 1 in
      let build_loop ~self =
        let null_k = Vp.fresh b "wnl" in
        let is_nil = Vp.fresh b "wn" in
        let head_k = Vp.fresh b "wh" in
        let entry = Vp.fresh b "we" in
        let tail_k = Vp.fresh b "wt" in
        let rest = Vp.fresh b "wr" in
        let fst_k = Vp.fresh b "wf" in
        let key_d = Vp.fresh b "wk" in
        let self_call rest' found' =
          C.TApp (C.TVar self, [ Vp.v b rest'; found' ])
        in
        let head_case =
          Vp.lc b head_k [ entry ]
            (Vp.lc b tail_k [ rest ]
               (Vp.lc b fst_k [ key_d ]
                  (credential_key_match b ~key_d ~cred_tag ~cred_val
                     ~reject
                     ~matched:(fun () ->
                       C.TIf (Vp.v b found, reject, self_call rest (Vp.bool b true)))
                     ~unmatched:(fun () -> self_call rest (Vp.v b found)))
                  (C.TPrimApp (C.PFstPair, [ Vp.v b entry ], fst_k)))
               (C.TPrimApp (C.PTailList, [ Vp.v b xs ], tail_k)))
            (C.TPrimApp (C.PHeadList, [ Vp.v b xs ], head_k))
        in
        Vp.lc b null_k [ is_nil ]
          (C.TIf (Vp.v b is_nil,
             C.TIf (Vp.v b found, success, leg_false),
             head_case))
          (C.TPrimApp (C.PNullList, [ Vp.v b xs ], null_k))
      in
      let found0 = Vp.fresh b "wf0" in
      let loop =
        Vp.fix_term b ~params ~args:[ map_list; found0 ]
          ~body:(fun ~self -> build_loop ~self)
      in
      C.TLet (found0, Vp.bool b false,
        Vp.lc b umap_k [ map_list ] loop
          (C.TPrimApp (C.PUnMapData, [ Vp.v b wdrl_d ], umap_k)))))

(** Quantity walk over TxInfo.wdrl: the matched entry's lovelace must be at
    least [bound]. A duplicate matching entry rejects; a missing entry is
    quantity 0, so the at-least check fails for any non-negative bound
    (the check pass has already refused negative literals). A missing
    entry or a below-bound quantity runs [leg_false] (the B1 verdict
    site); malformed shapes stay located rejects. *)
let withdraws_at_least_core b ~context_var ~cred_tag ~cred_val
    ~(bound : Vp.int_term) ~reject ~leg_false ~success : C.term =
  Vp.txinfo_fields b ~context_var ~reject (fun ti_fields ->
    Vp.proj_field b ~fields:ti_fields ~index:P3.TxInfo.wdrl (fun wdrl_d ->
      let umap_k = Vp.fresh b "wum" in
      let map_list = Vp.fresh b "wm" in
      let params = [ Vp.fresh b "wxs"; Vp.fresh b "wfd"; Vp.fresh b "wac" ] in
      let xs = List.nth params 0 in
      let found = List.nth params 1 in
      let acc = List.nth params 2 in
      let build_loop ~self =
        let null_k = Vp.fresh b "wnl" in
        let is_nil = Vp.fresh b "wn" in
        let head_k = Vp.fresh b "wh" in
        let entry = Vp.fresh b "we" in
        let tail_k = Vp.fresh b "wt" in
        let rest = Vp.fresh b "wr" in
        let fst_k = Vp.fresh b "wf" in
        let key_d = Vp.fresh b "wk" in
        let snd_k = Vp.fresh b "wv" in
        let val_d = Vp.fresh b "wvd" in
        let self_call rest' found' acc' =
          C.TApp (C.TVar self, [ Vp.v b rest'; found'; acc' ])
        in
        let head_case =
          Vp.lc b head_k [ entry ]
            (Vp.lc b tail_k [ rest ]
               (Vp.lc b fst_k [ key_d ]
                  (Vp.lc b snd_k [ val_d ]
                     (credential_key_match b ~key_d ~cred_tag ~cred_val
                        ~reject
                        ~matched:(fun () ->
                          C.TIf (Vp.v b found, reject,
                            Vp.un_int b ~d:val_d (fun q ->
                              self_call rest (Vp.bool b true) (Vp.v b q))))
                        ~unmatched:(fun () ->
                          self_call rest (Vp.v b found) (Vp.v b acc)))
                     (C.TPrimApp (C.PSndPair, [ Vp.v b entry ], snd_k)))
                  (C.TPrimApp (C.PFstPair, [ Vp.v b entry ], fst_k)))
               (C.TPrimApp (C.PTailList, [ Vp.v b xs ], tail_k)))
            (C.TPrimApp (C.PHeadList, [ Vp.v b xs ], head_k))
        in
        Vp.lc b null_k [ is_nil ]
          (C.TIf (Vp.v b is_nil,
             C.TIf (Vp.v b found,
               Vp.at_least b ~bound ~have:acc (fun ok ->
                 C.TIf (Vp.v b ok, success, leg_false)),
               leg_false),
             head_case))
          (C.TPrimApp (C.PNullList, [ Vp.v b xs ], null_k))
      in
      let found0 = Vp.fresh b "wf0" in
      let acc0 = Vp.fresh b "wa0" in
      let loop =
        Vp.fix_term b ~params ~args:[ map_list; found0; acc0 ]
          ~body:(fun ~self -> build_loop ~self)
      in
      C.TLet (found0, Vp.bool b false,
        C.TLet (acc0, Vp.i b 0,
          Vp.lc b umap_k [ map_list ] loop
            (C.TPrimApp (C.PUnMapData, [ Vp.v b wdrl_d ], umap_k))))))

(* ------------------------------------------------------------------ *)
(* Legs                                                                *)
(* ------------------------------------------------------------------ *)

type operands = {
  bytes_vars : (string * string) list;
  int_vars : (string * string) list;
  own : string option;
  (* XR: the prologue-decoded RewardCred payload binder, when the program
     uses the [Ctx.RewardCred] operand anywhere. *)
  cred : string option;
  (* XR wdrl fix: the prologue-decoded RewardCred variant-tag binder, when
     the program carries a withdrawals guard (the whole-credential match
     needs the rewarded variant, whatever the operand kind). *)
  cred_tag : string option;
}

let unsupported_reward_cred : string =
  "the reward-credential operand has no decoded binder (internal: the \
   rewarding scan and the leg builder disagree)"

(** The rewarding bytes slots: [Bytes_lit] and the prologue binder; a datum
    field cannot occur here (the check pass refuses it first), so the
    remaining shapes are scan/builder disagreements or the recorded
    unsupported reads — all Error. *)
let reward_bytes_operand ~operands (op : P.bytes_operand) :
    (Vp.bytes_term, string) result =
  match op with
  | P.Bytes_lit (value, _) -> Ok (Vp.B_lit value)
  | P.Bytes_reward_cred _ -> (
      match operands.cred with
      | Some var -> Ok (Vp.B_var var)
      | None -> Error unsupported_reward_cred)
  | P.Bytes_datum field ->
      Error (Printf.sprintf "datum field %S was not decoded" field)
  | other -> (
      (* Delegate the remaining shapes to the V-P lookup, whose refusal
         messages are the recorded posture. *)
      match
        Vp.bytes_operand_term
          ~bytes_vars:operands.bytes_vars
          ~own:operands.own other
      with
      | Ok term -> Ok term
      | Error message -> Error message)

exception Leg_error of B.Diagnostic.t

let pretty_guard_name = function
  | P.V2_reward_cred_is _ -> "RewardCredIs"
  | P.V2_reward_cred_is_pub_key _ -> "RewardCredIsPubKey"
  | P.V2_withdraws_from _ -> "WithdrawsFrom"
  | P.V2_withdraws_at_least _ -> "WithdrawsAtLeast"
  | other -> Vp.pretty_predicate_name other

(** One guard: CPS for the leg, prepended [TLocated] at the guard's span so
    the source map names the require. *)
let guard_leg b ~context_var ~(operands : operands) ~span
    ~(pred : P.v2_predicate) ~success : (C.term, B.Diagnostic.t) result =
  let located term = Ok (C.TLocated (Vp.loc_of_span span, term)) in
  match pred with
  | P.V2_reward_cred_is { expected; _ } -> (
      let reject =
        Vp.reject_t b
          "pascard-rewarding: the reward credential does not match the \
           required credential (or the rewarding ScriptInfo is malformed)"
      in
      match reward_bytes_operand ~operands expected with
      | Error message ->
          Error (Vp.located_diagnostic ~code:placement_code ~span ~message)
      | Ok expected_term ->
          located
            (reward_cred_payload b ~context_var ~reject (fun payload ->
                 Vp.equals_bytes_term b ~left:payload
                   ~right_term:(Vp.bytes_term_of b expected_term)
                   (fun eq -> C.TIf (Vp.v b eq, success, reject)))))
  | P.V2_reward_cred_is_pub_key _ ->
      let reject =
        Vp.reject_t b
          "pascard-rewarding: the reward credential is not a stake key (a \
           PubKey credential is required; a Script credential, or a \
           malformed credential shape, rejects)"
      in
      located
        (reward_cred_constr b ~context_var ~reject (fun cred_tag _payload ->
             let eq_k = Vp.fresh b "rcpk" in
             let eq = Vp.fresh b "rcpkv" in
             Vp.lc b eq_k [ eq ]
               (C.TIf (Vp.v b eq, success, reject))
               (C.TPrimApp (C.PEq, [ Vp.v b cred_tag; Vp.i b 0 ], eq_k))))
  | P.V2_withdraws_from { cred; _ } -> (
      let reject =
        Vp.reject_t b
          "pascard-rewarding: the transaction does not withdraw from the \
           required stake credential (or the withdrawals map is malformed)"
      in
      match reward_bytes_operand ~operands cred with
      | Error message ->
          Error (Vp.located_diagnostic ~code:placement_code ~span ~message)
      | Ok cred_term -> (
          match operands.cred_tag with
          | None ->
              Error
                (Vp.located_diagnostic ~code:placement_code ~span
                   ~message:
                     "the withdrawals guard has no decoded reward variant \
                      (internal: the scan and the leg builder disagree)")
          | Some cred_tag ->
              let cred_val =
                match cred_term with
                | Vp.B_lit value -> Vp.byts b value
                | Vp.B_var var -> Vp.v b var
              in
              located
                (withdraws_from_core b ~context_var ~cred_tag ~cred_val
                   ~reject ~leg_false:reject ~success)))
  | P.V2_withdraws_at_least { cred; minimum; _ } -> (
      let reject =
        Vp.reject_t b
          "pascard-rewarding: the withdrawal from the required stake \
           credential is below the minimum (or the withdrawals map is \
           malformed, or the credential does not appear)"
      in
      match reward_bytes_operand ~operands cred with
      | Error message ->
          Error (Vp.located_diagnostic ~code:placement_code ~span ~message)
      | Ok cred_term -> (
          match operands.cred_tag with
          | None ->
              Error
                (Vp.located_diagnostic ~code:placement_code ~span
                   ~message:
                     "the withdrawals guard has no decoded reward variant \
                      (internal: the scan and the leg builder disagree)")
          | Some cred_tag ->
              let cred_val =
                match cred_term with
                | Vp.B_lit value -> Vp.byts b value
                | Vp.B_var var -> Vp.v b var
              in
              (* M-P posture: materialize the bound in CPS before the walk (a
                 literal binds immediately). *)
              located
                (Vp.int_operand_value b ~span
                   ~operands:{ Vp.bytes_vars = operands.bytes_vars;
                               int_vars = operands.int_vars;
                               own = operands.own }
                   minimum (fun bound_term ->
                     withdraws_at_least_core b ~context_var ~cred_tag ~cred_val
                       ~bound:bound_term ~reject ~leg_false:reject ~success))))
  | other ->
      Error
        (Vp.located_diagnostic ~code:placement_code ~span
           ~message:
             (Printf.sprintf
                "%s is not a rewarding boundary guard (internal: the scan \
                 and the leg builder disagree over %s)"
                placement_code (pretty_guard_name other)))

(* ------------------------------------------------------------------ *)
(* Program assembly                                                    *)
(* ------------------------------------------------------------------ *)

(** [Ok body] — the flat guard body as CPS, or the located refusal list. *)
let build_body (b : Vp.builder) ~(program : P.v2_program) :
    (C.term, B.Diagnostic.t list) result =
  let guards =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_reward_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  match program.P.parameters with
  | [] ->
      Error
        [
          Vp.located_diagnostic ~code:placement_code ~span:program.P.span
            ~message:
              "the rewarding route needs the ScriptContext parameter";
        ]
  | context_binding :: _ ->
      let context_var = context_binding.P.spelling in
      let cred_needed =
        List.exists (fun (pred, _) -> uses_reward_cred pred) guards
      in
      let wdrl_needed =
        List.exists
          (fun (pred, _) ->
            match pred with
            | P.V2_withdraws_from _ | P.V2_withdraws_at_least _ -> true
            | _ -> false)
          guards
      in
      let rec chain operands = function
        | [] -> Cps_builder.halt b.sp (Vp.unit_t b)
        | (pred, span) :: rest -> (
            let success = chain operands rest in
            match
              guard_leg b ~context_var ~operands ~span ~pred ~success
            with
            | Ok term -> term
            | Error diagnostic -> raise (Leg_error diagnostic))
      in
      let finish ~cred ~cred_tag =
        chain
          { bytes_vars = []; int_vars = []; own = None; cred; cred_tag }
          guards
      in
      let term =
        if wdrl_needed then
          (* The whole-credential withdrawals match needs the rewarded
             variant as well as the payload — whatever the operand kind. *)
          reward_cred_tag_payload b ~context_var
            ~reject:
              (Vp.reject_t b
                 "pascard-rewarding: the rewarding context did not resolve \
                  to a stake credential payload")
            (fun tag payload -> finish ~cred:(Some payload) ~cred_tag:(Some tag))
        else if cred_needed then
          reward_cred_payload b ~context_var
            ~reject:
              (Vp.reject_t b
                 "pascard-rewarding: the rewarding context did not resolve \
                  to a stake credential payload")
            (fun cred -> finish ~cred:(Some cred) ~cred_tag:None)
        else finish ~cred:None ~cred_tag:None
      in
      (try Ok term with Leg_error d -> Error [ d ])

(** Compile the rewarding route: placement + purpose + operand checks, then
    CPS assembly, the S-02 purpose gate (Rewarding shape), and
    [compile_from_cps] under the canonical residual mode. Mirrors
    [Value_predicates.compile_program]. *)
let compile_program_with ?requested_optimization ?config
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    ~(filename : string) ?output_file ~source (program : P.v2_program) :
    B.Compile.compile_outcome =
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let purpose_checks = purpose_diagnostics ~purpose program in
  let placement =
    match scan_program program with
    | Route_reward | No_reward_guards -> []
    | Refuse (span, message) ->
        [
          Vp.located_diagnostic ~code:placement_code ~span ~message;
        ]
  in
  let guards =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_reward_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  let operand_checks = check_guard_operands guards in
  match (purpose_checks, placement, operand_checks) with
  | [], [], [] -> (
      let b = Vp.make_builder ~filename in
      match build_body b ~program with
      | Error diagnostics -> error_outcome diagnostics
      | Ok body ->
          let context_var =
            match program.P.parameters with
            | binding :: _ -> binding.P.spelling
            | [] -> "ctx"
          in
          let cps =
            Cps_builder.program
              ~name:program.P.name
              ~params:[ context_var ]
              ~body:
                (C.TLocated (Vp.loc_of_span program.P.span, body))
              ()
          in
          let gated =
            B.Purpose_gate.gate_program
              ~reject:
                "pascard-rewarding: the ScriptContext purpose does not \
                 match the declared Rewarding gate"
              ~purpose:
                (B.Purpose_gate.of_kernel_purpose
                   Cabol_kernel.Script_context.Rewarding)
              cps
          in
          let base =
            Option.value config ~default:(B.Backend_config.default ())
          in
          let config =
            {
              base with
              language_id;
              language_version;
              pretty = true;
              emit_source_map = true;
              residual_mode = Some B.Backend_artifacts.Residual;
            }
          in
          let input : B.Backend_input.t =
            {
              B.Backend_input.program = gated;
              source_files = [ { path = filename; content = Some source } ];
              field_strategy = B.Backend_input.No_fields;
              language_id;
              language_version;
              purpose = Some Cabol_kernel.Script_context.Rewarding;
              source_map_locs =
                Some
                  {
                    Backend_input.loc_map = [];
                    use_locs = [];
                    use_site_names = [];
                    output_file;
                  };
            }
          in
          B.Compile.compile_from_cps ?requested_optimization config input)
  | purpose, placement, operands ->
      error_outcome (purpose @ placement @ operands)

(** Check admission without building artifacts. *)
let compile_program ?config ~purpose ~filename ?output_file ~source __p1 =
  compile_program_with ?config ~purpose ~filename ?output_file ~source __p1

let check_program ~(purpose : Cabol_kernel.Script_context.purpose option)
    ~(filename : string) ?output_file ~source (program : P.v2_program) :
    B.Diagnostic.t list =
  let _ = filename and _ = output_file and _ = source in
  let purpose_checks = purpose_diagnostics ~purpose program in
  let placement =
    match scan_program program with
    | Route_reward | No_reward_guards -> []
    | Refuse (span, message) ->
        [
          Vp.located_diagnostic ~code:placement_code ~span ~message;
        ]
  in
  let guards =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_reward_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  let operand_checks = check_guard_operands guards in
  purpose_checks @ placement @ operand_checks
