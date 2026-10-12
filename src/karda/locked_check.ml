(* Karda locked surface: checking and static-inlining calls (M2 split). *)
open Locked_ast
(* ------------------------------------------------------------------ *)
(* Checking                                                            *)
(* ------------------------------------------------------------------ *)

(** M4: the PlutusV3 adapter library the program checks against (the
    sibling file, else the embedded library — always loaded, whether or
    not the program imports PlutusV3). Set by [check_program]; the reads
    below it resolve nominal types, context keys, views and combinators
    through the library's own declarations. Single-threaded checking
    makes a module cell safe (the [fresh_id] precedent). *)
let current_lib : Locked_lib.library option ref = ref None

(** A library typedef as a checker nominal (explicit fields only — the
    caller refuses arity-only and opaque targets first). Nested nominal
    fields resolve recursively; a reference cycle is a library shape
    error. A field of arity-only type reads as the checked TxInfo: such
    values have no fields and read only through declared views. *)
let rec nominal_of_typedef ~(lib : Locked_lib.library) ~(stack : string list)
    (td : Locked_lib.typedef) : nominal =
  if List.mem td.Locked_lib.tname stack then
    refuse code_lib td.Locked_lib.tspan
      (Printf.sprintf "cyclic nominal field type `%s` in the PlutusV3 library"
         td.Locked_lib.tname);
  let stack = td.Locked_lib.tname :: stack in
  let field (fname, ftype) =
    let meaning =
      match ftype with
      | Locked_lib.FScalar ft -> NFChecked (ty_of_ftype ft)
      | Locked_lib.FData -> NFRaw
      | Locked_lib.FOpaque _ -> NFOpaque
      | Locked_lib.FNominal name -> (
          match
            List.find_opt
              (fun (t : Locked_lib.typedef) -> t.Locked_lib.tname = name)
              lib.Locked_lib.ltypes
          with
          | None -> assert false (* the lib parser resolves every field type *)
          | Some target -> (
              match target.Locked_lib.ttag, target.Locked_lib.tarity_only with
              | Some _, None ->
                  NFNominal (nominal_of_typedef ~lib ~stack target)
              | Some _, Some _ -> NFChecked TTx
              | None, _ -> NFOpaque))
    in
    (fname, meaning)
  in
  match td.Locked_lib.ttag with
  | None -> assert false (* opaque: the caller refuses first *)
  | Some tag ->
      { nspelling = "PlutusV3." ^ td.Locked_lib.tname;
        ntag = tag;
        nfields = List.map field td.Locked_lib.tfields }

(** The ScriptContext nominal the R2 context keys resolve through. *)
let script_context_nominal ~(span : S.span) : nominal =
  match !current_lib with
  | None -> assert false (* check_program always loads the library *)
  | Some lib -> (
      match
        List.find_opt
          (fun (t : Locked_lib.typedef) -> t.Locked_lib.tname = "ScriptContext")
          lib.Locked_lib.ltypes
      with
      | None ->
          refuse code_lib span
            "the PlutusV3 library declares no ScriptContext: the raw context \
             shape is missing, so anyValidator policies cannot check"
      | Some td -> (
          match td.Locked_lib.ttag, td.Locked_lib.tarity_only with
          | Some _, None -> nominal_of_typedef ~lib ~stack:[] td
          | _ ->
              refuse code_lib td.Locked_lib.tspan
                "the PlutusV3 ScriptContext must declare explicit fields (tx, \
                 redeemer, scriptInfo)"))

(** M4: resolve a TxInfo view path through the library's view declarations
    (never source text): the path must match a declared [TxInfo.*] view,
    and the view's prim must resolve through the primitive table.
    [code] is the caller's diagnostic code (E2827 under [tx], E2902 under
    [ctx]); [spelling] renders the path as written. *)
let tx_view ~(code : string) ~(span : S.span) ~(spelling : string)
    (keys : string list) : lexpr * ty =
  let lib =
    match !current_lib with
    | None -> assert false (* check_program always loads the library *)
    | Some lib -> lib
  in
  let declared =
    List.filter_map
      (fun (v : Locked_lib.view_decl) ->
        if v.Locked_lib.vtype = "TxInfo" then
          Some ("TxInfo." ^ String.concat "." v.Locked_lib.vpath)
        else None)
      lib.Locked_lib.lviews
  in
  let listing =
    if declared = [] then "the PlutusV3 library declares no TxInfo views"
    else "the declared TxInfo views are " ^ String.concat ", " declared
  in
  match
    List.find_opt
      (fun (v : Locked_lib.view_decl) ->
        v.Locked_lib.vtype = "TxInfo" && v.Locked_lib.vpath = keys)
      lib.Locked_lib.lviews
  with
  | None ->
      refuse code span
        (Printf.sprintf "unknown TxInfo view `%s`: %s; unknown keys fail \
                        checking and there is no fallback to a global name \
                        (KRD-06)" spelling listing)
  | Some v -> (
      match Locked_prim.view_prim_of_name v.Locked_lib.vprim with
      | Some Locked_prim.V_signatories -> (LTxSignatories, TBytesList)
      | Some Locked_prim.V_validity_from -> (LValidityFrom, TPosix)
      | Some Locked_prim.V_validity_to -> (LValidityTo, TPosix)
      | Some Locked_prim.V_mint_asset ->
          refuse code span
            (Printf.sprintf
               "the view `%s` takes the token name argument, as in \
                tx[`mint;`asset(`script;\"<token-name>\")]" spelling)
      | None ->
          refuse code span
            (Printf.sprintf
               "the view `%s` is declared but the primitive table implements \
                no such view" spelling))

