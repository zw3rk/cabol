(** Source-only CABOL validation extracted from the legacy CPS
    transform's declaration-level checks. [validate] runs the static
    checks [transform_program_unlocked] ran before lowering — CBL-77
    declarations/references, CBL-84 REDEFINES targets, CBL-61, CBL-76,
    CBL-78, CBL-80, PIC/VALUE width, script-parameter writes and
    CBL-57 LINKAGE writes — on the original program, raising
    [Transform_error.Error] with the original diagnostics. No CPS is
    emitted and no lowering module is referenced. *)

open Cabol_common.Ast
open Transform_context
module Error = Transform_error

let same_ident a b = String.uppercase_ascii a = String.uppercase_ascii b

(** Picture helpers copied verbatim from the retired perf module
    (pure string arithmetic; the lowering copies are deleted with it). *)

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
          (* R2 PIC overflow guard: clamp expansion repeats (Z-decoded)
             so a huge [(n)] cannot loop/OOM into an unbounded buffer. *)
          let reps =
            match (try Some (Z.of_string (String.sub s (i + 1) (close - i - 1))) with _ -> None) with
            | Some z when z > Z.zero ->
                if z > Z.of_int 10000 then 10000 else Z.to_int z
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
              match (try Some (Z.of_string (String.sub intpart (i + 2) (close - i - 2))) with _ -> None) with
              | Some z when z > Z.zero ->
                  if z > Z.of_int 10000 then 10000 else Z.to_int z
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


