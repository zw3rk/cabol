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
    characters count toward [F].
    Lane 86 r32 (review r30 B5): the remaining simple insertion
    characters ([0] and [/]) ride the same way ([$$0$$9] and [$$/$$9]
    are one run of four [$] each): COBOL counts every simple
    insertion character inside a floating string as part of it.
    Outside a float run [0] and [/] stay plain insertion characters. *)
let pic_float_digits intpart =
  let n = String.length intpart in
  let is_float = function '$' | '-' | '+' -> true | _ -> false in
  let is_float_insertion = function ',' | 'B' | '0' | '/' -> true | _ -> false in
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

(** Lane 86 r29 (ADDENDUM 17(1)): trailing-P count of an integer
    picture part. Moved verbatim from [Transform.size_trailing_p]. *)
let pic_trailing_p intpart =
  let intpart = pic_expand_repeats intpart in
  let n = String.length intpart in
  let is_digit = function '9' | 'Z' | '*' -> true | _ -> false in
  let last_dig = ref (-1) in
  for i = 0 to n - 1 do
    if is_digit intpart.[i] then last_dig := i
  done;
  if !last_dig < 0 then 0
  else
    let rec count_p i pacc =
      if i >= n then pacc
      else if i <= !last_dig then count_p (i + 1) pacc
      else if intpart.[i] = 'P' then
        let reps, next =
          if i + 1 < n && intpart.[i + 1] = '(' then
            let close =
              match String.index_from_opt intpart (i + 2) ')' with
              | Some j -> j
              | None -> n
            in
            let k =
              match
                int_of_string_opt (String.sub intpart (i + 2) (close - i - 2))
              with
              | Some k when k > 0 -> k
              | _ -> 1
            in
            (k, min n (close + 1))
          else (1, i + 1)
        in
        count_p next (pacc + reps)
      else count_p (i + 1) pacc
    in
    count_p 0 0

(** Lane 86 r32 (review r30 B3): integer-digit width of a numeric
    picture: digit positions left of [V] (or the editing point [.];
    the whole picture when neither is present), plus trailing-P
    scaling positions. A leading-P block holds no integer digits
    ([PPP99] has width 0). So [9V9] has width 1 (an integer VALUE 12
    needs two integer slots and refuses), [99PP] has width 4, and a
    pure integer picture keeps [pic_length]. *)
let pic_int_slots pic =
  let upper = String.uppercase_ascii pic in
  let intpart =
    match String.index_opt upper 'V' with
    | Some i -> String.sub upper 0 i
    | None -> (
        match String.index_opt upper '.' with
        | Some i -> String.sub upper 0 i
        | None -> upper)
  in
  let e = pic_expand_repeats intpart in
  let is_digit = function '9' | 'Z' | '*' -> true | _ -> false in
  let n = String.length e in
  let first_dig =
    let rec find i =
      if i >= n then n
      else if is_digit e.[i] then i
      else find (i + 1)
    in
    find 0
  in
  let leading_p =
    first_dig < n
    && (let rec any i =
          i < first_dig && (e.[i] = 'P' || any (i + 1))
        in
        any 0)
  in
  if leading_p then 0
  else
    let digits =
      let rec go i acc =
        if i >= n then acc
        else if is_digit e.[i] then go (i + 1) (acc + 1)
        else go (i + 1) acc
      in
      go 0 0
    in
    digits + pic_trailing_p intpart

(** Lane 86 r29 (ADDENDUM 17(1)): fraction-digit scale of one numeric
    picture part. Moved verbatim from [Transform.lane86_frac_slots]. *)
