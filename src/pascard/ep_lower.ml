(* EP-PASCARD — lowering: checked locked program to CPS (M4).

   Assembly order follows the source: the context shape, the purpose
   gate (a named/locked cast only — R2 has none), the payload checks,
   the datum cast (the present case decodes the record, the absent
   case and malformed data reject distinctly), the transaction shape,
   then the policy (requires over boolean expressions, if/else,
   accept/reject). R1 ignores its argument. Every tag, arity and
   index arrives from the unit ([Ep_schema]); every reject is a
   located [TError]; the backend's derived-locations path turns the
   spans into the source map. (The backend drops TError text at
   codegen, so the messages below are observable on the CPS, not
   through evaluation.) *)

module C = Cabol_cps.Cps_ast
module B = Cabol_backend
module D = Ep_decode
module U = Ep_units
module Chk = Ep_check
module Frag = Cabol_backend.Residual_sc_fragment

let compare_terms b ~op ~left_term ~right_term ~reject next =
  let ck = D.fresh b "cmp" in
  let cv = D.fresh b "cmpv" in
  let prim, l, r, negate =
    match op with
    | Chk.Cmp_eq -> (C.PEq, left_term, right_term, false)
    | Chk.Cmp_ne -> (C.PEq, left_term, right_term, true)
    | Chk.Cmp_lt -> (C.PLt, left_term, right_term, false)
    | Chk.Cmp_le -> (C.PLte, left_term, right_term, false)
    | Chk.Cmp_gt -> (C.PLt, right_term, left_term, false)
    | Chk.Cmp_ge -> (C.PLte, right_term, left_term, false)
  in
  C.TLetCont
    ( ck,
      [ cv ],
      (if negate then C.TIf (D.v b cv, reject, next)
       else C.TIf (D.v b cv, next, reject)),
      C.TPrimApp (prim, [ l; r ], ck) )

let compare_vars b ~op ~left ~right ~reject next =
  compare_terms b ~op ~left_term:(D.v b left) ~right_term:(D.v b right)
    ~reject next

(* Capability 2: byte-string equality over PEqualsByteString — the same
   prim the older route's Message walk uses. The checker admits only
   '=' and '<>' here; anything else is a checker bug (fail fast). *)
let compare_bytes_vars b ~op ~left ~right ~reject next =
  let ck = D.fresh b "bec" and cv = D.fresh b "bev" in
  let branch =
    match op with
    | Chk.Cmp_eq -> C.TIf (D.v b cv, next, reject)
    | Chk.Cmp_ne -> C.TIf (D.v b cv, reject, next)
    | _ -> failwith "ep_lower: ordering comparison on byte strings"
  in
  C.TLetCont
    ( ck,
      [ cv ],
      branch,
      C.TPrimApp (C.PEqualsByteString, [ D.v b left; D.v b right ], ck) )