(** CBL-77 WS declaration rule (G1), extracted. *)
let check_cbl77_declarations decls =
    let ws_data =
      List.filter (fun d -> d.c77_ws && not d.c77_cond) decls
    in
    (* Names in first-appearance order. *)
    let names =
      List.fold_left
        (fun acc d ->
          if List.exists (same_ident d.c77_spelling) acc then acc
          else acc @ [ d.c77_spelling ])
        [] ws_data
    in
    let render_list ds name =
      String.concat ", "
        (Source_cbl77.cbl77_render_candidates ~all:(Source_cbl77.cbl77_data_named decls name) ds)
    in
    let render_paren ds name =
      match ds with
      | [ _ ] -> render_list ds name
      | _ -> "(" ^ render_list ds name ^ ")"
    in
    let redef_kind d = if d.c77_alias then "REDEFINES" else "group-REDEFINES" in
    let violation_of name =
      let same =
        List.filter (fun d -> same_ident d.c77_spelling name) ws_data
      in
      if List.length same < 2 then None
      else
        (* (a): H1 — the same-record rule, checked inside EVERY 01/77
           record independently: the first declaration of [name] with
           a same-record predecessor is that record's second
           declaration, regardless of declarations of the same name
           in other records (the global second declaration's record
           alone is not enough: G.N, H.N, J.A.N, J.B.N must refuse
           at J.B.N). *)
        let rec second_in_record seen = function
          | [] -> None
          | d :: rest ->
              if
                List.exists
                  (fun p ->
                    String.equal (cbl77_record_key p) (cbl77_record_key d))
                  seen
              then Some d
              else second_in_record (d :: seen) rest
        in
        (match second_in_record [] same with
        | Some d ->
            let in_record =
              List.filter
                (fun d' ->
                  String.equal (cbl77_record_key d') (cbl77_record_key d))
                same
            in
            let first_two = [ List.nth in_record 0; List.nth in_record 1 ] in
            Some
              ( d.c77_loc,
                Printf.sprintf "%s is declared twice in record %s (%s); rename one"
                  d.c77_spelling
                  (cbl77_record_display d)
                  (render_list first_two name) )
        | None ->
            let second = List.nth same 1 in
            (* (b): a duplicated WS name is an alias or group-leaf. *)
            let redefs =
              List.filter (fun d -> d.c77_alias || d.c77_group_leaf) same
            in
            (match redefs with
            | [] -> None
            | _ ->
                if second.c77_alias || second.c77_group_leaf then
                  let others = List.filter (fun d -> d != second) same in
                  Some
                    ( second.c77_loc,
                      Printf.sprintf "%s is a %s item and is also declared as %s; rename one"
                        second.c77_spelling (redef_kind second)
                        (render_paren others name) )
                else
                  Some
                    ( second.c77_loc,
                      Printf.sprintf "%s is also declared as a %s item (%s); rename one"
                        second.c77_spelling
                        (redef_kind (List.hd redefs))
                        (render_list redefs name) )))
    in
    let earlier (l1, _) (l2, _) =
      l1.Cabol_common.Ast.line_start < l2.Cabol_common.Ast.line_start
      || (l1.Cabol_common.Ast.line_start = l2.Cabol_common.Ast.line_start
         && l1.Cabol_common.Ast.col_start <= l2.Cabol_common.Ast.col_start)
    in
    (match
       List.fold_left
         (fun acc name ->
           match violation_of name with
           | None -> acc
           | Some v -> (
               match acc with
               | None -> Some v
               | Some cur -> Some (if earlier v cur then v else cur)))
         None names
     with
    | None -> ()
    | Some (loc, msg) -> Error.raise (Error.AmbiguousName (loc, msg)))


let check_cbl84_redefines_targets decls occ_identities ws_entries linkage_records =
    let check_desc loc (desc : data_description) =
      match desc.redefines with
      | None -> ()
      | Some target -> (
          (* Lane 69 r10 (R9-B4): the refusal sits at the target
             token, not the alias entry — the target carries
             occurrence identity from the parser. *)
          let at =
            match Transform_utils.occ_loc_of occ_identities target with
            | Some l -> l
            | None -> loc
          in
          match Source_cbl77.find_exact_decl decls target with
          | Some _ -> ()
          | None -> (
              match
                List.find_opt
                  (fun (d : cbl77_decl) -> same_ident d.c77_spelling target)
                  decls
              with
              | None -> ()
              | Some d ->
                  Source_cbl77.refuse_case_mismatch at target d.c77_spelling
                    (Source_cbl77.cbl84_decl_at at.filename d.c77_loc)))
    in
    let rec walk entries =
      List.iter
        (fun entry ->
          match entry.node with
          | DataDescription desc ->
              check_desc entry.loc desc;
              walk desc.subordinates
          | ConditionName _ -> ())
        entries
    in
    walk ws_entries;
    List.iter
      (fun (_, _, entries) -> walk entries)
      linkage_records


let ws_linkage_declared_names entries =
  let rec walk acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let acc =
              if same_ident desc.name "FILLER" then acc
              else (desc.name, entry.loc) :: acc
            in
            walk acc desc.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  List.rev (walk [] entries)

let check_ws_linkage_clashes ~cbl57_active data_div =
  if cbl57_active then (
    let ws_names =
      ws_linkage_declared_names data_div.node.working_storage
    in
    let linkage_names =
      List.concat_map
        (fun (record_name, record_loc, entries) ->
          let record =
            if same_ident record_name "FILLER" then []
            else [ (record_name, record_loc) ]
          in
          record @ ws_linkage_declared_names entries)
        data_div.node.linkage_records
    in
    (* Group declarations by case-insensitive name ([same_ident]),
       keeping first-appearance order of groups and declaration order
       within each group. One clashing spelling declared twice in one
       section is still one name (finding R5-1). *)
    let group_by_ident decls =
      List.fold_left
        (fun groups (name, loc) ->
          let rec add = function
            | [] -> [ (name, [ loc ]) ]
            | ((first, locs) as group) :: rest ->
                if same_ident first name then (first, locs @ [ loc ]) :: rest
                else group :: add rest
          in
          add groups)
        [] decls
    in
    let ws_groups = group_by_ident ws_names in
    let linkage_groups = group_by_ident linkage_names in
    (* A single-location section keeps today's exact text (`(9:3)` or
       its file-qualified form); several locations join with ", ". *)
    let render_list ~here locs =
      "("
      ^ String.concat ", "
          (List.map
             (fun loc ->
               (* D4 (user decision 2026-10-27): printed columns are
                  1-based; stored locs stay 0-based. *)
               if String.equal loc.filename here then
                 Printf.sprintf "%d:%d" loc.line_start
                   (loc.col_start + 1)
               else
                 Printf.sprintf "%s:%d:%d" loc.filename loc.line_start
                   (loc.col_start + 1))
             locs)
      ^ ")"
    in
    (* The LINKAGE declaration is always the later one (see the doc
       comment above). One diagnostic per clashing name (decision A as
       refined for R5-1): located at the FIRST LINKAGE declaration of
       that name, spelled as the first WORKING-STORAGE declaration
       spells it, naming EVERY declaration of that name in both
       sections, each list in declaration order. Diagnostics stay
       ordered by the first WORKING-STORAGE declaration of each
       name. *)
    let clashes =
      List.filter_map
        (fun (ws_name, ws_locs) ->
          match
            List.find_opt
              (fun (linkage_name, _) -> same_ident linkage_name ws_name)
              linkage_groups
          with
          | None -> None
          | Some (_, linkage_locs) ->
              let linkage_loc = List.hd linkage_locs in
              Some
                ( linkage_loc,
                  Printf.sprintf
                    "%s is declared in both WORKING-STORAGE %s and \
                     LINKAGE %s; rename one (an unqualified %s is \
                     ambiguous)."
                    ws_name
                    (render_list ~here:linkage_loc.filename ws_locs)
                    (render_list ~here:linkage_loc.filename linkage_locs)
                    ws_name ))
        ws_groups
    in
    (match clashes with
    | [] -> ()
    | _ -> Error.raise (Error.DuplicateWsLinkage clashes)))


let cbl76_numeric_pic = pic_is_numeric_storage

(** True iff [value] binds bytes rather than an integer — the exact
    negation of [ws_desc_binds_integer]'s VALUE case (usage examined
    separately: a non-numeric VALUE is refused whatever the usage). *)
let cbl76_value_is_non_numeric = function
  | Some (OpLiteral _) -> true
  | Some (OpIdentifier id) -> (
      match String.uppercase_ascii id with
      | "LOW-VALUE" | "LOW-VALUES" -> true
      | _ -> false)
  | _ -> false

