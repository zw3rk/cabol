(* T-P lane (gap-closure 2026-10-03) — pascard validity UPPER-bound fences.

   Lowers the two sanctioned upper-bound fences ([Context.Validity.EndsBefore]
   and [Context.Validity.EndsAtOrBefore]) from the typed P5 program straight
   to CPS terms. This lane lives in pascard because the backend fragment
   module is closed (no raw-term constructor is exposed) and [src/backend] is
   outside the lane's ACL — the recorded V-P posture. The walk is the exact
   mirror image of the backend's [validity_starts_core] on the REAL Plutus
   V3 interval (sharing the small CPS walk builders with the V-P module,
   which is library-private to this tree):

   - ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo] (3 fields);
   - TxInfo field 7 is the validity range ([Cabol_common.Plutus_v3.TxInfo]);
   - Interval  = Constr 0 [LowerBound, UpperBound];
   - Bound     = Constr 0 [Extended, Closure];
   - Extended  = NegInf (Constr 0 []) | Finite (Constr 1 [POSIXTime])
               | PosInf (Constr 2 []);
   - Closure   = False (Constr 0 []) | True (Constr 1 []). The walk
                 checks constructor kind, then zero fields, then the tag.
                 Tag 0 is open and tag 1 is closed. A malformed kind, a
                 non-empty field list, or any other tag is the explicit
                 reject.

   Only a FINITE upper bound is decodable. The infinite-upper-bound corner
   is leg-FALSE BY THE FENCE (lane 88 r33 (A)): a PosInf upper bound (the
   default open-ended transaction interval) leaves the fence false through
   the leg-false continuation — never a wall-clock read, never a sentinel —
   so `or`/`not` compose by the field's semantics. The degenerate NegInf
   upper bound still rejects.

   The closure boolean is honored with the kernel interval.ml
   effective-endpoint semantics the backend walk uses: a closed upper
   bound [t] means "valid through t" (effective upper endpoint [t]); a
   strict (open) bound means the interval really ends at [t-1]. So
   [EndsAtOrBefore(b)] accepts iff [eff <= b] and [EndsBefore(b)] accepts
   iff [eff < b]. A malformed closure (wrong kind, a field, or a tag
   other than 0 or 1) is the explicit reject. A wrong bound or extended
   tag rejects the leg. An undecodable POSIXTime errors the UPLC builtin.

   Both fences lower as ONE pascard-side residual for the whole program, so
   — exactly like the V-P value predicates — a program carries fences only:
   mixing with legacy fragment legs or value predicates refuses located
   (PASC-P5-E025). Composition needs the backend fragment seam (lane S-C);
   that is a lane-ACL finding, not a semantics decision. Redeemer operand
   reads refuse located too (the V-P posture). The fence route is
   Spending-gated like its Starts* mirrors on the canonical route, under
   the source-wins effective-purpose convention. *)

module S = Surface_ast
module P = Pascore
module C = Cabol_cps.Cps_ast
module B = Cabol_backend
module P3 = Cabol_common.Plutus_v3

(* The V-P lane's CPS walk builders and shared diagnostics are
   library-private to this tree; the fence walk reuses them instead of
   duplicating the primitives (one walk idiom, one diagnostic shape). *)
module Vp = Value_predicates

open Cabol_backend

let ( let* ) = Result.bind

let language_id = "pascard"
let language_version = "2"

(* PASC-P5-E025: fence-route placement/composition refusals (the V-P
   placement law). Every refusal is fail-closed and located. *)
let placement_code = "PASC-P5-E025"

let unsupported_redeemer ~(field : int option) : string =
  match field with
  | Some index ->
      Printf.sprintf
        "the redeemer field %d is unsupported in this position: validity \
         upper fences cannot consume redeemer operands (unsupported \
         teaching lowering)"
        index
  | None ->
      "the redeemer tag is unsupported in this position: validity upper \
       fences cannot consume redeemer operands (unsupported teaching \
       lowering)"

let is_ends_predicate = function
  | P.V2_validity_ends_before _ | P.V2_validity_ends_at_or_before _ -> true
  | _ -> false

type scan =
  | No_ends_fences
  | Route_ends
  | Refuse of S.span * string