let lower ?(policy = Cabol_common.Check_policy.all_on) ~filename
    (c : Chk.checked) : C.program =
  let b = D.make_builder_with ~policy ~filename in
  let located (at : Ep_syntax.span) term =
    C.TLocated (Ep_syntax.to_ast_loc at, term)
  in
  let rej at msg = located at (D.reject_t b msg) in
  let r1_body =
    located c.ctx_at (B.Cps_builder.halt b.sp (D.unit_t b))
  in
  if c.r1 then B.Cps_builder.program ~name:c.name ~params:[ c.ctx_var ] ~body:r1_body ()
  else
    let schema =
      match c.schema with
      | Some schema -> schema
      | None -> failwith "ep_lower: context schema missing"
    in
    (* One decoded variable per read script parameter (PAS-26). The
       entry decode binds it before the context is inspected. *)
    let param_vars =
      List.filter_map
        (fun (p : Chk.checked_param) ->
          if p.cp_used then Some (p.cp_name, D.fresh b "epp") else None)
        c.script_params
    in
    let param_var name =
      match List.assoc_opt name param_vars with
      | Some v -> v
      | None -> failwith "ep_lower: script parameter read but not decoded"
    in
    let datum_fields_var = D.fresh b "epdf" in
    let ti_fields_var = D.fresh b "eptf" in
    (* Proven-tail reuse: [with_txinfo_stage] length-proves the TxInfo
       fields and [with_datum_stage] the datum fields before the policy
       runs. The legs below read those lists through holder aliases
       (bound inside the proof, read by [D.proj_field_held]) instead of
       re-walking tails off the head; every null/tag/length check stays.
       Index 0 needs no tail, so only positive in-range indices get
       holders. *)
    let rec scan_operand datum = function
      | Chk.O_datum { index; _ } -> index :: datum
      | Chk.O_arith { lhs; rhs; _ } ->
          (* Twin 15 (lane 88 r10): arithmetic leaves join the holder
             scan exactly like any other datum operand. *)
          scan_operand (scan_operand datum lhs) rhs
      | Chk.O_param _ | Chk.O_const_bytes _ | Chk.O_const_int _ | Chk.O_lit _
      | Chk.O_redeemer | Chk.O_redeemer_field _ | Chk.O_redeemer_tag
      | Chk.O_bytes_lit _
      | Chk.O_output_datum _ | Chk.O_output_datum_tag _ ->
          (* Output-datum and redeemer reads walk inline from the
             context per use (like the value walk projects outputs
             itself); no holder operands. *)
          datum
    and scan_quantity_bound datum = function
      | Chk.Quantity_lit _ -> datum
      | Chk.Quantity_arith operand -> scan_operand datum operand
    and scan_bool (ti, datum) = function
      | Chk.E_signed_by { signer; sigs_field; _ } ->
          (sigs_field :: ti, scan_operand datum signer)
      | Chk.E_starts_after { deadline; range_field; _ } ->
          (range_field :: ti, scan_operand datum deadline)
      | Chk.E_paid { beneficiary; minimum; _ } ->
          (* The value walk projects outputs itself from the context;
             only datum-backed operands join the holder scan. *)
          (ti, scan_operand (scan_operand datum beneficiary) minimum)
      | Chk.E_mints_one _ | Chk.E_authority _ ->
          (* The mint walks project mint/inputs themselves from the
             context like the value walk projects outputs: no holder
             operands. *)
          (ti, datum)
      | Chk.E_mints_asset_at_least { symbol; token; bound; _ } ->
          (* The asset-mint walk projects the mint Value itself from
             the context; only datum-backed symbol/token operands join
             the holder scan (a literal bound joins nothing; a dynamic
             arithmetic bound scans its leaves). *)
          ( ti,
            scan_quantity_bound
              (scan_operand (scan_operand datum symbol) token)
              bound )
      | Chk.E_mints_asset_exactly { symbol; token; quantity; _ } ->
          (* The exact read shares the at-least walk and scans; a
             literal quantity joins nothing, a dynamic one scans. *)
          ( ti,
            scan_quantity_bound
              (scan_operand (scan_operand datum symbol) token)
              quantity )
      | Chk.E_spends_asset_at_least { symbol; token; bound; _ } ->
          (* The input-side walk projects the inputs list itself from
             the context; only datum-backed symbol/token operands join
             the holder scan (a literal bound joins nothing). *)
          ( ti,
            scan_quantity_bound
              (scan_operand (scan_operand datum symbol) token)
              bound )
      | Chk.E_output_pays_asset { party; symbol; token; bound; _ } ->
          (* The per-output existence walk projects the outputs list
             itself from the context; datum-backed party/symbol/token
             operands join the holder scan (a literal bound joins
             nothing). *)
          ( ti,
            scan_quantity_bound
              (scan_operand
                 (scan_operand (scan_operand datum party) symbol)
                 token)
              bound )
      | Chk.E_asset_paid { party; symbol; token; bound; _ } ->
          (* The every-output sum walk projects the outputs list itself
             from the context; datum-backed party/symbol/token operands
             join the holder scan (a literal bound joins nothing). *)
          ( ti,
            scan_quantity_bound
              (scan_operand
                 (scan_operand (scan_operand datum party) symbol)
                 token)
              bound )
      | Chk.E_own_hash { expected; _ } ->
          (* The own-credential walk resolves the ScriptInfo reference
             against the inputs list itself from the context; only a
             datum-backed expected credential joins the holder scan. *)
          (ti, scan_operand datum expected)
      | Chk.E_withdraws_from { cred; _ } | Chk.E_withdraws_at_least { cred; _ }
        ->
          (* The withdrawals walks project the withdrawals map itself
             from the context; the credential joins the holder scan
             defensively (the checker refuses datum credentials on the
             rewarding route, and the minimum is a compile-time
             literal). *)
          (ti, scan_operand datum cred)
      | Chk.E_ends_before { bound; _ } | Chk.E_ends_at_or_before { bound; _ }
        ->
          (* The upper-bound fence walks project the validity range
             itself from the context; a literal bound joins no holder
             scan, while a datum-backed bound joins the datum scan
             (the datum field decodes through the holder like any
             other datum operand). *)
          let datum =
            match bound with
            | Chk.Fence_lit _ -> datum
            | Chk.Fence_datum operand -> scan_operand datum operand
          in
          (ti, datum)
      | Chk.E_output_pays_lovelace { party; bound; _ } ->
          (* The lovelace existence walk projects the outputs list
             itself from the context; only a datum-backed paid party
             joins the holder scan (a literal minimum joins nothing; a
             dynamic arithmetic minimum scans its leaves). *)
          (ti, scan_quantity_bound (scan_operand datum party) bound)
      | Chk.E_cert_kind_is _ | Chk.E_voter_kind_is _
      | Chk.E_proposal_action_is _ ->
          (* The kind-match walks project only the ScriptInfo subject
             itself from the context (the tag is a compile-time
             literal), so no operand joins the holder scan. *)
          (ti, datum)
      | Chk.E_cert_cred_is { cred; _ } | Chk.E_voter_cred_is { cred; _ } ->
          (* The governing-key walks project the ScriptInfo subject
             itself from the context; only a datum-backed expected key
             joins the holder scan (the checker refuses datum keys on
             the governance route). *)
          (ti, scan_operand datum cred)
      | Chk.E_proposal_deposit_at_least _ ->
          (* The deposit walk projects the Proposing ScriptInfo
             procedure itself from the context (the minimum is a
             compile-time literal), so no operand joins the holder
             scan. *)
          (ti, datum)
      | Chk.E_threshold_count _ ->
          (* The threshold-count walk projects the signatories itself
             from the context like the mint walks; bound, threshold
             and keys are compile-time consts, so nothing joins the
             holder scans. *)
          (ti, datum)
      | Chk.E_sha { digest; _ } ->
          (* The sha256 walk projects the redeemer itself from the
             context; only a datum-backed digest joins the holder
             scan. *)
          (ti, scan_operand datum digest)
      | Chk.E_sha256_of { preimage; digest; _ } ->
          (* The explicit-preimage sha256 walk takes both the hashed
             value and the digest as operands; each datum-backed side
             joins the holder scan. *)
          (ti, scan_operand (scan_operand datum preimage) digest)
      | Chk.E_reward_cred_is _ ->
          (* The reward-credential walk projects the ScriptInfo
             credential itself from the context; the expected
             credential is a const or literal, so no operand joins
             the holder scan. *)
          (ti, datum)
      | Chk.E_and { left; right; _ } | Chk.E_or { left; right; _ } ->
          scan_bool (scan_bool (ti, datum) left) right
      | Chk.E_not { inner; _ } -> scan_bool (ti, datum) inner
      | Chk.E_cmp { left; right; _ } ->
          (ti, scan_operand (scan_operand datum left) right)
    and scan_stmt acc = function
      | Chk.P_require { cond; _ } -> scan_bool acc cond
      | Chk.P_if { cond; then_p; else_p; _ } ->
          let acc = scan_bool acc cond in
          let acc = scan_stmt acc then_p in
          (match else_p with None -> acc | Some s -> scan_stmt acc s)
      | Chk.P_case { arms; _ } ->
          List.fold_left
            (fun acc (arm : Chk.case_arm) ->
              List.fold_left scan_stmt acc arm.arm_body)
            acc arms
      | Chk.P_accept _ | Chk.P_reject _ -> acc
    in
    let ti_wants_raw, datum_wants_raw =
      List.fold_left scan_stmt ([], []) c.policy
    in
    let holders_for wants arity stem =
      List.map
        (fun i -> (i, D.fresh b stem))
        (List.sort_uniq compare
           (List.filter (fun i -> i >= 1 && i <= arity) wants))
    in
    (* Holders only when Ledger_context is on: without the TxInfo
       length proof the legs must keep their original per-leg
       [proj_field] walks, so no eager walk runs before the policy.
       Lane 57: txinfo-arity off drops the proof the same way, so the
       holders go with it (otherwise the legs would reference aliases
       the raw projection never binds). *)
    let ti_holders =
      if
        D.class_on b Cabol_common.Check_policy.Ledger_context
        && D.class_on b Cabol_common.Check_policy.Txinfo_arity
      then holders_for ti_wants_raw schema.Ep_schema.tx_arity "eptt"
      else []
    in
    let datum_holders =
      holders_for datum_wants_raw
        (match c.datum with
        | None -> 0
        | Some datum -> List.length datum.Chk.layout)
        "epdt"
    in
    (* Capability 8: read one output-datum field inline from the
       context and hand its Data to [k]. The declared record pins
       the constr tag and exact field count (like the spending datum
       cast); a missing, hash-only or misshapen datum fails closed.
       Output indices are compile-time (the older route admits only
       literals there), unrolled into the walk like the older route
       unrolls them. *)
    let rec with_output_datum ~output ~index ~arity ~tag ~at
        (k : string -> C.term) : C.term =
      let _ = at in
      D.with_output_datum_fields b ~ctx_var:c.ctx_var ~output ~tag ~arity
        ~reject_missing:
          (rej at
             (Printf.sprintf "pascard locked: output %d has no inline datum"
                output))
        ~reject_shape:
          (rej at
             (Printf.sprintf
                "pascard locked: malformed output %d datum (want Constr %d \
                 with %d fields)"
                output tag arity))
        (fun datum_fields ->
          D.proj_field b ~fields:datum_fields ~index (fun d -> k d))
    (* Capability 8 Tag twin (lane 88 r10): read output [output]'s
       inline datum Constr tag inline from the context and hand it to
       [k] as an integer (the tag half of unConstrData is already an
       integer in the CPS term language, so no decode follows — the
       older route's Tag read likewise feeds the tag straight into
       the leg). *)
    and with_output_datum_tag ~output ~arity ~at (k : string -> C.term) :
        C.term =
      let _ = at in
      D.with_output_datum_tag b ~ctx_var:c.ctx_var ~output ~arity
        ~reject_missing:
          (rej at
             (Printf.sprintf "pascard locked: output %d has no inline datum"
                output))
        ~reject_shape:
          (rej at
             (Printf.sprintf
                "pascard locked: malformed output %d datum (want Constr \
                 with %d fields)"
                output arity))
        k
    (* Decode one int operand to a variable. Bytes operands here are a
       checker bug (fail fast). *)
    (* Capability 10: read one redeemer-constructor field inline from
       the context and hand its Data to [k]. The dispatch gate pins
       the arm's exact tag and arity (like the older R-P route's
       exact-list gate), so the read is in-range by construction; a
       non-Constr redeemer or a wrongly-typed payload faults the
       builtin fail-closed. *)
    and with_redeemer_field ~index ~at (k : string -> C.term) : C.term =
      let _ = at in
      D.un_constr b ~scrut:c.ctx_var (fun _ctx_tag ctx_fields ->
          D.proj_field b ~fields:ctx_fields ~index:schema.Ep_schema.re_field
            (fun redeemer_d ->
              D.un_constr b ~scrut:redeemer_d (fun _tag fields ->
                  D.proj_field b ~fields ~index (fun d -> k d))))
    (* Twin 15 (lane 88 r10): read the redeemer Constr tag inline from
       the context and hand it to [k] as an integer (the tag half of
       unConstrData is already an integer in the CPS term language, so
       no decode follows — the older route's Tag read likewise feeds
       the tag straight into the leg). A non-Constr redeemer faults
       the builtin fail-closed. *)
    and with_redeemer_tag ~at (k : string -> C.term) : C.term =
      let _ = at in
      D.un_constr b ~scrut:c.ctx_var (fun _ctx_tag ctx_fields ->
          D.proj_field b ~fields:ctx_fields ~index:schema.Ep_schema.re_field
            (fun redeemer_d ->
              D.un_constr b ~scrut:redeemer_d (fun tag _fields -> k tag)))
    and with_int_operand ~operand ~at ~reject_malformed
        (k : string -> C.term) : C.term =
      let _ = at in
      match operand with
      | Chk.O_lit n ->
          let v = D.fresh b "lit" in
          C.TLet (v, D.z b n, k v)
      | Chk.O_const_int n ->
          let v = D.fresh b "cst" in
          C.TLet (v, D.z b n, k v)
      | Chk.O_param { name; pty = Chk.P_int } -> k (param_var name)
      | Chk.O_datum { index; spec = Chk.F_int } ->
          D.proj_field_held b ~fields:datum_fields_var ~holders:datum_holders
            ~index (fun d -> D.expect_int b ~d ~reject:reject_malformed k)
      | Chk.O_datum { index; spec = Chk.F_sub (lower, upper) } ->
          D.proj_field_held b ~fields:datum_fields_var ~holders:datum_holders
            ~index (fun d ->
              D.expect_int b ~d ~reject:reject_malformed (fun v ->
                  let lo = D.fresh b "slo" in
                  let hi = D.fresh b "shi" in
                  C.TLet
                    ( lo,
                      D.z b lower,
                      C.TLet
                        ( hi,
                          D.z b upper,
                          compare_vars b ~op:Chk.Cmp_le ~left:lo ~right:v
                            ~reject:reject_malformed
                            (compare_vars b ~op:Chk.Cmp_le ~left:v ~right:hi
                               ~reject:reject_malformed (k v)) ) )))
      | Chk.O_output_datum { output; index; spec = Chk.F_int; arity; tag } ->
          (* Capability 8: an int field read from output [output]'s
             inline datum (same decode as a spending datum field). *)
          with_output_datum ~output ~index ~arity ~tag ~at (fun d ->
              D.expect_int b ~d ~reject:reject_malformed (fun v -> k v))
      | Chk.O_output_datum
          { output; index; spec = Chk.F_sub (lower, upper); arity; tag } ->
          (* Capability 8: a subrange field read from an output
             datum (decode as int, then bounds-check, as for a
             spending datum subrange field). *)
          with_output_datum ~output ~index ~arity ~tag ~at (fun d ->
              D.expect_int b ~d ~reject:reject_malformed (fun v ->
                  let lo = D.fresh b "slo" in
                  let hi = D.fresh b "shi" in
                  C.TLet
                    ( lo,
                      D.z b lower,
                      C.TLet
                        ( hi,
                          D.z b upper,
                          compare_vars b ~op:Chk.Cmp_le ~left:lo ~right:v
                            ~reject:reject_malformed
                            (compare_vars b ~op:Chk.Cmp_le ~left:v ~right:hi
                               ~reject:reject_malformed (k v)) ) )))
      | Chk.O_output_datum_tag { output; arity } ->
          (* Capability 8 Tag twin (lane 88 r10): the datum's Constr
             tag as an integer (already an integer in the term
             language — no decode, like the older Tag read). *)
          with_output_datum_tag ~output ~arity ~at k
      | Chk.O_redeemer_tag ->
          (* Twin 15 (lane 88 r10): the redeemer Constr tag as an
             integer (already an integer in the term language — no
             decode, like the older Tag read). *)
          with_redeemer_tag ~at k
      | Chk.O_redeemer_field { index; spec = Chk.F_int; _ } ->
          (* Capability 10: an int field read from the redeemer
             constructor (same decode as a datum int field; the
             dispatch gate pins the arm's exact arity, so the read is
             in-range by construction). *)
          with_redeemer_field ~index ~at (fun d ->
              D.expect_int b ~d ~reject:reject_malformed (fun v -> k v))
      | Chk.O_datum _ | Chk.O_output_datum _ | Chk.O_redeemer_field _
      | Chk.O_const_bytes _ | Chk.O_param _ | Chk.O_redeemer
      | Chk.O_bytes_lit _ ->
          failwith "ep_lower: bytes operand where an integer is required"
      | Chk.O_arith { op; lhs; rhs } ->
          (* Twin 15 (lane 88 r10): call-form integer arithmetic
             (Mul/Div/Mod, the locked idiom for the older infix
             operators): multiplyInteger is total; quotientInteger /
             remainderInteger fault on a zero divisor, so Div/Mod guard
             it with a located reject (the older runtime div-by-zero
             law — the message mirrors the older text, with the locked
             span carried structurally by [rej]). *)
          with_int_operand ~operand:lhs ~at ~reject_malformed (fun lv ->
              with_int_operand ~operand:rhs ~at ~reject_malformed (fun rv ->
                  let prim, zero_guard =
                    match op with
                    | Chk.AMul -> (C.PMul, false)
                    | Chk.ADiv -> (C.PDiv, true)
                    | Chk.AMod -> (C.PRemainder, true)
                  in
                  let w = D.fresh b "arith" in
                  let kw = D.fresh b "arithk" in
                  let compute =
                    C.TLetCont
                      ( kw,
                        [ w ],
                        k w,
                        C.TPrimApp
                          (prim, [ D.v b lv; D.v b rv ], kw) )
                  in
                  if not zero_guard then compute
                  else
                    let what =
                      match op with
                      | Chk.ADiv -> "division"
                      | _ -> "modulo"
                    in
                    let is_zero = D.fresh b "mzv" in
                    let zero_k = D.fresh b "mzk" in
                    C.TLetCont
                      ( zero_k,
                        [ is_zero ],
                        C.TIf
                          ( D.v b is_zero,
                            rej at
                              (Printf.sprintf "pascard-arith: %s by zero"
                                 what),
                            compute ),
                        C.TPrimApp
                          (C.PEq, [ D.v b rv; D.z b Z.zero ], zero_k) )))
    and with_bytes_operand ~operand ~at ~reject_malformed
        (k : string -> C.term) : C.term =
      let _ = at in
      match operand with
      | Chk.O_const_bytes s ->
          let v = D.fresh b "cst" in
          C.TLet (v, D.byts b s, k v)
      | Chk.O_bytes_lit s ->
          let v = D.fresh b "lit" in
          C.TLet (v, D.byts b s, k v)
      | Chk.O_param { name; pty = Chk.P_pkh } -> k (param_var name)
      | Chk.O_datum { index; spec = Chk.F_bytes } ->
          D.proj_field_held b ~fields:datum_fields_var ~holders:datum_holders
            ~index (fun d -> D.expect_bytes28 b ~d ~reject:reject_malformed k)
      | Chk.O_datum { index; spec = Chk.F_rawbytes } ->
          (* Capability 11a: a raw Bytes datum field (no 28-byte gate —
             the older route's Datum_bytes element). *)
          D.proj_field_held b ~fields:datum_fields_var ~holders:datum_holders
            ~index (fun d -> D.expect_bytes b ~d ~reject:reject_malformed k)
      | Chk.O_redeemer_field { index; spec = Chk.F_rawbytes; _ } ->
          (* Capability 10: a bytes field read from the redeemer
             constructor (raw unBData, no length gate — like the older
             R-P walk's Datum_bytes element). *)
          with_redeemer_field ~index ~at (fun d ->
              D.expect_bytes b ~d ~reject:reject_malformed k)
      | Chk.O_redeemer ->
          (* Capability 2: project the redeemer out of the context and
             unBData it with no length gate — the message is arbitrary
             bytes, like the older route's Message walk (unConstrData
             the context, tail past txinfo, head the redeemer). *)
          D.un_constr b ~scrut:c.ctx_var (fun _ctx_tag ctx_fields ->
              D.proj_field b ~fields:ctx_fields
                ~index:schema.Ep_schema.re_field (fun redeemer_d ->
                  D.expect_bytes b ~d:redeemer_d ~reject:reject_malformed k))
      | Chk.O_output_datum
            { output; index; spec = Chk.F_bytes; arity; tag } ->
          (* Capability 8: a bytes field read from output [output]'s
             inline datum (same bounded decode as a spending datum
             bytes field). *)
          with_output_datum ~output ~index ~arity ~tag ~at (fun d ->
              D.expect_bytes28 b ~d ~reject:reject_malformed k)
      | Chk.O_output_datum
            { output; index; spec = Chk.F_rawbytes; arity; tag } ->
          (* Capability 11a: a raw Bytes field read from output
             [output]'s inline datum (no 28-byte gate). *)
          with_output_datum ~output ~index ~arity ~tag ~at (fun d ->
              D.expect_bytes b ~d ~reject:reject_malformed k)
      | _ -> failwith "ep_lower: integer operand where bytes are required"
    (* Capability 4: the mint legs reuse the shared backend's mint
       walks through their leaf seam ([Residual_sc_fragment]:
       frontend-lowered terms compose as a leg's success). The
       fragments project mint/inputs themselves from the context
       variable and read the running script's own policy from
       ScriptInfo, with the same exactly-one/dedup shape the older
       routes use; the locked continuation becomes the leaf. The
       authority TxId and index are compile-time (the older route
       admits only literals and constants there), baked into the
       fragment like the older route bakes them. A fragment
       construction error is a compiler bug (fail fast): every input
       here is valid by construction. *)
    (* Lane 88 (B1): [~fail]/[~top] thread the connective continuations
       into the leg: at the top (the direct child of a [require]) a false
       leg reports its located failure; under [and]/[or]/[not]/[if] a
       false leg runs [fail], exactly like the signer leg. *)
    and with_mints_one ~at ~ok ~fail ~top : C.term =
      let fail_fragment code message =
        failwith (Printf.sprintf "ep_lower: mint fragment %s: %s" code message)
      in
      let loc = Ep_syntax.to_ast_loc at in
      let site name : Frag.site = { Frag.stable_name = name; loc } in
      let scope_name =
        Printf.sprintf "ep-mints-%d-%d" at.start_p.line at.start_p.col
      in
      let scope =
        match Frag.scope scope_name with
        | Ok scope -> scope
        | Error e ->
            fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      let leaf =
        match
          Frag.leaf_term ~scope ~context_var:c.ctx_var
            ~site:(site "mint-accept") ~term:ok
        with
        | Ok leaf -> leaf
        | Error e ->
            fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      let frag =
        match
          Frag.minting_exactly_one_token ~scope ~context_var:c.ctx_var
            ?max_policies:None ~ti_fields_var:ti_fields_var
            ~site:(site "mint")
            ~reject:"pascard locked: mint is not exactly one token"
            ?fail_term:(if top then None else Some fail)
            ~success:leaf
        with
        | Ok frag -> frag
        | Error e ->
            fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      Frag.term ~skip_guard:outer_gate_covers
        ?guard_reject_term:(if top then None else Some fail)
        frag
    (* Lane 88 r10 (twin 4): bind a currency-symbol/token-name operand
       to a bytes variable. Quoted literals hex-decode here (the
       checker validates the shape, mirroring the older asset-bytes
       rule); consts and datum fields arrive decoded and bind through
       the bytes-operand walk. *)
    and bind_asset_bytes ~operand ~label ~at ~reject_malformed k =
      match operand with
      | Chk.O_bytes_lit s -> (
          match Chk.decode_asset_bytes ~label s with
          | Ok bytes ->
              let v = D.fresh b "asset" in
              C.TLet (v, D.byts b bytes, k v)
          | Error _ ->
              failwith "ep_lower: asset bytes refused by the checker")
      | _ -> with_bytes_operand ~operand ~at ~reject_malformed k
    (* Lane 88 r10 (twin 4): the asset-mint leg runs the older route's
       own mint walk (the value_predicates CPS builders lower it, like
       the older route lowers it): TxInfo fields, the mint Value, the
       asset quantity, the non-negative guard, then the bound
       comparison. A below-bound minted quantity runs [fail] (the B1
       continuation); malformed mint shapes stay located rejects. The
       walk reads the mint Value itself, so no purpose declaration is
       needed beyond the envelope's (a Minting program narrows
       MintingScript before any leg runs). *)
    (* Twin 15 (lane 88 r10): resolve a value-leg quantity bound to
       an int term: literals keep the twin-4..8/12 direct path byte for
       byte; dynamic Mul/Div/Mod trees decode through the int-operand
       walk (with its Div/Mod zero guard). The at-least bodies'
       guard_non_negative calls then activate on dynamic bounds
       exactly as designed (no-ops on literals); the exactly leg
       carries no guard (a burn is legitimate). *)
    and with_quantity_bound ~bound ~at
        (k : Value_predicates.int_term -> C.term) : C.term =
      match bound with
      | Chk.Quantity_lit n -> k (Value_predicates.I_lit n)
      | Chk.Quantity_arith operand ->
          with_int_operand ~operand ~at
            ~reject_malformed:
              (rej at
                 "pascard locked: malformed quantity operand (want integer)")
            (fun v -> k (Value_predicates.I_var v))
    and with_mints_asset ~symbol ~token ~bound ~at ~ok ~fail ~top : C.term =
      with_quantity_bound ~bound ~at (fun bound_term ->
      bind_asset_bytes ~operand:symbol ~label:"currency symbol" ~at
        ~reject_malformed:
          (rej at
             "pascard locked: malformed currency symbol (want hex)")
        (fun svar ->
          bind_asset_bytes ~operand:token ~label:"token name" ~at
            ~reject_malformed:
              (rej at "pascard locked: malformed token name (want hex)")
            (fun tvar ->
              let leg_false =
                if top then
                  rej at "pascard locked: minted asset below bound"
                else fail
              in
              let malformed =
                rej at
                  "pascard locked: malformed mint (want a mint Value with \
                   the asset)"
              in
              Value_predicates.txinfo_fields b ~context_var:c.ctx_var
                ~reject:malformed (fun ti_fields ->
                Value_predicates.mint_value b ~ti_fields (fun mint_d ->
                    Value_predicates.value_qty b ~value:mint_d
                      ~cs_term_term:
                        (Value_predicates.bytes_term_of b
                           (Value_predicates.B_var svar))
                      ~tn_term_term:
                        (Value_predicates.bytes_term_of b
                           (Value_predicates.B_var tvar))
                      ~reject:malformed (fun q ->
                      Value_predicates.guard_non_negative b
                        ~bound:(bound_term)
                        ~reject:malformed (fun () ->
                        Value_predicates.at_least b
                          ~bound:(bound_term)
                          ~have:q (fun okb ->
                          C.TIf (D.v b okb, ok, leg_false))))))))
    (* Lane 88 r10 (twin 5): the exact-quantity mint read shares the
       at-least symbol/token binding and mint-Value walk; only the
       comparison differs (equality, no non-negative guard — a burn
       is a legitimate negative, like the older R4MV read). *)
      )
    and with_mints_exact ~symbol ~token ~quantity ~at ~ok ~fail ~top : C.term
        =
      with_quantity_bound ~bound:quantity ~at (fun quantity_term ->
      bind_asset_bytes ~operand:symbol ~label:"currency symbol" ~at
        ~reject_malformed:
          (rej at
             "pascard locked: malformed currency symbol (want hex)")
        (fun svar ->
          bind_asset_bytes ~operand:token ~label:"token name" ~at
            ~reject_malformed:
              (rej at "pascard locked: malformed token name (want hex)")
            (fun tvar ->
              let leg_false =
                if top then
                  rej at "pascard locked: minted asset deviates"
                else fail
              in
              let malformed =
                rej at
                  "pascard locked: malformed mint (want a mint Value with \
                   the asset)"
              in
              Value_predicates.txinfo_fields b ~context_var:c.ctx_var
                ~reject:malformed (fun ti_fields ->
                Value_predicates.mint_value b ~ti_fields (fun mint_d ->
                    Value_predicates.value_qty b ~value:mint_d
                      ~cs_term_term:
                        (Value_predicates.bytes_term_of b
                           (Value_predicates.B_var svar))
                      ~tn_term_term:
                        (Value_predicates.bytes_term_of b
                           (Value_predicates.B_var tvar))
                      ~reject:malformed (fun q ->
                      Value_predicates.int_equal b
                        ~quantity:(quantity_term)
                        ~have:q (fun okb ->
                        C.TIf (D.v b okb, ok, leg_false)))))))
    (* Lane 88 r10 (twin 6): the input-side asset leg runs the older
       route's own input-sum walk (dedup by serialized TxInInfo, sum
       the asset quantity, compare against the bound). A below-bound
       spent sum runs [fail] (the B1 continuation); malformed input
       shapes stay located rejects. *)
      )
    and with_spends_asset ~symbol ~token ~bound ~at ~ok ~fail ~top : C.term =
      with_quantity_bound ~bound ~at (fun bound_term ->
      bind_asset_bytes ~operand:symbol ~label:"currency symbol" ~at
        ~reject_malformed:
          (rej at
             "pascard locked: malformed currency symbol (want hex)")
        (fun svar ->
          bind_asset_bytes ~operand:token ~label:"token name" ~at
            ~reject_malformed:
              (rej at "pascard locked: malformed token name (want hex)")
            (fun tvar ->
              Value_predicates.input_sum_leg_term b ~context_var:c.ctx_var
                ~asset:
                  ( Value_predicates.B_var svar,
                    Value_predicates.B_var tvar )
                ~bound_term:(bound_term)
                ~reject_message:
                  "pascard locked: malformed inputs (want an inputs list \
                   with TxOut Values)"
                ~leg_false:
                  (if top then
                     rej at "pascard locked: spent asset below bound"
                   else fail)
                ~success:ok))
    (* Lane 88 r10 (twin 7): the per-output existence leg runs the
       older route's own output-side walk (some output paid to the
       party carries at least the bound of the asset). A walk with no
       matching output runs [fail] (the B1 continuation); malformed
       output shapes stay located rejects. *)
      )
    and with_output_pays_asset ~party ~symbol ~token ~bound ~at ~ok ~fail
        ~top : C.term =
      with_quantity_bound ~bound ~at (fun bound_term ->
      with_bytes_operand ~operand:party ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed output party (want bytes)")
        (fun pvar ->
          bind_asset_bytes ~operand:symbol ~label:"currency symbol" ~at
            ~reject_malformed:
              (rej at
                 "pascard locked: malformed currency symbol (want hex)")
            (fun svar ->
              bind_asset_bytes ~operand:token ~label:"token name" ~at
                ~reject_malformed:
                  (rej at "pascard locked: malformed token name (want hex)")
                (fun tvar ->
                  Value_predicates.output_existence_leg_term b
                    ~context_var:c.ctx_var
                    ~asset:
                      ( Value_predicates.B_var svar,
                        Value_predicates.B_var tvar )
                    ~quantity_term:(bound_term)
                    ~party_term:(Value_predicates.B_var pvar)
                    ~reject_message:
                      "pascard locked: malformed outputs (want an outputs \
                       list with TxOut Values)"
                    ~leg_false:
                      (if top then
                         rej at
                           "pascard locked: no output pays the asset to the \
                            party"
                       else fail)
                    ~success:ok)))
    (* Lane 88 r10 (twin 8): the every-output sum leg runs the older
       route's own output-side sum walk (every output paid to the party
       contributes its asset quantity, compare against the bound). A
       below-bound paid sum runs [fail] (the B1 continuation);
       malformed output shapes stay located rejects. *)
      )
    and with_asset_paid_to_at_least ~party ~symbol ~token ~bound ~at ~ok
        ~fail ~top : C.term =
      with_quantity_bound ~bound ~at (fun bound_term ->
      with_bytes_operand ~operand:party ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed output party (want bytes)")
        (fun pvar ->
          bind_asset_bytes ~operand:symbol ~label:"currency symbol" ~at
            ~reject_malformed:
              (rej at
                 "pascard locked: malformed currency symbol (want hex)")
            (fun svar ->
              bind_asset_bytes ~operand:token ~label:"token name" ~at
                ~reject_malformed:
                  (rej at "pascard locked: malformed token name (want hex)")
                (fun tvar ->
                  Value_predicates.output_sum_leg_term b
                    ~context_var:c.ctx_var
                    ~asset:
                      ( Value_predicates.B_var svar,
                        Value_predicates.B_var tvar )
                    ~bound_term:(bound_term)
                    ~party_term:(Value_predicates.B_var pvar)
                    ~reject_message:
                      "pascard locked: malformed outputs (want an outputs \
                       list with TxOut Values)"
                    ~leg_false:
                      (if top then
                         rej at
                           "pascard locked: asset paid to the party below \
                            bound"
                       else fail)
                    ~success:ok)))
    (* Lane 88 r10 (twin 9): the own-hash leg runs the older route's
       own prologue walk (resolve the ScriptInfo spending reference
       against the inputs, decode the script credential) and compares
       bytewise against the expected credential. A mismatch runs [fail]
       (the B1 continuation); malformed shapes (unresolved reference,
       PubKey credential, duplicate reference) stay located rejects. *)
      )
    and with_own_hash_is ~expected ~at ~ok ~fail ~top : C.term =
      with_bytes_operand ~operand:expected ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed own credential (want bytes)")
        (fun evar ->
          Value_predicates.own_hash_is_leg_term b ~context_var:c.ctx_var
            ~expected_term:(Value_predicates.B_var evar)
            ~reject_message:
              "pascard locked: the running script's own credential is not \
               the expected credential"
            ~leg_false:
              (if top then
                 rej at
                   "pascard locked: the running script's own credential is \
                    not the expected credential"
               else fail)
            ~success:ok
            ~skip_si_tag:si_tag_validated)
    (* Lane 88 r10 (twin-9 -O1 cap): the SI Spending tag the own-hash
       walk re-checks was already validated upstream on the same value.
       Legs run inside the datum/named stage ([with_datum_stage] or
       [with_named_stage]), which checks [gate_tag] on the ScriptInfo
       projected from the same context variable at the same field index;
       the checker (ADDENDUM 6(3)) admits OwnHashIs only under a
       Spending cast, so the validated tag is the Spending tag the walk
       wants. The re-check is dead code — same value, check already
       passed — so skipping it preserves every verdict (the 15-row
       malformed-shape battery pins the map) and only removes work.
       The skip applies only when the envelope really checks the purpose
       ([Purpose] class on, mirroring [outer_gate_covers]) and the gate
       tag is the Spending tag; every other route keeps the full
       walk. *)
    and si_tag_validated : bool =
      match c.purpose_gate with
      | Some (_, _, gate) ->
          gate.gate_tag = D.P3.ScriptInfo.spending_tag
          && D.class_on b Cabol_common.Check_policy.Purpose
      | None -> false
    (* Lane 88 r10 (twin 10): the withdrawals legs run the older
       route's own withdrawals walks. The rewarded variant comes from
       the once-decoded Rewarding prologue (per leg — the locked legs
       carry no program-level prologue, so each leg decodes the tag
       and payload itself); the operand supplies the expected bytes.
       A missing entry (or a below-minimum quantity) runs [fail] (the
       B1 continuation); malformed shapes — non-Rewarding context,
       bad variant, duplicate entries — stay located rejects. *)
    and with_withdrawals_prologue ~at k =
      Reward_cred.reward_cred_tag_payload b ~context_var:c.ctx_var
        ~reject:
          (rej at
             "pascard locked: the rewarding context did not resolve to a \
              stake credential")
        (fun tag _payload -> k tag)
    and with_withdraws_from ~cred ~at ~ok ~fail ~top : C.term =
      with_bytes_operand ~operand:cred ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed stake credential (want bytes)")
        (fun cvar ->
          with_withdrawals_prologue ~at (fun tag ->
              Reward_cred.withdraws_from_core b ~context_var:c.ctx_var
                ~cred_tag:tag ~cred_val:(D.v b cvar)
                ~reject:
                  (rej at
                     "pascard locked: the transaction does not withdraw \
                      from the required stake credential (or the \
                      withdrawals map is malformed)")
                ~leg_false:
                  (if top then
                     rej at
                       "pascard locked: the transaction does not withdraw \
                        from the required stake credential"
                   else fail)
                ~success:ok))
    and with_withdraws_at_least ~cred ~bound ~at ~ok ~fail ~top : C.term =
      with_bytes_operand ~operand:cred ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed stake credential (want bytes)")
        (fun cvar ->
          with_withdrawals_prologue ~at (fun tag ->
              Reward_cred.withdraws_at_least_core b ~context_var:c.ctx_var
                ~cred_tag:tag ~cred_val:(D.v b cvar)
                ~bound:(Value_predicates.I_lit bound)
                ~reject:
                  (rej at
                     "pascard locked: the withdrawal from the required \
                      stake credential is below the minimum (or the \
                      withdrawals map is malformed, or the credential \
                      does not appear)")
                ~leg_false:
                  (if top then
                     rej at
                       "pascard locked: the withdrawal from the required \
                        stake credential is below the minimum (or the \
                        credential does not appear)"
                   else fail)
                ~success:ok))
    (* Lane 88 r10 (twin 11): the upper-bound fence legs run the
       older route's own fence walk (the shared ends_upper_core over
       the TxInfo validity range). A missed fence runs [fail] (the B1
       continuation); malformed shapes — non-finite upper bounds,
       bad closures, excess fields — stay located rejects. *)
    and with_ends_fence ~strict ~bound ~at ~ok ~fail ~top : C.term =
      (* Lane 88 r10 (twin 14): a datum-backed bound decodes through
         the int-operand walk (holder-held datum field, subrange law
         included); a literal bound keeps the twin-11 direct path
         byte for byte. *)
      let with_var_bound bound_var =
        Validity_upper.ends_upper_core b ~strict ~context_var:c.ctx_var
          ~bound_term:
            (Value_predicates.int_term_of b
               (Value_predicates.I_var bound_var))
          ~reject:
            (rej at
               "pascard locked: the validity range upper bound is malformed \
                (or the fence does not hold)")
          ~leg_false:
            (if top then
               rej at
                 "pascard locked: the validity range ends after the fence \
                  bound"
             else fail)
          ~success:ok
      in
      match bound with
      | Chk.Fence_lit n ->
          Validity_upper.ends_upper_core b ~strict ~context_var:c.ctx_var
            ~bound_term:
              (Value_predicates.int_term_of b (Value_predicates.I_lit n))
            ~reject:
              (rej at
                 "pascard locked: the validity range upper bound is malformed \
                  (or the fence does not hold)")
            ~leg_false:
              (if top then
                 rej at
                   "pascard locked: the validity range ends after the fence \
                    bound"
               else fail)
            ~success:ok
      | Chk.Fence_datum operand ->
          with_int_operand ~operand ~at
            ~reject_malformed:
              (rej at
                 "pascard locked: malformed fence bound (want an integer \
                  datum field)")
            with_var_bound
    (* Lane 88 r10 (twin 12): the lovelace existence leg runs the
       older route's own per-output existence walk with the lovelace
       pair (some output paid to the party carries at least the
       minimum lovelace). A walk with no matching output runs [fail]
       (the B1 continuation); malformed shapes stay located rejects. *)
    and with_output_pays_lovelace ~party ~bound ~at ~ok ~fail ~top : C.term
        =
      with_quantity_bound ~bound ~at (fun bound_term ->
      with_bytes_operand ~operand:party ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed output party (want bytes)")
        (fun pvar ->
          Value_predicates.output_existence_leg_term b ~context_var:c.ctx_var
            ~asset:(Value_predicates.B_lit "", Value_predicates.B_lit "")
            ~quantity_term:(bound_term)
            ~party_term:(Value_predicates.B_var pvar)
            ~reject_message:
              "pascard locked: malformed outputs (want an outputs list \
               with TxOut Values)"
            ~leg_false:
              (if top then
                 rej at
                   "pascard locked: no output pays the party the lovelace \
                    minimum"
               else fail)
            ~success:ok)
    (* Lane 88 r10 (twin 13): the governance legs run the older
       route's own boundary walks. A subject mismatch (wrong kind tag,
       non-matching key, below-minimum deposit) runs [fail] (the B1
       continuation); malformed shapes — a foreign-purpose ScriptInfo,
       a bad subject shape — stay located rejects. *)
      )
    and with_cert_kind_is ~kind ~at ~ok ~fail ~top : C.term =
      Gov_boundary.cert_of b ~context_var:c.ctx_var
        ~reject:
          (rej at
             "pascard locked: the certificate is malformed (or the context \
              is not a Certifying ScriptInfo)")
        (fun cert_d ->
          Gov_boundary.kind_match b ~scrut_d:cert_d ~kind
            ~leg_false:
              (if top then
                 rej at
                   "pascard locked: the certificate is not the required kind"
               else fail)
            ~success:ok)
    and with_cert_cred_is ~cred ~at ~ok ~fail ~top : C.term =
      with_bytes_operand ~operand:cred ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed governing key (want bytes)")
        (fun cvar ->
          Gov_boundary.cert_of b ~context_var:c.ctx_var
            ~reject:
              (rej at
                 "pascard locked: the certificate is malformed (or the \
                  context is not a Certifying ScriptInfo)")
            (fun cert_d ->
              Gov_boundary.subject_head_key b ~subject_d:cert_d
                (fun head_d ->
                  Gov_boundary.key_payload_match b ~head_d
                    ~expected:(Value_predicates.B_var cvar)
                    ~leg_false:
                      (if top then
                         rej at
                           "pascard locked: the certificate's governing key \
                            does not match"
                       else fail)
                    ~success:ok)))
    and with_voter_kind_is ~kind ~at ~ok ~fail ~top : C.term =
      Gov_boundary.voter_of b ~context_var:c.ctx_var
        ~reject:
          (rej at
             "pascard locked: the voter is malformed (or the context is not \
              a Voting ScriptInfo)")
        (fun voter_d ->
          Gov_boundary.kind_match b ~scrut_d:voter_d ~kind
            ~leg_false:
              (if top then
                 rej at "pascard locked: the voter is not the required voter"
               else fail)
            ~success:ok)
    and with_voter_cred_is ~cred ~at ~ok ~fail ~top : C.term =
      with_bytes_operand ~operand:cred ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed governing key (want bytes)")
        (fun cvar ->
          Gov_boundary.voter_of b ~context_var:c.ctx_var
            ~reject:
              (rej at
                 "pascard locked: the voter is malformed (or the context is \
                  not a Voting ScriptInfo)")
            (fun voter_d ->
              Gov_boundary.subject_head_key b ~subject_d:voter_d
                (fun head_d ->
                  Gov_boundary.key_payload_match b ~head_d
                    ~expected:(Value_predicates.B_var cvar)
                    ~leg_false:
                      (if top then
                         rej at
                           "pascard locked: the voter's credential does not \
                            match"
                       else fail)
                    ~success:ok)))
    and with_proposal_action_is ~kind ~at ~ok ~fail ~top : C.term =
      Gov_boundary.proposal_procedure_of b ~context_var:c.ctx_var
        ~reject:
          (rej at
             "pascard locked: the proposal is malformed (or the context is \
              not a Proposing ScriptInfo)")
        (fun proc_fields ->
          Value_predicates.proj_field b ~fields:proc_fields ~index:2
            (fun action_d ->
              Gov_boundary.kind_match b ~scrut_d:action_d ~kind
                ~leg_false:
                  (if top then
                     rej at
                       "pascard locked: the proposal's governance action is \
                        not the required action"
                   else fail)
                ~success:ok))
    and with_proposal_deposit_at_least ~bound ~at ~ok ~fail ~top : C.term =
      (* The deposit walk is inlined here (rather than shared with the
         fenced route's [deposit_at_least_leg_term]) because the locked
         span type differs from the older surface span; the walk is the
         same CPS builder sequence, so verdicts match by
         construction. *)
      Gov_boundary.proposal_procedure_of b ~context_var:c.ctx_var
        ~reject:
          (rej at
             "pascard locked: the proposal is malformed (or the context is \
              not a Proposing ScriptInfo)")
        (fun proc_fields ->
          Value_predicates.proj_field b ~fields:proc_fields ~index:0
            (fun deposit_d ->
              Value_predicates.un_int b ~d:deposit_d (fun deposit ->
                  Value_predicates.at_least b
                    ~bound:(Value_predicates.I_lit bound) ~have:deposit
                    (fun okk ->
                      C.TIf
                        ( Value_predicates.v b okk,
                          ok,
                          (if top then
                             rej at
                               "pascard locked: the proposal deposit is below \
                                the required minimum"
                           else fail) )))))
    and with_authority_spent ~txid ~index ~at ~ok ~fail ~top : C.term =
      let fail_fragment code message =
        failwith
          (Printf.sprintf "ep_lower: authority fragment %s: %s" code message)
      in
      let loc = Ep_syntax.to_ast_loc at in
      let site name : Frag.site = { Frag.stable_name = name; loc } in
      let scope_name =
        Printf.sprintf "ep-authority-%d-%d" at.start_p.line at.start_p.col
      in
      let scope =
        match Frag.scope scope_name with
        | Ok scope -> scope
        | Error e ->
            fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      let leaf =
        match
          Frag.leaf_term ~scope ~context_var:c.ctx_var
            ~site:(site "authority-accept") ~term:ok
        with
        | Ok leaf -> leaf
        | Error e ->
            fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      let frag =
        match
          Frag.minting_authority_input_spent ~scope ~context_var:c.ctx_var
            ~tx_id:(Bytes.of_string txid) ~index ?max_inputs:None
            ~ti_fields_var:ti_fields_var
            ~site:(site "authority")
            ~reject:"pascard locked: authority input not spent"
            ?fail_term:(if top then None else Some fail)
            ~success:leaf
        with
        | Ok frag -> frag
        | Error e ->
            fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      Frag.term ~skip_guard:outer_gate_covers
        ?guard_reject_term:(if top then None else Some fail)
        frag
    (* Lane 88 r10 (twin 3): the bounded threshold-count leg reuses
       the shared backend's bounded authorized-signer walk (the older
       route's FC03 walk): per authorized key at most [bound]
       signatories are scanned, the distinct-authorized count meets
       [threshold]. The scope-based walk records its own Spending
       guard at finalization, so no extra purpose declaration is
       needed (and S-02 does not trip). Keys bake in at compile
       time (the older route's authorized set); bound and threshold
       are compile-time integers. *)
    and with_threshold_count ~bound ~threshold ~authorized ~at ~ok ~fail ~top :
        C.term =
      let fail_fragment code message =
        failwith
          (Printf.sprintf "ep_lower: threshold fragment %s: %s" code message)
      in
      let loc = Ep_syntax.to_ast_loc at in
      let site name : Frag.site = { Frag.stable_name = name; loc } in
      let scope_name =
        Printf.sprintf "ep-threshold-%d-%d" at.start_p.line at.start_p.col
      in
      let scope =
        match Frag.scope scope_name with
        | Ok scope -> scope
        | Error e ->
            fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      let leaf =
        match
          Frag.leaf_term ~scope ~context_var:c.ctx_var
            ~site:(site "threshold-accept") ~term:ok
        with
        | Ok leaf -> leaf
        | Error e ->
            fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      let frag =
        match
          Frag.bounded_authorized_signer_count_at_least ~scope
            ~context_var:c.ctx_var
            ~authorized:(List.map Bytes.of_string authorized)
            ~threshold
            ?max_signatories:(Some (Z.to_int bound))
            ~loop_site:(site "threshold-loop")
            ~membership_site:(site "threshold-member")
            ~sum_site:(site "threshold-sum")
            ~threshold_site:(site "threshold-check")
            ~overflow_site:(site "threshold-overflow")
            ~reject:"pascard locked: authorized signer threshold not met"
            ~overflow_reject:"pascard locked: too many live signatories"
            ~success:leaf
        with
        | Ok frag -> frag
        | Error e ->
            fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      Frag.term ~skip_guard:outer_gate_covers
        ?guard_reject_term:(if top then None else Some fail)
        frag
    (* Capability 5: the sha256 leg reuses the shared backend's
       hash-compare walk through its leaf seam
       ([Residual_sc_fragment]: frontend-lowered terms compose as a
       leg's success). The preimage is the redeemer itself (projected
       out of the context and unBData'd with no length gate, like the
       older route's general walk and capability 2); the digest binds
       from the locked operand (literal and const digests decode now,
       datum and param digests bind their decoded variables). Neither
       operand is embedded: the fragment computes sha2_256 over the
       bound preimage and compares it with the bound digest — the same
       walk the older route's FC06 named fragment uses. A fragment
       construction error is a compiler bug (fail fast): every input
       here is valid by construction. *)
    (* Capability 9: the reward-credential leg walks the Rewarding
       ScriptInfo's credential payload out of the context and compares
       payload bytes with the expected credential (the older route's
       own [RewardCredIs] walk and payload-only semantics, through
       the same shared walk). A non-Rewarding ScriptInfo, a variant
       outside {PubKey, Script}, or a mismatch rejects. *)
    and with_reward_cred_is ~cred ~at ~ok ~fail ~top : C.term =
      let reject_mismatch =
        rej at
          "pascard locked: the reward credential does not match the \
           required credential (or the rewarding ScriptInfo is malformed)"
      in
      (* Lane 88 (B1): under connectives a well-formed-but-wrong
         variant and the bytes mismatch run [fail]; the envelope, the
         Rewarding tag check (ADDENDUM 6(3): dead after the checked
         cast, whose gate dominates) and malformed-operand rejects stay
         located. *)
      let fail_mismatch = if top then reject_mismatch else fail in
      with_bytes_operand ~operand:cred ~at
        ~reject_malformed:
          (rej at
             "pascard locked: malformed reward credential (want 28-byte \
              credential bytes)")
        (fun cvar ->
          Reward_cred.reward_cred_payload b ~context_var:c.ctx_var
            ~reject:reject_mismatch
            ?fail_variant:(if top then None else Some fail)
            (fun payload ->
              D.equals_bytes_term b ~left:payload ~right_term:(D.v b cvar)
                (fun eq -> C.TIf (D.v b eq, ok, fail_mismatch))))
    (* Capability 11b: the bounded sha256 fragment body is shared by
       the whole-redeemer leg and the explicit-preimage leg. The
       digest binds the same way in both (a literal, a const, or a
       datum or param decode through the bytes-operand walk); only
       the preimage binding and the mismatch message differ. *)
    and bind_sha256_digest ~digest ~at (k : string -> C.term) : C.term =
      match digest with
      | Chk.O_bytes_lit s | Chk.O_const_bytes s -> (
          match Chk.decode_sha256_digest s with
          | Error _ ->
              failwith "ep_lower: sha256 digest refused by the checker"
          | Ok bytes ->
              let v = D.fresh b "dgst" in
              C.TLet (v, D.byts b bytes, k v))
      | _ ->
          (* Capability 11a: datum and param digests decode
             through the bytes-operand walk — 28-byte-nominal
             fields gate at 28, raw Bytes fields pass through
             at any length — so the malformed message names
             no length. *)
          with_bytes_operand ~operand:digest ~at
            ~reject_malformed:
              (rej at
                 "pascard locked: malformed sha256 digest (want \
                  digest bytes)")
            k

    and sha256_fragment ~at ~pvar ~dvar ~mismatch ~ok ~fail ~top : C.term =
      let fail_fragment code message =
        failwith
          (Printf.sprintf "ep_lower: sha256 fragment %s: %s" code message)
      in
      let loc = Ep_syntax.to_ast_loc at in
      let site name : Frag.site = { Frag.stable_name = name; loc } in
      let scope_name =
        Printf.sprintf "ep-sha256-%d-%d" at.start_p.line at.start_p.col
      in
      let scope =
        match Frag.scope scope_name with
        | Ok scope -> scope
        | Error e -> fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      let leaf =
        match
          Frag.leaf_term ~scope ~context_var:c.ctx_var
            ~site:(site "sha256-accept") ~term:ok
        with
        | Ok leaf -> leaf
        | Error e -> fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      let frag =
        match
          Frag.sha2_256_bound_equals ~scope ~context_var:c.ctx_var
            ~preimage_var:pvar ~digest_var:dvar ~site:(site "sha256")
            ~reject:mismatch
            ?fail_term:(if top then None else Some fail)
            ~success:leaf
        with
        | Ok frag -> frag
        | Error e -> fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      (* The sha256 comparison carries no purpose guard (a pure bound
         comparison), so a non-final leg whose continuation reads the
         context trips the S-02 ungated-context backstop at
         finalization (two sha legs crash with
         A4G-E-UNGATED-CONTEXT). Compose the fragment under an
         explicit purpose declaration matching the envelope cast: the
         locked envelope already narrows the ScriptInfo before any leg
         runs, so the inner gate always passes — it only discharges
         the fragment obligation, at one ScriptInfo walk per sha leg
         (measured against the old program in the twin battery). A
         hardcoded Spending declaration would reject Minting-envelope
         programs (the walk stages the Spending ScriptInfo shape);
         gateless programs keep Spending, their only protection. *)
      let guard_purpose, guard_reject =
        match c.purpose_gate with
        | Some (U.Minting, _, _) ->
            ( Frag.Guard_minting,
              "pascard locked: script purpose is not minting" )
        | _ ->
            ( Frag.Guard_spending,
              "pascard locked: script purpose is not spending" )
      in
      let gated =
        match
          Frag.declare_purpose ~purpose:guard_purpose ~scope
            ~context_var:c.ctx_var ~site:(site "sha256-purpose")
            ~reject:guard_reject ~success:frag
        with
        | Ok gated -> gated
        | Error e -> fail_fragment (Frag.error_code e) (Frag.error_message e)
      in
      Frag.term ?guard_reject_term:(if top then None else Some fail) gated

    and with_sha256 ~digest ~at ~ok ~fail ~top : C.term =
      with_bytes_operand ~operand:Chk.O_redeemer ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed redeemer (want bytes)")
        (fun pvar ->
          bind_sha256_digest ~digest ~at (fun dvar ->
              sha256_fragment ~at ~pvar ~dvar
                ~mismatch:"pascard locked: redeemer sha256 mismatch" ~ok ~fail
                ~top))

    (* Capability 11b: the explicit-preimage leg binds any bytes
       operand as the hashed value — a literal, a const, a Bytes datum
       or redeemer field (the FC06 secret), a whole-redeemer read, or
       a key-hash script parameter — then reuses the shared bounded
       sha256 fragment. *)
    and with_sha256of ~preimage ~digest ~at ~ok ~fail ~top : C.term =
      with_bytes_operand ~operand:preimage ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed sha256 preimage (want bytes)")
        (fun pvar ->
          bind_sha256_digest ~digest ~at (fun dvar ->
              sha256_fragment ~at ~pvar ~dvar
                ~mismatch:"pascard locked: sha256 preimage mismatch" ~ok ~fail
                ~top))
    (* Capability 3: the value leg reuses the shared backend's bounded
       value walk through its leaf seam ([Residual_sc_fragment]:
       frontend-lowered terms compose as a leg's success). The fragment
       projects the outputs itself from the context variable and sums
       matching lovelace with the same threshold, dedup and overflow
       shape the older routes use; the locked operand binds stay
       outside and the locked continuation becomes the leaf. A fragment
       construction error is a compiler bug (fail fast): every input
       here is valid by construction. *)
    and with_value_paid ~beneficiary ~minimum ~at ~ok ~fail ~top : C.term =
      let fail_fragment code message =
        failwith (Printf.sprintf "ep_lower: value fragment %s: %s" code message)
      in
      with_bytes_operand ~operand:beneficiary ~at
        ~reject_malformed:
          (rej at "pascard locked: malformed value beneficiary")
        (fun bvar ->
          with_int_operand ~operand:minimum ~at
            ~reject_malformed:
              (rej at "pascard locked: malformed value minimum")
            (fun mvar ->
              let loc = Ep_syntax.to_ast_loc at in
              let site name : Frag.site =
                { Frag.stable_name = name; loc }
              in
              let scope_name =
                Printf.sprintf "ep-paid-%d-%d" at.start_p.line at.start_p.col
              in
              let scope =
                match Frag.scope scope_name with
                | Ok scope -> scope
                | Error e ->
                    fail_fragment (Frag.error_code e) (Frag.error_message e)
              in
              let leaf =
                match
                  Frag.leaf_term ~scope ~context_var:c.ctx_var
                    ~site:(site "paid-accept") ~term:ok
                with
                | Ok leaf -> leaf
                | Error e ->
                    fail_fragment (Frag.error_code e) (Frag.error_message e)
              in
              let frag =
                match
                  Frag.bounded_value_paid_to_at_least_bound ~scope
                    ~context_var:c.ctx_var ~beneficiary_var:bvar
                    ~minimum_var:mvar ?max_outputs:None
                    ~ti_fields_var:ti_fields_var
                    ~loop_site:(site "paid-loop")
                    ~projection_site:(site "paid-projection")
                    ~filter_site:(site "paid-filter")
                    ~sum_site:(site "paid-sum")
                    ~threshold_site:(site "paid-threshold")
                    ~overflow_site:(site "paid-overflow")
                    ~reject:"pascard locked: value paid below minimum"
                    ~overflow_reject:"pascard locked: value sum overflow"
                    ?fail_term:(if top then None else Some fail)
                    ~success:leaf
                with
                | Ok frag -> frag
                | Error e ->
                    fail_fragment (Frag.error_code e) (Frag.error_message e)
              in
              Frag.term
                ?guard_reject_term:(if top then None else Some fail)
                frag))
    (* A boolean condition with success/failure continuations. [top] is
       true only for the direct child of a [require]: there a false
       predicate reports its own located failure. Everywhere else
       (under [and]/[or]/[not]/[if]) false runs the [fail] continuation
       so compound conditions compose; under negation the generic
       failure applies. Malformed-shape rejects are not top-sensitive. *)
    (* Lane 88 (B1): bind the leg-false continuation once around a leg
       used under a connective, so every verdict site of the leg jumps to
       one shared node instead of duplicating the other branch at each
       site. At the top the leg keeps its located failure. *)
    (* ADDENDUM 6(2) lowering: the envelope purpose gate (6(3) cast)
       dominates every leg it wraps: on a wrong-purpose context the gate
       rejects before any leg runs, so a recorded fragment guard can only
       fire on a right-purpose context, where it agrees with the gate.
       The inner guard walk is then dead code (the documented
       [skip_guard] contract: the caller proves the purpose through an
       outer policy gate). Skipping it saves a full extra
       ScriptContext/ScriptInfo descent per finalized program (twin-3
       measured ~300k CPU of purpose-stack overhead with identical
       scaling). The skip applies only when the envelope really checks
       the purpose ([Purpose] class on: with the class off the envelope
       degrades and the fragment guard is the only tag check). Programs
       without a cast keep their guards: they are the only protection.
       No locked leg records a spent-reference intent, so the
       [skip_guard]+[spent_ref] build error cannot fire. Verdict
       equivalence rests on the twin batteries' malformed-context rows,
       which assert Reject on all artifacts. *)
    and outer_gate_covers : bool =
      c.purpose_gate <> None
      && D.class_on b Cabol_common.Check_policy.Purpose
    and share_fail ~fail ~top (k : C.term -> C.term) : C.term =
      if top then k fail
      else
        (* Lane 88 r34 (B7): the "shared_k_" stem enrolls the bound
           continuation in the sweep/codegen sharing gate
           (codegen_textual.ml: the profit test shares a multi-use
           "shared_k_" continuation as one lambda instead of a
           freshened copy per use). Without it every `or`-chained
           validity leg duplicates the rest of the chain per use
           site and compile time goes exponential.
           The dummy unit parameter keeps the binding lazy-sound: a
           0-arity TLetCont body would be evaluated eagerly at the
           strict apply site, running a possibly-failing [fail] on
           paths that never invoke it; the lambda takes effect only
           when applied (r34 verdict probe: 120 accept->reject flips
           without it). *)
        let fk = D.fresh b "shared_k_legfail" in
        let u = D.fresh b "shared_k_u" in
        C.TLetCont
          ( fk,
            [ u ],
            fail,
            k (B.Cps_builder.cont_app (D.span_of b) fk [ D.unit_t b ]) )

    and with_bool ~cond ~ok ~fail ~top : C.term =
      match cond with
      | Chk.E_signed_by { signer; sigs_field; sigs_name; at } ->
          let fail_absent =
            if top then rej at "pascard locked: datum beneficiary did not sign"
            else fail
          in
          D.proj_field_held b ~fields:ti_fields_var ~holders:ti_holders
            ~index:sigs_field (fun sigs_d ->
              D.expect_data_list b ~d:sigs_d
                ~reject:
                  (rej at
                     (Printf.sprintf
                        "pascard locked: malformed %s (want a Data list)"
                        sigs_name))
                (fun sigs ->
                  with_bytes_operand ~operand:signer ~at
                    ~reject_malformed:
                      (rej at
                         "pascard locked: malformed vesting datum (want \
                          Constr 0 [28-byte beneficiary; int deadline])")
                    (fun key ->
                      D.signatories_member b ~sigs_list:sigs ~key
                        ~reject_malformed:
                          (rej at
                             "pascard locked: malformed signatory (want \
                              28-byte hashes)")
                        ~reject_absent:fail_absent ok)))
      | Chk.E_starts_after
          { deadline; range_field; range_name; interval; strict; at } ->
          (* Lane 88 r34 (B1): decode the deadline operand BEFORE the
             bound test, the way the upper fences decode their bound
             before the PosInf test: every read datum/redeemer field is
             shape-checked on every path, so a malformed operand rejects
             even when the lower bound is the absent NegInf endpoint.
             Lane 88 r34 (B7): bind the leg-false continuation once — it
             feeds both the absent-bound branch and the comparison's
             reject branch, and splicing the raw enclosing continuation
             twice made `or`-chained validity legs double the term (and
             compile time) per leg. *)
          share_fail ~fail ~top (fun fail' ->
              let fail_early =
                if top then
                  rej at
                    (Printf.sprintf
                       "pascard locked: %s starts %s the datum deadline"
                       range_name
                       (if strict then "not strictly after" else "before"))
                else fail'
              in
              with_int_operand ~operand:deadline ~at
                ~reject_malformed:
                  (rej at
                     "pascard locked: malformed vesting datum (want \
                      Constr 0 [28-byte beneficiary; int deadline])")
                (fun ddl ->
                  D.proj_field_held b ~fields:ti_fields_var
                    ~holders:ti_holders ~index:range_field (fun range_d ->
                      D.with_effective_lower b ~range_d
                        ~range_tag:interval.Ep_schema.range_tag
                        ~bound_tag:interval.Ep_schema.bound_tag
                        ~finite_tag:interval.Ep_schema.finite_tag
                        ~closed_tag:interval.Ep_schema.closed_tag
                        ~reject_malformed:
                          (rej at
                             (Printf.sprintf
                                "pascard locked: malformed %s interval"
                                range_name))
                        (* Lane 88 r33 (A): no lower endpoint (NegInf) is
                           leg-false — the comparison against -inf is simply
                           false — so `or`/`not` compose by the field's
                           semantics instead of aborting the whole program. *)
                        ~infinite:fail_early
                        (fun eff ->
                          (* Capability 6: the strict leg compares the
                             deadline strictly below the effective lower
                             endpoint (the older route's PLt vs PLte). *)
                          compare_vars b
                            ~op:(if strict then Chk.Cmp_lt else Chk.Cmp_le)
                            ~left:ddl ~right:eff ~reject:fail_early ok))))
      | Chk.E_and { left; right; at = _ } ->
          with_bool ~cond:left
            ~ok:(with_bool ~cond:right ~ok ~fail ~top:false)
            ~fail ~top:false
      | Chk.E_or { left; right; at = _ } ->
          with_bool ~cond:left ~ok
            ~fail:(with_bool ~cond:right ~ok ~fail ~top:false)
            ~top:false
      | Chk.E_not { inner; at = _ } ->
          with_bool ~cond:inner ~ok:fail ~fail:ok ~top:false
      | Chk.E_paid { beneficiary; minimum; at; _ } ->
          (* Lane 88 (B1): the value leg honors the connective
             continuations exactly like the signer leg: a below-minimum
             verdict (or a wrong-purpose guard) runs [fail] under
             connectives; malformed shapes, overflow and the
             negative-minimum guard stay located rejects. *)
          share_fail ~fail ~top (fun fail' ->
              with_value_paid ~beneficiary ~minimum ~at ~ok ~fail:fail' ~top)
      | Chk.E_mints_one { at; _ } ->
          (* Lane 88 (B1): the mint leg honors the connective
             continuations: wrong quantity/count/absence (or a
             wrong-purpose guard) runs [fail]; the duplicate-policy
             entry stays a located reject (malformed Value). *)
          share_fail ~fail ~top (fun fail' ->
              with_mints_one ~at ~ok ~fail:fail' ~top)
      | Chk.E_mints_asset_at_least { symbol; token; bound; at; _ } ->
          (* Lane 88 r10 (twin 4, B1): the asset-mint leg honors the
             connective continuations like the mint legs: a
             below-bound minted quantity runs [fail]; malformed mint
             shapes and the negative-bound guard stay located
             rejects. The walk is the older route's own mint walk
             (same CPS builders), so verdicts match by
             construction. *)
          share_fail ~fail ~top (fun fail' ->
              with_mints_asset ~symbol ~token ~bound ~at ~ok ~fail:fail'
                ~top)
      | Chk.E_mints_asset_exactly { symbol; token; quantity; at; _ } ->
          (* Lane 88 r10 (twin 5, B1): the exact read honors the
             connective continuations like the at-least leg: a
             quantity deviation runs [fail]; malformed mint shapes
             stay located rejects. No non-negative guard: equality is
             not trivially true on the absent-asset zero, and a burn
             is a legitimate negative. *)
          share_fail ~fail ~top (fun fail' ->
              with_mints_exact ~symbol ~token ~quantity ~at ~ok ~fail:fail'
                ~top)
      | Chk.E_spends_asset_at_least { symbol; token; bound; at; _ } ->
          (* Lane 88 r10 (twin 6, B1): the input-side leg honors the
             connective continuations like the mint legs: a
             below-bound spent sum runs [fail]; malformed input shapes
             stay located rejects. The walk is the older route's own
             input-sum walk (same CPS builders), so verdicts match by
             construction. *)
          share_fail ~fail ~top (fun fail' ->
              with_spends_asset ~symbol ~token ~bound ~at ~ok ~fail:fail'
                ~top)
      | Chk.E_output_pays_asset { party; symbol; token; bound; at; _ } ->
          (* Lane 88 r10 (twin 7, B1): the per-output existence leg
             honors the connective continuations like the mint legs: a
             walk with no matching output runs [fail]; malformed output
             shapes stay located rejects. The walk is the older route's
             own existence walk (same CPS builders), so verdicts match
             by construction. *)
          share_fail ~fail ~top (fun fail' ->
              with_output_pays_asset ~party ~symbol ~token ~bound ~at ~ok
                ~fail:fail' ~top)
      | Chk.E_asset_paid { party; symbol; token; bound; at; _ } ->
          (* Lane 88 r10 (twin 8, B1): the every-output sum leg honors
             the connective continuations like the mint legs: a
             below-bound paid sum runs [fail]; malformed output shapes
             stay located rejects. The walk is the older route's own
             sum walk (same CPS builders), so verdicts match by
             construction. *)
          share_fail ~fail ~top (fun fail' ->
              with_asset_paid_to_at_least ~party ~symbol ~token ~bound ~at
                ~ok ~fail:fail' ~top)
      | Chk.E_own_hash { expected; at; _ } ->
          (* Lane 88 r10 (twin 9, B1): the own-hash leg honors the
             connective continuations like the mint legs: a credential
             mismatch runs [fail]; malformed shapes (unresolved own
             reference, PubKey credential, duplicate reference) stay
             located rejects. The walk is the older route's own
             own-credential walk (same CPS builders), so verdicts match
             by construction. *)
          share_fail ~fail ~top (fun fail' ->
              with_own_hash_is ~expected ~at ~ok ~fail:fail' ~top)
      | Chk.E_withdraws_from { cred; at; _ } ->
          (* Lane 88 r10 (twin 10, B1): the withdrawals presence leg
             honors the connective continuations: a missing entry runs
             [fail]; malformed shapes stay located rejects. The walk is
             the older route's own withdrawals walk (same CPS
             builders), so verdicts match by construction. *)
          share_fail ~fail ~top (fun fail' ->
              with_withdraws_from ~cred ~at ~ok ~fail:fail' ~top)
      | Chk.E_withdraws_at_least { cred; bound; at; _ } ->
          (* Lane 88 r10 (twin 10, B1): the withdrawals quantity leg
             honors the connective continuations: a missing entry or a
             below-minimum quantity runs [fail]; malformed shapes stay
             located rejects. Same shared walk as the presence leg. *)
          share_fail ~fail ~top (fun fail' ->
              with_withdraws_at_least ~cred ~bound ~at ~ok ~fail:fail' ~top)
      | Chk.E_ends_before { bound; at; _ } ->
          (* Lane 88 r10 (twin 11, B1): the strict upper-bound fence
             honors the connective continuations: a fence the effective
             upper endpoint misses runs [fail]; malformed shapes stay
             located rejects. The walk is the older route's own fence
             walk (same CPS builders), so verdicts match by
             construction. *)
          share_fail ~fail ~top (fun fail' ->
              with_ends_fence ~strict:true ~bound ~at ~ok ~fail:fail' ~top)
      | Chk.E_ends_at_or_before { bound; at; _ } ->
          (* Lane 88 r10 (twin 11, B1): the non-strict fence honors the
             same continuations as the strict one. *)
          share_fail ~fail ~top (fun fail' ->
              with_ends_fence ~strict:false ~bound ~at ~ok ~fail:fail' ~top)
      | Chk.E_output_pays_lovelace { party; bound; at; _ } ->
          (* Lane 88 r10 (twin 12, B1): the lovelace existence leg
             honors the connective continuations like the asset legs: a
             walk with no matching output runs [fail]; malformed output
             shapes stay located rejects. The walk is the older route's
             own existence walk (same CPS builders), so verdicts match
             by construction. *)
          share_fail ~fail ~top (fun fail' ->
              with_output_pays_lovelace ~party ~bound ~at ~ok
                ~fail:fail' ~top)
      | Chk.E_cert_kind_is { kind; at; _ } ->
          (* Lane 88 r10 (twin 13, B1): the certificate-kind leg
             honors the connective continuations: a tag mismatch runs
             [fail]; malformed shapes stay located rejects. The walk is
             the older route's own boundary walk (same CPS builders),
             so verdicts match by construction. *)
          share_fail ~fail ~top (fun fail' ->
              with_cert_kind_is ~kind ~at ~ok ~fail:fail' ~top)
      | Chk.E_cert_cred_is { cred; at; _ } ->
          (* Lane 88 r10 (twin 13, B1): the certificate-credential leg
             honors the same continuations as the kind leg. *)
          share_fail ~fail ~top (fun fail' ->
              with_cert_cred_is ~cred ~at ~ok ~fail:fail' ~top)
      | Chk.E_voter_kind_is { kind; at; _ } ->
          (* Lane 88 r10 (twin 13, B1): the voter-kind leg honors the
             connective continuations like the certificate-kind leg. *)
          share_fail ~fail ~top (fun fail' ->
              with_voter_kind_is ~kind ~at ~ok ~fail:fail' ~top)
      | Chk.E_voter_cred_is { cred; at; _ } ->
          (* Lane 88 r10 (twin 13, B1): the voter-credential leg honors
             the same continuations as the certificate-credential
             leg. *)
          share_fail ~fail ~top (fun fail' ->
              with_voter_cred_is ~cred ~at ~ok ~fail:fail' ~top)
      | Chk.E_proposal_action_is { kind; at; _ } ->
          (* Lane 88 r10 (twin 13, B1): the governance-action leg honors
             the connective continuations like the kind legs. *)
          share_fail ~fail ~top (fun fail' ->
              with_proposal_action_is ~kind ~at ~ok ~fail:fail' ~top)
      | Chk.E_proposal_deposit_at_least { bound; at; _ } ->
          (* Lane 88 r10 (twin 13, B1): the proposal-deposit leg honors
             the connective continuations: a below-minimum deposit runs
             [fail]; malformed shapes stay located rejects. *)
          share_fail ~fail ~top (fun fail' ->
              with_proposal_deposit_at_least ~bound ~at ~ok ~fail:fail'
                ~top)
      | Chk.E_authority { txid; index; at; _ } ->
          (* Lane 88 (B1): the authority leg honors the connective
             continuations: an absent reference (or a wrong-purpose
             guard) runs [fail]; the exactly-once duplicate stays a
             located reject. *)
          share_fail ~fail ~top (fun fail' ->
              with_authority_spent ~txid ~index ~at ~ok ~fail:fail' ~top)
      | Chk.E_threshold_count { bound; threshold; keys; at; _ } ->
          (* Lane 88 r10 (twin 3, B1): the threshold-count leg honors
             the connective continuations like the mint legs: a
             below-threshold count (or the walk's purpose guard) runs
             [fail]; malformed shapes and the overflow stay located
             rejects. *)
          share_fail ~fail ~top (fun fail' ->
              with_threshold_count ~bound ~threshold ~authorized:keys ~at ~ok
                ~fail:fail' ~top)
      | Chk.E_sha { digest; at } ->
          (* Lane 88 (B1): the sha256 leg honors the connective
             continuations: a digest mismatch runs [fail]; malformed
             shapes stay located rejects. *)
          share_fail ~fail ~top (fun fail' ->
              with_sha256 ~digest ~at ~ok ~fail:fail' ~top)
      | Chk.E_reward_cred_is { cred; at } ->
          (* Lane 88 (B1): the reward-credential leg honors the
             connective continuations: a well-formed-but-wrong variant
             or a bytes mismatch runs [fail]; the envelope, the
             Rewarding tag check (ADDENDUM 6(3): dead after the checked
             cast) and malformed-operand rejects stay located. *)
          share_fail ~fail ~top (fun fail' ->
              with_reward_cred_is ~cred ~at ~ok ~fail:fail' ~top)
      | Chk.E_sha256_of { preimage; digest; at } ->
          (* Lane 88 (B1): the explicit-preimage sha256 leg honors the
             connective continuations like the whole-redeemer leg. *)
          share_fail ~fail ~top (fun fail' ->
              with_sha256of ~preimage ~digest ~at ~ok ~fail:fail' ~top)
      | Chk.E_cmp { op; left; right; at } ->
          let reject_malformed =
            rej at "pascard locked: malformed comparison operand"
          in
          if Chk.operand_is_bytes left then
            (* Capability 2: the checker guarantees both sides are
               bytes; PEqualsByteString is total, so only the verdict
               (not a fault) separates match from mismatch. *)
            with_bytes_operand ~operand:left ~at ~reject_malformed (fun l ->
                with_bytes_operand ~operand:right ~at ~reject_malformed
                  (fun r ->
                    compare_bytes_vars b ~op ~left:l ~right:r ~reject:fail
                      ok))
          else
            with_int_operand ~operand:left ~at ~reject_malformed (fun l ->
                with_int_operand ~operand:right ~at ~reject_malformed
                  (fun r ->
                    compare_vars b ~op ~left:l ~right:r ~reject:fail ok))
    (* One policy statement; [next] builds the continuation. *)
    and with_policy_stmt ~stmt (next : unit -> C.term) : C.term =
      match stmt with
      | Chk.P_require { cond; at } ->
          with_bool ~cond ~ok:(next ())
            ~fail:(rej at "pascard locked: requirement failed")
            ~top:true
      | Chk.P_if { cond; then_p; else_p; at = _ } ->
          with_bool ~cond
            ~ok:(with_single ~stmt:then_p)
            ~fail:
              (match else_p with
              | Some else_p -> with_single ~stmt:else_p
              | None -> next ())
            ~top:false
      | Chk.P_case { redeemer_field; redeemer_name = _; arms; int_case; at } ->
          (* Redeemer dispatch over the context: project the redeemer
             field, unConstrData it, compare the tag arm by arm in
             ascending order, gate each matching arm on the empty field
             list, and reject unmatched redeemers. Capability-1 arms
             read no redeemer fields, so the R-P exact arity is 0 for
             every arm. Same prims (PUnConstrData/PFstPair/PSndPair/PEq/
             PTailList-free null check) and the same fault/reject shape
             as the older route's constr dispatch walk. *)
          let fail_unknown = rej at "pascard locked: unknown redeemer" in
          (* Capability 12: integer-tag dispatch. Same shape as the
             backend integer walk ([dispatch_redeemer_int_core]: unIData
             the raw redeemer, compare each tag in ascending order,
             reject unmatched): a non-integer redeemer faults in the
             bare unIData exactly like the older route, and a matched
             arm runs with no field gate (the arm binds no fields). *)
          let with_exact_empty ~fields body =
            let nk = D.fresh b "ren" and nv = D.fresh b "re" in
            C.TLetCont
              ( nk,
                [ nv ],
                C.TIf (D.v b nv, body, fail_unknown),
                C.TPrimApp (C.PNullList, [ D.v b fields ], nk) )
          in
          let rec with_arm_body ~stmts (next_outer : unit -> C.term) =
            match stmts with
            | [] -> next_outer ()
            | s :: rest ->
                with_policy_stmt ~stmt:s (fun () ->
                    with_arm_body ~stmts:rest next_outer)
          in
          (* Capability 12: integer-tag dispatch. Same shape as the
             backend integer walk ([dispatch_redeemer_int_core]: unIData
             the raw redeemer, compare each tag in ascending order,
             reject unmatched): a non-integer redeemer faults in the
             bare unIData exactly like the older route, and a matched
             arm runs with no field gate (the arm binds no fields). *)
          let rec dispatch_int redeemer_n = function
            | [] -> fail_unknown
            | (arm : Chk.case_arm) :: rest ->
                let enter = with_arm_body ~stmts:arm.Chk.arm_body next in
                let eq_k = D.fresh b "rik" and eq = D.fresh b "rie" in
                C.TLetCont
                  ( eq_k,
                    [ eq ],
                    C.TIf (D.v b eq, enter, dispatch_int redeemer_n rest),
                    C.TPrimApp
                      ( C.PEq,
                        [ D.v b redeemer_n; D.i b arm.Chk.arm_tag ],
                        eq_k ) )
          in
          let rec dispatch redeemer_d tag fields = function
            | [] -> fail_unknown
            | (arm : Chk.case_arm) :: rest ->
                (* Capability 10: an arm that binds fields gates on the
                   exact tag AND arity (re-walking the redeemer with the
                   shared exact-Constr check, like the older R-P
                   route's exact-list gate); a field-less arm keeps the
                   bare-action ABI (the empty-list gate, byte for byte
                   the capability-1 walk). *)
                let enter =
                  if arm.Chk.arm_arity = 0 then
                    with_exact_empty ~fields
                      (with_arm_body ~stmts:arm.Chk.arm_body next)
                  else
                    D.expect_constr_exact b ~d:redeemer_d
                      ~tag:arm.Chk.arm_tag ~arity:arm.Chk.arm_arity
                      ~reject:fail_unknown (fun _fields ->
                        with_arm_body ~stmts:arm.Chk.arm_body next)
                in
                let eq_k = D.fresh b "rtk" and eq = D.fresh b "rte" in
                C.TLetCont
                  ( eq_k,
                    [ eq ],
                    C.TIf
                      (D.v b eq, enter, dispatch redeemer_d tag fields rest),
                    C.TPrimApp (C.PEq, [ D.v b tag; D.i b arm.Chk.arm_tag ], eq_k)
                  )
          in
          let ordered =
            List.sort
              (fun (a : Chk.case_arm) (b' : Chk.case_arm) ->
                compare a.Chk.arm_tag b'.Chk.arm_tag)
              arms
          in
          D.un_constr b ~scrut:c.ctx_var (fun _ctx_tag ctx_fields ->
              D.proj_field b ~fields:ctx_fields ~index:redeemer_field
                (fun redeemer_d ->
                if int_case then
                  D.un_int b ~d:redeemer_d (fun redeemer_n ->
                      dispatch_int redeemer_n ordered)
                else
                  D.un_constr b ~scrut:redeemer_d (fun tag fields ->
                      dispatch redeemer_d tag fields ordered)))
      | Chk.P_accept at -> located at (B.Cps_builder.halt b.sp (D.unit_t b))
      | Chk.P_reject at -> rej at "pascard locked: reject"
    and with_single ~stmt : C.term =
      with_policy_stmt ~stmt (fun () ->
          located c.ctx_at (B.Cps_builder.halt b.sp (D.unit_t b)))
    and with_policy = function
      | [] -> located c.ctx_at (B.Cps_builder.halt b.sp (D.unit_t b))
      | stmt :: rest ->
          with_policy_stmt ~stmt (fun () -> with_policy rest)
    in
    let policy_term = with_policy c.policy in
    let with_txinfo_stage txinfo_d (body : unit -> C.term) : C.term =
      if not c.needs_tx then body ()
      else
        D.with_txinfo b ~tails:ti_holders ~txinfo_d
          ~tag:schema.Ep_schema.tx_tag ~arity:schema.Ep_schema.tx_arity
          ~reject:
            (rej c.ctx_at
               (Printf.sprintf
                  "pascard locked: malformed %s (want Constr %d with %d \
                   fields)"
                  schema.Ep_schema.tx_name schema.Ep_schema.tx_tag
                  schema.Ep_schema.tx_arity))
          (fun ti_fields ->
            C.TLet
              ( ti_fields_var,
                D.v b ti_fields,
                (* Rebind under the fixed name the legs use. *)
                (let _ = ti_fields in
                 body ())))
    in
    let cast_failed ~at cast_name =
      rej at
        (Printf.sprintf "pascard locked: %s cast to %s.%s failed"
           schema.Ep_schema.variant_name schema.Ep_schema.unit_name
           cast_name)
    in
    let with_datum_stage ~gate:(gate : Ep_schema.gate) ~cast_name ~cast_at
        ~datum:(datum : Chk.datum_need) ~scriptinfo_d
        (body : unit -> C.term) : C.term =
      D.with_scriptinfo_tails b ~scriptinfo_d ~tag:gate.gate_tag
        ~arity:gate.gate_arity ~reject:(cast_failed ~at:cast_at cast_name)
        (fun si_fields si_tails ->
          let with_envelope_and_record () =
            D.proj_field_from b ~fields:si_fields ~tails:si_tails
              ~index:datum.opt_index (fun maybe_d ->
                D.with_datum_envelope b ~maybe_d
                  ~nothing_tag:datum.opt_nothing_tag
                  ~just_tag:datum.opt_just_tag
                  ~reject_nothing:
                    (rej datum.at
                       (Printf.sprintf "pascard locked: datum is %s (absent)"
                          datum.opt_nothing_name))
                  ~reject_malformed:
                    (rej datum.at
                       (Printf.sprintf
                          "pascard locked: malformed vesting datum envelope \
                           (want %s with one field)"
                          datum.opt_just_name))
                  (fun datum_d ->
                    D.with_datum_record_tails b ~datum_d ~tag:datum.tag
                      ~arity:(List.length datum.layout)
                      ~reject:
                        (rej datum.at
                           "pascard locked: malformed vesting datum (want \
                            Constr 0 [28-byte beneficiary; int deadline])")
                      (fun fields datum_tails ->
                        D.bind_tail_aliases b ~tails:datum_tails
                          ~wants:datum_holders (fun () ->
                            C.TLet
                              ( datum_fields_var,
                                D.v b fields,
                                (let _ = fields in
                                 body ()))))))
          in
          let rec check_rest = function
            | _
              when not
                     (D.class_on b Cabol_common.Check_policy.Ledger_context)
              ->
                with_envelope_and_record ()
            | [] -> with_envelope_and_record ()
            | (index, check) :: rest -> (
                let reject_check =
                  match check with
                  | Ep_schema.Check_record record ->
                      rej datum.at
                        (Printf.sprintf
                           "pascard locked: malformed %s (want Constr %d \
                            with %d fields)"
                           record.name record.tag
                           (List.length record.kinds))
                  | Ep_schema.Check_scalar _ ->
                      rej datum.at
                        (Printf.sprintf "pascard locked: malformed %s payload"
                           cast_name)
                in
                D.proj_field_from b ~fields:si_fields ~tails:si_tails ~index
                  (fun field_d ->
                    match check with
                    | Ep_schema.Check_scalar Ep_schema.K_bytes ->
                        D.expect_bytes b ~d:field_d ~reject:reject_check
                          (fun _ -> check_rest rest)
                    | Ep_schema.Check_scalar Ep_schema.K_int ->
                        D.expect_int b ~d:field_d ~reject:reject_check
                          (fun _ -> check_rest rest)
                    | Ep_schema.Check_scalar Ep_schema.K_bytes28 ->
                        D.expect_bytes28 b ~d:field_d ~reject:reject_check
                          (fun _ -> check_rest rest)
                    | Ep_schema.Check_scalar Ep_schema.K_data ->
                        check_rest rest
                    | Ep_schema.Check_record record ->
                        D.expect_record b ~d:field_d ~tag:record.tag
                          ~kinds:record.kinds ~reject:reject_check (fun () ->
                            check_rest rest)))
          in
          check_rest datum.checks)
    in
    let with_named_stage ~purpose ~at ~gate:(gate : Ep_schema.gate)
        ~scriptinfo_d (body : unit -> C.term) : C.term =
      D.with_scriptinfo_tails b ~scriptinfo_d ~tag:gate.gate_tag
        ~arity:gate.gate_arity
        ~reject:
          (cast_failed ~at (U.purpose_type_name purpose))
        (fun si_fields si_tails ->
          (* Lane 48r2 S1/S3: table-driven nested payload shapes run after
             the scalar kinds, under the same ledger-context guard. *)
          let rec check_nested = function
            | [] -> body ()
            | _ :: rest
              when not
                     (D.class_on b
                        Cabol_common.Check_policy.Scriptinfo_payload) ->
                (* Lane 57: scriptinfo-payload off drops the nested
                   payload shapes; the scalar legs above still follow
                   their own families. *)
                check_nested rest
            | (index, nested) :: rest ->
                let reject_malformed =
                  rej at
                    (Printf.sprintf
                       "pascard locked: malformed %s payload"
                       (U.purpose_type_name purpose))
                in
                D.proj_field_from b ~fields:si_fields ~tails:si_tails ~index
                  (fun field_d ->
                    D.expect_pp_nested b ~d:field_d ~nested
                      ~reject:reject_malformed (fun () ->
                      check_nested rest))
          in
          let rec check_payload = function
            | _
              when not
                     (D.class_on b Cabol_common.Check_policy.Ledger_context)
              ->
                body ()
            | [] -> check_nested gate.Ep_schema.gate_nested
            | (index, kind) :: rest -> (
                let reject_malformed =
                  rej at
                    (Printf.sprintf
                       "pascard locked: malformed %s payload"
                       (U.purpose_type_name purpose))
                in
                D.proj_field_from b ~fields:si_fields ~tails:si_tails ~index
                  (fun field_d ->
                    match kind with
                    | Ep_schema.K_bytes ->
                        D.expect_bytes b ~d:field_d ~reject:reject_malformed
                          (fun _ -> check_payload rest)
                    | Ep_schema.K_int ->
                        D.expect_int b ~d:field_d ~reject:reject_malformed
                          (fun _ -> check_payload rest)
                    | Ep_schema.K_bytes28 ->
                        D.expect_bytes28 b ~d:field_d ~reject:reject_malformed
                          (fun _ -> check_payload rest)
                    | Ep_schema.K_data -> check_payload rest))
          in
          check_payload gate.gate_payload)
    in
    let body =
      D.with_scriptcontext b ~ctx:c.ctx_var ~tag:schema.Ep_schema.ctx_tag
        ~tx_idx:schema.Ep_schema.tx_field ~si_idx:schema.Ep_schema.si_field
        ~reject:
          (rej c.ctx_at
             (Printf.sprintf
                "pascard locked: malformed %s (want Constr %d with 3 fields)"
                schema.Ep_schema.ctx_name schema.Ep_schema.ctx_tag))
        (fun txinfo_d scriptinfo_d ->
          match (c.purpose_gate, c.datum) with
          | None, None ->
              (* R2 (user decision 2026-11-12): the ScriptInfo must be a
                 constructor; its tag, arity and payload stay raw. D2 is
                 the helper's own: a named check at -O0/-O1, the guarded
                 unwrap's fault at default/O3. Ledger-context off keeps
                 the MAIN raw bind. *)
              if D.class_on b Cabol_common.Check_policy.Ledger_context
              then
                D.expect_data_tag ~unwraps:true b ~d:scriptinfo_d ~want:0
                  ~reject:
                    (rej c.ctx_at
                       "pascard locked: malformed ScriptInfo (want Constr)")
                  (fun _ -> with_txinfo_stage txinfo_d (fun () -> policy_term))
              else with_txinfo_stage txinfo_d (fun () -> policy_term)
          | Some (purpose, pspan, gate), Some datum ->
              with_datum_stage ~gate
                ~cast_name:(U.purpose_type_name purpose)
                ~cast_at:pspan ~datum ~scriptinfo_d (fun () ->
                  with_txinfo_stage txinfo_d (fun () -> policy_term))
          | Some (purpose, at, gate), None ->
              with_named_stage ~purpose ~at ~gate ~scriptinfo_d (fun () ->
                  with_txinfo_stage txinfo_d (fun () -> policy_term))
          | _, Some _ ->
              (* A datum need always rides with a gate: the datum cast
                 requires a bound script var, and R2 Datum reads are
                 refused at check. *)
              failwith "ep_lower: datum need without a gate")
    in
    (* Script parameters are the leading binders, in declaration order,
       above the context (the backend's binder-order law). A read
       parameter is decoded by its type, as a datum field of that type
       is; a value of the wrong shape runs the located reject. *)
    let rec decode_params ps (k : unit -> C.term) : C.term =
      match ps with
      | [] -> k ()
      | (p : Chk.checked_param) :: rest when p.cp_used -> (
          let pv = param_var p.cp_name in
          let bind_rest bs =
            C.TLet (pv, D.v b bs, decode_params rest k)
          in
          match p.cp_pty with
          | Chk.P_pkh ->
              D.expect_bytes28 b ~d:p.cp_name
                ~reject:
                  (rej p.cp_at
                     (Printf.sprintf
                        "pascard locked: malformed script parameter %s (want \
                         a 28-byte PaymentKeyHash)"
                        p.cp_name))
                bind_rest
          | Chk.P_int ->
              D.expect_int b ~d:p.cp_name
                ~reject:
                  (rej p.cp_at
                     (Printf.sprintf
                        "pascard locked: malformed script parameter %s (want \
                         an Integer)"
                        p.cp_name))
                bind_rest
          | Chk.P_data -> decode_params rest k)
      | _ :: rest -> decode_params rest k
    in
    B.Cps_builder.program ~name:c.name
      ~params:(List.map (fun (p : Chk.checked_param) -> p.cp_name) c.script_params
               @ [ c.ctx_var ])
      ~body:(decode_params c.script_params (fun () -> body))
      ()