(** True iff [desc] violates CBL-76: a numeric PIC with a non-numeric
    VALUE, except a REDEFINES alias without its own VALUE (it reads
    the base's storage and stays byte-backed). *)
let cbl76_violates (desc : data_description) =
  (desc.redefines = None || desc.value <> None)
  && (match desc.picture with
     | Some pic -> cbl76_numeric_pic pic
     | None -> false)
  && cbl76_value_is_non_numeric desc.value

(** A CBL-76 candidate: either a numeric item with a non-numeric
    VALUE, or an 88-level condition name under a numeric conditional
    variable (controller addendum A, 2026-10-27: COBOL refuses an
    alphanumeric condition value on a numeric conditional; today [IF
    name] faults "Expected bytestring constant"). Whether the 88's
    VALUE is non-numeric is decided from the source slice at report
    time — the AST cannot tell [VALUE "1"] from [VALUE 1] (both reach
    [cn_value] as ["1"]). The parent description supplies the item
    name and picture for the message. *)
type cbl76_violation =
  | Cbl76_item of Cabol_common.Ast.loc * data_description
  | Cbl76_cond of Cabol_common.Ast.loc * data_description * condition_name

(** All CBL-76 candidates in document order: WORKING-STORAGE entries,
    then every LINKAGE record's entries; each item before its own
    88s, each 88 before the next nested item (pre-order). *)
let cbl76_collect_violations ws_entries linkage_records =
  let parent_is_numeric (desc : data_description) =
    match desc.picture with
    | Some pic -> cbl76_numeric_pic pic
    | None -> false
  in
  let rec scan_entries entries =
    List.concat_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | ConditionName _ -> []
        | DataDescription d ->
            let here =
              if cbl76_violates d then [ Cbl76_item (entry.loc, d) ]
              else []
            in
            let conds =
              if parent_is_numeric d then
                List.filter_map
                  (fun (sub : data_entry node) ->
                    match sub.node with
                    | ConditionName cn ->
                        Some (Cbl76_cond (sub.loc, d, cn))
                    | DataDescription _ -> None)
                  d.subordinates
              else []
            in
            here @ conds @ scan_entries d.subordinates)
      entries
  in
  let ws = scan_entries ws_entries in
  let linkage =
    List.concat_map
      (fun (_, _, entries) -> scan_entries entries)
      linkage_records
  in
  ws @ linkage

(** True iff the 88's VALUE is non-numeric — from the AST alone
    (controller decision 2): [cn_value] is the literal's TEXT, so
    [VALUE "1"] (same AST as [VALUE 1]) stays legal exactly as the
    base compares it as the integer, and only a [cn_value] that is
    not the text of an integer literal refuses. (Backlog: the AST
    does not record the literal kind.) *)
let cbl76_cond_value_is_non_numeric (cn : condition_name) =
  match int_of_string_opt cn.cn_value with
  | Some _ -> false
  | None -> true

(** Read the whole file as lines, or [None] when it cannot be read. *)
let cbl76_read_lines filename =
  try
    let ic = open_in filename in
    let rec go acc =
      match input_line ic with
      | line -> go (line :: acc)
      | exception End_of_file -> close_in ic; List.rev acc
    in
    Some (go [])
  with Sys_error _ -> None

(** Entry-relative text of the declaration span, or [None] when the
    span does not fit the file lines. *)
let cbl76_entry_text lines
    (entry_loc : Cabol_common.Ast.loc) =
  let ls = entry_loc.line_start and le = entry_loc.line_end in
  let total = List.length lines in
  if ls < 1 || le < ls || le > total then None
  else
    let arr = Array.of_list lines in
    let first = arr.(ls - 1) and last = arr.(le - 1) in
    if
      entry_loc.col_start > String.length first
      || entry_loc.col_end > String.length last
    then None
    else if ls = le then
      Some
        (String.sub first entry_loc.col_start
           (entry_loc.col_end - entry_loc.col_start))
    else
      let buf = Buffer.create 128 in
      Buffer.add_substring buf first entry_loc.col_start
        (String.length first - entry_loc.col_start);
      Buffer.add_char buf '\n';
      for i = ls to le - 2 do
        Buffer.add_string buf arr.(i);
        Buffer.add_char buf '\n'
      done;
      Buffer.add_substring buf last 0 entry_loc.col_end;
      Some (Buffer.contents buf)

(** Absolute (line, col) of the entry-relative [offset] in [text]:
    lines 1-based, columns 0-based (the codebase convention). *)
let cbl76_offset_pos entry_loc text offset =
  let line = ref entry_loc.line_start in
  let bol = ref 0 in
  let i = ref 0 in
  while !i < offset && !i < String.length text do
    if text.[!i] = '\n' then begin
      incr line;
      bol := !i + 1
    end;
    incr i
  done;
  let col_base = if !line = entry_loc.line_start then entry_loc.col_start else 0 in
  (!line, col_base + (offset - !bol))

(** Skip one gap unit (whitespace, a [*>] or full-line [*]
    comment, or a standalone IS word) at [i] in the entry fragment
    [text], mirroring the lexer's comment rules ([*>] anywhere; a
    bare [*] only as the first non-whitespace character of its
    line, which after a VALUE token can only start a comment —
    anything else there is a syntax error, and the entry parsed).
    Returns the advanced offset, or [None] when no gap unit starts
    at [i]. *)
let cbl76_skip_gap text i =
  let n = String.length text in
  if i >= n then None
  else
    let c = text.[i] in
    if c = ' ' || c = '\t' || c = '\n' || c = '\r' then
      Some (i + 1)
    else if
      c = '*' && i + 1 < n && text.[i + 1] = '>'
    then begin
      let j = ref (i + 2) in
      while !j < n && text.[!j] <> '\n' do
        incr j
      done;
      Some !j
    end
    else if c = '*' then begin
      (* Full-line comment iff only whitespace precedes it on its
         line. *)
      let k = ref (i - 1) in
      while !k >= 0
            && (text.[!k] = ' ' || text.[!k] = '\t' || text.[!k] = '\r')
      do
        decr k
      done;
      let at_line_start = !k < 0 || text.[!k] = '\n' in
      if at_line_start then begin
        let j = ref (i + 1) in
        while !j < n && text.[!j] <> '\n' do
          incr j
        done;
        Some !j
      end
      else None
    end
    else
      let is_word c =
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9') || c = '_' || c = '-'
      in
      if
        (c = 'I' || c = 'i')
        && i + 1 < n
        && (text.[i + 1] = 'S' || text.[i + 1] = 's')
        && (i + 2 >= n || not (is_word text.[i + 2]))
      then Some (i + 2)
      else None

