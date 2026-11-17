(** The script argument as a record — residual compile route.

    Plutus V3 passes the script **one** argument, and [ScriptContext] is a
    record: binding script arguments is ordinary field projection, not a
    bespoke syntax. Two surfaces lower through this route.

    The m7 record surface:

    {v
    plutus v3
    purpose spending
    type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime
    params Context: ScriptContext of VestingDatum
    redeemer _
    begin
      require Context.Tx.SignedBy(Context.Datum.beneficiary);
      require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);
      accept
    end.
    v}

    The m8 narrowing surface — one argument, paths from it, narrowing as
    the single operation that proves a constructor. The purpose line, the
    datum declaration and the ignore marker are gone: narrowing
    [ctx.script] states the purpose, narrowing [datum] discharges the
    Maybe, and a program that reads the redeemer narrows [ctx.redeemer].

    {v
    plutus v3
    type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime
    params ctx: ScriptContext
    begin
      with ctx.script as Spending do
        with datum as VestingDatum do
        begin
          require ctx.tx.SignedBy(beneficiary);
          require ctx.tx.Validity.StartsAtOrAfter(deadline);
          accept
        end
    end.
    v}

    Lowering through [Cabol_backend.Residual_sc_fragment]:

    {v
    declare_purpose (narrowed variant)  -- m8 only: the narrowing is the gate
    with_datum_field (field i, bytes)          -- datum bindings, ascending,
      with_datum_field (field j, integer)      --   outermost first
        bound_int_inclusive_range (lo..hi)     -- OX-E10, before policy
          with_redeemer_value (declared purpose) -- bind-or-nothing
            signer_present_bound with enrolled bounds  -- cardinality before membership
              validity_starts_at_or_after_bound
                unit_success
    v}

    Purpose follows the backend's composition rule: the **outermost**
    declared purpose survives. On the m8 surface the [declare_purpose] wrap
    is outermost, so the narrowed variant is the program's purpose whatever
    the inner legs record — which is what makes the narrowing, not a leg's
    incidental purpose, the S-02 gate. On the m7 surface the gate comes
    from the datum walk (a datum exists only under Spending) or the
    redeemer binding's declared purpose, as before. The declared [plutus]
    target is threaded into [Backend_config.target] verbatim — a V1/V2
    declaration reaches [compile_from_cps] and surfaces [BE-E011], which is
    the seam proving the declaration is real rather than decorative. *)

open Cabol_backend

let language_id = "pascard"

let ( let* ) = Result.bind

(* W5 / PASC-6 freeze stamp (matches examples/pascard/AUDIT-FREEZE.md). *)
let language_version = "0.1.0-rc1"

let backend_target_of (target : Ast.target_version) : Backend_config.target =
  match target with
  | Ast.Cardano_uplc_v1 -> Backend_config.Cardano_uplc_v1
  | Ast.Cardano_uplc_v2 -> Backend_config.Cardano_uplc_v2
  | Ast.Cardano_uplc_v3 -> Backend_config.Cardano_uplc_v3

(** Fallback when no parsed [plutus] span was supplied (legacy callers). *)
let default_plutus_primary ~(filename : string) : Diagnostic.loc =
  {
    Diagnostic.filename;
    line_start = 1;
    line_end = 1;
    col_start = 1;
    col_end = 2;
  }

let admit_target ~(target : Ast.target_version) ~(plutus_primary : Diagnostic.loc)
    : Diagnostic.t list =
  match target with
  | Ast.Cardano_uplc_v3 -> []
  | other ->
      [
        Diagnostic.error ~code:"BE-E011"
          ~message:
            (Printf.sprintf
               "%s is not supported; this backend compiles Plutus V3 only"
               (Backend_config.string_of_target (backend_target_of other)))
          ~notes:
            [
              "V3 passes a single ScriptContext argument, with the datum \
               inside the Spending variant of ScriptInfo; V1 and V2 pass the \
               datum and redeemer as separate arguments.";
            ]
          ~help:"declare Plutus V3 in the source, or target a V3 ledger"
          ~origin:Diagnostic.Backend ~language_id ~primary:plutus_primary ();
      ]