(** [check_expr] → (lowered, type).
    [noun] is the checked second parameter's name — "datum" under
    spendingValidator, "credential" under rewardingValidator (the X-R
    lane's datum-declared reward credential); the symbol-key refusals word
    themselves after it.  [env] carries each name's type AND lowered shape
    (so a reduction fuses through a bound vector: `count:+/signed;` with
    signed:(datum`sigs) in tx`signatories lowers as ONE count walk — a
    Boolean vector is only ever consumed by a reduction, KRD-08).  Every
    refusal is a located structured error citing the register law it
    enforces. *)
let rec check_expr ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : (string * ty * lexpr) list)
    ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) (e : expr) : lexpr * ty =
  match e with
  | EBool (b, _) -> (LBool b, TBool)
  | EInt (v, _) -> (LInt v, TInt)
  | EStr (s, _) -> (LBytes (Bytes.of_string s), TBytes)
  | EName (name, span) -> (
      match List.find_opt (fun (n, _, _) -> n = name) env with
      | Some (_, ty, _) -> (LName name, ty)
      | None -> (
          (* M2: a lambda name in value position is a static lambda value
             (it can be passed and applied, never computed with). *)
          match resolve_static ~lambdas ~statetbl name with
          | SNone ->
              if Locked_prim.is_expression_prim name then
                refuse code_name span
                  (Printf.sprintf
                     "primitive `%s` is not a value: call it, as in %s[...]"
                     name name)
              else
                refuse code_name span
                  (Printf.sprintf
                     "unknown name `%s`: the locked surface resolves names only \
                      through the lambda's parameters and bindings; there is no \
                      fallback to a global name (KRD-06)" name)
          | _ -> (LName name, TStatic)))
  | EKey (subject, key, span) -> (
      let (se, sty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl subject in
      match sty with
      | TTx ->
          tx_view ~code:code_tx_view ~span ~spelling:("tx`" ^ key) [ key ]
      | TDatum -> (
          let rec field_at index = function
            | [] -> None
            | (f : FD.field) :: rest ->
                if f.FD.fname = key then Some (index, f) else field_at (index + 1) rest
          in
          match field_at 0 ctor_fields with
          | Some (index, f) ->
              (LDatumField (index, f.FD.ftype, key), ty_of_ftype f.FD.ftype)
          | None ->
              refuse code_datum_key span
                (if noun = "datum" then
                   Printf.sprintf
                     "unknown datum key `%s`: the declared datum type %s \
                      declares no such field (KRD-06: unknown keys fail \
                      checking; there is no fallback)"
                     key ctor_name
                 else
                   Printf.sprintf
                     "unknown %s key `%s`: the declared %s record %s \
                      declares no such field (KRD-06: unknown keys fail \
                      checking; there is no fallback)"
                     noun key noun ctor_name))
      | TNominal n -> (
          (* M4: a nominal cell reads through its declared fields. *)
          let rec field_at index = function
            | [] -> None
            | (fname, meaning) :: rest ->
                if fname = key then Some (index, meaning)
                else field_at (index + 1) rest
          in
          match field_at 0 n.nfields with
          | None ->
              refuse code_datum_key span
                (Printf.sprintf
                   "unknown %s key `%s`: the declared type %s declares no \
                    such field (KRD-06: unknown keys fail checking; there is \
                    no fallback)" n.nspelling key n.nspelling)
          | Some (index, meaning) -> (
              match meaning with
              | NFChecked ty -> (LNominalField (se, index), ty)
              | NFRaw -> (LNominalField (se, index), TUnknown)
              | NFNominal m -> (LNominalField (se, index), TNominal m)
              | NFOpaque -> (LName "$opaque", TScriptInfo)))
      | TCtx -> (
          (* M4: the raw context keys resolve through the ScriptContext
             declaration in the PlutusV3 library (never hardcoded): the
             arity-only-typed field reads as the checked TxInfo, the Data
             field as raw redeemer bytes, the opaque field as the
             unnarrowed script info. The placeholders never lower (see the
             SBind structural law). *)
          let sctx = script_context_nominal ~span in
          let keys = String.concat ", " (List.map fst sctx.nfields) in
          match List.find_opt (fun (fname, _) -> fname = key) sctx.nfields with
          | None ->
              refuse code_ctx_path span
                (Printf.sprintf
                   "unknown context key `%s`: the raw context carries \
                    exactly %s (R2); unknown keys fail checking and there is \
                    no fallback to a global name (KRD-06)" key keys)
          | Some (_, NFChecked TTx) -> (LName "$ctx_tx", TTx)
          | Some (_, NFRaw) -> (LRedeemer, TBytes)
          | Some (_, NFOpaque) -> (LName "$script_info", TScriptInfo)
          | Some (_, (NFChecked _ | NFNominal _)) ->
              refuse code_ctx_path span
                (Printf.sprintf
                   "context key `%s` is not readable here: only the TxInfo, \
                    redeemer-data and opaque script-info fields of the \
                    ScriptContext read through a context (R2)" key))
      | TScriptInfo ->
          refuse code_unnarrowed span
            "the script info is unnarrowed under anyValidator (R2): narrow \
             it to one purpose before reading below it"
      | TUnknown ->
          refuse code_tx_view span
            (if noun = "datum" then
               "key lookup on the locked surface reads the checked tx and \
                datum parameters (KRD-06); this subject is not one of them"
             else
               Printf.sprintf
                 "key lookup on the locked surface reads the checked tx and \
                  %s parameters (KRD-06); this subject is not one of them"
                 noun)
      | _ ->
          refuse code_tx_view span
            (Printf.sprintf
               "symbol-key lookup reads the checked tx or %s parameter; \
                this subject is %s"
               noun
               (if sty = TDatum then
                  if noun = "datum" then ty_name sty else "the " ^ noun
                else ty_name sty)))
  | EIndex (subject, keys, span) -> (
      let (se, sty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl subject in
      ignore se;
      match sty, keys with
      | TTx, keys ->
          tx_view ~code:code_tx_view ~span
            ~spelling:
              ("tx["
              ^ String.concat ";" (List.map (fun k -> "`" ^ k) keys)
              ^ "]")
            keys
      | TCtx, first :: rest -> (
          (* M4: the first key resolves through the ScriptContext
             declaration; the TxInfo sub-path generalizes through view
             declarations in 3c. *)
          let sctx = script_context_nominal ~span in
          let keys = String.concat ", " (List.map fst sctx.nfields) in
          match List.find_opt (fun (fname, _) -> fname = first) sctx.nfields with
          | None ->
              refuse code_ctx_path span
                (Printf.sprintf
                   "unknown context key `%s`: the raw context carries \
                    exactly %s (R2)" first keys)
          | Some (_, NFOpaque) ->
              refuse code_unnarrowed span
                "the script info is unnarrowed under anyValidator (R2): \
                 narrow it to one purpose before reading below it"
          | Some (_, NFRaw) ->
              refuse code_ctx_path span
                (Printf.sprintf "ctx`%s is raw data: it takes no sub-reads"
                   first)
          | Some (_, NFChecked TTx) ->
              tx_view ~code:code_ctx_path ~span
                ~spelling:
                  ("ctx["
                  ^ String.concat ";" (List.map (fun k -> "`" ^ k) (first :: rest))
                  ^ "]")
                rest
          | Some (_, (NFChecked _ | NFNominal _)) ->
              refuse code_ctx_path span
                (Printf.sprintf
                   "context key `%s` is not readable here: only the TxInfo, \
                    redeemer-data and opaque script-info fields of the \
                    ScriptContext read through a context (R2)" first))
      | TCtx, [] -> assert false (* the parser keeps at least two keys *)
      | TScriptInfo, _ ->
          refuse code_unnarrowed span
            "the script info is unnarrowed under anyValidator (R2): narrow \
             it to one purpose before reading below it"
      | TNominal n, _ ->
          refuse code_tx_view span
            (Printf.sprintf
               "index-at-depth reads views on the checked tx parameter \
                (KRD-06); this subject is %s" n.nspelling)
      | _ ->
          refuse code_tx_view span
            "index-at-depth reads the checked tx parameter (KRD-06); this \
             subject is not the TxInfo parameter")
  | EMintAsset (slot, tn, span) -> (
      (* R1 policies take no context, so the mint view — a transaction
         read — refuses there. (Whether a tx/ctx parameter is in scope is
         exact: structural values can never be bound, see the SBind law.) *)
      let tx_in_scope =
        List.exists (fun (_, ty, _) -> ty = TTx || ty = TCtx) env
      in
      if not tx_in_scope then
        refuse code_ctx_path span
          "the mint view reads the transaction, but this policy takes no \
           context (an R1 validator policy takes no parameters)";
      (* M4: the mint view is available only when the library declares a
         view lowering through the mint prim (the argument-carrying syntax
         stays grammar; availability is declared). *)
      let mint_declared =
        match !current_lib with
        | None -> assert false (* check_program always loads the library *)
        | Some lib ->
            List.exists
              (fun (v : Locked_lib.view_decl) ->
                Locked_prim.view_prim_of_name v.Locked_lib.vprim
                = Some Locked_prim.V_mint_asset)
              lib.Locked_lib.lviews
      in
      if not mint_declared then
        refuse code_lib span
          "the PlutusV3 library declares no mint view: the \
           tx[`mint;`asset(`script;\"<token-name>\")] view is unavailable";
      (* The mint view (R3-MK's policy leg).  Policy slot: identity from
         context ONLY (FAM-2) — the symbolic `script; KRD-12 leaves identity
         literals unspelled on this surface, so any other slot refuses. *)
      (match slot with
       | SlotScript _ -> ()
       | SlotSym (spelling, sspan) | SlotBytes (spelling, sspan) ->
           refuse code_tx_view sspan
             (Printf.sprintf
                "the mint view's policy slot is the symbolic `script — the \
                 minted value is read under the transaction context's own \
                 policy id (FAM-2: identity from context only); KRD-12 \
                 leaves identity literals unspelled on the locked surface, \
                 and `%s` in the policy slot would fabricate one" spelling));
      (* Token name: even-length hex up to 32 bytes, possibly empty (the
         KRD-20 value-view identity law; empty = the NFT's empty name). *)
      let hex_digit = function
        | '0' .. '9' as c -> Some (Char.code c - Char.code '0')
        | 'a' .. 'f' as c -> Some (Char.code c - Char.code 'a' + 10)
        | 'A' .. 'F' as c -> Some (Char.code c - Char.code 'A' + 10)
        | _ -> None
      in
      let hex_bytes (text : string) : Bytes.t option =
        let n = String.length text in
        if n mod 2 <> 0 || n > 64 then None
        else
          let buffer = Bytes.create (n / 2) in
          let rec fill i =
            if i = n then Some buffer
            else
              match (hex_digit text.[i], hex_digit text.[i + 1]) with
              | Some hi, Some lo ->
                  Bytes.set buffer (i / 2) (Char.chr ((hi * 16) + lo));
                  fill (i + 2)
              | _ -> None
          in
          fill 0
      in
      (match hex_bytes tn with
       | Some bytes -> (LMintAsset bytes, TInt)
       | None ->
           refuse code_tx_view span
             (Printf.sprintf
                "the mint view's token name is even-length hex up to 32 \
                 bytes, possibly empty (KRD-20's value-view identity law); \
                 `%s` is not" tn)))
  | EIn (left, right, span) ->
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      (match rty with
       | TBytesList | TUnknown -> ()
       | _ ->
           refuse code_membership span
             "membership's right side is the signatory list (tx`signatories, \
              KRD-10)");
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      (match lty with
       | TBytes | TUnknown -> (LIn (le, re), TBool)
       | TBytesList -> (LInVec (le, re), TBoolVec)
       | _ ->
           refuse code_membership span
             "membership tests a byte key (a signatory hash) against the \
              signatory list (KRD-10); this left side is not a byte value")
  | ECmp (op, left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      let subject_tyname ty =
        if ty = TDatum && noun <> "datum" then "the " ^ noun else ty_name ty
      in
      if known_mismatch lty rty then
        refuse code_cmp_types span
          (Printf.sprintf
             "this comparison joins %s with %s; the locked surface compares \
              like units only — Lovelace and PosixTime are units rather than \
              widths, and byte arrays have only bytewise equality (KRD-09)"
             (subject_tyname lty) (subject_tyname rty))
      else
        (match op with
        | Eq | Ne -> (
            match lty, rty with
            | TBool, TBool ->
                ((if op = Eq then LEqBool (le, re) else LNeBool (le, re)), TBool)
            | TBytesList, _ | _, TBytesList ->
                refuse code_cmp_types span
                  "a byte list compares only through membership (KRD-10); \
                   use `in` instead"
            | TDataList, _ | _, TDataList ->
                refuse code_cmp_types span
                  "a data list is not a scalar: count it or read its head \
                   first (count[...] / first[...])"
            | TNominal _, _ | _, TNominal _ ->
                refuse code_cmp_types span
                  "a nominal value is not a scalar: read its fields first"
            | TBoolVec, _ | _, TBoolVec ->
                refuse code_cmp_types span
                  "a Boolean vector is not a scalar: reduce it first (KRD-08)"
            | (TBool, TUnknown) | (TUnknown, TBool) ->
                refuse code_cmp_types span
                  "this comparison joins a Boolean with an unchecked datum \
                   field; no Boolean wire encoding is pinned for unchecked \
                   fields (T_bool/T_data/T_value), so the locked surface \
                   refuses the equality instead of guessing a shape at \
                   runtime (KRD-09: like units only)"
            | (TBytes | TUnknown), (TBytes | TUnknown) ->
                ((if op = Eq then LEqBytes (le, re) else LNeBytes (le, re)),
                 TBool)
            | _ ->
                (if op = Eq then (LCmpInt (IEq, le, re), TBool)
                 else (LNot (LCmpInt (IEq, le, re)), TBool)))
        | Ge | Gt | Le | Lt ->
            if
              not
                ((is_int_family lty || lty = TUnknown)
                && (is_int_family rty || rty = TUnknown))
            then
              refuse code_cmp_types span
                "ordering comparisons hold between integer widths (PosixTime \
                 and integer); byte arrays have no locked ordering comparison \
                 — only bytewise equality is attested";
            let node =
              match op with
              | Ge -> LCmpInt (IGe, le, re)
              | Gt -> LCmpInt (IGt, le, re)
              | Le -> LCmpInt (ILe, le, re)
              | Lt -> LCmpInt (ILt, le, re)
              | _ -> assert false
            in
            (node, TBool))
  | EAnd (left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      if (lty = TBool || lty = TUnknown) && (rty = TBool || rty = TUnknown)
      then (LAnd (le, re), TBool)
      else
        refuse code_cmp_types span
          "this conjunction composes Booleans; a Boolean vector is not a \
           scalar — reduce it first (KRD-07, KRD-08)"
  | EOr (left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      if (lty = TBool || lty = TUnknown) && (rty = TBool || rty = TUnknown)
      then (LOr (le, re), TBool)
      else
        refuse code_cmp_types span
          "this disjunction composes Booleans; a Boolean vector is not a \
           scalar — reduce it first (KRD-07, KRD-08)"
  | EAdd (left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      let addable ty = is_int_family ty || ty = TUnknown in
      if addable lty && addable rty then
        (LAdd (le, re), (if lty = TPosix || rty = TPosix then TPosix else TInt))
      else
        refuse code_cmp_types span
          "addition holds between integer widths (PosixTime, integer; the \
           CU-039 waitTime+lockTime fence); these operands are not integer \
           widths"
  | EReduce (rop, operand, span) ->
      let (oe, oty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl operand in
      (* Fuse through bound vectors transitively (see check_expr's env law
         above): an alias chain (`b:a; +/b`) follows every LName link to the
         underlying LInVec.  Every chain link materializes nothing (CBind
         skips TBoolVec bindings), so an unfused link would leave the
         reduction reading a name that was never bound — an unlocated
         emission crash.  The check env is built sequentially (a binding
         only sees earlier names), so the walk terminates. *)
      let rec vector_of (e : lexpr) : lexpr option =
        match e with
        | LName n -> (
            match List.find_opt (fun (m, _, _) -> m = n) env with
            | Some (_, _, stored) -> vector_of stored
            | None -> None)
        | LInVec _ -> Some e
        | _ -> None
      in
      let oe = match vector_of oe with Some v -> v | None -> oe in
      let oty =
        match oe with
        | LInVec _ -> TBoolVec
        | _ -> oty
      in
      (match rop, oty with
      | RSum, (TBoolVec | TUnknown) -> (LSumVec oe, TInt)
      | RAll, (TBoolVec | TUnknown) -> (LAllVec oe, TBool)
      | RSum, TBool ->
          refuse code_reduce span
            "+/ reduces a Boolean vector (the KRD-08 threshold idiom), not a \
             scalar Boolean; this operand is already a scalar"
      | RAll, TBool ->
          refuse code_reduce span
            "&/ reduces a Boolean vector (the KRD-08 all-hold idiom), not a \
             scalar Boolean; this operand is already a scalar"
      | _ ->
          refuse code_reduce span
            (Printf.sprintf
               "the %s reduction reduces a Boolean vector or an integer list; \
                this operand is %s (KRD-08)"
               (if rop = RSum then "+/" else "&/")
               (ty_name oty)))
  | ECall (name, args, span) ->
      (* M2: a value binding shadows every lambda of the same name. *)
      if List.exists (fun (n, _, _) -> n = name) env then
        refuse code_call_misuse span
          (Printf.sprintf
             "`%s` is bound to data, not a function: only lambdas, \
              projections and types apply" name)
      else
        let callee =
          match resolve_static ~lambdas ~statetbl name with
          | SLambda lam -> `Inline (lam, [])
          | SProj (lam, fixed) -> `Inline (lam, fixed)
          | SType (_, spelling) ->
              refuse code_call_misuse span
                (Printf.sprintf "`%s` is the type %s, not a function" name
                   spelling)
          | SNone ->
              (* M4: no lambda of that name — a primitive table entry
                 applies (program lambdas shadow prims, KRD-06). *)
              if Locked_prim.is_expression_prim name then `Prim
              else
                refuse code_call_misuse span
                  (Printf.sprintf
                     "unknown function `%s`: calls apply a lambda defined in \
                      this artifact (KRD-06: no fallback to a global name)"
                     name)
        in
        (match callee with
         | `Prim ->
             check_prim_call ~ctor_name ~ctor_fields ~noun ~env ~lambdas
               ~find_module ~stack ~prefix ~statetbl ~span name args
         | `Inline (lam, fixed) ->
             let (lx, ty, st) =
               check_call ~ctor_name ~ctor_fields ~noun ~env ~lambdas
                 ~find_module ~stack ~prefix ~statetbl ~callee:lam ~fixed
                 ~span args
             in
             (match st with
              | SNone -> (lx, ty)
              | s ->
                  (* A static result re-enters the table under a fresh name:
                     the helper's own table is restored on return. *)
                  let c = fresh_static "c" in
                  statetbl := (c, s) :: !statetbl;
                  (LName c, ty)))
  | EProj (name, fixed_exprs, span) ->
      if List.exists (fun (n, _, _) -> n = name) env then
        refuse code_call_misuse span
          (Printf.sprintf
             "`%s` is bound to data, not a function: only lambdas and \
              projections project" name)
      else
        let (lam, prev) =
          match resolve_static ~lambdas ~statetbl name with
          | SLambda lam -> (lam, [])
          | SProj (lam, prev) -> (lam, prev)
          | SType (_, spelling) ->
              refuse code_call_misuse span
                (Printf.sprintf "`%s` is the type %s, not a function" name
                   spelling)
          | SNone ->
              refuse code_call_misuse span
                (Printf.sprintf
                   "unknown function `%s`: projections project a lambda \
                    defined in this artifact" name)
        in
        let total =
          prev
          @ List.map
              (check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas
                 ~find_module ~stack ~prefix ~statetbl)
              fixed_exprs
        in
        if List.length total >= List.length lam.lparams then
          refuse code_call_misuse span
            (Printf.sprintf
               "`%s` takes %d parameters; the projection fixes %d and leaves \
                no parameter open — apply it instead"
               name (List.length lam.lparams) (List.length total));
        let p = fresh_static "p" in
        statetbl := (p, SProj (lam, total)) :: !statetbl;
        (LName p, TStatic)
  | ETypeRef ((module_name, module_span), (type_name, type_span)) -> (
      (* M2: a static type argument resolves like a combinator's declared
         type (KRD-14); M4: PlutusV3.* resolves through the adapter
         library's own nominal declarations. *)
      let bind_nominal (n : nominal) (spelling : string) =
        let t = fresh_static "t" in
        statetbl := (t, SType (n, spelling)) :: !statetbl;
        (LName t, TStatic)
      in
      if module_name = "PlutusV3" then
        match !current_lib with
        | None -> assert false (* check_program always loads the library *)
        | Some lib -> (
            match
              List.find_opt
                (fun (t : Locked_lib.typedef) -> t.Locked_lib.tname = type_name)
                lib.Locked_lib.ltypes
            with
            | None ->
                refuse code_combinator type_span
                  (Printf.sprintf
                     "type %s is not declared by the PlutusV3 adapter library \
                      (KRD-14)" type_name)
            | Some td -> (
                match td.Locked_lib.ttag, td.Locked_lib.tarity_only with
                | Some _, None ->
                    bind_nominal
                      (nominal_of_typedef ~lib ~stack:[] td)
                      ("PlutusV3." ^ type_name)
                | Some _, Some _ ->
                    refuse code_call_misuse type_span
                      (Printf.sprintf
                         "`PlutusV3.%s` is an arity-only view type: it reads \
                          through declared views on the checked tx, never as \
                          a cast target" type_name)
                | None, _ ->
                    refuse code_call_misuse type_span
                      (Printf.sprintf "`PlutusV3.%s` is opaque: it has no \
                                      checkable shape" type_name)))
      else
        match find_module module_name with
        | None ->
            refuse code_import module_span
              (Printf.sprintf
                 "unknown datum module `%s: the installed module set does not \
                  declare it; datum types come from imported modules, never \
                  inline declarations (KRD-14)" module_name)
        | Some schema -> (
            match
              List.find_opt
                (fun (c : FD.constructor) -> c.FD.cname = type_name)
                schema.FD.constructors
            with
            | None ->
                refuse code_combinator type_span
                  (Printf.sprintf
                     "type %s is not declared by the imported module %s (%s) \
                      (KRD-14)" type_name module_name schema.FD.module_name)
            | Some ctor ->
                let spelling = module_name ^ "." ^ type_name in
                bind_nominal (nominal_of_ctor ctor spelling) spelling))

(** M4: apply one expression prim from the primitive table
    ([Locked_prim.is_expression_prim] gated the call): [constrTag] and
    [constrFields] read one Constr data cell; [count] and [first] consume a
    data list (a signatory list, Constr fields, or an unchecked list
    field — never a scalar). A static argument refuses: lambdas,
    projections and types never flow into a prim. *)
and check_prim_call ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : (string * ty * lexpr) list)
    ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) ~(span : S.span) (name : string)
    (arg_exprs : expr list) : lexpr * ty =
  if name = "cast" then
    check_cast ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack
      ~prefix ~statetbl ~span arg_exprs
  else (
    if List.length arg_exprs <> 1 then
    refuse code_call_misuse span
      (Printf.sprintf "`%s` takes 1 argument; this call supplies %d" name
         (List.length arg_exprs));
  let arg =
    check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module
      ~stack ~prefix ~statetbl (List.hd arg_exprs)
  in
  let (lx, ty) =
    match arg with
    | AStatic _ ->
        refuse code_call_misuse span
          (Printf.sprintf
             "`%s` takes data, not a static value: lambdas, projections and \
              types never flow into a primitive" name)
    | AVal (lx, ty) -> (lx, ty)
  in
  (match name with
   | "constrTag" -> (
       match ty with
       | TBytes | TUnknown -> (LConstrTag lx, TInt)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`constrTag` reads a Constr data cell; this argument is %s"
                (ty_name other)))
   | "constrFields" -> (
       match ty with
       | TBytes | TUnknown -> (LConstrFields lx, TDataList)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`constrFields` reads a Constr data cell; this argument is %s"
                (ty_name other)))
   | "count" -> (
       match ty with
       | TBytesList | TDataList | TUnknown -> (LCount lx, TInt)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`count` counts a data list (a signatory list, Constr fields, \
                 or an unchecked list field); this argument is %s"
                (ty_name other)))
   | "first" -> (
       match ty with
       | TBytesList -> (LFirst lx, TBytes)
       | TDataList | TUnknown -> (LFirst lx, TUnknown)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`first` reads the head of a data list; this argument is %s"
                (ty_name other)))
   | _ -> assert false (* the caller gates on is_expression_prim *)))

(** M4: [cast[Type; value]] checks one Constr data cell against a declared
    nominal type (an imported datum-module constructor or an explicit-field
    PlutusV3 nominal) and reads it as a nominal value. *)
and check_cast ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : (string * ty * lexpr) list)
    ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) ~(span : S.span)
    (arg_exprs : expr list) : lexpr * ty =
  if List.length arg_exprs <> 2 then
    refuse code_call_misuse span
      (Printf.sprintf
         "`cast` takes the declared type and the cell (2 arguments); this \
          call supplies %d" (List.length arg_exprs));
  let targ =
    check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module
      ~stack ~prefix ~statetbl (List.nth arg_exprs 0)
  in
  let nominal =
    match targ with
    | AStatic (SType (n, _)) -> n
    | AStatic _ ->
        refuse code_call_misuse span
          "`cast`'s first argument is the declared type, as in \
           cast[Module.Type; value]: a lambda or projection is not a type"
    | AVal _ ->
        refuse code_call_misuse span
          "`cast`'s first argument is the declared type, as in \
           cast[Module.Type; value]"
  in
  let carg =
    check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module
      ~stack ~prefix ~statetbl (List.nth arg_exprs 1)
  in
  let lx =
    match carg with
    | AStatic _ ->
        refuse code_call_misuse span
          "`cast` checks data, not a static value: lambdas, projections and \
           types never flow into a primitive"
    | AVal (lx, ty) -> (
        match ty with
        | TBytes | TUnknown -> lx
        | other ->
            refuse code_call_misuse span
              (Printf.sprintf
                 "`cast` checks a Constr data cell against the declared type \
                  %s; this cell is %s" nominal.nspelling (ty_name other)))
  in
  ( LCast
      { ctag = nominal.ntag;
        carity = List.length nominal.nfields;
        cspelling = nominal.nspelling;
        csubject = lx },
    TNominal nominal )

(** M2: check one static argument (shared by calls and projections). *)
and check_static_arg ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : (string * ty * lexpr) list)
    ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) (e : expr) : static_arg =
  let (lx, ty) =
    check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module
      ~stack ~prefix ~statetbl e
  in
  match ty with
  | TStatic -> (
      match lx with
      | LName m -> (
          match resolve_static ~lambdas ~statetbl m with
          | SNone ->
              invalid_arg "locked_surface: a static argument without a value"
          | s -> AStatic s)
      | _ -> invalid_arg "locked_surface: a static argument without a name")
  | TTx | TDatum | TCtx | TScriptInfo ->
      let what =
        match ty with
        | TTx -> "the tx parameter"
        | TDatum -> "the " ^ noun ^ " parameter"
        | TCtx -> "the context parameter"
        | TScriptInfo -> "the script info"
        | _ -> assert false
      in
      refuse code_call_misuse (span_of_expr e)
        (Printf.sprintf
           "%s is a checked value, not data: it cannot be passed as a call \
            argument — read its views first (KRD-06)" what)
  | _ -> AVal (lx, ty)