(** The VALUE literal's relative extent in the entry fragment
    [text], via the existing lexer (read-only use of the [token]
    function): token identity decides (comments are skipped and
    quotes handled exactly as the parser handles them, so a
    comment's [VALUE "a"] can never be mistaken for the real
    literal), while positions are anchored end-first. Only
    [lex_curr_p] (the token END) is trustworthy — the lexer's
    multi-part string/hex rules clobber [lex_start_p] — and the
    entry parsed, so between the LAST VALUE's end and the
    literal's end there is only gap (whitespace, comments, an
    optional IS). The literal starts where the gap scan from the
    VALUE end stops; its end is the lexer's token end (extended
    over the number for a leading MINUS). Returns [None] when the
    fragment does not lex to a VALUE literal (the caller falls back
    to the entry location). Any lexer failure means [None] — never
    a wrong location; per the lexer's M7 contract this uses
    [from_string]/[next_token], whose global state the next parse
    resets. *)
let cbl76_lex_literal entry_loc text =
  let module L = Cabol_parser.Lexer in
  let module P = Cabol_parser.Parser in
  try
    let lexbuf = L.from_string entry_loc.Cabol_common.Ast.filename text in
    let toks = ref [] in
    let budget = ref (String.length text * 2 + 10) in
    let finished = ref false in
    while not !finished && !budget > 0 do
      decr budget;
      let tok = L.next_token lexbuf in
      if tok = P.EOF then finished := true
      else
        toks := (tok, lexbuf.Lexing.lex_curr_p.Lexing.pos_cnum) :: !toks
    done;
    let toks = List.rev !toks in
    let last_vi = ref (-1) in
    let value_end = ref (-1) in
    List.iteri
      (fun i (tok, e) ->
        if tok = P.VALUE then (last_vi := i; value_end := e))
      toks;
    if !last_vi < 0 then None
    else
      let ntoks = List.length toks in
      let at j = if j < ntoks then Some (List.nth toks j) else None in
      (* The literal is the first non-IS token after VALUE; a
         leading MINUS extends over the number that follows. *)
      let lit_end =
        match at (!last_vi + 1) with
        | Some (tok, _) when tok = P.IS -> (
            match at (!last_vi + 2) with
            | Some (tok2, e2) when tok2 = P.MINUS -> (
                match at (!last_vi + 3) with
                | Some (_, e3) -> Some e3
                | None -> Some e2)
            | Some (_, e2) -> Some e2
            | None -> None)
        | Some (tok, e) when tok = P.MINUS -> (
            match at (!last_vi + 2) with
            | Some (_, e2) -> Some e2
            | None -> Some e)
        | Some (_, e) -> Some e
        | None -> None
      in
      (match lit_end with
      | None -> None
      | Some e ->
          let i = ref !value_end in
          let stop = ref false in
          while !i < e && !i < String.length text && not !stop do
            match cbl76_skip_gap text !i with
            | Some j -> i := j
            | None -> stop := true
          done;
          if !i >= 0 && !i < e && e <= String.length text then
            Some (!i, e)
          else None)
  with _ -> None

(** The VALUE literal's location and source spelling for the entry at
    [entry_loc]: the lexer-found literal span when the file reads,
    else the entry location with [None] (the caller renders the
    VALUE from the AST). Only the first error is needed, so the
    file is read lazily here. *)
let cbl76_value_loc entry_loc =
  match cbl76_read_lines entry_loc.Cabol_common.Ast.filename with
  | None | Some [] -> (entry_loc, None)
  | Some lines -> (
      match cbl76_entry_text lines entry_loc with
      | None -> (entry_loc, None)
      | Some text -> (
          match cbl76_lex_literal entry_loc text with
          | None -> (entry_loc, None)
          | Some (lit_start, lit_end) ->
              let line1, col1 =
                cbl76_offset_pos entry_loc text lit_start
              in
              let line2, col2 =
                cbl76_offset_pos entry_loc text lit_end
              in
              ( {
                  Cabol_common.Ast.filename = entry_loc.Cabol_common.Ast.filename;
                  line_start = line1;
                  line_end = line2;
                  col_start = col1;
                  col_end = col2;
                },
                Some (String.sub text lit_start (lit_end - lit_start)) )))

(** Fallback VALUE rendering from the AST (file unreadable). *)
let cbl76_value_fallback = function
  | Some (OpLiteral s) -> Printf.sprintf "%S" s
  | Some (OpIdentifier id) -> id
  | Some (Cabol_common.Ast.OpInteger n) -> string_of_int n
  | Some (Cabol_common.Ast.OpDecimal (v, sc)) ->
      Cabol_common.Ast_pp.decimal_literal_text v sc
  | Some (Cabol_common.Ast.OpBool b) -> if b then "TRUE" else "FALSE"
  | _ -> "?"