(** Injective site namespaces: category + decimal payload length + payload.
    Hyphenated user identifiers cannot collide across field / lower / upper /
    fixed / guard categories ([datum-X] field vs [X-subrange-lower] bounds). *)
let site_name ~(category : string) (payload : string) : string =
  Printf.sprintf "%s%d.%s" category (String.length payload) payload

(** Parse guarantees the m7 surface declares spending or minting when a
    redeemer is bound (PASC-E2312 refuses the other four purposes), and a
    datum read implies spending. The m8 surface can narrow to any of the
    six variants — [declare_purpose] and the redeemer binding both take
    all six — so the mapping covers them all. *)
let guard_of_purpose (purpose : Cabol_kernel.Script_context.purpose) :
    Residual_sc_fragment.guard_purpose =
  match purpose with
  | Cabol_kernel.Script_context.Spending ->
      Residual_sc_fragment.Guard_spending
  | Minting -> Residual_sc_fragment.Guard_minting
  | Rewarding -> Residual_sc_fragment.Guard_rewarding
  | Certifying -> Residual_sc_fragment.Guard_certifying
  | Voting -> Residual_sc_fragment.Guard_voting
  | Proposing -> Residual_sc_fragment.Guard_proposing

let is_datum_op = function
  | Lower.Op_datum _ | Lower.Op_datum_subrange _ | Lower.Op_datum_record _ ->
      true
  | Lower.Op_none | Lower.Op_redeemer -> false

let lowering_error (error : Residual_sc_fragment.error) : Diagnostic.t =
  let module F = Residual_sc_fragment in
  Diagnostic.error ~code:(F.error_code error)
    ~message:(F.error_message error) ~origin:Diagnostic.Lowering ~language_id
    ()

(** Compile the script-argument plan. [signer] / [validity] are the plan's
    operands — [Op_datum] reads the spending datum, [Op_redeemer] the bound
    redeemer, [Op_none] contributes no leg; [redeemer] is the declared
    binding (m7 header or m8 [ctx.redeemer] narrowing) or the implicit
    unread; [gated] is the m8 narrowing surface, whose compile wraps the
    whole composition in [declare_purpose] of the narrowed variant. *)