(** Route decision for the upper-bound fence lane: any fence anywhere in
    the program claims the program for this route (so a misplaced use gets
    this lane's located refusal instead of a generic downstream failure);
    only a flat body of fence guards + accept is [Route_ends]. Mirrors
    [Value_predicates.scan_program]. *)
let scan_program (program : P.v2_program) : scan =
  let rec first_ends_pred = function
    | [] -> None
    | P.V2_require (pred, span) :: rest ->
        if is_ends_predicate pred then Some span else first_ends_pred rest
    | P.V2_accept _ :: rest -> first_ends_pred rest
    | P.V2_case { arms; default; _ } :: rest -> (
        let in_body stmts = first_ends_pred stmts in
        let arm_hit =
          List.find_map (fun (arm : P.v2_case_arm) -> in_body arm.P.body) arms
        in
        (match arm_hit with
         | Some span -> Some span
         | None -> (
             match in_body default with
             | Some span -> Some span
             | None -> first_ends_pred rest)))
  in
  let anywhere = first_ends_pred program.P.body in
  match anywhere with
  | None -> No_ends_fences
  | Some _ -> (
      (* The program claims the fence route. Refuse anything but a flat
         fences-only body. *)
      let nested_hit =
        let rec walk = function
          | [] -> None
          | P.V2_case { arms; default; _ } :: rest -> (
              let in_stmts stmts = first_ends_pred stmts in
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
              "validity upper fences are flat-body require guards: this use \
               sits under case dispatch, which the fence route does not wire \
               (PASC-P5-E025); place the require at the program's top level" )
      | None -> (
          let rec offending = function
            | [] -> None
            | P.V2_require (pred, _rspan) :: rest when is_ends_predicate pred ->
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
                    "%s cannot compose with validity upper fences on this \
                     route: the fences lower as one pascard-side residual, \
                     so a program carries validity upper fences only \
                     (composition needs the backend fragment seam — the \
                     W1-recorded lane-ACL finding, S-C scope)" what )
          | None -> Route_ends))

(* ------------------------------------------------------------------ *)
(* Diagnostics                                                         *)
(* ------------------------------------------------------------------ *)

let error_outcome diagnostics : B.Compile.compile_outcome =
  { B.Compile.artifacts = None; diagnostics }

(** The effective purpose under the repo's source-wins convention (DEF-H-07)
    — shared with the V-P route. *)
let effective_purpose = Vp.effective_purpose

let purpose_diagnostics
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    (program : P.v2_program) : B.Diagnostic.t list =
  match effective_purpose ~purpose program with
  | Cabol_kernel.Script_context.Spending -> []
  | _ ->
      [
        Vp.located_diagnostic ~code:"PASC-P5-E013" ~span:program.P.span
          ~message:"v2 canonical residuals support only Spending purpose";
      ]