(** M2: inline one full application. Returns the result shape, type and
    static value ([SNone] for data). *)
and check_call ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : (string * ty * lexpr) list)
    ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) ~(callee : lambda)
    ~(fixed : static_arg list) ~(span : S.span) (arg_exprs : expr list) :
    lexpr * ty * static =
  let new_args =
    List.map
      (check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas
         ~find_module ~stack ~prefix ~statetbl)
      arg_exprs
  in
  let all = fixed @ new_args in
  let want = List.length callee.lparams and got = List.length all in
  if got <> want then
    refuse code_call_misuse span
      (Printf.sprintf "`%s` takes %d parameter%s; this call supplies %d"
         callee.lname want
         (if want = 1 then "" else "s")
         got);
  if List.mem callee.lname stack then
    refuse code_call_misuse span
      (Printf.sprintf
         "recursive call of `%s`: calls lower by static inlining, so a \
          lambda cannot apply itself, directly or through another lambda"
         callee.lname);
  (* Bind the parameters and inline the body (typed where applied). The
     inlining table is restored afterwards: helper-internal static
     bindings must not leak into the caller. *)
  let saved = !statetbl in
  Fun.protect
    ~finally:(fun () -> statetbl := saved)
    (fun () ->
      let env = ref env in
      List.iter2
        (fun pname arg ->
          match arg with
          | AVal (lx, ty) ->
              (* The argument evaluates once into [$aN]; the parameter
                 name materializes over it (uses lower through [pname],
                 so it must be bound — shadowing across calls is sound
                 because each inline body follows its own binds). *)
              let a = fresh_static "a" in
              prefix := CBind (a, lx, ty) :: !prefix;
              prefix := CBind (pname, LName a, ty) :: !prefix;
              env := (a, ty, lx) :: (pname, ty, LName a) :: !env
          | AStatic s -> statetbl := (pname, s) :: !statetbl)
        callee.lparams all;
      let stack = callee.lname :: stack in
      let (body_env, last) =
        check_body ~ctor_name ~ctor_fields ~noun ~lambdas ~find_module ~stack
          ~prefix ~statetbl !env callee.lbody
      in
      let (flx, fty) =
        match callee.lfinal with
        | Some (final_expr, _) ->
            check_expr ~ctor_name ~ctor_fields ~noun ~env:body_env ~lambdas
              ~find_module ~stack ~prefix ~statetbl final_expr
        | None -> (
            match last with
            | Some (lx, ty) -> (lx, ty)
            | None ->
                refuse code_call_misuse callee.lspan
                  (Printf.sprintf
                     "`%s` must end with a value: a final expression or a \
                      trailing binding" callee.lname))
      in
      let fst =
        if fty = TStatic then
          match flx with
          | LName m -> resolve_static ~lambdas ~statetbl m
          | _ -> SNone
        else SNone
      in
      (flx, fty, fst))