(** CBL-76 (user decision 2026-10-27 + controller decision 2):
    refuse the first numeric item with a non-numeric VALUE, or
    the first 88-level condition name with a non-numeric VALUE
    under a numeric conditional variable — on the Cardano target
    only (the Midnight lowering is untouched). Runs on
    declarations before the data-division lowering (hence before
    the PIC/VALUE width check, so a numeric item with a text VALUE
    reports CBL-76 at the literal), right after the CBL-61 clash
    check. Acceptance comes
    ONLY from the AST (item VALUE: [OpLiteral] vs [OpInteger];
    88 VALUE: [cn_value] integer text or not); the source only
    locates the literal, via the existing lexer. *)
let check_cbl76_numeric_values ~cbl57_active data_div =
  if cbl57_active then (
    let rec first candidates =
      match candidates with
      | [] -> ()
      | Cbl76_item (entry_loc, desc) :: _ ->
          let loc, spelling = cbl76_value_loc entry_loc in
          let value_text =
            match spelling with
            | Some s -> s
            | None -> cbl76_value_fallback desc.value
          in
          let pic =
            match desc.picture with Some p -> p | None -> "9"
          in
          Error.raise
            (Error.StringRule
               ( loc,
                 "CBL-76",
                 Printf.sprintf
                   "numeric item %s (PIC %s) cannot have the alphanumeric \
                    VALUE %s; hint: use VALUE 42, or declare %s PIC X(3)"
                   desc.name pic value_text desc.name ))
      | Cbl76_cond (entry_loc, parent, cn) :: rest ->
          let loc, spelling = cbl76_value_loc entry_loc in
          if cbl76_cond_value_is_non_numeric cn then
            let value_text =
              match spelling with
              | Some s -> s
              | None -> Printf.sprintf "%S" cn.cn_value
            in
            let pic =
              match parent.picture with Some p -> p | None -> "9"
            in
            Error.raise
              (Error.StringRule
                 ( loc,
                   "CBL-76",
                   Printf.sprintf
                     "condition %s of numeric item %s (PIC %s) cannot have \
                      the alphanumeric VALUE %s; hint: use a numeric \
                      VALUE, or declare %s PIC X(n)"
                     cn.cn_name parent.name pic value_text parent.name ))
          else first rest
    in
    first
      (cbl76_collect_violations data_div.node.working_storage
         data_div.node.linkage_records))


let cbl78_violates (desc : data_description) =
  desc.declared_type = Some Cabol_common.Ast.DtByteString
  && (match desc.value with
     | Some
         (Cabol_common.Ast.OpInteger _
         | Cabol_common.Ast.OpDecimal _
         | Cabol_common.Ast.OpBool _) ->
         true
     | _ -> false)

(** All CBL-78 candidates in document order (subordinates included,
    like the CBL-76 scan). *)
let cbl78_collect_violations ws_entries =
  let rec scan_entries entries =
    List.concat_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | ConditionName _ -> []
        | DataDescription d ->
            let here =
              if cbl78_violates d then [ (entry.loc, d) ] else []
            in
            here @ scan_entries d.subordinates)
      entries
  in
  scan_entries ws_entries

(** Lane 45 G3 (controller decision, round 3): refuse the first
    BYTE-STRING item with a numeric or boolean VALUE — on the Cardano
    target only (the Midnight lowering is untouched). A byte string
    cannot hold a number: D2 would otherwise bind the VALUE to a
    UPLC integer (the documented lane-37 rule for plain items, kept
    for numeric USAGE BINARY/DATA), silently switching the item's
    kind. Runs on declarations right after the CBL-76 check (hence
    before the PIC/VALUE width check and before any statement check),
    located at the VALUE literal through the same source slice the
    CBL-76 check reads. *)
let check_cbl78_bytestring_values ~cbl57_active data_div =
  if cbl57_active then (
    match cbl78_collect_violations data_div.node.working_storage with
    | [] -> ()
    | (entry_loc, desc) :: _ ->
        let loc, spelling = cbl76_value_loc entry_loc in
        let value_text =
          match spelling with
          | Some s -> s
          | None -> (
              match desc.value with
              | Some (Cabol_common.Ast.OpInteger n) -> string_of_int n
              | Some (Cabol_common.Ast.OpBool b) ->
                  if b then "TRUE" else "FALSE"
              | _ -> "?")
        in
        let class_ =
          match desc.value with
          | Some (Cabol_common.Ast.OpBool _) -> "boolean"
          | _ -> "numeric"
        in
        let pic =
          match desc.picture with
          | Some p -> Printf.sprintf " (PIC %s)" p
          | None -> ""
        in
        Error.raise
          (Error.StringRule
             ( loc,
               "CBL-78",
               Printf.sprintf
                 "BYTE-STRING item %s%s cannot have the %s VALUE %s; a \
                  byte string cannot hold a number"
                 desc.name pic class_ value_text )))


let cbl80_decimal_overflows pic v s_dec =
  match pic_decimal_slots pic with
  | None -> false
  | Some unit ->
      align_init_value ~ptrunc:true v s_dec unit = None

(** Lane 86 r29: the integer-VALUE twin (integer VALUEs skip
    trailing-P truncation, so [~ptrunc:false], matching the init
    binding). *)
let cbl80_violates_int_over63 pic n =
  match pic_decimal_slots pic with
  | None -> false
  | Some unit ->
      align_init_value ~ptrunc:false n 0 unit = None