(** Datum [Integer] fields the fences read, dedup'd in use order. *)
let fence_int_fields (body : (P.v2_predicate * S.span) list) : string list =
  let add acc field =
    if List.mem field acc then acc else acc @ [ field ]
  in
  List.filter_map
    (fun (pred, _) ->
      match pred with
      | P.V2_validity_ends_before { bound = P.Int_datum field; _ } -> Some field
      | P.V2_validity_ends_at_or_before { bound = P.Int_datum field; _ } ->
          Some field
      | _ -> None)
    body
  |> List.fold_left add []

(** Every datum operand must index into the declared datum record; a
    redeemer read refuses located (the V-P posture). *)
let check_fence_operands ~records (body : (P.v2_predicate * S.span) list) :
    B.Diagnostic.t list =
  List.concat_map
    (fun (pred, span) ->
      let check_int (op : P.int_operand) =
        match op with
        | P.Int_datum field -> (
            match Vp.datum_field_index ~records field with
            | Ok _ -> []
            | Error message ->
                [ Vp.located_diagnostic ~code:placement_code ~span ~message ])
        | P.Int_lit _ -> []
        | P.Int_arith { span = arith_span; _ } ->
            (* Controller ruling (mp merge, Option A): arithmetic operands in
               validity upper fence bounds refuse located, fail-closed; the
               fence surface stays atom operands (dynamic arith deadlines
               are a recorded follow-up, not restructured at merge). *)
            [
              Vp.located_diagnostic ~code:placement_code ~span:arith_span
                ~message:
                  "arithmetic operands are unsupported in validity upper                    fence bounds";
            ]
        | P.Int_redeemer_field { index; index_span; _ } ->
            [
              Vp.located_diagnostic ~code:placement_code ~span:index_span
                ~message:(unsupported_redeemer ~field:(Some index));
            ]
        | P.Int_output_datum_field { output_span; _ }
        | P.Int_output_datum_tag { output_span; _ } ->
            (* D-P output-datum reads in fence bounds refuse located too —
               same fail-closed posture as the arith ruling (mp merge,
               Option A); the fence surface stays atom operands. *)
            [
              Vp.located_diagnostic ~code:placement_code ~span:output_span
                ~message:
                  "output-datum reads are unsupported in validity upper \
                   fence bounds";
            ]
        | P.Int_redeemer_tag index_span ->
            [
              Vp.located_diagnostic ~code:placement_code ~span:index_span
                ~message:(unsupported_redeemer ~field:None);
            ]
      in
      match pred with
      | P.V2_validity_ends_before { bound; _ } -> check_int bound
      | P.V2_validity_ends_at_or_before { bound; _ } -> check_int bound
      | _ -> [])
    body

(* ------------------------------------------------------------------ *)
(* The CPS walk — the upper-bound mirror of validity_starts_core       *)
(* ------------------------------------------------------------------ *)

let rec ends_upper_core b ~strict ~context_var ~bound_term ~reject ~leg_false
    ~success : C.term =
  (* Lane 88 r34 (B7): [success] and [leg_false] each splice into two
     verdict sites below (the open/closed endpoint branches and the
     absent-bound branch). Bind each once so an enclosing chain (the
     fence route's sequential requires, or an `or` of fences) is
     referenced, not duplicated, at each site: splicing the raw
     continuation twice doubled the term — and compile time — per
     chained fence. A 0-arity continuation application is a pure jump,
     so verdicts are unchanged. The "shared_k_" stem enrolls the
     binding in the sweep/codegen sharing gate, so the two use sites
     share one lambda instead of a freshened copy each. *)
  let share t k =
    (* Same "shared_k_" gate as ep_lower share_fail: without it the
       two use sites below each get a freshened copy of the rest of
       the chain and `or`-chained fences go exponential. The dummy
       unit parameter keeps the binding lazy-sound (a 0-arity body
       would run eagerly at the strict apply site). *)
    let fk = Vp.fresh b "shared_k_vu" in
    let u = Vp.fresh b "shared_k_u" in
    C.TLetCont (fk, [ u ], t, k (C.TContApp (fk, [ Vp.unit_t b ])))
  in
  share leg_false (fun leg_false ->
      share success (fun success ->
          ends_upper_core_shared b ~strict ~context_var ~bound_term ~reject
            ~leg_false ~success))

and ends_upper_core_shared b ~strict ~context_var ~bound_term ~reject
    ~leg_false ~success : C.term =
  (* [compare eff] against the fence bound, then success/leg_false:
     strict is [eff < bound], non-strict is [eff <= bound]. A missed
     fence runs [leg_false] (the B1 verdict site); malformed shapes
     stay located rejects. *)
  let compare_eff eff =
    let cmp_k = Vp.fresh b "vu_cmp" in
    let met = Vp.fresh b "vu_met" in
    Vp.lc b cmp_k [ met ]
      (C.TIf (Vp.v b met, success, leg_false))
      (C.TPrimApp
         ( (if strict then C.PLt else C.PLte),
           [ Vp.v b eff; bound_term ],
           cmp_k ))
  in
  (* Finite = Constr 1 [POSIXTime]: unwrap the value list, UnIData the
     integer, then apply the closure-honoring effective endpoint. *)
  let decode_upper_value ~closure_data ext_fields =
    (* [proj_field] yields the Finite payload's POSIXTime Data term
       directly (the backend walk takes the same head of the constructor
       fields list). *)
    Vp.proj_field b ~fields:ext_fields
      ~index:P3.Interval.Extended.finite_value_idx (fun posix_d ->
        Vp.un_int b ~d:posix_d (fun upper_val ->
          (* Kind, then the one unConstrData pair, then zero fields, then
             the tag. The tag comparison below is unchanged. *)
          Ep_decode.expect_data_tag b ~d:closure_data ~want:0 ~reject
            (fun pair ->
              Vp.un_constr_pair b ~pair (fun closure_tag cfields ->
                Ep_decode.check_list_len b ~xs:cfields ~n:0 ~reject
                  (fun () ->
                   (* Closure is Constr 0 [] (open: effective [t - 1]) or
                      Constr 1 [] (closed: effective [t]). Any other tag
                      is the explicit reject. For a closure taken from a
                      CBOR-decoded ledger ScriptContext the alternative is
                      an unsigned word (decodeWord64), so [tag < 2] admits
                      exactly 0 and 1 on those contexts. This is not a claim
                      about every Data value or every constrData variant. *)
                   let rng_k = Vp.fresh b "vu_rng" in
                   let in_range = Vp.fresh b "vu_in" in
                   let cl_k = Vp.fresh b "vu_cl" in
                   let closed = Vp.fresh b "vu_closed" in
                   let sub_k = Vp.fresh b "vu_sub" in
                   let eff = Vp.fresh b "vu_eff" in
                   let closed_or_open =
                     Vp.lc b cl_k [ closed ]
                       (C.TIf
                          ( Vp.v b closed,
                            compare_eff upper_val,
                            Vp.lc b sub_k [ eff ] (compare_eff eff)
                              (C.TPrimApp
                                 ( C.PSub,
                                   [ Vp.v b upper_val; Vp.i b 1 ],
                                   sub_k )) ))
                       (C.TPrimApp
                          ( C.PEq, [ Vp.v b closure_tag; Vp.i b 1 ], cl_k ))
                   in
                   Vp.lc b rng_k [ in_range ]
                     (C.TIf (Vp.v b in_range, closed_or_open, reject))
                     (C.TPrimApp
                        ( C.PLt, [ Vp.v b closure_tag; Vp.i b 2 ], rng_k )))))))
  in
  (* UpperBound = Constr 0 [Extended, Closure]: decode both sides and
     demand the Extended side be FINITE (tag 1). Lane 88 r33 (A): a
     PosInf (2) upper bound — the default open-ended transaction — is
     leg-FALSE (the fence against +inf never holds), never wall-clock,
     never a sentinel, so `or`/`not` compose by the field's semantics.
     The degenerate NegInf (0) upper bound and unknown tags still
     reject. *)
  let decode_bound upper_data =
    Vp.expect_constr b ~scrut:upper_data
      ~tag:P3.Interval.Bound.constr_tag ~reject (fun bound_fields ->
        Vp.proj_field b ~fields:bound_fields
          ~index:P3.Interval.Bound.extended_idx (fun ext_data ->
            Vp.proj_field b ~fields:bound_fields
              ~index:P3.Interval.Bound.closure_idx (fun closure_data ->
                Vp.un_constr b ~scrut:ext_data (fun ext_tag ext_fields ->
                    let fin_k = Vp.fresh b "vu_fin" in
                    let finite = Vp.fresh b "vu_isfin" in
                    let pos_k = Vp.fresh b "vu_pi" in
                    let is_pos = Vp.fresh b "vu_piv" in
                    let pos_inf_else_reject =
                      Vp.lc b pos_k [ is_pos ]
                        (C.TIf (Vp.v b is_pos, leg_false, reject))
                        (C.TPrimApp
                           ( C.PEq,
                             [
                               Vp.v b ext_tag;
                               Vp.i b P3.Interval.Extended.pos_inf_tag;
                             ],
                             pos_k ))
                    in
                    Vp.lc b fin_k [ finite ]
                      (C.TIf
                         ( Vp.v b finite,
                           decode_upper_value ~closure_data ext_fields,
                           pos_inf_else_reject ))
                      (C.TPrimApp
                         ( C.PEq,
                           [
                             Vp.v b ext_tag;
                             Vp.i b P3.Interval.Extended.finite_tag;
                           ],
                           fin_k ))))))
  in
  Vp.txinfo_fields b ~context_var ~reject (fun ti_fields ->
      Vp.proj_field b ~fields:ti_fields ~index:P3.TxInfo.valid_range
        (fun range_data ->
          (* [proj_field] unwraps the field: [range_data] IS the Interval
             Constr (the backend walk reaches it with tails + PHeadList on
             the TxInfo fields list — the same projection). *)
          let range_body range_data =
            Vp.expect_constr b ~scrut:range_data
              ~tag:P3.Interval.constr_tag ~reject (fun range_fields ->
                (* Exact two-field arity, mirroring the backend's walk:
                   tails×2 then a null check, so a malformed encoding
                   rejects instead of traversing attacker-supplied excess
                   fields. *)
                let t1_k = Vp.fresh b "vu_t1" in
                let t1 = Vp.fresh b "vu_t1_v" in
                let t2_k = Vp.fresh b "vu_t2" in
                let t2 = Vp.fresh b "vu_t2_v" in
                let null_k = Vp.fresh b "vu_null" in
                let is_null = Vp.fresh b "vu_isnull" in
                let arity_body =
                  Vp.lc b null_k [ is_null ]
                    (C.TIf
                       ( Vp.v b is_null,
                         Vp.proj_field b ~fields:range_fields
                           ~index:P3.Interval.upper_bound_idx decode_bound,
                         reject ))
                    (C.TPrimApp (C.PNullList, [ Vp.v b t2 ], null_k))
                in
                let tail2_body =
                  Vp.lc b t2_k [ t2 ] arity_body
                    (C.TPrimApp (C.PTailList, [ Vp.v b t1 ], t2_k))
                in
                Vp.lc b t1_k [ t1 ] tail2_body
                  (C.TPrimApp
                     (C.PTailList, [ Vp.v b range_fields ], t1_k)))
          in
          range_body range_data))

let ends_leg b ~context_var ~(operands : Vp.operands) ~span ~strict
    ~(bound : P.int_operand)
    ~reject_message ~success : (C.term, B.Diagnostic.t) result =
  let* bound_int =
    match Vp.int_operand_term ~int_vars:operands.int_vars bound with
    | Ok term -> Ok term
    | Error message ->
        Error
          (Vp.located_diagnostic ~code:Vp.placement_code ~span ~message)
  in
  let reject = Vp.reject_t b reject_message in
  let term =
    ends_upper_core b ~strict ~context_var
      ~bound_term:(Vp.int_term_of b bound_int)
      ~reject ~leg_false:reject ~success
  in
  Ok (C.TLocated (Vp.loc_of_span span, term))

(* ------------------------------------------------------------------ *)
(* Program assembly                                                    *)
(* ------------------------------------------------------------------ *)

exception Leg_error of B.Diagnostic.t

let pretty_fence_name = function
  | P.V2_validity_ends_before _ -> "EndsBefore"
  | P.V2_validity_ends_at_or_before _ -> "EndsAtOrBefore"
  | other -> Vp.pretty_predicate_name other

(** (strict, bound operand, spelling) of a fence predicate. *)
let fence_parts (pred : P.v2_predicate) :
    (bool * P.int_operand * string) option =
  match pred with
  | P.V2_validity_ends_before p -> Some (true, p.bound, "EndsBefore")
  | P.V2_validity_ends_at_or_before p -> Some (false, p.bound, "EndsAtOrBefore")
  | _ -> None

(** [Ok body] — the flat fence body as CPS, or the located refusal list. *)
let build_body (b : Vp.builder) ~(program : P.v2_program) :
    (C.term, B.Diagnostic.t list) result =
  let fences =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_ends_predicate pred ->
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
              "the validity-fence route needs the ScriptContext parameter";
        ]
  | context_binding :: _ ->
      let context_var = context_binding.P.spelling in
      let int_fields = fence_int_fields fences in
      let rec chain operands = function
        | [] -> Cps_builder.halt b.sp (Vp.unit_t b)
        | (pred, span) :: rest -> (
            let success = chain operands rest in
            match fence_parts pred with
            | Some (strict, bound, name) -> (
                match
                  ends_leg b ~context_var ~operands ~span ~strict ~bound
                    ~reject_message:
                      (Printf.sprintf
                         "pascard-validity-upper: %s is not met (the \
                          interval has no finite upper bound, or a \
                          malformed interval shape appeared)"
                         name)
                    ~success
                with
                | Ok term -> term
                | Error diagnostic -> raise (Leg_error diagnostic))
            | None ->
                raise
                  (Leg_error
                     (Vp.located_diagnostic ~code:placement_code ~span
                        ~message:
                          (Printf.sprintf
                             "%s is not a validity upper fence (internal: \
                              the scan and the leg builder disagree over %s)"
                             placement_code
                             (pretty_fence_name pred)))))
      in
      if int_fields = [] then
        (* No datum operands: no prologue, no Spending-datum decode. *)
        (try
           Ok (chain { Vp.bytes_vars = []; int_vars = []; own = None } fences)
         with Leg_error d -> Error [ d ])
      else
        (* Decode the needed datum Integer fields once — the Spending datum
           shape, the Integer-fields-only variant of the V-P prologue.
           Nothing datum → reject; a missing field index errors the
           builtin; an ambiguous/undeclared field is a compile-time
           diagnostic ([check_fence_operands], before this builds). *)
        let reject =
          Vp.reject_t b
            "pascard-validity-upper: a datum bound could not be decoded \
             (missing or malformed field, or the spending context has no \
             datum)"
        in
        let rec decode_ints ~dfields fields vars kk =
          match fields with
          | [] -> kk vars
          | field :: rest -> (
              match
                Vp.datum_field_index ~records:program.P.records field
              with
              | Error message -> Vp.reject_t b message
              | Ok index ->
                  Vp.proj_field b ~fields:dfields ~index (fun d ->
                      Vp.un_int b ~d (fun value ->
                          decode_ints ~dfields rest
                            ((field, value) :: vars)
                            kk)))
        in
        let prologue =
          Vp.expect_constr b ~scrut:context_var ~tag:0
            ~reject
            (* ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo] *)
            (fun c_fields ->
              Vp.proj_field b ~fields:c_fields ~index:2 (fun si_d ->
                  Vp.expect_constr b ~scrut:si_d
                    ~tag:P3.ScriptInfo.spending_tag
                    (* Spending = Constr 1 [TxOutRef; Maybe Datum] *)
                    ~reject (fun si_fields ->
                      Vp.proj_field b ~fields:si_fields
                        ~index:P3.ScriptInfo.Spending.maybe_datum_idx
                        (fun maybe_d ->
                          Vp.expect_constr b ~scrut:maybe_d
                            ~tag:P3.Maybe.just_tag
                            (* Just = Constr 0 [datum]; Nothing (Constr 1)
                               rejects — a spending context without a datum
                               cannot supply a datum-bound bound. *)
                            ~reject (fun just_fields ->
                              Vp.proj_field b ~fields:just_fields
                                ~index:P3.Maybe.just_value_idx (fun datum_d ->
                                  Vp.un_constr b ~scrut:datum_d
                                    (fun _dtag dfields ->
                                      decode_ints ~dfields int_fields []
                                        (fun int_vars ->
                                          chain
                                            {
                                              Vp.bytes_vars = [];
                                              int_vars;
                                              own = None;
                                            }
                                            fences))))))))
        in
        (try Ok prologue with Leg_error d -> Error [ d ])