let build_fragment ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(redeemer : Ast.script_redeemer) ~(gated : bool)
    ~(signer : Lower.bound_operand) ~(validity : Lower.bound_operand)
    ~(filename : string) :
    (Residual_sc_fragment.fragment, Residual_sc_fragment.error) result =
  let module F = Residual_sc_fragment in
  let site ?(filename = filename) ?(line = 1) ?(col_start = 0) ?(col_end = 0)
      name : F.site =
    {
      F.stable_name = name;
      loc =
        {
          filename;
          line_start = line;
          line_end = line;
          col_start;
          col_end;
        };
    }
  in
  (* OX-E10 AST/Diagnostic columns are 1-based half-open; Source Map v3
     writer emits [col_start] verbatim as the VLQ original column, so sites
     must be converted to zero-based here ([17,18) → [16,17)). *)
  let zero_based_cols ~col_start ~col_end =
    let z0 = max 0 (col_start - 1) in
    let z1 = max z0 (col_end - 1) in
    (z0, z1)
  in
  let guard = guard_of_purpose purpose in
  let* scope = F.scope "pascard-script-record" in
  let* done_f =
    F.unit_success ~scope ~site:(site (site_name ~category:"fxd" "accept") ~line:5)
  in
  let validity_is_datum = is_datum_op validity in
  let signer_is_datum = is_datum_op signer in
  let legs ~(ben_var : string option) ~(ddl_var : string option)
      ~(red_var : string option) : (F.fragment, F.error) result =
    let deadline_var =
      match validity with
      | Lower.Op_redeemer -> red_var
      | Lower.Op_datum _ | Lower.Op_datum_subrange _
      | Lower.Op_datum_record _ -> ddl_var
      | Lower.Op_none -> None
    in
    let* valid =
      match deadline_var with
      | Some var ->
          F.validity_starts_at_or_after_bound ~d2_checks:false ~scope ~context_var:"ctx"
            ~deadline_var:var
            ~site:
              (site
                 (site_name ~category:"fxd"
                    (if validity_is_datum then "validity-bound"
                     else "validity-redeemer"))
                 ~line:3)
            ~reject:
              (if validity_is_datum then
                 "pascard: validity lower bound is before the datum deadline"
               else
                 "pascard: validity lower bound is before the redeemer \
                  deadline")
            ~success:done_f
      | None -> Ok done_f
    in
    let signer_var =
      match signer with
      | Lower.Op_redeemer -> red_var
      | Lower.Op_datum _ | Lower.Op_datum_subrange _
      | Lower.Op_datum_record _ -> ben_var
      | Lower.Op_none -> None
    in
    match signer_var with
    | Some var ->
        let signer_kind =
          if signer_is_datum then "signer-bound" else "signer-redeemer"
        in
        Enrolled_sc_fragment.signer_present_bound ~d2_checks:false
          ~bounds:Enrolled_sc_fragment.bounds
          ~overflow_site:
            (site (site_name ~category:"fxd" "signer-overflow") ~line:4)
          ~overflow_reject:"pascard: signatory list exceeds approved MAX 8"
          ~scope ~context_var:"ctx" ~pkh_var:var
          ~site:(site (site_name ~category:"fxd" signer_kind) ~line:4)
          ~reject:
            (if signer_is_datum then "pascard: datum beneficiary did not sign"
             else "pascard: the redeemer's key did not sign")
          ~success:valid
    | None -> Ok valid
  in
  let with_redeemer (body : string option -> (F.fragment, F.error) result) :
      (F.fragment, F.error) result =
    match redeemer with
    | Ast.Redeemer_ignored -> body None
    | Ast.Redeemer_bound { element; _ } ->
        let element =
          match element with
          | Ast.Redelem_bytes -> F.Datum_bytes
          | Ast.Redelem_int -> F.Datum_int
        in
        F.with_redeemer_value ~purpose:guard ~scope ~context_var:"ctx" ~element
          ~site:(site (site_name ~category:"fxd" "redeemer") ~line:2)
          ~reject:"pascard: redeemer unreadable"
          ~body:(fun binder -> body (Some binder))
  in
  let specs =
    (match signer with
     | Lower.Op_datum (name, index) ->
         [ (name, index, F.Datum_bytes, None, None) ]
     | Lower.Op_datum_subrange (name, index, _) ->
         [ (name, index, F.Datum_bytes, None, None) ]
     | Lower.Op_datum_record
         { field; index; record_shape; subrange = _ } ->
         [ (field, index, F.Datum_bytes, None, Some record_shape) ]
     | Lower.Op_none | Lower.Op_redeemer -> [])
    @ (match validity with
       | Lower.Op_datum (name, index) ->
           [ (name, index, F.Datum_int, None, None) ]
       | Lower.Op_datum_subrange (name, index, sr) ->
           [ (name, index, F.Datum_int, Some sr, None) ]
       | Lower.Op_datum_record { field; index; record_shape; subrange } ->
           [ (field, index, F.Datum_int, subrange, Some record_shape) ]
       | Lower.Op_none | Lower.Op_redeemer -> [])
    |> List.stable_sort (fun (_, i, _, _, _) (_, j, _, _, _) -> compare i j)
  in
  let rec bind_fields
      (rest :
        (string * int * F.datum_element * Lower.datum_subrange option
        * Lower.datum_record_shape option)
        list)
      ~(ben_var : string option) ~(ddl_var : string option) :
      (F.fragment, F.error) result =
    match rest with
    | [] -> with_redeemer (fun red_var -> legs ~ben_var ~ddl_var ~red_var)
    | (name, index, element, sr, _) :: remaining ->
        let field_site =
          match sr with
          | Some bounds ->
              let col_start, col_end =
                zero_based_cols ~col_start:bounds.use_col_start
                  ~col_end:bounds.use_col_end
              in
              site
                (site_name ~category:"fld" name)
                ~filename:bounds.use_filename ~line:bounds.use_line ~col_start
                ~col_end
          | None ->
              site (site_name ~category:"fld" name) ~line:(10 + index)
        in
        F.with_datum_field ~scope ~context_var:"ctx" ~index ~element
          ~site:field_site
          ~reject:("pascard: datum field " ^ name ^ " unreadable")
          ~body:(fun binder ->
            let ben_var' =
              if element = F.Datum_bytes then Some binder else ben_var
            in
            let ddl_var' =
              if element = F.Datum_int then Some binder else ddl_var
            in
            let* inner =
              bind_fields remaining ~ben_var:ben_var' ~ddl_var:ddl_var'
            in
            match sr with
            | None -> Ok inner
            | Some (bounds : Lower.datum_subrange) ->
                let lo_cs, lo_ce =
                  zero_based_cols ~col_start:bounds.lower_col_start
                    ~col_end:bounds.lower_col_end
                in
                let hi_cs, hi_ce =
                  zero_based_cols ~col_start:bounds.upper_col_start
                    ~col_end:bounds.upper_col_end
                in
                let lower_site =
                  site
                    (site_name ~category:"lo" bounds.type_name)
                    ~filename:bounds.filename ~line:bounds.line ~col_start:lo_cs
                    ~col_end:lo_ce
                in
                let upper_site =
                  site
                    (site_name ~category:"hi" bounds.type_name)
                    ~filename:bounds.filename ~line:bounds.line ~col_start:hi_cs
                    ~col_end:hi_ce
                in
                F.bound_int_inclusive_range ~scope ~context_var:"ctx"
                  ~value_var:binder ~lower:bounds.lower ~upper:bounds.upper
                  ~lower_site ~upper_site
                  ~reject:
                    (Printf.sprintf
                       "pascard: datum field out of subrange %s (%s..%s)"
                       bounds.type_name (Z.to_string bounds.lower)
                       (Z.to_string bounds.upper))
                  ~success:inner)
  in
  let* fields_fragment = bind_fields specs ~ben_var:None ~ddl_var:None in
  (* Declaration-derived Constr tag/arity from the params-selected record —
     never inferred from the selected field or maximum used index. The
     subrange fallback retains compatibility for callers of the older public
     [Op_datum_subrange] constructor. *)
  let declared_shape =
    List.find_map
      (function
        | (_, _, _, _, Some shape) -> Some shape
        | (_, _, _, Some (sr : Lower.datum_subrange), None) ->
            Some
              {
                Lower.record_name = "<legacy-subrange-record>";
                constr_tag = 0;
                field_count = sr.record_field_count;
              }
        | _ -> None)
      specs
  in
  let* fragment =
    match declared_shape with
    | Some shape ->
        F.guard_spending_datum_constr ~d2_checks:false ~scope ~context_var:"ctx"
          ~constr_tag:shape.constr_tag ~constr_arity:shape.field_count
          ~site:
            (site
               (site_name ~category:"grd" "pascard.script-record.datum-constr")
               ~line:1)
          ~reject:"pascard: datum constructor shape mismatch"
          ~success:fields_fragment
    | None -> Ok fields_fragment
  in
  if gated then
    F.declare_purpose ~purpose:guard ~scope ~context_var:"ctx"
      ~site:(site (site_name ~category:"fxd" "narrow-gate") ~line:1)
      ~reject:"pascard: the script does not run for this purpose"
      ~success:fragment
  else Ok fragment