let pic_frac_slots frac =
  let frac = pic_expand_repeats frac in
  (* Lane 86 r28 (review r26 B4): a trailing CR/DB is a sign symbol,
     not fraction digits — strip it before counting (the fraction
     substring of ZZ9.99DB is 99DB). *)
  let frac =
    let n = String.length frac in
    if n >= 2 then
      let tail = String.sub frac (n - 2) 2 in
      if tail = "CR" || tail = "DB" then String.sub frac 0 (n - 2) else frac
    else frac
  in
  let n = String.length frac in
  (* Lane 86 r28 (review r26 B4): only 9/Z/*/P and floating symbols
     hold fraction digits. B, 0 and / are insertion characters (9.9B9
     and 9.9/9 round at two places, 9.90 at one); the r24 shared
     picture helper [pic_float_digits] counts the floating runs. *)
  let is_digit = function '9' | 'Z' | '*' | 'P' -> true | _ -> false in
  let rec go i acc =
    if i >= n then acc
    else if is_digit frac.[i] then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0 + pic_float_digits frac

(** Lane 86 r29 (ADDENDUM 17(1)): the fraction substring of a picture
    (after [V], else after [.]), or [None] when the whole picture is
    integral for rounding purposes. Moved verbatim from
    [Transform.lane86_frac_part]. *)
let pic_frac_part pic =
  let upper = String.uppercase_ascii pic in
  match String.index_opt upper 'V' with
  | Some i -> Some (String.sub upper (i + 1) (String.length upper - i - 1))
  | None -> (
      match String.index_opt upper '.' with
      | Some i -> Some (String.sub upper (i + 1) (String.length upper - i - 1))
      | None -> None)

(** Lane 86 r29 (ADDENDUM 17(1)): align a literal value [v/10^s_dec]
    to the receiver unit [(slots, tens)]: the stored raw integer is
    [trunc(v * 10^slots / 10^s_dec)] truncated toward zero, then
    truncated to a multiple of [10^tens] when [ptrunc] (trailing-P
    receivers). Returns [None] when the aligned value exceeds the
    63-bit carrier (the callers saturate and the CBL-80 check refuses
    with a location). A zero value always aligns to zero. *)
let align_init_value ~ptrunc v s_dec (slots, tens) =
  if v = 0 then Some 0
  else
    let aligned =
      if slots >= s_dec then
        let e = slots - s_dec in
        if e > 18 then None
        else
          let p = Transform_utils.int_pow10 e in
          if abs v > max_int / p then None else Some (v * p)
      else
        let e = s_dec - slots in
        if e >= 19 then Some 0 else Some (v / Transform_utils.int_pow10 e)
    in
    match aligned with
    | None -> None
    | Some a ->
        if (not ptrunc) || tens <= 0 then Some a
        else if tens >= 19 then Some 0
        else
          let pt = Transform_utils.int_pow10 tens in
          Some (a / pt * pt)

(** Lane 86 r29 (ADDENDUM 17(1)): decimal-scale parameters of one
    numeric picture. Moved verbatim from [Transform.lane86_pic_slots]. *)
let pic_decimal_slots pic =
  let upper = String.uppercase_ascii pic in
  if String.contains upper 'X' || String.contains upper 'A' then None
  else
    let intpart =
      match String.index_opt upper 'V' with
      | Some i -> String.sub upper 0 i
      | None -> (
          match String.index_opt upper '.' with
          | Some i -> String.sub upper 0 i
          | None -> upper)
    in
    let tp = pic_trailing_p intpart in
    if tp > 0 then Some (0, tp)
    else
      let slots =
        match pic_frac_part pic with
        | Some frac -> pic_frac_slots frac
        | None ->
            let intpart_e = pic_expand_repeats intpart in
            let n = String.length intpart_e in
            let is_digit = function '9' | 'Z' | '*' -> true | _ -> false in
            let first_dig =
              let rec find i =
                if i >= n then n
                else if is_digit intpart_e.[i] then i
                else find (i + 1)
              in
              find 0
            in
            let leading_p =
              first_dig < n
              && (let rec any i =
                    i < first_dig
                    && (intpart_e.[i] = 'P' || any (i + 1))
                  in
                  any 0)
            in
            if leading_p then pic_frac_slots intpart else 0
      in
      Some (slots, 0)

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
  (* Lane 86 r29 (ADDENDUM 17(1)): align an integer/decimal VALUE
     on the picture's decimal point via [align_init_value] (VALUE 2
     into 9V99 binds 200; VALUE 1.5 into 9V99 binds 150), truncated
     toward zero; decimal VALUEs additionally truncate to
     trailing-P multiples, while integer VALUEs into trailing-P
     pictures keep the raw binding (their low-order truncation
     happens at stores). USAGE DATA items keep the unscaled literal
     (the DATA route is unaffected). Overflow of the 63-bit carrier
     saturates to 0 here and is refused with a location by
     [Transform_expr.check_cbl80_numeric_value_fits] (saturation is
     unreachable in an accepted program). *)
  let scale_init_value ~ptrunc v s_dec =
    match desc.usage with
    | Some Cabol_common.Ast.Data -> v
    | _ -> (
        match desc.picture with
        | Some pic -> (
            match pic_decimal_slots pic with
            | Some unit -> (
                match align_init_value ~ptrunc v s_dec unit with
                | Some a -> a
                | None -> 0 (* saturate: refused by CBL-80 *))
            | None -> v)
        | None -> v)
  in
  match desc.value with
  | Some (Cabol_common.Ast.OpInteger n) ->
      Transform_utils.mk_value
        (Cps_ast.VInt (scale_init_value ~ptrunc:false n 0))
  | Some (Cabol_common.Ast.OpDecimal (v, s)) ->
      Transform_utils.mk_value
        (Cps_ast.VInt (scale_init_value ~ptrunc:true v s))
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