(** Compile the fence route: placement + purpose + datum-index checks, then
    CPS assembly, the S-02 purpose gate, and [compile_from_cps] under the
    canonical residual mode. Mirrors [Value_predicates.compile_program]. *)
let compile_program_with ?requested_optimization ?config
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    ~(filename : string) ?output_file ~source (program : P.v2_program) :
    B.Compile.compile_outcome =
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let purpose_checks = purpose_diagnostics ~purpose program in
  let placement =
    match scan_program program with
    | Route_ends | No_ends_fences -> []
    | Refuse (span, message) ->
        [
          Vp.located_diagnostic ~code:placement_code ~span ~message;
        ]
  in
  let fences =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_ends_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  let datum_checks = check_fence_operands ~records:program.P.records fences in
  match (purpose_checks, placement, datum_checks) with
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
                "pascard-validity-upper: the ScriptContext purpose does not \
                 match the declared Spending gate"
              ~purpose:
                (B.Purpose_gate.of_kernel_purpose
                   Cabol_kernel.Script_context.Spending)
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
              purpose = Some Cabol_kernel.Script_context.Spending;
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
  | purpose, placement, datum -> error_outcome (purpose @ placement @ datum)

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
    | Route_ends | No_ends_fences -> []
    | Refuse (span, message) ->
        [
          Vp.located_diagnostic ~code:placement_code ~span ~message;
        ]
  in
  let fences =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_ends_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  let datum_checks = check_fence_operands ~records:program.P.records fences in
  purpose_checks @ placement @ datum_checks
