(** M4: the declared LINKAGE record is the schema.

    The walker binds the declared script-info children by position. A
    lone declared child is the payload, which sits at field 1 under
    spending/certifying/proposing and at field 0 elsewhere; otherwise
    child [i] is field [i]. FILLER consumes a position and binds
    nothing. [TAG n] is a constructor check. OPTIONAL is a Maybe
    branch that also binds the child's omitted-flag (shared with the
    IS [NOT] OMITTED probe through the context): Nothing binds the
    wrapper with the flag set, Just binds the inner payload with the
    flag clear (and checks the inner tag when one is declared). A
    Maybe wrapper whose tag is neither 0 nor 1 fails closed. Only
    tagged records walk here; untagged records keep the legacy datum
    bind in {!module:Transform}. *)

open Cabol_common.Ast
open Cps_ast

module Error = Transform_error
module Utils = Transform_utils
module H = Transform_v3_helpers
module Linkage_role = Cabol_common.Linkage_role

let fresh_var = Utils.fresh_var
let mk_value = Utils.mk_value

let bind_primop op args result_var body =
  H.bind_primop ~prefix:"v3" op args result_var body

(** Allocate one omitted-flag variable per OPTIONAL script-info
    child. Only tagged records allocate: untagged records keep the
    legacy preamble, which binds no flags, and allocating none keeps
    their fresh-variable numbering (hence their UPLC) byte-identical. *)
let alloc_omitted_flags records pieces =
  if not (Linkage_role.si_tagged records pieces) then []
  else
    List.filter_map
      (fun (d : data_description) ->
        if d.optional_item then
          Some (String.uppercase_ascii d.name, fresh_var "v3_omitted")
        else None)
      (Linkage_role.si_child_descs records pieces)

(** Children with their script-info field positions. A group that
    carries a purpose-word tag follows the locked rule: child [i] is
    field [i], FILLER holds a place, and PURP006 makes the child count
    equal the purpose's field count. A group with a numeric tag (older
    text) keeps its rule: a lone child is the payload, which sits at
    field 1 under spending/certifying/proposing and at field 0
    elsewhere. *)
let positioned_children ~lowering records pieces =
  let payload_pos =
    match lowering with
    | Spending | Certifying | Proposing -> 1
    | Minting | Rewarding | Voting -> 0
  in
  let word_tagged =
    match Linkage_role.script_info_desc records pieces with
    | Some { tag = Some (TagPurpose _, _); _ } -> true
    | _ -> false
  in
  match Linkage_role.si_child_descs records pieces with
  | [ single ] when not word_tagged -> [ (payload_pos, single) ]
  | descs -> List.mapi (fun i d -> (i, d)) descs

(** Under ANY the walker never runs, so a tagged record's allocated
    flags bind here to not-omitted (the raw script info is present) —
    the M3 answer for the probe. Untagged records allocate no flags,
    so this is a no-op for them. *)
let bind_any_fallback_flags omitted_flags body =
  List.fold_right
    (fun (_, flag_var) acc -> TLet (flag_var, mk_value (VBool false), acc))
    omitted_flags body

(** The declared field count of a TAGged group: one per child item,
    FILLER included (a FILLER states that the field exists), condition
    names and REDEFINES overlays excluded. [None] for a group that
    declares no children: it states no count, so none is checked. *)
let declared_children (d : data_description) =
  List.filter
    (fun (k : data_description) -> k.redefines = None)
    (Linkage_role.groups d.subordinates)

let declared_arity (d : data_description) =
  match declared_children d with
  | [] -> None
  | kids -> Some (List.length kids)