let cbl80_violates (desc : data_description) =
  (desc.redefines = None || desc.value <> None)
  && (match desc.picture with
     | Some pic when pic_is_numeric_storage pic -> (
         let signed =
           String.contains (String.uppercase_ascii pic) 'S'
         in
         match desc.value with
         | Some (Cabol_common.Ast.OpInteger n) -> (
             let digits = String.length (string_of_int (abs n)) in
             (* Lane 86 r32 (review r30 B3): the integer width is
                the integer-digit slots ([pic_int_slots]),
                not the total picture length: [PIC 9V9 VALUE 12]
                refuses (two integer digits into one slot) while
                [VALUE 1.5] fits. Zero always fits. *)
             let width = pic_int_slots pic in
             (* Lane 86 r29: the aligned value must also fit the
                63-bit carrier (a huge VALUE into a wide V picture
                passes the digit count but cannot bind). *)
             let over63 =
               match pic_decimal_slots pic with
               | None -> false
               | Some unit ->
                   align_init_value ~ptrunc:false n 0 unit
                   = None
             in
             (n <> 0 && digits > width)
             || (n < 0 && not signed)
             || over63)
         | Some (Cabol_common.Ast.OpDecimal (v, s)) -> (
             (* Lane 86 r29: the integer part digits keep the
                digit-count rule; a negative decimal into an unsigned
                picture refuses; a scaled value past the 63-bit
                carrier refuses. Extra fraction digits truncate at
                init (MOVE rules), they never refuse.
                Lane 86 r32 (review r30 B3): like the integer branch,
                the integer part compares against the integer-digit
                slots: [PIC 9V9 VALUE 12.5] refuses, [VALUE 1.5]
                fits, and a zero integer part always fits. *)
             let int_digits =
               String.length (string_of_int (abs v)) - s
             in
             let width = pic_int_slots pic in
             (v <> 0 && int_digits > width)
             || (v < 0 && not signed)
             || cbl80_decimal_overflows pic v s)
         | _ -> false)
     | _ -> false)

(** All CBL-80 candidates in document order (subordinates included,
    like the CBL-76 scan). *)
let cbl80_collect_violations ws_entries =
  let rec scan_entries entries =
    List.concat_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | ConditionName _ -> []
        | DataDescription d ->
            let here =
              if cbl80_violates d then [ (entry.loc, d) ] else []
            in
            here @ scan_entries d.subordinates)
      entries
    in
  scan_entries ws_entries

(** Lane 45 R5: refuse the first numeric item whose integer VALUE
    does not fit its PIC — on the Cardano target only (the Midnight
    lowering is untouched). A numeric VALUE binds the COBOL integer,
    so an oversized VALUE (more digits than the picture, or a
    negative VALUE on an unsigned picture) cannot stand. Runs on
    declarations right after the CBL-78 check (disjoint shapes:
    CBL-76 is a numeric PIC with a non-numeric VALUE, CBL-78 a
    BYTE-STRING item with a numeric/boolean VALUE, #151 a text
    VALUE width), located at the VALUE literal through the same
    source slice the CBL-76 check reads. WORKING-STORAGE only: a
    LINKAGE VALUE never reaches a binding, so there is no stored
    value to check there. *)
let check_cbl80_numeric_value_fits ~cbl57_active data_div =
  if cbl57_active then (
    match cbl80_collect_violations data_div.node.working_storage with
    | [] -> ()
    | (entry_loc, desc) :: _ ->
        let loc, spelling = cbl76_value_loc entry_loc in
        let value_text =
          match spelling with
          | Some s -> s
          | None -> (
              match desc.value with
              | Some (Cabol_common.Ast.OpInteger n) -> string_of_int n
              | Some (Cabol_common.Ast.OpDecimal (v, s)) ->
                  Cabol_common.Ast_pp.decimal_literal_text v s
              | _ -> "?")
        in
        let pic =
          match desc.picture with Some p -> p | None -> "9"
        in
        let reason =
          match desc.value with
          | Some (Cabol_common.Ast.OpInteger n)
            when n < 0
                 && not
                      (String.contains (String.uppercase_ascii pic) 'S')
            ->
              Printf.sprintf
                "PIC %s is unsigned but the VALUE is negative; add S \
                 to the PIC or use a non-negative VALUE" pic
          | Some (Cabol_common.Ast.OpDecimal (v, _))
            when v < 0
                 && not
                      (String.contains (String.uppercase_ascii pic) 'S')
            ->
              Printf.sprintf
                "PIC %s is unsigned but the VALUE is negative; add S \
                 to the PIC or use a non-negative VALUE" pic
          | Some (Cabol_common.Ast.OpDecimal (v, s))
            when cbl80_decimal_overflows pic v s ->
              Printf.sprintf
                "the VALUE %s aligned to PIC %s exceeds the 63-bit \
                 integer range; use a smaller VALUE or fewer fraction \
                 digits" value_text pic
          | Some (Cabol_common.Ast.OpInteger n)
            when cbl80_violates_int_over63 pic n ->
              Printf.sprintf
                "the VALUE %s aligned to PIC %s exceeds the 63-bit \
                 integer range; use a smaller VALUE or fewer fraction \
                 digits" value_text pic
          | Some (Cabol_common.Ast.OpInteger n) ->
              let digits = String.length (string_of_int (abs n)) in
              let width = pic_int_slots pic in
              Printf.sprintf "%s needs %d digit%s but PIC %s holds %d; \
                              use a wider PIC or a smaller VALUE"
                value_text digits
                (if digits = 1 then "" else "s")
                pic width
          | Some (Cabol_common.Ast.OpDecimal (v, s)) ->
              let int_digits =
                max 1 (String.length (string_of_int (abs v)) - s)
              in
              let width = pic_int_slots pic in
              Printf.sprintf "%s needs %d integer digit%s but PIC %s holds %d; \
                              use a wider PIC or a smaller VALUE"
                value_text int_digits
                (if int_digits = 1 then "" else "s")
                pic width
          | _ -> Printf.sprintf "does not fit PIC %s" pic
        in
        Error.raise
          (Error.StringRule
             ( loc,
               "CBL-80",
               Printf.sprintf "numeric item %s (PIC %s) cannot have the \
                               VALUE %s: %s" desc.name pic value_text
                 reason )))