(** M2: check one body, accumulating checked statements into [prefix] in
    reverse (the caller reverses once). Returns the grown environment and
    the trailing binding, if any. *)
and check_body ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref)
    (env : (string * ty * lexpr) list) (body : (stmt * S.span) list) :
    (string * ty * lexpr) list * (lexpr * ty) option =
  (* The checked second parameter's rendering in type-naming refusals. *)
  let subject_tyname ty =
    if ty = TDatum && noun <> "datum" then "the " ^ noun else ty_name ty
  in
  List.fold_left
    (fun (env, last) (stmt, span) ->
      match stmt with
      | SRequire (message, cond, kw_span) ->
          let (ce, cty) =
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~find_module ~stack ~prefix ~statetbl cond
          in
          (match cty with
           | TBool -> ()
           | TBoolVec ->
               refuse code_require kw_span
                 "require takes one scalar Boolean (KRD-07); this condition \
                  is a Boolean vector — reduce it first (KRD-08: +/ or &/)"
           | other ->
               refuse code_require kw_span
                 (Printf.sprintf
                    "require takes one scalar Boolean (KRD-07); this \
                     condition is %s" (subject_tyname other)));
          prefix := CRequire (message, ce, span) :: !prefix;
          (env, last)
      | SBind (name, value, _) ->
          let (ve, vty) =
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~find_module ~stack ~prefix ~statetbl value
          in
          (* The SBind structural law: checked values never lower, so
             binding one refuses located instead of reaching an unbound
             name at lowering. Static bindings live in the inlining table
             only (never the value environment); a data binding removes
             any static of the same name (rebinding shadows). *)
          let env =
            match vty with
            | TStatic -> (
                let st =
                  match ve with
                  | LName m -> resolve_static ~lambdas ~statetbl m
                  | _ -> SNone
                in
                statetbl := (name, st) :: List.remove_assoc name !statetbl;
                env)
            | _ ->
                statetbl := List.remove_assoc name !statetbl;
                let structural_noun =
                  match vty with
                  | TTx -> Some "the tx parameter"
                  | TDatum -> Some ("the " ^ noun ^ " parameter")
                  | TCtx -> Some "the context parameter"
                  | TScriptInfo -> Some "the script info"
                  | _ -> None
                in
                (match structural_noun with
                 | Some what ->
                     refuse code_structural_bind span
                       (Printf.sprintf
                          "%s is a checked value, not data: it cannot be \
                           bound to a name — read its views directly \
                           (KRD-06)" what)
                 | None -> ());
                (name, vty, ve) :: env
          in
          prefix := CBind (name, ve, vty) :: !prefix;
          (env, Some (ve, vty))
      | SExpr (value, _) ->
          let (ve, vty) =
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~find_module ~stack ~prefix ~statetbl value
          in
          (match vty with
           | TTx | TDatum | TCtx | TScriptInfo ->
               let what =
                 match vty with
                 | TTx -> "the tx parameter"
                 | TDatum -> "the " ^ noun ^ " parameter"
                 | TCtx -> "the context parameter"
                 | TScriptInfo -> "the script info"
                 | _ -> assert false
               in
               refuse code_structural_bind span
                 (Printf.sprintf
                    "%s is a checked value, not data: it cannot stand alone \
                     as a statement (KRD-06)" what)
           | _ -> ());
          prefix := CExpr (ve, span) :: !prefix;
          (env, last))
    (env, None) body




(** Check the whole program; raise a located refusal on the first law
    violation.  Returns the exported policy's checked shape. *)
let check_program ~(dir : string) (prog : program) : checked_program =
  (* 0. The PlutusV3 adapter library is always loaded (the sibling file,
     else the embedded library): nominal types, context keys, views and
     combinators resolve through its declarations. *)
  current_lib :=
    Some
      (match Locked_lib.load_full ~dir "PlutusV3" with
       | Some lib -> lib
       | None ->
           refuse code_lib
             (point_span ~line:1 ~col:1)
             "the PlutusV3 adapter library is missing from the binary");
  (* 1. Imports resolve front to back (M3): the sibling file, the embedded
     library, the installed module set (see Locked_lib.load). *)
  let modules =
    List.filter_map
      (fun (name, span) ->
        if name = "PlutusV3" then None
        else
          match Locked_lib.load ~dir name with
          | Some schema -> Some (FD.normalize name, schema)
          | None ->
              refuse code_import span
                (Printf.sprintf
                   "unknown datum module `%s: no %s.karda beside the \
                    importing file, no embedded library, and the installed \
                    module set does not declare it; datum types come from \
                    imported modules, never inline declarations (KRD-14)"
                   name name))
      prog.pimports
  in
  let find_module name = List.assoc_opt (FD.normalize name) modules in
  (* 2. The locked four-part module form (KRD-03). *)
  if prog.plambdas = [] then
    refuse code_module_form eof_span
      "the locked module form needs a policy lambda: \
       name:{[tx;datum] require[\"msg\"; condition]; ...; 1b }; (KRD-03)";
  (* M4: the combinator resolves through the library's declarations. *)
  let decl_names () =
    match !current_lib with
    | None -> assert false (* check_program always loads the library *)
    | Some lib ->
        List.map
          (fun (d : Locked_lib.combinator_decl) -> d.Locked_lib.cname)
          lib.Locked_lib.lcombinators
  in
  (match prog.pcombinators with
   | [] ->
       let forms =
         match !current_lib with
         | None -> assert false
         | Some lib ->
             List.map
               (fun (d : Locked_lib.combinator_decl) ->
                 if d.Locked_lib.cpurpose = "none" then
                   Printf.sprintf "name:PlutusV3.%s[policy]"
                     d.Locked_lib.cname
                 else
                   Printf.sprintf "name:PlutusV3.%s[Module.Type; policy]"
                     d.Locked_lib.cname)
               lib.Locked_lib.lcombinators
       in
       refuse code_module_form eof_span
         (Printf.sprintf
            "the locked module form applies a purpose combinator (KRD-03): \
             %s; — this artifact applies none"
            (String.concat "; or " forms))
   | [ _ ] -> ()
   | first :: second :: _ ->
       refuse code_export second.cspan
         (Printf.sprintf
            "exactly one entry is selected: this artifact applies a purpose \
             combinator more than once (%s and %s) (KRD-05)"
            (fst first.ccomb) (fst second.ccomb)));
  let combinator = List.hd prog.pcombinators in
  let (comb_name, comb_span) = combinator.ccomb in
  let decl =
    match !current_lib with
    | None -> assert false (* check_program always loads the library *)
    | Some lib -> (
        match
          List.find_opt
            (fun (d : Locked_lib.combinator_decl) ->
              d.Locked_lib.cname = comb_name)
            lib.Locked_lib.lcombinators
        with
        | None ->
            refuse code_combinator comb_span
              (Printf.sprintf
                 "`%s` is not declared by the PlutusV3 adapter library: the \
                  declared combinators are %s"
                 comb_name (String.concat ", " (decl_names ())))
        | Some d -> d)
  in
  let kind =
    match decl.Locked_lib.cpurpose, decl.Locked_lib.carity with
    | "spending", 2 -> KSpending
    | "rewarding", 2 -> KRewarding
    | "minting", 2 -> KMinting
    | "certifying", 2 -> KCertifying
    | "voting", 2 -> KVoting
    | "proposing", 2 -> KProposing
    | "none", 0 -> KNoPurpose
    | "none", 1 -> KAnyPurpose
    | _ -> assert false (* the lib parser validates purpose+arity shapes *)
  in
  let noun = decl.Locked_lib.cnoun in
  let combinator_name = comb_name in
  (* M4: the SI shape and subject rule come from the declaration's subject
     clause (the lib parser validated both against nominal types). *)
  let (cp_si_tag, cp_si_arity, cp_subject) =
    match kind with
    | KNoPurpose | KAnyPurpose -> (0, 0, SSelf)
    | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing -> (
        match decl.Locked_lib.csubject with
        | None -> assert false (* subjects are required for named purposes *)
        | Some Locked_lib.SSelf -> (0, 0, SSelf)
        | Some (Locked_lib.SField { sitype; sifield; just }) -> (
            match !current_lib with
            | None -> assert false
            | Some lib -> (
                match
                  List.find_opt
                    (fun (t : Locked_lib.typedef) -> t.Locked_lib.tname = sitype)
                    lib.Locked_lib.ltypes
                with
                | None -> assert false
                | Some td -> (
                    match td.Locked_lib.ttag with
                    | None -> assert false
                    | Some tag ->
                        let rec index_of i = function
                          | [] -> assert false
                          | (fname, _) :: rest ->
                              if fname = sifield then i
                              else index_of (i + 1) rest
                        in
                        let idx = index_of 0 td.Locked_lib.tfields in
                        ( tag,
                          List.length td.Locked_lib.tfields,
                          (if just then SJustField idx else SField idx) )))))
  in
  (* R1/R2 declare no datum type; the named combinators resolve theirs
     through the imported module (KRD-14). *)
  let (ctor_fields, ctor_name, cp_tag, cp_arity, cp_declared) =
    match kind with
    | KNoPurpose | KAnyPurpose -> (
        match (combinator.cmodule, combinator.ctype) with
        | None, None -> ([], "", 0, 0, "")
        | _ ->
            refuse code_combinator combinator.cspan
              (Printf.sprintf
                 "`%s` takes the policy alone (no datum type): PlutusV3.%s[policy]"
                 comb_name comb_name))
    | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
        let ((module_name, module_span), (type_name, type_span)) =
          match (combinator.cmodule, combinator.ctype) with
          | Some m, Some t -> (m, t)
          | _ ->
              refuse code_combinator combinator.cspan
                (Printf.sprintf
                   "`%s` takes the declared datum type and the policy: \
                    PlutusV3.%s[Module.Type; policy]" comb_name comb_name)
        in
        let schema =
          match find_module module_name with
          | Some schema -> schema
          | None ->
              refuse code_import module_span
                (Printf.sprintf
                   "%s's datum module %s is not imported by this \
                    artifact's imports: line (KRD-03: import the datum \
                    module; KRD-14: datum types come from imported modules)"
                   combinator_name module_name)
        in
        let ctor =
          match
            List.find_opt
              (fun (c : FD.constructor) -> c.FD.cname = type_name)
              schema.FD.constructors
          with
          | Some ctor -> ctor
          | None ->
              refuse code_combinator type_span
                (Printf.sprintf
                   "type %s is not declared by the imported module %s (%s): \
                    the module's constrType records declare %s (KRD-14)"
                   type_name module_name schema.FD.module_name
                   (match schema.FD.constructors with
                    | [] ->
                        "no recorded shape (the module is name-resolvable, \
                         shape-unrecorded)"
                    | cs ->
                        String.concat ", "
                          (List.map
                             (fun (c : FD.constructor) -> c.FD.cname)
                             cs)))
        in
        ( ctor.FD.cfields,
          ctor.FD.cname,
          ctor.FD.ctag,
          List.length ctor.FD.cfields,
          Printf.sprintf "%s.%s" module_name type_name )
  in
  (* 3. The policy lambda. *)
  let (policy_name, policy_span) = combinator.cpolicy in
  let policy =
    match
      List.find_opt (fun (l : lambda) -> l.lname = policy_name) prog.plambdas
    with
    | Some lambda -> lambda
    | None ->
        refuse code_combinator policy_span
          (Printf.sprintf
             "%s's policy `%s` is not a lambda defined in \
              this artifact (KRD-03: a named pure policy lambda)"
             combinator_name policy_name)
  in
  (* R1 takes no parameters; R2 takes exactly [ctx]; the named
     combinators take exactly [tx;subject]. *)
  (match kind with
   | KNoPurpose ->
       if policy.lparams <> [] then
         refuse code_r1_arity policy.lspan
           (Printf.sprintf
              "the validator policy takes no parameters — [] -> Bool (R1: \
               the program cannot read the transaction); this lambda takes \
               %d parameters" (List.length policy.lparams))
   | KAnyPurpose ->
       if List.length policy.lparams <> 1 then
         refuse code_r2_arity policy.lspan
           (Printf.sprintf
              "the anyValidator policy takes exactly [ctx] — [Context] -> \
               Bool (R2: the raw context with tx, redeemer and scriptInfo); \
               this lambda takes %d parameters"
              (List.length policy.lparams))
   | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
       if List.length policy.lparams <> 2 then
         refuse code_combinator policy.lspan
           (Printf.sprintf
              "the policy lambda takes exactly [tx;%s] — [TxInfo; %s] -> Bool \
               (KRD-03/KRD-04); this lambda takes %d parameters"
              (match kind with
               | KSpending -> "datum"
               | KRewarding -> "cred"
               | KMinting -> "policy"
               | KCertifying -> "cert"
               | KVoting -> "voter"
               | KProposing -> "proposal"
               | KNoPurpose | KAnyPurpose -> assert false)
              ctor_name (List.length policy.lparams)));
  (* Helper lambdas: structural records (closed names), no type discipline. *)
  List.iter
    (fun (l : lambda) ->
      if l.lname <> policy_name then check_names ~params:l.lparams l)
    prog.plambdas;
  (* The checked second parameter's rendering in type-naming refusals. *)
  let subject_tyname ty =
    if ty = TDatum && noun <> "datum" then "the " ^ noun else ty_name ty
  in
  let base_env =
    match kind, policy.lparams with
    | KNoPurpose, [] -> []
    | KAnyPurpose, [ ctx_param ] -> [ (ctx_param, TCtx, LName ctx_param) ]
    | ( (KSpending | KRewarding | KMinting | KCertifying | KVoting
        | KProposing),
        [ tx_param; datum_param ] ) ->
        [ (tx_param, TTx, LName tx_param);
          (datum_param, TDatum, LName datum_param) ]
    | _ -> assert false (* the arity checks above fix every shape *)
  in
  (* The policy body: statements in order; the environment grows with each
     binding (q's sequential scope). Calls inline into [prefix] (M2). *)
  fresh_id := 0;
  let prefix = ref [] in
  let statetbl = ref [] in
  let stack = [ policy.lname ] in
  let (body_env, _) =
    check_body ~ctor_name ~ctor_fields ~noun ~lambdas:prog.plambdas
      ~find_module ~stack ~prefix ~statetbl base_env policy.lbody
  in
  let stmts = List.rev !prefix in
  (* 4. The policy's result must be one scalar Boolean (KRD-04). *)
  let final =
    match policy.lfinal with
    | Some (final_expr, final_span) ->
        let (fe, fty) =
          check_expr ~ctor_name ~ctor_fields ~noun ~env:body_env
            ~lambdas:prog.plambdas ~find_module ~stack ~prefix ~statetbl
            final_expr
        in
        (match fty with
         | TBool -> ()
         | TBoolVec ->
             refuse code_bool_result final_span
               "the policy's result is a Boolean vector: reduce it first \
                (KRD-04: the adapter statically rejects a policy function \
                with a non-Boolean result; KRD-08 for the reduction)"
         | other ->
             refuse code_bool_result final_span
               (Printf.sprintf
                  "the policy's result must be a scalar Boolean (KRD-04: \
                   the adapter statically rejects a policy function with a \
                   non-Boolean result); this result is %s"
                  (subject_tyname other)));
        Some fe
    | None -> (
        (* A trailing binding is the value (q's statement-value rule). *)
        match List.rev stmts with
        | CBind (_, ve, vty) :: _ ->
            (match vty with
             | TBool -> ()
             | TBoolVec ->
                 refuse code_bool_result policy.lspan
                   "the policy's trailing binding is a Boolean vector: \
                    reduce it first (KRD-04, KRD-08)"
             | other ->
                 refuse code_bool_result policy.lspan
                   (Printf.sprintf
                      "the policy's trailing binding must be a scalar \
                       Boolean (KRD-04); this binding is %s"
                      (subject_tyname other)));
            Some ve
        | _ ->
            refuse code_bool_result policy.lspan
              "the policy lambda must end with a Boolean value: a require \
               sequence followed by 1b/0b, a name, or a comparison (KRD-03, \
               KRD-07")
  in
  (* 5. The export registration (KRD-05). *)
  (match prog.pexports with
   | [] ->
       refuse code_module_form eof_span
         "the locked module form registers its entry explicitly (KRD-03): \
          PlutusV3.exportValidator[`name; value]; — this artifact registers \
          no entry (a no-export posture records the gap in LIMITATIONS, it \
          does not check green)"
   | [ _ ] -> ()
   | _ :: second :: _ ->
       refuse code_export second.espan
         "exactly one entry is selected (KRD-05): this artifact registers \
          more than one exportValidator entry");
  let export = List.hd prog.pexports in
  let (sym_name, sym_span) = export.esym in
  let (value_name, _value_span) = export.evalue in
  if value_name <> combinator.cbind then
    refuse code_export export.espan
      (Printf.sprintf
         "the registered value must be the %s binding `%s` \
          (KRD-05: entry selection is explicit); this registration names `%s`"
         combinator_name combinator.cbind value_name);
  let sym_resolves =
    List.exists (fun (l : lambda) -> l.lname = sym_name) prog.plambdas
    || sym_name = combinator.cbind
  in
  if not sym_resolves then
    refuse code_export sym_span
      (Printf.sprintf
         "the export symbol `%s` names no binding in this artifact (KRD-05)"
         sym_name);
  { cp_kind = kind;
    cp_combinator = comb_name;
    cp_noun = noun;
    cp_declared;
    cp_tag;
    cp_arity;
    cp_si_tag;
    cp_si_arity;
    cp_subject;
    cp_stmts = stmts;
    cp_final = final;
    cp_policy_span = policy.lspan;
    cp_mentions_mint = body_mentions_mint stmts final }

