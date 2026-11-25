(** Performance optimizations for CPS transformation *)

module StringMap = Map.Make(String)

(** Merge condition lists efficiently using a map *)
let merge_condition_lists lists =
  let map = 
    List.fold_left
      (fun acc_map (var, conds) ->
        StringMap.update var 
          (function
            | None -> Some conds
            | Some existing -> Some (conds @ existing))
          acc_map)
      StringMap.empty
      lists
  in
  StringMap.bindings map

(** Bind a primop result to a fresh continuation. Inlined here to keep
    transform_perf independent of transform_validate. *)
(* L11: shared implementation; the "wsi" prefix preserves historical
   fresh-name hints in generated terms. *)
let bind_primop op args result_var body =
  let k = Transform_utils.fresh_cont "wsi" in
  Cps_ast.TLetCont (k, [result_var], body, Cps_ast.TPrimApp (op, args, k))

(** Wrap a scalar term as a Plutus [Data] value via the appropriate
    constructor (bytestring scalar → [bData], otherwise → [iData]).
    Returns a CPS chain that binds the result to [result_var] before
    running [body]. The wrapper must match the scalar kind: wrapping
    a PIC X OCCURS array's empty initial element with [iData] faults
    the first typed use ([iData (con bytestring #)], CU-145). *)
let wrap_as_data scalar_term result_var body =
  let primop =
    match scalar_term with
    | Cps_ast.TValue (Cps_ast.VByteString _) -> Cps_ast.PBData
    | _ -> Cps_ast.PIData
  in
  bind_primop primop [scalar_term] result_var body

(** Build a Plutus [Data] list of [n] copies of [init_term] (wrapped as
    [Data] via [wrap_as_data], so bytestring scalars become [B] and
    integer scalars become [I] elements). Returns a CPS chain whose
    value is the constructed list — usable directly as the RHS of a
    [TLet]. Used for WORKING-STORAGE entries with [OCCURS n TIMES]:
    array reads via [PHeadList] / [PTailList] expect a [List Data],
    so a scalar VALUE ZERO must be lifted into a homogenous list of
    [n] [I 0] elements (and a string VALUE into [n] [B] elements). *)
let build_data_list_init n init_term =
  let nil_var = Transform_utils.fresh_var "wsl_nil" in
  let elem_data = Transform_utils.fresh_var "wsl_elem" in
  bind_primop Cps_ast.PMkNilData [Transform_utils.mk_value Cps_ast.VUnit] nil_var
    (wrap_as_data init_term elem_data
      (let rec cons_n remaining last_var =
         if remaining = 0 then Cps_ast.TVar last_var
         else
           let next = Transform_utils.fresh_var "wsl_cons" in
           bind_primop Cps_ast.PMkCons
             [Cps_ast.TVar elem_data; Cps_ast.TVar last_var] next
             (cons_n (remaining - 1) next)
       in
       cons_n n nil_var))

(** Lane 86 r24 (review r22 B1): expand parenthesised picture
    repeats into literal characters ([9(3)] becomes [999], [$(2)]
    becomes [$$]): a repeat describes its immediately preceding
    symbol only, [reps] total occurrences when [reps > 0] and one
    otherwise. A [(] with no preceding character or no closing [)]
    is kept literally (malformed pictures are refused elsewhere;
    the counters ignore stray punctuation). *)
let pic_expand_repeats s =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then ()
    else if s.[i] = '(' && i > 0 then
      match String.index_from_opt s (i + 1) ')' with
      | None ->
          Buffer.add_char buf s.[i];
          go (i + 1)
      | Some close ->
          let reps =
            match int_of_string_opt (String.sub s (i + 1) (close - i - 1)) with
            | Some k when k > 0 -> k
            | _ -> 1
          in
          for _ = 2 to reps do
            Buffer.add_char buf s.[i - 1]
          done;
          go (close + 1)
    else (
      Buffer.add_char buf s.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents buf

(** Lane 86 r24 (review r22 B1): digit positions contributed by
    floating insertion strings: a run of [F >= 2] identical float
    characters ([$$$], [---], [+++]) counts [F - 1] digit positions
    (the leftmost is the currency symbol or floating sign, the rest
    stand in for digits, like [Z]). A single [$] is a fixed insertion
    symbol and a single [-]/[+] is the sign position: both contribute
    no digits. Repeats are already expanded (see [pic_expand_repeats]),
    so runs are literal.
    Lane 86 r28 (review r26 B2): insertion characters ([,] and [B])
    inside a floating string do not end it ([$$,$$9] is one run of
    four [$]): the run extends through them, but only the float
    characters count toward [F]. *)
let pic_float_digits intpart =
  let n = String.length intpart in
  let is_float = function '$' | '-' | '+' -> true | _ -> false in
  let is_float_insertion = function ',' | 'B' -> true | _ -> false in
  let rec go i acc =
    if i >= n then acc
    else if not (is_float intpart.[i]) then go (i + 1) acc
    else
      let c = intpart.[i] in
      let floats = ref 1 in
      let rec run j =
        if j < n && (intpart.[j] = c || is_float_insertion intpart.[j]) then begin
          if intpart.[j] = c then incr floats;
          run (j + 1)
        end
        else j
      in
      let j = run (i + 1) in
      go j (acc + max 0 (!floats - 1))
  in
  go 0 0

(** Lane 86 r24 (review r22 B1/B2): true iff [pic] carries at least
    one digit position in the COBOL picture-editing sense: a [9], [Z]
    or [*] position, or a floating insertion string ([$$$], [---],
    [+++]). Parenthesised repeats expand first ([Z(3)] is three [Z]
    positions). [B], [0], [/], [,], [V], [P], [S], [CR]/[DB] and the
    editing point [.] carry no digit positions by themselves. *)
let pic_has_digit_positions pic =
  let upper = String.uppercase_ascii pic in
  let n = String.length upper in
  let rec has_digit i =
    if i >= n then false
    else
      let c = upper.[i] in
      (c = '9' || c = 'Z' || c = '*') || has_digit (i + 1)
  in
  if has_digit 0 then true
  else pic_float_digits (pic_expand_repeats upper) > 0

(** Lane 45: true iff [pic] is a numeric-storage picture in the
    classifier's sense — no alphanumeric position (checked first, like
    the classifier), with a 9 digit. A value-less [PIC X(9)] (the 9 is
    the repetition count, not a numeric position) is alphanumeric.
    Lane 86 r24 (review r22 B1/B2): the digit test is the full
    picture-editing rule ([pic_has_digit_positions]), so numeric-edited
    pictures without a [9] ([ZZZ], [***]) bind integer zero like
    every other numeric picture instead of empty bytes. *)
let pic_is_numeric_storage pic =
  let has c = String.contains pic c in
  (not (has 'X' || has 'x' || has 'A' || has 'a'))
  && pic_has_digit_positions pic

(** Compute the default initial value for a data description based on
    its USAGE, VALUE, and PIC clauses. Returns a CPS term suitable as
    the RHS of a TLet binding for the variable.

    Lane 45 base (D2/D3; D1 parked for a user decision): a present
    literal/hex VALUE binds verbatim (width-checked by #151), and a
    present VALUE on [USAGE BINARY]/[DATA] is honored instead of
    dropped. Figurative [SPACES]/[SPACE] still binds empty (as before;
    D1 would pad it to the picture width). The bare [""] keeps the
    documented defer-initialization empty (CBL-30(3), #151). An
    integer/boolean VALUE still binds an integer (documented lane-37
    rule, kept); a value-less numeric picture binds integer zero,
    anything else empty bytes. (A numeric/boolean VALUE on USAGE
    BYTE-STRING would bind an integer here, but the CBL-78
    declaration check refuses it before lowering.)

    OCCURS handling: when [desc.occurs] is set, the scalar default is
    lifted into a Plutus [Data] list of N copies via
    [build_data_list_init]. The shape of array reads downstream
    ([PHeadList] / [PTailList] on [PlutusData] values) requires this
    encoding regardless of [value_encoding] tagging. *)
let scalar_default (desc : Cabol_common.Ast.data_description) =
  let empty_bs () = Transform_utils.mk_value (Cps_ast.VByteString Bytes.empty) in
  let bs_of_string s =
    Transform_utils.mk_value (Cps_ast.VByteString (Bytes.of_string s))
  in
  let is_low_values = function
    | Cabol_common.Ast.OpIdentifier id -> (
        match String.uppercase_ascii id with
        | "LOW-VALUE" | "LOW-VALUES" -> true
        | _ -> false)
    | _ -> false
  in
  match desc.value with
  | Some (Cabol_common.Ast.OpInteger n) ->
      Transform_utils.mk_value (Cps_ast.VInt n)
  | Some (Cabol_common.Ast.OpLiteral s) -> bs_of_string s
  | Some value when is_low_values value -> empty_bs ()
  | Some _ -> Transform_utils.mk_value (Cps_ast.VInt 0)
  | None -> (
      match desc.usage with
      | Some (Cabol_common.Ast.Binary | Cabol_common.Ast.Data) -> empty_bs ()
      | _ -> (
          match desc.picture with
          | Some pic when pic_is_numeric_storage pic ->
              Transform_utils.mk_value (Cps_ast.VInt 0)
          | _ -> empty_bs ()))

let default_value_of_desc ?(inherited_occurs : int option = None)
    (desc : Cabol_common.Ast.data_description) =
  let scalar = scalar_default desc in
  match desc.occurs with
  | Some (n, _idx) when n > 0 -> build_data_list_init n scalar
  | _ -> (
      (* DEBT-CBL-DATA-ARRAY-REMAINDER G1: a subordinate of an OCCURS
         group is itself a table column — read and written through the
         flat indexed path ([OpArrayAccess] over the subordinate name),
         which walks a [List Data]. Bind it as a list of N element
         defaults, exactly like a flat OCCURS leaf, where N is the
         nearest enclosing OCCURS count. The entry's own OCCURS still
         wins (nested OCCURS keeps its own count). *)
      match inherited_occurs with
      | Some n when n > 0 -> build_data_list_init n scalar
      | _ -> scalar)

(** Construct an internal qualified name for a WS subordinate
    [<record>_q_<field>]. The literal [_q_] separator survives the
    UPLC codegen name sanitiser (hyphen → underscore) and avoids
    collision with regular CABOL identifiers — programmers never write
    [_q_] in source. *)
let qualified_field_name record field = record ^ "_q_" ^ field

(** Build variable initialization list, recursing into subordinates so
    that nested WS fields (e.g. level-10 items under level-05 groups)
    also get TLet bindings.

    For level-01 group subordinates, the recursive walk also emits a
    qualified binding [<group>_q_<field>] alongside the bare one. This
    lets two records share a subordinate name (e.g. WS-SRC.ALPHA and
    WS-DST.ALPHA) without one shadowing the other — [OpQualified]
    references resolve to the qualified name, while bare references
    pick up whichever was last bound (shadowing semantics, used by
    contracts where a name is unique).

    A subordinate of an OCCURS group is bound as a list of N element
    defaults — the same [List Data] representation a flat OCCURS leaf
    gets — where N is the nearest enclosing OCCURS count
    (DEBT-CBL-DATA-ARRAY-REMAINDER G1). Indexed reads and writes over
    the subordinate name then walk a list, as they already assume. *)
let build_var_init_list ?(exempt : string list = []) entries =
  let is_exempt name =
    List.mem (String.uppercase_ascii name) exempt
  in
  let rec collect ?qualifier ?(occurs_n : int option = None) acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            (* Build the init term separately for the bare and the
               qualified binding, exactly like the pre-G1 code did:
               each construction mints its own fresh variables, so
               programs that do not use the new list representation
               keep byte-identical output (no renumbering churn in
               their pins). Sharing one term would be semantically
               identical but renumbers every nested-OCCURS program.
               Multiply-bound names (CBL-62 single-binding rule) bind
               as at base: the G1 inherited subordinate list is
               skipped, while the entry's own OCCURS still lists
               (flat OCCURS support predates the lane). *)
            let own_occurs_n =
              if is_exempt desc.name then None else occurs_n
            in
            let acc =
              (desc.name, default_value_of_desc ~inherited_occurs:own_occurs_n desc)
              :: acc
            in
            let acc =
              match qualifier with
              | Some q ->
                  ( qualified_field_name q desc.name,
                    default_value_of_desc ~inherited_occurs:own_occurs_n desc )
                  :: acc
              | None -> acc
            in
            (* Use this entry's own name as the qualifier for its
               subordinates. If we're already inside a level-01 group,
               keep the outermost qualifier so nested level-10 fields
               qualify against the level-01 record name. *)
            let sub_qualifier =
              match qualifier with
              | Some q -> q
              | None -> desc.name
            in
            (* A subordinate inherits the nearest enclosing OCCURS
               count (G1): the entry's own OCCURS wins, otherwise the
               count already in force stays in force — including
               through a multiply-bound group (the single-binding
               rule is per name: a single-binding subordinate keeps
               the G1 list even under an exempt group, so its kind
               and its binding agree). *)
            let sub_occurs =
              match desc.Cabol_common.Ast.occurs with
              | Some (n, _idx) when n > 0 -> Some n
              | _ -> occurs_n
            in
            collect ~qualifier:sub_qualifier ~occurs_n:sub_occurs acc
              desc.subordinates
        | Cabol_common.Ast.ConditionName _ -> acc)
      acc entries
  in
  collect [] entries

(** Efficient field position assignment *)
let assign_field_positions entries =
  let rec aux pos acc = function
    | [] -> List.rev acc
    | entry :: rest -> (
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            aux (pos + 1) ((desc.name, pos) :: acc) rest
        | Cabol_common.Ast.ConditionName _ ->
            aux pos acc rest)
  in
  aux 0 [] entries

(** Memoization table for field lookups (reserved for future use) *)
module FieldMemo = struct
  let table = Hashtbl.create 64

  let _clear () = Hashtbl.clear table

  let _find_or_compute key compute_fn =
    match Hashtbl.find_opt table key with
    | Some result -> result
    | None ->
        let result = compute_fn () in
        Hashtbl.add table key result;
        result
end