let pic_display_width name pic loc =
  (* Lane 45: the repetition form covers every alphanumeric spelling
     the lexer accepts (X/x/9/A/a); omitting A made every non-empty
     VALUE on PIC A(n) a spurious width refusal reporting "(1
     bytes)"). *)
  (* Canonical width: delegate to [Redefines_utils.pic_length], which
     counts every display position (9/X/A/Z/B/0/*/$/-/+/slash/comma/dot,
     skipping S/V/P) with the count-includes-symbol repeat rule. The
     former local copy counted only X/9/A, so PIC Z(3)/**(3)/$$9 VALUEs
     were spuriously refused (and under-wide checks miscounted). *)
  let n = String.length pic in
  let rec check_repeats i =
    if i >= n then ()
    else if pic.[i] = '(' then
      match String.index_from_opt pic (i + 1) ')' with
      | None -> check_repeats (i + 1)
      | Some close ->
          let digits = String.sub pic (i + 1) (close - i - 1) in
          if digits <> "" && int_of_string_opt digits = None then
            (* CU-130 guard: a repetition count beyond the 63-bit bound
               gets a located refusal, never an uncaught Failure. *)
            Error.raise_located (Some loc)
              (Printf.sprintf
                 "%s declared as PIC %s: picture repetition count is out \
                  of range (integer literals are bounded by \
                  +/- (2^62-1) = 4611686018427387903 on the 63-bit \
                  integer path); use a count inside that range"
                 name pic)
          else check_repeats (close + 1)
    else check_repeats (i + 1)
  in
  check_repeats 0;
  Redefines_utils.pic_length pic


(** PIC width vs VALUE length (#151/#158, strict): same rule and
    message as the legacy transform. *)
let check_pic_value_mismatch entries =
  let rec check entries =
    List.iter
      (fun (entry : data_entry node) ->
        match entry.node with
        | DataDescription d -> (
            (match (d.picture, d.value) with
            | Some pic, Some (OpLiteral bytes) when String.length bytes > 0 ->
                let w = pic_display_width d.name pic entry.loc in
                let n = String.length bytes in
                if w <> n then
                  Error.raise
                    (Error.UnsupportedPattern
                       (Printf.sprintf
                          "%s:%d:%d: %s declared as PIC %s (%d bytes) \
                           but VALUE literal is %d bytes — UPLC will \
                           store %d bytes regardless of the PIC width. \
                           Either match the PIC to the literal \
                           (PIC X(%d)) or use VALUE SPACES / VALUE \"\" \
                           to defer initialization."
                          entry.loc.filename entry.loc.line_start
                          (entry.loc.col_start + 1) d.name pic w n n n))
            | _ -> ());
            check d.subordinates)
        | ConditionName _ -> ())
      entries
  in
  check entries


(** Script-parameter write refusal (SUB-PARAM-1), extracted. *)
let refuse_script_param_writes params proc_div =
  match params with
  | [] -> ()
  | params ->
    let is_param id = List.exists (fun (n, _) -> same_ident n id) params in
    let refuse loc id =
      Error.raise_located (Some loc)
        (Printf.sprintf
           "Script parameter %s is a compile-time constant (SUB-PARAM-1: \
            its value comes from the deployment sidecar, never from \
            source text): procedures may read it as raw Data through the \
            data-constr family but never write it. Compute into a \
            WORKING-STORAGE item instead."
           id)
    in
    let dest_is_param loc = function
      | Cabol_common.Ast.OpIdentifier id when is_param id ->
          refuse loc id
      | Cabol_common.Ast.OpQualified (field, _)
      | Cabol_common.Ast.OpQualifiedMulti (field, _) when is_param field ->
          refuse loc field
      | _ -> ()
    in
    let rec walk (stmt : statement node) =
      let loc = stmt.loc in
      match stmt.node with
      | MoveStmt (_, dest) | MoveDisclosureStmt (_, dest) ->
          dest_is_param loc dest
      | MoveCorresponding (_src, dst, _) -> if is_param dst then refuse loc dst
      | AddStmt { dest; _ } | SubtractStmt { dest; _ } ->
          dest_is_param loc dest
      | ComputeStmt { dest; extra_dests; _ } ->
          if is_param dest then refuse loc dest;
          List.iter (fun d -> if is_param d then refuse loc d) extra_dests
      | IfStmt { then_stmts; else_stmts; _ } ->
          List.iter walk then_stmts;
          Option.iter (List.iter walk) else_stmts
      | EvaluateStmt { when_clauses; when_other; _ } ->
          List.iter (fun (_, stmts) -> List.iter walk stmts) when_clauses;
          Option.iter (List.iter walk) when_other
      | EvaluateMatchingStmt { arms; when_other; _ } ->
          List.iter (fun arm -> List.iter walk arm.arm_stmts) arms;
          Option.iter (List.iter walk) when_other
      | PerformStmt (PerformVarying { varying; body; _ }) ->
          if is_param varying then refuse loc varying;
          List.iter walk body
      | PerformStmt (PerformUntil { body; _ }) -> List.iter walk body
      | PerformStmt (PerformVaryingMap { key_var; value_var; body; _ }) ->
          if is_param key_var then refuse loc key_var;
          if is_param value_var then refuse loc value_var;
          List.iter walk body
      | PerformStmt (PerformTimes { body; _ }) ->
          (* Lane 44 r7 (G1): the internal counter is fresh (never
             a param); the body may still write one. *)
          List.iter walk body
      | PerformStmt (PerformTestAfter inner) -> (
          (* Lane 44 r7 (G1): the wrapper is transparent. *)
          match inner with
          | PerformVarying { varying; body; _ } ->
              if is_param varying then refuse loc varying;
              List.iter walk body
          | PerformUntil { body; _ } | PerformTimes { body; _ } ->
              List.iter walk body
          | PerformVaryingMap { key_var; value_var; body; _ } ->
              if is_param key_var then refuse loc key_var;
              if is_param value_var then refuse loc value_var;
              List.iter walk body
          | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ())
      | PerformStmt _ -> ()
      | StringStmt { target; _ } -> if is_param target then refuse loc target
      | UnstringStmt { targets; tallying; _ } ->
          List.iter (fun t -> if is_param t then refuse loc t) targets;
          Option.iter (fun t -> if is_param t then refuse loc t) tallying
      | SetStmt (SetIndex (id, _)) | SetStmt (SetCondition (id, _)) ->
          if is_param id then refuse loc id
      | SearchStmt (SearchBasic { varying; at_end; when_clauses; _ }) ->
          Option.iter (fun v -> if is_param v then refuse loc v) varying;
          List.iter walk at_end;
          List.iter (fun (_, stmts) -> List.iter walk stmts) when_clauses
      | SearchStmt (SearchAll { at_end; when_clause = (_, stmts); _ }) ->
          List.iter walk at_end;
          List.iter walk stmts
      | InspectStmt { tallying; _ } ->
          (* INSPECT … TALLYING writes the counter (the inspected item
             is read): transform_inspect rebinds it (TLet tally_var).
             Fix round, R4-P1 review finding 2. *)
          if is_param tallying then refuse loc tallying
      | InspectReplacingStmt { target; _ } ->
          (* INSPECT … REPLACING writes the target. *)
          if is_param target then refuse loc target
      | CallStmt { returning; _ } ->
          (* CALL … RETURNING rebinds the receiving identifier
             (TLet result, transform_call). Fix round, R4-P1 review
             finding 2. *)
          Option.iter (fun r -> if is_param r then refuse loc r) returning
      | ValidateStmt _
      | AssertStmt _ | RejectStmt _ | RejectTransactionStmt _
      | GobackStmt _ | DisplayStmt _ | ContinueStmt
      | AcceptStmt | ExitCircuitStmt | ExitPerformStmt | ExitPerformCycleStmt
        -> ()
    in
    List.iter
      (fun (para : paragraph node) ->
        List.iter (List.iter walk) para.node.sentences)
      proc_div.node.paragraphs;
    List.iter
      (fun (ep : entry_point node) ->
         List.iter (List.iter walk) ep.node.entry_sentences)
      proc_div.node.entry_points


(** Run every static source check on [prog0], in the legacy transform's
    precedence order: TYPE guard (public seam), CBL-77 declarations +
    CBL-84 REDEFINES targets + CBL-77 references, CBL-61, CBL-76,
    CBL-78, CBL-80, PIC/VALUE width, script-parameter writes, then
    CBL-57 LINKAGE writes. Raises [Transform_error.Error]. *)
let validate (prog0 : program) =
  (match Cabol_validation.Type_checker.check_program prog0 with
  | [] -> ()
  | issue :: _ ->
      Error.raise
        (Error.Located
           ( Some issue.w_loc,
             Printf.sprintf "error: [%s] %s" issue.w_code issue.w_message )));
  let prog = Desugar.desugar_program prog0 in
  let cbl57_active =
    prog.environment.node.compiler_target = CardanoUplcV3
  in
  let decls =
    cbl77_collect_decls prog.data.node.working_storage
      prog.data.node.linkage_records
  in
  if cbl57_active then (
    check_cbl77_declarations decls;
    check_cbl84_redefines_targets decls prog.occ_identities
      prog.data.node.working_storage prog.data.node.linkage_records;
    Source_refs.check_program ~decls prog;
    Source_flow.validate prog);
  check_ws_linkage_clashes ~cbl57_active prog.data;
  check_cbl76_numeric_values ~cbl57_active prog.data;
  check_cbl78_bytestring_values ~cbl57_active prog.data;
  check_cbl80_numeric_value_fits ~cbl57_active prog.data;
  check_pic_value_mismatch prog.data.node.working_storage;
  List.iter
    (fun (_, _, entries) -> check_pic_value_mismatch entries)
    prog.data.node.linkage_records;
  refuse_script_param_writes prog.script_parameters prog.procedure;
  if cbl57_active then (
    Source_refs.check_linkage_writes ~decls prog;
    Source_tables.validate prog;
    Source_strings.validate prog;
    Source_compare.validate prog;
    Source_arith.validate prog;
    Source_width.validate prog)