(** Bind the positioned children against the script-info fields list
    [fields_var]. [validate_constr] is the preamble's constructor
    check; [omitted_flags] are this record's allocated flags. *)
let walk ~validate_constr ~policy ~purpose_name ~fields_var ~omitted_flags
    positioned body =
  (* Declared names are never bound as [TLet] aliases of a fresh
     temp: the optimizer substitutes [TValue]/[TVar] bindings, which
     would rewrite bare grandchildren reads (e.g. [EVALUATE
     MATCHING GOV-ACTION]) against a temp the backend cannot
     resolve as a record. Plain and TAGged children bind directly
     as primop results; OPTIONAL children bind a [TIf] value the
     optimizer leaves alone. *)
  (* A TAGged group that declares children is an exact record: the
     constructor must carry exactly the declared number of fields
     (FILLER counted), and a short or long field list ends in the
     explicit reject, as for the script-info group itself (PURP006). *)
  (* Lane 57: [shape_on] is the fine family owning this walk's arity
     proof (scriptinfo-payload on this route, which only walks
     script-info children). *)
  let exact_fields ?(ledger_shape = false) ?(shape_on = true)
      (d : data_description) ~fields_var body =
    match declared_arity d with
    | None -> body
    | Some expected ->
        (* The count proof and the projections of the typed children
           (INTEGER, POSIX-TIME, BYTE-STRING, PAYMENT-KEY-HASH, ...) are
           one walk; a FILLER child counts and is not checked. *)
        H.validate_exact_typed ~policy ~ledger_shape ~shape_on
          ~from_var:fields_var ~expected
          ~positioned:(List.mapi (fun i k -> (i, k)) (declared_children d))
          ~reject:
            (Printf.sprintf "S-02A: invalid %s %s arity" purpose_name
               d.name)
          ~reject_for:(fun (k : data_description) ->
            Printf.sprintf "S-02A: invalid %s %s %s" purpose_name d.name
              k.name)
          body
  in
  let rec walk positions rest =
    match positions with
    | [] -> rest
    | (pos, (d : data_description)) :: more ->
        let rest = walk more rest in
        if Linkage_role.is_filler d.name then rest
        else bind_child d pos rest
  and bind_child (d : data_description) pos rest =
    match d.optional_item, d.tag with
    | false, (None | Some (TagPurpose _, _)) ->
        (* A purpose word off the script-info group is refused by
           PURP005; unvalidated programs reach here: ignore it. *)
        H.access_field_at fields_var pos d.name
          (H.check_declared ~policy d
             ~reject:
               (Printf.sprintf "S-02A: invalid %s %s" purpose_name d.name)
             d.name rest)
    | false, Some (TagNumber n, _) ->
        H.access_field_at fields_var pos d.name
          (let fields_var = fresh_var "v3_sitag_fields" in
           validate_constr ~tag_kind:`Ledger ~data_var:d.name
             ~pair_var:(fresh_var "v3_sitag_pair")
             ~tag_var:(fresh_var "v3_sitag_tag")
             ~fields_var
             ~tag:n
             ~tag_error:
               (Printf.sprintf "S-02A: invalid %s %s tag" purpose_name
                  d.name)
             ~body:
               (exact_fields ~ledger_shape:true
                  ~shape_on:
                    (Cabol_common.Check_policy.class_on policy
                       Cabol_common.Check_policy.Scriptinfo_payload)
                  d ~fields_var rest))
    | true, tag_opt ->
        let field_var = fresh_var "v3_sifield" in
        H.access_field_at fields_var pos field_var
          (walk_optional d tag_opt field_var rest)
  and walk_optional (d : data_description) tag_opt field_var rest =
    let flag_var =
      match
        List.assoc_opt (String.uppercase_ascii d.name) omitted_flags
      with
      | Some v -> v
      | None ->
          Error.raise
            (Internal_invariant
               ("M4 walker: no omitted flag allocated for " ^ d.name))
    in
    (* The name and the flag bind ONCE, after a joined Maybe
       dispatch: binding them inside each branch would duplicate
       the whole body per OPTIONAL child. The bound value is a
       [TIf] expression, which the optimizer never inlines (only
       [TValue]/[TVar] substitute), so bare grandchildren reads
       keep resolving against the declared record name. Untaken
       branches never evaluate, so Nothing never runs the Just
       decodes. The value binds first, so its fail-closed checks
       fire before the flag matters. *)
    let pair_var = fresh_var "v3_siopt_pair" in
    let tag_var = fresh_var "v3_siopt_tag" in
    let maybe_fields_var = fresh_var "v3_siopt_fields" in
    let is_nothing = fresh_var "v3_siopt_is_nothing" in
    let is_just = fresh_var "v3_siopt_is_just" in
    let just_value =
      let null_var = fresh_var "v3_siopt_just_null" in
      let tail_var = fresh_var "v3_siopt_just_tail" in
      let single_var = fresh_var "v3_siopt_just_single" in
      let inner_var = fresh_var "v3_siopt_inner" in
      let arity_error =
        TError
          (Printf.sprintf "S-02A: invalid %s Just arity" purpose_name)
      in
      (* Just is exactly [Constr 0 [x]]: an empty or longer field list
         ends in the explicit reject, never in a head/tail fault. *)
      bind_primop PNullList [ TVar maybe_fields_var ] null_var
        (TIf
           ( TVar null_var,
             arity_error,
             bind_primop PTailList [ TVar maybe_fields_var ] tail_var
               (bind_primop PNullList [ TVar tail_var ] single_var
                  (TIf
                     ( TVar single_var,
                       bind_primop PHeadList [ TVar maybe_fields_var ]
                         inner_var
                         (match tag_opt with
                         | Some (TagNumber n, _) ->
                             let fields_var = fresh_var "v3_sitag_fields" in
                             validate_constr ~tag_kind:`User
                               ~data_var:inner_var
                               ~pair_var:(fresh_var "v3_sitag_pair")
                               ~tag_var:(fresh_var "v3_sitag_tag")
                               ~fields_var
                               ~tag:n
                               ~tag_error:
                                 (Printf.sprintf "S-02A: invalid %s %s tag"
                                    purpose_name d.name)
                               ~body:
                                 (exact_fields d ~fields_var (TVar inner_var))
                         | _ ->
                             H.check_declared ~policy d
                               ~reject:
                                 (Printf.sprintf "S-02A: invalid %s %s"
                                    purpose_name d.name)
                               inner_var (TVar inner_var)),
                       arity_error )))))
    in
    let maybe_error =
      TError
        (Printf.sprintf "S-02A: invalid %s %s optional tag" purpose_name
           d.name)
    in
    (* Nothing is exactly [Constr 1 []]: a Constr 1 that carries fields
       is malformed Maybe data and rejects before the procedure. *)
    let nothing_value =
      let empty_var = fresh_var "v3_siopt_nothing_empty" in
      bind_primop PNullList [ TVar maybe_fields_var ] empty_var
        (TIf
           ( TVar empty_var,
             TVar field_var,
             TError
               (Printf.sprintf "S-02A: invalid %s Nothing arity"
                  purpose_name) ))
    in
    let value_if =
      TIf
        ( TVar is_nothing,
          nothing_value,
          TIf (TVar is_just, just_value, maybe_error) )
    in
    let flag_if =
      TIf
        ( TVar is_nothing,
          mk_value (VBool true),
          TIf (TVar is_just, mk_value (VBool false), maybe_error) )
    in
    let opened =
    bind_primop PUnConstrData [ TVar field_var ] pair_var
      (bind_primop PFstPair [ TVar pair_var ] tag_var
        (bind_primop PSndPair [ TVar pair_var ] maybe_fields_var
          (bind_primop PEq
             [ TVar tag_var; mk_value (VInt 1) ]
             is_nothing
             (bind_primop PEq
                [ TVar tag_var; mk_value (VInt 0) ]
                is_just
                (TLet
                   (d.name, value_if, TLet (flag_var, flag_if, rest)))))))
    in
    (* D2 (user decision 2026-11-05): at default/O3 level the kind
       probe drops ([opened] starts with [PUnConstrData], which faults
       on a non-Constr); -O0/-O1 keep it. *)
    if Cabol_common.Check_policy.class_on policy
         Cabol_common.Check_policy.Fault_guards
       && not (Cabol_common.Check_policy.d2_on policy)
    then
      H.require_kind ~policy ~kind:H.KConstr
        ~reject:
          (Printf.sprintf "S-02A: invalid %s %s optional tag" purpose_name
             d.name)
        field_var opened
    else opened
  in
  walk positioned body