(** Bind a generated context read to the exact parsed occurrence that owns
    its fragment. This is an immutable location association, not a name queue;
    it is attached to CPS before any reordering or optimization. *)
let with_source_origins ~filename ~source ~signer ~validity term =
  let module C = Cabol_cps.Cps_ast in
  let module A = Cabol_common.Ast in
  let module M = Parse_type_meta in
  let legacy line : A.loc =
    { filename; line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let real (loc : M.loc) : A.loc =
    { filename = loc.filename; line_start = loc.line; line_end = loc.line;
      col_start = loc.col_start; col_end = loc.col_end }
  in
  let field_origin = function
    | Lower.Op_datum (_, index) -> Some (legacy (10 + index))
    | Lower.Op_datum_subrange (_, _, bounds)
    | Lower.Op_datum_record { subrange = Some bounds; _ } ->
        Some A.{ filename = bounds.use_filename; line_start = bounds.use_line;
          line_end = bounds.use_line; col_start = max 0 (bounds.use_col_start - 1);
          col_end = max 0 (bounds.use_col_end - 1) }
    | Lower.Op_datum_record { index; subrange = None; _ } -> Some (legacy (10 + index))
    | Lower.Op_none | Lower.Op_redeemer -> None
  in
  let rec active_fields = function
    | Ast.Require_cardano (Ast.Cardano_signed_by_datum_record p) ->
        ["signer", M.{filename=p.filename; line=p.line; col_start=p.col_start; col_end=p.col_end}]
    | Ast.Require_cardano (Ast.Cardano_validity_datum_record p) ->
        ["validity", M.{filename=p.filename; line=p.line; col_start=p.col_start; col_end=p.col_end}]
    | Ast.Seq (left, right) -> active_fields left @ active_fields right
    | Ast.Let (_, _, body) -> active_fields body
    | Ast.Narrow n -> active_fields n.nw_body
    | Ast.If (_, yes, no) -> active_fields yes @ active_fields no
    | Ast.Case {arms; default; _} ->
        List.concat_map (fun (_, body) -> active_fields body) arms @ active_fields default
    | _ -> []
  in
  let uses, fields = match Parse_checked.menhir_of_string_detailed ~filename source with
    | Error _ -> [], []
    | Ok detailed -> Parse_checked.script_uses_of_detailed detailed,
        active_fields (Parse_checked.program_of_detailed detailed).Ast.body
  in
  let for_role role line operand =
    match List.filter (fun (use : M.script_use) -> use.role = role
      && match List.assoc_opt role fields with None -> true | Some field -> field = use.operand) uses with
    | [] | _ :: _ :: _ -> []
    | [use] ->
        (legacy line, real use.context) ::
        (match field_origin operand with
        | None -> []
        | Some origin -> [origin, real (Option.value use.datum_context ~default:use.context)])
  in
  let locations = for_role "signer" 4 signer @ for_role "validity" 3 validity in
  let rec walk origin = function
    | C.TLocated (at, body) -> C.TLocated (at, walk (Some at) body)
    | C.TVar "ctx" as term ->
        (match Option.bind origin (fun at -> List.assoc_opt at locations) with
        | None -> term
        | Some use -> C.TLocated (use, term))
    | C.TLet (name, value, body) -> C.TLet (name, walk origin value, walk origin body)
    | C.TLetCont (name, params, value, body) -> C.TLetCont (name, params, walk origin value, walk origin body)
    | C.TApp (f, args) -> C.TApp (walk origin f, List.map (walk origin) args)
    | C.TContApp (k, args) -> C.TContApp (k, List.map (walk origin) args)
    | C.TPrimApp (op, args, k) -> C.TPrimApp (op, List.map (walk origin) args, k)
    | C.TIf (c, t, f) -> C.TIf (walk origin c, walk origin t, walk origin f)
    | C.TSelect (record, field) -> C.TSelect (walk origin record, field)
    | C.THalt value -> C.THalt (walk origin value)
    | (C.TVar _ | C.TValue _ | C.TError _) as term -> term
  in
  if source = "" then C.strip_locations term else walk None term

let emit_fragment ?requested_optimization ?config ~signer ~validity ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(target : Ast.target_version) ~(filename : string) ~(output_file : string)
    ~(source : string) (fragment : Residual_sc_fragment.fragment) :
    Compile.compile_outcome =
  let module F = Residual_sc_fragment in
  match F.to_source_map_locs ~output_file fragment with
  | Error err -> { artifacts = None; diagnostics = [ lowering_error err ] }
  | Ok source_map_locs ->
      let program =
        Cps_builder.program ~name:"pascard-script-record" ~params:[ "ctx" ]
          ~body:(with_source_origins ~filename ~source ~signer ~validity (F.term fragment)) ()
      in
      let config =
        let c = Option.value config ~default:(Backend_config.default ()) in
        {
          c with
          language_id;
          language_version;
          pretty = true;
          emit_source_map = source <> "";
          residual_mode = Some Backend_artifacts.Residual;
          target = backend_target_of target;
        }
      in
      let input : Backend_input.t =
        {
          program;
          source_files = (if source = "" then [] else [ { path = filename; content = Some source } ]);
          field_strategy = No_fields;
          language_id;
          language_version;
          purpose = Some purpose;
          source_map_locs = (if source = "" then None else Some source_map_locs);
        }
      in
      Compile.compile_from_cps ?requested_optimization config input

let compile_with_source_config ?requested_optimization ?config ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(target : Ast.target_version) ~(redeemer : Ast.script_redeemer)
    ~(gated : bool) ~(signer : Lower.bound_operand)
    ~(validity : Lower.bound_operand) ~(filename : string)
    ~(output_file : string) ~(source : string)
    ~(plutus_primary : Diagnostic.loc) () : Compile.compile_outcome =
  match admit_target ~target ~plutus_primary with
  | _ :: _ as diags -> { artifacts = None; diagnostics = diags }
  | [] -> (
      match
        build_fragment ~purpose ~redeemer ~gated ~signer ~validity ~filename
      with
      | Error error ->
          { artifacts = None; diagnostics = [ lowering_error error ] }
      | Ok fragment ->
          emit_fragment ?requested_optimization ?config ~signer ~validity ~purpose ~target ~filename ~output_file ~source fragment)

let compile_with_source_located ~purpose ~target ~redeemer ~gated ~signer
    ~validity ~filename ~output_file ~source ~plutus_primary () =
  compile_with_source_config ~purpose ~target ~redeemer ~gated ~signer
    ~validity ~filename ~output_file ~source ~plutus_primary ()

let compile_with_source ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(target : Ast.target_version) ~(redeemer : Ast.script_redeemer)
    ~(gated : bool) ~(signer : Lower.bound_operand)
    ~(validity : Lower.bound_operand) ~(filename : string)
    ~(output_file : string) ~(source : string) () : Compile.compile_outcome =
  compile_with_source_located ~purpose ~target ~redeemer ~gated ~signer
    ~validity ~filename ~output_file ~source
    ~plutus_primary:(default_plutus_primary ~filename)
    ()

let check_with_source_located ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(target : Ast.target_version) ~(redeemer : Ast.script_redeemer)
    ~(gated : bool) ~(signer : Lower.bound_operand)
    ~(validity : Lower.bound_operand) ~(filename : string)
    ~(output_file : string) ~(source : string)
    ~(plutus_primary : Diagnostic.loc) () : Diagnostic.t list =
  let _ = source in
  match admit_target ~target ~plutus_primary with
  | _ :: _ as diags -> diags
  | [] -> (
      let module F = Residual_sc_fragment in
      match
        build_fragment ~purpose ~redeemer ~gated ~signer ~validity ~filename
      with
      | Error error -> [ lowering_error error ]
      | Ok fragment -> (
          match F.to_source_map_locs ~output_file fragment with
          | Error err -> [ lowering_error err ]
          | Ok _ -> []))

let check_with_source ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(target : Ast.target_version) ~(redeemer : Ast.script_redeemer)
    ~(gated : bool) ~(signer : Lower.bound_operand)
    ~(validity : Lower.bound_operand) ~(filename : string)
    ~(output_file : string) ~(source : string) () : Diagnostic.t list =
  check_with_source_located ~purpose ~target ~redeemer ~gated ~signer ~validity
    ~filename ~output_file ~source
    ~plutus_primary:(default_plutus_primary ~filename)
    ()

let compile ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(target : Ast.target_version) ~(redeemer : Ast.script_redeemer)
    ~(gated : bool) ~(signer : Lower.bound_operand)
    ~(validity : Lower.bound_operand) () : Compile.compile_outcome =
  compile_with_source ~purpose ~target ~redeemer ~gated ~signer ~validity
    ~filename:"pascard-script-record.pascard" ~output_file:"out.uplc" ~source:""
    ()
