(** Wave 4d-2 clean COBOL-85 → Cardano_ir lowering. See [Cabol_cir.mli]. *)

open Cabol_common.Ast

module Ast = Cabol_common.Ast

module Linkage_role = Cabol_common.Linkage_role
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

let fallback_code = "CBL-CIR-FALLBACK"

exception Fallback of (loc * string)

let fallback loc reason = raise (Fallback (loc, reason))

let to_diag (loc, reason) : D.t =
  let primary : D.loc =
    { filename = loc.filename; line_start = loc.line_start;
      line_end = loc.line_end; col_start = loc.col_start; col_end = loc.col_end }
  in
  D.error ~code:fallback_code
    ~message:
      (Printf.sprintf
         "unsupported CABOL construct: %s" reason)
    ~primary ~origin:D.Lowering ~language_id:"cabol" ()

let fresh_counter = ref 0

let fresh prefix =
  incr fresh_counter; Printf.sprintf "cb_%s_%d" prefix !fresh_counter

let span (loc : Ast.loc) : IR.span =
  { D.filename = loc.filename; line_start = loc.line_start;
    line_end = loc.line_end; col_start = loc.col_start; col_end = loc.col_end }

let is_filler name = Linkage_role.is_filler name

let upper s = String.uppercase_ascii s

let same_name a b = String.equal (upper a) (upper b)

(* ------------------------------------------------------------------ *)
(* PIC parsing: X(n)/A(n) widths, 9/S9 digits, V9(k) fraction scale.  *)
(* ------------------------------------------------------------------ *)

type pic_info =
  { pic_alpha : int option;  (** byte width for X/A pictures *)
    pic_num : (int * int) option }  (** (int digits, frac scale) *)

let parse_pic (s : string) : pic_info =
  let n = String.length s in
  let i = ref 0 in
  let alpha_count = ref 0 in
  let int_digits = ref 0 in
  let frac_digits = ref 0 in
  let in_frac = ref false in
  let leading_p = ref false in
  let seen_nine = ref false in
  (* R2 PIC overflow guard: Z-decode repeat counts and clamp so
     accumulators ([alpha_count]/digit counts) can never overflow
     host [int] into width 1 / negative sizes ([X(max_int)X]). *)
  let read_repeat () =
    if !i < n && s.[!i] = '(' then begin
      i := !i + 1;
      let start = !i in
      while !i < n && s.[!i] <> ')' do incr i done;
      let txt = String.sub s start (!i - start) in
      if !i < n then incr i;
      match (try Some (Z.of_string txt) with _ -> None) with
      | Some z when z > Z.zero ->
          if z > Z.of_int 1_000_000 then 1_000_000 else Z.to_int z
      | _ -> 1
    end else 1
  in
  (* R2 STRING width: insertion characters ([B], [0], [/], [,]) in an
     alphabetic picture each occupy one display position ([XBX] is
     width 3, not 2). Counted separately; only added to [pic_alpha]
     when the picture is alphabetic, so numeric digit counts are
     unaffected. *)
  let insertion_count = ref 0 in
  while !i < n do
    match s.[!i] with
    | 'X' | 'x' | 'A' | 'a' ->
        incr i;
        alpha_count := !alpha_count + read_repeat ()
    | '9' | 'Z' | 'z' | '*' | '$' ->
        incr i;
        seen_nine := true;
        let c = read_repeat () in
        if !in_frac then frac_digits := !frac_digits + c
        else int_digits := !int_digits + c
    | 'P' | 'p' ->
        incr i;
        let c = read_repeat () in
        (* Leading P positions (PP9) are implied fractional zeros;
           trailing P positions (9PP) scale the integer part and
           leave the stored scale unchanged. *)
        if not !seen_nine && !int_digits = 0 && not !in_frac then begin
          leading_p := true;
          in_frac := true;
          frac_digits := !frac_digits + c
        end else if !leading_p && not !seen_nine then
          frac_digits := !frac_digits + c
    | '.' ->
        (* Edited decimal point (ZZ9.99): digit positions after it
           are fractional, exactly like a V fraction. *)
        incr i;
        in_frac := true
    | 'V' | 'v' ->
        incr i;
        in_frac := true;
        (* V9(k) / V99 / V9: the following 9-run is fractional. *)
        if !i < n && (s.[!i] = '9' || s.[!i] = '8') then begin
          let c0 = s.[!i] in
          ignore c0;
          incr i;
          frac_digits := !frac_digits + read_repeat ()
        end
    | 'S' | 's' -> incr i
    | 'B' | 'b' | '0' | '/' | ',' ->
        incr i;
        insertion_count := !insertion_count + read_repeat ()
    | _ -> incr i
  done;
  { pic_alpha =
      (if !alpha_count > 0 then Some (!alpha_count + !insertion_count)
       else None);
    pic_num =
      (if !int_digits > 0 || !frac_digits > 0 then
         Some (!int_digits, !frac_digits)
       else None) }

let pic_scale (p : pic_info) : int =
  match p.pic_num with Some (_, f) -> f | None -> 0

(* Picture-editing helpers for the ON SIZE ERROR bounds, ported from
   the retired legacy lowering (lane 86): repeats expand first, a
   floating run of [F] identical float chars ([$$$], [---], [+++])
   counts [F - 1] digit positions, and insertion chars ([,] [B] [0]
   [/]) inside a floating run do not end it. *)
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

let pic_has_digit_positions pic =
  let upper = upper pic in
  let n = String.length upper in
  let rec has_digit i =
    if i >= n then false
    else
      (upper.[i] = '9' || upper.[i] = 'Z' || upper.[i] = '*')
      || has_digit (i + 1)
  in
  if has_digit 0 then true else pic_float_digits (pic_expand_repeats upper) > 0

let pic_is_digit_char = function '9' | 'Z' | '*' -> true | _ -> false

let pic_trailing_p intpart =
  let intpart = pic_expand_repeats intpart in
  let n = String.length intpart in
  let last_dig = ref (-1) in
  for i = 0 to n - 1 do
    if pic_is_digit_char intpart.[i] then last_dig := i
  done;
  if !last_dig < 0 then 0
  else
    let rec count_p i pacc =
      if i >= n then pacc
      else if i <= !last_dig then count_p (i + 1) pacc
      else if intpart.[i] = 'P' then count_p (i + 1) (pacc + 1)
      else count_p (i + 1) pacc
    in
    count_p 0 0

(* Integer digit positions of an expanded picture integer part:
   [9]/[Z]/[*] positions, interior [P] implied zeros, trailing [P]
   scaling positions ([9PP] holds up to 999), and floating runs.
   A leading-[P] block with no explicit [V] puts the assumed point
   before everything, so the width is zero. *)
let pic_int_digits_of ~has_v intpart =
  let intpart = pic_expand_repeats intpart in
  let n = String.length intpart in
  let first_dig = ref n and last_dig = ref (-1) in
  for i = 0 to n - 1 do
    if pic_is_digit_char intpart.[i] then begin
      if i < !first_dig then first_dig := i;
      last_dig := i
    end
  done;
  let leading_p =
    (not has_v) && !first_dig < n
    && (let rec any i = i < !first_dig && (intpart.[i] = 'P' || any (i + 1)) in
        any 0)
  in
  if leading_p then 0
  else
    let rec scan i acc =
      if i >= n then acc
      else if pic_is_digit_char intpart.[i] then scan (i + 1) (acc + 1)
      else if intpart.[i] = 'P' && !first_dig <= i && i <= !last_dig then
        scan (i + 1) (acc + 1)
      else scan (i + 1) acc
    in
    scan 0 0 + pic_float_digits intpart + pic_trailing_p intpart

let pic_frac_digits_of frac =
  let frac = pic_expand_repeats frac in
  let frac =
    let n = String.length frac in
    if n >= 2 then
      let tail = String.sub frac (n - 2) 2 in
      if tail = "CR" || tail = "DB" then String.sub frac 0 (n - 2) else frac
    else frac
  in
  let n = String.length frac in
  let rec go i acc =
    if i >= n then acc
    else if pic_is_digit_char frac.[i] || frac.[i] = 'P' then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0 + pic_float_digits frac

let pic_split_point pic =
  (* ([intpart], [frac option], [has_v]) split at [V], else at [.]. *)
  let up = upper pic in
  match String.index_opt up 'V' with
  | Some i ->
      ( String.sub up 0 i,
        Some (String.sub up (i + 1) (String.length up - i - 1)),
        true )
  | None -> (
      match String.index_opt up '.' with
      | Some i ->
          ( String.sub up 0 i,
            Some (String.sub up (i + 1) (String.length up - i - 1)),
            false )
      | None -> (up, None, false))

(* ------------------------------------------------------------------ *)
(* Type mapping: data_description leaf → Cardano_ir.ty.               *)
(* ------------------------------------------------------------------ *)

let tag_of_desc (d : data_description) : int option =
  match d.tag with
  | Some (TagNumber n, _) -> Some n
  | Some (TagPurpose _, _) -> None
  | None -> None

let purpose_tag (p : script_purpose) : int =
  match p with
  | Minting -> 0 | Spending -> 1 | Rewarding -> 2 | Certifying -> 3
  | Voting -> 4 | Proposing -> 5

(* A scalar OCCURS leaf outside the datum-checked scope keeps the
   legacy PIC element rule (lane 52 B3): PIC X/A unwraps bytes,
   anything else — including a missing PIC — unwraps an integer.
   Inside the checked scope the declared USAGE decides instead, so
   the reader agrees with the datum gate. POSIX-TIME-RANGE elements
   keep their opaque type here: in checked scope they are refused
   before lowering (see [refuse_unsupported_occurs]), and untagged
   reads keep the historical opaque treatment. *)
let legacy_elem_applies (legacy : bool) (d : data_description) =
  legacy && d.subordinates = [] && (d.occurs <> None || d.occurs_dynamic)
  && d.declared_type <> Some DtPosixTimeRange
  (* Plain [USAGE DATA] (no typed USAGE) stays opaque; a typed
     BYTE-STRING also carries [usage = Data] in the AST, so the
     exclusion must key on the declared type, not the usage. *)
  && not (d.usage = Some Data && d.declared_type = None)
  && not (is_filler d.name)

let base_ty_of_desc (legacy : bool) (d : data_description) : IR.ty * int =
  (* returns (ty, scale) *)
  let pic = match d.picture with Some p -> parse_pic p | None -> { pic_alpha = None; pic_num = None } in
  let scale = pic_scale pic in
  match d.declared_type with
    | _ when d.occurs_dynamic && d.subordinates = [] &&
             (d.declared_type = Some DtInteger || d.declared_type = Some DtByteString) ->
        (match pic.pic_alpha with Some _ -> (IR.TBytes, 0) | None -> (IR.TInt, scale))
    | _ when legacy_elem_applies legacy d ->
        (match pic.pic_alpha with Some _ -> (IR.TBytes, 0) | None -> (IR.TInt, scale))
    | None when d.occurs <> None && d.subordinates = [] &&
                d.usage = None && d.picture = None -> (IR.TInt, 0)
    | Some DtInteger -> (IR.TInt, scale)
    | Some DtPosixTime -> (IR.TPosixTime, scale)
    | Some DtPosixTimeRange -> (IR.TOpaqueData, 0)
    | Some DtByteString -> (IR.TBytes, 0)
    | Some DtPaymentKeyHash -> (IR.THash28, 0)
    | None -> (
        match d.usage with
        | Some Data -> (IR.TOpaqueData, 0)
        | Some (Blockchain TxHash) -> (IR.THash32, 0)
        | Some (Blockchain DatumHash) -> (IR.THash32, 0)
        | Some (Blockchain AssetName) -> (IR.TAssetName, 0)
        | Some (Blockchain Lovelace) -> (IR.TInt, scale)
        | Some (Blockchain TokenAmount) -> (IR.TInt, scale)
        | Some (Blockchain Timestamp) -> (IR.TPosixTime, scale)
        | Some (Blockchain Slot) -> (IR.TInt, scale)
        | Some (Blockchain Epoch) -> (IR.TInt, scale)
        | Some (Blockchain Bps) -> (IR.TInt, scale)
        | Some (Blockchain _) -> (
            (* PKH / PolicyId / ScriptHash / StakeCredential / RewardAddress *)
            match pic.pic_alpha with
            | Some 32 -> (IR.THash32, 0)
            | _ -> (IR.THash28, 0))
        | Some _ -> (
            (* Display / Comp5 / Binary / OctetVector / ComputationalX *)
            match pic.pic_alpha with
            | Some w when w = 28 && d.usage = Some OctetVector -> (IR.THash28, 0)
            | Some _ -> (IR.TBytes, 0)
            | None -> (IR.TInt, scale))
        | None -> (
            (* A plain PIC X(n) with no hash-indicating USAGE is ordinary
               COBOL alphanumeric storage (TBytes), whatever its width:
               hash types are reserved for declarations that say so
               (declared PKH type, blockchain hash usages, octet-vector
               28).  Mapping width 28/32 to THash28/THash32 imposed a
               strict runtime length on VALUE SPACES initials (the
               empty literal) and on shorter ordinary values. *)
            match pic.pic_alpha, pic.pic_num with
            | Some _, _ -> (IR.TBytes, 0)
            | None, Some _ -> (IR.TInt, scale)
            | None, None -> (IR.TOpaqueData, 0)))

(* Wrap a scalar base type with the group substitution, the OCCURS
   list, and the OPTIONAL wrapper. [group] computes the group type
   for [d] under the caller's scope. *)
let wrap_ty (group : data_description -> IR.ty) (d : data_description)
    (base : IR.ty * int) : IR.ty * int =
  let base =
    match base with
    | IR.TOpaqueData, sc when Linkage_role.groups d.subordinates <> [] -> (group d, sc)
    | _ -> base
  in
  let base =
    if d.occurs_dynamic || d.occurs <> None then
      (* Both OCCURS DYNAMIC and fixed OCCURS are a list on the wire
         (legacy flat-OCCURS reads index a List Data); a fixed count
         is enforced at the LINKAGE read site (see [linkage_value]). *)
      (match fst base with IR.TList _ as t -> (t, snd base) | t -> (IR.TList t, snd base))
    else base
  in
  if d.optional_item then
    let t, sc = base in
    (IR.TOption { some_tag = 0; none_tag = 1; elem = t }, sc)
  else base

let group_ty_with (field_ty : data_description -> IR.ty) (d : data_description)
    : IR.ty =
  let subs : data_description list = Linkage_role.groups d.subordinates in
  let named = List.filter (fun (s : data_description) -> not (is_filler s.name)) subs in
  (* Variant-of-records: ≥2 named children carrying distinct TAGs. *)
  let tagged = List.filter_map (fun s -> Option.map (fun t -> (t, s)) (tag_of_desc s)) named in
  if List.length named >= 2 && List.length tagged >= 2
     && List.length tagged = List.length named then begin
    let arms =
      List.map
        (fun s ->
          let atag = Option.get (tag_of_desc s) in
          let fields =
            List.map
              (fun (f : data_description) -> (f.name, field_ty f))
              (Linkage_role.groups s.subordinates)
          in
          { IR.arm_tag = atag; IR.arm_name = s.name; IR.arm_fields = fields })
        named
    in
    IR.TVariant { name = d.name; arms }
  end else begin
    let ctag =
      match d.tag with
      | Some (TagNumber n, _) -> n
      | Some (TagPurpose p, _) -> purpose_tag p
      | None -> 0
    in
    let fields =
      List.filter_map
        (fun s ->
          if s.redefines <> None then None
          else Some (s.name, field_ty s))
        subs
    in
    IR.TRecord
      { name = d.name; constr_tag = ctag; arity = IR.Exact_arity; fields }
  end

let rec ty_rec (legacy_of : data_description -> bool) (d : data_description)
    : IR.ty * int =
  wrap_ty
    (group_ty_with (fun f -> fst (ty_rec legacy_of f)))
    d (base_ty_of_desc (legacy_of d) d)

(* Uniform-scope type: [legacy] selects the PIC element rule for
   every scalar OCCURS leaf in the tree. *)
let ty_of_desc_l (legacy : bool) (d : data_description) : IR.ty * int =
  ty_rec (fun _ -> legacy) d

let ty_of_desc (d : data_description) : IR.ty * int = ty_of_desc_l false d

(* ---- Datum-scope typing (lane 52 B3) ----

   The datum boundary checks a tagged ScriptInfo's datum subtree;
   untagged records and the redeemer are never element-checked, so
   their OCCURS elements keep the legacy PIC rule. Within a checked
   subtree the walker recurses from the datum child into TAGged
   groups and static OCCURS tables, and below that through static
   tables and ordinary nested groups; a child outside that walk
   (FILLER, a REDEFINES overlay, an opaque untagged group) falls
   back to the legacy rule for its subtree. *)

let datum_fields_d (d : data_description) : data_description list =
  List.filter (fun (k : data_description) -> k.redefines = None)
    (Linkage_role.groups d.subordinates)

let is_plain_group_d (d : data_description) =
  d.occurs = None && not d.occurs_dynamic && d.declared_type = None
  && List.exists (fun (k : data_description) -> not (is_filler k.name))
       (datum_fields_d d)

let is_pic_scalar_d (k : data_description) =
  k.declared_type = None && k.occurs = None && not k.occurs_dynamic
  && k.tag = None && k.map_of = None && not k.optional_item
  && k.picture <> None && datum_fields_d k = []

let static_occurs_d (d : data_description) =
  match d.occurs with Some _ -> d.field_index = None | None -> false

let scope_recurses_d (top : bool) (d : data_description) =
  if top then d.tag <> None || static_occurs_d d
  else static_occurs_d d || is_plain_group_d d

let scope_child_ok_d (k : data_description) =
  (not (is_filler k.name)) && k.redefines = None
  && (k.declared_type <> None || k.occurs <> None || is_plain_group_d k
      || is_pic_scalar_d k)

let rec ty_datum (top : bool) (checked : bool) (d : data_description)
    : IR.ty * int =
  wrap_ty
    (fun parent ->
      let child_checked (k : data_description) =
        checked && scope_recurses_d top parent && scope_child_ok_d k
      in
      (* Like [group_ty_with], but variant-arm fields descend through
         their arm group before applying the scope rules. *)
      let subs : data_description list = Linkage_role.groups parent.subordinates in
      let named =
        List.filter (fun (s : data_description) -> not (is_filler s.name)) subs
      in
      let tagged =
        List.filter_map (fun s -> Option.map (fun t -> (t, s)) (tag_of_desc s)) named
      in
      if
        List.length named >= 2 && List.length tagged >= 2
        && List.length tagged = List.length named
      then begin
        let arms =
          List.map
            (fun s ->
              let atag = Option.get (tag_of_desc s) in
              let s_checked = child_checked s in
              let fields =
                List.map
                  (fun (f : data_description) ->
                    ( f.name,
                      fst
                        (ty_datum false
                           (s_checked && scope_recurses_d false s
                            && scope_child_ok_d f)
                           f) ))
                  (Linkage_role.groups s.subordinates)
              in
              { IR.arm_tag = atag; IR.arm_name = s.name; IR.arm_fields = fields })
            named
        in
        IR.TVariant { name = parent.name; arms }
      end else begin
        let ctag =
          match parent.tag with
          | Some (TagNumber n, _) -> n
          | Some (TagPurpose p, _) -> purpose_tag p
          | None -> 0
        in
        let fields =
          List.filter_map
            (fun s ->
              if s.redefines <> None then None
              else Some (s.name, fst (ty_datum false (child_checked s) s)))
            subs
        in
        IR.TRecord
          { name = parent.name; constr_tag = ctag; arity = IR.Exact_arity; fields }
      end)
    d (base_ty_of_desc (not checked) d)

(* Datum/redeemer root type. [checked] is the boundary scope at the
   root itself (tagged ScriptInfo datum: true; untagged or redeemer:
   false). *)
let ty_of_desc_scoped (checked : bool) (d : data_description) : IR.ty * int =
  ty_datum true checked d

(* ------------------------------------------------------------------ *)
(* Lowering context: WORKING-STORAGE leaves, LINKAGE roles/paths.     *)
(* ------------------------------------------------------------------ *)

type ws_leaf = {
  wname : string;
  widx : int;
  wty : IR.ty;
  (* For a fixed OCCURS leaf [wty] is [TList elem] and [wscale] is the
     element scale; [woccurs] is the static element count. *)
  wscale : int;
  woccurs : int option;
  wloc : Ast.loc;
  wpath : string list;
      (* ancestor WORKING-STORAGE group names, root first; [] at top
         level. Distinguishes multiply-bound leaves of one name. *)
}

(* One SELECT ... ASSIGN TO REFERENCE-INPUT binding: the LINKAGE
   record of the same name describes the matched inline datum. *)
type ref_input_sel = {
  ri_name : string;
  ri_desc : data_description option;
  ri_ty : IR.ty;
  ri_shape_ty : IR.ty;
  ri_target : script_hash_target;
  ri_filters : reference_input_filter list;
}

(* One cyclic PERFORM SCC lowered as a single mutually recursive IR
   function: [scc_fn_name] takes a member tag (index into
   [scc_members]) then the union of the members' used leaves, and
   returns the union of their transitive writes. *)
type scc_info = {
  scc_members : string list;
  scc_fn_name : string;
  scc_may_halt : bool;
  scc_param_leaves : string list;
  scc_mods : string list;
}

type ctx = {
  prog : program;
  source_path : string;
  ws : ws_leaf list;
  (* REDEFINES aliases: upper-name → (base idx, base ty, alias ty,
     alias scale, loc, (offset, length, base length) left-anchored
     window in display positions over the base leaf) *)
  ws_aliases : (string * (int * IR.ty * IR.ty * int * Ast.loc * (int * int * int))) list;
  callee_mods : (string * string list) list;
  storage_reads : statement node list -> string list;
  callee_live_mods : (string * string list) list;
  used_vars : (string * string list) list;
  helpers : (string * string) list;
  pieces : Linkage_role.pieces;
  datum_desc : data_description option;
  datum_ty : IR.ty;
  datum_shape_ty : IR.ty;
  redeemer_desc : data_description option;
  redeemer_ty : IR.ty;
  redeemer_shape_ty : IR.ty;
  txinfo_children : data_description list;
  table_indexes : (string * string) list;
  cond_names : (string * (string * string) list) list;
  fn_names : (string * string) list;
  performed : string list;
  para_stmts : (string * statement node list) list;
  (* Paragraphs that can halt the whole validator (contain ACCEPT /
     GOBACK, or PERFORM one that does). PERFORM sites inline these so
     the halt reaches the top-level continuation; see [perform_ss]. *)
  may_halt : string list;
  (* DEBT-D9 hybrid selection on Cardano IR (legacy
     [CABOL_DEBUG_PERFORM_CALL_BUDGET] semantics): a paragraph is
     shared as one IR function iff it has at least two PERFORM sites
     and its fully pasted size exceeds [perform_budget] expanded
     statements; every other non-halting paragraph is pasted at its
     PERFORM sites. Halting or single-statement-oversized paragraphs
     that would have been shared are pasted and listed in
     [punt_paras] (diagnosed under CABOL_DEBUG_PERFORM_PUNTS).
     Cyclic SCCs are always shared via [sccs]. *)
  perform_budget : int;
  shared_paras : string list;
  punt_paras : string list;
  sccs : scc_info list;
  ref_inputs : ref_input_sel list;
  inline_budget : int ref;
  (* Set when a STRING numeric source emits the shared digit
     formatter call; the helper fn is then added to the program. *)
  digit_fmt_used : bool ref;
  (* Upper names of numeric items proven byte-tainted by a
     whole-program write pre-pass (see [lane37_tainted_items]). *)
  lane37_taint : string list ref;
}

type env = {
  ctx : ctx;
  (* SSA value environment: upper-name → (expr, ty, scale). Holds every
     WORKING-STORAGE leaf's current version plus local binders
     (EVALUATE MATCHING non-WORKING-STORAGE binds, loop key/value). *)
  vals : (string * IR.expr * IR.ty * int) list;
  in_fn : bool;
  para : string option;
  at_top : bool;
  tail_ok : bool;
  (* True when the continuation may be discarded and [EUnit] is the
     correct successful-halt term here (top-level [TUnit] position).
     ACCEPT / GOBACK halt the whole validator in the legacy CPS
     ([THalt]), so they lower exactly in exit positions. *)
  exit_ok : bool;
  inline_stack : string list;
  live_after : string list;
  (* Selected reference inputs bound by the entry wrapper:
     upper-name -> variable holding the decoded matched datum. *)
  ref_vars : (string * string) list;
  datum_var : string option;
  (* Payload of a successful, strict field read. Keep the original
     Maybe binding for IS OMITTED and qualified ScriptInfo reads. *)
  datum_rec : string option;
  (* Only a successful entry guard dominates every paragraph call. *)
  entry_datum : string option;
  redeemer_var : string option;
  length_sources : (string * IR.expr) list;
  arr_cache : (string * (IR.expr * IR.ty * int)) list ref;
  ret_build : (env -> IR.expr) option;
  (* Inside an EVALUATE MATCHING arm on the script-info item under
     SCRIPT-PURPOSE. ANY: the arm's WHEN CONSTR tag guards the
     purpose-specific CURRENT-* reads (legacy [in_scriptinfo_match]). *)
  si_match : bool;
  (* Innermost enclosing loop carrying a GOBACK RETURNING: the
     (flag, value) synthetic leaves in the loop accumulator. *)
  goback_ctx : (string * string) option;
  (* A live-out implicit MAP entry retains its value. Its lexical
     MAP-OF kind proof ends with the loop or a subsequent write. *)
  expired_entries : string list;
}

let leaf_key_in ws (leaf : ws_leaf) : string =
  if leaf.wpath <> [] &&
     List.exists (fun l -> l.widx <> leaf.widx && same_name l.wname leaf.wname) ws
  then String.concat "." (List.map upper (leaf.wpath @ [ leaf.wname ]))
  else upper leaf.wname

let leaf_key ctx = leaf_key_in ctx.ws

let find_ws ctx name =
  if String.contains name '.' then
    List.find_opt (fun l -> same_name (leaf_key ctx l) name) ctx.ws
  else List.find_opt (fun l -> same_name l.wname name) ctx.ws

(* A qualified write conservatively marks every homonym of its
   field. They still need distinct accumulator slots. *)
let written_keys ws writes =
  (* Preserve declaration order. Only homonyms need their qualified key,
     and only written leaves can contribute to a join. *)
  let wanted = Hashtbl.create (List.length writes) in
  List.iter (fun name -> Hashtbl.replace wanted name ()) writes;
  let qualified = List.exists (fun name -> String.contains name '.') writes in
  List.filter_map (fun l ->
    if Hashtbl.mem wanted (upper l.wname) then Some (leaf_key_in ws l)
    else if qualified && l.wpath <> [] then
      let key = leaf_key_in ws l in
      if Hashtbl.mem wanted key then Some key else None
    else None) ws

(* [used_vars] contains storage keys. Select the same ordered leaves
   at the call site and the shared paragraph, including homonyms whose
   keys are qualified by their enclosing groups. *)
let paragraph_parameters ctx name =
  match List.assoc_opt (upper name) ctx.used_vars with
  | None -> ctx.ws
  | Some keys ->
      let qualified = List.exists (fun key -> String.contains key '.') keys in
      List.filter (fun leaf ->
        List.mem (upper leaf.wname) keys ||
        (qualified && List.mem (leaf_key ctx leaf) keys)) ctx.ws

let find_ws_qualified (ctx : ctx) (field : string) (quals : string list) :
    ws_leaf option =
  (* COBOL qualifiers can omit intermediate groups. Source_refs
     has already checked the reference for ambiguity. *)
  let rec contains groups qualifiers =
    match groups, qualifiers with
    | _, [] -> true
    | [], _ -> false
    | g :: rest, q :: qs ->
        contains rest (if same_name g q then qs else qualifiers)
  in
  List.find_opt
    (fun l -> same_name l.wname field && contains (List.rev l.wpath) quals)
    ctx.ws

let find_alias ctx name =
  List.find_opt (fun (n, _) -> String.equal n (upper name)) ctx.ws_aliases

let rec desc_all_names (d : data_description) : string list =
  upper d.name
  :: List.concat_map
       (fun (e : data_entry node) ->
         match e.node with DataDescription s -> desc_all_names s | ConditionName _ -> [])
       d.subordinates

(* A name declared in LINKAGE, as a WORKING-STORAGE group (non-leaf)
   item, or as a SCRIPT-PARAMETERS binder is declared storage, not an
   implicit local: writes to it keep the precise refusal. Undeclared
   destinations introduce a local binder, matching legacy CPS. *)
let declared_non_storage_name (ctx : ctx) (name : string) : bool =
  let up = upper name in
  let entry_names (e : data_entry node) : string list =
    match e.node with
    | DataDescription d -> desc_all_names d
    | ConditionName _ -> []
  in
  let linkage_names =
    List.concat_map (fun (_, _, entries) -> List.concat_map entry_names entries)
      ctx.prog.data.node.linkage_records
  in
  let ws_group_names =
    List.filter_map
      (fun (e : data_entry node) ->
        match e.node with
        | DataDescription d ->
            let nm = upper d.name in
            if List.exists (fun l -> String.equal (upper l.wname) nm) ctx.ws then None
            else Some nm
        | ConditionName _ -> None)
      ctx.prog.data.node.working_storage
  in
  up = "TRUE" || up = "FALSE"
  || List.mem up linkage_names
  || List.mem up ws_group_names
  || List.exists (fun (n, _) -> same_name n name) ctx.prog.script_parameters

(* Paragraphs in procedure-division order between [from_para] and
   [to_para] inclusive; [None] when either is unknown or the range is
   reversed (legacy refuses both). Names compare case-insensitively. *)
let thru_range_opt (para_order : string list) (from_para : string)
    (to_para : string) : string list option =
  let idx target =
    let rec go i = function
      | [] -> None
      | n :: _ when same_name n target -> Some i
      | _ :: rest -> go (i + 1) rest
    in
    go 0 para_order
  in
  match idx from_para, idx to_para with
  | Some a, Some b when a <= b ->
      Some (List.filteri (fun i _ -> i >= a && i <= b) para_order)
  | _ -> None

let collect_cond_names ?(ws=[]) entries acc =
  let rec go path entries last acc =
    match entries with
    | [] -> acc
    | e :: rest -> (
        match e.node with
        | ConditionName cn -> (
            match last with
            | Some fname ->
                let k = upper fname in
                let cur = try List.assoc k acc with Not_found -> [] in
                go path rest last
                  ((k, cur @ [ (cn.cn_name, cn.cn_value) ])
                   :: List.remove_assoc k acc)
            | None -> go path rest last acc)
        | DataDescription d ->
            let key =
              match List.find_opt (fun l -> l.wpath = path && same_name l.wname d.name) ws with
              | Some l -> leaf_key_in ws l
              | None -> d.name
            in
            go path rest (Some key)
              (go (path @ [ d.name ]) d.subordinates (Some key) acc))
  in
  go [] entries None acc

(* MOVE CORRESPONDING group/leaf resolution (mirrors the legacy
   [corr_find_group]/[corr_leaf_paths]/[corr_match_pairs] rules):
   leaves pair by name AND relative path below their groups. *)
let rec corr_find_desc (entries : data_entry node list) (name : string) :
    data_description option =
  List.find_map
    (fun (e : data_entry node) ->
      match e.node with
      | DataDescription d when same_name d.name name -> Some d
      | DataDescription d -> corr_find_desc d.subordinates name
      | ConditionName _ -> None)
    entries

let corr_group_subs (prog : program) (name : string) :
    data_entry node list option =
  let ws = corr_find_desc prog.data.node.working_storage name in
  match ws with
  | Some d -> Some d.subordinates
  | None ->
      List.find_map
        (fun (_, _, entries) ->
          Option.map (fun d -> d.subordinates) (corr_find_desc entries name))
        prog.data.node.linkage_records

let corr_leaf_paths (subs : data_entry node list) : (string * string list) list =
  let is_data (e : data_entry node) =
    match e.node with DataDescription _ -> true | ConditionName _ -> false
  in
  let rec go prefix entries =
    List.concat_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | DataDescription desc ->
            let data_subs = List.filter is_data desc.subordinates in
            (match data_subs with
             | [] -> [ (desc.name, prefix) ]
             | _ -> go (prefix @ [ desc.name ]) data_subs)
        | ConditionName _ -> [])
      entries
  in
  go [] subs

let corr_pairs (prog : program) (loc : Ast.loc) (src : string) (dst : string) :
    (string * string * string list) list =
  let src_subs =
    match corr_group_subs prog src with
    | Some s -> s
    | None -> fallback loc (Printf.sprintf "MOVE CORRESPONDING group %s not found" src)
  in
  let dst_subs =
    match corr_group_subs prog dst with
    | Some s -> s
    | None -> fallback loc (Printf.sprintf "MOVE CORRESPONDING group %s not found" dst)
  in
  let dst_leaves = corr_leaf_paths dst_subs in
  List.filter_map
    (fun (src_name, src_path) ->
      match
        List.find_opt
          (fun (dn, dp) ->
            same_name dn src_name && List.length dp = List.length src_path
            && List.for_all2 same_name dp src_path)
          dst_leaves
      with
      | Some (dst_name, _) -> Some (src_name, dst_name, List.rev src_path)
      | None -> None)
    (corr_leaf_paths src_subs)

let corr_dest_leaves (prog : program) (ss : statement node list) : string list =
  let rec scan_perform (p : perform_stmt) =
    match p with
    | PerformVarying r -> scan r.body
    | PerformUntil r -> scan r.body
    | PerformTimes r -> scan r.body
    | PerformTestAfter inner -> scan_perform inner
    | PerformVaryingMap r -> scan r.body
    | PerformParagraph _ | PerformThru _ -> []
  and scan ss =
    List.concat_map
      (fun (n : statement node) ->
        match n.node with
        | MoveCorresponding (src, dst, _) ->
            (match corr_group_subs prog src, corr_group_subs prog dst with
             | Some ss', Some ds' ->
                 let dl = corr_leaf_paths ds' in
                 List.filter_map
                   (fun (sn, sp') ->
                     if
                       List.exists
                         (fun (dn, dp) ->
                           same_name dn sn && List.length dp = List.length sp'
                           && List.for_all2 same_name dp sp')
                         dl
                     then Some (upper sn)
                     else None)
                   (corr_leaf_paths ss')
             | _, _ -> [])
        | IfStmt r ->
            scan r.then_stmts
            @ (match r.else_stmts with Some e -> scan e | None -> [])
        | EvaluateStmt r ->
            List.concat_map (fun (_, b) -> scan b) r.when_clauses
            @ (match r.when_other with Some o -> scan o | None -> [])
        | EvaluateMatchingStmt r ->
            List.concat_map (fun a -> scan a.arm_stmts) r.arms
            @ (match r.when_other with Some o -> scan o | None -> [])
        | PerformStmt p -> scan_perform p
        | _ -> [])
      ss
  in
  scan ss

let condition_parents cond_names cn =
  List.filter_map (fun (field, names) ->
      Option.map (fun (_, value) -> field, value)
        (List.find_opt (fun (name, _) -> same_name name cn) names))
    cond_names

(* The implicit alias lives inside SEARCH. Its declared INDEXED BY
   item is mutable storage, including when the table is in LINKAGE. *)
let search_indexes table_indexes table =
  upper (table ^ "_IDX") :: Option.to_list (List.assoc_opt (upper table) table_indexes)

let rec stmt_writes table_indexes cond_names (s : statement) : string list =
  let dest_name = function
    | OpIdentifier n -> [ upper n ]
    | OpQualified (f, _) -> [ upper f ]
    | OpQualifiedMulti (f, _) -> [ upper f ]
    | OpArrayAccess (n, _) -> [ upper n ]
    | OpQualifiedArray (f, _, _) -> [ upper f ]
    | _ -> []
  in
  let many = List.concat_map (fun (n : statement node) -> stmt_writes table_indexes cond_names n.node) in
  match s with
  | MoveStmt (_, dest) -> dest_name dest
  | MoveDisclosureStmt (_, dest) -> dest_name dest
  | AddStmt r ->
      dest_name r.dest
      @ List.concat_map many (Option.to_list r.on_size_error)
      @ List.concat_map many (Option.to_list r.not_on_size_error)
  | SubtractStmt r ->
      dest_name r.dest
      @ List.concat_map many (Option.to_list r.on_size_error)
      @ List.concat_map many (Option.to_list r.not_on_size_error)
  | ComputeStmt r ->
      upper r.dest :: List.map upper r.extra_dests
      @ List.concat_map many (Option.to_list r.on_size_error)
      @ List.concat_map many (Option.to_list r.not_on_size_error)
  | CallStmt c -> (
      match c.returning with Some n -> [ upper n ] | None -> [])
  | IfStmt r -> many r.then_stmts @ (match r.else_stmts with Some e -> many e | None -> [])
  | EvaluateStmt r ->
      List.concat_map (fun (_, ss) -> many ss) r.when_clauses
      @ (match r.when_other with Some o -> many o | None -> [])
  | EvaluateMatchingStmt r ->
      List.map upper (List.concat_map (fun a -> a.arm_binds) r.arms)
      @ List.concat_map (fun a -> many a.arm_stmts) r.arms
      @ (match r.when_other with Some o -> many o | None -> [])
  | PerformStmt p -> perform_writes table_indexes cond_names p
  | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses }) ->
      (* The implicit index steps through the scan; WHEN/AT END bodies
         may write storage. *)
      search_indexes table_indexes table_name
      @ (match varying with Some v -> [ upper v ] | None -> [])
      @ many at_end
      @ List.concat_map (fun (_, ss) -> many ss) when_clauses
  | SearchStmt (SearchAll { table_name; at_end; when_clause = (_, ss) }) ->
      search_indexes table_indexes table_name @ many at_end @ many ss
  | SetStmt (SetIndex (n, _)) -> [ upper n ]
  | SetStmt (SetCondition (n, _)) -> List.map fst (condition_parents cond_names n)
  | InspectStmt r -> [ upper r.tallying ]
  | InspectReplacingStmt r -> [ upper r.target ]
  | StringStmt r ->
      upper r.target
      :: (match r.string_pointer with Some p -> [ upper p ] | None -> [])
  | UnstringStmt r ->
      List.map upper r.targets
      @ (match r.unstring_pointer with Some p -> [ upper p ] | None -> [])
      @ (match r.tallying with Some t -> [ upper t ] | None -> [])
  | _ -> []

and perform_writes table_indexes cond_names (p : perform_stmt) : string list =
  let many = List.concat_map (fun (n : statement node) -> stmt_writes table_indexes cond_names n.node) in
  match p with
  | PerformParagraph _ -> [ "*" ]
  | PerformThru _ -> [ "*" ]
  | PerformVarying r -> upper r.varying :: many r.body
  | PerformUntil r -> many r.body
  | PerformTimes r -> many r.body
  | PerformTestAfter p -> perform_writes table_indexes cond_names p
  | PerformVaryingMap r ->
      List.filter (fun n -> not (same_name n r.key_var || same_name n r.value_var))
        (many r.body)

let paragraph_stmts (p : paragraph node) : statement node list =
  List.concat p.node.sentences


let terminating_stmts (ss : statement node list) : bool =
  match List.rev ss with
  | s :: _ -> (
      match s.node with
      | AcceptStmt | GobackStmt _ | RejectStmt _ | RejectTransactionStmt _ -> true
      | _ -> false)
  | [] -> false

(* Exit outcome of a statement sequence in top-level (non-function)
   flow, where ACCEPT / GOBACK halt the whole validator successfully
   (legacy [THalt]) and REJECT halts with failure. [OFall] means the
   sequence may fall through to its continuation (it may also accept
   or reject on some paths — the analysis is conservative: only
   [<> OFall] outcomes are relied on). Loops are [OFall] (zero trips
   always fall through); a PERFORMed paragraph takes the outcome of
   its body, with cycles conservatively [OFall]. *)
type seq_outcome = OFall | OAccept | OReject | OExit

let outcome_combine (a : seq_outcome) (b : seq_outcome) : seq_outcome =
  match (a, b) with
  | OFall, x -> x
  | x, _ -> x

let branch_outcome (a : seq_outcome) (b : seq_outcome) : seq_outcome =
  match (a, b) with
  | OAccept, OAccept -> OAccept
  | OReject, OReject -> OReject
  | OFall, _ | _, OFall -> OFall
  | _ -> OExit

let rec seq_outcome_of (ctx : ctx) (visited : string list)
    (ss : statement node list) : seq_outcome =
  List.fold_left
    (fun acc s -> outcome_combine acc (stmt_outcome_of ctx visited s.node))
    OFall ss

and stmt_outcome_of (ctx : ctx) (visited : string list) (s : statement) :
    seq_outcome =
  let many ss = seq_outcome_of ctx visited ss in
  match s with
  | AcceptStmt | GobackStmt _ -> OAccept
  | RejectStmt _ | RejectTransactionStmt _ -> OReject
  | IfStmt r ->
      branch_outcome (many r.then_stmts)
        (match r.else_stmts with Some es -> many es | None -> OFall)
  | EvaluateStmt r ->
      let base =
        match r.when_other with Some o -> many o | None -> OFall
      in
      List.fold_left
        (fun acc (_, ss) -> branch_outcome acc (many ss))
        base r.when_clauses
  | EvaluateMatchingStmt r ->
      let base =
        match r.when_other with Some o -> many o | None -> OFall
      in
      List.fold_left
        (fun acc (a : when_constr_arm) -> branch_outcome acc (many a.arm_stmts))
        base r.arms
  | PerformStmt (PerformParagraph nm) ->
      let up = upper nm in
      if List.mem up visited then OFall
      else
        (match List.assoc_opt up ctx.para_stmts with
         | Some ss -> seq_outcome_of ctx (up :: visited) ss
         | None -> OFall)
  | PerformStmt (PerformThru { from_para; to_para }) -> (
      match thru_range_opt (List.map fst ctx.para_stmts) from_para to_para with
      | None -> OFall
      | Some range ->
          List.fold_left
            (fun acc nm ->
              let up = upper nm in
              if List.mem up visited then outcome_combine acc OFall
              else
                (match List.assoc_opt up ctx.para_stmts with
                 | Some ss -> outcome_combine acc (seq_outcome_of ctx (up :: visited) ss)
                 | None -> outcome_combine acc OFall))
            OFall range)
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      let base = many at_end in
      List.fold_left (fun acc (_, ss) -> branch_outcome acc (many ss)) base when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
      branch_outcome (many ss) (many at_end)
  | _ -> OFall

let stmts_contain_halt (ss : statement node list) : bool =
  let rec go_stmts ss = List.exists (fun (n : statement node) -> go n.node) ss
  and go_perform (p : perform_stmt) =
    match p with
    | PerformTimes r -> go_stmts r.body
    | PerformVarying r -> go_stmts r.body
    | PerformUntil r -> go_stmts r.body
    | PerformTestAfter inner -> go_perform inner
    | PerformVaryingMap r -> go_stmts r.body
    | PerformParagraph _ | PerformThru _ -> false
  and go (s : statement) =
    match s with
    | AcceptStmt | GobackStmt _ -> true
    | IfStmt r ->
        go_stmts r.then_stmts
        || (match r.else_stmts with Some es -> go_stmts es | None -> false)
    | EvaluateStmt r ->
        List.exists (fun (_, ss) -> go_stmts ss) r.when_clauses
        || (match r.when_other with Some o -> go_stmts o | None -> false)
    | EvaluateMatchingStmt r ->
        List.exists (fun (a : when_constr_arm) -> go_stmts a.arm_stmts) r.arms
        || (match r.when_other with Some o -> go_stmts o | None -> false)
    | PerformStmt p -> go_perform p
    | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
        go_stmts at_end
        || List.exists (fun (_, ss) -> go_stmts ss) when_clauses
    | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
        go_stmts at_end || go_stmts ss
    | _ -> false
  in
  go_stmts ss


(* The entry point falls through paragraph boundaries up to the
   first unconditional exit. A PERFORMed paragraph returns instead. *)
let rec entry_stmts = function
  | [] -> []
  | p :: rest ->
      let ss = paragraph_stmts p in
      if terminating_stmts ss then ss else ss @ entry_stmts rest

let perform_targets_with (expand_thru : string -> string -> string list)
    (ss : statement node list) : string list =
  let acc = ref [] in
  let rec scan_stmts (ss : statement node list) =
    List.iter
      (fun (n : statement node) ->
        match n.node with
        | PerformStmt (PerformParagraph nm) -> acc := upper nm :: !acc
        | PerformStmt (PerformThru r) ->
            acc := expand_thru r.from_para r.to_para @ !acc
        | PerformStmt (PerformTestAfter inner) -> scan_perform inner
        | PerformStmt (PerformVarying r) -> scan_stmts r.body
        | PerformStmt (PerformUntil r) -> scan_stmts r.body
        | PerformStmt (PerformTimes r) -> scan_stmts r.body
        | PerformStmt (PerformVaryingMap r) -> scan_stmts r.body
        | IfStmt r ->
            scan_stmts r.then_stmts;
            (match r.else_stmts with Some e -> scan_stmts e | None -> ())
        | EvaluateStmt r ->
            List.iter (fun (_, ss) -> scan_stmts ss) r.when_clauses;
            (match r.when_other with Some o -> scan_stmts o | None -> ())
        | EvaluateMatchingStmt r ->
            List.iter (fun a -> scan_stmts a.arm_stmts) r.arms;
            (match r.when_other with Some o -> scan_stmts o | None -> ())
        | SearchStmt (SearchBasic r) ->
            scan_stmts r.at_end;
            List.iter (fun (_, b) -> scan_stmts b) r.when_clauses
        | SearchStmt (SearchAll r) -> scan_stmts r.at_end; scan_stmts (snd r.when_clause)
        | AddStmt r -> Option.iter scan_stmts r.on_size_error; Option.iter scan_stmts r.not_on_size_error
        | SubtractStmt r -> Option.iter scan_stmts r.on_size_error; Option.iter scan_stmts r.not_on_size_error
        | ComputeStmt r -> Option.iter scan_stmts r.on_size_error; Option.iter scan_stmts r.not_on_size_error
        | _ -> ())
      ss
  and scan_perform (pp : perform_stmt) =
    match pp with
    | PerformParagraph nm -> acc := upper nm :: !acc
    | PerformTestAfter inner -> scan_perform inner
    | PerformVarying r -> scan_stmts r.body
    | PerformUntil r -> scan_stmts r.body
    | PerformTimes r -> scan_stmts r.body
    | PerformVaryingMap r -> scan_stmts r.body
    | _ -> ()
  in
  scan_stmts ss;
  !acc

(* Ordered variant: a PERFORM THRU range contributes every paragraph
   in the range, not just its endpoints, so reads/writes/halts of
   intermediate paragraphs reach the caller's analyses. *)
let perform_targets_in (para_order : string list) (ss : statement node list)
    : string list =
  perform_targets_with
    (fun a b ->
      match thru_range_opt para_order a b with
      | Some range -> List.map upper range
      | None -> [ upper a; upper b ])
    ss


(* ------------------------------------------------------------------ *)
(* Conservative read-set walker (liveness for join reduction). Any    *)
(* identifier read anywhere in a statement is collected; missing a    *)
(* read would be unsound, so the walker errs wide.                    *)
(* ------------------------------------------------------------------ *)

let rec operand_reads (op : operand) : string list =
  match op with
  | OpIdentifier id -> [ upper id ]
  | OpQualified (f, _) -> [ upper f ]
  | OpQualifiedMulti (f, _) -> [ upper f ]
  | OpArrayAccess (n, idxs) -> upper n :: List.concat_map operand_reads idxs
  | OpQualifiedArray (f, _, idxs) -> upper f :: List.concat_map operand_reads idxs
  | OpFunctionCall (_, args) -> List.concat_map operand_reads args
  | OpLiteral _ | OpInteger _ | OpDecimal _ | OpBool _ -> []

let rec arith_reads (ae : arithmetic_expr node) : string list =
  match ae.node with
  | AEOperand op -> operand_reads op
  | AEBinary (l, _, r) -> arith_reads l @ arith_reads r
  | AELengthOf id -> [ upper id ]

let rec cond_reads (cond_names : (string * (string * string) list) list)
    (c : condition node) : string list =
  match c.node with
  | CondTrue | CondFalse -> []
  | CondNot c1 -> cond_reads cond_names c1
  | CondAnd (a, b) | CondOr (a, b) ->
      cond_reads cond_names a @ cond_reads cond_names b
  | CondCompare (l, _, r) -> arith_reads l @ arith_reads r
  | CondIdentifier (cn, field) -> (
      if field <> "" then [ upper field ]
      else
        (* Bare 88-level condition: the read is of the owning field(s),
           resolved through the condition-name table. *)
        List.filter_map
          (fun (k, cns) ->
            if List.exists (fun (n, _) -> same_name n cn) cns then Some k
            else None)
          cond_names)
  | CondQualified (_, field, _) -> [ upper field ]
  | CondContains (a, b) -> [ upper a; upper b ]
  | CondContainsOp (a, op) -> upper a :: operand_reads op
  | CondIn (op, a) -> upper a :: operand_reads op

let rec assert_type_reads (a : assert_type) : string list =
  match a with
  | AssertWithReason (inner, _) -> assert_type_reads inner
  | AssertOutputHasValue (_, id) | AssertOutputAtScriptHash (_, id)
  | AssertOutputHasDatum (_, id) | AssertOutputMatches (_, id)
  | AssertMintedValue id | AssertTxInputAtScriptHash id -> [ upper id ]
  | AssertOutputDatumConstr (_, _, ops) -> List.concat_map operand_reads ops
  | AssertOutputDatumFrom (_, src, repls) ->
      upper src :: List.concat_map (fun r -> operand_reads r.replace_value) repls
  | AssertContinuingOutput (_, id, clauses) ->
      upper id
      :: List.concat_map
           (fun c ->
             match c with
             | ContinuingCount op -> operand_reads op
             | ContinuingDatumConstr (_, ops) -> List.concat_map operand_reads ops
             | ContinuingDatumFrom (src, repls) ->
                 upper src
                 :: List.concat_map (fun r -> operand_reads r.replace_value) repls
             | ContinuingValue (p, nm, v) ->
                 operand_reads p @ operand_reads nm @ operand_reads v)
           clauses

let rec stmts_reads
    (cond_names : (string * (string * string) list) list)
    (ss : statement node list) : string list =
  List.concat_map
    (fun (n : statement node) -> stmt_reads cond_names n.node)
    ss

and stmt_reads (cond_names : (string * (string * string) list) list)
    (s : statement) : string list =
  match s with
  | GobackStmt (Some op) -> operand_reads op
  | MoveStmt (src, ((OpArrayAccess _ | OpQualifiedArray _) as dst)) ->
      (* An element update reads the index and preserves the other cells. *)
      operand_reads src.node @ operand_reads dst
  | MoveStmt (src, _) -> operand_reads src.node
  | MoveDisclosureStmt (src, _) -> operand_reads src.node
  | AddStmt r -> operand_reads r.source.node @ operand_reads r.dest
  | SubtractStmt r -> operand_reads r.source.node @ operand_reads r.dest
  | ComputeStmt r ->
      arith_reads r.expr @ upper r.dest :: List.map upper r.extra_dests
  | IfStmt r ->
      cond_reads cond_names r.condition @ stmts_reads cond_names r.then_stmts
      @ (match r.else_stmts with Some e -> stmts_reads cond_names e | None -> [])
  | EvaluateStmt r ->
      upper r.expr
      :: List.concat_map
           (fun (vc, ss) ->
             (match vc.node with
              | ValueCond op -> operand_reads op
              | RangeCond (lo, hi) -> operand_reads lo @ operand_reads hi
              | Condition c -> cond_reads cond_names c)
             @ stmts_reads cond_names ss)
           r.when_clauses
      @ (match r.when_other with Some o -> stmts_reads cond_names o | None -> [])
  | EvaluateMatchingStmt r ->
      upper r.scrutinee
      :: List.concat_map (fun a -> stmts_reads cond_names a.arm_stmts) r.arms
      @ (match r.when_other with Some o -> stmts_reads cond_names o | None -> [])
  | PerformStmt p -> perform_reads cond_names p
  | CallStmt c ->
      let args = List.concat_map operand_reads c.using_params in
      (match c.call_target with CallIdentifier n -> upper n :: args | CallLiteral _ -> args)
  | SetStmt (SetIndex (n, op)) -> upper n :: operand_reads op
  | SetStmt (SetCondition (n, _)) ->
      upper n
      :: List.filter_map
           (fun (field, names) ->
             if List.exists (fun (cn, _) -> same_name cn n) names then Some field else None)
           cond_names
  | ValidateStmt (ValidateSignature id) -> [ upper id ]
  | ValidateStmt (ValidateTimeAfter id) -> [ upper id ]
  | ValidateStmt (ValidateTimeBefore id) -> [ upper id ]
  | ValidateStmt (ValidateRangeEndAfter id) -> [ upper id ]
  | ValidateStmt (ValidateSignatureThreshold r) ->
      List.map upper r.threshold_signers
      @ (match r.threshold_present_flags with
         | Some flags -> List.map upper flags
         | None -> [])
      @ operand_reads r.threshold_at_least
  | AssertStmt a -> assert_type_reads a
  | InspectStmt { target; tallying = _; for_what } ->
      upper target
      :: (match for_what with
          | InspectIdentifier id | InspectAnyAsset id | InspectAll id -> [ upper id ])
  | InspectReplacingStmt { target; search; replacement; _ } ->
      upper target :: operand_reads search @ operand_reads replacement
  | StringStmt r ->
      List.concat_map
        (fun (src, delim) ->
          operand_reads src
          @ (match delim with
             | Some (DelimitedBy d) -> operand_reads d
             | Some DelimitedSize | None -> []))
        r.sources
      @ [ upper r.target ]
      @ (match r.string_pointer with Some p -> [ upper p ] | None -> [])
  | UnstringStmt r ->
      operand_reads r.source
      @ List.concat_map operand_reads r.delimiters
      @ (match r.unstring_pointer with Some p -> [ upper p ] | None -> [])
      @ (match r.tallying with Some t -> [ upper t ] | None -> [])
  | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses }) ->
      upper table_name
      :: (match varying with Some v -> [ upper v ] | None -> [])
      @ stmts_reads cond_names at_end
      @ List.concat_map (fun (c, ss) -> cond_reads cond_names c @ stmts_reads cond_names ss) when_clauses
  | SearchStmt (SearchAll { table_name; at_end; when_clause = (c, ss); _ }) ->
      upper table_name :: cond_reads cond_names c @ stmts_reads cond_names ss @ stmts_reads cond_names at_end
  | _ -> []

and perform_reads (cond_names : (string * (string * string) list) list)
    (p : perform_stmt) : string list =
  match p with
  | PerformParagraph _ | PerformThru _ -> []
  | PerformVarying r ->
      upper r.varying :: operand_reads r.from.node @ operand_reads r.by.node
      @ cond_reads cond_names r.until @ stmts_reads cond_names r.body
  | PerformUntil r -> cond_reads cond_names r.until @ stmts_reads cond_names r.body
  | PerformTimes r -> operand_reads r.count.node @ stmts_reads cond_names r.body
  | PerformTestAfter inner -> perform_reads cond_names inner
  | PerformVaryingMap r ->
      upper r.map_name :: upper r.key_var :: upper r.value_var
      :: stmts_reads cond_names r.body

let build_ctx (prog : program) (source_path : string) : ctx =
  (* The selected reference inputs have their own 01 records.
     Determine positional ScriptContext roles from the remaining records. *)
  let reference_input_names =
    List.filter_map
      (function SelectReferenceInput (n, _, _) -> Some n | _ -> None)
      prog.environment.node.reference_inputs
  in
  let pieces =
    Linkage_role.of_records ~skip:reference_input_names
      prog.data.node.linkage_records
  in
  (* ---- Typed OCCURS refusal (lane 52) ----
     A static OCCURS item whose element kind the datum boundary
     cannot check is refused at compile time, located at the
     declaration: emitting a gate the reader cannot satisfy would
     compile an always-reject program. That is USAGE
     POSIX-TIME-RANGE (an interval element has no boundary check and
     an indexed read would fault). The scan covers exactly the
     items the boundary checks: the TX-INFO typed direct children
     in the sixteen ledger fields (always lowered), and — only on
     tagged records — the ScriptInfo datum subtree the walker
     visits. An untagged record's interior is opaque and never
     refused. *)
  let refuse_unsupported_occurs () =
    let refuse_self (d : data_description) loc =
      match d.occurs, d.declared_type with
      | Some _, Some DtPosixTimeRange when d.field_index = None ->
          Cabol_cps.Transform_error.raise_located (Some loc)
            (Printf.sprintf
               "OCCURS item %s declares USAGE POSIX-TIME-RANGE: an \
                interval table has no datum-boundary check and an \
                indexed read would fault; remove OCCURS or change \
                the usage."
               d.name)
      | _ -> ()
    in
    let records = prog.data.node.linkage_records in
    (* TX-INFO: direct children at implicit positions inside the
       sixteen fields, or named by an in-range FIELD-INDEX. FILLER
       occupies a position; a REDEFINES overlay occupies none. *)
    (match pieces.txinfo with
     | None -> ()
     | Some name -> (
         match Linkage_role.find_group name records with
         | None -> ()
         | Some (_, _, entries) ->
             let field_count = Cabol_common.Plutus_v3.TxInfo.treasury_donation + 1 in
             let rec go pos = function
               | [] -> ()
               | (e : data_entry node) :: rest -> (
                   match e.node with
                   | ConditionName _ -> go pos rest
                   | DataDescription d ->
                       if d.redefines <> None then go pos rest
                       else begin
                         let idx = Option.value d.field_index ~default:pos in
                         if
                           idx >= 0 && idx < field_count
                           && not (is_filler d.name)
                         then refuse_self d e.loc;
                         go (pos + 1) rest
                       end)
             in
             go 0 entries));
    (* ScriptInfo datum boundary: exists only on tagged records. *)
    if Linkage_role.si_tagged records pieces then
      match Linkage_role.script_info_desc records pieces with
      | None -> ()
      | Some si ->
          let rec refuse_nodes ~nested (entries : data_entry node list) =
            List.iter
              (fun (e : data_entry node) ->
                match e.node with
                | ConditionName _ -> ()
                | DataDescription d when is_filler d.name -> ()
                | DataDescription d when d.redefines <> None && nested -> ()
                | DataDescription d ->
                    refuse_self d e.loc;
                    if nested || d.tag <> None then
                      refuse_nodes ~nested:true d.subordinates)
              entries
          in
          refuse_nodes ~nested:false si.subordinates
  in
  refuse_unsupported_occurs ();
  let rec indexes entries =
    List.concat_map (fun (e : data_entry node) ->
      match e.node with
      | ConditionName _ -> []
      | DataDescription d ->
          let children = indexes d.subordinates in
          match d.occurs with
          | Some (_, Some idx) -> (upper d.name, upper idx, e.loc) :: children
          | _ -> children) entries
  in
  let index_decls =
    indexes prog.data.node.working_storage
    @ List.concat_map (fun (_, _, es) -> indexes es) prog.data.node.linkage_records
  in
  let table_indexes = List.map (fun (t, i, _) -> (t, i)) index_decls in
  (* ---- WORKING-STORAGE flattening ---- *)
  let ws_ref : ws_leaf list ref = ref [] in
  let alias_ref : (string * (int * IR.ty * IR.ty * int * Ast.loc * (int * int * int))) list ref = ref [] in
  let has_fixed_occurs (d : data_description) =
    d.occurs <> None && not d.occurs_dynamic
  in
  (* Display width of an elementary item (digits or bytes). *)
  let pic_len_of_desc (d : data_description) : int =
    (* Canonical display length ([Redefines_utils.pic_length]): the
       local [parse_pic] copy ignored B/0/comma/slash/-/+ positions
       and treated [$] as a digit, so REDEFINES offsets for edited
       PICs drifted by one per ignored symbol. *)
    match d.picture with
    | None -> 1
    | Some p -> Cabol_cps.Redefines_utils.pic_length p
  in
  let rec find_ws_desc (name : string) (entries : data_entry node list) :
      data_description option =
    List.find_map
      (fun e ->
        match e.node with
        | ConditionName _ -> None
        | DataDescription d ->
            if same_name d.name name then Some d
            else find_ws_desc name d.subordinates)
      entries
  in
  (* Mirror of Source_strings.ws_desc_binds_integer: a PIC-less item
     with an integer VALUE is a known-integer slot (lane 31 R2), so
     its storage is TInt rather than opaque Data. *)
  let binds_integer_value (d : data_description) : bool =
    match d.value with
    | Some (OpLiteral _) -> false
    | Some (OpIdentifier id) ->
        not (List.mem (upper id) [ "LOW-VALUE"; "LOW-VALUES" ])
    | Some _ -> true
    | None -> (
        match d.usage with
        | Some (Binary | Data) -> false
        | _ -> (
            match d.picture with
            | Some p ->
                let pi = parse_pic p in
                pi.pic_num <> None && pi.pic_alpha = None
            | None -> false))
  in
  (* Working storage holds integer arithmetic results. Timestamp is a
     wire type, while arithmetic and literal initialization yield TInt. *)
  let storage_ty d =
    (* WORKING-STORAGE is never datum-checked: OCCURS elements keep
       the legacy PIC rule. *)
    match ty_of_desc_l true d with
    | IR.TPosixTime, scale -> IR.TInt, scale
    | IR.TOpaqueData, _
      when binds_integer_value d ->
        (IR.TInt, 0)
    | other -> other
  in
  let rec walk_ws (path : string list) (entries : data_entry node list) =
    List.iter
      (fun (e : data_entry node) ->
        match e.node with
        | ConditionName _ -> ()
        | DataDescription d ->
            if is_filler d.name then ()
            else if d.redefines <> None then begin
              (* Left-anchored overlay (DEF-B-03): the alias window is
                 (offset, length) in display positions over the
                 ultimate base leaf. A group REDEFINES also registers
                 its elementary subordinates at cumulative offsets so
                 bare reads/writes of YEAR/MONTH/... resolve. *)
              let resolve_target loc tgt =
                match find_ws_opt tgt with
                | Some leaf ->
                    let len =
                      match
                        find_ws_desc tgt prog.data.node.working_storage
                      with
                      | Some td -> pic_len_of_desc td
                      | None -> 1
                    in
                    (leaf.widx, leaf.wty, 0, len, len)
                | None -> (
                    match
                      List.find_opt
                        (fun (n, _) -> String.equal n (upper tgt))
                        !alias_ref
                    with
                    | Some (_, (idx, bty, _, _, _, (off, len, blen))) ->
                        (idx, bty, off, len, blen)
                    | None ->
                        fallback loc
                          (Printf.sprintf
                             "WORKING-STORAGE REDEFINES of unknown %s" tgt))
              in
              let register_alias name loc desc idx bty window =
                if
                  List.exists
                    (fun (n, _) -> String.equal n (upper name))
                    !alias_ref
                then ()
                else begin
                  let aty, asc = storage_ty desc in
                  alias_ref :=
                    (upper name, (idx, bty, aty, asc, loc, window))
                    :: !alias_ref
                end
              in
              let rec group_len (entries : data_entry node list) : int =
                List.fold_left
                  (fun acc e ->
                    match e.node with
                    | ConditionName _ -> acc
                    | DataDescription s ->
                        if s.redefines <> None then acc
                        else if s.picture <> None || s.subordinates = [] then
                          acc + pic_len_of_desc s
                        else acc + group_len s.subordinates)
                  0 entries
              in
              let rec walk_group idx bty off blen
                  (entries : data_entry node list) (rel : int) : int =
                List.fold_left
                  (fun rel (e : data_entry node) ->
                    match e.node with
                    | ConditionName _ -> rel
                    | DataDescription s ->
                        if is_filler s.name then rel + group_len [ e ]
                        else if s.redefines <> None then begin
                          let (sidx, sbty, soff, _, sblen) =
                            resolve_target e.loc (Option.get s.redefines)
                          in
                          (match s.picture with
                          | Some _ ->
                              register_alias s.name e.loc s sidx sbty
                                (soff, pic_len_of_desc s, sblen);
                              rel
                          | None ->
                              ignore
                                (walk_group sidx sbty soff sblen
                                   s.subordinates 0);
                              rel)
                        end
                        else if s.picture <> None || s.subordinates = [] then begin
                          register_alias s.name e.loc s idx bty
                            (off + rel, pic_len_of_desc s, blen);
                          rel + pic_len_of_desc s
                        end
                        else walk_group idx bty off blen s.subordinates rel)
                  rel entries
              in
              let (idx, bty, off, _, blen) =
                resolve_target e.loc (Option.get d.redefines)
              in
              (match d.picture with
              | Some _ ->
                  register_alias d.name e.loc d idx bty
                    (off, pic_len_of_desc d, blen)
              | None ->
                  register_alias d.name e.loc d idx bty
                    (off, group_len d.subordinates, blen);
                  ignore (walk_group idx bty off blen d.subordinates 0))
            end
            else if has_fixed_occurs d then begin
              let (n, _) = Option.get d.occurs in
              if d.subordinates <> [] && d.picture = None && d.usage <> Some Data then
                if n < 0 || n > 256 then
                  fallback e.loc
                    (Printf.sprintf "fixed OCCURS %d WORKING-STORAGE item %s exceeds the static bound" n d.name)
                else
                  (* Group OCCURS: one fixed array per leaf child (the
                     Struct-of-Arrays view), so a reference such as
                     [WS-R-VAL (WS-K)] lowers through the same 1-based
                     list machinery as a leaf OCCURS array. Nested
                     OCCURS inside the group stays refused. An
                     elementary REDEFINES of an earlier leaf of the
                     same group registers as an alias of that leaf's
                     column (the scalar-alias window over one
                     element); every other REDEFINES shape is refused
                     below. *)
                  let group_names : string list ref = ref [] in
                  (* (name, ws index, column type, picture length) per
                     leaf already registered in this group. *)
                  let group_leaves :
                      (string * int * IR.ty * int) list ref = ref [] in
                  let rec register_leaves (path : string list) (entries : data_entry node list) =
                    List.iter
                      (fun (se : data_entry node) ->
                        match se.node with
                        | ConditionName _ -> ()
                        | DataDescription s ->
                            if is_filler s.name then ()
                            else if s.redefines <> None then begin
                              let refuse () =
                                fallback se.loc
                                  (Printf.sprintf
                                     "REDEFINES %s inside fixed OCCURS %d WORKING-STORAGE group %s target"
                                     s.name n d.name)
                              in
                              match s.redefines, s.picture, s.subordinates, s.occurs,
                                    s.occurs_dynamic
                              with
                              | Some tgt, Some _, [], None, false ->
                                  if
                                    List.exists (same_name s.name)
                                      !group_names
                                    || List.exists
                                         (fun (an, _) ->
                                           String.equal an (upper s.name))
                                         !alias_ref
                                  then refuse ()
                                  else
                                    (match
                                       List.find_opt
                                         (fun (ln, _, _, _) ->
                                           same_name ln tgt)
                                         !group_leaves
                                     with
                                     | None -> refuse ()
                                     | Some (_, tidx, lty, tlen) ->
                                         let alen = pic_len_of_desc s in
                                         if alen < 1 || alen > tlen then
                                           refuse ()
                                         else begin
                                           let aty, asc =
                                             storage_ty s
                                           in
                                           alias_ref :=
                                             ( upper s.name,
                                               ( tidx,
                                                 lty,
                                                 aty,
                                                 asc,
                                                 se.loc,
                                                 (0, alen, tlen) ) )
                                             :: !alias_ref;
                                           group_names :=
                                             s.name :: !group_names
                                         end)
                              | _ -> refuse ()
                            end
                            else if has_fixed_occurs s || s.occurs_dynamic then
                              fallback se.loc
                                (Printf.sprintf
                                   "nested OCCURS on %s inside fixed OCCURS %d WORKING-STORAGE group %s"
                                   s.name n d.name)
                            else if s.subordinates <> [] && s.picture = None
                                    && s.usage <> Some Data then
                              register_leaves (path @ [ s.name ]) s.subordinates
                            else if List.exists (same_name s.name) !group_names then
                              fallback se.loc
                                (Printf.sprintf
                                   "duplicate WORKING-STORAGE name %s inside fixed OCCURS %d group %s"
                                   s.name n d.name)
                            else begin
                              let ty, sc = storage_ty s in
                              let lty =
                                match ty with
                                | IR.TList _ as t -> t
                                | t -> IR.TList t
                              in
                              group_names := s.name :: !group_names;
                              let idx = List.length !ws_ref in
                              group_leaves :=
                                (s.name, idx, lty, pic_len_of_desc s)
                                :: !group_leaves;
                              ws_ref :=
                                !ws_ref
                                @ [ { wname = s.name; widx = idx; wty = lty;
                                      wscale = sc; woccurs = Some n;
                                      wloc = se.loc; wpath = path } ]
                            end)
                      entries
                  in
                  register_leaves (path @ [ d.name ]) d.subordinates
              else if n < 0 || n > 256 then
                fallback e.loc
                  (Printf.sprintf "fixed OCCURS %d WORKING-STORAGE item %s exceeds the static bound" n d.name)
              else begin
                let ty, sc = storage_ty d in
                let idx = List.length !ws_ref in
                ws_ref := !ws_ref @ [ { wname = d.name; widx = idx; wty = ty; wscale = sc; woccurs = Some n; wloc = e.loc; wpath = path } ]
              end
            end
            else if List.exists (fun e -> match e.node with DataDescription _ -> true | ConditionName _ -> false) d.subordinates && not d.occurs_dynamic
                    && d.picture = None && d.usage <> Some Data then
              walk_ws (path @ [ d.name ]) d.subordinates
            else begin
              let ty, sc = storage_ty d in
              let idx = List.length !ws_ref in
              ws_ref := !ws_ref @ [ { wname = d.name; widx = idx; wty = ty; wscale = sc; woccurs = None; wloc = e.loc; wpath = path } ]
            end)
      entries
  and find_ws_opt name =
    List.find_opt (fun l -> same_name l.wname name) !ws_ref
  in
  walk_ws [] prog.data.node.working_storage;
  let cond_names =
    let acc = collect_cond_names ~ws:!ws_ref prog.data.node.working_storage [] in
    List.fold_left
      (fun acc (_, _, entries) -> collect_cond_names entries acc)
      acc prog.data.node.linkage_records
  in
  (* ---- BLS-typed WORKING-STORAGE promotion ----
     Legacy CPS storage is untyped: a PIC byte-string carrier can hold
     a BLS12-381 builtin result (G1/G2 point or Miller-loop result)
     verbatim and read it back where a BLS operand is expected. The
     Cardano IR storage leaf is typed, so a byte-string leaf whose
     every write provably stores the same BLS result type is promoted
     to that BLS type. Leaves with any other or conflicting write keep
     their declared type (the existing MOVE refusal then applies). *)
  let bls_result_ty (fname : string) : IR.ty option =
    let norm =
      String.map (fun c -> if c = '-' then '_' else c) (upper fname)
    in
    match norm with
    | "BLS12_381_G1_ADD" | "BLS12_381_G1_SCALARMUL" | "BLS12_381_G1_NEG"
    | "BLS12_381_G1_UNCOMPRESS" | "BLS12_381_G1_HASH_TO_GROUP"
    | "BLS12_381_G1_HASHTOGROUP" -> Some IR.TBlsG1
    | "BLS12_381_G2_ADD" | "BLS12_381_G2_SCALARMUL" | "BLS12_381_G2_NEG"
    | "BLS12_381_G2_UNCOMPRESS" | "BLS12_381_G2_HASH_TO_GROUP"
    | "BLS12_381_G2_HASHTOGROUP" -> Some IR.TBlsG2
    | "BLS12_381_MILLERLOOP" | "BLS12_381_MULMLRESULT" ->
        Some IR.TBlsMlResult
    | _ -> None
  in
  let dest_leaf_name = function
    | OpIdentifier n -> Some (upper n)
    | OpQualified (f, _) -> Some (upper f)
    | OpQualifiedMulti (f, _) -> Some (upper f)
    | _ -> None
  in
  let operand_bls_ty inferred (op : operand) : IR.ty option =
    match op with
    | OpFunctionCall (f, _) -> bls_result_ty f
    | OpIdentifier n -> List.assoc_opt (upper n) inferred
    | OpQualified (f, _) -> List.assoc_opt (upper f) inferred
    | OpQualifiedMulti (f, _) -> List.assoc_opt (upper f) inferred
    | _ -> None
  in
  (* Every statement write to a named leaf, classified by the BLS
     result type it provably stores ([None] = any other write). *)
  let collect_writes (inferred : (string * IR.ty) list) =
    let add acc name ty =
      match name with Some n -> (n, ty) :: acc | None -> acc
    in
    let rec stmts acc ss = List.fold_left stmt acc ss
    and stmt acc (s : statement node) =
      match s.node with
      | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
          add acc (dest_leaf_name dest) (operand_bls_ty inferred src.node)
      | ComputeStmt r ->
          let ty =
            match r.expr.node with
            | AEOperand op -> operand_bls_ty inferred op
            | _ -> None
          in
          add acc (Some (upper r.dest)) ty
          |> fun a -> List.fold_left (fun a d -> add a (Some (upper d)) ty) a r.extra_dests
      | AddStmt r -> add acc (dest_leaf_name r.dest) None
      | SubtractStmt r -> add acc (dest_leaf_name r.dest) None
      | CallStmt c -> (
          match c.returning, c.call_target with
          | Some d, CallLiteral nm -> add acc (Some (upper d)) (bls_result_ty nm)
          | _ -> acc)
      | IfStmt r ->
          acc |> fun a -> stmts a r.then_stmts
          |> fun a -> (match r.else_stmts with Some e -> stmts a e | None -> a)
      | EvaluateStmt r ->
          acc |> fun a -> List.fold_left (fun a (_, ss') -> stmts a ss') a r.when_clauses
          |> fun a -> (match r.when_other with Some o -> stmts a o | None -> a)
      | EvaluateMatchingStmt r ->
          acc |> fun a -> List.fold_left (fun a arm -> stmts a arm.arm_stmts) a r.arms
          |> fun a -> (match r.when_other with Some o -> stmts a o | None -> a)
      | PerformStmt p -> perform acc p
      | _ -> acc
    and perform acc = function
      | PerformVarying r -> stmts acc r.body
      | PerformUntil r -> stmts acc r.body
      | PerformTimes r -> stmts acc r.body
      | PerformTestAfter inner -> perform acc inner
      | PerformVaryingMap r -> stmts acc r.body
      | PerformParagraph _ | PerformThru _ -> acc
    in
    stmts [] (List.concat_map paragraph_stmts prog.procedure.node.paragraphs)
  in
  (* Copies between carriers propagate the BLS type; iterate to a
     fixpoint over the (bounded) write set. *)
  let rec infer_fixpoint inferred fuel =
    let writes = collect_writes inferred in
    let inferred' =
      List.fold_left
        (fun acc (nm, ty) ->
          match ty with
          | Some t when not (List.mem_assoc nm acc) -> (nm, t) :: acc
          | _ -> acc)
        inferred writes
    in
    if fuel <= 0 || List.length inferred' = List.length inferred then inferred
    else infer_fixpoint inferred' (fuel - 1)
  in
  let inferred =
    infer_fixpoint [] (List.length (collect_writes []) + 1)
  in
  let final_writes = collect_writes inferred in
  let rec desc_has_value nm (entries : data_entry node list) =
    List.exists
      (fun (e : data_entry node) ->
        match e.node with
        | DataDescription d ->
            (same_name d.name nm && d.value <> None)
            || desc_has_value nm d.subordinates
        | ConditionName _ -> false)
      entries
  in
  let promoted_ws =
    List.map
      (fun leaf ->
        let nm = upper leaf.wname in
        match List.assoc_opt nm inferred, leaf.wty with
        | Some bty, (IR.TBytes | IR.THash28 | IR.THash32 | IR.TAssetName | IR.TOpaqueData)
          when leaf.woccurs = None
               && not (desc_has_value leaf.wname prog.data.node.working_storage)
               && not
                    (List.exists
                       (fun (n, t) -> String.equal n nm && t = None)
                       final_writes)
               && List.for_all
                    (fun t -> IR.equal_ty t bty)
                    (List.filter_map
                       (fun (n, t) -> if String.equal n nm then t else None)
                       final_writes) ->
            { leaf with wty = bty }
        | _ -> leaf)
      !ws_ref
  in
  (* A typed accumulator may need a placeholder before its first
     assignment. Never expose that placeholder to user code: a PIC
     initializer is not a point or a pairing. Require a defining write
     on every path to each read, including through paragraph calls. *)
  let carriers = List.filter_map (fun l -> match l.wty with
    | IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult -> Some (upper l.wname)
    | _ -> None) promoted_ws in
  if carriers <> [] then begin
    let paragraphs = prog.procedure.node.paragraphs in
    let rec seq stack assigned ss = List.fold_left (stmt stack) assigned ss
    and stmt stack assigned (s : statement node) =
      let check reads =
        List.iter (fun n ->
          if List.mem n carriers && not (List.mem n assigned) then
            fallback s.loc ("BLS storage may be read before assignment: " ^ n)) reads
      in
      let branch = seq stack assigned in
      let join paths =
        List.fold_left (fun acc path -> List.filter (fun n -> List.mem n path) acc)
          carriers paths
      in
      match s.node with
      | IfStmt r ->
          check (cond_reads cond_names r.condition);
          join [branch r.then_stmts; branch (Option.value r.else_stmts ~default:[])]
      | EvaluateStmt r ->
          check (stmt_reads cond_names (EvaluateStmt { r with
            when_clauses = List.map (fun (c, _) -> c, []) r.when_clauses;
            when_other = None }));
          join (branch (Option.value r.when_other ~default:[]) ::
                List.map (fun (_, body) -> branch body) r.when_clauses)
      | EvaluateMatchingStmt r ->
          check [upper r.scrutinee];
          join (branch (Option.value r.when_other ~default:[]) ::
                List.map (fun a -> branch a.arm_stmts) r.arms)
      | PerformStmt (PerformParagraph name) ->
          let n = upper name in
          if List.mem n stack then fallback s.loc "recursive PERFORM with BLS storage";
          (match List.find_opt (fun p -> same_name p.node.name name) paragraphs with
           | Some p -> seq (n :: stack) assigned (paragraph_stmts p)
           | None -> assigned)
      | PerformStmt (PerformTestAfter inner) -> stmt stack assigned { s with node = PerformStmt inner }
      | PerformStmt p ->
          let loop header body = check (perform_reads cond_names header); ignore (branch body); assigned in
          (match p with
           | PerformUntil r -> loop (PerformUntil { r with body = [] }) r.body
           | PerformTimes r -> loop (PerformTimes { r with body = [] }) r.body
           | PerformVarying r -> loop (PerformVarying { r with body = [] }) r.body
           | PerformVaryingMap r -> loop (PerformVaryingMap { r with body = [] }) r.body
           | _ -> fallback s.loc "unsupported PERFORM with BLS storage")
      | _ ->
          check (match s.node with ComputeStmt r -> arith_reads r.expr | _ -> stmt_reads cond_names s.node);
          let writes = stmt_writes table_indexes cond_names s.node in
          List.filter (fun n -> List.mem n assigned || List.mem n writes) carriers
    in
    ignore (seq [] [] (entry_stmts paragraphs))
  end;
  (* REDEFINES aliases share the promoted base leaf's type. *)
  alias_ref :=
    List.map
      (fun (n, (idx, _, aty, asc, loc, win)) ->
        (n, (idx, (List.nth promoted_ws idx).wty, aty, asc, loc, win)))
      !alias_ref;
  (* Append the index slots after promotion so REDEFINES offsets are
     unchanged. Flow joins and paragraph calls can then use the same
     read/write analysis for index items and ordinary scalar storage. *)
  let ws =
    List.fold_left (fun leaves (_, idx, loc) ->
      if List.exists (fun l -> same_name l.wname idx) leaves then leaves
      else leaves @ [{wname = idx; widx = List.length leaves; wloc = loc; wpath = [];
                      wty = IR.TInt; wscale = 0; woccurs = None}])
      promoted_ws index_decls
  in
  (* A straight-line initializer in any paragraph can introduce
     storage without a DATA DIVISION item. Such storage is visible to
     PERFORMed paragraphs. Include it before solving the call graph,
     otherwise a later write is lost at the first loop or call join.
     Only allocate a slot when the first write fixes its native type.
     Scope and reads before introduction are checked by Source_flow. *)
  let ws =
    let declared name =
      corr_find_desc prog.data.node.working_storage name <> None
      || List.exists (fun (_, _, es) -> corr_find_desc es name <> None)
           prog.data.node.linkage_records
      || List.exists (fun (n, _) -> same_name n name) prog.script_parameters
    in
    let add (leaves, seen) (s : statement node) =
      let writes = stmt_writes table_indexes cond_names s.node in
      let init = match s.node with
        | ComputeStmt {expr = {node = AEOperand op; _}; dest; extra_dests;
                       on_size_error = None; not_on_size_error = None; _} ->
            Some (op, dest :: extra_dests)
        | MoveStmt (op, OpIdentifier dest) -> Some (op.node, [dest])
        | _ -> None
      in
      let leaves = match init with
        | Some ((OpInteger _ | OpDecimal _ | OpLiteral _ | OpBool _) as op, names) ->
            let wty, wscale = match op with
              | OpDecimal (_, scale) -> IR.TInt, scale
              | OpLiteral _ -> IR.TBytes, 0
              | OpBool _ -> IR.TBool, 0
              | _ -> IR.TInt, 0
            in
            List.fold_left (fun acc wname ->
              if List.mem (upper wname) seen || declared wname
                 || List.exists (fun l -> same_name l.wname wname) acc
              then acc
              else acc @ [{ wname; widx = List.length acc; wty; wscale;
                            woccurs = None; wloc = s.loc; wpath = [] }])
              leaves names
        | _ -> leaves
      in
      leaves, writes @ seen
    in
    let paragraphs = prog.procedure.node.paragraphs in
    (* Each paragraph has its own first-write frontier. A local
       initialized in a callee may be its loop accumulator, even
       when the caller never reads it. *)
    let locals = List.fold_left (fun leaves p ->
        fst (List.fold_left add (leaves, []) (paragraph_stmts p)))
        ws paragraphs in
    (* A VARYING counter has a well-defined exit value even on a
       zero-trip loop. A later paragraph in the range can consume it. *)
    let add_local leaves loc name ty =
      if declared name || List.exists (fun l -> same_name l.wname name) leaves
      then leaves
      else leaves @ [{ wname = name; widx = List.length leaves;
                       wty = ty; wscale = 0; woccurs = None; wloc = loc; wpath = [] }]
    in
    let rec block leaves statements = List.fold_left visit leaves statements
    and visit leaves (s : statement node) =
      let both a b = block (block leaves a) (Option.value b ~default:[]) in
      match s.node with
      | PerformStmt (PerformTestAfter inner) -> visit leaves {s with node = PerformStmt inner}
      | PerformStmt (PerformVarying r) ->
          block (add_local leaves s.loc r.varying IR.TInt) r.body
      | PerformStmt (PerformUntil r) -> block leaves r.body
      | PerformStmt (PerformTimes r) -> block leaves r.body
      | PerformStmt (PerformVaryingMap r) -> block leaves r.body
      | IfStmt r -> both r.then_stmts r.else_stmts
      | EvaluateStmt r -> both (List.concat_map snd r.when_clauses) r.when_other
      | EvaluateMatchingStmt r ->
          let leaves = match r.when_other with
            | Some other when terminating_stmts other ->
                List.fold_left (fun acc arm ->
                  List.fold_left (fun acc n -> if n = "_" then acc
                    else add_local acc s.loc n IR.TOpaqueData) acc arm.arm_binds)
                  leaves r.arms
            | _ -> leaves
          in
          block leaves (List.concat_map (fun arm -> arm.arm_stmts) r.arms
                        @ Option.value r.when_other ~default:[])
      | SearchStmt (SearchBasic r) -> block leaves (r.at_end @ List.concat_map snd r.when_clauses)
      | SearchStmt (SearchAll r) -> block leaves (r.at_end @ snd r.when_clause)
      | MoveStmt ({node = (OpInteger _ | OpDecimal _ | OpFunctionCall _); _},
                  (OpArrayAccess (dst, _) | OpQualifiedArray (dst, _, _))) ->
          List.map (fun l ->
            if same_name l.wname dst && l.wty = IR.TList IR.TBytes then
              { l with wty = IR.TList IR.TOpaqueData }
            else l) leaves
      | CallStmt {call_target = CallLiteral name; returning = Some dst; _}
        when upper name = "MAP-VALUE-OF-KEY" ->
          (* A map value can be arbitrary Data, even when RETURNING
             names a PIC item. Preserve its kind across control joins. *)
          List.map (fun l ->
            if same_name l.wname dst && l.woccurs = None
            then {l with wty = IR.TOpaqueData; wscale = 0} else l) leaves
      | _ -> leaves
    in
    let locals = List.map (fun l ->
      match l.wty, corr_find_desc prog.data.node.working_storage l.wname with
      | IR.TList IR.TBytes, Some {value = Some (OpInteger _ | OpDecimal _); _} ->
          { l with wty = IR.TList IR.TOpaqueData }
      | _ -> l) locals in
    block locals (List.concat_map paragraph_stmts paragraphs)
  in
  let mods_of_writes (names : string list) : string list =
    (* A REDEFINES alias shares its base leaf's storage: reading or
       writing the alias reads/writes the base leaf. *)
    let expanded =
      names
      @ List.concat_map
          (fun nm ->
            match
              List.find_opt (fun (an, _) -> String.equal an (upper nm)) !alias_ref
            with
            | Some (_, (idx, _, _, _, _, _)) -> [ upper (List.nth ws idx).wname ]
            | None -> [])
          names
    in
    written_keys ws expanded
  in
  (* ---- LINKAGE roles ---- *)
  let records = prog.data.node.linkage_records in
  let find_desc_in_records name =
    match name with
    | None -> None
    | Some nm ->
        let found = ref None in
        List.iter
          (fun (_, _, entries) ->
            List.iter
              (fun e -> match e.node with
                 | DataDescription d when same_name d.name nm -> found := Some d
                 | _ -> ())
              entries)
          records;
        !found
  in
  let ctx_children =
    match pieces.context with
    | None -> []
    | Some nm ->
        (match List.find_opt (fun (n, _, _) -> same_name n nm) records with
         | Some (_, _, entries) -> Linkage_role.groups entries
         | None -> [])
  in
  let child_named lst nm =
    List.find_opt (fun (d : data_description) -> match nm with Some n -> same_name d.name n | None -> false) lst
  in
  let txinfo_desc = child_named ctx_children pieces.txinfo in
  let redeemer_desc = child_named ctx_children pieces.redeemer in
  let scriptinfo_desc =
    match child_named ctx_children pieces.script_info with
    | Some d -> Some d
    | None -> Linkage_role.script_info_desc records pieces
  in
  (* A tagged ScriptInfo follows the positional walker, including
     FILLER. A named TxOutRef followed by FILLER is never a datum. *)
  let pieces =
    match scriptinfo_desc with
    | Some { tag = Some _; subordinates; _ } ->
        let fields = Linkage_role.groups subordinates in
        let payload = match prog.identification.node.script_purpose, fields with
          | Named (Spending | Certifying | Proposing), _ :: d :: _ -> Some d
          | _, d :: _ -> Some d
          | _ -> None
        in
        { pieces with datum = Option.bind payload Linkage_role.name_of }
    | _ -> pieces
  in
  let datum_desc =
    match scriptinfo_desc with
    | None -> None
    | Some _ -> (
        match pieces.datum with
        | Some nm -> (
            let si_children =
              match scriptinfo_desc with
              | Some d -> Linkage_role.groups d.subordinates
              | None -> []
            in
            match child_named si_children (Some nm) with
            | Some d -> Some d
            | None -> find_desc_in_records (Some nm))
        | None -> None)
  in
  let datum_ty =
    (* The logical field type describes the contents of Just.
       [purpose_payload_ty] retains presence separately. *)
    let strip_option = function
      | IR.TOption { elem; _ } -> elem
      | t -> t
    in
    let datum_checked =
      Linkage_role.si_tagged records pieces
    in
    match datum_desc with
    | Some d -> strip_option (fst (ty_of_desc_scoped datum_checked d))
    | None -> IR.TOpaqueData
  in
  let redeemer_ty =
    let strip_option = function
      | IR.TOption { elem; _ } -> elem
      | t -> t
    in
    match redeemer_desc with
    | Some d -> strip_option (fst (ty_of_desc_scoped false d))
    | None -> IR.TOpaqueData
  in
  (* A tagged leaf has no named fields to project, but its tag is
     still part of the wire contract. Only groups constrain arity. *)
  let shape_ty_of_desc (desc : data_description option) (stripped : IR.ty) :
      IR.ty =
    match (desc, stripped) with
    | Some d, IR.TOpaqueData when d.subordinates = [] -> (
        match tag_of_desc d with
        | Some n ->
            IR.TRecord
              { name = d.name; constr_tag = n;
                arity = IR.Open_arity; fields = [] }
        | None -> IR.TOpaqueData)
    | _ -> stripped
  in
  let datum_shape_ty = shape_ty_of_desc datum_desc datum_ty in
  let redeemer_shape_ty = shape_ty_of_desc redeemer_desc redeemer_ty in
  let ref_inputs =
    List.filter_map
      (fun st ->
        match st with
        | SelectReferenceInput (nm, target, filters) ->
            (* The SELECT name is the 01 record name, which linkage
               paths strip; synthesise its root description from the
               record's entries (children keep physical identity). *)
            let desc =
              match find_desc_in_records (Some nm),
                    List.find_opt (fun (n, _, _) -> same_name n nm) records with
              | Some d, _ -> Some d
              | None, Some (_, _, entries) -> (
                  match Linkage_role.groups entries with
                  | [] -> None
                  | _ :: _ ->
                      Some { name = nm; level = Level01;
                                       picture = None; usage = None;
                                       occurs = None; value = None;
                                       redefines = None; field_index = None;
                                       map_of = None; tag = None;
                                       optional_item = false;
                                       declared_type = None;
                                       occurs_dynamic = false;
                                       occurs_depending = None;
                                       subordinates = entries })
              | None, None -> None
            in
            let ty =
              match desc with
              | Some d -> fst (ty_of_desc_l true d)
              | None -> IR.TOpaqueData
            in
            Some { ri_name = nm; ri_desc = desc; ri_ty = ty;
                   ri_shape_ty = shape_ty_of_desc desc ty;
                   ri_target = target; ri_filters = filters }
        | _ -> None)
      prog.environment.node.reference_inputs
  in
  let txinfo_children =
    match txinfo_desc with
    | Some d -> Linkage_role.groups d.subordinates
    | None -> []
  in
  let fn_names =
    List.map
      (fun (p : paragraph node) -> (upper p.node.name, p.node.name))
      prog.procedure.node.paragraphs
  in
  let para_names_orig =
    List.map (fun (p : paragraph node) -> p.node.name) prog.procedure.node.paragraphs
  in
  let performed =
    List.concat_map (fun (p : paragraph node) -> perform_targets_in para_names_orig (List.concat p.node.sentences)) prog.procedure.node.paragraphs
  in
  let callee_mods =
    let paras = prog.procedure.node.paragraphs in
    let direct =
      List.map
        (fun (p : paragraph node) ->
          let ss = List.concat p.node.sentences in
          let writes =
            List.concat_map (fun (n : statement node) -> stmt_writes table_indexes cond_names n.node) ss
            @ corr_dest_leaves prog ss
          in
          (upper p.node.name, mods_of_writes writes))
        paras
    in
    let order = List.map (fun (p : paragraph node) -> p.node.name) paras in
    let targets_of (p : paragraph node) =
      perform_targets_in order (List.concat p.node.sentences)
    in
    let targets = List.map (fun p -> (upper p.node.name, targets_of p)) paras in
    let mods_ref = ref direct in
    for _ = 1 to List.length paras + 1 do
      mods_ref :=
        List.map
          (fun (nm, direct_mods) ->
            let extra =
              List.concat_map
                (fun t ->
                  try List.assoc t !mods_ref with Not_found -> [])
                (try List.assoc nm targets with Not_found -> [])
            in
            (nm, mods_of_writes (direct_mods @ extra)))
          !mods_ref
    done;
    !mods_ref
  in
  let used_vars =
    let paras = prog.procedure.node.paragraphs in
    let direct =
      List.map
        (fun (para : paragraph node) ->
          let ss = List.concat para.node.sentences in
          let reads = stmts_reads cond_names ss in
          (* Filters of selected inputs this paragraph reads evaluate
             in its entry wrapper; their operands are inputs too. *)
          let leaf_names (d : data_description) =
            let rec go (x : data_description) =
              upper x.name :: List.concat_map go (Linkage_role.groups x.subordinates)
            in
            go d
          in
          let ref_filter_reads =
            List.concat_map
              (fun (s : ref_input_sel) ->
                let used =
                  match s.ri_desc with
                  | Some d -> List.exists (fun n -> List.mem n reads) (leaf_names d)
                  | None -> List.mem (upper s.ri_name) reads
                in
                if not used then []
                else
                  List.concat_map
                    (function
                      | ReferenceInputContainingAsset (a, b) ->
                          operand_reads a @ operand_reads b
                      | ReferenceInputDatumFieldEquals (_, a) -> operand_reads a
                      | ReferenceInputDatumFieldCompare (_, _, a) -> operand_reads a
                      | ReferenceInputDatumFieldConstrTagIs (_, a) -> operand_reads a)
                    s.ri_filters)
              ref_inputs
          in
          let writes = List.concat_map (fun (n : statement node) -> stmt_writes table_indexes cond_names n.node) ss in
          (* A view reads its backing storage even if the paragraph
             mentions only a subordinate of the REDEFINES group. *)
          let used = reads @ ref_filter_reads @ writes @ corr_dest_leaves prog ss in
          let rec bases entries =
            Linkage_role.groups entries |> List.concat_map (fun d ->
              let nested = bases d.subordinates in
              match d.redefines with
              | Some base when List.exists (fun n -> List.mem n used) (leaf_names d) ->
                  upper base :: nested
              | _ -> nested)
          in
          (upper para.node.name, mods_of_writes (used @ bases prog.data.node.working_storage)))
        paras
    in
    let targets =
      List.map (fun para -> (upper para.node.name, perform_targets_in (List.map (fun (q : paragraph node) -> q.node.name) paras) (List.concat para.node.sentences))) paras
    in
    let tbl = ref direct in
    for _ = 1 to List.length paras + 1 do
      tbl :=
        List.map
          (fun (nm, du) ->
            let extra =
              List.concat_map
                (fun t -> try List.assoc t !tbl with Not_found -> [])
                (try List.assoc nm targets with Not_found -> [])
            in
            (nm, mods_of_writes (du @ extra)))
          !tbl
    done;
    !tbl
  in
  (* A paragraph returns the union of the values needed after each
     call, including values its caller must return. Solve both directions
     of the call graph: reads flow to callers, return needs to callees.
     Branches share a continuation, but never execute one another.
     Loops include every body read to account for later iterations.
     We do not kill writes, since a conditional write can leave the old
     value live. All sets are bounded by the working-storage leaves. *)
  let callee_live_mods, storage_reads =
    let paras = prog.procedure.node.paragraphs in
    let union a b = List.sort_uniq String.compare (a @ b) in
    let find table name = Option.value (List.assoc_opt name table) ~default:[] in
    let rec fixed step table =
      let next = step table in
      if table = next then next else fixed step next
    in
    let reads table ss =
      let indirect = List.concat_map (find table) (perform_targets_in (List.map (fun (q : paragraph node) -> q.node.name) paras) ss) in
      mods_of_writes (stmts_reads cond_names ss @ indirect)
    in
    let inputs =
      fixed (fun table ->
        List.map (fun p -> (upper p.node.name, reads table (paragraph_stmts p))) paras)
        []
    in
    let needs table =
      let sites = Hashtbl.create 16 in
      let rec visit (s : statement node) after =
        let before = union (reads inputs [s]) after in
        let branch ss = ignore (List.fold_right visit ss after) in
        let record name required =
          let prev = Option.value (Hashtbl.find_opt sites name) ~default:[] in
          Hashtbl.replace sites name (union prev required)
        in
        (match s.node with
         | IfStmt r -> branch r.then_stmts; Option.iter branch r.else_stmts
         | EvaluateStmt r ->
             List.iter (fun (_, ss) -> branch ss) r.when_clauses;
             Option.iter branch r.when_other
         | EvaluateMatchingStmt r ->
             List.iter (fun a -> branch a.arm_stmts) r.arms;
             Option.iter branch r.when_other
         | PerformStmt (PerformParagraph name) -> record (upper name) after
         | _ -> List.iter (fun name -> record name before) (perform_targets_in (List.map (fun (q : paragraph node) -> q.node.name) paras) [s]));
        before
      in
      ignore (List.fold_right visit (entry_stmts paras) []);
      List.iter (fun p ->
        ignore (List.fold_right visit (paragraph_stmts p) (find table (upper p.node.name))))
        paras;
      List.map (fun (name, mods) ->
        let required = Option.value (Hashtbl.find_opt sites name) ~default:[] in
        (name, List.filter (fun m -> List.mem m required) mods))
        callee_mods
    in
    fixed needs [], reads inputs
  in
  let helpers, scoped_calls =
    let scoped_calls = ref [] in
    let scoped body =
      scoped_calls := perform_targets_in para_names_orig body @ !scoped_calls
    in
    (* A pattern field converted to its declared scalar storage type
       already travels in the paragraph's normal parameter list.
       A lexical binder, a shadowed column or a purpose guard does
       need the arm's environment and must stay at the call site. *)
    let storage_binding name =
      match List.filter (fun leaf -> same_name leaf.wname name) ws with
      | [ { woccurs = None; wty; _ } ] ->
          (match corr_find_desc prog.data.node.working_storage name with
           | Some d -> d.picture <> None ||
                       (d.usage = Some Data && IR.equal_ty wty IR.TOpaqueData)
           | None -> false)
      | _ -> false
    in
    let counts = Hashtbl.create 8 in
    let bump nm =
      let u = upper nm in
      Hashtbl.replace counts u ((try Hashtbl.find counts u with Not_found -> 0) + 1)
    in
    let rec scan_stmts (ss : statement node list) =
      List.iter
        (fun (n : statement node) ->
          match n.node with
          | CallStmt c -> (
              match c.call_target with
              | CallLiteral nm -> bump nm
              | CallIdentifier _ -> ())
          | IfStmt r ->
              scan_stmts r.then_stmts;
              (match r.else_stmts with Some e -> scan_stmts e | None -> ())
          | EvaluateStmt r ->
              List.iter (fun (_, ss) -> scan_stmts ss) r.when_clauses;
              (match r.when_other with Some o -> scan_stmts o | None -> ())
          | EvaluateMatchingStmt r ->
              List.iter (fun a ->
                if prog.identification.node.script_purpose = Any_purpose ||
                   not (List.for_all storage_binding a.arm_binds) then
                  scoped a.arm_stmts;
                scan_stmts a.arm_stmts) r.arms;
              (match r.when_other with Some o -> scan_stmts o | None -> ())
          | SearchStmt (SearchBasic r) ->
              scoped (r.at_end @ List.concat_map snd r.when_clauses);
              scan_stmts r.at_end;
              List.iter (fun (_, ss) -> scan_stmts ss) r.when_clauses
          | SearchStmt (SearchAll r) ->
              scoped (r.at_end @ snd r.when_clause);
              scan_stmts r.at_end;
              scan_stmts (snd r.when_clause)
          | PerformStmt (PerformVarying r) -> scan_stmts r.body
          | PerformStmt (PerformUntil r) -> scan_stmts r.body
          | PerformStmt (PerformTimes r) -> scan_stmts r.body
          | PerformStmt (PerformVaryingMap r) -> scoped r.body; scan_stmts r.body
          | PerformStmt (PerformTestAfter inner) -> scan_perform inner
          | PerformStmt _ -> ()
          | _ -> ())
        ss
    and scan_perform (pp : perform_stmt) =
      match pp with
      | PerformVarying r -> scan_stmts r.body
      | PerformUntil r -> scan_stmts r.body
      | PerformTimes r -> scan_stmts r.body
      | PerformVaryingMap r -> scoped r.body; scan_stmts r.body
      | PerformTestAfter inner -> scan_perform inner
      | _ -> ()
    in
    List.iter (fun (para : paragraph node) -> scan_stmts (List.concat para.node.sentences))
      prog.procedure.node.paragraphs;
    let want nm fn =
      match Hashtbl.find_opt counts nm with
      | Some n when n >= 2 -> [ (nm, fn) ]
      | _ -> []
    in
    let df_sites =
      (match Hashtbl.find_opt counts "DATA-CONSTR-FIELD-DATA" with Some n -> n | None -> 0)
      + (match Hashtbl.find_opt counts "DATA-CONSTR-FIELD-BYTES" with Some n -> n | None -> 0)
      + (match Hashtbl.find_opt counts "DATA-CONSTR-FIELD-INT" with Some n -> n | None -> 0)
    in
    (if df_sites >= 2 then [ ("DATA-CONSTR-FIELD-DATA", "cb_data_field");
                             ("DATA-CONSTR-FIELD-BYTES", "cb_data_field");
                             ("DATA-CONSTR-FIELD-INT", "cb_data_field") ] else [])
    @ want "VALUE-PAID-TO-PUBKEY" "cb_paid_pubkey"
    @ want "VALUE-OF-NTH-OUTPUT-ASSET" "cb_nth_out_asset", !scoped_calls
  in
  let para_stmts =
    List.map
      (fun (p : paragraph node) -> (upper p.node.name, paragraph_stmts p))
      prog.procedure.node.paragraphs
  in
  let may_halt =
    let direct =
      List.filter_map
        (fun (nm, ss) -> if stmts_contain_halt ss then Some nm else None)
        para_stmts
    in
    let targets =
      List.map
        (fun (para : paragraph node) ->
          (upper para.node.name,
           perform_targets_in
             (List.map (fun (q : paragraph node) -> q.node.name)
                prog.procedure.node.paragraphs)
             (List.concat para.node.sentences)))
        prog.procedure.node.paragraphs
    in
    let acc = ref direct in
    for _ = 1 to List.length para_stmts + 1 do
      List.iter
        (fun (nm, tgts) ->
          if
            (not (List.mem nm !acc))
            && List.exists (fun t -> List.mem t !acc) tgts
          then acc := nm :: !acc)
        targets
    done;
    !acc
  in
  (* ---- Paragraph call selection (DEBT-D9 hybrid on IR) ---- *)
  let para_names_up = List.map upper para_names_orig in
  let full_targets_of_stmts = perform_targets_in para_names_orig in
  let call_edges =
    List.map
      (fun (nm, ss) ->
        ( nm,
          List.filter (fun t -> List.mem t para_names_up) (full_targets_of_stmts ss) ))
      para_stmts
  in
  let edges_of nm =
    match List.assoc_opt nm call_edges with Some e -> e | None -> []
  in
  (* Reachability fixpoint (bounded by the paragraph list). *)
  let reach_tbl = ref call_edges in
  for _ = 1 to List.length para_names_up + 1 do
    reach_tbl :=
      List.map
        (fun (nm, direct) ->
          let extra =
            List.concat_map
              (fun t ->
                match List.assoc_opt t !reach_tbl with Some e -> e | None -> [])
              direct
          in
          (nm, List.sort_uniq String.compare (direct @ extra)))
        !reach_tbl
  done;
  let reaches a b =
    match List.assoc_opt a !reach_tbl with
    | Some e -> List.mem b e
    | None -> false
  in
  let scc_groups =
    let assigned = ref [] in
    List.filter_map
      (fun nm ->
        if List.mem nm !assigned then None
        else
          let grp =
            List.filter
              (fun m -> m = nm || (reaches nm m && reaches m nm))
              para_names_up
          in
          assigned := grp @ !assigned;
          if List.length grp > 1 || List.mem nm (edges_of nm) then Some grp
          else None)
      para_names_up
  in
  let in_scc nm =
    List.exists (fun g -> List.mem nm g) scc_groups
  in
  (* Direct PERFORM site count over every paragraph body. *)
  let site_counts = Hashtbl.create 16 in
  List.iter
    (fun (_, ss) ->
      List.iter
        (fun t ->
          let n =
            match Hashtbl.find_opt site_counts t with Some n -> n | None -> 0
          in
          Hashtbl.replace site_counts t (n + 1))
        (full_targets_of_stmts ss))
    para_stmts;
  let sites_of nm =
    match Hashtbl.find_opt site_counts nm with Some n -> n | None -> 0
  in
  (* Fully pasted size in expanded statements (PERFORMs expand their
     callees; a cycle edge counts 1 so SCC sizes stay finite). *)
  let size_memo = Hashtbl.create 16 in
  let rec expression_nodes (e : arithmetic_expr node) =
    match e.node with
    | AEBinary (a, _, b) -> 1 + expression_nodes a + expression_nodes b
    | _ -> 1
  in
  let rec expanded_size stack nm =
    if List.mem nm stack then 1
    else
      match Hashtbl.find_opt size_memo nm with
      | Some n -> n
      | None ->
          let ss =
            match List.assoc_opt nm para_stmts with Some ss -> ss | None -> []
          in
          let n = size_stmts (nm :: stack) ss in
          if not (in_scc nm) then Hashtbl.replace size_memo nm n;
          n
  and size_stmts stack ss =
    List.fold_left (fun a s -> a + size_stmt stack s) 0 ss
  and size_stmt stack (s : statement node) =
    let opt_size = function
      | Some ss -> size_stmts stack ss
      | None -> 0
    in
    match s.node with
    | PerformStmt p -> size_perform stack p
    | IfStmt r -> 1 + size_stmts stack r.then_stmts + opt_size r.else_stmts
    | EvaluateStmt r ->
        1
        + List.fold_left (fun a (_, b) -> a + size_stmts stack b) 0 r.when_clauses
        + opt_size r.when_other
    | EvaluateMatchingStmt r ->
        1
        + List.fold_left (fun a (x : when_constr_arm) -> a + size_stmts stack x.arm_stmts) 0 r.arms
        + opt_size r.when_other
    | SearchStmt (SearchBasic r) ->
        1 + size_stmts stack r.at_end
        + List.fold_left (fun a (_, b) -> a + size_stmts stack b) 0 r.when_clauses
    | SearchStmt (SearchAll r) ->
        1 + size_stmts stack r.at_end + size_stmts stack (snd r.when_clause)
    | AddStmt r -> 1 + opt_size r.on_size_error + opt_size r.not_on_size_error
    | SubtractStmt r -> 1 + opt_size r.on_size_error + opt_size r.not_on_size_error
    | ComputeStmt r -> 1 + expression_nodes r.expr + opt_size r.on_size_error + opt_size r.not_on_size_error
    | _ -> 1
  and size_perform stack = function
    | PerformParagraph nm -> 1 + expanded_size stack (upper nm)
    | PerformThru r -> (
        match thru_range_opt para_names_orig r.from_para r.to_para with
        | Some range ->
            1 + List.fold_left (fun a n -> a + expanded_size stack (upper n)) 0 range
        | None -> 1)
    | PerformVarying r -> 1 + size_stmts stack r.body
    | PerformUntil r -> 1 + size_stmts stack r.body
    | PerformTimes r -> 1 + size_stmts stack r.body
    | PerformVaryingMap r -> 1 + size_stmts stack r.body
    | PerformTestAfter inner -> size_perform stack inner
  in
  (* Leaf statements inside one top-level statement (PERFORMs count 1):
     a paragraph carrying one oversized statement stays pasted, as in
     the legacy single-statement depth punt (reg_D9 f10-nested). *)
  let rec leaves_stmts ss =
    List.fold_left (fun a s -> a + leaves_stmt s) 0 ss
  and leaves_stmt (s : statement node) =
    let opt_leaves = function Some ss -> leaves_stmts ss | None -> 0 in
    match s.node with
    | PerformStmt (PerformVarying r) -> 1 + leaves_stmts r.body
    | PerformStmt (PerformUntil r) -> 1 + leaves_stmts r.body
    | PerformStmt (PerformTimes r) -> 1 + leaves_stmts r.body
    | PerformStmt (PerformVaryingMap r) -> 1 + leaves_stmts r.body
    | PerformStmt (PerformTestAfter inner) -> leaves_perform inner
    | IfStmt r -> 1 + leaves_stmts r.then_stmts + opt_leaves r.else_stmts
    | EvaluateStmt r ->
        1
        + List.fold_left (fun a (_, b) -> a + leaves_stmts b) 0 r.when_clauses
        + opt_leaves r.when_other
    | EvaluateMatchingStmt r ->
        1
        + List.fold_left (fun a (x : when_constr_arm) -> a + leaves_stmts x.arm_stmts) 0 r.arms
        + opt_leaves r.when_other
    | SearchStmt (SearchBasic r) ->
        1 + leaves_stmts r.at_end
        + List.fold_left (fun a (_, b) -> a + leaves_stmts b) 0 r.when_clauses
    | SearchStmt (SearchAll r) ->
        1 + leaves_stmts r.at_end + leaves_stmts (snd r.when_clause)
    | AddStmt r -> 1 + opt_leaves r.on_size_error + opt_leaves r.not_on_size_error
    | SubtractStmt r -> 1 + opt_leaves r.on_size_error + opt_leaves r.not_on_size_error
    | ComputeStmt r -> 1 + opt_leaves r.on_size_error + opt_leaves r.not_on_size_error
    | _ -> 1
  and leaves_perform = function
    | PerformVarying r -> 1 + leaves_stmts r.body
    | PerformUntil r -> 1 + leaves_stmts r.body
    | PerformTimes r -> 1 + leaves_stmts r.body
    | PerformVaryingMap r -> 1 + leaves_stmts r.body
    | PerformTestAfter inner -> leaves_perform inner
    | PerformParagraph _ | PerformThru _ -> 1
  in
  let single_stmt_limit = 512 in
  let stmt_oversized nm =
    match List.assoc_opt nm para_stmts with
    | Some ss -> List.exists (fun s -> leaves_stmt s > single_stmt_limit) ss
    | None -> false
  in
  (* Transitive writes over the full walker (SCC return sets). *)
  let tw_tbl =
    let direct nm =
      let ss =
        match List.assoc_opt nm para_stmts with Some ss -> ss | None -> []
      in
      mods_of_writes
        (List.concat_map (fun (n : statement node) -> stmt_writes table_indexes cond_names n.node) ss)
    in
    let tbl = ref (List.map (fun nm -> (nm, direct nm)) para_names_up) in
    for _ = 1 to List.length para_names_up + 1 do
      tbl :=
        List.map
          (fun (nm, cur) ->
            let extra =
              List.concat_map
                (fun t -> match List.assoc_opt t !tbl with Some w -> w | None -> [])
                (edges_of nm)
            in
            (nm, mods_of_writes (cur @ extra)))
          !tbl
    done;
    !tbl
  in
  let tw_of nm =
    match List.assoc_opt nm tw_tbl with Some w -> w | None -> []
  in
  (* Expanded source statements, not CPS nodes. Large repeated
     bodies duplicate their nested continuations before UPLC folding. *)
  let default_budget = 16 in
  let perform_budget =
    match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_PERFORM_CALL_BUDGET" with
    | Some s -> (
        match int_of_string_opt (String.trim s) with
        | Some n when n >= 0 -> n
        | _ -> default_budget)
    | None -> default_budget
  in
  (* Map entries and pattern fields are lexical bindings. A shared
     helper has only storage parameters, so retain the lexical
     environment across calls within those scopes, including THRU. *)
  let rec scoped_closure seen = function
    | [] -> seen
    | n :: rest when List.mem n seen -> scoped_closure seen rest
    | n :: rest -> scoped_closure (n :: seen) (edges_of n @ rest)
  in
  let scoped_paras = scoped_closure [] scoped_calls in
  let would_share nm =
    not (in_scc nm || List.mem nm scoped_paras) &&
    (sites_of nm = 1 || (sites_of nm >= 2 && expanded_size [] nm > perform_budget))
  in
  let shared_paras =
    List.filter
      (fun nm ->
        would_share nm
        && not (List.mem nm may_halt)
        && not (stmt_oversized nm))
      para_names_up
  in
  let punt_paras =
    List.filter
      (fun nm ->
        would_share nm
        && (List.mem nm may_halt || stmt_oversized nm))
      para_names_up
  in
  let sccs =
    List.map
      (fun members ->
        let union_ws names =
          List.filter_map
            (fun l ->
              if List.exists (fun n -> List.mem (upper l.wname) n) names then
                Some (upper l.wname)
              else None)
            ws
        in
        let first = List.hd members in
        let fn_name =
          match List.assoc_opt first fn_names with Some n -> n | None -> first
        in
        {
          scc_members = members;
          scc_fn_name = fn_name;
          scc_may_halt = List.exists (fun m -> List.mem m may_halt) members;
          scc_param_leaves =
            union_ws
              ((List.map
                  (fun m ->
                    match List.assoc_opt m used_vars with
                    | Some u -> u
                    | None -> [])
                  members)
               @ List.map tw_of members);
          scc_mods = union_ws (List.map tw_of members);
        })
      scc_groups
  in
  { prog; source_path; ws; ws_aliases = !alias_ref; callee_mods; callee_live_mods; storage_reads; used_vars; helpers; pieces;
    datum_desc; datum_ty; datum_shape_ty; redeemer_desc; redeemer_ty;
    redeemer_shape_ty; txinfo_children;
    table_indexes; cond_names; fn_names; performed; para_stmts; may_halt;
    perform_budget; shared_paras; punt_paras; sccs;
    ref_inputs;
    inline_budget = ref 4096; digit_fmt_used = ref false;
    lane37_taint = ref [] }

(* ------------------------------------------------------------------ *)
(* Expression helpers.                                                *)
(* ------------------------------------------------------------------ *)

let sp_of (loc : Ast.loc) = span loc

let pow10 (k : int) : Z.t = Z.pow (Z.of_int 10) k

(* UPLC quotientInteger truncates toward zero, including negative
   fractions. divideInteger would round them toward minus infinity. *)
let trunc_div_expr sp num den = IR.EBinop (IR.Quot, num, den, sp)

(* [replicateByte] counts are capped at 8192 by the evaluator, so a
   fill larger than that is emitted in chunks (lane 31 large-gap). *)
let replicate_byte_expr (sp : IR.span) (count_e : IR.expr) (byte_e : IR.expr) :
    IR.expr =
  let chunk = 8192 in
  let rep n =
    IR.EBinop
      (IR.ReplicateByte, IR.EInt (Z.of_int n, sp), byte_e, sp)
  in
  match count_e with
  | IR.EInt (n, _) ->
      let rec chunks k acc =
        if k <= 0 then acc
        else if k <= chunk then IR.EBinop (IR.AppendBytes, acc, rep k, sp)
        else chunks (k - chunk) (IR.EBinop (IR.AppendBytes, acc, rep chunk, sp))
      in
      chunks (Z.to_int n) (IR.EBytes (Bytes.empty, sp))
  | _ ->
      (* Chunk loop indexed by chunk number: iteration [i] appends
         [min(8192, count - i*8192)] and the loop stops once nothing
         remains. The iteration cap stays within the for-range
         static bound without a division (a plain STRING program
         must not pull in quotient/modulo builtins). *)
      let acc = fresh "repacc" and idxv = fresh "repidx" in
      let idx_e = IR.EVar (idxv, sp) in
      let remaining =
        IR.EBinop
          (IR.Sub, count_e,
           IR.EBinop (IR.Mul, idx_e, IR.EInt (Z.of_int chunk, sp), sp), sp)
      in
      let this_chunk =
        IR.EIf
          (IR.EBinop (IR.Lt, remaining, IR.EInt (Z.of_int chunk, sp), sp),
           remaining, IR.EInt (Z.of_int chunk, sp), sp)
      in
      let hi =
        IR.EIf
          (IR.EBinop (IR.Lt, count_e, IR.EInt (Z.zero, sp), sp),
           IR.EInt (Z.zero, sp),
           IR.EIf
             (IR.EBinop
                (IR.Lt, count_e, IR.EInt (Z.of_int IR.max_for_range_bound, sp),
                 sp),
             count_e, IR.EInt (Z.of_int IR.max_for_range_bound, sp), sp),
           sp)
      in
      IR.EForRange
        ({ IR.for_lo = IR.EInt (Z.zero, sp);
           IR.for_hi = hi;
           IR.for_bound = IR.max_for_range_bound;
           IR.for_acc_ty = IR.TBytes;
           IR.for_acc_init = IR.EBytes (Bytes.empty, sp);
           IR.for_acc = acc;
           IR.for_index = idxv;
           IR.for_stop =
             Some
               (IR.EBinop
                  (IR.Lte, remaining, IR.EInt (Z.zero, sp), sp));
           IR.for_body =
             IR.EBinop
               (IR.AppendBytes, IR.EVar (acc, sp),
                IR.EBinop (IR.ReplicateByte, this_chunk, byte_e, sp), sp) },
         sp)

let rescale_int (e : IR.expr) (from_scale : int) (to_scale : int) (sp : IR.span) :
    IR.expr =
  if to_scale = from_scale then e
  else if to_scale > from_scale then
    IR.EBinop (IR.Mul, e, IR.EInt (pow10 (to_scale - from_scale), sp), sp)
  else
    (* truncate toward zero when dropping fraction digits *)
    trunc_div_expr sp e (IR.EInt (pow10 (from_scale - to_scale), sp))

let encode_data (e : IR.expr) (ty : IR.ty) (sp : IR.span) : IR.expr =
  match ty with
  | IR.TOpaqueData -> e
  | IR.TInt | IR.TPosixTime -> IR.EUnop (IR.IData, e, sp)
  | IR.TBool ->
      (* Plutus bool Data: Constr 0 [] / Constr 1 [] *)
      let nil = IR.EListNil (IR.TOpaqueData, sp) in
      IR.EIf (e, IR.EBinop (IR.ConstrData, IR.EInt (Z.zero, sp), nil, sp),
              IR.EBinop (IR.ConstrData, IR.EInt (Z.one, sp), nil, sp), sp)
  | t when IR.is_bytes_like t -> IR.EUnop (IR.BData, e, sp)
  | t -> IR.EUnop (IR.EncodeData t, e, sp)

let with_option (sp : IR.span) (result_ty : IR.ty) (opt : IR.expr)
    (elem_ty : IR.ty) (msg : string) (f : IR.expr -> IR.expr) : IR.expr =
  let v = fresh "optv" in
  IR.EMatchVariant (opt,
    [ { IR.arm_tag = 0; IR.binders = [ (v, elem_ty) ];
        IR.arm_body = f (IR.EVar (v, sp)) };
      { IR.arm_tag = 1; IR.binders = [];
        IR.arm_body = IR.EReject (result_ty, msg, sp) } ],
    sp)

(* ------------------------------------------------------------------ *)
(* LINKAGE path resolution.                                           *)
(* ------------------------------------------------------------------ *)

let linkage_paths ?records (ctx : ctx) :
    (string list * data_description * Ast.loc) list =
  let acc = ref [] in
  let rec walk (prefix : string list) (entries : data_entry node list) =
    List.iter
      (fun e ->
        match e.node with
        | ConditionName _ -> ()
        | DataDescription d ->
            let path = prefix @ [ d.name ] in
            acc := (path, d, e.loc) :: !acc;
            walk path d.subordinates)
      entries
  in
  List.iter (fun (_, _, entries) -> walk [] entries)
    (Option.value records ~default:ctx.prog.data.node.linkage_records);
  List.rev !acc

let suffix_match (suffix : string list) (path : string list) : bool =
  let rec drop n l = if n <= 0 then l else match l with [] -> [] | _ :: t -> drop (n-1) t in
  let tail = drop (List.length path - List.length suffix) path in
  List.length tail = List.length suffix
  && List.for_all2 same_name tail suffix

let descendant_match (suffix : string list) (path : string list) : bool =
  (* COBOL abbreviated qualified names may skip intermediate group
     levels: [field OF ancestor] where field is a deeper descendant
     of ancestor. The qualifiers must appear in order in the path
     and the final element must be the named field itself. *)
  let drop_last l =
    let rec go = function
      | [] -> []
      | [ _ ] -> []
      | x :: tl -> x :: go tl
    in
    go l
  in
  let last_eq l1 l2 =
    match List.rev l1, List.rev l2 with
    | a :: _, b :: _ -> same_name a b
    | _ -> false
  in
  let rec subsequence_of pat lst =
    match pat, lst with
    | [], _ -> true
    | _, [] -> false
    | p :: ps, x :: xs ->
        if same_name p x then subsequence_of ps xs
        else subsequence_of pat xs
  in
  last_eq suffix path
  && subsequence_of (drop_last suffix) (drop_last path)

let context_free prog =
  prog.identification.node.script_purpose = No_context
  && prog.data.node.linkage_records = []

let require_context prog loc =
  if context_free prog then
    fallback loc "This program has no SCRIPT-PURPOSE or LINKAGE context (R1). Declare both to read transaction data."

let resolve_linkage (ctx : ctx) (suffix : string list) (loc : Ast.loc)
    : string list * data_description * Ast.loc =
  require_context ctx.prog loc;
  (* Paths are relative to the 01 record. A named outer qualifier
     restricts the search to that record before matching descendants. *)
  let paths, suffix = match suffix with
    | root :: (_ :: _ as rest) ->
        let records = List.filter (fun (n, _, _) -> same_name n root)
            ctx.prog.data.node.linkage_records in
        if records = [] then linkage_paths ctx, suffix
        else linkage_paths ~records ctx, rest
    | _ -> linkage_paths ctx, suffix
  in
  match List.filter (fun (p, _, _) -> suffix_match suffix p) paths with
  | [ one ] -> one
  | [] -> (
      match List.filter (fun (p, _, _) -> descendant_match suffix p) paths with
      | [ one ] -> one
      | [] ->
          fallback loc
            (Printf.sprintf "Field not found in linkage records: %s"
               (String.concat " OF " suffix))
      | _ ->
          fallback loc
            (Printf.sprintf "ambiguous LINKAGE name %s"
               (String.concat " OF " suffix)))
  | many ->
      (* Prefer the datum/redeemer/txinfo roles over stray homonyms. *)
      let pref =
        List.filter
          (fun (p, _, _) ->
            let ups = List.map upper p in
            let hit nm = match nm with Some n -> List.mem (upper n) ups | None -> false in
            hit ctx.pieces.datum || hit ctx.pieces.redeemer || hit ctx.pieces.txinfo)
          many
      in
      (match pref with [ one ] -> one | _ -> List.hd many)

(* Follow the same OCCURS levels as [project_expr]. Subscripts consume
   levels from the outside in. Every unindexed level projects a list. *)
let rec ty_at_path subs (base_ty : IR.ty) (base_desc : data_description option)
    (rel : string list) (loc : Ast.loc) : IR.ty * int =
  match rel with
  | [] -> (
      match base_desc with
      | Some d -> (base_ty, snd (ty_of_desc d))
      | None -> (base_ty, 0))
  | seg :: rest -> (
      let child_desc =
        match base_desc with
        | Some d -> List.find_opt (fun (c : data_description) -> same_name c.name seg) (Linkage_role.groups d.subordinates)
        | None -> None
      in
      match base_ty with
      | IR.TRecord { fields; _ } -> (
          match List.find_opt (fun (n, _) -> same_name n seg) fields with
          | Some (_, ft) -> ty_at_path subs ft child_desc rest loc
          | None -> fallback loc (Printf.sprintf "datum/redeemer field %s not in record type" seg))
      | IR.TOption { elem; _ } -> ty_at_path subs elem base_desc rel loc
      | IR.TList et -> (
          match subs with
          | _ :: tl -> ty_at_path tl et base_desc rel loc
          | [] ->
              let ty, scale = ty_at_path [] et base_desc rel loc in
              (IR.TList ty, scale))
      | _ -> fallback loc (Printf.sprintf "field %s projected from non-record %s" seg (match base_desc with Some d -> d.name | None -> "?")))

let convert_overlay (sp : IR.span) (e : IR.expr) (from_ty : IR.ty) (to_ty : IR.ty)
    (loc : Ast.loc) : IR.expr =
  if IR.equal_ty from_ty to_ty then e
  else if IR.is_bytes_like from_ty && IR.is_bytes_like to_ty then
    (* prefix redefinition: same storage, alias view truncated to its width *)
    let w =
      match to_ty with
      | IR.THash28 -> Some 28 | IR.THash32 -> Some 32
      | IR.TAssetName -> Some 32 | _ -> None
    in
    match w with
    | Some n -> IR.ETernop (IR.SliceBytes, IR.EInt (Z.zero, sp), IR.EInt (Z.of_int n, sp), e, sp)
    | None -> e
  else if IR.is_int_like from_ty && IR.is_int_like to_ty then e
  else if IR.is_bytes_like from_ty && IR.is_int_like to_ty then
    (* Mixed-kind whole-base REDEFINES: the former big-endian
       ByteStringToInteger read the alphanumeric view as a binary
       integer (and the reverse padded to 32 bytes), neither of
       which is the DISPLAY-digit storage COBOL overlays. Refuse
       located instead of silently converting across kinds. *)
    fallback loc
      "REDEFINES overlay between alphanumeric and numeric views is \
       not supported; redeclare with matching kind or convert explicitly"
  else if IR.is_int_like from_ty && IR.is_bytes_like to_ty then
    fallback loc
      "REDEFINES overlay between numeric and alphanumeric views is \
       not supported; redeclare with matching kind or convert explicitly"
  else
    fallback loc "REDEFINES overlay between incompatible views"

(* Left-anchored REDEFINES window (DEF-B-03): [window] is
   (offset, length, base length) in display positions from the left
   of the base storage. Reads extract the window; writes splice the
   converted alias value back into the base. Whole-width windows
   keep the byte-level [convert_overlay] behavior. *)
let overlay_window_read (sp : IR.span) (e : IR.expr) (from_ty : IR.ty)
    (to_ty : IR.ty) (window : int * int * int) (loc : Ast.loc) : IR.expr =
  let off, len, blen = window in
  if off = 0 && len >= blen then convert_overlay sp e from_ty to_ty loc
  else if IR.is_int_like from_ty && IR.is_int_like to_ty then
    let low = blen - off - len in
    IR.EBinop
      (IR.Mod,
       IR.EBinop (IR.Div, e, IR.EInt (pow10 low, sp), sp),
       IR.EInt (pow10 len, sp), sp)
  else if IR.is_bytes_like from_ty && IR.is_bytes_like to_ty then
    IR.ETernop
      (IR.SliceBytes, IR.EInt (Z.of_int off, sp), IR.EInt (Z.of_int len, sp),
       e, sp)
  else convert_overlay sp e from_ty to_ty loc

let overlay_window_write (sp : IR.span) (base_e : IR.expr) (base_ty : IR.ty)
    (window : int * int * int) (v : IR.expr) (alias_ty : IR.ty)
    (loc : Ast.loc) : IR.expr =
  let off, len, blen = window in
  if off = 0 && len >= blen then convert_overlay sp v alias_ty base_ty loc
  else if IR.is_int_like base_ty && IR.is_int_like alias_ty then
    let low = blen - off - len and high = blen - off in
    let hi_part =
      IR.EBinop
        (IR.Mul,
         IR.EBinop (IR.Div, base_e, IR.EInt (pow10 high, sp), sp),
         IR.EInt (pow10 high, sp), sp)
    in
    let mid_part =
      IR.EBinop
        (IR.Mul,
         IR.EBinop (IR.Mod, v, IR.EInt (pow10 len, sp), sp),
         IR.EInt (pow10 low, sp), sp)
    in
    let lo_part =
      IR.EBinop (IR.Mod, base_e, IR.EInt (pow10 low, sp), sp)
    in
    IR.EBinop (IR.Add, IR.EBinop (IR.Add, hi_part, mid_part, sp), lo_part, sp)
  else if IR.is_bytes_like base_ty && IR.is_bytes_like alias_ty then
    let vlen = IR.EUnop (IR.ByteLength, v, sp) in
    let vpad =
      IR.EIf
        (IR.EBinop (IR.Gte, vlen, IR.EInt (Z.of_int len, sp), sp),
         IR.ETernop
           (IR.SliceBytes, IR.EInt (Z.zero, sp), IR.EInt (Z.of_int len, sp),
            v, sp),
         IR.EBinop
           (IR.AppendBytes, v,
            replicate_byte_expr sp
              (IR.EBinop (IR.Sub, IR.EInt (Z.of_int len, sp), vlen, sp))
              (IR.EInt (Z.of_int (Char.code ' '), sp)),
           sp),
         sp)
    in
    let slice from n =
      IR.ETernop
        (IR.SliceBytes, IR.EInt (Z.of_int from, sp), IR.EInt (Z.of_int n, sp),
         base_e, sp)
    in
    IR.EBinop
      (IR.AppendBytes,
       IR.EBinop (IR.AppendBytes, slice 0 off, vpad, sp),
       slice (off + len) (blen - off - len), sp)
  else convert_overlay sp v alias_ty base_ty loc

(* [subs] are the pending COBOL subscripts (still 1-based), outermost
   first. A static OCCURS level on the path is a list on the wire, so
   the next subscript is consumed exactly there: the element is taken
   (out-of-range rejects in [with_option]) and projection continues
   into it. Returns the expression and the subscripts not consumed
   (e.g. a subscript on the leaf's own OCCURS, applied by the caller). *)
let fixed_occurs_check (sp : IR.span) (desc : data_description)
    (ty : IR.ty) (e : IR.expr) : IR.expr =
  (* A fixed OCCURS must decode every cell, including cells after
     the subscript that the program reads. A typed UserList fold
     runs the element decoder before each step. Count in that same
     traversal and bind the projection once. *)
  match desc.occurs, ty with
  | Some (n, _), IR.TList et when not desc.occurs_dynamic ->
      let xs = fresh "fixed" and acc = fresh "count" in
      let cells = IR.EVar (xs, sp) in
      let cell = fresh "cell" in
      (* Each record in a group table has its own wire schema, even
         when the user reads just one field of one element. *)
      let rec check_record value ty next =
        match ty with
        | IR.TRecord { fields; _ } ->
            List.fold_right (fun (index, (_, field_ty)) inner ->
              let v = fresh "component" in
              IR.ELet (v, field_ty, IR.EProject (value, index, sp),
                check_record (IR.EVar (v, sp)) field_ty inner, sp))
              (List.mapi (fun i field -> i, field) fields) next
        | _ -> next
      in
      let count =
        IR.EFold
          ({ IR.fold_coll = IR.UserList cells; IR.fold_acc_ty = IR.TInt;
             IR.fold_acc_init = IR.EInt (Z.zero, sp);
             IR.fold_acc = acc; IR.fold_elem = cell;
             IR.fold_index = fresh "index"; IR.fold_pred = None;
             IR.fold_body = check_record (IR.EVar (cell, sp)) et
               (IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp)) },
           sp)
      in
      IR.ELet
        (xs, ty, e,
         IR.EIf
           (IR.EBinop (IR.Eq, count, IR.EInt (Z.of_int n, sp), sp),
            cells, IR.EReject (ty, "CBL-CIR: fixed OCCURS count mismatch", sp), sp),
         sp)
  | _ -> e

let rec project_expr ?(raw_leaf = false) ?(check_tables = true) (sp : IR.span) (base_ty : IR.ty)
    (base_desc : data_description option) (rel : string list)
    (result_ty : IR.ty) (loc : Ast.loc) (subs : IR.expr list) (e : IR.expr) :
    IR.expr * IR.expr list =
  match rel with
  | [] -> (e, subs)
  | seg :: rest -> (
      let child_desc =
        match base_desc with
        | Some d -> List.find_opt (fun (c : data_description) -> same_name c.name seg) (Linkage_role.groups d.subordinates)
        | None -> None
      in
      match base_ty with
      | IR.TRecord { fields; _ } -> (
          let find_field nm =
            let rec go i = function
              | [] -> None
              | (n, t) :: tl -> if same_name n nm then Some (i, t) else go (i+1) tl
            in
            go 0 fields
          in
          (match child_desc with
           | Some cd when cd.redefines <> None && rest = [] ->
               let target = Option.get cd.redefines in
               (match find_field target with
                | Some (idx, ft) ->
                    let proj = IR.EProject (e, idx, sp) in
                    (convert_overlay sp proj ft result_ty loc, subs)
                | None -> fallback loc (Printf.sprintf "REDEFINES target %s not a field" target))
           | _ -> (
               match find_field seg with
               | Some (idx, _) when raw_leaf && rest = [] ->
                   let fields = IR.EUnop (IR.UnConstrFields, encode_data e base_ty sp, sp) in
                   let pos = IR.EInt (Z.of_int idx, sp) in
                   (with_option sp IR.TOpaqueData (IR.EListAt (fields, pos, sp))
                      IR.TOpaqueData "CBL-CIR: missing datum field" Fun.id, subs)
               | Some (idx, ft) ->
                   let proj = IR.EProject (e, idx, sp) in
                   project_expr ~raw_leaf ~check_tables sp ft child_desc rest result_ty loc subs proj
               | None ->
                   fallback loc (Printf.sprintf "field %s not in record type" seg))))
      | IR.TOption { elem; _ } ->
          let rem = ref subs in
          let e2 =
            with_option sp result_ty e elem "CBL-CIR: absent optional datum field"
              (fun v ->
                let x, r =
                  project_expr ~check_tables sp elem base_desc rel result_ty loc subs v
                in
                rem := r; x)
          in
          (e2, !rem)
      | IR.TList et -> (
          let e = match base_desc with
            | Some d when check_tables -> fixed_occurs_check sp d base_ty e
            | _ -> e in
          match subs with
          | [] ->
              (* Whole-table position: no subscript is pending at this
                 OCCURS level, so the field is projected from every
                 element and collected (in order) as a list. Scalar
                 positions never reach here (the source-table check
                 refuses them first). *)
              let xs = fresh "wholelist" and acc = fresh "wacc"
              and elem = fresh "welem" and fidx = fresh "widx" in
              let projected_ty = match result_ty with
                | IR.TList ty -> ty
                | _ -> fallback loc "expected a list for whole-table projection"
              in
              let projected, _rem =
                project_expr ~raw_leaf ~check_tables sp et base_desc
                  (seg :: rest) projected_ty loc [] (IR.EVar (elem, sp))
              in
              let folded =
                IR.EFold
                  ({ IR.fold_coll = IR.UserList (IR.EVar (xs, sp));
                     IR.fold_acc_ty = result_ty;
                     IR.fold_acc_init = IR.EListNil (projected_ty, sp);
                     IR.fold_acc = acc; IR.fold_elem = elem;
                     IR.fold_index = fidx; IR.fold_pred = None;
                     IR.fold_body =
                       IR.EListCons (projected, IR.EVar (acc, sp), sp) },
                   sp)
              in
              (IR.ELet (xs, base_ty, e, IR.EListRev (folded, sp), sp), [])
          | k :: tl ->
              let rem = ref tl in
              let zero_based =
                IR.EBinop (IR.Sub, k, IR.EInt (Z.one, sp), sp)
              in
              let e2 =
                with_option sp result_ty
                  (IR.EListAt (e, zero_based, sp)) et
                  "CBL-CIR: array index out of range"
                  (fun v ->
                    (* the element is taken; [seg] itself still has to
                       be projected into it *)
                    let x, r =
                      project_expr ~check_tables sp et base_desc (seg :: rest) result_ty loc tl v
                    in
                    rem := r; x)
              in
              (e2, !rem))
      | _ -> fallback loc (Printf.sprintf "field %s projected from non-record" seg))

let txinfo_accessor (sp : IR.span) (idx : int) (loc : Ast.loc) : IR.expr * IR.ty =
  match idx with
  | 0 -> (IR.ETxInputs sp, IR.TList IR.TOpaqueData)
  | 1 -> (IR.ETxRefInputs sp, IR.TList IR.TOpaqueData)
  | 2 -> (IR.ETxOutputs sp, IR.TList IR.TOpaqueData)
  | 3 -> (IR.ETxFee sp, IR.TInt)
  | 4 -> (IR.ETxMintData sp, IR.value_ty)
  | 5 -> (IR.ETxCerts sp, IR.TList IR.TOpaqueData)
  | 6 -> (IR.ETxWithdrawals sp, IR.TMap { key = IR.TOpaqueData; value = IR.TInt })
  | 7 -> (IR.EValidTime sp, IR.TOpaqueData)
  | 8 -> (IR.ETxSignatories sp, IR.TList IR.TBytes)
  | 9 -> (IR.ETxRedeemers sp, IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData })
  | 10 -> (IR.ETxDatums sp, IR.TMap { key = IR.THash32; value = IR.TOpaqueData })
  | 11 -> (IR.ETxId sp, IR.THash32)
  | 12 -> (IR.ETxVotes sp, IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData })
  | 13 -> (IR.ETxProposals sp, IR.TList IR.TOpaqueData)
  | _ -> fallback loc (Printf.sprintf "TxInfo field %d has no Cardano_ir accessor" idx)

let txinfo_field_index (ctx : ctx) (child : data_description) : int =
  match child.field_index with
  | Some n -> n
  | None ->
      let rec go i = function
        | [] -> -1
        | d :: tl -> if d == child then i else go (i+1) tl
      in
      let by_phys = go 0 ctx.txinfo_children in
      if by_phys >= 0 then by_phys
      else
        let rec go2 i = function
          | [] -> 0
          | (d : data_description) :: tl -> if same_name d.name child.name then i else go2 (i+1) tl
        in
        go2 0 ctx.txinfo_children

(* ------------------------------------------------------------------ *)
(* Operand lowering.                                                  *)
(* ------------------------------------------------------------------ *)

type oval = { oexpr : IR.expr; oty : IR.ty; oscale : int }

(* MAP-OF describes the entry binders, not the representation of the
   storage cell. Keep raw Data until iteration, including for nested maps. *)
let map_declaration ctx name =
  let rec ws entries =
    List.find_map (fun (e : data_entry node) ->
      match e.node with
      | DataDescription d when same_name d.name name -> d.map_of
      | DataDescription d -> ws d.subordinates
      | ConditionName _ -> None) entries
  in
  let decl =
    match ws ctx.prog.data.node.working_storage with
    | Some d -> Some d
    | None ->
        List.find_map (fun (_, (d : data_description), _) ->
          if same_name d.name name then d.map_of else None) (linkage_paths ctx)
  in
  decl

let iteration_map env name mv loc =
  let decl = map_declaration env.ctx name in
  let entry_ty = function
    | MapBytestring -> IR.TBytes | MapInteger -> IR.TInt | MapData -> IR.TOpaqueData
  in
  match decl with
  | None -> fallback loc ("PERFORM VARYING requires MAP-OF on " ^ name)
  | Some d ->
      let ty = IR.TMap {key = entry_ty d.key_type; value = entry_ty d.value_type} in
      if IR.equal_ty mv.oty ty then mv
      else
        let sp = sp_of loc in
        let wire = encode_data mv.oexpr mv.oty sp in
        { oexpr = IR.EUnop (IR.DecodeData ty, wire, sp); oty = ty; oscale = 0 }


let bytes_coerce (sp : IR.span) (e : IR.expr) (from_ty : IR.ty) (to_ty : IR.ty) :
    IR.expr =
  if IR.equal_ty from_ty to_ty then e
  else if IR.is_bytes_like from_ty && IR.is_bytes_like to_ty then
    if to_ty = IR.TBytes then IR.EUnop (IR.UnBData, encode_data e from_ty sp, sp)
    else e
  else e

let seg_index (path : string list) (nm : string option) : int option =
  match nm with
  | None -> None
  | Some n ->
      let rec go i = function
        | [] -> None
        | s :: tl -> if same_name s n then Some i else go (i + 1) tl
      in
      go 0 path

let drop_n n l =
  let rec go n l =
    if n <= 0 then l
    else match l with [] -> [] | _ :: tl -> go (n - 1) tl
  in
  go n l

(* A tagged leaf can be represented by opaque Data in expressions, but
   decoding must still enforce the constructor declared in LINKAGE. *)
let logical_payload sp shape ty expr =
  if IR.equal_ty shape ty then expr else encode_data expr shape sp

let optional_datum (ctx : ctx) =
  match ctx.prog.identification.node.script_purpose, ctx.datum_desc with
  | Named Spending, Some d -> d.optional_item
  | _ -> false

let purpose_payload_ty (ctx : ctx) =
  if optional_datum ctx then
    IR.TOption { some_tag = 0; none_tag = 1; elem = ctx.datum_shape_ty }
  else ctx.datum_shape_ty

(* Linkage_role.datum names the purpose payload even for non-spending
   scripts. Only Spending carries a Maybe datum. Preserve the wrapper
   until an actual read, since IS OMITTED can accept its None arm. *)
let purpose_payload (ctx : ctx) sp =
  let decode raw =
    match purpose_payload_ty ctx with
    | IR.TOpaqueData -> raw
    | ty -> IR.EUnop (IR.DecodeData ty, raw, sp)
  in
  match ctx.prog.identification.node.script_purpose with
  | Named Spending when
      (match ctx.datum_desc with
       | Some {usage = Some Data; optional_item = false; tag = None; subordinates = []; _} ->
           Linkage_role.si_tagged ctx.prog.data.node.linkage_records ctx.pieces
       | _ -> false) ->
      (* A plain Data field in tagged ScriptInfo names the raw Maybe
         cell. Only OPTIONAL declares a payload to unwrap here. *)
      IR.EScriptInfoArg (IR.SISpendingDatum, sp)
  | Named Spending when optional_datum ctx ->
      decode (IR.EScriptInfoArg (IR.SISpendingDatum, sp))
  | Named Spending -> IR.EDatum (ctx.datum_shape_ty, sp)
  | Named Minting -> decode (IR.EScriptSubject sp)
  | Named Certifying -> decode (IR.EScriptInfoArg (IR.SICert, sp))
  | Named Proposing -> decode (IR.EScriptInfoArg (IR.SIProposal, sp))
  | Named Voting -> decode (IR.EScriptInfoArg (IR.SIVoter, sp))
  | Named Rewarding -> decode (IR.EScriptInfoArg (IR.SIRewardCred, sp))
  | Any_purpose | No_context ->
      fallback ctx.prog.identification.loc "unfixed ScriptInfo payload"

let bound_payload env sp =
  match env.datum_var with
  | Some dv -> IR.EVar (dv, sp)
  | None -> purpose_payload env.ctx sp

(* ---- Deep TxInfo projection -------------------------------------- *)
(* A FIELD-INDEX group may expose rows of the input lists or the
   flattened mint map. For other groups use the declared positional
   layout. Field names cannot introduce ledger values such as a clock. *)
let child_position (grp : data_description) (leaf : data_description) :
    int option =
  let rec go i = function
    | [] -> None
    | (c : data_description) :: tl ->
        if c == leaf then Some i else go (i + 1) tl
  in
  go 0 (Linkage_role.groups grp.subordinates)

(* Flattened Value element [k] (1-based) of the mint, projected to the
   declared leaf at [pos] (0 policy, 1 token name, 2 quantity). Walks
   the outer/inner maps in encoding order counting flattened assets;
   an index past the last asset rejects. *)
let mint_flattened_leaf (sp : IR.span) (loc : Ast.loc) (k : IR.expr)
    (pos : int) (leaf_ty : IR.ty) : IR.expr =
  let acc_ty =
    IR.TRecord
      { name = "CBMINTSEL"; constr_tag = 0; arity = IR.Exact_arity;
        fields =
          [ ("left", IR.TInt); ("found", IR.TBool); ("pol", IR.TBytes);
            ("nam", IR.TBytes); ("qty", IR.TInt) ] }
  in
  let mkacc (left, found, pol, nam, qty) =
    IR.EMakeRecord (acc_ty, [ left; found; pol; nam; qty ], sp)
  in
  let proj_of acc idx = IR.EProject (IR.EVar (acc, sp), idx, sp) in
  let oacc = fresh "mintacc" and opol = fresh "mintpol" in
  let iacc = fresh "mintinner" and inam = fresh "mintnam" and iqv = fresh "mintqty" in
  (* The inner fold runs over the outer fold's value binder [ovalb]
     with the outer accumulator as its init seed. *)
  let ovalb = fresh "mintoval" in
  let inner_init =
    mkacc (proj_of oacc 0, proj_of oacc 1, proj_of oacc 2, proj_of oacc 3,
           proj_of oacc 4)
  in
  let inner_fold =
    IR.EMapFold
      ({ IR.map_fold_map = IR.EVar (ovalb, sp);
        IR.map_fold_acc_ty = acc_ty;
        IR.map_fold_acc_init = inner_init;
        IR.map_fold_acc = iacc;
        IR.map_fold_key = inam;
        IR.map_fold_value = iqv;
        IR.map_fold_body =
          IR.EIf (proj_of iacc 1, IR.EVar (iacc, sp),
            IR.EIf
              (IR.EBinop (IR.Eq, proj_of iacc 0, IR.EInt (Z.one, sp), sp),
               mkacc
                 (IR.EBinop (IR.Sub, proj_of iacc 0, IR.EInt (Z.one, sp), sp),
                  IR.EBool (true, sp), IR.EVar (opol, sp),
                  IR.EVar (inam, sp), IR.EVar (iqv, sp)),
               mkacc
                 (IR.EBinop (IR.Sub, proj_of iacc 0, IR.EInt (Z.one, sp), sp),
                  proj_of iacc 1, proj_of iacc 2, proj_of iacc 3,
                  proj_of iacc 4),
               sp),
            sp) }, sp)
  in
  let outer_body =
    IR.EIf (proj_of oacc 1, IR.EVar (oacc, sp), inner_fold, sp)
  in
  let init =
    mkacc (k, IR.EBool (false, sp), IR.EBytes (Bytes.of_string "", sp),
           IR.EBytes (Bytes.of_string "", sp), IR.EInt (Z.zero, sp))
  in
  let fold_e =
    IR.EMapFold
      ({ IR.map_fold_map = IR.ETxMintData sp;
         IR.map_fold_acc_ty = acc_ty;
         IR.map_fold_acc_init = init;
         IR.map_fold_acc = oacc;
         IR.map_fold_key = opol;
         IR.map_fold_value = ovalb;
         IR.map_fold_body = outer_body }, sp)
  in
  let res = fresh "mintres" in
  ignore loc;
  IR.ELet
    (res, acc_ty, fold_e,
     IR.EIf (IR.EProject (IR.EVar (res, sp), 1, sp),
       (* record fields after (left, found) are (pol, nam, qty) *)
       IR.EProject (IR.EVar (res, sp), pos + 2, sp),
       IR.EReject (leaf_ty, "CBL-CIR: minted asset index out of range", sp),
       sp),
     sp)

(* Deep TxInfo read: [rel] has at least two segments below the role.
   Returns [None] when no authentic traversal applies (the caller then
   refuses with the deeper-than-field fallback). *)
let txinfo_deep_value (ctx : ctx) (sp : IR.span) (loc : Ast.loc)
    (rel : string list) (subs : IR.expr list) : (oval * IR.expr list) option =
  let rec descs_of (starts : data_description list) (segs : string list) :
      data_description list option =
    match segs with
    | [] -> Some []
    | seg :: rest -> (
        match List.find_opt (fun (d : data_description) -> same_name d.name seg) starts with
        | None -> None
        | Some d -> (
            match descs_of (Linkage_role.groups d.subordinates) rest with
            | None -> None
            | Some tl -> Some (d :: tl)))
  in
  let field_group (grp : data_description) (leaf : data_description) :
      (oval * IR.expr list) option =
    match (grp.field_index, subs) with
    | Some 4, k :: tl when grp.occurs <> None -> (
        match child_position grp leaf with
        | Some pos when pos <= 2 ->
            let lty, lsc = ty_of_desc leaf in
            Some
              ( { oexpr = mint_flattened_leaf sp loc k pos lty;
                  oty = lty; oscale = lsc },
                tl )
        | _ -> None)
    | Some idx, k :: tl when idx = 0 || idx = 1 -> (
        match child_position grp leaf with
        | Some pos when pos <= 1 -> (
            let proj =
              if pos = 0 then IR.InOutRefTxId else IR.InOutRefIdx
            in
            let _, lsc = ty_of_desc leaf in
            let e, _ = txinfo_accessor sp idx loc in
            let oty =
              if pos = 0 then IR.THash32 else IR.TInt
            in
            let elem =
              with_option sp oty
                (IR.EListAt
                   (e, IR.EBinop (IR.Sub, k, IR.EInt (Z.one, sp), sp), sp))
                IR.TOpaqueData "CBL-CIR: array index out of range"
                (fun el -> IR.ETxInProj (proj, el, sp))
            in
            Some ({ oexpr = elem; oty; oscale = lsc }, tl))
        | _ -> None)
    | _ -> None
  in
  let record_field grp tail =
    let idx = txinfo_field_index ctx grp in
    let raw, field_ty = txinfo_accessor sp idx loc in
    let declared, _ = ty_of_desc grp in
    match declared with
    | IR.TRecord _ ->
        let base = IR.EUnop (IR.DecodeData declared, encode_data raw field_ty sp, sp) in
        let ty, oscale = ty_at_path subs declared (Some grp) tail loc in
        let oexpr, rem = project_expr sp declared (Some grp) tail ty loc subs base in
        Some ({ oexpr; oty = ty; oscale }, rem)
    | _ -> None
  in
  match descs_of ctx.txinfo_children rel, rel with
  | Some [ grp; leaf ], _ :: tail -> (
      match field_group grp leaf with
      | Some v -> Some v
      | None -> record_field grp tail)
  | Some (grp :: _), _ :: tail -> record_field grp tail
  | _ -> None

(* Datum views preserve the on-chain position of every field. Compare
   physical layouts independently of source names, then translate each
   requested child by its position, including intervening FILLERs. *)
let rec same_layout ~root (a : data_description) (b : data_description) =
  let fields = Linkage_role.groups in
  let xs = fields a.subordinates and ys = fields b.subordinates in
  a.picture = b.picture && a.usage = b.usage &&
  Option.map fst a.occurs = Option.map fst b.occurs &&
  a.occurs_dynamic = b.occurs_dynamic && a.optional_item = b.optional_item &&
  a.map_of = b.map_of && Option.map fst a.tag = Option.map fst b.tag &&
  a.declared_type = b.declared_type && a.field_index = b.field_index &&
  (root || Option.map upper a.redefines = Option.map upper b.redefines) &&
  List.length xs = List.length ys && List.for_all2 (same_layout ~root:false) xs ys

let check_alias_layout loc alias base =
  if not (same_layout ~root:true alias base) then
    Cabol_cps.Transform_error.raise_located (Some loc) (Printf.sprintf
      "error: REDEFINES alias %s of datum group %s has a different layout. Declare the same fields in the same order."
      alias.name base.name)

let datum_storage_path ctx loc path =
  let rec translate (a : data_description) (b : data_description) = function
    | [] -> []
    | seg :: rest ->
        let children = Linkage_role.groups in
        let pairs = List.combine (children a.subordinates) (children b.subordinates) in
        match List.find_opt (fun ((d : data_description), _) -> same_name d.name seg) pairs with
        | None -> fallback loc ("unknown REDEFINES field " ^ seg)
        | Some (x,y) -> y.name :: translate x y rest
  in
  match path, ctx.pieces.script_info, ctx.datum_desc with
  | si :: name :: rest, Some root, Some base when same_name si root ->
      let children = Linkage_role.si_child_descs ctx.prog.data.node.linkage_records ctx.pieces in
      (match List.find_opt (fun (d : data_description) -> same_name d.name name &&
          Option.fold ~none:false ~some:(same_name base.name) d.redefines) children with
       | Some alias ->
           check_alias_layout loc alias base;
           si :: base.name :: translate alias base rest
       | None -> path)
  | _ -> path

let linkage_value ?(raw_leaf = false) ~qualified ~subs (env : env) (path : string list)
    (desc : data_description) (loc : Ast.loc) : oval * IR.expr list =
  let ctx = env.ctx in
  let sp = sp_of loc in
  (* A selected reference input is a top-level LINKAGE record bound by
     the entry wrapper; project fields from its decoded datum. *)
  let selected : (oval * IR.expr list) option =
    match path with
    | hd :: _ -> (
        (* Linkage paths strip the 01 record name, so a selected
           record's fields arrive as [field] paths; match by the
           description's physical membership in the record (or by
           the record name when the whole record is addressed). *)
        let in_sel (s : ref_input_sel) =
          match s.ri_desc with
          | None -> same_name s.ri_name hd
          | Some root ->
              let rec mem (d : data_description) =
                d == desc
                || List.exists mem (Linkage_role.groups d.subordinates)
              in
              same_name s.ri_name hd || mem root
        in
        match List.find_opt in_sel ctx.ref_inputs with
        | None -> None
        | Some sel -> (
            match List.assoc_opt (upper sel.ri_name) env.ref_vars with
            | None ->
                fallback loc
                  (Printf.sprintf "selected reference input %s is not bound"
                     sel.ri_name)
            | Some var ->
                let rel =
                  if same_name sel.ri_name hd && List.exists (same_name hd) path
                     && (match path with [ p ] -> same_name p hd | _ -> false)
                  then []
                  else if same_name sel.ri_name hd then List.tl path
                  else path
                in
                let ty, sc = ty_at_path subs sel.ri_ty sel.ri_desc rel loc in
                let base =
                  logical_payload sp sel.ri_shape_ty sel.ri_ty (IR.EVar (var, sp))
                in
                let e, rem = project_expr sp sel.ri_ty sel.ri_desc rel ty loc subs base in
                Some ({ oexpr = fixed_occurs_check sp desc ty e;
                        oty = ty; oscale = sc }, rem)))
    | [] -> None
  in
  match selected with
  | Some oval -> oval
  | None -> (
  let path = datum_storage_path ctx loc path in
  match seg_index path ctx.pieces.datum with
  | Some i ->
      let rel = drop_n (i + 1) path in
      let payload = bound_payload env sp in
      if qualified && rel = [] && optional_datum ctx then
        (* The qualified ScriptInfo field is the wire Maybe cell.
           The unqualified datum role and its children read the payload. *)
        ( { oexpr = encode_data payload (purpose_payload_ty ctx) sp;
            oty = IR.TOpaqueData; oscale = 0 },
          subs )
      else
        let ty, sc = ty_at_path subs ctx.datum_ty ctx.datum_desc rel loc in
        let unwrapped =
          match env.datum_rec with
          | Some record -> IR.EVar (record, sp)
          | None when optional_datum ctx ->
              with_option sp ctx.datum_shape_ty payload ctx.datum_shape_ty
                "CBL-CIR: absent datum" Fun.id
          | None -> payload
        in
        let base = logical_payload sp ctx.datum_shape_ty ctx.datum_ty unwrapped in
        let e0, rem =
          (* The declared datum schema descends into a tagged group
             or a static table. A plain linkage group projects only
             the row addressed by the program. Its index is checked
             below even when there is no whole-table schema check. *)
          let check_tables = Option.fold ~none:false ~some:(scope_recurses_d true)
              ctx.datum_desc in
          project_expr ~raw_leaf ~check_tables sp ctx.datum_ty ctx.datum_desc rel ty loc subs base
        in
        let ty, sc = if raw_leaf then IR.TOpaqueData, 0 else ty, sc in
        ( { oexpr = fixed_occurs_check sp desc ty e0; oty = ty; oscale = sc },
          rem )
  | None -> (
      match seg_index path ctx.pieces.redeemer with
      | Some i ->
          let rel = drop_n (i + 1) path in
          let ty, sc = ty_at_path subs ctx.redeemer_ty ctx.redeemer_desc rel loc in
          let base =
            match env.redeemer_var with
            | Some rv -> IR.EVar (rv, sp)
            | None -> IR.ERedeemer (ctx.redeemer_shape_ty, sp)
          in
          let base = logical_payload sp ctx.redeemer_shape_ty ctx.redeemer_ty base in
          let e0, rem =
            project_expr sp ctx.redeemer_ty ctx.redeemer_desc rel ty loc subs base
          in
          ( { oexpr = fixed_occurs_check sp desc ty e0; oty = ty; oscale = sc },
            rem )
      | None -> (
          match seg_index path ctx.pieces.txinfo with
          | Some i -> (
              let rel = drop_n (i + 1) path in
              (* True linkage shape: a FIELD-INDEX group read through
                 its own piece name (e.g. SCR-INPUTS) denotes that
                 TxInfo field itself, not the whole TxInfo. *)
              let rel =
                match rel with
                | [] -> (
                    match List.rev path with
                    | terminal :: _ -> (
                        match
                          List.find_opt
                            (fun (p, d, _) ->
                              suffix_match [ terminal ] p
                              && d.field_index <> None)
                            (linkage_paths ctx)
                        with
                        | Some (_, d, _) -> [ d.name ]
                        | None -> [])
                    | [] -> [])
                | r -> r
              in
              match rel with
              | [ field ] -> (
                  match
                    (match
                       List.find_opt
                         (fun (d : data_description) -> same_name d.name field)
                         ctx.txinfo_children
                     with
                     | Some _ as found -> found
                     | None ->
                         List.find_map
                           (fun (p, d, _) ->
                             if suffix_match [ field ] p then Some d else None)
                           (linkage_paths ctx))
                  with
                  | Some child ->
                      (* A subscripted leaf under a FIELD-INDEX group
                         (SIG under SIGNATORIES) indexes the group's
                         TxInfo list; the subscript is consumed by the
                         caller over that list. *)
                      let idx, force_list =
                        match subs, child.field_index with
                        | _ :: _, None -> (
                            match List.rev path with
                            | _ :: parent_name :: _ -> (
                                match
                                  List.find_map
                                    (fun (p, d, _) ->
                                      if suffix_match [ parent_name ] p
                                      then d.field_index
                                      else None)
                                    (linkage_paths ctx)
                                with
                                | Some pidx -> (pidx, true)
                                | None -> (txinfo_field_index ctx child, false))
                            | _ -> (txinfo_field_index ctx child, false))
                        | _ -> (txinfo_field_index ctx child, false)
                      in
                      let e, ty = txinfo_accessor sp idx loc in
                      let cty, csc = ty_of_desc child in
                      let compatible =
                        IR.equal_ty ty cty
                        || (IR.is_int_like ty && IR.is_int_like cty)
                        || (IR.is_bytes_like ty && IR.is_bytes_like cty)
                      in
                      let collection =
                        match ty, cty with
                        | IR.TList _, IR.TList _ | IR.TMap _, IR.TMap _ -> true
                        | _ -> false
                      in
                      let value =
                      if force_list then
                        (match ty with
                         | IR.TList _ -> { oexpr = e; oty = ty; oscale = 0 }
                         | _ -> { oexpr = e; oty = ty; oscale = csc })
                      else if compatible || collection then
                        { oexpr = e; oty = ty; oscale = csc }
                      else if IR.is_int_like cty then
                        (* Declared integer child over a Data-valued
                           TxInfo field: the legacy binding hands the
                           raw field Data to the integer read, which
                           unwraps it as an integer and faults on any
                           non-integer Data. Encode then unwrap so the
                           typed read faults the same way. *)
                        { oexpr =
                            rescale_int
                              (IR.EUnop (IR.UnIData, encode_data e ty sp, sp))
                              0 csc sp;
                          oty = cty; oscale = csc }
                      else if IR.is_bytes_like cty then
                        let raw_bytes =
                          IR.EUnop (IR.UnBData, encode_data e ty sp, sp)
                        in
                        let bytes_e =
                          match cty with
                          | IR.THash28 ->
                              IR.ETernop
                                ( IR.SliceBytes, IR.EInt (Z.zero, sp),
                                  IR.EInt (Z.of_int 28, sp), raw_bytes, sp )
                          | IR.THash32 | IR.TAssetName ->
                              IR.ETernop
                                ( IR.SliceBytes, IR.EInt (Z.zero, sp),
                                  IR.EInt (Z.of_int 32, sp), raw_bytes, sp )
                          | _ -> raw_bytes
                        in
                        { oexpr =
                            (if IR.equal_ty cty IR.TBytes then bytes_e
                             else
                               IR.EUnop
                                 ( IR.DecodeData cty,
                                   IR.EUnop (IR.BData, bytes_e, sp), sp ));
                          oty = cty; oscale = 0 }
                      else
                        { oexpr = encode_data e ty sp;
                          oty = IR.TOpaqueData; oscale = 0 }
                      in
                      (value, subs)
                  | None -> fallback loc (Printf.sprintf "unknown TxInfo field %s" field))
              | [] ->
                  (* Bare TxInfo piece (no FIELD-INDEX): the whole
                     TxInfo Data, ScriptContext field 0. *)
                  let fields =
                    IR.EUnop (IR.UnConstrFields, IR.EScriptContext sp, sp)
                  in
                  let value =
                    with_option sp IR.TOpaqueData
                      (IR.EListAt (fields, IR.EInt (Z.zero, sp), sp))
                      IR.TOpaqueData "CBL-CIR: TxInfo missing"
                      (fun x -> x)
                  in
                  ({ oexpr = value; oty = IR.TOpaqueData; oscale = 0 }, subs)
              | _ -> (
                  match txinfo_deep_value ctx sp loc rel subs with
                  | Some v -> v
                  | None -> fallback loc "deeper-than-field TxInfo projection"))
          | None -> (
              match seg_index path ctx.pieces.script_info with
              | Some i -> (
                  let rel = drop_n (i + 1) path in
                  match rel with
                  | [] -> ({ oexpr = IR.EScriptInfo sp; oty = IR.TOpaqueData; oscale = 0 }, subs)
                  | seg :: sub when String.contains (upper seg) 'R'
                                         && String.contains (upper seg) 'E'
                                         && String.contains (upper seg) 'F' -> (
                      (* SPENDING-REF group: TxOutRef Data fields. *)
                      let base = IR.EOwnTxOutRef sp in
                      match sub with
                      | [] -> ({ oexpr = base; oty = IR.TOpaqueData; oscale = 0 }, subs)
                      | fname :: _ ->
                          let paths = linkage_paths ctx in
                          let gdesc =
                            match List.find_opt (fun (pth, _, _) -> suffix_match [ seg ] pth) paths with
                            | Some (_, d, _) -> Some d
                            | None -> None
                          in
                          (match gdesc with
                           | None -> fallback loc (Printf.sprintf "SPENDING-REF group %s not declared" seg)
                           | Some gd ->
                               let kids = Linkage_role.groups gd.subordinates in
                               (match (let rec findi i = function [] -> None | (k : data_description) :: tl -> if same_name k.name fname then Some (i, k) else findi (i+1) tl in findi 0 kids) with
                                | None -> fallback loc (Printf.sprintf "SPENDING-REF field %s not declared" fname)
                                | Some (fidx, fdesc) ->
                                    let fty, fsc = ty_of_desc fdesc in
                                    let fields = IR.EUnop (IR.UnConstrFields, base, sp) in
                                    let fdata =
                                      with_option sp IR.TOpaqueData
                                        (IR.EListAt (fields, IR.EInt (Z.of_int fidx, sp), sp))
                                        IR.TOpaqueData "CBL-CIR: TxOutRef field out of range"
                                        (fun x -> x)
                                    in
                                    let e =
                                      if IR.is_bytes_like fty then
                                        (if fty = IR.TBytes then IR.EUnop (IR.UnBData, fdata, sp) else IR.EUnop (IR.DecodeData fty, IR.EUnop (IR.BData, IR.EUnop (IR.UnBData, fdata, sp), sp), sp))
                                      else if IR.is_int_like fty then
                                        rescale_int (IR.EUnop (IR.UnIData, fdata, sp)) 0 fsc sp
                                      else fdata
                                    in
                                    ({ oexpr = e; oty = fty; oscale = fsc }, subs))))
                  | seg :: _ ->
                      fallback loc (Printf.sprintf "SCRIPT-INFO field %s outside the datum role" seg))
              | None ->
                  fallback loc
                    (Printf.sprintf "LINKAGE %s outside datum/redeemer/txinfo/script-info roles"
                       (String.concat " OF " path))))))

let param_ty (ctx : ctx) (name : string) : IR.ty =
  match find_ws ctx name with
  | Some leaf -> leaf.wty
  | None -> (
      let paths = linkage_paths ctx in
      match List.find_opt (fun (p, _, _) -> same_name (List.hd (List.rev p)) name) paths with
      | Some (_, d, _) -> fst (ty_of_desc d)
      | None -> IR.TOpaqueData)

let vals_lookup (env : env) (name : string) : (IR.expr * IR.ty * int) option =
  match List.find_opt (fun (n, _, _, _) -> (String.equal n name || String.equal n (upper name))) env.vals with
  | Some (_, e, ty, sc) -> Some (e, ty, sc)
  | None -> None

let rec vals_set (env : env) (name : string) (v : IR.expr * IR.ty * int) : env =
  let up = upper name in
  { env with expired_entries = List.filter ((<>) up) env.expired_entries;
             vals = (up, fst3 v, snd3 v, thd3 v) :: List.filter (fun (n, _, _, _) -> n <> up) env.vals }
and fst3 (a, _, _) = a
and snd3 (_, b, _) = b
and thd3 (_, _, c) = c

let select_literal (ctx : ctx) (name : string) : select_stmt option =
  let all =
    ctx.prog.environment.node.reference_scripts
    @ ctx.prog.environment.node.reference_inputs
  in
  let sel_name = function
    | SelectScript (n, _) -> n
    | SelectKeyHash (n, _) -> n
    | SelectBytes (n, _, _) -> n
    | SelectData (n, _) -> n
    | SelectAddress (n, _, _) -> n
    | SelectUtxo (n, _) -> n
    | SelectReferenceInput (n, _, _) -> n
  in
  List.find_opt (fun st -> same_name (sel_name st) name) all

let hex_bytes_of_string (loc : Ast.loc) (s : string) : Bytes.t =
  let n = String.length s in
  if n mod 2 <> 0 then fallback loc "odd-length hex literal in SELECT";
  let digit c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> fallback loc "non-hex character in SELECT hash literal"
  in
  let out = Bytes.make (n / 2) '\000' in
  for i = 0 to n / 2 - 1 do
    Bytes.set out i (Char.chr ((digit s.[2*i] * 16) + digit s.[2*i+1]))
  done;
  out

let select_value (ctx : ctx) (name : string) (sp : IR.span) (loc : Ast.loc) : oval =
  ignore ctx;
  match select_literal ctx name with
  | Some (SelectScript (_, lit)) ->
      { oexpr = IR.EBytes (hex_bytes_of_string loc lit, sp); oty = IR.THash28; oscale = 0 }
  | Some (SelectKeyHash (_, lit)) ->
      { oexpr = IR.EBytes (hex_bytes_of_string loc lit, sp); oty = IR.THash28; oscale = 0 }
  | Some (SelectBytes (_, SelectDatumHash, lit)) ->
      { oexpr = IR.EBytes (hex_bytes_of_string loc lit, sp); oty = IR.THash32; oscale = 0 }
  | Some (SelectBytes (_, SelectPolicyId, lit)) ->
      { oexpr = IR.EBytes (hex_bytes_of_string loc lit, sp); oty = IR.THash28; oscale = 0 }
  | Some (SelectBytes (_, _, lit)) ->
      { oexpr = IR.EBytes (Bytes.of_string lit, sp); oty = IR.TBytes; oscale = 0 }
  | Some (SelectUtxo (_, lit)) ->
      (* UTXO-REFERENCE "<32-byte tx hash hex>#<index>": the TxOutRef
         Data [Constr 0 [B hash, I index]] the legacy SELECT binds. *)
      (match String.split_on_char '#' lit with
       | [ hx; idx ] -> (
           match int_of_string_opt idx with
           | Some i ->
               let nil = IR.EListNil (IR.TOpaqueData, sp) in
               let fields =
                 IR.EListCons (IR.EUnop (IR.BData, IR.EBytes (hex_bytes_of_string loc hx, sp), sp),
                   IR.EListCons (IR.EUnop (IR.IData, IR.EInt (Z.of_int i, sp), sp), nil, sp), sp)
               in
               { oexpr = IR.EBinop (IR.ConstrData, IR.EInt (Z.zero, sp), fields, sp);
                 oty = IR.TOpaqueData; oscale = 0 }
           | None -> fallback loc "malformed UTXO-REFERENCE index in SELECT")
       | _ -> fallback loc "malformed UTXO-REFERENCE in SELECT")
  | Some (SelectData (_, lit)) ->
      { oexpr = IR.EUnop (IR.BData, IR.EBytes (Bytes.of_string lit, sp), sp);
        oty = IR.TOpaqueData; oscale = 0 }
  | Some (SelectAddress (_, kind, lit)) ->
      (* Address Data: Constr 0 [payment credential, Nothing stake]. *)
      let tag = match kind with SelectKeyAddress -> 0 | SelectScriptAddress -> 1 in
      let nil = IR.EListNil (IR.TOpaqueData, sp) in
      let cred =
        IR.EBinop (IR.ConstrData, IR.EInt (Z.of_int tag, sp),
                   IR.EListCons (IR.EUnop (IR.BData, IR.EBytes (hex_bytes_of_string loc lit, sp), sp), nil, sp), sp)
      in
      let nothing = IR.EBinop (IR.ConstrData, IR.EInt (Z.one, sp), nil, sp) in
      let addr_fields = IR.EListCons (cred, IR.EListCons (nothing, nil, sp), sp) in
      { oexpr = IR.EBinop (IR.ConstrData, IR.EInt (Z.zero, sp), addr_fields, sp);
        oty = IR.TOpaqueData; oscale = 0 }
  | Some _ -> fallback loc (Printf.sprintf "SELECT %s kind not yet lowered" name)
  | None -> fallback loc (Printf.sprintf "SELECT %s not declared" name)

(* ------------------------------------------------------------------ *)
(* Purpose gates for the ScriptInfo identity names and the            *)
(* own-script / rewarding CALL forms. Mirrors the legacy CPS law    *)
(* ([require_scriptinfo_name_purpose], [ic_require_own_identity_     *)
(* purpose], [xr_require_rewarding]): identity is context-derived    *)
(* only (FAM-2), so a wrong-purpose read is a located compile-time   *)
(* reject naming the owning purpose, never a substitution. Checks    *)
(* are typed on the declared [script_purpose]; [Any_purpose] and     *)
(* [No_context] lower as SPENDING except inside a MATCHING dispatch  *)
(* arm on the script-info item, where the arm tag guards the read.   *)
(* ------------------------------------------------------------------ *)

let purpose_spelling : script_purpose -> string = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

let purpose_spelling_title : script_purpose -> string = function
  | Spending -> "Spending"
  | Minting -> "Minting"
  | Certifying -> "Certifying"
  | Rewarding -> "Rewarding"
  | Voting -> "Voting"
  | Proposing -> "Proposing"

let lowering_purpose (ctx : ctx) : script_purpose =
  match ctx.prog.identification.node.script_purpose with
  | Named p -> p
  | No_context | Any_purpose -> Spending

(* Canonical CURRENT-* spelling, owning purpose, short description. *)
let scriptinfo_name_purposes : (string * script_purpose * string) list =
  [ ("CURRENT-POLICY-ID", Minting, "policy id");
    ("CURRENT-SPENDING-UTXO", Spending, "spent UTXO reference");
    ("CURRENT-STAKE-CRED", Rewarding, "stake credential");
    ("CURRENT-STAKE-CREDENTIAL", Rewarding, "stake credential");
    ("CURRENT-CERTIFICATE", Certifying, "governed certificate");
    ("CURRENT-CERT-INDEX", Certifying, "certificate index");
    ("CURRENT-VOTER", Voting, "voter");
    ("CURRENT-PROPOSAL", Proposing, "governance proposal");
    ("CURRENT-PROPOSAL-INDEX", Proposing, "proposal index") ]

let require_scriptinfo_name_purpose (env : env) (name : string)
    (loc : Ast.loc) : unit =
  let want = upper name in
  match
    List.find_map
      (fun (n, owner, desc) ->
         if want = n then Some (owner, desc) else None)
      scriptinfo_name_purposes
  with
  | None -> ()
  | Some (owner, desc) -> (
      let ctx = env.ctx in
      match ctx.prog.identification.node.script_purpose with
      | Named _ when owner = lowering_purpose ctx -> ()
      | Named _ ->
          Call_diagnostics.raise_located loc
            (Printf.sprintf
               "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
                ScriptInfo); %s ScriptInfo carries no %s"
               want (purpose_spelling owner) desc
               (purpose_spelling_title owner)
               (purpose_spelling (lowering_purpose ctx))
               desc)
      | No_context when ctx.pieces.context = None ->
          fallback loc
            (Printf.sprintf
               "%s is a purpose-specific ScriptInfo name, but this program \
                declares no SCRIPT-PURPOSE and no LINKAGE context (R1), so \
                it cannot read the script info."
               want)
      | No_context when owner = Spending -> ()
      | No_context ->
          fallback loc
            (Printf.sprintf
               "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
                ScriptInfo); Spending ScriptInfo carries no %s"
               want (purpose_spelling owner) desc
               (purpose_spelling_title owner)
               desc)
      | Any_purpose when env.si_match -> ()
      | Any_purpose ->
          fallback loc
            (Printf.sprintf
               "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
                ScriptInfo); under SCRIPT-PURPOSE. ANY. a purpose-specific \
                name is allowed only inside an EVALUATE MATCHING \
                <script-info item> WHEN CONSTR arm."
               want (purpose_spelling owner) desc
               (purpose_spelling_title owner)))

let ic_require_own_identity_purpose (ctx : ctx) (loc : Ast.loc)
    (form_name : string) : unit =
  let purpose = lowering_purpose ctx in
  match purpose with
  | Spending | Minting | Rewarding -> ()
  | Certifying | Voting | Proposing ->
      Call_diagnostics.raise_located loc
        (Printf.sprintf
           "%s requires a purpose whose ScriptInfo carries the running \
            script's own credential (SPENDING, MINTING or REWARDING); \
            %s ScriptInfo carries no own credential"
           form_name (purpose_spelling purpose))

let xr_require_rewarding (ctx : ctx) (loc : Ast.loc) (form_name : string) :
    unit =
  match lowering_purpose ctx with
  | Rewarding -> ()
  | other ->
      Call_diagnostics.raise_located loc
        (Printf.sprintf
           "%s requires SCRIPT-PURPOSE. REWARDING. (the stake credential \
            exists only in Rewarding ScriptInfo); %s ScriptInfo carries \
            no reward credential"
           form_name (purpose_spelling other))

(* First element of a fixed column list; faults on an empty list. *)
let head_list_value (sp : IR.span) (e : IR.expr) (result_ty : IR.ty)
    (msg : string) : IR.expr =
  let hv = fresh "head" and tv = fresh "tail" in
  IR.EMatchList
    ({ IR.ml_list = e;
       IR.ml_nil = IR.EReject (result_ty, msg, sp);
       IR.ml_head = hv;
       IR.ml_tail = tv;
       IR.ml_cons = IR.EVar (hv, sp) }, sp)

let ident_value (env : env) (name : string) (loc : Ast.loc) : oval =
  let ctx = env.ctx in
  let sp = sp_of loc in
  let up = upper name in
  match vals_lookup env name with
  | Some (e, ty, sc) -> { oexpr = e; oty = ty; oscale = sc }
  | None -> (
      match find_alias ctx name with
      | Some (_, (idx, base_ty, alias_ty, asc, _, window)) ->
          let base_leaf = List.nth ctx.ws idx in
          (match vals_lookup env base_leaf.wname with
           | Some (base, _, _) -> (
               match base_ty with
               | IR.TList elem_ty when base_leaf.wpath <> [] ->
                   (* REDEFINES of a subordinate of a fixed OCCURS
                      group: the base storage is the whole column, so
                      the alias reads its window over the first
                      element (the legacy scalar term). *)
                   let elem =
                     head_list_value sp base elem_ty
                       "CBL-CIR: REDEFINES base column is empty"
                   in
                   { oexpr =
                       overlay_window_read sp elem elem_ty alias_ty window
                         loc;
                     oty = alias_ty;
                     oscale = asc }
               | IR.TList _ when base_leaf.wpath = [] ->
                   (* REDEFINES of the OCCURS item itself: the alias
                      term IS the base list term. *)
                   { oexpr = base; oty = base_ty; oscale = base_leaf.wscale }
               | _ ->
                   { oexpr =
                       overlay_window_read sp base base_ty alias_ty window
                         loc;
                     oty = alias_ty;
                     oscale = asc })
           | None ->
               fallback loc (Printf.sprintf "REDEFINES base %s has no current value" base_leaf.wname))
      | None -> (
          require_scriptinfo_name_purpose env name loc;
          if List.exists (fun (n, _) -> same_name n name) ctx.prog.script_parameters then
            { oexpr = IR.EVar (name, sp); oty = param_ty ctx name; oscale = 0 }
          else if up = "TRUE" then
            { oexpr = IR.EBool (true, sp); oty = IR.TBool; oscale = 0 }
          else if up = "FALSE" then
            { oexpr = IR.EBool (false, sp); oty = IR.TBool; oscale = 0 }
          else if
            (match select_literal ctx name with
             | Some (SelectReferenceInput _) -> false
             | Some _ -> true
             | None -> false)
          then select_value ctx name sp loc
          else if up = "CURRENT-POLICY-ID" then
            { oexpr = IR.EUnop (IR.UnBData, IR.EScriptSubject sp, sp);
              oty = IR.TBytes; oscale = 0 }
          else if up = "CURRENT-PROPOSAL" then
            { oexpr = IR.EScriptInfoArg (IR.SIProposal, sp); oty = IR.TOpaqueData; oscale = 0 }
          else if up = "CURRENT-CERTIFICATE" then
            { oexpr = IR.EScriptInfoArg (IR.SICert, sp); oty = IR.TOpaqueData; oscale = 0 }
          else if up = "CURRENT-VOTER" then
            { oexpr = IR.EScriptInfoArg (IR.SIVoter, sp); oty = IR.TOpaqueData; oscale = 0 }
          else if up = "CURRENT-STAKE-CRED" || up = "CURRENT-STAKE-CREDENTIAL" then
            { oexpr = IR.EScriptInfoArg (IR.SIRewardCred, sp); oty = IR.TOpaqueData; oscale = 0 }
          else if up = "CURRENT-CERT-INDEX" then
            { oexpr = IR.EScriptInfoArg (IR.SICertIndex, sp); oty = IR.TInt; oscale = 0 }
          else if up = "CURRENT-PROPOSAL-INDEX" then
            { oexpr = IR.EScriptInfoArg (IR.SIProposalIndex, sp); oty = IR.TInt; oscale = 0 }
          else if Option.fold ~none:false ~some:(same_name name) ctx.pieces.context then
            { oexpr = IR.EScriptContext sp; oty = IR.TOpaqueData; oscale = 0 }
          else if up = "CURRENT-SPENDING-UTXO" then
            (* Spending ScriptInfo field 0: the genuine TxOutRef
               [Constr 0 [TxId bytes, index int]] of the input being
               spent. EOwnTxOutRef is Spending-gated in the backend,
               so a wrong-purpose read is refused there. *)
            { oexpr = IR.EOwnTxOutRef sp; oty = IR.TOpaqueData; oscale = 0 }
          else
            (match List.find_opt (fun (s : ref_input_sel) -> same_name s.ri_name name) ctx.ref_inputs with
             | Some sel -> (
                 match sel.ri_desc with
                 | Some d -> fst (linkage_value ~qualified:false ~subs:[] env [ name ] d loc)
                 | None -> fallback loc (Printf.sprintf "selected reference input %s has no LINKAGE record" name))
             | None ->
                 (* A WORKING-STORAGE group read observes its first
                    leaf's storage (the legacy group term head). *)
                 let group_read =
                   let rec find_group entries =
                     List.find_map
                       (fun (e : data_entry node) ->
                         match e.node with
                         | DataDescription d ->
                             if same_name d.name name && d.subordinates <> []
                             then Some d
                             else find_group d.subordinates
                         | ConditionName _ -> None)
                       entries
                   in
                   match find_group ctx.prog.data.node.working_storage with
                   | None -> None
                   | Some gd ->
                       let rec leaf_names (d : data_description) acc =
                         let acc =
                           if d.subordinates = [] then d.name :: acc
                           else acc
                         in
                         List.fold_left
                           (fun a (e : data_entry node) ->
                             match e.node with
                             | DataDescription s -> leaf_names s a
                             | ConditionName _ -> a)
                           acc d.subordinates
                       in
                       List.find_map
                         (fun nm ->
                           match vals_lookup env nm with
                           | Some (e, ty, sc) ->
                               Some { oexpr = e; oty = ty; oscale = sc }
                           | None -> None)
                         (List.rev (leaf_names gd []))
                 in
                 (match group_read with
                 | Some v -> v
                 | None ->
                     (* A bare name no declaration binds is the legacy
                        undefined-condition-name refusal, not a linkage
                        miss (qualified misses keep the linkage error). *)
                     if
                       not (context_free ctx.prog)
                       && not
                            (List.exists
                               (fun (p, _, _) ->
                                 suffix_match [ name ] p
                                 || descendant_match [ name ] p)
                               (linkage_paths ctx))
                     then
                       Cabol_cps.Transform_error.raise
                         (Cabol_cps.Transform_error.UndefinedCondition
                            (name, name))
                     else
                       let path, desc, _ = resolve_linkage ctx [ name ] loc in
                       fst (linkage_value ~qualified:false ~subs:[] env path desc loc)))))

let qualified_value ?(column = false) (env : env) (field : string) (quals : string list)
    (loc : Ast.loc) : oval =
  let ctx = env.ctx in
  let sp = sp_of loc in
  let fup = upper field in
  if fup = "TRUE" || fup = "FALSE" || String.starts_with ~prefix:"CURRENT-" fup then
    ident_value env field loc
  else
  let role_names =
    List.filter_map (fun o -> o)
      [ ctx.pieces.context; ctx.pieces.txinfo; ctx.pieces.redeemer;
        ctx.pieces.script_info; ctx.pieces.datum ]
  in
  let mentions_role = List.exists (fun q -> List.exists (same_name q) role_names) quals in
  (* [field OF <selected record>]: the record name is stripped from
     linkage paths, so resolve inside that record directly. *)
  let selected_qual =
    let suffix = List.rev quals @ [ field ] in
    match suffix with
    | q0 :: _ -> List.find_opt (fun (s : ref_input_sel) -> same_name s.ri_name q0) ctx.ref_inputs
    | [] -> None
  in
  match selected_qual with
  | Some sel -> begin
      let rel = List.tl (List.rev quals @ [ field ]) in
      match sel.ri_desc with
      | None ->
          fallback loc (Printf.sprintf "selected reference input %s has no LINKAGE record" sel.ri_name)
      | Some root ->
          let found = ref None in
          let rec walk prefix (d : data_description) =
            let p = prefix @ [ d.name ] in
            if suffix_match rel p || descendant_match rel p then found := Some d;
            List.iter (walk p) (Linkage_role.groups d.subordinates)
          in
          List.iter (walk []) (Linkage_role.groups root.subordinates);
          (match !found with
           | Some d -> fst (linkage_value ~qualified:true ~subs:[] env rel d loc)
           | None ->
               fallback loc
                 (Printf.sprintf "Field not found in linkage records: %s"
                    (String.concat " OF " (List.rev quals @ [ field ]))))
    end
  | None ->
  if mentions_role then begin
    let suffix = List.rev quals @ [ field ] in
    let path, desc, _ = resolve_linkage ctx suffix loc in
    fst (linkage_value ~qualified:true ~subs:[] env path desc loc)
  end else
    match find_ws_qualified ctx field quals with
    | Some leaf -> (
        match vals_lookup env (leaf_key ctx leaf) with
        | Some (e, ty, sc) -> (
            match ty, leaf.woccurs with
            | IR.TList elem_ty, Some _ when not column && leaf.wpath <> [] ->
                (* Qualified read through a fixed OCCURS group: the
                   legacy scalar term is the column's first element. *)
                { oexpr =
                    head_list_value sp e elem_ty
                      "CBL-CIR: qualified table column is empty";
                  oty = elem_ty;
                  oscale = sc }
            | _ -> { oexpr = e; oty = ty; oscale = sc })
        | None -> ident_value env field loc)
    | None -> (
    match find_ws ctx field with
    | Some _ -> ident_value env field loc
    | None when Option.is_some (find_alias ctx field)
                || Option.is_some (vals_lookup env field) -> ident_value env field loc
    | None ->
        let suffix = List.rev quals @ [ field ] in
        let path, desc, _ = resolve_linkage ctx suffix loc in
        fst (linkage_value ~qualified:true ~subs:[] env path desc loc))

(* Subscripted LINKAGE reads: when [name] resolves through LINKAGE
   (the fallthrough of [ident_value] / [qualified_value]), the pending
   subscripts are consumed at the OCCURS levels on its path (see
   [project_expr] / [txinfo_deep_value]); any remainder applies to the
   result's own list shape. [None] means the name is not a LINKAGE
   read, so the caller keeps the ordinary array path. *)
let ident_linkage_subs (env : env) (name : string) (subs : IR.expr list)
    (loc : Ast.loc) : (oval * IR.expr list) option =
  let ctx = env.ctx in
  let up = upper name in
  let special =
    [ "CURRENT-POLICY-ID"; "CURRENT-PROPOSAL"; "CURRENT-CERTIFICATE";
      "CURRENT-VOTER"; "CURRENT-STAKE-CRED"; "CURRENT-STAKE-CREDENTIAL";
      "CURRENT-CERT-INDEX"; "CURRENT-PROPOSAL-INDEX" ]
  in
  if
    vals_lookup env name <> None
    || find_alias ctx name <> None
    || List.exists (fun (n, _) -> same_name n name) ctx.prog.script_parameters
    || up = "TRUE" || up = "FALSE"
    || select_literal ctx name <> None
    || List.mem up special
  then None
  else
    let path, desc, _ = resolve_linkage ctx [ name ] loc in
    Some (linkage_value ~qualified:false ~subs env path desc loc)

let qualified_linkage_subs (env : env) (field : string) (quals : string list)
    (subs : IR.expr list) (loc : Ast.loc) : (oval * IR.expr list) option =
  let ctx = env.ctx in
  let fup = upper field in
  if
    fup = "TRUE" || fup = "FALSE"
    || String.starts_with ~prefix:"CURRENT-" fup
  then None
  else
    let role_names =
      List.filter_map (fun o -> o)
        [ ctx.pieces.context; ctx.pieces.txinfo; ctx.pieces.redeemer;
          ctx.pieces.script_info; ctx.pieces.datum ]
    in
    let mentions_role =
      List.exists (fun q -> List.exists (same_name q) role_names) quals
    in
    if mentions_role then
      let suffix = List.rev quals @ [ field ] in
      let path, desc, _ = resolve_linkage ctx suffix loc in
      Some (linkage_value ~qualified:true ~subs env path desc loc)
    else
      match find_ws ctx field with
      | Some _ -> None
      | None ->
          let suffix = List.rev quals @ [ field ] in
          let path, desc, _ = resolve_linkage ctx suffix loc in
          Some (linkage_value ~qualified:true ~subs env path desc loc)

let as_int_value (v : oval) (target_scale : int) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  if IR.is_int_like v.oty then rescale_int v.oexpr v.oscale target_scale sp
  else if v.oty = IR.TBytes then begin
    (* numeric string literal in an integer position *)
    match v.oexpr with IR.EBytes (b, _) -> (
        let s = Bytes.to_string b in
        match int_of_string_opt (String.trim s) with
        | Some n ->
            let z = Z.of_int n in
            let z =
              if target_scale >= v.oscale then Z.mul z (pow10 (target_scale - v.oscale))
              else (if Z.sign z >= 0 then Z.div z (pow10 (v.oscale - target_scale)) else Z.neg (Z.div (Z.neg z) (pow10 (v.oscale - target_scale))))
            in
            IR.EInt (z, sp)
        | None -> IR.EBinop (IR.ByteStringToInteger, IR.EBool (true, sp), v.oexpr, sp))
    | _ ->
        rescale_int
          (IR.EBinop (IR.ByteStringToInteger, IR.EBool (true, sp), v.oexpr, sp))
          v.oscale target_scale sp
  end else if v.oty = IR.TOpaqueData then
    (* A Data-valued operand (LINKAGE field or OCCURS element read as
       raw Data) at an integer position unwraps with [unIData],
       exactly like the typed LINKAGE reads. *)
    rescale_int (IR.EUnop (IR.UnIData, v.oexpr, sp)) 0 target_scale sp
  else if (match v.oty with IR.TList _ | IR.TRecord _ -> true | _ -> false) then
    (* A dynamically resolved column or group may reach a numeric
       position. Decode it at use, preserving the runtime kind check. *)
    rescale_int (IR.EUnop (IR.UnIData, encode_data v.oexpr v.oty sp, sp)) 0 target_scale sp
  else fallback loc "non-integer value in integer position"

let nth_list (sp : IR.span) (list_expr : IR.expr) (idx_expr : IR.expr)
    (elem_ty : IR.ty) (result_ty : IR.ty) (msg : string) : IR.expr =
  (* Skipping opaque Data needs no checks. For typed lists retain
     the decoding of all preceding cells in a static projection. *)
  match idx_expr with
  | IR.EInt (n, _) when elem_ty <> IR.TOpaqueData && Z.compare n Z.zero >= 0 && Z.compare n (Z.of_int 8) <= 0 ->
      let depth = Z.to_int n in
      let rec nest (lst : IR.expr) (d : int) : IR.expr =
        let hv = fresh "lh" and tv = fresh "lt" in
        let cons_body =
          if d = 0 then IR.EVar (hv, sp) else nest (IR.EVar (tv, sp)) (d - 1)
        in
        IR.EMatchList
          ({ IR.ml_list = lst;
             IR.ml_nil = IR.EReject (result_ty, msg, sp);
             IR.ml_head = hv; IR.ml_tail = tv; IR.ml_cons = cons_body }, sp)
      in
      nest list_expr depth
  | _ ->
      with_option sp result_ty (IR.EListAt (list_expr, idx_expr, sp)) elem_ty
        msg (fun e -> e)

let list_at_value ~storage (sp : IR.span) (base : oval) (idx_expr : IR.expr)
    (result_ty : IR.ty) (loc : Ast.loc) : IR.expr =
  let elem_ty, list_expr =
    match base.oty with
    | IR.TList et -> (et, base.oexpr)
    | IR.TOpaqueData -> (IR.TOpaqueData, IR.EUnop (IR.UnListData, base.oexpr, sp))
    | _ -> fallback loc "array access on a non-list value"
  in
  match idx_expr with
  | _ when storage ->
      (* WORKING-STORAGE elements are constructed here. Only the
         selected cell needs decoding. Keep the prefix checks below
         for ledger lists supplied by the transaction. *)
      let index = IR.EBinop (IR.Sub, idx_expr, IR.EInt (Z.one, sp), sp) in
      with_option sp result_ty (IR.EListAt (list_expr, index, sp)) elem_ty
        "CBL-CIR: array index out of range" Fun.id
  | IR.EInt (n, _) when Z.compare n Z.zero >= 0 ->
      nth_list sp list_expr (IR.EInt (Z.sub n Z.one, sp)) elem_ty result_ty
        "CBL-CIR: array index out of range"
  | _ ->
      let zero_based = IR.EBinop (IR.Sub, idx_expr, IR.EInt (Z.one, sp), sp) in
      nth_list sp list_expr zero_based elem_ty result_ty
        "CBL-CIR: array index out of range"

let as_tbytes (sp : IR.span) (v : oval) : IR.expr =
  match v.oty with
  | IR.TOpaqueData -> IR.EUnop (IR.UnBData, v.oexpr, sp)
  | IR.TBytes -> v.oexpr
  | t -> IR.EUnop (IR.UnBData, encode_data v.oexpr t sp, sp)

let as_bytes_expr (sp : IR.span) (v : oval) : IR.expr =
  match v.oty with
  | IR.TOpaqueData -> IR.EUnop (IR.UnBData, v.oexpr, sp)
  | t when IR.is_int_like t ->
      (* An integer in a hash position (a linkage PIC 9 read used
         as a script hash) can never equal a real hash: encode it
         as a fixed-width byte string so the comparison is simply
         false instead of a type fault, matching the legacy Data
         comparison. *)
      IR.ETernop
        ( IR.IntegerToByteString, IR.EBool (true, sp),
          IR.EInt (Z.of_int 28, sp),
          rescale_int v.oexpr v.oscale 0 sp, sp )
  | _ -> v.oexpr

(* A Boolean-position operand: a genuine [TBool] passes through; an
   integer-carrying item (a numeric PIC holding TRUE/FALSE via MOVE)
   coerces by non-zero test — the checker's UNKNOWN kind for data
   items means the runtime representation decides, exactly as the
   legacy untyped store did. A Data operand unwraps [unIData] first. *)
let as_bool_value (v : oval) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  match v.oty with
  | IR.TBool -> v.oexpr
  | t when IR.is_int_like t ->
      IR.EBinop (IR.Neq, rescale_int v.oexpr v.oscale 0 sp, IR.EInt (Z.zero, sp), sp)
  | IR.TOpaqueData ->
      IR.EBinop (IR.Neq, IR.EUnop (IR.UnIData, v.oexpr, sp), IR.EInt (Z.zero, sp), sp)
  | _ -> fallback loc "non-Boolean value in Boolean position"

(* ------------------------------------------------------------------ *)
(* SSA statement layer (pascard-style): mutable WORKING-STORAGE       *)
(* variables are SSA versions in [env.vals]; [if]/[evaluate]/loop     *)
(* joins rebuild only the modified variables. Every statement maps    *)
(* an environment to a continuation. [result_ty] is the type the      *)
(* continuation's result must have (join record inside branches,      *)
(* [TUnit] at the top level) — REJECTS carry it.                      *)
(* ------------------------------------------------------------------ *)

let eq_oval (a : oval) (b : oval) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  if IR.is_bytes_like a.oty && IR.is_bytes_like b.oty then
    IR.EBinop (IR.Eq, a.oexpr, b.oexpr, sp)
  else if IR.is_int_like a.oty && IR.is_int_like b.oty then begin
    let s = max a.oscale b.oscale in
    IR.EBinop (IR.Eq, rescale_int a.oexpr a.oscale s sp, rescale_int b.oexpr b.oscale s sp, sp)
  end else if a.oty = IR.TOpaqueData && b.oty = IR.TOpaqueData then
    IR.EBinop (IR.Eq, a.oexpr, b.oexpr, sp)
  else fallback loc "EVALUATE equality between incompatible kinds"

let fold_ledger (sp : IR.span) (coll : IR.collection) (elem_ty : IR.ty)
    (body_fn : string -> string -> IR.expr) : IR.expr =
  let acc = fresh "foldacc" and elem = fresh "foldelem" and idxv = fresh "foldi" in
  IR.EFold ({ IR.fold_coll = coll; IR.fold_acc_ty = IR.TInt;
              IR.fold_acc_init = IR.EInt (Z.zero, sp);
              IR.fold_acc = acc; IR.fold_elem = elem;
              IR.fold_index = idxv; IR.fold_pred = None;
              IR.fold_body = body_fn elem acc }, sp)
  |> fun e -> ignore elem_ty; e


let fold_ledger_pred (sp : IR.span) (coll : IR.collection)
    (pred_fn : string -> IR.expr) (body_fn : string -> string -> IR.expr) :
    IR.expr =
  let acc = fresh "foldacc" and elem = fresh "foldelem" and idxv = fresh "foldi" in
  IR.EFold ({ IR.fold_coll = coll; IR.fold_acc_ty = IR.TInt;
              IR.fold_acc_init = IR.EInt (Z.zero, sp);
              IR.fold_acc = acc; IR.fold_elem = elem;
              IR.fold_index = idxv; IR.fold_pred = Some (pred_fn elem);
              IR.fold_body = body_fn elem acc }, sp)

(* Nested Value views (legacy
   [linkage_occurs_bound_by_name]) describe projection budgets, distinct
   from physical TxInfo fields with an entry cardinality check. *)
let linkage_occurs_bound_by_name (ctx : ctx) (names : string list) :
    int option =
  let expected = List.map upper names in
  List.find_map
    (fun (_, (d : data_description), _) ->
      let u = upper d.name in
      if
        List.exists
          (fun n -> u = n || String.ends_with ~suffix:("-" ^ n) u)
          expected
      then (match d.occurs with Some (c, _) -> Some c | None -> None)
      else None)
    (linkage_paths ctx)

let txinfo_occurs_bound (ctx : ctx) (idx : int) : int option =
  Linkage_role.ledger_tables ctx.prog
  |> List.find_map (fun (t : Linkage_role.ledger_table) ->
    if t.field = idx then Some t.maximum else None)

let value_map_bounds (ctx : ctx) (pol_names : string list)
    (tok_names : string list) : (int * int) option =
  match
    ( linkage_occurs_bound_by_name ctx pol_names,
      linkage_occurs_bound_by_name ctx tok_names )
  with
  | Some p, Some t -> Some (p, t)
  | _ -> None

let output_value_map_bounds (ctx : ctx) : (int * int) option =
  value_map_bounds ctx
    [ "OUTPUT-VALUE-POLICIES"; "OUTPUT-ASSET-POLICIES" ]
    [ "OUTPUT-VALUE-TOKENS"; "OUTPUT-ASSET-TOKENS" ]

let input_value_map_bounds (ctx : ctx) : (int * int) option =
  value_map_bounds ctx
    [ "INPUT-VALUE-POLICIES"; "INPUT-ASSET-POLICIES" ]
    [ "INPUT-VALUE-TOKENS"; "INPUT-ASSET-TOKENS" ]

(* Ledger fold restricted to the first [bound] elements when a
   LINKAGE OCCURS bound applies; unbounded otherwise. *)
let fold_ledger_bounded (sp : IR.span) (coll : IR.collection)
    (bound : int option) (body_fn : string -> string -> IR.expr) :
    IR.expr =
  match bound with
  | None -> fold_ledger sp coll IR.TInt body_fn
  | Some limit ->
      let acc = fresh "foldacc" and elem = fresh "foldelem"
      and idxv = fresh "foldi" in
      IR.EFold
        ({ IR.fold_coll = coll;
           IR.fold_acc_ty = IR.TInt;
           IR.fold_acc_init = IR.EInt (Z.zero, sp);
           IR.fold_acc = acc;
           IR.fold_elem = elem;
           IR.fold_index = idxv;
           IR.fold_pred =
             Some
               (IR.EBinop
                  ( IR.Lt, IR.EVar (idxv, sp),
                    IR.EInt (Z.of_int limit, sp), sp ));
           IR.fold_body = body_fn elem acc }, sp)

let fold_declared ctx sp coll =
  let field = match coll with
    | IR.TxInputs -> 0 | IR.TxRefInputs -> 1 | IR.TxOutputs -> 2
    | IR.TxSignatories -> 8 | _ -> invalid_arg "expected a TxInfo list"
  in
  fold_ledger_bounded sp coll (txinfo_occurs_bound ctx field)

(* Bounded [Value] asset quantity: scan at most [policy_limit] outer
   (policy) entries and, under a matched policy, at most
   [token_limit] inner (token) entries; a match beyond either bound
   contributes 0 (legacy [bounded_value_of_asset_lookup]). The fold
   state is [(seen, quantity, found)] carried in a record because
   [EMapFold] binders carry no position. *)
let bounded_asset_qty (sp : IR.span) (pol : oval) (nm : oval)
    (value_data : IR.expr) (policy_limit, token_limit) : IR.expr =
  let inner_ty = IR.TMap { key = IR.TBytes; value = IR.TInt } in
  let outer_ty = IR.TMap { key = IR.TBytes; value = inner_ty } in
  let acc_ty =
    IR.TRecord
      { name = "CBVBACC"; constr_tag = 0; arity = IR.Exact_arity;
        fields = [ ("seen", IR.TInt); ("qty", IR.TInt); ("found", IR.TBool) ] }
  in
  let mkacc seen qty found =
    IR.EMakeRecord (acc_ty, [ seen; qty; found ], sp)
  in
  let proj acc i = IR.EProject (IR.EVar (acc, sp), i, sp) in
  let zero = IR.EInt (Z.zero, sp) and one = IR.EInt (Z.one, sp) in
  let oacc = fresh "vbacc" and opol = fresh "vbpol" and ovalb = fresh "vboval" in
  let iacc = fresh "vbiacc" and itok = fresh "vbtok" and iqv = fresh "vbqtyv" in
  let inner_body =
    IR.EIf
      (IR.EBinop
         ( IR.Or, proj iacc 2,
           IR.EBinop
             ( IR.Gte, proj iacc 0, IR.EInt (Z.of_int token_limit, sp), sp ),
           sp ),
       IR.EVar (iacc, sp),
       IR.EIf
         (IR.EBinop (IR.Eq, IR.EVar (itok, sp), as_bytes_expr sp nm, sp),
          mkacc
            (IR.EBinop (IR.Add, proj iacc 0, one, sp))
            (IR.EVar (iqv, sp)) (IR.EBool (true, sp)),
          mkacc
            (IR.EBinop (IR.Add, proj iacc 0, one, sp))
            (proj iacc 1) (IR.EBool (false, sp)),
          sp),
       sp)
  in
  let inner_fold =
    IR.EMapFold
      ({ IR.map_fold_map = IR.EVar (ovalb, sp);
         IR.map_fold_acc_ty = acc_ty;
         IR.map_fold_acc_init =
           mkacc zero zero (IR.EBool (false, sp));
         IR.map_fold_acc = iacc;
         IR.map_fold_key = itok;
         IR.map_fold_value = iqv;
         IR.map_fold_body = inner_body }, sp)
  in
  let ires = fresh "vbires" in
  let matched_outer =
    IR.ELet
      ( ires, acc_ty, inner_fold,
        mkacc
          (IR.EBinop (IR.Add, proj oacc 0, one, sp))
          (* The first matching policy owns the lookup even when the
             requested token is absent from its inner map. *)
          (proj ires 1) (IR.EBool (true, sp)),
        sp )
  in
  let outer_body =
    IR.EIf
      (IR.EBinop
         ( IR.Or, proj oacc 2,
           IR.EBinop
             ( IR.Gte, proj oacc 0, IR.EInt (Z.of_int policy_limit, sp), sp ),
           sp ),
       IR.EVar (oacc, sp),
       IR.EIf
         (IR.EBinop (IR.Eq, IR.EVar (opol, sp), as_bytes_expr sp pol, sp),
          matched_outer,
          mkacc
            (IR.EBinop (IR.Add, proj oacc 0, one, sp))
            (proj oacc 1) (IR.EBool (false, sp)),
          sp),
       sp)
  in
  let outer_fold =
    IR.EMapFold
      ({ IR.map_fold_map = IR.EUnop (IR.DecodeData outer_ty, value_data, sp);
         IR.map_fold_acc_ty = acc_ty;
         IR.map_fold_acc_init =
           mkacc zero zero (IR.EBool (false, sp));
         IR.map_fold_acc = oacc;
         IR.map_fold_key = opol;
         IR.map_fold_value = ovalb;
         IR.map_fold_body = outer_body }, sp)
  in
  let res = fresh "vbres" in
  IR.ELet (res, acc_ty, outer_fold, proj res 1, sp)

let ledger_asset_qty ctx sp coll elem pol nm =
  let bounds = match coll with
    | IR.TxInputs -> input_value_map_bounds ctx
    | IR.TxOutputs -> output_value_map_bounds ctx
    | _ -> None
  in
  let project field = match coll with
    | IR.TxOutputs -> IR.ETxOutProj (field, elem, sp)
    | _ -> IR.ETxInProj (IR.InTxOut field, elem, sp)
  in
  match bounds with
  | Some b -> bounded_asset_qty sp pol nm (project IR.OutValueData) b
  | None -> project (IR.OutAsset {policy = as_bytes_expr sp pol; token = as_bytes_expr sp nm})

let data_of_oval (v : oval) (sp : IR.span) : IR.expr =
  encode_data v.oexpr v.oty sp


let bounded_signature ctx sp signer otherwise =
  match txinfo_occurs_bound ctx 8 with
  | None -> otherwise ()
  | Some limit ->
      let matches = fold_ledger_bounded sp IR.TxSignatories (Some limit)
        (fun elem acc ->
          let actual = encode_data (IR.EVar (elem, sp)) IR.TBytes sp in
          IR.EIf (IR.EBinop (IR.Eq, actual, data_of_oval signer sp, sp),
                  IR.EInt (Z.one, sp), IR.EVar (acc, sp), sp)) in
      IR.EBinop (IR.Eq, matches, IR.EInt (Z.one, sp), sp)

(* The running validator's own script hash, derived from the context
   per purpose (legacy [own_script_hash_data_lookup]): SPENDING
   searches the inputs for the own TxOutRef; MINTING is the currency
   symbol itself ([EScriptSubject]); REWARDING is the payload of the
   ScriptInfo stake credential, validated to be a ScriptCredential
   (a PubKeyHash or malformed shape fails closed, never substitutes).
   Callers gate Certifying/Voting/Proposing with
   [ic_require_own_identity_purpose] first; ANY/No_context lower as
   SPENDING, exactly as legacy [lowering_purpose]. *)
let own_script_hash_oval (ctx : ctx) (sp : IR.span) : oval =
  match lowering_purpose ctx with
  | Minting ->
      { oexpr = IR.EUnop (IR.UnBData, IR.EScriptSubject sp, sp);
        oty = IR.TBytes; oscale = 0 }
  | Rewarding ->
      let cv = fresh "owncred" in
      let fields =
        IR.EUnop (IR.UnConstrFields, IR.EVar (cv, sp), sp)
      in
      let payload =
        nth_list sp fields (IR.EInt (Z.zero, sp)) IR.TOpaqueData
          IR.TOpaqueData "CBL-CIR: own credential field out of range"
      in
      let e =
        IR.ELet (cv, IR.TOpaqueData, IR.EScriptInfoArg (IR.SIRewardCred, sp),
          IR.EIf
            (IR.EBinop (IR.Eq,
                        IR.EUnop (IR.UnConstrTag, IR.EVar (cv, sp), sp),
                        IR.EInt (Z.one, sp), sp),
             IR.EUnop (IR.UnBData, payload, sp),
             IR.EReject
               (IR.TBytes,
                "I-C: the running validator's own credential is not a \
                 ScriptCredential (fail-closed)", sp),
             sp), sp)
      in
      { oexpr = e; oty = IR.TBytes; oscale = 0 }
  | Spending | Certifying | Voting | Proposing ->
      { oexpr = IR.EOwnScriptHash sp; oty = IR.THash28; oscale = 0 }

(* The running validator's own Credential Data ([Constr 0 [B pkh]] /
   [Constr 1 [B script-hash]]): SPENDING wraps the own script hash as
   a ScriptCredential; MINTING wraps the currency symbol; REWARDING
   is the ScriptInfo stake credential itself. *)
let own_script_credential_oval (ctx : ctx) (sp : IR.span) : oval =
  match lowering_purpose ctx with
  | Minting ->
      let fields =
        IR.EListCons (IR.EScriptSubject sp,
                      IR.EListNil (IR.TOpaqueData, sp), sp)
      in
      { oexpr = IR.EBinop (IR.ConstrData, IR.EInt (Z.one, sp), fields, sp);
        oty = IR.TOpaqueData; oscale = 0 }
  | Rewarding ->
      { oexpr = IR.EScriptInfoArg (IR.SIRewardCred, sp);
        oty = IR.TOpaqueData; oscale = 0 }
  | Spending | Certifying | Voting | Proposing ->
      let fields =
        IR.EListCons (IR.EUnop (IR.BData, IR.EOwnScriptHash sp, sp),
                      IR.EListNil (IR.TOpaqueData, sp), sp)
      in
      { oexpr = IR.EBinop (IR.ConstrData, IR.EInt (Z.one, sp), fields, sp);
        oty = IR.TOpaqueData; oscale = 0 }

let with_own_script_hash (ctx : ctx) (sp : IR.span)
    (cont : string -> IR.expr) : IR.expr =
  (* Resolve the own script hash outside any ledger fold, so the
     check happens even when the folded collection is empty and the
     fold body would otherwise never evaluate it. *)
  let own = fresh "ownhash" in
  let h = own_script_hash_oval ctx sp in
  IR.ELet (own, h.oty, h.oexpr, cont own, sp)

let coerce_bytes_to (sp : IR.span) (e : IR.expr) (from_ty : IR.ty)
    (target_ty : IR.ty) : IR.expr =
  if IR.equal_ty target_ty from_ty then e
  else if target_ty = IR.TBytes then IR.EUnop (IR.UnBData, encode_data e from_ty sp, sp)
  else IR.EUnop (IR.DecodeData target_ty, IR.EUnop (IR.BData, e, sp), sp)

let slice_to_width (sp : IR.span) (e : IR.expr) (target_ty : IR.ty) : IR.expr =
  let w =
    match target_ty with
    | IR.THash28 -> Some 28 | IR.THash32 -> Some 32 | IR.TAssetName -> Some 32
    | _ -> None
  in
  match w with
  | Some n -> IR.ETernop (IR.SliceBytes, IR.EInt (Z.zero, sp), IR.EInt (Z.of_int n, sp), e, sp)
  | None -> e

let pad_literal_to_width (sp : IR.span) (e : IR.expr) (target_ty : IR.ty) :
    IR.expr =
  (* COBOL alphanumeric move semantics for literal sources: a receiving
     hash field is space-padded (and truncated) to its fixed width, so
     VALUE SPACES (the empty literal) satisfies the strict length the
     backend enforces for THash28/THash32 instead of failing it. *)
  let w =
    match target_ty with
    | IR.THash28 -> Some 28
    | IR.THash32 -> Some 32
    | _ -> None
  in
  match (w, e) with
  | Some w, IR.EBytes (b, _) when Bytes.length b < w ->
      let padded = Bytes.make w ' ' in
      Bytes.blit b 0 padded 0 (Bytes.length b);
      IR.EBytes (padded, sp)
  | _ -> e

let convert_value (target_ty : IR.ty) (target_scale : int) (v : oval)
    (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  if IR.equal_ty target_ty v.oty && not (IR.is_int_like target_ty) then v.oexpr
  else if target_ty = IR.TOpaqueData then encode_data v.oexpr v.oty sp
  else if IR.is_bytes_like target_ty && v.oty = IR.TOpaqueData then
    coerce_bytes_to sp (slice_to_width sp (IR.EUnop (IR.UnBData, v.oexpr, sp)) target_ty)
      IR.TBytes target_ty
  else if IR.is_int_like target_ty && v.oty = IR.TOpaqueData then
    rescale_int (IR.EUnop (IR.UnIData, v.oexpr, sp)) 0 target_scale sp
  else if IR.is_int_like target_ty && v.oty = IR.TBool then
    IR.EIf (v.oexpr, IR.EInt (pow10 target_scale, sp), IR.EInt (Z.zero, sp), sp)
  else if target_ty = IR.TInt && v.oty = IR.TPosixTime && v.oscale = target_scale then
    (* Arithmetic yields an unrefined integer; an equal-scale MOVE
       otherwise retains the LINKAGE timestamp type on a TInt let. *)
    IR.EBinop (IR.Add, v.oexpr, IR.EInt (Z.zero, sp), sp)
  else if IR.is_int_like target_ty then (
    match v.oty with
    | IR.TList et when IR.is_int_like et ->
        (* Whole-table to scalar MOVE (e.g. MOVE CORRESPONDING from an
           OCCURS column): the legacy untyped store kept the column;
           the typed store takes its first element. *)
        let el = nth_list sp v.oexpr (IR.EInt (Z.zero, sp)) et target_ty
            "CBL-CIR: MOVE from empty table" in
        rescale_int el v.oscale target_scale sp
    | _ -> as_int_value v target_scale loc)
  else if IR.is_bytes_like target_ty && IR.is_bytes_like v.oty then
    coerce_bytes_to sp
      (slice_to_width sp (pad_literal_to_width sp v.oexpr target_ty) target_ty)
      v.oty target_ty
  else if IR.equal_ty target_ty v.oty then v.oexpr
  else
    fallback loc
      (Printf.sprintf "MOVE between incompatible kinds (%s -> %s)"
         (match v.oty with IR.TInt -> "integer" | t when IR.is_bytes_like t -> "bytes" | IR.TOpaqueData -> "data" | _ -> "other")
         (match target_ty with IR.TInt -> "integer" | t when IR.is_bytes_like t -> "bytes" | IR.TOpaqueData -> "data" | _ -> "other"))


(* Data keys retain their constructor. In particular a numeric policy
   never matches its big-endian representation in a ledger Value. *)
let raw_asset_qty sp value policy token =
  let ty = IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData } in
  let lookup m key name found =
    let binding = fresh name in
    let map = IR.EUnop (IR.DecodeData ty, m, sp) in
    IR.EMatchVariant
      (IR.EMapLookup (map, key, sp),
       [ { IR.arm_tag = 0; binders = [ (binding, IR.TOpaqueData) ];
           arm_body = found (IR.EVar (binding, sp)) };
         { IR.arm_tag = 1; binders = []; arm_body = IR.EInt (Z.zero, sp) } ],
       sp)
  in
  lookup value policy "vgov" (fun tokens ->
    lookup tokens token "vgqv" (fun quantity ->
      IR.EUnop (IR.UnIData, quantity, sp)))

let rec operand_value (env : env) (op : operand) (loc : Ast.loc) : oval =
  let sp = sp_of loc in
  match op with
  | OpIdentifier id -> ident_value env id loc
  | OpQualified (field, record) -> qualified_value env field [ record ] loc
  | OpQualifiedMulti (field, quals) -> qualified_value env field quals loc
  | OpArrayAccess (name, idxs) ->
      let idx_exprs =
        List.map (fun o -> as_int_value (operand_value env o loc) 0 loc) idxs
      in
      (match ident_linkage_subs env name idx_exprs loc with
       | Some (v, []) -> v
       | Some (v, rem) -> array_operand env v rem loc
       | None ->
           match find_alias env.ctx name, idx_exprs with
           | Some (_, (i, bty, aty, scale, _, window)), [idx] ->
               let leaf = List.nth env.ctx.ws i in
               let elem = match bty with
                 | IR.TList ty ->
                     let base = ident_value env leaf.wname loc in
                     let e = list_at_value ~storage:true sp base idx ty loc in
                     overlay_window_read sp e ty aty window loc
                 | _ ->
                     (* A scalar view has just one addressable cell. *)
                     let e = (ident_value env name loc).oexpr in
                     IR.EIf (IR.EBinop (IR.Eq, idx, IR.EInt (Z.one, sp), sp),
                        e, IR.EReject (aty, "CBL-CIR: array index out of range", sp), sp)
               in
               { oexpr = elem; oty = aty; oscale = scale }
           | _ ->
               let leaf = find_ws env.ctx name in
               let base = ident_value env name loc in
               let base = match leaf, base.oty with
                 | _, (IR.TList _ | IR.TOpaqueData) -> base
                 | Some { woccurs = Some _; _ }, _ ->
                     (* A scalar binder may shadow an OCCURS table.
                        Check its wire kind when it is subscripted. *)
                     {oexpr = encode_data base.oexpr base.oty sp; oty = IR.TOpaqueData; oscale = 0}
                 | _ -> base
               in
               array_operand ~storage:(Option.is_some leaf) env base idx_exprs loc)
  | OpQualifiedArray (field, record, idxs) ->
      let idx_exprs =
        List.map (fun o -> as_int_value (operand_value env o loc) 0 loc) idxs
      in
      (match qualified_linkage_subs env field [ record ] idx_exprs loc with
       | Some (v, []) -> v
       | Some (v, rem) -> array_operand env v rem loc
       | None ->
           array_operand ~storage:(Option.is_some (find_ws env.ctx field)) env (qualified_value ~column:true env field [ record ] loc) idx_exprs loc)
  | OpLiteral s ->
      { oexpr = IR.EBytes (Bytes.of_string s, sp); oty = IR.TBytes; oscale = 0 }
  | OpInteger n ->
      { oexpr = IR.EInt (Z.of_int n, sp); oty = IR.TInt; oscale = 0 }
  | OpDecimal (v, sc) ->
      { oexpr = IR.EInt (Z.of_int v, sp); oty = IR.TInt; oscale = sc }
  | OpBool b -> { oexpr = IR.EBool (b, sp); oty = IR.TBool; oscale = 0 }
  | OpFunctionCall (fname, args) -> function_value env fname args loc

(* Projecting a field through OCCURS may consume leading indices.
   All remaining indices use the same lookup, including the current
   element bound by a PERFORM VARYING traversal. *)
and array_operand ?(storage = false) (env : env) (base : oval) (idxs : IR.expr list)
    (loc : Ast.loc) : oval =
  let sp = sp_of loc in
  match idxs with
  | [ idx_expr ] ->
      let elem_ty =
        match base.oty with
        | IR.TList et -> et
        | IR.TOpaqueData -> IR.TOpaqueData
        | _ -> fallback loc "array access on a non-list value"
      in
      let key =
        let name_of = function
          | IR.EVar (n, _) -> Some n
          | IR.EInt (n, _) -> Some ("#" ^ Z.to_string n)
          | IR.ETxSignatories _ -> Some "txsig"
          | IR.ETxOutputs _ -> Some "txout"
          | IR.ETxInputs _ -> Some "txin"
          | IR.ETxRefInputs _ -> Some "txrefin"
          | IR.ETxCerts _ -> Some "txcerts"
          | _ -> None
        in
        match name_of base.oexpr, name_of idx_expr with
        | Some b, Some i -> Some (b ^ "\000" ^ i)
        | _ -> None
      in
      (match key with
       | Some k -> (
           match List.assoc_opt k !(env.arr_cache) with
           | Some (ce, ct, cs) -> { oexpr = ce; oty = ct; oscale = cs }
           | None ->
               let v =
                 { oexpr = list_at_value ~storage sp base idx_expr elem_ty loc;
                   oty = elem_ty; oscale = base.oscale }
               in
               env.arr_cache := (k, (v.oexpr, v.oty, v.oscale)) :: !(env.arr_cache);
               v)
       | None ->
           { oexpr = list_at_value ~storage sp base idx_expr elem_ty loc;
             oty = elem_ty; oscale = base.oscale })
  | _ -> fallback loc "multi-dimensional array access"

and function_value (env : env) (fname : string) (args : operand list)
    (loc : Ast.loc) : oval =
  let sp = sp_of loc in
  match upper fname with
  | "LIST-DATA" ->
      let nil = IR.EListNil (IR.TOpaqueData, sp) in
      let rec cons = function
        | [] -> nil
        | a :: tl ->
            let v = operand_value env a loc in
            IR.EListCons (encode_data v.oexpr v.oty sp, cons tl, sp)
      in
      { oexpr = cons args; oty = IR.TList IR.TOpaqueData; oscale = 0 }
  | "CONSTR-DATA" -> (
      match args with
      | [ tag_op; list_op ] ->
          let tag = operand_value env tag_op loc in
          let tag_expr = as_int_value tag 0 loc in
          let lv = operand_value env list_op loc in
          let list_expr =
            match lv.oty with
            | IR.TList IR.TOpaqueData -> lv.oexpr
            | IR.TList _ ->
                IR.EUnop (IR.UnListData, encode_data lv.oexpr lv.oty sp, sp)
            | IR.TOpaqueData -> IR.EUnop (IR.UnListData, lv.oexpr, sp)
            | _ -> fallback loc "CONSTR-DATA fields argument is not a Data list"
          in
          { oexpr = IR.EBinop (IR.ConstrData, tag_expr, list_expr, sp);
            oty = IR.TOpaqueData; oscale = 0 }
      | _ -> fallback loc "CONSTR-DATA arity")
  | "LT-BYTES" ->
      (match args with
       | [ a; b ] ->
           let va = operand_value env a loc in
           let vb = operand_value env b loc in
           if IR.is_bytes_like va.oty && IR.is_bytes_like vb.oty then
             { oexpr = IR.EBinop (IR.Lt, va.oexpr, vb.oexpr, sp); oty = IR.TBool; oscale = 0 }
           else fallback loc "LT-BYTES on non-bytes operands"
       | _ -> fallback loc "LT-BYTES arity")
  | "EQUALS-BYTES" -> (
      match args with
      | [ a; b ] ->
          let va = operand_value env a loc in
          let vb = operand_value env b loc in
          if IR.is_bytes_like va.oty && IR.is_bytes_like vb.oty then
            { oexpr = IR.EBinop (IR.Eq, va.oexpr, vb.oexpr, sp); oty = IR.TBool; oscale = 0 }
          else if va.oty = IR.TOpaqueData && vb.oty = IR.TOpaqueData then
            { oexpr = IR.EBinop (IR.Eq, va.oexpr, vb.oexpr, sp); oty = IR.TBool; oscale = 0 }
          else if va.oty = IR.TOpaqueData || vb.oty = IR.TOpaqueData then
            { oexpr = IR.EBinop (IR.Eq, as_bytes_expr sp va, as_bytes_expr sp vb, sp); oty = IR.TBool; oscale = 0 }
          else fallback loc "EQUALS-BYTES on non-bytes operands"
      | _ -> fallback loc "EQUALS-BYTES arity")
  | "LESS-THAN-EQUALS-BYTESTRING" -> (
      match args with
      | [ a; b ] ->
          let va = operand_value env a loc in
          let vb = operand_value env b loc in
          { oexpr = IR.EBinop (IR.Lte, as_bytes_expr sp va, as_bytes_expr sp vb, sp); oty = IR.TBool; oscale = 0 }
      | _ -> fallback loc "LESS-THAN-EQUALS-BYTESTRING arity")
  | "B-DATA" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           if IR.is_bytes_like v.oty then
             { oexpr = IR.EUnop (IR.BData, v.oexpr, sp); oty = IR.TOpaqueData; oscale = 0 }
           else fallback loc "B-DATA of a non-bytes operand"
       | _ -> fallback loc "B-DATA arity")
  | "I-DATA" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           { oexpr = IR.EUnop (IR.IData, as_int_value v 0 loc, sp); oty = IR.TOpaqueData; oscale = 0 }
       | _ -> fallback loc "I-DATA arity")
  | "UN-B-DATA" ->
      (match args with
       | [ a ] ->
           let v = match a with
             | OpIdentifier name when Option.is_some (select_literal env.ctx name) ->
                 (match vals_lookup env name with
                  | Some (_, IR.TList _, _) -> select_value env.ctx name sp loc
                  | _ -> operand_value env a loc)
             | _ -> operand_value env a loc in
           { oexpr = IR.EUnop (IR.UnBData, data_of_oval v sp, sp); oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "UN-B-DATA arity")
  | "UN-I-DATA" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           { oexpr = IR.EUnop (IR.UnIData, data_of_oval v sp, sp); oty = IR.TInt; oscale = 0 }
       | _ -> fallback loc "UN-I-DATA arity")
  | "SERIALISE-DATA" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           { oexpr = IR.EUnop (IR.SerialiseData, data_of_oval v sp, sp); oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "SERIALISE-DATA arity")
  | "SHA-256" | "SHA2-256" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           { oexpr = IR.EUnop (IR.Sha2_256, as_tbytes sp v, sp); oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "SHA-256 arity")
  | "SHA3-256" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           { oexpr = IR.EUnop (IR.Sha3_256, as_tbytes sp v, sp); oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "SHA3-256 arity")
  | "BLAKE2B-256" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           { oexpr = IR.EUnop (IR.Blake2b_256, as_tbytes sp v, sp); oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "BLAKE2B-256 arity")
  | "BLAKE2B-224" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           { oexpr = IR.EUnop (IR.Blake2b_224, as_tbytes sp v, sp); oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "BLAKE2B-224 arity")
  | "KECCAK-256" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           { oexpr = IR.EUnop (IR.Keccak_256, as_tbytes sp v, sp); oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "KECCAK-256 arity")
  | "APPEND-BYTESTRING" ->
      (match args with
       | [ a; b ] ->
           let va = operand_value env a loc and vb = operand_value env b loc in
           { oexpr = IR.EBinop (IR.AppendBytes, as_bytes_expr sp va, as_bytes_expr sp vb, sp);
             oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "APPEND-BYTESTRING arity")
  | "LENGTH-BYTESTRING" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           { oexpr = IR.EUnop (IR.ByteLength, as_bytes_expr sp v, sp); oty = IR.TInt; oscale = 0 }
       | _ -> fallback loc "LENGTH-BYTESTRING arity")
  | "INDEX-BYTES" ->
      (match args with
       | [ bs; i ] ->
           let vb = operand_value env bs loc and vi = operand_value env i loc in
           if IR.is_bytes_like vb.oty then
             { oexpr = IR.EBinop (IR.IndexByte, as_bytes_expr sp vb, as_int_value vi 0 loc, sp);
               oty = IR.TInt; oscale = 0 }
           else fallback loc "INDEX-BYTES on a non-bytes operand"
       | _ -> fallback loc "INDEX-BYTES arity")
  | "SLICE-BYTES" ->
      (match args with
       | [ start; len; bs ] ->
           let vs = operand_value env start loc and vl = operand_value env len loc
           and vb = operand_value env bs loc in
           if IR.is_bytes_like vb.oty then
             { oexpr = IR.ETernop (IR.SliceBytes, as_int_value vs 0 loc,
                                     as_int_value vl 0 loc, as_bytes_expr sp vb, sp);
               oty = IR.TBytes; oscale = 0 }
           else fallback loc "SLICE-BYTES on a non-bytes operand"
       | _ -> fallback loc "SLICE-BYTES arity")
  | ( "ADD-INTEGER" | "SUBTRACT-INTEGER" | "MULTIPLY-INTEGER" | "DIVIDE-INTEGER"
      | "QUOTIENT-INTEGER" | "REMAINDER-INTEGER" | "MOD-INTEGER" ) as iname ->
      (match args with
       | [ a; b ] ->
           let va = operand_value env a loc and vb = operand_value env b loc in
           let bop =
             match upper iname with
             | "ADD-INTEGER" -> IR.Add
             | "SUBTRACT-INTEGER" -> IR.Sub
             | "MULTIPLY-INTEGER" -> IR.Mul
             | "DIVIDE-INTEGER" -> IR.Div
             | "QUOTIENT-INTEGER" -> IR.Quot
             | "REMAINDER-INTEGER" -> IR.Rem
             | _ -> IR.Mod
           in
           { oexpr = IR.EBinop (bop, as_int_value va 0 loc, as_int_value vb 0 loc, sp);
             oty = IR.TInt; oscale = 0 }
       | _ -> fallback loc (Printf.sprintf "%s arity" (upper iname)))
  | ("EQ-INTEGER" | "LESS-THAN-INTEGER" | "LE-INTEGER") as iname ->
      (match args with
       | [ a; b ] ->
           let va = operand_value env a loc and vb = operand_value env b loc in
           let bop =
             match upper iname with
             | "EQ-INTEGER" -> IR.Eq
             | "LESS-THAN-INTEGER" -> IR.Lt
             | _ -> IR.Lte
           in
           { oexpr = IR.EBinop (bop, as_int_value va 0 loc, as_int_value vb 0 loc, sp);
             oty = IR.TBool; oscale = 0 }
       | _ -> fallback loc (Printf.sprintf "%s arity" (upper iname)))
  | "BYTESTRING-TO-INTEGER" -> intrinsic_value env fname args loc
  | ("BYTESTRING-XOR" | "BYTESTRING-AND" | "BYTESTRING-OR") as gname ->
      (* Canonical GB spellings: equal-length guard, fail-closed.
         A statically-known length mismatch is a located refusal at
         the statement; otherwise the guard travels in the IR and
         rejects at runtime with the named message. The legacy
         [XOR/AND/OR-BYTESTRING] spellings below keep the raw
         lowering with no guard (additive-only pin). *)
      (match args with
       | [ _flag; a; b ] ->
           let va = operand_value env a loc and vb = operand_value env b loc in
           let ea = as_bytes_expr sp va and eb = as_bytes_expr sp vb in
           let static_len = function IR.EBytes (bs, _) -> Some (Bytes.length bs) | _ -> None in
           (match static_len ea, static_len eb with
            | Some la, Some lb when la <> lb ->
                Cabol_cps.Transform_error.raise_located (Some loc)
                  (Printf.sprintf
                     "FUNCTION %s: operand length mismatch (%d vs %d bytes) — \
                      bitwise operands must be equal length; CABOL never pads \
                      or truncates" (upper gname) la lb)
            | _ -> ());
           let bop =
             match upper gname with
             | "BYTESTRING-AND" -> IR.BitAnd
             | "BYTESTRING-OR" -> IR.BitOr
             | _ -> IR.BitXor
           in
           let core = IR.EBinop (bop, ea, eb, sp) in
           let guarded =
             IR.EIf
               ( IR.EBinop (IR.Eq, IR.EUnop (IR.ByteLength, ea, sp),
                            IR.EUnop (IR.ByteLength, eb, sp), sp),
               core,
               IR.EReject (IR.TBytes,
                 Printf.sprintf
                   "FUNCTION %s: operand length mismatch — bitwise operands \
                    must be equal length; CABOL never pads (this spelling \
                    refuses the UPLC zero-extension)" (upper gname), sp),
               sp )
           in
           { oexpr = guarded; oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc (Printf.sprintf "FUNCTION %s arity" (upper gname)))
  | ("AND-BYTESTRING" | "OR-BYTESTRING" | "XOR-BYTESTRING") as lname ->
      intrinsic_value env lname args loc
  | "CONS-BYTES" ->
      (match args with
       | [ i; bs ] ->
           let vi = operand_value env i loc and vb = operand_value env bs loc in
           { oexpr = IR.EBinop (IR.ConsByte, as_int_value vi 0 loc, as_bytes_expr sp vb, sp);
             oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "CONS-BYTES arity")
  | "REPLICATE-BYTE" ->
      (match args with
       | [ n; b ] ->
           let vn = operand_value env n loc and vb = operand_value env b loc in
           { oexpr = IR.EBinop (IR.ReplicateByte, as_int_value vn 0 loc, as_int_value vb 0 loc, sp);
             oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "REPLICATE-BYTE arity")
  | ("TAIL-LIST" | "NULL-LIST") as op ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           let list =
             match v.oty with
             | IR.TList _ -> v.oexpr
             | IR.TOpaqueData -> IR.EUnop (IR.UnListData, v.oexpr, sp)
             | _ ->
                 (* Legacy [with_unlisted_data]: a scalar operand is
                    lifted to Data and unlisted, faulting at run time
                    rather than refusing the compile. *)
                 IR.EUnop
                   (IR.UnListData, encode_data v.oexpr v.oty sp, sp)
           in
           let hd = fresh "head" and tl = fresh "tail" in
           let nil, cons, ty =
             if op = "NULL-LIST" then IR.EBool (true, sp), IR.EBool (false, sp), IR.TBool
             else
               let ty = match v.oty with IR.TList _ -> v.oty | _ -> IR.TList IR.TOpaqueData in
               IR.EReject (IR.TOpaqueData, "CBL-CIR: TAIL-LIST of empty list", sp),
               encode_data (IR.EVar (tl, sp)) ty sp, IR.TOpaqueData
           in
           { oexpr = IR.EMatchList ({ IR.ml_list = list; ml_nil = nil; ml_head = hd;
                                      ml_tail = tl; ml_cons = cons }, sp);
             oty = ty; oscale = 0 }
       | _ -> fallback loc (op ^ " arity"))
  | "HEAD-LIST" ->
      (match args with
       | [ a ] ->
           let v = operand_value env a loc in
           let elem_ty, list_expr =
             match v.oty with
             | IR.TList et -> (et, v.oexpr)
             | IR.TOpaqueData -> (IR.TOpaqueData, IR.EUnop (IR.UnListData, v.oexpr, sp))
             | _ ->
                 ( IR.TOpaqueData,
                   IR.EUnop
                     (IR.UnListData, encode_data v.oexpr v.oty sp, sp) )
           in
           let e =
             with_option sp IR.TOpaqueData
               (IR.EListAt (list_expr, IR.EInt (Z.zero, sp), sp)) elem_ty
               "CBL-CIR: HEAD-LIST of empty list"
               (fun el -> encode_data el elem_ty sp)
           in
           { oexpr = e; oty = IR.TOpaqueData; oscale = 0 }
       | _ -> fallback loc "HEAD-LIST arity")
  | ("TX-VALID-FROM" | "TX-VALID-TO") as name -> intrinsic_value env name args loc
  | "VERIFY-ED25519-SIGNATURE" -> intrinsic_value env "verify-ed25519" args loc
  | "VERIFY-ECDSA-SECP256K1-SIGNATURE" ->
      intrinsic_value env "verify-ecdsa-secp256k1" args loc
  | "VERIFY-SCHNORR-SECP256K1-SIGNATURE" ->
      intrinsic_value env "verify-schnorr-secp256k1" args loc
  | "VALUE-OF-MINT-ASSET" -> intrinsic_value env "value-of-mint-asset" args loc
  | ("VALUE-OF-OUTPUT-ASSET" | "VALUE-OF-INPUT-ASSET"
     | "VALUE-OF-REFERENCE-INPUT-ASSET"
     | "VALUE-OF-NTH-OUTPUT-ASSET"
     | "VALUE-OF-NTH-INPUT-ASSET" | "VALUE-OF-NTH-REFERENCE-INPUT-ASSET") as fname ->
      intrinsic_value env fname args loc
  | ( "COMPLEMENT-BYTESTRING" | "SHIFT-BYTESTRING" | "ROTATE-BYTESTRING"
      | "TEST-BIT-BYTESTRING" | "WRITE-BIT-BYTESTRING" | "CONS-BYTESTRING"
      | "RIPEMD-160" | "COUNT-SET-BITS" | "FIND-FIRST-SET-BIT"
      | "EXP-MOD-INTEGER" ) as fname ->
      intrinsic_value env fname args loc
  | ("COUNT-TX-OUTPUTS-AT-SCRIPT" | "COUNT-TX-INPUTS-AT-SCRIPT") as fname ->
      intrinsic_value env fname args loc
  | "VALUE-PAID-TO-PUBKEY" -> intrinsic_value env "VALUE-PAID-TO-PUBKEY" args loc
  | "VALUE-SPENT-OF-ASSET" -> intrinsic_value env "VALUE-SPENT-OF-ASSET" args loc
  | ( "SUM-OUTPUT-VALUE-AT-SCRIPT" | "SUM-INPUT-VALUE-AT-SCRIPT"
    | "SUM-OUTPUT-VALUE-AT-ADDRESS"
    | "SUM-INPUT-VALUE-AT-ADDRESS"
    | "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
    | "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
    | "COUNT-TX-OUTPUTS-AT-SCRIPT-WITH-ASSET"
    | "COUNT-TX-INPUTS-AT-SCRIPT-WITH-ASSET" | "VALUE-ENTRY-COUNT" ) as fname ->
      intrinsic_value env fname args loc
  | "EQ-DATA" -> intrinsic_value env "DATA-EQUALS" args loc
  | "COUNT-SIGNATURES-IN" -> intrinsic_value env fname args loc
  | "INTEGER-TO-BYTESTRING" -> intrinsic_value env "integer-to-bytestring" args loc
  | _ when String.starts_with ~prefix:"BLS12-381-" (upper fname) ->
      intrinsic_value env
        (String.map (fun c -> if c = '-' then '_' else c) fname) args loc
  | other -> fallback loc (Printf.sprintf "FUNCTION %s" other)

and intrinsic_value ?operands (env : env) (name : string) (args : operand list)
    (loc : Ast.loc) : oval =
  let sp = sp_of loc in
  let vals = match operands with
    | Some vs -> vs
    | None -> List.map (fun a -> operand_value env a loc) args in
  let need n =
    if List.length vals <> n then
      fallback loc
        (Printf.sprintf "CALL %s expects %d argument(s), got %d" name n (List.length vals))
  in
  (* CABOL map intrinsics compare the wire Data key and return the
     first matching value as Data. The value can itself be a map. *)
  let raw_map m =
    let ty = IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData } in
    IR.EUnop (IR.DecodeData ty, data_of_oval m sp, sp)
  in
  let lookup m k = IR.EMapLookup (raw_map m, data_of_oval k sp, sp) in
  (* Direct indexing exposes constant offsets and elides the dynamic
     negative-index branch without changing the out-of-range arm. *)
  let field_helper name =
    match as_int_value (List.nth vals 1) 0 loc with
    | IR.EInt (n, _) when Z.sign n >= 0 -> None
    | _ -> List.assoc_opt name env.ctx.helpers
  in
  let data_field (d : oval) (idx : oval) (conv : IR.expr -> oval) : oval =
    let data = data_of_oval d sp in
    let fields = IR.EUnop (IR.UnConstrFields, data, sp) in
    let idx_e = as_int_value idx 0 loc in
    let probe = conv (IR.EVar (fresh "probe", sp)) in
    let elem_ty = IR.TOpaqueData in
    let _ = probe in
    let got = fresh "df" in
    ignore got;
    let result_ty = (conv (IR.EUnit sp)).oty in
    let e =
      let field_e =
        nth_list sp fields idx_e elem_ty IR.TOpaqueData
          "CBL-CIR: data-constr-field index out of range"
      in
      (conv field_e).oexpr
    in
    { oexpr = e; oty = result_ty; oscale = 0 }
  in
  (* First ledger element (in ledger order) paying the given script
     hash and carrying an inline datum, captured by a fold that keeps
     the first capture and never re-reads later matches. A missing
     match rejects with [msg]; a matched element without an inline
     datum rejects inside [OutInlineDatum] -- both exactly as the
     legacy CPS walkers in transform_v3_helpers.ml. *)
  let first_inline_datum ?(by_ref = false) (coll : IR.collection) (is_input : bool)
      (hash : oval) (msg : string) : IR.expr =
    let opt_ty =
      IR.TVariant
        { name = "CBL_RDF";
          arms =
            [ { IR.arm_tag = 0; IR.arm_name = "Some";
                IR.arm_fields = [ ("v", IR.TOpaqueData) ] };
              { IR.arm_tag = 1; IR.arm_name = "None"; IR.arm_fields = [] } ] }
    in
    let acc = fresh "rdfacc" and elem = fresh "rdfelem" and idxv = fresh "rdfi" in
    let ev = IR.EVar (elem, sp) in
    let pays =
      if by_ref then
        IR.EBinop (IR.Eq, IR.ETxInProj (IR.InOutRef, ev, sp), data_of_oval hash sp, sp)
      else
      let h = as_bytes_expr sp hash in
      if is_input then
        IR.ETxInProj (IR.InTxOut (IR.OutPaysScript h), ev, sp)
      else
        IR.ETxOutProj (IR.OutPaysScript h, ev, sp)
    in
    let inline_datum =
      if is_input then
        IR.ETxInProj (IR.InTxOut IR.OutInlineDatum, ev, sp)
      else
        IR.ETxOutProj (IR.OutInlineDatum, ev, sp)
    in
    let keep = fresh "rdfkeep" in
    let body =
      IR.EMatchVariant (IR.EVar (acc, sp),
        [ { IR.arm_tag = 0; IR.binders = [ (keep, IR.TOpaqueData) ];
            IR.arm_body = IR.EVar (acc, sp) };
          { IR.arm_tag = 1; IR.binders = [];
            IR.arm_body = IR.EMakeVariant (opt_ty, 0, [ inline_datum ], sp) } ],
        sp)
    in
    let found =
      IR.EFold ({ IR.fold_coll = coll; IR.fold_acc_ty = opt_ty;
                  IR.fold_acc_init = IR.EMakeVariant (opt_ty, 1, [], sp);
                  IR.fold_acc = acc; IR.fold_elem = elem;
                  IR.fold_index = idxv; IR.fold_pred = Some pays;
                  IR.fold_body = body }, sp)
    in
    with_option sp IR.TOpaqueData found IR.TOpaqueData msg (fun d -> d)
  in
  match upper name with
  | "READ-ATTESTED-DATUM-FIELD-INT" ->
      need 2;
      (match List.nth args 1 with
       | OpInteger _ -> ()
       | _ -> fallback loc "read-attested-datum-field-int field-index must be an integer literal");
      let datum = first_inline_datum ~by_ref:true IR.TxInputs true
          (List.hd vals) "CBL-CIR: no input found at expected outref" in
      data_field { oexpr = datum; oty = IR.TOpaqueData; oscale = 0 } (List.nth vals 1)
        (fun e -> { oexpr = IR.EUnop (IR.UnIData, e, sp); oty = IR.TInt; oscale = 0 })
  | ("READ-INPUT-DATUM-FIELD-INT" | "READ-INPUT-DATUM-FIELD-BYTES"
     | "READ-INPUT-DATUM-FIELD-DATA" | "READ-OUTPUT-DATUM-FIELD-INT"
     | "READ-OUTPUT-DATUM-FIELD-BYTES" | "READ-OUTPUT-DATUM-FIELD-DATA"
     | "READ-REFERENCE-INPUT-DATUM-FIELD-INT"
     | "READ-REFERENCE-INPUT-DATUM-FIELD-BYTES"
     | "READ-REFERENCE-INPUT-DATUM-FIELD-DATA") ->
      need 2;
      (match args with
       | [ _; OpInteger _ ] -> ()
       | _ ->
           fallback loc
             (Printf.sprintf "%s field-index must be an integer literal" name));
      let up = upper name in
      let coll, is_input, msg =
        if String.starts_with ~prefix:"READ-OUTPUT-" up then
          (IR.TxOutputs, false,
           "CBL-CIR: no output found at expected script-hash")
        else if String.starts_with ~prefix:"READ-REFERENCE-" up then
          (IR.TxRefInputs, true,
           "CBL-CIR: no reference input found at expected script-hash")
        else
          (IR.TxInputs, true,
           "CBL-CIR: no input found at expected script-hash")
      in
      let datum_oval =
        { oexpr = first_inline_datum coll is_input (List.nth vals 0) msg;
          oty = IR.TOpaqueData; oscale = 0 }
      in
      if String.ends_with ~suffix:"-INT" up then
        data_field datum_oval (List.nth vals 1)
          (fun e ->
            { oexpr = IR.EUnop (IR.UnIData, e, sp); oty = IR.TInt; oscale = 0 })
      else if String.ends_with ~suffix:"-BYTES" up then
        data_field datum_oval (List.nth vals 1)
          (fun e ->
            { oexpr = IR.EUnop (IR.UnBData, e, sp); oty = IR.TBytes; oscale = 0 })
      else
        data_field datum_oval (List.nth vals 1)
          (fun e -> { oexpr = e; oty = IR.TOpaqueData; oscale = 0 })
  | "READ-OUTPUT-DATUM" ->
      need 1;
      { oexpr =
          first_inline_datum IR.TxOutputs false (List.nth vals 0)
            "CBL-CIR: no output found at expected script-hash";
        oty = IR.TOpaqueData; oscale = 0 }
  | "DATA-CONSTR-FIELD-DATA" ->
      need 2;
      (match field_helper "DATA-CONSTR-FIELD-DATA" with
       | Some fn ->
           { oexpr = IR.ECall (fn, [ data_of_oval (List.nth vals 0) sp;
                                     as_int_value (List.nth vals 1) 0 loc ], sp);
             oty = IR.TOpaqueData; oscale = 0 }
       | None ->
           data_field (List.nth vals 0) (List.nth vals 1)
             (fun e -> { oexpr = e; oty = IR.TOpaqueData; oscale = 0 }))
  | "DATA-CONSTR-FIELD-BYTES" ->
      need 2;
      (match field_helper "DATA-CONSTR-FIELD-BYTES" with
       | Some fn ->
           { oexpr = IR.EUnop (IR.UnBData,
                        IR.ECall (fn, [ data_of_oval (List.nth vals 0) sp;
                                        as_int_value (List.nth vals 1) 0 loc ], sp), sp);
             oty = IR.TBytes; oscale = 0 }
       | None ->
           data_field (List.nth vals 0) (List.nth vals 1)
             (fun e -> { oexpr = IR.EUnop (IR.UnBData, e, sp); oty = IR.TBytes; oscale = 0 }))
  | "DATA-CONSTR-FIELD-INT" ->
      need 2;
      (match field_helper "DATA-CONSTR-FIELD-INT" with
       | Some fn ->
           { oexpr = IR.EUnop (IR.UnIData,
                        IR.ECall (fn, [ data_of_oval (List.nth vals 0) sp;
                                        as_int_value (List.nth vals 1) 0 loc ], sp), sp);
             oty = IR.TInt; oscale = 0 }
       | None ->
           data_field (List.nth vals 0) (List.nth vals 1)
             (fun e -> { oexpr = IR.EUnop (IR.UnIData, e, sp); oty = IR.TInt; oscale = 0 }))
  | "DATA-CONSTR-TAG" ->
      need 1;
      { oexpr = IR.EUnop (IR.UnConstrTag, data_of_oval (List.nth vals 0) sp, sp);
        oty = IR.TInt; oscale = 0 }
  | "DATA-EQUALS" ->
      need 2;
      { oexpr = IR.EBinop (IR.Eq, data_of_oval (List.nth vals 0) sp,
                            data_of_oval (List.nth vals 1) sp, sp);
        oty = IR.TBool; oscale = 0 }
  | "DATA-AS-INTEGER" ->
      need 1;
      { oexpr = IR.EUnop (IR.UnIData, data_of_oval (List.nth vals 0) sp, sp);
        oty = IR.TInt; oscale = 0 }
  | "DATA-AS-BYTESTRING" ->
      need 1;
      { oexpr = IR.EUnop (IR.UnBData, data_of_oval (List.nth vals 0) sp, sp);
        oty = IR.TBytes; oscale = 0 }
  | "APPEND-STRING" ->
      need 2;
      { oexpr = IR.EBinop (IR.AppendString, as_bytes_expr sp (List.nth vals 0), as_bytes_expr sp (List.nth vals 1), sp);
        oty = IR.TBytes; oscale = 0 }
  | "EQUALS-STRING" ->
      need 2;
      (* The RETURNING alphanumeric flag receives "1"/SPACE, the COBOL
         flag convention the legacy untyped store realised. *)
      { oexpr = IR.EIf (IR.EBinop (IR.EqualsString, as_bytes_expr sp (List.nth vals 0), as_bytes_expr sp (List.nth vals 1), sp),
                        IR.EBytes (Bytes.of_string "1", sp),
                        IR.EBytes (Bytes.of_string " ", sp), sp);
        oty = IR.TBytes; oscale = 0 }
  | "ENCODE-UTF8" ->
      need 1;
      { oexpr = IR.EUnop (IR.EncodeUtf8, as_bytes_expr sp (List.nth vals 0), sp);
        oty = IR.TBytes; oscale = 0 }
  | "DECODE-UTF8" ->
      need 1;
      { oexpr = IR.EUnop (IR.DecodeUtf8, as_bytes_expr sp (List.nth vals 0), sp);
        oty = IR.TBytes; oscale = 0 }
  | "CHOOSE-UNIT" ->
      need 1;
      let v = List.nth vals 0 in
      { oexpr = IR.EBinop (IR.ChooseUnit, IR.EUnit sp, v.oexpr, sp);
        oty = v.oty; oscale = v.oscale }
  | "MK-NIL-PAIR-DATA" ->
      need 0;
      { oexpr = IR.EUnop (IR.MapData, IR.EUnop (IR.MkNilPairData, IR.EUnit sp, sp), sp);
        oty = IR.TOpaqueData; oscale = 0 }
  | "CHOOSE-DATA" ->
      (* [choose-data d on-constr on-map on-list on-int on-bytes
         on-string]: CPS evaluates every operand eagerly, then
         [PChooseData] selects by Data constructor. Plutus
         [chooseData] has five branches (constr/map/list/int/bytes);
         the sixth (string) operand is evaluated but never selected
         — this backend's Data model has no String variant. Lower
         compositionally: bind data and all six branches eagerly to
         vars, compute the total [EDataKind] index once, then nest
         [EIf] on it. The five selected branches must share one type;
         worked examples (CU-212) use integer branches throughout. *)
      need 7;
      let selected = List.init 5 (fun i -> List.nth vals (i + 1)) in
      let result_ty = (List.hd selected).oty in
      if not (List.for_all (fun b -> b.oty = result_ty) selected) then
        fallback loc "choose-data branches have incompatible types";
      let norm (b : oval) : IR.expr * IR.ty =
        if IR.is_int_like b.oty then (as_int_value b 0 loc, IR.TInt)
        else if IR.is_bytes_like b.oty then (as_bytes_expr sp b, IR.TBytes)
        else (b.oexpr, b.oty)
      in
      let data_v = fresh "cd_data" in
      let data_e = data_of_oval (List.nth vals 0) sp in
      let branch_vs = List.map (fun _ -> fresh "cd_case") selected in
      let string_v = fresh "cd_case" in
      let string_b = List.nth vals 6 in
      let kind_v = fresh "cd_kind" in
      let kind_e = IR.EDataKind (IR.EVar (data_v, sp), sp) in
      let rec chain i = function
        | [] -> failwith "internal: choose-data chain"
        | [ v ] -> IR.EVar (v, sp)
        | v :: rest ->
            IR.EIf
              ( IR.EBinop
                  ( IR.Eq,
                    IR.EVar (kind_v, sp),
                    IR.EInt (Z.of_int i, sp),
                    sp ),
                IR.EVar (v, sp),
                chain (i + 1) rest,
                sp )
      in
      let body = chain 0 branch_vs in
      let body = IR.ELet (kind_v, IR.TInt, kind_e, body, sp) in
      let body =
        IR.ELet (string_v, string_b.oty, string_b.oexpr, body, sp)
      in
      let body =
        List.fold_left2
          (fun acc v b ->
            let e, ty = norm b in
            IR.ELet (v, ty, e, acc, sp))
          body (List.rev branch_vs) (List.rev selected)
      in
      let body = IR.ELet (data_v, IR.TOpaqueData, data_e, body, sp) in
      { oexpr = body;
        oty = result_ty;
        oscale = (if IR.is_int_like result_ty then 0 else (List.hd selected).oscale) }
  | "VALUE-PAID-TO-PUBKEY" ->
      need 3;
      (match List.assoc_opt "VALUE-PAID-TO-PUBKEY" env.ctx.helpers with
       | Some fn ->
           { oexpr = IR.ECall (fn, [ as_tbytes sp (List.nth vals 0);
                                     as_tbytes sp (List.nth vals 1);
                                     as_tbytes sp (List.nth vals 2) ], sp);
             oty = IR.TInt; oscale = 0 }
       | None ->
      let pkh = List.nth vals 0 and pol = List.nth vals 1 and nm = List.nth vals 2 in
      let e = fold_ledger_pred sp IR.TxOutputs
        (fun elem -> IR.ETxOutProj (IR.OutPaysPkh (as_bytes_expr sp pkh), IR.EVar (elem, sp), sp))
        (fun elem acc ->
          let amt = IR.ETxOutProj (IR.OutAsset { policy = as_bytes_expr sp pol; token = as_bytes_expr sp nm }, IR.EVar (elem, sp), sp) in
          IR.EBinop (IR.Add, IR.EVar (acc, sp), amt, sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 })
  | "VALUE-GEQ" ->
      need 2;
      let payee = List.nth vals 0 and expecting = List.nth vals 1 in
      let raw_ty = IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData } in
      let exp_map =
        IR.EUnop (IR.DecodeData raw_ty, data_of_oval expecting sp, sp)
      in
      let payee_d = data_of_oval payee sp in
      (* Output pays [payee] iff its address credential is
         Constr 0 (PubKey) whose hash Data equals the payee Data —
         the legacy [value_paid_to_pubkey_lookup] test. Comparing
         Data (not coercing the payee to bytes) means a non-bytes
         payee simply never matches (paid reads 0), as in legacy. *)
      let pays_payee elem =
        let addr_d =
          IR.ETxOutProj (IR.OutAddressData, IR.EVar (elem, sp), sp)
        in
        let addr_flds = IR.EUnop (IR.UnConstrFields, addr_d, sp) in
        let cred =
          nth_list sp addr_flds (IR.EInt (Z.zero, sp)) IR.TOpaqueData
            IR.TOpaqueData "CBL-CIR: value-geq address shape"
        in
        let credv = fresh "vgcred" in
        let hash =
          nth_list sp
            (IR.EUnop (IR.UnConstrFields, IR.EVar (credv, sp), sp))
            (IR.EInt (Z.zero, sp)) IR.TOpaqueData IR.TOpaqueData
            "CBL-CIR: value-geq credential shape"
        in
        IR.ELet (credv, IR.TOpaqueData, cred,
          IR.EIf
            (IR.EBinop (IR.Eq,
                        IR.EUnop (IR.UnConstrTag, IR.EVar (credv, sp), sp),
                        IR.EInt (Z.zero, sp), sp),
             IR.EBinop (IR.Eq, hash, payee_d, sp),
             IR.EBool (false, sp), sp), sp)
      in
      let one = IR.EInt (Z.one, sp) and zero = IR.EInt (Z.zero, sp) in
      (* Sum one asset over outputs paid to [payee] by raw Data-key
         lookup in each output's Value map, mirroring the legacy
         [value_of_asset_lookup]: a non-bytes policy/token key simply
         never matches (absent reads 0), it does not fault. *)
      let paid_sum pol_d nm_d =
        fold_ledger_pred sp IR.TxOutputs pays_payee
          (fun elem acc ->
            let out_val =
              IR.ETxOutProj (IR.OutValueData, IR.EVar (elem, sp), sp)
            in
            let amt = raw_asset_qty sp out_val pol_d nm_d in
            IR.EBinop (IR.Add, IR.EVar (acc, sp), amt, sp))
      in
      let oacc = fresh "vgacc" and opol = fresh "vgpol" and oinn = fresh "vginn" in
      let inner_fold =
        let iacc = fresh "vgiacc" and itok = fresh "vgtok" and iqty = fresh "vgqty" in
        let qty_i = IR.EUnop (IR.UnIData, IR.EVar (iqty, sp), sp) in
        let body =
          IR.EIf
            (IR.EBinop (IR.Eq, IR.EVar (iacc, sp), one, sp),
             IR.EIf
               (IR.EBinop
                  (IR.Lte, qty_i,
                   paid_sum (IR.EVar (opol, sp)) (IR.EVar (itok, sp)), sp),
                one, zero, sp),
             zero, sp)
        in
        IR.EMapFold
          ({ IR.map_fold_map =
               IR.EUnop (IR.DecodeData raw_ty, IR.EVar (oinn, sp), sp);
             IR.map_fold_acc_ty = IR.TInt;
             IR.map_fold_acc_init = one;
             IR.map_fold_acc = iacc;
             IR.map_fold_key = itok;
             IR.map_fold_value = iqty;
             IR.map_fold_body = body }, sp)
      in
      let outer_body =
        IR.EIf (IR.EBinop (IR.Eq, IR.EVar (oacc, sp), one, sp), inner_fold, zero, sp)
      in
      let e =
        IR.EMapFold
          ({ IR.map_fold_map = exp_map;
             IR.map_fold_acc_ty = IR.TInt;
             IR.map_fold_acc_init = one;
             IR.map_fold_acc = oacc;
             IR.map_fold_key = opol;
             IR.map_fold_value = oinn;
             IR.map_fold_body = outer_body }, sp)
      in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "VALUE-PAID-TO-OWN-SCRIPT" ->
      need 2;
      ic_require_own_identity_purpose env.ctx loc "value-paid-to-own-script";
      let pol = List.nth vals 0 and nm = List.nth vals 1 in
      let e = with_own_script_hash env.ctx sp (fun own ->
        fold_ledger_pred sp IR.TxOutputs
          (fun elem -> IR.ETxOutProj (IR.OutPaysScript (IR.EVar (own, sp)), IR.EVar (elem, sp), sp))
          (fun elem acc ->
            let amt = IR.ETxOutProj (IR.OutAsset { policy = as_bytes_expr sp pol; token = as_bytes_expr sp nm }, IR.EVar (elem, sp), sp) in
            IR.EBinop (IR.Add, IR.EVar (acc, sp), amt, sp))) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "VALUE-OF-NTH-OUTPUT-ASSET" | "VALUE-OF-NTH-INPUT-ASSET" | "VALUE-OF-NTH-REFERENCE-INPUT-ASSET" ->
      need 3;
      (match (if upper name = "VALUE-OF-NTH-OUTPUT-ASSET" then
                List.assoc_opt "VALUE-OF-NTH-OUTPUT-ASSET" env.ctx.helpers else None) with
       | Some fn ->
           { oexpr = IR.ECall (fn, [ as_int_value (List.nth vals 0) 0 loc;
                                     as_tbytes sp (List.nth vals 1);
                                     as_tbytes sp (List.nth vals 2) ], sp);
             oty = IR.TInt; oscale = 0 }
       | None ->
      let idx = List.nth vals 0 and pol = List.nth vals 1 and nm = List.nth vals 2 in
      let coll, proj =
        match upper name with
        | "VALUE-OF-NTH-OUTPUT-ASSET" ->
            (IR.ETxOutputs sp, fun e ->
              match output_value_map_bounds env.ctx with
              | Some bounds ->
                  bounded_asset_qty sp pol nm
                    (IR.ETxOutProj (IR.OutValueData, e, sp)) bounds
              | None ->
                  IR.ETxOutProj (IR.OutAsset { policy = as_bytes_expr sp pol; token = as_bytes_expr sp nm }, e, sp))
        | "VALUE-OF-NTH-INPUT-ASSET" ->
            (IR.ETxInputs sp, fun e ->
              match input_value_map_bounds env.ctx with
              | Some bounds ->
                  bounded_asset_qty sp pol nm
                    (IR.ETxInProj (IR.InTxOut IR.OutValueData, e, sp)) bounds
              | None ->
                  IR.ETxInProj (IR.InTxOut (IR.OutAsset { policy = as_bytes_expr sp pol; token = as_bytes_expr sp nm }), e, sp))
        | _ ->
            (IR.ETxRefInputs sp, fun e -> IR.ETxInProj (IR.InTxOut (IR.OutAsset { policy = as_bytes_expr sp pol; token = as_bytes_expr sp nm }), e, sp))
      in
      let idx_e = as_int_value idx 0 loc in
      let e =
        with_option sp IR.TInt (IR.EListAt (coll, idx_e, sp)) IR.TOpaqueData
          "CBL-CIR: value-of-nth-*-asset index out of range" proj
      in
      { oexpr = e; oty = IR.TInt; oscale = 0 })
  | "VALUE-OF-MINT-ASSET" ->
      need 2;
      let pol = List.hd vals and token = List.nth vals 1 in
      let qty =
        match value_map_bounds env.ctx
                ["MINT-VALUE-POLICIES"; "MINT-ASSET-POLICIES"]
                ["MINT-VALUE-TOKENS"; "MINT-ASSET-TOKENS"] with
        | Some bounds when IR.is_bytes_like pol.oty && IR.is_bytes_like token.oty ->
            bounded_asset_qty sp pol token
              (encode_data (IR.ETxMintData sp) IR.value_ty sp) bounds
        | _ when IR.is_bytes_like pol.oty && IR.is_bytes_like token.oty ->
            IR.EMintQty (pol.oexpr, token.oexpr, sp)
        | _ ->
          raw_asset_qty sp (encode_data (IR.ETxMintData sp) IR.value_ty sp)
            (data_of_oval pol sp) (data_of_oval token sp)
      in
      { oexpr = qty; oty = IR.TInt; oscale = 0 }
  | "COUNT-MINT-ASSETS" ->
      need 0;
      let acc = fresh "assets" and tokens = fresh "tokens" in
      let count = IR.EListLen (IR.EMapKeys (IR.EVar (tokens, sp), sp), sp) in
      let fold = { IR.map_fold_map = IR.ETxMintData sp;
        map_fold_acc_ty = IR.TInt; map_fold_acc_init = IR.EInt (Z.zero, sp);
        map_fold_acc = acc; map_fold_key = fresh "policy"; map_fold_value = tokens;
        map_fold_body = IR.EBinop (IR.Add, IR.EVar (acc, sp), count, sp) } in
      { oexpr = IR.EMapFold (fold, sp); oty = IR.TInt; oscale = 0 }
  | "COUNT-MINT-ASSETS-UNDER-POLICY" ->
      need 1;
      let pol = List.nth vals 0 in
      let v = fresh "tokens" in
      let inner = IR.TMap { key = IR.TBytes; value = IR.TInt } in
      let lookup = IR.EMapLookup (IR.ETxMintData sp, as_tbytes sp pol, sp) in
      let count = IR.EListLen (IR.EMapKeys (IR.EVar (v, sp), sp), sp) in
      let e = IR.EMatchVariant (lookup,
        [ { IR.arm_tag = 0; binders = [ (v, inner) ]; arm_body = count };
          { IR.arm_tag = 1; binders = []; arm_body = IR.EInt (Z.zero, sp) } ], sp) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "SUM-OUTPUT-VALUE-OF-ASSET" | "SUM-INPUT-VALUE-OF-ASSET"
  | "SUM-REFERENCE-INPUT-VALUE-OF-ASSET" ->
      need 2;
      let pol = List.nth vals 0 and nm = List.nth vals 1 in
      let is_output = upper name = "SUM-OUTPUT-VALUE-OF-ASSET" in
      let is_input = upper name = "SUM-INPUT-VALUE-OF-ASSET" in
      let coll =
        if is_output then IR.TxOutputs
        else if is_input then IR.TxInputs
        else IR.TxRefInputs
      in
      let e = fold_declared env.ctx sp coll (fun elem acc ->
        let amt = ledger_asset_qty env.ctx sp coll (IR.EVar (elem, sp)) pol nm in
        IR.EBinop (IR.Add, IR.EVar (acc, sp), amt, sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "VALUE-OF-INPUT-ASSET" | "VALUE-OF-REFERENCE-INPUT-ASSET" ->
      need 3;
      (match List.nth args 0 with
       | OpInteger n ->
           let pol = List.nth vals 1 and nm = List.nth vals 2 in
           let is_input = upper name = "VALUE-OF-INPUT-ASSET" in
           let coll = if is_input then IR.ETxInputs sp else IR.ETxRefInputs sp in
           let e =
             with_option sp IR.TInt
               (IR.EListAt (coll, IR.EInt (Z.of_int n, sp), sp))
               IR.TOpaqueData
               (Printf.sprintf "CBL-CIR: %s index out of range"
                  (String.lowercase_ascii name))
               (fun out ->
                 let value_data =
                   IR.ETxInProj (IR.InTxOut IR.OutValueData, out, sp)
                 in
                 match (is_input, input_value_map_bounds env.ctx) with
                 | true, Some bounds ->
                     bounded_asset_qty sp pol nm value_data bounds
                 | _ ->
                     IR.ETxInProj
                       (IR.InTxOut
                          (IR.OutAsset
                             { policy = as_bytes_expr sp pol;
                               token = as_bytes_expr sp nm }), out, sp))
           in
           { oexpr = e; oty = IR.TInt; oscale = 0 }
       | _ ->
           fallback loc
             (Printf.sprintf "%s index must be an integer literal"
                (String.lowercase_ascii name)))
  | "COUNT-OUTPUT-ASSETS" | "COUNT-INPUT-ASSETS" ->
      need 1;
      (match List.nth args 0 with
       | OpInteger n ->
           let is_output = upper name = "COUNT-OUTPUT-ASSETS" in
           let coll = if is_output then IR.ETxOutputs sp else IR.ETxInputs sp in
           let bounds =
             if is_output then output_value_map_bounds env.ctx
             else input_value_map_bounds env.ctx
           in
           let inner_ty = IR.TMap { key = IR.TBytes; value = IR.TInt } in
           let outer_ty = IR.TMap { key = IR.TBytes; value = inner_ty } in
           let count_outer outer_map =
             match bounds with
             | None ->
                 let acc = fresh "caoacc" and tokv = fresh "caotok" in
                 let cnt =
                   IR.EListLen (IR.EMapKeys (IR.EVar (tokv, sp), sp), sp)
                 in
                 IR.EMapFold
                   ({ IR.map_fold_map = outer_map;
                      IR.map_fold_acc_ty = IR.TInt;
                      IR.map_fold_acc_init = IR.EInt (Z.zero, sp);
                      IR.map_fold_acc = acc;
                      IR.map_fold_key = fresh "caopol";
                      IR.map_fold_value = tokv;
                      IR.map_fold_body =
                        IR.EBinop (IR.Add, IR.EVar (acc, sp), cnt, sp) }, sp)
             | Some (plimit, tlimit) ->
                 let acc_ty =
                   IR.TRecord
                     { name = "CBCAOACC"; constr_tag = 0;
                       arity = IR.Exact_arity;
                       fields = [ ("seen", IR.TInt); ("total", IR.TInt) ] }
                 in
                 let mkacc seen total =
                   IR.EMakeRecord (acc_ty, [ seen; total ], sp)
                 in
                 let proj acc i = IR.EProject (IR.EVar (acc, sp), i, sp) in
                 let zero = IR.EInt (Z.zero, sp) and one = IR.EInt (Z.one, sp) in
                 let iacc = fresh "caoiacc" in
                 let inner_body =
                   IR.EIf
                     (IR.EBinop
                        (IR.Gte, proj iacc 0,
                         IR.EInt (Z.of_int tlimit, sp), sp),
                      IR.EVar (iacc, sp),
                      mkacc
                        (IR.EBinop (IR.Add, proj iacc 0, one, sp))
                        (IR.EBinop (IR.Add, proj iacc 1, one, sp)), sp)
                 in
                 let inner_fold tok_map =
                   IR.EMapFold
                     ({ IR.map_fold_map = tok_map;
                        IR.map_fold_acc_ty = acc_ty;
                        IR.map_fold_acc_init = mkacc zero zero;
                        IR.map_fold_acc = iacc;
                        IR.map_fold_key = fresh "caotok";
                        IR.map_fold_value = fresh "caoqty";
                        IR.map_fold_body = inner_body }, sp)
                 in
                 let oacc = fresh "caoacc" and tokv = fresh "caotok" in
                 let ires = fresh "caoires" in
                 let outer_body =
                   IR.EIf
                     (IR.EBinop
                        (IR.Gte, proj oacc 0,
                         IR.EInt (Z.of_int plimit, sp), sp),
                      IR.EVar (oacc, sp),
                      IR.ELet
                        (ires, acc_ty,
                         inner_fold (IR.EVar (tokv, sp)),
                         mkacc
                           (IR.EBinop (IR.Add, proj oacc 0, one, sp))
                           (IR.EBinop
                              (IR.Add, proj oacc 1, proj ires 1, sp)), sp), sp)
                 in
                 let outer_fold =
                   IR.EMapFold
                     ({ IR.map_fold_map = outer_map;
                        IR.map_fold_acc_ty = acc_ty;
                        IR.map_fold_acc_init = mkacc zero zero;
                        IR.map_fold_acc = oacc;
                        IR.map_fold_key = fresh "caopol";
                        IR.map_fold_value = tokv;
                        IR.map_fold_body = outer_body }, sp)
                 in
                 let res = fresh "caores" in
                 IR.ELet (res, acc_ty, outer_fold, proj res 1, sp)
           in
           let e =
             with_option sp IR.TInt
               (IR.EListAt (coll, IR.EInt (Z.of_int n, sp), sp))
               IR.TOpaqueData
               (Printf.sprintf "CBL-CIR: %s index out of range"
                  (String.lowercase_ascii name))
               (fun elem ->
                 let value_data =
                   if is_output then
                     IR.ETxOutProj (IR.OutValueData, elem, sp)
                   else
                     IR.ETxInProj (IR.InTxOut IR.OutValueData, elem, sp)
                 in
                 count_outer
                   (IR.EUnop (IR.DecodeData outer_ty, value_data, sp)))
           in
           { oexpr = e; oty = IR.TInt; oscale = 0 }
       | _ ->
           fallback loc
             (Printf.sprintf "%s index must be an integer literal"
                (String.lowercase_ascii name)))
  | "COUNT-TX-REFERENCE-INPUTS-AT-SCRIPT" ->
      need 1;
      let h = List.nth vals 0 in
      let e = fold_declared env.ctx sp IR.TxRefInputs (fun elem acc ->
        let pays =
          IR.ETxInProj
            (IR.InTxOut (IR.OutPaysScript (as_bytes_expr sp h)),
             IR.EVar (elem, sp), sp)
        in
        IR.EIf (pays, IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp), IR.EVar (acc, sp), sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "COUNT-TX-VOTES" ->
      need 0;
      { oexpr = IR.EListLen (IR.EMapKeys (IR.ETxVotes sp, sp), sp);
        oty = IR.TInt; oscale = 0 }
  | "GET-CURRENT-TIME" ->
      need 0;
      (* The return variable often has the same name as the field.
         Only a resolved ledger field may supply this value. *)
      let names = [ "CURRENT-TIME"; "SCR-CURRENT-TIME" ] in
      (match List.find_opt (fun n ->
           List.exists (fun (_, (d : data_description), _) -> same_name d.name n) (linkage_paths env.ctx)) names with
       | Some name ->
           let path, desc, _ = resolve_linkage env.ctx [name] loc in
           fst (linkage_value ~qualified:true ~subs:[] env path desc loc)
       | None -> fallback loc "get-current-time requires a CURRENT-TIME or SCR-CURRENT-TIME LINKAGE field")
  | "OWN-SCRIPT-CREDENTIAL" ->
      need 0;
      ic_require_own_identity_purpose env.ctx loc "own-script-credential";
      own_script_credential_oval env.ctx sp
  | "OWN-SCRIPT-HASH" ->
      need 0;
      ic_require_own_identity_purpose env.ctx loc "own-script-hash";
      own_script_hash_oval env.ctx sp
  | "REWARD-CREDENTIAL" ->
      need 0;
      xr_require_rewarding env.ctx loc "reward-credential";
      { oexpr = IR.EScriptInfoArg (IR.SIRewardCred, sp);
        oty = IR.TOpaqueData; oscale = 0 }
  | "COUNT-TX-WITHDRAWALS" ->
      need 0;
      { oexpr =
          IR.EListLen (IR.EMapKeys (IR.ETxWithdrawals sp, sp), sp);
        oty = IR.TInt; oscale = 0 }
  | "COUNT-TX-WITHDRAWALS-AT-CREDENTIAL"
  | "WITHDRAWAL-LOVELACE-AT-CREDENTIAL" ->
      need 1;
      let cred_d = data_of_oval (List.nth vals 0) sp in
      let acc = fresh "wdracc" in
      let keyv = fresh "wdrc_key" and valv = fresh "wdrc_val" in
      let matched =
        IR.EBinop (IR.Eq, IR.EVar (keyv, sp), cred_d, sp)
      in
      let delta =
        if upper name = "COUNT-TX-WITHDRAWALS-AT-CREDENTIAL" then
          IR.EInt (Z.one, sp)
        else IR.EVar (valv, sp)
      in
      let zero = IR.EInt (Z.zero, sp) in
      let body =
        IR.EIf (matched,
                IR.EBinop (IR.Add, IR.EVar (acc, sp), delta, sp),
                IR.EVar (acc, sp), sp)
      in
      let e =
        IR.EMapFold
          ({ IR.map_fold_map = IR.ETxWithdrawals sp;
             IR.map_fold_acc_ty = IR.TInt;
             IR.map_fold_acc_init = zero;
             IR.map_fold_acc = acc;
             IR.map_fold_key = keyv;
             IR.map_fold_value = valv;
             IR.map_fold_body = body }, sp)
      in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "SUM-WITHDRAWAL-LOVELACE" ->
      need 0;
      let acc = fresh "wdrsacc" in
      let keyv = fresh "wdrs_key" and valv = fresh "wdrs_val" in
      let body =
        IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EVar (valv, sp), sp)
      in
      let e =
        IR.EMapFold
          ({ IR.map_fold_map = IR.ETxWithdrawals sp;
             IR.map_fold_acc_ty = IR.TInt;
             IR.map_fold_acc_init = IR.EInt (Z.zero, sp);
             IR.map_fold_acc = acc;
             IR.map_fold_key = keyv;
             IR.map_fold_value = valv;
             IR.map_fold_body = body }, sp)
      in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "SCRIPT-CREDENTIAL-EQUALS" ->
      need 2;
      { oexpr = IR.EBinop (IR.Eq, data_of_oval (List.nth vals 0) sp, data_of_oval (List.nth vals 1) sp, sp);
        oty = IR.TBool; oscale = 0 }
  | "COUNT-TX-INPUTS" -> need 0; { oexpr = IR.EListLen (IR.ETxInputs sp, sp); oty = IR.TInt; oscale = 0 }
  | "COUNT-TX-OUTPUTS" -> need 0; { oexpr = IR.EListLen (IR.ETxOutputs sp, sp); oty = IR.TInt; oscale = 0 }
  | "COUNT-TX-REFERENCE-INPUTS" -> need 0; { oexpr = IR.EListLen (IR.ETxRefInputs sp, sp); oty = IR.TInt; oscale = 0 }
  | "COUNT-TX-OUTPUTS-AT-SCRIPT" | "COUNT-TX-INPUTS-AT-SCRIPT" ->
      need 1;
      let h = List.nth vals 0 in
      let coll = if upper name = "COUNT-TX-OUTPUTS-AT-SCRIPT" then IR.TxOutputs else IR.TxInputs in
      let bound =
        txinfo_occurs_bound env.ctx
          (if upper name = "COUNT-TX-OUTPUTS-AT-SCRIPT" then 2 else 0)
      in
      let e = fold_ledger_bounded sp coll bound (fun elem acc ->
        let pays =
          if upper name = "COUNT-TX-OUTPUTS-AT-SCRIPT" then
            IR.ETxOutProj (IR.OutPaysScript h.oexpr, IR.EVar (elem, sp), sp)
          else
            IR.ETxInProj (IR.InTxOut (IR.OutPaysScript h.oexpr), IR.EVar (elem, sp), sp)
        in
        IR.EIf (pays, IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp), IR.EVar (acc, sp), sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "COUNT-TX-OUTPUTS-AT-OWN-SCRIPT" ->
      need 0;
      ic_require_own_identity_purpose env.ctx loc
        "count-tx-outputs-at-own-script";
      let e = with_own_script_hash env.ctx sp (fun own ->
        fold_declared env.ctx sp IR.TxOutputs (fun elem acc ->
          let pays = IR.ETxOutProj (IR.OutPaysScript (IR.EVar (own, sp)), IR.EVar (elem, sp), sp) in
          IR.EIf (pays, IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp), IR.EVar (acc, sp), sp))) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "SUM-OUTPUT-LOVELACE" | "SUM-INPUT-LOVELACE" ->
      let coll = if upper name = "SUM-OUTPUT-LOVELACE" then IR.TxOutputs else IR.TxInputs in
      need 0;
      let e = fold_declared env.ctx sp coll (fun elem acc ->
        let amt =
          if upper name = "SUM-OUTPUT-LOVELACE" then
            IR.ETxOutProj (IR.OutLovelace, IR.EVar (elem, sp), sp)
          else
            IR.ETxInProj (IR.InTxOut IR.OutLovelace, IR.EVar (elem, sp), sp)
        in
        IR.EBinop (IR.Add, IR.EVar (acc, sp), amt, sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "SHA2-256" -> need 1; { oexpr = IR.EUnop (IR.Sha2_256, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "SHA3-256" -> need 1; { oexpr = IR.EUnop (IR.Sha3_256, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "BLAKE2B-256" -> need 1; { oexpr = IR.EUnop (IR.Blake2b_256, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "BLAKE2B-224" -> need 1; { oexpr = IR.EUnop (IR.Blake2b_224, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "KECCAK-256" -> need 1; { oexpr = IR.EUnop (IR.Keccak_256, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "RIPEMD-160" -> need 1; { oexpr = IR.EUnop (IR.Ripemd160, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "COUNT-SET-BITS" ->
      need 1;
      { oexpr = IR.EUnop (IR.CountSetBits, as_tbytes sp (List.nth vals 0), sp); oty = IR.TInt; oscale = 0 }
  | "FIND-FIRST-SET-BIT" ->
      need 1;
      { oexpr = IR.EUnop (IR.FindFirstSetBit, as_tbytes sp (List.nth vals 0), sp); oty = IR.TInt; oscale = 0 }
  | "VERIFY-ED25519" ->
      need 3;
      { oexpr = IR.ETernop (IR.VerifyEd25519, as_tbytes sp (List.nth vals 0),
                             as_tbytes sp (List.nth vals 1), as_tbytes sp (List.nth vals 2), sp);
        oty = IR.TBool; oscale = 0 }
  | "VERIFY-ECDSA-SECP256K1" | "VERIFY_ECDSA_SECP256K1"
  | "VERIFY-ECDSA-SECP256K1-SIGNATURE" | "VERIFY_ECDSA_SECP256K1_SIGNATURE" ->
      need 3;
      { oexpr = IR.ETernop (IR.VerifyEcdsaSecp256k1, as_tbytes sp (List.nth vals 0),
                             as_tbytes sp (List.nth vals 1), as_tbytes sp (List.nth vals 2), sp);
        oty = IR.TBool; oscale = 0 }
  | "VERIFY-SCHNORR-SECP256K1" | "VERIFY_SCHNORR_SECP256K1"
  | "VERIFY-SCHNORR-SECP256K1-SIGNATURE" | "VERIFY_SCHNORR_SECP256K1_SIGNATURE" ->
      need 3;
      { oexpr = IR.ETernop (IR.VerifySchnorrSecp256k1, as_tbytes sp (List.nth vals 0),
                             as_tbytes sp (List.nth vals 1), as_tbytes sp (List.nth vals 2), sp);
        oty = IR.TBool; oscale = 0 }
  | "COMPLEMENT-BYTESTRING" ->
      need 1;
      { oexpr = IR.EUnop (IR.ComplementBytes, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "SHIFT-BYTERING" -> fallback loc "CALL SHIFT-BYTERING"
  | "SHIFT-BYTESTRING" ->
      need 2;
      { oexpr = IR.EBinop (IR.ShiftBytes, as_tbytes sp (List.nth vals 0), as_int_value (List.nth vals 1) 0 loc, sp); oty = IR.TBytes; oscale = 0 }
  | "ROTATE-BYTESTRING" ->
      need 2;
      { oexpr = IR.EBinop (IR.RotateBytes, as_tbytes sp (List.nth vals 0), as_int_value (List.nth vals 1) 0 loc, sp); oty = IR.TBytes; oscale = 0 }
  | "TEST-BIT-BYTESTRING" ->
      need 2;
      { oexpr = IR.EBinop (IR.ReadBit, as_tbytes sp (List.nth vals 0), as_int_value (List.nth vals 1) 0 loc, sp); oty = IR.TBool; oscale = 0 }
  | "WRITE-BIT-BYTESTRING" ->
      need 3;
      (* CABOL accepts a single bit position. The ledger builtin
         expects a list even when just one bit is being changed. *)
      let position = List.nth vals 1 in
      let indices =
        if IR.is_int_like position.oty then
          IR.EListCons (as_int_value position 0 loc, IR.EListNil (IR.TInt, sp), sp)
        else position.oexpr
      in
      { oexpr = IR.ETernop (IR.WriteBits, as_tbytes sp (List.hd vals),
                   indices, as_bool_value (List.nth vals 2) loc, sp);
        oty = IR.TBytes; oscale = 0 }
  | "CONS-BYTESTRING" ->
      need 2;
      { oexpr = IR.EBinop (IR.ConsByte, as_int_value (List.nth vals 0) 0 loc, as_tbytes sp (List.nth vals 1), sp); oty = IR.TBytes; oscale = 0 }
  | "REPLICATE-BYTE" ->
      need 2;
      { oexpr = IR.EBinop (IR.ReplicateByte, as_int_value (List.nth vals 0) 0 loc, as_int_value (List.nth vals 1) 0 loc, sp); oty = IR.TBytes; oscale = 0 }
  | "EXP-MOD-INTEGER" ->
      need 3;
      { oexpr = IR.ETernop (IR.ExpModInteger, as_int_value (List.nth vals 0) 0 loc, as_int_value (List.nth vals 1) 0 loc, as_int_value (List.nth vals 2) 0 loc, sp); oty = IR.TInt; oscale = 0 }
  | "INTEGER-TO-BYTESTRING" ->
      need 3;
      (* Static width check: both width and value constant (unsigned
         encoding, as in [Eval_reference.integer_to_bytestring]) —
         refuse before the script would fault at runtime. *)
      (match (List.nth vals 1).oexpr, (List.nth vals 2).oexpr with
       | IR.EInt (w, _), IR.EInt (v, _)
         when Z.sign w > 0
              && (Z.sign v < 0
                  || Z.gt (Z.of_int ((Z.numbits v + 7) / 8)) w) ->
           Cabol_cps.Transform_error.raise_located (Some loc)
             (Printf.sprintf
                "FUNCTION INTEGER-TO-BYTESTRING: value %s does not fit in \
                 width %s (%s byte(s)) — UPLC integerToByteString fails \
                 the script; raise the width"
                (Z.to_string v) (Z.to_string w) (Z.to_string w))
       | _ -> ());
      { oexpr = IR.ETernop (IR.IntegerToByteString, as_bool_value (List.nth vals 0) loc, as_int_value (List.nth vals 1) 0 loc, as_int_value (List.nth vals 2) 0 loc, sp); oty = IR.TBytes; oscale = 0 }
  | "BYTESTRING-TO-INTEGER" ->
      need 2;
      { oexpr = IR.EBinop (IR.ByteStringToInteger, as_bool_value (List.nth vals 0) loc, as_tbytes sp (List.nth vals 1), sp); oty = IR.TInt; oscale = 0 }
  | "MAP-ENTRY-COUNT" ->
      need 1;
      { oexpr = IR.EListLen (IR.EMapKeys (raw_map (List.hd vals), sp), sp);
        oty = IR.TInt; oscale = 0 }
  | "MAP-CONTAINS-KEY" ->
      need 2;
      let opt = lookup (List.nth vals 0) (List.nth vals 1) in
      let e = IR.EMatchVariant (opt,
        [ { IR.arm_tag = 0; binders = [ (fresh "mkv", IR.TOpaqueData) ];
            arm_body = IR.EInt (Z.one, sp) };
          { IR.arm_tag = 1; binders = []; arm_body = IR.EInt (Z.zero, sp) } ], sp) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "MAP-VALUE-OF-KEY" ->
      need 2;
      let opt = lookup (List.nth vals 0) (List.nth vals 1) in
      let e = with_option sp IR.TOpaqueData opt IR.TOpaqueData
                "CBL-CIR: map key not found" (fun x -> x) in
      { oexpr = e; oty = IR.TOpaqueData; oscale = 0 }
  | "COUNT-SIGNATURES-IN" ->
      (* Count enabled claims, not signatories. An enabled claim with
         no matching signer rejects, even if the threshold is zero. *)
      let zero = IR.EInt (Z.zero, sp) and one = IR.EInt (Z.one, sp) in
      let signers =
        IR.EUnop (IR.DecodeData (IR.TList IR.TOpaqueData),
          encode_data (IR.ETxSignatories sp) (IR.TList IR.TBytes) sp, sp)
      in
      let rec count = function
        | [] -> zero
        | present :: signer :: rest ->
            let enabled = IR.EBinop (IR.Eq, as_int_value present 0 loc, one, sp) in
            let signed = bounded_signature env.ctx sp signer (fun () ->
                IR.EListMem (data_of_oval signer sp, signers, sp)) in
            let checked = IR.EIf (signed, one,
              IR.EReject (IR.TInt, "CBL-CIR: signature not found", sp), sp) in
            IR.EBinop (IR.Add, IR.EIf (enabled, checked, zero, sp), count rest, sp)
        | _ -> fallback loc "COUNT-SIGNATURES-IN requires present/signer pairs"
      in
      if vals = [] then fallback loc "COUNT-SIGNATURES-IN requires present/signer pairs";
      { oexpr = count vals; oty = IR.TInt; oscale = 0 }
  | "BLS12_381_G1_ADD" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsG1Add, (List.nth vals 0).oexpr, (List.nth vals 1).oexpr, sp); oty = IR.TBlsG1; oscale = 0 }
  | "BLS12_381_G1_EQUAL" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsG1Equal, (List.nth vals 0).oexpr, (List.nth vals 1).oexpr, sp); oty = IR.TBool; oscale = 0 }
  | "BLS12_381_G1_SCALARMUL" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsG1ScalarMul, as_int_value (List.nth vals 0) 0 loc, (List.nth vals 1).oexpr, sp); oty = IR.TBlsG1; oscale = 0 }
  | "BLS12_381_G1_COMPRESS" ->
      need 1;
      { oexpr = IR.EUnop (IR.BlsG1Compress, (List.nth vals 0).oexpr, sp); oty = IR.TBytes; oscale = 0 }
  | "BLS12_381_G1_UNCOMPRESS" ->
      need 1;
      { oexpr = IR.EUnop (IR.BlsG1Uncompress, (List.nth vals 0).oexpr, sp); oty = IR.TBlsG1; oscale = 0 }
  | "BLS12_381_G1_NEG" ->
      need 1;
      { oexpr = IR.EUnop (IR.BlsG1Neg, (List.nth vals 0).oexpr, sp); oty = IR.TBlsG1; oscale = 0 }
  | "BLS12_381_G1_HASH_TO_GROUP" | "BLS12_381_G1_HASHTOGROUP" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsG1HashToGroup, as_tbytes sp (List.nth vals 0), as_tbytes sp (List.nth vals 1), sp); oty = IR.TBlsG1; oscale = 0 }
  | "BLS12_381_G2_ADD" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsG2Add, (List.nth vals 0).oexpr, (List.nth vals 1).oexpr, sp); oty = IR.TBlsG2; oscale = 0 }
  | "BLS12_381_G2_EQUAL" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsG2Equal, (List.nth vals 0).oexpr, (List.nth vals 1).oexpr, sp); oty = IR.TBool; oscale = 0 }
  | "BLS12_381_G2_SCALARMUL" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsG2ScalarMul, as_int_value (List.nth vals 0) 0 loc, (List.nth vals 1).oexpr, sp); oty = IR.TBlsG2; oscale = 0 }
  | "BLS12_381_G2_COMPRESS" ->
      need 1;
      { oexpr = IR.EUnop (IR.BlsG2Compress, (List.nth vals 0).oexpr, sp); oty = IR.TBytes; oscale = 0 }
  | "BLS12_381_G2_UNCOMPRESS" ->
      need 1;
      { oexpr = IR.EUnop (IR.BlsG2Uncompress, (List.nth vals 0).oexpr, sp); oty = IR.TBlsG2; oscale = 0 }
  | "BLS12_381_G2_NEG" ->
      need 1;
      { oexpr = IR.EUnop (IR.BlsG2Neg, (List.nth vals 0).oexpr, sp); oty = IR.TBlsG2; oscale = 0 }
  | "BLS12_381_G2_HASH_TO_GROUP" | "BLS12_381_G2_HASHTOGROUP" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsG2HashToGroup, as_tbytes sp (List.nth vals 0), as_tbytes sp (List.nth vals 1), sp); oty = IR.TBlsG2; oscale = 0 }
  | "BLS12_381_MILLERLOOP" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsMillerLoop, (List.nth vals 0).oexpr, (List.nth vals 1).oexpr, sp); oty = IR.TBlsMlResult; oscale = 0 }
  | "BLS12_381_MULMLRESULT" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsMulMlResult, (List.nth vals 0).oexpr, (List.nth vals 1).oexpr, sp); oty = IR.TBlsMlResult; oscale = 0 }
  | "BLS12_381_FINALVERIFY" ->
      need 2;
      { oexpr = IR.EBinop (IR.BlsFinalVerify, (List.nth vals 0).oexpr, (List.nth vals 1).oexpr, sp); oty = IR.TBool; oscale = 0 }
  | "SHA256" | "SHA2_256" ->
      need 1;
      { oexpr = IR.EUnop (IR.Sha2_256, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "BLAKE2B" | "BLAKE2B_256" ->
      need 1;
      { oexpr = IR.EUnop (IR.Blake2b_256, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "BLAKE2B_224" ->
      need 1;
      { oexpr = IR.EUnop (IR.Blake2b_224, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "SHA3" | "SHA3_256" ->
      need 1;
      { oexpr = IR.EUnop (IR.Sha3_256, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "KECCAK_256" ->
      need 1;
      { oexpr = IR.EUnop (IR.Keccak_256, as_tbytes sp (List.nth vals 0), sp); oty = IR.TBytes; oscale = 0 }
  | "VERIFY-ED25519-SIGNATURE" ->
      need 3;
      { oexpr = IR.ETernop (IR.VerifyEd25519, as_tbytes sp (List.nth vals 0),
                             as_tbytes sp (List.nth vals 1), as_tbytes sp (List.nth vals 2), sp);
        oty = IR.TBool; oscale = 0 }
  | "TX-VALID-FROM" | "TX-VALID-TO" ->
      need 0;
      let side = if upper name = "TX-VALID-FROM" then `Lower else `Upper in
      { oexpr = IR.EEndpoint (side, sp); oty = IR.TInt; oscale = 0 }
  | "VALUE-SPENT-OF-ASSET" ->
      need 2;
      let pol = List.nth vals 0 and nm = List.nth vals 1 in
      let e = fold_declared env.ctx sp IR.TxInputs (fun elem acc ->
        let amt = IR.ETxInProj (IR.InTxOut (IR.OutAsset { policy = as_bytes_expr sp pol; token = as_bytes_expr sp nm }), IR.EVar (elem, sp), sp) in
        IR.EBinop (IR.Add, IR.EVar (acc, sp), amt, sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "VALUE-OF-OUTPUT-ASSET" ->
      need 3;
      (match List.nth args 0 with
       | OpInteger n ->
           let pol = List.nth vals 1 and nm = List.nth vals 2 in
           let e =
             with_option sp IR.TInt
               (IR.EListAt (IR.ETxOutputs sp, IR.EInt (Z.of_int n, sp), sp))
               IR.TOpaqueData "CBL-CIR: value-of-output-asset index out of range"
               (fun out ->
                 match output_value_map_bounds env.ctx with
                 | Some bounds ->
                     bounded_asset_qty sp pol nm
                       (IR.ETxOutProj (IR.OutValueData, out, sp))
                       bounds
                 | None ->
                     IR.ETxOutProj (IR.OutAsset { policy = as_bytes_expr sp pol; token = as_bytes_expr sp nm }, out, sp))
           in
           { oexpr = e; oty = IR.TInt; oscale = 0 }
       | _ -> fallback loc "value-of-output-asset index must be an integer literal")
  | "COUNT-TX-INPUTS-AT-OWN-ADDRESS" ->
      (match lowering_purpose env.ctx with
       | Spending -> ()
       | other ->
           Call_diagnostics.raise_located loc
             (Printf.sprintf
                "count-tx-inputs-at-own-address requires SCRIPT-PURPOSE. \
                 SPENDING. (the own address resolves from the spent \
                 input); %s ScriptInfo carries no spending outref"
                (purpose_spelling other)));
      need 0;
      let e = with_own_script_hash env.ctx sp (fun own ->
        fold_declared env.ctx sp IR.TxInputs (fun elem acc ->
          let pays = IR.ETxInProj (IR.InTxOut (IR.OutPaysScript (IR.EVar (own, sp))), IR.EVar (elem, sp), sp) in
          IR.EIf (pays, IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp), IR.EVar (acc, sp), sp))) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "SUM-INPUT-VALUE-AT-SCRIPT" | "SUM-OUTPUT-VALUE-AT-SCRIPT" ->
      need 3;
      let h = List.nth vals 0 and pol = List.nth vals 1 and nm = List.nth vals 2 in
      let output = upper name = "SUM-OUTPUT-VALUE-AT-SCRIPT" in
      let coll = if output then IR.TxOutputs else IR.TxInputs in
      let e = fold_declared env.ctx sp coll (fun elem acc ->
        let ev = IR.EVar (elem, sp) in
        let test = IR.OutPaysScript (as_bytes_expr sp h) in
        let pays =
          if output then IR.ETxOutProj (test, ev, sp)
          else IR.ETxInProj (IR.InTxOut test, ev, sp) in
        let amt = ledger_asset_qty env.ctx sp coll ev pol nm in
        IR.EIf (pays, IR.EBinop (IR.Add, IR.EVar (acc, sp), amt, sp), IR.EVar (acc, sp), sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "SUM-OUTPUT-VALUE-AT-ADDRESS" | "SUM-INPUT-VALUE-AT-ADDRESS" ->
      need 3;
      let addr = List.nth vals 0 and pol = List.nth vals 1 and nm = List.nth vals 2 in
      let is_output = upper name = "SUM-OUTPUT-VALUE-AT-ADDRESS" in
      let coll = if is_output then IR.TxOutputs else IR.TxInputs in
      let addr_e = data_of_oval addr sp in
      let e = fold_declared env.ctx sp coll (fun elem acc ->
        let out_e = IR.EVar (elem, sp) in
        let addr_of_out =
          if is_output then IR.ETxOutProj (IR.OutAddressData, out_e, sp)
          else IR.ETxInProj (IR.InTxOut IR.OutAddressData, out_e, sp)
        in
        let same = IR.EBinop (IR.Eq, addr_of_out, addr_e, sp) in
        let amt = ledger_asset_qty env.ctx sp coll out_e pol nm in
        IR.EIf (same, IR.EBinop (IR.Add, IR.EVar (acc, sp), amt, sp), IR.EVar (acc, sp), sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
  | "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST" ->
      need 2;
      let addr = List.nth vals 0 in
      let min_e = as_int_value (List.nth vals 1) 0 loc in
      let is_output = String.starts_with ~prefix:"COUNT-TX-OUTPUTS" (upper name) in
      let coll = if is_output then IR.TxOutputs else IR.TxInputs in
      let addr_e = data_of_oval addr sp in
      let e = fold_declared env.ctx sp coll (fun elem acc ->
        let out_e = IR.EVar (elem, sp) in
        let addr_of_out =
          if is_output then IR.ETxOutProj (IR.OutAddressData, out_e, sp)
          else IR.ETxInProj (IR.InTxOut IR.OutAddressData, out_e, sp)
        in
        let lovelace =
          if is_output then IR.ETxOutProj (IR.OutLovelace, out_e, sp)
          else IR.ETxInProj (IR.InTxOut IR.OutLovelace, out_e, sp)
        in
        let cond =
          IR.EBinop (IR.And, IR.EBinop (IR.Eq, addr_of_out, addr_e, sp),
                     IR.EBinop (IR.Gte, lovelace, min_e, sp), sp)
        in
        IR.EIf (cond, IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp), IR.EVar (acc, sp), sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "COUNT-TX-OUTPUTS-AT-SCRIPT-WITH-ASSET" | "COUNT-TX-INPUTS-AT-SCRIPT-WITH-ASSET" ->
      need 3;
      let h = List.nth vals 0 and pol = List.nth vals 1 and nm = List.nth vals 2 in
      let is_output = String.starts_with ~prefix:"COUNT-TX-OUTPUTS" (upper name) in
      let coll = if is_output then IR.TxOutputs else IR.TxInputs in
      let e = fold_declared env.ctx sp coll (fun elem acc ->
        let out_e = IR.EVar (elem, sp) in
        let pays =
          if is_output then
            IR.ETxOutProj (IR.OutPaysScript (as_bytes_expr sp h), out_e, sp)
          else
            IR.ETxInProj (IR.InTxOut (IR.OutPaysScript (as_bytes_expr sp h)), out_e, sp)
        in
        let amt = ledger_asset_qty env.ctx sp coll out_e pol nm in
        let cond = IR.EBinop (IR.And, pays, IR.EBinop (IR.Gt, amt, IR.EInt (Z.zero, sp), sp), sp) in
        IR.EIf (cond, IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp), IR.EVar (acc, sp), sp)) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "VALUE-ENTRY-COUNT" ->
      need 1;
      let v = List.nth vals 0 in
      let inner_ty = IR.TMap { key = IR.TBytes; value = IR.TInt } in
      let outer_ty = IR.TMap { key = IR.TBytes; value = inner_ty } in
      let acc = fresh "vecacc" and kk = fresh "vecpol" and vv = fresh "vecinner" in
      let map_e, inner_len =
        match v.oty with
        | IR.TMap { value = IR.TMap _; _ } ->
            (v.oexpr, IR.EListLen (IR.EMapKeys (IR.EVar (vv, sp), sp), sp))
        | IR.TMap { value = IR.TOpaqueData; _ } ->
            (v.oexpr,
             IR.EListLen (IR.EMapKeys
               (IR.EUnop (IR.DecodeData inner_ty, IR.EVar (vv, sp), sp), sp), sp))
        | IR.TOpaqueData ->
            (IR.EUnop (IR.DecodeData outer_ty, data_of_oval v sp, sp),
             IR.EListLen (IR.EMapKeys (IR.EVar (vv, sp), sp), sp))
        | _ -> fallback loc "value-entry-count of a non-map value"
      in
      let e = IR.EMapFold ({ IR.map_fold_map = map_e;
                             IR.map_fold_acc_ty = IR.TInt;
                             IR.map_fold_acc_init = IR.EInt (Z.zero, sp);
                             IR.map_fold_acc = acc;
                             IR.map_fold_key = kk;
                             IR.map_fold_value = vv;
                             IR.map_fold_body =
                               IR.EBinop (IR.Add, IR.EVar (acc, sp), inner_len, sp) }, sp) in
      { oexpr = e; oty = IR.TInt; oscale = 0 }
  | "XOR-BYTESTRING" ->
      need 3;
      (match List.nth args 0 with
       | OpBool false ->
           { oexpr = IR.EBinop (IR.BitXor, as_bytes_expr sp (List.nth vals 1), as_bytes_expr sp (List.nth vals 2), sp);
             oty = IR.TBytes; oscale = 0 }
       | OpIdentifier id when upper id = "FALSE" ->
           { oexpr = IR.EBinop (IR.BitXor, as_bytes_expr sp (List.nth vals 1), as_bytes_expr sp (List.nth vals 2), sp);
             oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "xor-bytestring with extendToLeft=true (or non-literal flag)")
  | "AND-BYTESTRING" | "OR-BYTESTRING" ->
      need 3;
      (match List.nth args 0 with
       | OpBool false | OpIdentifier "FALSE" | OpIdentifier "false" ->
           let bop = if upper name = "AND-BYTESTRING" then IR.BitAnd else IR.BitOr in
           { oexpr = IR.EBinop (bop, as_bytes_expr sp (List.nth vals 1), as_bytes_expr sp (List.nth vals 2), sp);
             oty = IR.TBytes; oscale = 0 }
       | _ -> fallback loc "and/or-bytestring with extendToLeft=true (or non-literal flag)")
  | _ when Cabol_cps.Datum_schema.is_family_spelling name ->
      let module Schema = Cabol_cps.Datum_schema in
      let invalid msg = Cabol_cps.Transform_error.raise_located (Some loc)
          ("Invalid CALL usage: " ^ msg) in
      (match Schema.resolve name with
       | None -> invalid (Schema.unknown_module_message name)
       | Some schema ->
           if args <> [] then invalid (Schema.using_params_message schema);
           match Schema.primary_tag schema with
           | None -> invalid (Schema.unrecorded_shape_message schema)
           | Some tag ->
               { oexpr = IR.EInt (Z.of_int tag, sp); oty = IR.TInt; oscale = 0 })
  | _ -> Cabol_cps.Transform_error.raise_located (Some loc)
           ("Invalid CALL usage: Unknown function: " ^ name)

let qualified_ident_value (env : env) (name : string) (loc : Ast.loc) : oval =
  (* The parser records an entry even for an unqualified token. An
     empty chain is a bare read, which unwraps an OPTIONAL datum. Only
     physical identity ties the chain to this occurrence (Ast.program). *)
  match List.find_opt (fun (n, _) -> n == name) env.ctx.prog.read_qual_chains with
  | None | Some (_, []) -> ident_value env name loc
  | Some (_, quals) -> qualified_value env name quals loc

let mods_of_stmts (ctx : ctx) (ss : statement node list) : string list =
  let writes =
    List.concat_map (fun (n : statement node) -> stmt_writes ctx.table_indexes ctx.cond_names n.node) ss
    @ corr_dest_leaves ctx.prog ss
  in
  let via_perform =
    List.concat_map
      (fun t -> match List.assoc_opt t ctx.callee_mods with Some m -> m | None -> [])
      (perform_targets_in (List.map fst ctx.para_stmts) ss)
  in
  let writes =
    writes @ via_perform
    @ List.concat_map
        (fun nm ->
          match find_alias ctx nm with
          | Some (_, (idx, _, _, _, _, _)) -> [ upper (List.nth ctx.ws idx).wname ]
          | None -> [])
        writes
  in
  written_keys ctx.ws writes

(* At a branch join retain only storage observed by the continuation.
   [live_after] includes transitive paragraph reads, alias bases, the
   containing loop accumulator and values returned to a caller. *)
let branch_mods env ss =
  List.filter (fun m -> List.mem m env.live_after) (mods_of_stmts env.ctx ss)

let join_ty_of (ctx : ctx) (mods : string list) : IR.ty =
  let leaf_of up =
    match find_ws ctx up with
    | Some l -> l
    | None -> failwith "internal: join mod is not a WORKING-STORAGE leaf"
  in
  match mods with
  | [] -> IR.TUnit
  | [ m ] -> (leaf_of m).wty
  | _ ->
      IR.TRecord
        { name = "CBOL_JOIN"; constr_tag = 0; arity = IR.Exact_arity;
          fields = List.map (fun m -> let l = leaf_of m in (m, l.wty)) mods }

let build_join (env : env) (mods : string list) (sp : IR.span) : IR.expr =
  let component m =
    match vals_lookup env m, find_ws env.ctx m with
    | Some (e, ty, scale), Some ({wty = IR.TList elem; _} as leaf)
      when not (IR.equal_ty ty leaf.wty) ->
        (* A scalar binder can shadow an OCCURS column in a branch.
           Only this value is live on that edge. Carry it in the
           column's element representation across the typed join. *)
        let v =
          if IR.is_bytes_like elem && IR.is_int_like ty then
            IR.ETernop (IR.IntegerToByteString, IR.EBool (true, sp),
                        IR.EInt (Z.zero, sp), e, sp)
          else convert_value elem leaf.wscale {oexpr=e; oty=ty; oscale=scale} leaf.wloc
        in
        IR.EListCons (v, IR.EListNil (elem, sp), sp)
    | Some (e, _, _), _ -> e
    | None, _ -> failwith "internal: unassigned join variable"
  in
  match mods with
  | [] -> IR.EUnit sp
  | [m] -> component m
  | _ -> IR.EMakeRecord (join_ty_of env.ctx mods, List.map component mods, sp)

let arr_cache_invalidate (env : env) (name : string) : unit =
  match vals_lookup env name with
  | Some (IR.EVar (bn, _), _, _) ->
      let pre = bn ^ "\000" and suf = "\000" ^ bn in
      env.arr_cache :=
        List.filter
          (fun (k, _) -> not (String.starts_with ~prefix:pre k || String.ends_with ~suffix:suf k))
          !(env.arr_cache)
  | _ -> ()

let with_arr_cache_saved (env : env) (f : unit -> 'a) : 'a =
  let saved = !(env.arr_cache) in
  let r = f () in
  env.arr_cache := saved;
  r

(* Every iteration starts from the previous accumulator, including
   map folds. A one-field join is represented by the field itself. *)
let loop_env env mods acc sp =
  let base = { env with at_top = false; tail_ok = false; exit_ok = false } in
  let _, result =
    List.fold_left
      (fun (i, e) m ->
        let leaf = Option.get (find_ws env.ctx m) in
        let value =
          match mods with
          | [_] -> IR.EVar (acc, sp)
          | _ -> IR.EProject (IR.EVar (acc, sp), i, sp)
        in
        (i + 1, vals_set e m (value, leaf.wty, leaf.wscale)))
      (0, base) mods
  in
  result

let rebind_ss (env : env) (mods : string list) (joined : IR.expr)
    (cont : env -> IR.expr) (sp : IR.span) : IR.expr =
  List.iter (arr_cache_invalidate env) mods;
  match mods with
  | [] -> IR.ELet (fresh "j", IR.TUnit, joined, cont env, sp)
  | [ m ] -> (
      let leaf =
        match find_ws env.ctx m with
        | Some l -> l
        | None -> failwith "internal: rebind mod is not a leaf"
      in
      let j = fresh "j" in
      IR.ELet (j, leaf.wty, joined,
               cont (vals_set env m (IR.EVar (j, sp), leaf.wty, leaf.wscale)), sp))
  | _ ->
      let j = fresh "join" in
      let jty = join_ty_of env.ctx mods in
      let names = List.map (fun _ -> fresh "jp") mods in
      let env' =
        List.fold_left2
          (fun e m n ->
            let leaf =
              match find_ws env.ctx m with
              | Some l -> l
              | None -> failwith "internal: rebind mod is not a leaf"
            in
            vals_set e m (IR.EVar (n, sp), leaf.wty, leaf.wscale))
          env mods names
      in
      let lets =
        List.fold_right2
          (fun m n acc ->
            let leaf =
              match find_ws env.ctx m with
              | Some l -> l
              | None -> failwith "internal: rebind mod is not a leaf"
            in
            let i = List.find_index (String.equal m) mods |> Option.get in
            ignore leaf;
            IR.ELet (n, (match find_ws env.ctx m with Some l -> l.wty | None -> IR.TUnit),
                     IR.EProject (IR.EVar (j, sp), i, sp), acc, sp))
          mods names (cont env')
      in
      IR.ELet (j, jty, joined, lets, sp)

let cheap_pure (e : IR.expr) : bool =
  match e with
  | IR.EVar _ | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _
  | IR.EProject (IR.EVar _, _, _) | IR.ETxSignatories _ | IR.ETxOutputs _
  | IR.ETxInputs _ | IR.ETxRefInputs _ | IR.ETxCerts _ | IR.ETxFee _
  | IR.ETxMintData _ | IR.EValidTime _ | IR.ETxId _ | IR.EDatum _
  | IR.ERedeemer _ | IR.EOwnScriptHash _ | IR.EOwnTxOutRef _ -> true
  | _ -> false

let bind_or_inline (env : env) (name : string) (ty : IR.ty) (scale : int)
    (expr : IR.expr) (sp : IR.span) (cont : env -> IR.expr) : IR.expr =
  let reads =
    List.fold_left (fun n x -> if String.equal x (upper name) then n + 1 else n) 0 env.live_after
  in
  if reads = 1 && cheap_pure expr then
    cont (vals_set env name (expr, ty, scale))
  else begin
    let j = fresh "as" in
    (* Only a reference to this exact SSA binding carries the proof
       that a subsequent loop bound is the length of this list. *)
    let env = match expr with
      | IR.EListLen (xs, _) ->
          { env with length_sources = (j, xs) :: env.length_sources }
      | _ -> env
    in
    IR.ELet (j, ty, expr, cont (vals_set env name (IR.EVar (j, sp), ty, scale)), sp)
  end

(* Bounded folded variant for large static bounds: one EFold over the
   list (0-based fold index) rebuilds it reversed with the target
   element replaced, then EListRev restores the order. The index is
   checked against [1, depth] and the actual list length first, so a
   hit is guaranteed and out-of-range indices reject exactly as the
   unrolled form does. *)
let list_update_fold (sp : IR.span) (list_expr : IR.expr) (idx_expr : IR.expr)
    (new_expr : IR.expr) (elem_ty : IR.ty) (depth : int option) (result_ty : IR.ty)
    : IR.expr =
  let msg = "CBL-CIR: array index out of range" in
  let lv = fresh "ulist" and iv = fresh "uidx0" and nv = fresh "unew" in
  let acc = fresh "uacc" and elem = fresh "uelem" and fidx = fresh "ufidx" in
  let one = IR.EInt (Z.one, sp) in
  let body =
    IR.EListCons
      ( IR.EIf
          ( IR.EBinop (IR.Eq, IR.EBinop (IR.Add, IR.EVar (fidx, sp), one, sp),
                       IR.EVar (iv, sp), sp),
            IR.EVar (nv, sp), IR.EVar (elem, sp), sp ),
        IR.EVar (acc, sp), sp )
  in
  let folded =
    IR.EFold
      ({ IR.fold_coll = IR.UserList (IR.EVar (lv, sp));
         IR.fold_acc_ty = IR.TList elem_ty;
         IR.fold_acc_init = IR.EListNil (elem_ty, sp);
         IR.fold_acc = acc;
         IR.fold_elem = elem;
         IR.fold_index = fidx;
         IR.fold_pred = None;
         IR.fold_body = body }, sp)
  in
  let in_bounds =
    IR.EBinop (IR.And,
      IR.EBinop (IR.Gte, IR.EVar (iv, sp), one, sp),
      IR.EBinop (IR.And,
        (match depth with
         | None -> IR.EBool (true, sp)
         | Some n -> IR.EBinop (IR.Lte, IR.EVar (iv, sp), IR.EInt (Z.of_int n, sp), sp)),
        IR.EBinop (IR.Lte, IR.EVar (iv, sp), IR.EListLen (IR.EVar (lv, sp), sp), sp),
        sp),
      sp)
  in
  IR.ELet (lv, IR.TList elem_ty, list_expr,
    IR.ELet (iv, IR.TInt, idx_expr,
      IR.ELet (nv, elem_ty, new_expr,
        IR.EIf (in_bounds, IR.EListRev (folded, sp),
                IR.EReject (result_ty, msg, sp), sp),
        sp),
      sp),
    sp)

let array_unroll_limit = 16

(* Immutable 1-based list update, unrolled to the static [depth]
   bound: an index outside [1, depth] (or a shorter list) rejects,
   matching the read-side bounds check in [list_at_value]. Large
   bounds use [list_update_fold] instead of a massive unroll. *)
let list_update (sp : IR.span) (list_expr : IR.expr) (idx_expr : IR.expr)
    (new_expr : IR.expr) (elem_ty : IR.ty) (depth : int) (result_ty : IR.ty)
    : IR.expr =
  let msg = "CBL-CIR: array index out of range" in
  let rec go lst idx d =
    if d <= 0 then IR.EReject (result_ty, msg, sp)
    else
      let hv = fresh "uh" and tv = fresh "ut" in
      let cons_body =
        IR.EIf
          (IR.EBinop (IR.Eq, idx, IR.EInt (Z.one, sp), sp),
           IR.EListCons (new_expr, IR.EVar (tv, sp), sp),
           IR.EListCons
             ( IR.EVar (hv, sp),
               go (IR.EVar (tv, sp))
                 (IR.EBinop (IR.Sub, idx, IR.EInt (Z.one, sp), sp))
                 (d - 1),
               sp ),
           sp)
      in
      IR.EMatchList
        ( { IR.ml_list = lst;
            IR.ml_nil = IR.EReject (result_ty, msg, sp);
            IR.ml_head = hv;
            IR.ml_tail = tv;
            IR.ml_cons = cons_body },
          sp )
  in
  if depth > array_unroll_limit then
    list_update_fold sp list_expr idx_expr new_expr elem_ty (Some depth) result_ty
  else begin
    ignore elem_ty;
    go list_expr idx_expr depth
  end

let array_assign_ss ?view (env : env) (name : string) (idxs : operand list)
    (v : oval) (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  match idxs with
  | [ idx_op ] -> (
      match find_ws env.ctx name with
      | None ->
          fallback loc
            (Printf.sprintf "array-element assignment to non-WORKING-STORAGE %s" name)
      | Some leaf -> (
          let dynamic_elem =
            match leaf.woccurs with
            | None -> (match leaf.wty with IR.TList et -> Some et | _ -> None)
            | Some _ -> None
          in
          match leaf.woccurs, dynamic_elem with
          | None, None ->
              fallback loc
                (Printf.sprintf
                   "array-element assignment to %s requires a fixed OCCURS bound" name)
          | bound, _ -> (
              let elem_ty =
                match leaf.wty with IR.TList et -> et | t -> t
              in
              match vals_lookup env name with
              | None ->
                  fallback loc
                    (Printf.sprintf "array-element assignment to %s has no current value" name)
              | Some (cur, cur_ty, _) ->
                  let idx_expr = as_int_value (operand_value env idx_op loc) 0 loc in
                  let idx_name = fresh "aidx" and new_name = fresh "aval" in
                  let new_expr =
                    let base = match view with
                      | None -> convert_value elem_ty leaf.wscale v loc
                      | Some (aty, scale, window) ->
                          let column = { oexpr = cur; oty = leaf.wty; oscale = leaf.wscale } in
                          let old = list_at_value ~storage:true sp column
                            (IR.EVar (idx_name, sp)) elem_ty loc in
                          overlay_window_write sp old elem_ty window
                            (convert_value aty scale v loc) aty loc
                    in
                    (* MOVE into a trailing-P element truncates to
                       the picture width (949 into PIC 9PP stores
                       900); other pictures keep the raw store. *)
                    if IR.is_int_like elem_ty then
                      match
                        corr_find_desc env.ctx.prog.data.node.working_storage name
                      with
                      | Some d -> (
                          match d.picture with
                          | Some pic ->
                              let intpart, _, has_v = pic_split_point pic in
                              let tp = pic_trailing_p intpart in
                              if tp <= 0 then base
                              else
                                let zero = IR.EInt (Z.zero, sp) in
                                let p = IR.EInt (pow10 tp, sp) in
                                let abs_e =
                                  IR.EIf
                                    (IR.EBinop (IR.Lt, base, zero, sp),
                                     IR.EBinop (IR.Sub, zero, base, sp), base, sp)
                                in
                                let digits =
                                  pic_int_digits_of ~has_v intpart
                                in
                                let wd = max 0 (digits - tp) in
                                let u =
                                  IR.EBinop (IR.Mod,
                                    IR.EBinop (IR.Div, abs_e, p, sp),
                                    IR.EInt (pow10 wd, sp), sp)
                                in
                                let t = IR.EBinop (IR.Mul, u, p, sp) in
                                let up = upper pic in
                                if String.contains up 'S' || String.contains up '-'
                                   || String.contains up '+'
                                then
                                  IR.EIf
                                    (IR.EBinop (IR.Lt, base, zero, sp),
                                     IR.EBinop (IR.Sub, zero, t, sp), t, sp)
                                else t
                          | None -> base)
                      | None -> base
                    else base
                  in
                  let updated =
                    (* Updating a cell copies the preceding Data cells
                       verbatim. Encode just the replacement and keep
                       the element type at the storage boundary. *)
                    let raw_ty = IR.TList IR.TOpaqueData in
                    (* A flow binder (pattern arm, SEARCH VARYING) may
                       shadow the declared column: encode the current
                       value at its own type, mirroring the subscripted
                       read path, not at the leaf's list type. *)
                    let raw =
                      IR.EUnop
                        ( IR.UnListData,
                          encode_data cur
                            (match view with Some _ -> leaf.wty | None -> cur_ty)
                            sp,
                          sp )
                    in
                    let cell = encode_data (IR.EVar (new_name, sp)) elem_ty sp in
                    let changed =
                      let idx = IR.EVar (idx_name, sp) in
                      match bound with
                      | Some n -> list_update sp raw idx cell IR.TOpaqueData n raw_ty
                      | None -> list_update_fold sp raw idx cell IR.TOpaqueData None raw_ty
                    in
                    IR.EUnop (IR.DecodeData leaf.wty, IR.EUnop (IR.ListData, changed, sp), sp)
                  in
                  let body =
                    IR.ELet
                      ( idx_name, IR.TInt, idx_expr,
                        IR.ELet (new_name, elem_ty, new_expr, updated, sp),
                        sp )
                  in
                  let () = arr_cache_invalidate env name in
                  bind_or_inline env name leaf.wty leaf.wscale body sp cont)))
  | _ -> fallback loc "multi-dimensional array-element assignment"

(* A WORKING-STORAGE group (non-leaf) destination: legacy MOVE to a
   group is the alphanumeric group move -- members keep their current
   values -- except that a USAGE DATA value into a group is the
   located CBL-85 compile error. *)
let ws_group_desc (ctx : ctx) (name : string) : data_description option =
  let rec find entries =
    List.find_map
      (fun (e : data_entry node) ->
        match e.node with
        | ConditionName _ -> None
        | DataDescription d ->
            if same_name d.name name && d.subordinates <> [] then Some d
            else find d.subordinates)
      entries
  in
  find ctx.prog.data.node.working_storage

let dest_group_name (ctx : ctx) (dest : operand) : string option =
  let from name =
    if find_ws ctx name <> None then None
    else Option.map (fun (d : data_description) -> d.name) (ws_group_desc ctx name)
  in
  match dest with
  | OpIdentifier n -> from n
  | OpQualified (f, _) -> from f
  | OpQualifiedMulti (f, _) -> from f
  | _ -> None

(* A raw CALL result can temporarily occupy a PIC item. The group's
   source rule concerns the COBOL declaration and the current binder,
   not the representation chosen to carry that item across a join. *)
let move_source_is_data (env : env) (src : operand) (v : oval) : bool =
  let opaque = v.oty = IR.TOpaqueData in
  match src with
  | OpIdentifier n | OpArrayAccess (n, _) | OpQualified (n, _)
  | OpQualifiedMulti (n, _) | OpQualifiedArray (n, _, _) ->
      if List.mem (upper n) env.expired_entries then false
      else (match corr_find_desc env.ctx.prog.data.node.working_storage n with
       | Some { usage = Some Data; declared_type = None; _ } -> true
       | Some { picture = Some _; _ } -> false
       | _ -> opaque || (vals_lookup env n = None && select_literal env.ctx n <> None))
  | _ -> opaque || v.oty = IR.TList IR.TOpaqueData

let pic_has_substr sub s =
  let ls = String.length s and ln = String.length sub in
  let rec go i =
    if i + ln > ls then false
    else if String.sub s i ln = sub then true
    else go (i + 1)
  in
  ln > 0 && go 0

(* COBOL-85 unsigned receiver rule: storing into a numeric item whose
   PIC carries no sign (no S, no floating -/+, no CR/DB) takes the
   absolute value. Signedness mirrors [size_bound_of_pic]'s rule. *)
let pic_is_unsigned_numeric (pic : string) : bool =
  let up = upper pic in
  not (String.contains up 'X' || String.contains up 'A')
  && pic_has_digit_positions up
  && not
       (String.contains up 'S' || String.contains up '-'
        || String.contains up '+' || pic_has_substr "CR" up
        || pic_has_substr "DB" up)

let abs_int_expr (ty : IR.ty) (sp : IR.span) (e : IR.expr) : IR.expr =
  (* Bind once: duplicating [e] three ways re-lowered its subterms and
     churned fresh-name counters across whole programs. *)
  let v = fresh "uabs" in
  let ev = IR.EVar (v, sp) in
  let zero = IR.EInt (Z.zero, sp) in
  IR.ELet
    ( v,
      ty,
      e,
      IR.EIf
        ( IR.EBinop (IR.Lt, ev, zero, sp),
          IR.EBinop (IR.Sub, zero, ev, sp),
          ev,
          sp ),
      sp )

(* Conservative static non-negativity: constants >= 0 and compositions
   that preserve it. Anything unknown (variables, calls, subtractions)
   may be negative and takes the runtime abs. *)
let rec expr_nonneg (e : IR.expr) : bool =
  match e with
  | IR.EInt (z, _) -> Z.sign z >= 0
  | IR.EBinop (IR.Add, a, b, _) -> expr_nonneg a && expr_nonneg b
  | IR.EBinop (IR.Mul, a, b, _) ->
      (expr_nonneg a && expr_nonneg b)
      || (expr_nonpos a && expr_nonpos b)
  | IR.EIf (_, a, b, _) -> expr_nonneg a && expr_nonneg b
  | IR.ELet (_, _, _v, body, _) -> expr_nonneg body
  | _ -> false

and expr_nonpos (e : IR.expr) : bool =
  match e with
  | IR.EInt (z, _) -> Z.sign z <= 0
  | IR.EBinop (IR.Add, a, b, _) -> expr_nonpos a && expr_nonpos b
  | IR.EBinop (IR.Mul, a, b, _) ->
      (expr_nonneg a && expr_nonpos b) || (expr_nonpos a && expr_nonneg b)
  | IR.EIf (_, a, b, _) -> expr_nonpos a && expr_nonpos b
  | IR.ELet (_, _, _v, body, _) -> expr_nonpos body
  | _ -> false

(* Absolute-value wrap for an integer store whose destination PIC is
   unsigned numeric; identity otherwise (signed, alphanumeric,
   PIC-less, undeclared, or statically non-negative destinations). *)
let unsigned_abs_for_dest (ctx : ctx) (dest : operand) (sp : IR.span)
    (v : oval) : oval =
  if not (IR.is_int_like v.oty) || expr_nonneg v.oexpr then v
  else
    let name =
      match dest with
      | OpIdentifier n -> Some n
      | OpArrayAccess (n, _) -> Some n
      | OpQualified (f, _) -> Some f
      | OpQualifiedMulti (f, _) -> Some f
      | OpQualifiedArray (f, _, _) -> Some f
      | _ -> None
    in
    match name with
    | None -> v
    | Some raw ->
        let bare =
          match String.index_opt raw '.' with
          | Some i -> String.sub raw 0 i
          | None -> raw
        in
        (match corr_find_desc ctx.prog.data.node.working_storage bare with
        | Some d -> (
            match d.picture with
            | Some pic when pic_is_unsigned_numeric pic ->
                { v with oexpr = abs_int_expr v.oty sp v.oexpr }
            | _ -> v)
        | None -> v)

let rec assign_ss (env : env) (dest : operand) (v : oval) (loc : Ast.loc)
    (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  (* Unsigned-receiver abs is applied at the MOVE / bare ADD/SUBTRACT
     statement sites (wave-5A 2b), not here: internal stores (COMPUTE
     results, loop counters, ON SIZE ERROR arms) keep their existing
     signedness handling (exact-round/trunc paths already abs where
     the legacy rules require it). *)
  (match dest with
   | OpIdentifier n -> arr_cache_invalidate env n
   | OpQualified (f, _) -> arr_cache_invalidate env f
   | OpQualifiedMulti (f, _) -> arr_cache_invalidate env f
   | OpArrayAccess (n, _) -> arr_cache_invalidate env n
   | OpQualifiedArray (f, _, _) -> arr_cache_invalidate env f
   | _ -> ());
  let assign_alias ?sub (idx, base_ty, alias_ty, asc, _, window) =
    let base_leaf = List.nth env.ctx.ws idx in
    match base_ty with
    | IR.TList _ ->
        let index = Option.value sub ~default:(OpInteger 1) in
        array_assign_ss ~view:(alias_ty, asc, window)
          env base_leaf.wname [index] v loc cont
    | _ ->
    let base_e =
      match vals_lookup env base_leaf.wname with
      | Some (e, _, _) -> e
      | None ->
          fallback loc
            (Printf.sprintf "REDEFINES base %s has no current value"
               base_leaf.wname)
    in
    let converted = convert_value alias_ty asc v loc in
    let back =
      overlay_window_write sp base_e base_ty window converted alias_ty loc
    in
    let back = match sub with
      | None -> back
      | Some op ->
          let i = as_int_value (operand_value env op loc) 0 loc in
          IR.EIf (IR.EBinop (IR.Eq, i, IR.EInt (Z.one, sp), sp),
            back, IR.EReject (base_ty, "CBL-CIR: array index out of range", sp), sp)
    in
    arr_cache_invalidate env base_leaf.wname;
    bind_or_inline env base_leaf.wname base_ty base_leaf.wscale back sp cont
  in
  match dest with
  | OpIdentifier name -> (
      match find_ws env.ctx name with
      | Some leaf -> (
          match vals_lookup env name with
          | Some (_, shadow_ty, shadow_sc)
            when not (IR.equal_ty shadow_ty leaf.wty) ->
              (* A flow binder (pattern arm, SEARCH VARYING) shadows the
                 declared leaf: the write stores into the binder. *)
              let ty, sc, expr =
                try shadow_ty, shadow_sc, convert_value shadow_ty shadow_sc v loc
                with Fallback _ -> v.oty, v.oscale, v.oexpr
              in
              bind_or_inline env name ty sc expr sp cont
          | _ when Option.is_some (select_literal env.ctx name) ->
              (* The SELECT name denotes a scalar even when a
                 homonymous WS item is a table. *)
              let elem = match leaf.wty with IR.TList ty -> ty | ty -> ty in
              let ty, sc, expr =
                try elem, leaf.wscale, convert_value elem leaf.wscale v loc
                with Fallback _ -> v.oty, v.oscale, v.oexpr
              in
              bind_or_inline env name ty sc expr sp cont
          | _ -> (
              match leaf.woccurs, leaf.wty with
              | Some _, IR.TList elem_ty
                when not (IR.equal_ty v.oty leaf.wty) ->
                  (* A bare write to a fixed OCCURS leaf targets its
                     element (the legacy scalar term), as on the
                     SELECT-shadow path above; a whole-column source
                     keeps the whole-list store below. *)
                  bind_or_inline env name elem_ty leaf.wscale
                    (convert_value elem_ty leaf.wscale v loc) sp cont
              | _ ->
                  bind_or_inline env name leaf.wty leaf.wscale
                    (convert_value leaf.wty leaf.wscale v loc) sp cont))
      | None -> (
          match find_alias env.ctx name with
          | Some (_, tup) -> assign_alias tup
          | None -> (
              match vals_lookup env name with
              | Some (_, ty, sc) ->
                  (try bind_or_inline env name ty sc (convert_value ty sc v loc) sp cont
                   with Fallback _ ->
                     (* A write that does not convert to the binder's
                        current type rebinds the local at the source
                        type (the legacy untyped TLet rebind); later
                        reads dispatch on the written value. *)
                     bind_or_inline env name v.oty v.oscale v.oexpr sp cont)
              | None ->
                  if List.exists (fun (n, _) -> same_name n name) env.ctx.prog.script_parameters then
                    fallback loc "assignment to SCRIPT-PARAMETERS binder"
                  else if declared_non_storage_name env.ctx name then
                    fallback loc (Printf.sprintf "assignment to LINKAGE/non-WORKING-STORAGE %s" name)
                  else
                    (* Undeclared destination: legacy CPS introduces an
                       implicit local item typed by this first write. *)
                    bind_or_inline env name v.oty v.oscale v.oexpr sp cont)))
  | OpQualified (field, record) ->
      assign_ss env (OpQualifiedMulti (field, [record])) v loc cont
  | OpQualifiedMulti (field, quals) -> (
      match find_ws_qualified env.ctx field quals with
      | Some leaf when leaf.woccurs <> None && not (IR.equal_ty v.oty leaf.wty) ->
          fallback loc (Printf.sprintf "Qualified field assignment to table %s requires a subscript" field)
      | Some leaf ->
          bind_or_inline env (leaf_key env.ctx leaf) leaf.wty leaf.wscale
            (convert_value leaf.wty leaf.wscale v loc) sp cont
      | None ->
          fallback loc (Printf.sprintf "assignment to qualified non-WORKING-STORAGE field %s" field))
  | OpArrayAccess (name, [sub]) when Option.is_some (find_alias env.ctx name) ->
      assign_alias ~sub (snd (Option.get (find_alias env.ctx name)))
  | OpArrayAccess (name, idxs) -> array_assign_ss env name idxs v loc cont
  | OpQualifiedArray (field, _, idxs) -> array_assign_ss env field idxs v loc cont
  | _ -> fallback loc "assignment to a non-identifier destination"

let require_ss (env : env) (result_ty : IR.ty) (cond : IR.expr) (msg : string)
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  IR.EIf (cond, cont env, IR.EReject (result_ty, msg, sp), sp)

(* These validations evaluate their operand before their continuation.
   When that operand is a direct field of an unwrapped optional datum,
   keep the successful binding in scope. Recognize the resolved IR,
   never a field spelling, so aliases and names shared with the redeemer
   cannot cause an early unwrap. Short-circuit conditions stay lazy. *)
let with_strict_field env result_ty v next =
  match env.datum_var, v.oexpr with
  | Some datum,
    IR.EProject
      (IR.EMatchVariant
         (IR.EVar (scrutinee, _) as opt,
          [{ IR.arm_tag = 0; binders = [(name, ty)]; arm_body = IR.EVar (x, _) };
           { IR.arm_tag = 1; binders = []; arm_body = IR.EReject (_, msg, rloc) }],
          loc), idx, sp)
    when String.equal datum scrutinee && String.equal name x && optional_datum env.ctx ->
      (* Bind the validated record under a fresh name so the backend
         ELet split cache serves repeated projections with one split.
         The option binder already ran [decode_as] on this record
         (tag + arity), which the split re-checks identically. *)
      let record_name, bind_record =
        match ty with
        | IR.TRecord _ -> (fresh "srec", true)
        | _ -> (name, false)
      in
      let record = IR.EVar (record_name, loc) in
      let body0 = next { env with datum_rec = Some record_name }
          { v with oexpr = IR.EProject (record, idx, sp) } in
      let body =
        if bind_record then
          IR.ELet (record_name, ty, IR.EVar (name, loc), body0, loc)
        else body0
      in
      IR.EMatchVariant (opt,
        [{ IR.arm_tag = 0; binders = [(name, ty)]; arm_body = body };
         { IR.arm_tag = 1; binders = []; arm_body = IR.EReject (result_ty, msg, rloc) }],
        loc)
  | _ -> next env v

let validate_signature_ss (env : env) (result_ty : IR.ty) (id : string)
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let v = qualified_ident_value env id loc in
  let sp = sp_of loc in
  if v.oty = IR.TOpaqueData then
    fallback loc "VALIDATE SIGNATURE of a Data (non-bytes) operand"
  else
    with_strict_field env result_ty v (fun env v ->
      let signed = bounded_signature env.ctx sp v (fun () ->
        if IR.is_bytes_like v.oty then
          IR.EListMem (bytes_coerce sp v.oexpr v.oty IR.TBytes, IR.ETxSignatories sp, sp)
        else
          let signers = encode_data (IR.ETxSignatories sp) (IR.TList IR.TBytes) sp in
          IR.EListMem (data_of_oval v sp, IR.EUnop (IR.UnListData, signers, sp), sp))
      in
      require_ss env result_ty signed "CBL-CIR: signature missing" loc cont)

let fence_ss (env : env) (result_ty : IR.ty) (kind : IR.time_fence)
    (deadline : oval) (msg : string) (loc : Ast.loc)
    (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  with_strict_field env result_ty deadline (fun env deadline ->
    require_ss env result_ty (IR.EFence (kind, as_int_value deadline 0 loc, sp)) msg loc cont)

(* ASSERT lowering: legacy Transform_validate semantics on typed
   Cardano_ir projections. A false condition rejects with the legacy
   failure message (or the WITH REASON literal). *)

let lift_id_data (env : env) (id : string) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  let v = ident_value env id loc in
  data_of_oval v sp

let with_output_at (sp : IR.span) (result_ty : IR.ty) (n : int) (msg : string)
    (f : IR.expr -> IR.expr) : IR.expr =
  with_option sp result_ty
    (IR.EListAt (IR.ETxOutputs sp, IR.EInt (Z.of_int n, sp), sp))
    IR.TOpaqueData msg f

let hash_bytes_of (env : env) (id : string) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  let v = ident_value env id loc in
  if IR.is_bytes_like v.oty || v.oty = IR.TOpaqueData then as_bytes_expr sp v
  else if
    (match select_literal env.ctx id with
     | Some (SelectScript _) | Some (SelectKeyHash _) -> true
     | _ -> false)
  then
    (* An exact-spelled SELECT SCRIPT-HASH / KEY-HASH binding shadows
       a same-named WORKING-STORAGE declaration (legacy precedence):
       the asserted hash is the SELECT literal, not the table. *)
    as_bytes_expr sp (select_value env.ctx id sp loc)
  else as_tbytes sp v

let datum_eq_cond (sp : IR.span) (out : IR.expr) (expected_data : IR.expr) : IR.expr =
  (* Legacy unwraps the Maybe datum to its stored Data: an inline
     datum compares as-is; an output-datum-hash compares its hash. *)
  IR.EIf (IR.ETxOutProj (IR.OutHasInlineDatum, out, sp),
    IR.EBinop (IR.Eq, IR.ETxOutProj (IR.OutInlineDatum, out, sp), expected_data, sp),
    IR.EBinop (IR.Eq,
      IR.EUnop (IR.BData, IR.ETxOutProj (IR.OutDatumHash, out, sp), sp), expected_data, sp),
    sp)

let output_pays_script_ss (env : env) (result_ty : IR.ty) (n : int)
    (hash_e : IR.expr) (msg : string) (loc : Ast.loc) (cont : env -> IR.expr) :
    IR.expr =
  let sp = sp_of loc in
  with_output_at sp result_ty n msg (fun out ->
    require_ss env result_ty
      (IR.ETxOutProj (IR.OutPaysScript hash_e, out, sp)) msg loc cont)

let int_operand_expr (env : env) (op : operand) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  let v = operand_value env op loc in
  if v.oty = IR.TOpaqueData then IR.EUnop (IR.UnIData, v.oexpr, sp)
  else as_int_value v 0 loc

let is_empty_literal_op (op : operand) : bool =
  match op with OpLiteral s -> String.length s = 0 | _ -> false

let assert_datum_from_fields (env : env) (source : string)
    (repls : datum_replacement list) (loc : Ast.loc) : operand list =
  let find_subs entries name =
    let rec find_in es =
      List.find_map
        (fun (e : data_entry node) ->
          match e.node with
          | DataDescription d when same_name d.name name -> Some d.subordinates
          | DataDescription d -> find_in d.subordinates
          | ConditionName _ -> None)
        es
    in
    find_in entries
  in
  let ctx = env.ctx in
  let entries =
    match List.find_opt (fun (nm, _, _) -> same_name nm source) ctx.prog.data.node.linkage_records with
    | Some (_, _, es) -> Some es
    | None -> (
        match find_subs ctx.prog.data.node.working_storage source with
        | Some _ as s -> s
        | None ->
            List.find_map (fun (_, _, es) -> find_subs es source)
              ctx.prog.data.node.linkage_records)
  in
  let entries =
    match entries with
    | Some es -> es
    | None ->
        fallback loc
          (Printf.sprintf "ASSERT OUTPUT HAS-DATUM FROM %s: source record not found" source)
  in
  let rec leaves es =
    List.concat_map
      (fun (e : data_entry node) ->
        match e.node with
        | DataDescription d ->
            if List.exists (fun c -> match c.node with DataDescription _ -> true | ConditionName _ -> false) d.subordinates
            then leaves d.subordinates else [ d.name ]
        | ConditionName _ -> [])
      es
  in
  let lvs = leaves entries in
  if lvs = [] then
    fallback loc
      (Printf.sprintf "ASSERT OUTPUT HAS-DATUM FROM %s: source record has no leaf fields" source);
  List.iter
    (fun r ->
      let ms = List.filter (fun f -> same_name f r.replace_field) lvs in
      if List.length ms > 1 then
        fallback loc
          (Printf.sprintf "ASSERT OUTPUT HAS-DATUM FROM %s: duplicate replacement for %s" source r.replace_field);
      if ms = [] then
        fallback loc
          (Printf.sprintf "ASSERT OUTPUT HAS-DATUM FROM %s: replacement field %s not found" source r.replace_field))
    repls;
  List.map
    (fun f ->
      match List.find_opt (fun r -> same_name r.replace_field f) repls with
      | Some r -> r.replace_value
      | None -> OpQualified (f, source))
    lvs

let rec assert_ss (env : env) (result_ty : IR.ty) (reason : string option)
    (atype : assert_type) (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  let fail default = match reason with Some m -> m | None -> default in
  match atype with
  | AssertWithReason (inner, msg) -> assert_ss env result_ty (Some msg) inner loc cont
  | AssertOutputHasValue (n, id) ->
      let msg = fail (Printf.sprintf "ASSERT OUTPUT %d HAS VALUE %s failed" n id) in
      let expd = lift_id_data env id loc in
      with_output_at sp result_ty n msg (fun out ->
        let actual = encode_data (IR.ETxOutProj (IR.OutValueData, out, sp)) IR.value_ty sp in
        require_ss env result_ty (IR.EBinop (IR.Eq, actual, expd, sp)) msg loc cont)
  | AssertOutputHasDatum (n, id) ->
      let msg = fail (Printf.sprintf "ASSERT OUTPUT %d HAS DATUM %s failed" n id) in
      let expd = lift_id_data env id loc in
      with_output_at sp result_ty n msg (fun out ->
        require_ss env result_ty (datum_eq_cond sp out expd) msg loc cont)
  | AssertOutputDatumConstr (n, tag, ops) ->
      let msg =
        fail (Printf.sprintf "internal output datum constructor assertion failed for output %d tag %d" n tag)
      in
      let nil = IR.EListNil (IR.TOpaqueData, sp) in
      let fields =
        List.fold_right
          (fun op acc ->
            let v = operand_value env op loc in
            IR.EListCons (data_of_oval v sp, acc, sp))
          ops nil
      in
      let expd = IR.EBinop (IR.ConstrData, IR.EInt (Z.of_int tag, sp), fields, sp) in
      with_output_at sp result_ty n msg (fun out ->
        require_ss env result_ty (datum_eq_cond sp out expd) msg loc cont)
  | AssertOutputDatumFrom (n, source, repls) ->
      let fields = assert_datum_from_fields env source repls loc in
      let msg =
        fail (Printf.sprintf "ASSERT OUTPUT %d HAS-DATUM FROM %s failed" n source)
      in
      assert_ss env result_ty (Some msg) (AssertOutputDatumConstr (n, 0, fields)) loc cont
  | AssertOutputMatches (n, id) ->
      let msg = fail (Printf.sprintf "ASSERT OUTPUT %d MATCHES %s failed" n id) in
      let expd = lift_id_data env id loc in
      with_output_at sp result_ty n msg (fun out ->
        require_ss env result_ty (IR.EBinop (IR.Eq, out, expd, sp)) msg loc cont)
  | AssertMintedValue id ->
      let msg = fail (Printf.sprintf "ASSERT MINTED VALUE %s failed" id) in
      let expd = lift_id_data env id loc in
      let actual = encode_data (IR.ETxMintData sp) IR.value_ty sp in
      require_ss env result_ty (IR.EBinop (IR.Eq, actual, expd, sp)) msg loc cont
  | AssertOutputAtScriptHash (n, id) ->
      let msg = fail (Printf.sprintf "ASSERT OUTPUT %d AT SCRIPT-HASH %s failed" n id) in
      output_pays_script_ss env result_ty n (hash_bytes_of env id loc) msg loc cont
  | AssertTxInputAtScriptHash id ->
      let msg = fail (Printf.sprintf "ASSERT TX-INPUT AT SCRIPT-HASH %s failed" id) in
      let hash_e = hash_bytes_of env id loc in
      let cnt =
        fold_ledger sp IR.TxInputs IR.TOpaqueData (fun elem acc ->
          let pays = IR.ETxInProj (IR.InTxOut (IR.OutPaysScript hash_e), IR.EVar (elem, sp), sp) in
          IR.EIf (pays, IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp), IR.EVar (acc, sp), sp))
      in
      require_ss env result_ty (IR.EBinop (IR.Gt, cnt, IR.EInt (Z.zero, sp), sp)) msg loc cont
  | AssertContinuingOutput (n, id, clauses) ->
      let hash_e = hash_bytes_of env id loc in
      let at_msg = fail (Printf.sprintf "ASSERT OUTPUT %d AT SCRIPT-HASH %s failed" n id) in
      let clause_cont (c : continuing_assert_clause) (next : env -> IR.expr) : env -> IR.expr =
        fun e ->
        match c with
        | ContinuingCount expected ->
            let cnt =
              fold_ledger sp IR.TxOutputs IR.TOpaqueData (fun elem acc ->
                let pays = IR.ETxOutProj (IR.OutPaysScript hash_e, IR.EVar (elem, sp), sp) in
                IR.EIf (pays, IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp), IR.EVar (acc, sp), sp))
            in
            require_ss e result_ty
              (IR.EBinop (IR.Eq, cnt, int_operand_expr e expected loc, sp))
              (fail (Printf.sprintf "ASSERT CONTINUING OUTPUT %d COUNT failed" n)) loc next
        | ContinuingDatumConstr (tag, ops) ->
            assert_ss e result_ty reason (AssertOutputDatumConstr (n, tag, ops)) loc next
        | ContinuingDatumFrom (source, repls) ->
            assert_ss e result_ty reason (AssertOutputDatumFrom (n, source, repls)) loc next
        | ContinuingValue (pol, nm, expected) ->
            let msg = fail (Printf.sprintf "ASSERT CONTINUING OUTPUT %d HAS-VALUE failed" n) in
            with_output_at sp result_ty n msg (fun out ->
              let amt =
                if is_empty_literal_op pol && is_empty_literal_op nm then
                  IR.ETxOutProj (IR.OutLovelace, out, sp)
                else
                  let pv = operand_value e pol loc and nv = operand_value e nm loc in
                  IR.ETxOutProj (IR.OutAsset { policy = as_bytes_expr sp pv; token = as_bytes_expr sp nv }, out, sp)
              in
              require_ss e result_ty
                (IR.EBinop (IR.Eq, amt, int_operand_expr e expected loc, sp)) msg loc next)
      in
      let chain = List.fold_right clause_cont clauses cont in
      output_pays_script_ss env result_ty n hash_e at_msg loc chain

(* INSPECT lowering. Legacy Transform_validate counts Data elements
   of the iterated list (projecting a SELECT UTXO-REFERENCE needle to
   TxOutRef field 0 of each TxInInfo element, and counting mint assets
   under a policy for ANY ASSET regardless of the named target). *)

let tally_assign_ss (env : env) (tallying : string) (count_e : IR.expr)
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  (* Legacy [lookup_var] binds an undeclared tallying counter as a
     fresh local; mirror that unless the name denotes a LINKAGE item
     (assign_ss then refuses, matching the legacy write check). *)
  let env =
    if find_ws env.ctx tallying = None && find_alias env.ctx tallying = None
       && vals_lookup env tallying = None
       && not (List.exists (fun (n, _) -> same_name n tallying) env.ctx.prog.script_parameters)
       && (match select_literal env.ctx tallying with Some _ -> false | None -> true)
       && not (same_name tallying "CURRENT-POLICY-ID")
    then
      match (try Some (resolve_linkage env.ctx [ tallying ] loc) with _ -> None) with
      | Some _ -> env (* LINKAGE-denoting: let assign_ss refuse *)
      | None -> vals_set env tallying (IR.EInt (Z.zero, sp_of loc), IR.TInt, 0)
    else env
  in
  assign_ss env (OpIdentifier tallying)
    { oexpr = count_e; oty = IR.TInt; oscale = 0 } loc cont

let elem_eq_for_inspect (sp : IR.span) (elem_e : IR.expr) (elem_ty : IR.ty)
    (needle : oval) (loc : Ast.loc) : IR.expr =
  if elem_ty = IR.TOpaqueData then
    IR.EBinop (IR.Eq, elem_e, data_of_oval needle sp, sp)
  else if IR.is_bytes_like elem_ty && IR.is_bytes_like needle.oty then
    IR.EBinop (IR.Eq, elem_e, coerce_bytes_to sp needle.oexpr needle.oty elem_ty, sp)
  else if IR.is_int_like elem_ty && IR.is_int_like needle.oty then begin
    let s = max needle.oscale 0 in
    IR.EBinop (IR.Eq, elem_e, rescale_int needle.oexpr needle.oscale s sp, sp)
  end else if elem_ty = IR.TBool && needle.oty = IR.TBool then
    IR.EBinop (IR.Eq, elem_e, needle.oexpr, sp)
  else fallback loc "INSPECT needle type does not match the inspected list element type"

let inspect_bytes_count_ss (env : env) (result_ty : IR.ty) (src_e : IR.expr)
    (needle_e : IR.expr) (tallying : string) (loc : Ast.loc)
    (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  ignore result_ty;
  let srcv = fresh "ins_src" and ndv = fresh "ins_ndl" in
  let slenv = fresh "ins_slen" and plenv = fresh "ins_plen" in
  let acc = fresh "ins_acc" and idxv = fresh "ins_i" in
  let window = IR.ETernop (IR.SliceBytes, IR.EVar (idxv, sp), IR.EVar (plenv, sp), IR.EVar (srcv, sp), sp) in
  let body =
    IR.EIf (IR.EBinop (IR.Eq, window, IR.EVar (ndv, sp), sp),
      IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp),
      IR.EVar (acc, sp), sp)
  in
  let hi =
    IR.EBinop (IR.Add,
      IR.EBinop (IR.Sub, IR.EVar (slenv, sp), IR.EVar (plenv, sp), sp),
      IR.EInt (Z.one, sp), sp)
  in
  let loop =
    IR.EForRange ({ IR.for_lo = IR.EInt (Z.zero, sp); IR.for_hi = hi;
                    IR.for_bound = IR.max_for_range_bound;
                    IR.for_acc_ty = IR.TInt;
                    IR.for_acc_init = IR.EInt (Z.zero, sp);
                    IR.for_acc = acc; IR.for_index = idxv; IR.for_stop = None; IR.for_body = body }, sp)
  in
  let guarded =
    IR.EIf (IR.EBinop (IR.Gt, IR.EVar (plenv, sp), IR.EInt (Z.zero, sp), sp),
      loop, IR.EReject (IR.TInt, "CBL-CIR: INSPECT empty needle", sp), sp)
  in
  IR.ELet (srcv, IR.TBytes, src_e,
    IR.ELet (ndv, IR.TBytes, needle_e,
      IR.ELet (slenv, IR.TInt, IR.EUnop (IR.ByteLength, IR.EVar (srcv, sp), sp),
        IR.ELet (plenv, IR.TInt, IR.EUnop (IR.ByteLength, IR.EVar (ndv, sp), sp),
          tally_assign_ss env tallying guarded loc cont, sp), sp), sp), sp)

let inspect_ss (env : env) (result_ty : IR.ty) (target : string)
    (tallying : string) (for_what : inspect_for) (loc : Ast.loc)
    (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  match for_what with
  | InspectAnyAsset id ->
      (* Legacy ignores [target]: count distinct minted assets under
         policy [id] in the tx mint Value. *)
      let pol = ident_value env id loc in
      let v = fresh "tokens" in
      let inner = IR.TMap { key = IR.TBytes; value = IR.TInt } in
      let lookup = IR.EMapLookup (IR.ETxMintData sp, as_tbytes sp pol, sp) in
      let count = IR.EListLen (IR.EMapKeys (IR.EVar (v, sp), sp), sp) in
      let e = IR.EMatchVariant (lookup,
        [ { IR.arm_tag = 0; binders = [ (v, inner) ]; arm_body = count };
          { IR.arm_tag = 1; binders = []; arm_body = IR.EInt (Z.zero, sp) } ], sp) in
      tally_assign_ss env tallying e loc cont
  | InspectIdentifier id | InspectAll id as fw ->
      let is_all = match fw with InspectAll _ -> true | _ -> false in
      (* Legacy scalar gate: the FOR item must be a scalar-known name
         (WORKING-STORAGE item, SELECT UTXO-REFERENCE name, script
         parameter, binder, or a LINKAGE leaf with no OCCURS above
         it); anything else is not a scalar value. *)
      let linkage_scalar =
        match
          List.find_opt
            (fun (p, _, _) ->
              match List.rev p with
              | h :: _ -> same_name h id
              | [] -> false)
            (linkage_paths env.ctx)
        with
        | None -> false
        | Some (p, _, _) ->
            let proper_prefix q =
              let rec take n = function
                | [] -> []
                | _ :: _ when n <= 0 -> []
                | h :: tl -> h :: take (n - 1) tl
              in
              List.length q < List.length p
              && List.for_all2 same_name q (take (List.length q) p)
            in
            not
              (List.exists
                 (fun (q, d, _) ->
                   proper_prefix q && (d.occurs <> None || d.occurs_dynamic))
                 (linkage_paths env.ctx))
      in
      let scalar_known =
        find_ws env.ctx id <> None
        || find_alias env.ctx id <> None
        || vals_lookup env id <> None
        || (match select_literal env.ctx id with
            | Some (SelectUtxo _) -> true
            | _ -> false)
        || List.exists
             (fun (n, _) -> same_name n id)
             env.ctx.prog.script_parameters
        || linkage_scalar
      in
      if not scalar_known then
        fallback loc
          (Printf.sprintf
             "INSPECT ... FOR %s is not a scalar value; tally a scalar \
              item or a SELECT ... UTXO-REFERENCE name"
             id);
      let needle = ident_value env id loc in
      let tv = ident_value env target loc in
      if IR.is_bytes_like tv.oty then begin
        (* A non-byte needle (integer, SELECT-shadowed table, Data)
           encodes as Data and unBData faults at run time, as the
           legacy raw binding did, instead of refusing the compile. *)
        inspect_bytes_count_ss env result_ty
          (coerce_bytes_to sp tv.oexpr tv.oty IR.TBytes)
          (coerce_bytes_to sp needle.oexpr needle.oty IR.TBytes)
          tallying loc cont
      end else begin
        let list_e, elem_ty =
          match tv.oty with
          | IR.TList et -> (tv.oexpr, et)
          | IR.TOpaqueData -> (tv.oexpr, IR.TOpaqueData)
          | _ -> fallback loc "INSPECT target is not a list or byte value"
        in
        let project_ref =
          (not is_all)
          && (match select_literal env.ctx id with
              | Some (SelectUtxo _) -> true | _ -> false)
        in
        let count =
          let acc = fresh "insp_acc" and elem = fresh "insp_el" and idxv = fresh "insp_i" in
          let eq_e =
            if project_ref then
              IR.EBinop (IR.Eq,
                IR.ETxInProj (IR.InOutRef, IR.EVar (elem, sp), sp),
                data_of_oval needle sp, sp)
            else elem_eq_for_inspect sp (IR.EVar (elem, sp)) elem_ty needle loc
          in
          IR.EFold ({ IR.fold_coll = IR.UserList list_e; IR.fold_acc_ty = IR.TInt;
                      IR.fold_acc_init = IR.EInt (Z.zero, sp);
                      IR.fold_acc = acc; IR.fold_elem = elem;
                      IR.fold_index = idxv; IR.fold_pred = None;
                      IR.fold_body = IR.EIf (eq_e,
                        IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp),
                        IR.EVar (acc, sp), sp) }, sp)
        in
        tally_assign_ss env tallying count loc cont
      end

let inspect_replacing_ss (env : env) (result_ty : IR.ty) (target : string)
    (replacing : inspect_replacing) (search : operand) (replacement : operand)
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  let tv = ident_value env target loc in
  let sv = operand_value env search loc in
  let rv = operand_value env replacement loc in
  (* Non-byte search/replacement operands encode as Data below and
     unBData faults at run time, as the legacy raw binding did. *)
  let srcv = fresh "rep_src" and srchv = fresh "rep_srch" and replv = fresh "rep_repl" in
  let slenv = fresh "rep_slen" and plenv = fresh "rep_plen" in
  let acc = fresh "rep_acc" and idxv = fresh "rep_i" in
  (* State record: (pos, done, result). Each bounded iteration either
     consumes input, finishes the tail, or is inert once done, so
     [src_len] trips always suffice. *)
  let state_ty =
    IR.TRecord { name = "CBREPL"; constr_tag = 0; arity = IR.Exact_arity;
                 fields = [ ("pos", IR.TInt); ("done", IR.TBool); ("res", IR.TBytes) ] }
  in
  let mkstate pos done_e res =
    IR.EMakeRecord (state_ty, [ pos; done_e; res ], sp)
  in
  let pos_e = IR.EProject (IR.EVar (acc, sp), 0, sp) in
  let done_e = IR.EProject (IR.EVar (acc, sp), 1, sp) in
  let res_e = IR.EProject (IR.EVar (acc, sp), 2, sp) in
  let src_e = IR.EVar (srcv, sp) and pat_e = IR.EVar (plenv, sp) in
  let slen_e = IR.EVar (slenv, sp) and repl_e = IR.EVar (replv, sp) in
  let tail_at p = IR.ETernop (IR.SliceBytes, p, IR.EBinop (IR.Sub, slen_e, p, sp), src_e, sp) in
  let append a b = IR.EBinop (IR.AppendBytes, a, b, sp) in
  let finish_at p res = mkstate p (IR.EBool (true, sp)) res in
  let match_step =
    let np = IR.EBinop (IR.Add, pos_e, pat_e, sp) in
    let nres = append res_e repl_e in
    match replacing with
    | ReplacingAll -> mkstate np (IR.EBool (false, sp)) nres
    | ReplacingFirst | ReplacingLeading -> finish_at np (append nres (tail_at np))
  in
  let nomatch_step =
    mkstate (IR.EBinop (IR.Add, pos_e, IR.EInt (Z.one, sp), sp)) (IR.EBool (false, sp))
      (append res_e (IR.ETernop (IR.SliceBytes, pos_e, IR.EInt (Z.one, sp), src_e, sp)))
  in
  let enough_body =
    let window = IR.ETernop (IR.SliceBytes, pos_e, pat_e, src_e, sp) in
    IR.EIf (IR.EBinop (IR.Eq, window, IR.EVar (srchv, sp), sp), match_step, nomatch_step, sp)
  in
  let body_inner =
    IR.EIf (IR.EBinop (IR.Lt, IR.EBinop (IR.Sub, slen_e, pos_e, sp), pat_e, sp),
      finish_at pos_e (append res_e (tail_at pos_e)), enough_body, sp)
  in
  let body =
    let non_done =
      match replacing with
      | ReplacingLeading ->
          IR.EIf (IR.EBinop (IR.Gt, pos_e, IR.EInt (Z.zero, sp), sp),
            finish_at pos_e (append res_e (tail_at pos_e)), body_inner, sp)
      | _ -> body_inner
    in
    IR.EIf (done_e, IR.EVar (acc, sp), non_done, sp)
  in
  (* [idxv] only bounds the trips; the state machine drives progress. *)
  ignore idxv;
  let loop =
    IR.EForRange ({ IR.for_lo = IR.EInt (Z.zero, sp); IR.for_hi = slen_e;
                    IR.for_bound = IR.max_for_range_bound;
                    IR.for_acc_ty = state_ty;
                    IR.for_acc_init = mkstate (IR.EInt (Z.zero, sp)) (IR.EBool (false, sp)) (IR.EBytes (Bytes.empty, sp));
                    IR.for_acc = acc; IR.for_index = idxv; IR.for_stop = None; IR.for_body = body }, sp)
  in
  let assign_result =
    let rv2 = fresh "rep_out" in
    IR.ELet (rv2, IR.TBytes, IR.EProject (loop, 2, sp),
      assign_ss env (OpIdentifier target)
        { oexpr = IR.EVar (rv2, sp); oty = IR.TBytes; oscale = 0 } loc cont, sp)
  in
  let guarded =
    IR.EIf (IR.EBinop (IR.Gt, pat_e, IR.EInt (Z.zero, sp), sp), assign_result,
      IR.EReject (result_ty, "CBL-CIR: INSPECT REPLACING empty search pattern", sp), sp)
  in
  IR.ELet (srcv, IR.TBytes, coerce_bytes_to sp tv.oexpr tv.oty IR.TBytes,
    IR.ELet (srchv, IR.TBytes, coerce_bytes_to sp sv.oexpr sv.oty IR.TBytes,
      IR.ELet (replv, IR.TBytes, coerce_bytes_to sp rv.oexpr rv.oty IR.TBytes,
        IR.ELet (slenv, IR.TInt, IR.EUnop (IR.ByteLength, IR.EVar (srcv, sp), sp),
          IR.ELet (plenv, IR.TInt, IR.EUnop (IR.ByteLength, IR.EVar (srchv, sp), sp),
            guarded, sp), sp), sp), sp), sp)

(* ON SIZE ERROR bounds for plain numeric PIC receivers (mirrors the
   legacy Lane-86 rules): the scaled result fits iff it lies within
   [-(10^digits-1)*10^scale .. (10^digits-1)*10^scale] for a signed
   picture, or [0 .. (10^digits-1)*10^scale] unsigned. Edited/P-scaled
   pictures and receivers without a numeric PIC stay precise
   fallbacks rather than silently dropping the clause. *)
type size_bound = {
  sb_digits : int; (* integer digit positions, incl. trailing P *)
  sb_signed : bool;
  sb_scale : int; (* receiver rep scale (leaf wscale) *)
  sb_tp : int; (* trailing-P count *)
}

let find_desc_for_name (ctx : ctx) (name : string) : data_description option =
  let ws = corr_find_desc ctx.prog.data.node.working_storage name in
  match ws with
  | Some _ as found -> found
  | None ->
      List.find_map
        (fun (_, _, entries) -> corr_find_desc entries name)
        ctx.prog.data.node.linkage_records

let size_has_sub sub s =
  let ls = String.length s and ln = String.length sub in
  let rec go i =
    if i + ln > ls then false
    else if String.sub s i ln = sub then true
    else go (i + 1)
  in
  ln > 0 && go 0

(* Legacy lane-86 picture bound over the full picture-editing rules:
   [Some] for pictures without X/A carrying at least one digit
   position; signed by [S], a [-]/[+] sign symbol, or [CR]/[DB]. *)
let size_bound_of_pic scale pic : size_bound option =
  let up = upper pic in
  if String.contains up 'X' || String.contains up 'A' then None
  else if not (pic_has_digit_positions up) then None
  else
    let intpart, _, has_v = pic_split_point up in
    Some
      { sb_digits = pic_int_digits_of ~has_v intpart;
        sb_signed =
          String.contains up 'S' || String.contains up '-' || String.contains up '+'
          || size_has_sub "CR" up || size_has_sub "DB" up;
        sb_scale = scale;
        sb_tp = pic_trailing_p intpart }

let size_bound_opt_of_name (ctx : ctx) (name : string) (scale : int) :
    size_bound option =
  match find_desc_for_name ctx name with
  | None -> None
  | Some d -> (
      match d.usage with
      | Some Data -> None
      | _ -> (
          match d.picture with
          | None -> None
          | Some pic -> size_bound_of_pic scale pic))

let size_bound_of_name (ctx : ctx) (loc : Ast.loc) (stmt_name : string)
    (name : string) (scale : int) : size_bound =
  match size_bound_opt_of_name ctx name scale with
  | Some b -> b
  | None ->
      fallback loc
        (Printf.sprintf "[CBL-86] %s ON SIZE ERROR receiver %s has no numeric PIC bound"
           stmt_name name)

(* Rep capacity at [sb_scale]: the integer part fits [sb_digits]
   digits, so the scaled rep lies within +/-[10^(digits+scale)-1]. *)
let size_cap (b : size_bound) : Z.t =
  Z.sub (pow10 (b.sb_digits + b.sb_scale)) Z.one

(* Trailing-P alignment: drop the low [tp] integer digits (truncate
   toward zero to a multiple of [10^tp]). The fit check and the fit
   store run on the aligned value, so -7 into PIC 9PP aligns to 0
   and fits unsigned while 1000 still overflows the 999 cap. *)
let size_align_expr (sp : IR.span) (result : IR.expr) (b : size_bound) :
    IR.expr =
  if b.sb_tp <= 0 then result
  else
    let p = IR.EInt (pow10 b.sb_tp, sp) in
    IR.EBinop (IR.Mul, trunc_div_expr sp result p, p, sp)

let size_fit_expr (sp : IR.span) (result : IR.expr) (b : size_bound) :
    IR.expr =
  let result = size_align_expr sp result b in
  let cap = IR.EInt (size_cap b, sp) in
  let hi = IR.EBinop (IR.Lte, result, cap, sp) in
  let lo =
    if b.sb_signed then
      IR.EBinop (IR.Gte, result, IR.EInt (Z.neg (size_cap b), sp), sp)
    else IR.EBinop (IR.Gte, result, IR.EInt (Z.zero, sp), sp)
  in
  IR.EBinop (IR.And, lo, hi, sp)

(* The value a fitting (or bare P-scaled) store writes: the aligned
   value for trailing-P pictures, zero for a below-1 picture at
   integer scale, the raw value otherwise. *)
let size_fit_store_expr (sp : IR.span) (result : IR.expr) (b : size_bound) :
    IR.expr =
  if b.sb_tp > 0 then size_align_expr sp result b
  else if b.sb_digits = 0 && b.sb_scale = 0 then IR.EInt (Z.zero, sp)
  else result

(* ROUNDED fit check (legacy bind_rounded_overflow_bool): the
   rounded rep at [scale] fraction digits fits iff it lies within
   +/-[10^(digits+scale)-1] (unsigned: [0 .. 10^(digits+scale)-1]),
   i.e. the integer part fits the picture. For integer receivers
   this is exactly [size_fit_expr]. *)
let size_fit_expr_rounded (sp : IR.span) (result : IR.expr)
    (b : size_bound) : IR.expr =
  let cap_z = Z.sub (pow10 (b.sb_digits + b.sb_scale)) Z.one in
  let cap = IR.EInt (cap_z, sp) in
  let hi = IR.EBinop (IR.Lte, result, cap, sp) in
  let lo =
    if b.sb_signed then
      IR.EBinop (IR.Gte, result, IR.EInt (Z.neg cap_z, sp), sp)
    else IR.EBinop (IR.Gte, result, IR.EInt (Z.zero, sp), sp)
  in
  IR.EBinop (IR.And, lo, hi, sp)

let size_trunc_expr (sp : IR.span) (result : IR.expr) (b : size_bound) :
    IR.expr =
  if b.sb_tp > 0 then
    (* ((|x| / 10^tp) mod 10^(digits-tp)) * 10^tp, sign restored for
       signed pictures (7 into 9PP stores 0, 700 stores 700). *)
    let zero = IR.EInt (Z.zero, sp) in
    let p = IR.EInt (pow10 b.sb_tp, sp) in
    let abs_e =
      IR.EIf (IR.EBinop (IR.Lt, result, zero, sp),
        IR.EBinop (IR.Sub, zero, result, sp), result, sp)
    in
    let d = max 0 (b.sb_digits - b.sb_tp) in
    let u =
      IR.EBinop (IR.Mod, IR.EBinop (IR.Div, abs_e, p, sp),
        IR.EInt (pow10 d, sp), sp)
    in
    let t = IR.EBinop (IR.Mul, u, p, sp) in
    if b.sb_signed then
      IR.EIf (IR.EBinop (IR.Lt, result, zero, sp),
        IR.EBinop (IR.Sub, zero, t, sp), t, sp)
    else t
  else if b.sb_digits = 0 && b.sb_scale = 0 then IR.EInt (Z.zero, sp)
  else
    let modulus =
      IR.EInt (pow10 (b.sb_digits + b.sb_scale), sp)
    in
    if b.sb_signed then IR.EBinop (IR.Rem, result, modulus, sp)
    else
      let abs_e =
        IR.EIf
          (IR.EBinop (IR.Lt, result, IR.EInt (Z.zero, sp), sp),
           IR.EBinop (IR.Sub, IR.EInt (Z.zero, sp), result, sp), result, sp)
      in
      IR.EBinop (IR.Mod, abs_e, modulus, sp)

(* Bare P-scaled stores truncate to the picture width (1234 into
   PIC 9PP stores 200), like the NOT-only overflow store. *)
let size_bare_store_expr (sp : IR.span) (env : env) (name : string)
    (scale : int) (result : IR.expr) : IR.expr =
  match size_bound_opt_of_name env.ctx name scale with
  | Some b when b.sb_tp > 0 || b.sb_digits = 0 ->
      size_trunc_expr sp result b
  | _ -> result

let size_join_mods (env : env) (extra : string list)
    (handler_stmts : statement node list) : string list =
  let handler_mods = branch_mods env handler_stmts in
  List.filter_map
    (fun l ->
      let up = upper l.wname in
      if List.mem up extra || List.mem up handler_mods then Some up else None)
    env.ctx.ws

(* ROUNDED receiver shape (legacy lane86_receiver_rounding /
   pic_decimal_slots): [(slots, tens, signed)] where [slots] is the
   fraction-digit count after [V] and [tens] the trailing-P count.
   Leading P positions count toward the fractional scale. Receivers
   without a picture (implicit locals) round at [fallback_scale]. *)
let receiver_rounding (env : env) (loc : Ast.loc) (stmt_name : string)
    (name : string) (fallback_scale : int) : int * int * bool =
  match find_desc_for_name env.ctx name with
  | None -> (fallback_scale, 0, true)
  | Some d -> (
      match d.picture with
      | None -> (fallback_scale, 0, true)
      | Some pic ->
          let up = upper pic in
          if String.contains up 'X' || String.contains up 'A'
             || not (pic_has_digit_positions up)
          then
            fallback loc
              (Printf.sprintf
                 "%s ROUNDED receiver %s PIC %s is not a numeric PIC"
                 stmt_name name pic)
          else begin
            let intpart, frac, _has_v = pic_split_point up in
            let n = String.length up in
            let first_idx ch =
              let rec go i =
                if i >= n then None else if up.[i] = ch then Some i else go (i + 1)
              in
              go 0
            in
            let leading_p =
              match first_idx 'P', first_idx '9' with
              | Some pi, Some di -> pi < di
              | _ -> false
            in
            begin
              let tens = if leading_p then 0 else pic_trailing_p intpart in
              let slots =
                if leading_p then fallback_scale
                else match frac with
                | Some f -> pic_frac_digits_of f
                | None -> 0
              in
              if tens > 0 && slots > 0 then
                fallback loc
                  (Printf.sprintf
                     "%s ROUNDED receiver %s PIC %s mixes trailing-P with a V fraction"
                     stmt_name name pic)
              else
                let signed =
                  match size_bound_of_pic 0 pic with
                  | Some b -> b.sb_signed
                  | None -> String.contains up 'S'
                in
                (slots, tens, signed)
            end
          end)

(* Exact-value rounding at a receiver unit (legacy lane86_bind_round /
   lane86_bind_trunc): for [value = num / den] with [den > 0], the
   stored rep is [sign * ((2*|num|*10^slots + den*10^tens) quot
   (2*den*10^tens)) * 10^tens] in round mode — half away from zero,
   computed on non-negative integers so the quotient is exact — and
   [sign * ((|num|*10^slots) quot (den*10^tens)) * 10^tens] in trunc
   mode (truncation toward zero; [abs_unsigned] drops the sign for
   unsigned MOVE receivers). A zero [den] faults in the division,
   like a classic division by zero. *)
let exact_round_expr (sp : IR.span) (num : IR.expr) (den : IR.expr)
    (slots : int) (tens : int) (round_mode : bool) (abs_unsigned : bool) :
    IR.expr =
  let nv = fresh "rndn" and dv = fresh "rndd" in
  let zero = IR.EInt (Z.zero, sp) in
  let nev = IR.EVar (nv, sp) and dev = IR.EVar (dv, sp) in
  let neg = IR.EBinop (IR.Lt, nev, zero, sp) in
  let absn =
    IR.EIf (neg, IR.EBinop (IR.Sub, zero, nev, sp), nev, sp)
  in
  let scaled =
    if slots = 0 then absn
    else IR.EBinop (IR.Mul, absn, IR.EInt (pow10 slots, sp), sp)
  in
  let d_tens =
    if tens = 0 then dev
    else IR.EBinop (IR.Mul, dev, IR.EInt (pow10 tens, sp), sp)
  in
  let numer, denom =
    if round_mode then
      ( IR.EBinop (IR.Add,
           IR.EBinop (IR.Add, scaled, scaled, sp), d_tens, sp),
        IR.EBinop (IR.Add, d_tens, d_tens, sp) )
    else (scaled, d_tens)
  in
  let q = IR.EBinop (IR.Div, numer, denom, sp) in
  let signed_q =
    if abs_unsigned then q
    else IR.EIf (neg, IR.EBinop (IR.Sub, zero, q, sp), q, sp)
  in
  let body =
    if tens = 0 then signed_q
    else IR.EBinop (IR.Mul, signed_q, IR.EInt (pow10 tens, sp), sp)
  in
  IR.ELet (nv, IR.TInt, num, IR.ELet (dv, IR.TInt, den, body, sp), sp)

let arith_assign_ss (env : env) (op : [ `Add | `Sub ]) (src : operand)
    (dest : operand) (loc : Ast.loc) (rounded : bool)
    (on_err : statement node list option)
    (not_on_err : statement node list option) (_result_ty : IR.ty)
    (handlers_ss : env -> IR.ty -> statement node list -> (env -> IR.expr) -> IR.expr)
    (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  (* ROUNDED ADD/SUBTRACT: the exact aligned sum (no division can
     occur in a single-operand statement), rounded once at the
     receiver unit — half away from zero — before any size check or
     store, mirroring legacy lane86_addsub_round_chain `Round. *)
  let rounded_result (stmt_name : string) (name : string)
      (target_scale : int) (cur_e : IR.expr) (cur_scale : int)
      (sv : oval) : IR.expr =
    let slots, tens, _signed =
      receiver_rounding env loc stmt_name name target_scale
    in
    let s = max cur_scale sv.oscale in
    let aligned =
      IR.EBinop
        ( (if op = `Add then IR.Add else IR.Sub),
          rescale_int cur_e cur_scale s sp,
          as_int_value sv s loc, sp )
    in
    exact_round_expr sp aligned (IR.EInt (pow10 s, sp)) slots tens true false
  in
  let bop = if op = `Add then IR.Add else IR.Sub in
  (* A SELECT-shadowed OCCURS leaf: the current binder is the whole
     table list, but the destination denotes the SELECT scalar, so
     decode the current value to an integer exactly as a source
     operand in the same position is decoded ([as_int_value] on the
     list branch). Int-like binders pass through unchanged. *)
  let dest_current_int (cur : IR.expr) (cur_ty : IR.ty) (cur_scale : int)
      (scale : int) : IR.expr =
    if IR.is_int_like cur_ty then cur
    else
      as_int_value { oexpr = cur; oty = cur_ty; oscale = cur_scale } scale loc
  in
  (* Bare (unrounded) ADD/SUBTRACT: the exact aligned sum truncated
     once at the receiver unit (fraction scale or trailing-P tens
     position), with the unsigned-receiver absolute-value rule. *)
  let trunc_result (stmt_name : string) (name : string)
      (target_scale : int) (cur_e : IR.expr) (cur_scale : int)
      (sv : oval) : IR.expr =
    let slots, tens, signed =
      receiver_rounding env loc stmt_name name target_scale
    in
    let s = max cur_scale sv.oscale in
    let aligned =
      IR.EBinop
        ( (if op = `Add then IR.Add else IR.Sub),
          rescale_int cur_e cur_scale s sp,
          as_int_value sv s loc, sp )
    in
    exact_round_expr sp aligned (IR.EInt (pow10 s, sp)) slots tens false
      (not signed)
  in
  if on_err <> None || not_on_err <> None then begin
    let stmt_name = if op = `Add then "ADD" else "SUBTRACT" in
    match dest with
    | OpArrayAccess (name, _) -> (
        match find_ws env.ctx name with
        | Some leaf when leaf.woccurs <> None -> (
            let bound =
              size_bound_of_name env.ctx loc stmt_name name leaf.wscale
            in
            let cur = operand_value env dest loc in
            if not (IR.is_int_like cur.oty) then
              fallback loc
                (Printf.sprintf
                   "[CBL-86] %s ON SIZE ERROR target %s is not an integer element"
                   stmt_name name)
            else begin
              let sv = operand_value env src loc in
              let se = as_int_value sv leaf.wscale loc in
              let bop = if op = `Add then IR.Add else IR.Sub in
              let result_e =
                if rounded then
                  rounded_result stmt_name name leaf.wscale cur.oexpr
                    leaf.wscale sv
                else IR.EBinop (bop, cur.oexpr, se, sp)
              in
              let handler_stmts =
                (match on_err with Some ss -> ss | None -> [])
                @ (match not_on_err with Some ss -> ss | None -> [])
              in
              let mods = size_join_mods env [ upper name ] handler_stmts in
              let jty = join_ty_of env.ctx mods in
              let env_b =
                { env with at_top = false; tail_ok = false; exit_ok = false }
              in
              let fit_arm =
                with_arr_cache_saved env (fun () ->
                  assign_ss env dest
                    { oexpr = size_fit_store_expr sp result_e bound;
                      oty = IR.TInt; oscale = leaf.wscale }
                    loc (fun env' ->
                      match not_on_err with
                      | Some ss ->
                          handlers_ss
                            { env' with
                              at_top = false; tail_ok = false; exit_ok = false }
                            jty ss (fun e -> build_join e mods sp)
                      | None -> build_join env' mods sp))
              in
              let ovf_arm =
                with_arr_cache_saved env (fun () ->
                  match on_err with
                  | Some ss ->
                      handlers_ss env_b jty ss (fun e -> build_join e mods sp)
                  | None ->
                      assign_ss env dest
                        { oexpr = size_trunc_expr sp result_e bound;
                          oty = IR.TInt; oscale = leaf.wscale }
                        loc (fun e -> build_join e mods sp))
              in
              let joined =
                IR.EIf
                  ( (if rounded then size_fit_expr_rounded sp result_e bound
                     else size_fit_expr sp result_e bound),
                    fit_arm, ovf_arm, sp )
              in
              rebind_ss env mods joined cont sp
            end)
        | _ ->
            fallback loc
              (Printf.sprintf
                 "[CBL-86] %s ON SIZE ERROR target %s is not a WORKING-STORAGE leaf"
                 stmt_name name))
    | OpIdentifier name -> (
        match find_ws env.ctx name with
        | None ->
            fallback loc
              (Printf.sprintf
                 "[CBL-86] %s ON SIZE ERROR target %s is not a WORKING-STORAGE leaf"
                 stmt_name name)
        | Some leaf -> (
            let bound =
              size_bound_of_name env.ctx loc stmt_name name leaf.wscale
            in
            match vals_lookup env name with
            | None ->
                fallback loc
                  (Printf.sprintf "%s target %s has no current value"
                     stmt_name name)
            | Some (cur, cur_ty, cur_scale) ->
                let sv = operand_value env src loc in
                let se = as_int_value sv leaf.wscale loc in
                let bop = if op = `Add then IR.Add else IR.Sub in
                let cur =
                  dest_current_int cur cur_ty cur_scale leaf.wscale
                in
                let result_e =
                  if rounded then
                    rounded_result stmt_name name leaf.wscale cur
                      leaf.wscale sv
                  else IR.EBinop (bop, cur, se, sp)
                in
                let result_oval =
                  { oexpr = size_fit_store_expr sp result_e bound;
                    oty = IR.TInt; oscale = leaf.wscale }
                in
                let handler_stmts =
                  (match on_err with Some ss -> ss | None -> [])
                  @ (match not_on_err with Some ss -> ss | None -> [])
                in
                let mods = size_join_mods env [ upper name ] handler_stmts in
                let jty = join_ty_of env.ctx mods in
                let env_b =
                  { env with at_top = false; tail_ok = false; exit_ok = false }
                in
                let fit_arm =
                  with_arr_cache_saved env (fun () ->
                    assign_ss env dest result_oval loc (fun env' ->
                      match not_on_err with
                      | Some ss ->
                          handlers_ss
                            { env' with
                              at_top = false; tail_ok = false; exit_ok = false }
                            jty ss (fun e -> build_join e mods sp)
                      | None -> build_join env' mods sp))
                in
                let ovf_arm =
                  with_arr_cache_saved env (fun () ->
                    match on_err with
                    | Some ss ->
                        handlers_ss env_b jty ss
                          (fun e -> build_join e mods sp)
                    | None ->
                        (* NOT-only: truncated store, NOT body skipped. *)
                        assign_ss env dest
                          { oexpr = size_trunc_expr sp result_e bound;
                            oty = IR.TInt; oscale = leaf.wscale }
                          loc (fun e -> build_join e mods sp))
                in
                let joined =
                  IR.EIf
                    ( (if rounded then size_fit_expr_rounded sp result_e bound
                       else size_fit_expr sp result_e bound),
                      fit_arm, ovf_arm, sp )
                in
                rebind_ss env mods joined cont sp))
    | _ ->
        fallback loc
          (Printf.sprintf
             "[CBL-86] %s ON SIZE ERROR target is not a WORKING-STORAGE leaf" stmt_name)
  end else
  match dest with
  | OpIdentifier name -> (
      match find_ws env.ctx name with
      | Some leaf -> (
          match vals_lookup env name with
          | Some (cur, cur_ty, cur_scale) ->
              let cur =
                dest_current_int cur cur_ty cur_scale leaf.wscale
              in
              let sv = operand_value env src loc in
              let stmt_name = if op = `Add then "ADD" else "SUBTRACT" in
              assign_ss env dest
                (unsigned_abs_for_dest env.ctx dest sp
                   { oexpr =
                       (if rounded then
                          rounded_result stmt_name name leaf.wscale cur
                            leaf.wscale sv
                        else
                          let result =
                            if sv.oscale = 0 && leaf.wscale = 0 then
                              IR.EBinop (bop, cur, as_int_value sv leaf.wscale loc, sp)
                            else trunc_result stmt_name name leaf.wscale cur leaf.wscale sv
                          in
                          size_bare_store_expr sp env name leaf.wscale result);
                     oty = IR.TInt; oscale = leaf.wscale })
                loc cont
          | None -> fallback loc (Printf.sprintf "ADD/SUBTRACT target %s has no current value" name))
      | None -> (
          match find_alias env.ctx name with
          | Some (_, (_, _, alias_ty, asc, _, _))
            when IR.is_int_like alias_ty ->
              let cur_v = ident_value env name loc in
              let sv = operand_value env src loc in
              let bop = if op = `Add then IR.Add else IR.Sub in
              let stmt_name = if op = `Add then "ADD" else "SUBTRACT" in
              assign_ss env dest
                (unsigned_abs_for_dest env.ctx dest sp
                   { oexpr =
                       (if rounded then
                          rounded_result stmt_name name asc cur_v.oexpr asc sv
                        else
                          IR.EBinop
                            (bop, cur_v.oexpr, as_int_value sv asc loc, sp));
                     oty = IR.TInt; oscale = asc })
                loc cont
          | _ -> (
          (* An implicit local introduced by an earlier write carries
             its typed value in the environment; ADD/SUBTRACT updates
             it in place. Anything else keeps the refusal. *)
          match vals_lookup env name with
          | Some (cur, ty, sc) when IR.is_int_like ty ->
              let sv = operand_value env src loc in
              let stmt_name = if op = `Add then "ADD" else "SUBTRACT" in
              assign_ss env dest
                (unsigned_abs_for_dest env.ctx dest sp
                   { oexpr =
                       (if rounded then
                          rounded_result stmt_name name sc cur sc sv
                        else if sv.oscale <= sc then IR.EBinop (bop, cur, as_int_value sv sc loc, sp)
                        else trunc_result stmt_name name sc cur sc sv);
                     oty = IR.TInt; oscale = sc })
                loc cont
          | _ ->
              fallback loc
                (Printf.sprintf "ADD/SUBTRACT target %s is not a WORKING-STORAGE leaf" name))))
  | _ -> (
      let cur = operand_value env dest loc in
      if not (IR.is_int_like cur.oty) then
        fallback loc "ADD/SUBTRACT target is not an integer element"
      else
        let sv = operand_value env src loc in
        let bop = if op = `Add then IR.Add else IR.Sub in
        assign_ss env dest
          (unsigned_abs_for_dest env.ctx dest sp
          { oexpr =
              (if rounded then
                 (* Non-identifier element receivers carry no PIC
                    name here; round at the element's own scale. *)
                 let s = max cur.oscale sv.oscale in
                 let aligned =
                   IR.EBinop
                     ( bop, rescale_int cur.oexpr cur.oscale s sp,
                       as_int_value sv s loc, sp )
                 in
                 exact_round_expr sp aligned
                   (IR.EInt (pow10 s, sp)) cur.oscale 0 true false
               else
                 let raw =
                   IR.EBinop (bop, cur.oexpr, as_int_value sv cur.oscale loc, sp)
                 in
                 (match dest with
                  | OpArrayAccess (n, _) | OpQualifiedArray (n, _, _) ->
                      size_bare_store_expr sp env n cur.oscale raw
                  | _ -> raw));
            oty = IR.TInt; oscale = cur.oscale })
          loc cont)


(* Lane 37 (CBL-69..73, LENGTH OF widths): classification by the
   declaration an operand reads, mirroring the legacy CPS rules.
   Refusals raise [StringRule] so [lower_cps_exn] callers keep the
   typed (loc, code, message) triple. *)
let lane37_refuse (loc : Ast.loc) (code : string) (msg : string) : 'a =
  raise
    (Cabol_cps.Transform_error.Error
       (Cabol_cps.Transform_error.StringRule (loc, code, msg)))

let pic_is_alpha_str (pic : string) : bool =
  let up = upper pic in
  String.contains up 'X' || String.contains up 'A'

let pic_is_signed_str (pic : string) : bool = String.contains (upper pic) 'S'

let pic_is_numeric_str (pic : string) : bool =
  (* Edited numeric pictures (Z/*/$/-/+ floating) carry digit
     positions without any [9]; the former [contains '9'] test sent
     pure-Z/** LENGTH OF / STRING receivers down the list-count path
     and faulted. Canonical digit-position test, upper-cased. *)
  pic_has_digit_positions (upper pic) && not (pic_is_alpha_str pic)

(* Canonical PIC display width: delegate to the shared
   count-includes-symbol helper ([c(n)] is [n] copies of the single
   preceding symbol). The former local run*reps scan measured
   [99(3)] as 6. *)
let pic_display_length (pic : string) : int =
  Cabol_cps.Redefines_utils.pic_length pic

let lane37_display_name (op : operand) : string =
  match op with
  | OpIdentifier id -> id
  | OpQualified (f, r) -> f ^ " OF " ^ r
  | OpQualifiedMulti (f, rs) -> f ^ " OF " ^ String.concat " OF " rs
  | OpArrayAccess (id, _) -> id
  | OpQualifiedArray (f, r, _) -> f ^ " OF " ^ r
  | _ -> ""

let lane37_all_paths (ctx : ctx) :
    (data_description list * data_description) list =
  let acc = ref [] in
  let rec walk path (entries : data_entry node list) =
    List.iter
      (fun (e : data_entry node) ->
        match e.node with
        | DataDescription d ->
            let p = path @ [ d ] in
            acc := (p, d) :: !acc;
            walk p d.subordinates
        | ConditionName _ -> ())
      entries
  in
  List.iter (fun e -> walk [] [ e ]) ctx.prog.data.node.working_storage;
  List.iter
    (fun (_, _, entries) -> List.iter (fun e -> walk [] [ e ]) entries)
    ctx.prog.data.node.linkage_records;
  List.rev !acc

let lane37_desc_path (ctx : ctx) (op : operand) :
    (data_description list * data_description) option =
  let paths = lane37_all_paths ctx in
  let names_of (p : data_description list) = List.map (fun (d : data_description) -> d.name) p in
  match op with
  | OpIdentifier id ->
      List.find_opt (fun ((_, d) : data_description list * data_description) -> same_name d.name id) paths
  | OpQualified (f, r) ->
      List.find_opt
        (fun ((p, _) : data_description list * data_description) -> suffix_match [ r; f ] (names_of p))
        paths
  | OpQualifiedMulti (f, rs) ->
      List.find_opt
        (fun ((p, _) : data_description list * data_description) -> suffix_match (List.rev rs @ [ f ]) (names_of p))
        paths
  | OpArrayAccess (id, _) ->
      List.find_opt (fun ((_, d) : data_description list * data_description) -> same_name d.name id) paths
  | OpQualifiedArray (f, r, _) ->
      List.find_opt
        (fun ((p, _) : data_description list * data_description) -> suffix_match [ r; f ] (names_of p))
        paths
  | _ -> None

(* An unsubscripted reference to a subordinate of an OCCURS item
   denotes the whole column, not a scalar element: lane-37 byte
   positions (STRING/UNSTRING sources and delimiters) must not prove
   it a scalar numeric (no CBL-70/72 refusal, no digit formatting).
   Single-binding column reads already refuse CBL-62 in the pre-pass;
   exempt (multiply-bound) ones compile and fault at run time on the
   raw column read, exactly as base. Subscripted spellings select an
   element and stay scalar. *)
let lane37_column_operand (op : operand)
    (path : data_description list) : bool =
  match op with
  | OpArrayAccess _ | OpQualifiedArray _ -> false
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ ->
      let ancestors =
        match List.rev path with _ :: rest -> rest | [] -> []
      in
      List.exists
        (fun d -> d.occurs <> None || d.occurs_dynamic)
        ancestors
  | _ -> false

let lane37_is_group_desc (d : data_description) : bool =
  Linkage_role.groups d.subordinates <> []

(* A read whose storage is a REDEFINES window over alphanumeric
   storage keeps the byte behavior (no digits, no numeric
   refusals), exactly as the legacy alias/window rule. *)
let lane37_byte_backed (ctx : ctx) (op : operand)
    (path : data_description list) : bool =
  let alias_bytes name =
    match find_alias ctx name with
    | Some (_, (_, base_ty, _, _, _, _)) -> IR.is_bytes_like base_ty
    | None -> false
  in
  let base_is_alpha name =
    match find_desc_for_name ctx name with
    | Some bd -> (
        match bd.picture with
        | Some pic -> pic_is_alpha_str pic
        | None -> false)
    | None -> false
  in
  let leaf_name =
    match op with
    | OpIdentifier id -> Some id
    | OpArrayAccess (id, _) -> Some id
    | _ -> (match path with [] -> None | _ -> Some (List.hd (List.rev path)).name)
  in
  (match leaf_name with Some nm -> alias_bytes nm | None -> false)
  || List.exists
       (fun d ->
         match d.redefines with
         | Some base -> base_is_alpha base
         | None -> false)
       path

let lane37_kind_int (v : oval) : bool = IR.is_int_like v.oty

(* Whole-program byte-taint pre-pass (lane 37 round 6): a numeric
   item written from byte-capable storage (SET from an alphanumeric
   item, MOVE of a tainted item, COMPUTE of a tainted operand)
   keeps byte behavior at STRING/LENGTH reads. Computed once per
   program over every statement list; conservative and global. *)
let lane37_tainted_items (ctx : ctx) : string list =
  let desc_of name = find_desc_for_name ctx name in
  let op_name = function
    | OpIdentifier id -> Some id
    | OpQualified (f, _) -> Some f
    | OpQualifiedMulti (f, _) -> Some f
    | OpArrayAccess (id, _) -> Some id
    | OpQualifiedArray (f, _, _) -> Some f
    | _ -> None
  in
  (* SEARCH positions and MAP entries mask storage of the same spelling
     only while their respective bodies run. *)
  let is_bytes_source bindings tainted op =
    match op with
    | OpLiteral _ -> true
    | _ -> (
        match op_name op with
        | None -> false
        | Some nm when op = OpIdentifier nm && List.mem_assoc nm bindings ->
            List.assoc nm bindings
        | Some nm ->
            if List.exists (same_name nm) tainted ||
               (match lane37_desc_path ctx op with
                | Some (path, _) -> lane37_byte_backed ctx op path
                | None -> false) then true
            else (
              match (match lane37_desc_path ctx op with
                     | Some (_, d) -> Some d | None -> desc_of nm) with
              | None -> false
              | Some d -> (
                  match d.picture with
                  | None -> false
                  | Some pic -> pic_is_alpha_str pic)))
  in
  let dest_name = op_name in
  let rec writes_of_stmt bindings tainted st acc =
    let is_bytes_source = is_bytes_source bindings in
    let walk = writes_of_stmt bindings tainted in
    match st.node with
    | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
        if is_bytes_source tainted src.node then
          (match dest_name dest with
           | Some nm -> upper nm :: acc
           | None -> acc)
        else acc
    | MoveCorresponding (src, dst, _) ->
        List.fold_left (fun acc (name, dest, rel) ->
          let op = OpQualifiedMulti (name, rel @ [src]) in
          if is_bytes_source tainted op then upper dest :: acc else acc)
          acc (corr_pairs ctx.prog st.loc src dst)
    | SearchStmt (SearchBasic r) ->
        let bindings = match r.varying with
          | None -> bindings | Some v -> (v, false) :: bindings in
        let walk = writes_of_stmt bindings tainted in
        List.fold_left (fun a st -> walk st a) acc
          (r.at_end @ List.concat_map snd r.when_clauses)
    | SearchStmt (SearchAll r) ->
        List.fold_left (fun a st -> walk st a) acc
          (r.at_end @ snd r.when_clause)
    | SetStmt (SetIndex (nm, src)) ->
        if is_bytes_source tainted src then upper nm :: acc else acc
    | ComputeStmt r ->
        let rec has_tainted (ae : arithmetic_expr node) =
          match ae.node with
          | AEOperand o -> is_bytes_source tainted o
          | AEBinary (l, _, r) -> has_tainted l || has_tainted r
          | AELengthOf _ -> false
        in
        if has_tainted r.expr then upper r.dest :: acc else acc
    | IfStmt r ->
        let acc = List.fold_left (fun a st -> walk st a) acc r.then_stmts in
        (match r.else_stmts with
         | Some ss -> List.fold_left (fun a st -> walk st a) acc ss
         | None -> acc)
    | PerformStmt p -> (
        match p with
        | PerformVarying { varying; from; body; _ } ->
            let acc =
              if is_bytes_source tainted from.node then
                upper varying :: acc
              else acc
            in
            List.fold_left (fun a st -> walk st a) acc body
        | PerformVaryingMap r ->
            let bindings = match map_declaration ctx r.map_name with
              | Some m -> (r.key_var, m.key_type = MapBytestring) ::
                          (r.value_var, m.value_type = MapBytestring) :: bindings
              | None -> bindings in
            List.fold_left (fun a st -> writes_of_stmt bindings tainted st a) acc r.body
        | PerformUntil { body; _ }
        | PerformTimes { body; _ } ->
            List.fold_left (fun a st -> walk st a) acc body
        | PerformTestAfter inner -> walk { st with node = PerformStmt inner } acc
        | _ -> acc)
    | EvaluateStmt r ->
        let acc =
          List.fold_left
            (fun a (_, ss) -> List.fold_left (fun a2 st -> walk st a2) a ss)
            acc r.when_clauses
        in
        (match r.when_other with
         | Some ss -> List.fold_left (fun a st -> walk st a) acc ss
         | None -> acc)
    | _ -> acc
  in
  let all_stmts =
    entry_stmts ctx.prog.procedure.node.paragraphs
    @ List.concat_map (fun (p : paragraph node) ->
          if List.mem (upper p.node.name) ctx.performed then paragraph_stmts p else [])
        ctx.prog.procedure.node.paragraphs
  in
  let rec propagate cur =
    let next =
      List.fold_left (fun a st -> writes_of_stmt [] cur st a) cur all_stmts
      |> List.sort_uniq String.compare
    in
    if cur = next then cur else propagate next
  in
  propagate []

let lane37_is_tainted (ctx : ctx) (op : operand) : bool =
  if !(ctx.lane37_taint) = [] then ctx.lane37_taint := lane37_tainted_items ctx;
  match op with
  | OpIdentifier id | OpArrayAccess (id, _) ->
      List.exists (same_name id) !(ctx.lane37_taint)
  | OpQualified (f, _) | OpQualifiedMulti (f, _) | OpQualifiedArray (f, _, _) ->
      List.exists (same_name f) !(ctx.lane37_taint)
  | _ -> false

let bytes_operand_expr (env : env) (op : operand) (loc : Ast.loc)
    (what : string) : IR.expr =
  let sp = sp_of loc in
  let v =
    match op with
    | OpQualified (f, r) ->
        (match lane37_desc_path env.ctx op with
         | Some (path, _) when lane37_column_operand op path ->
             qualified_value ~column:true env f [ r ] loc
         | _ -> operand_value env op loc)
    | OpQualifiedMulti (f, rs) ->
        (match lane37_desc_path env.ctx op with
         | Some (path, _) when lane37_column_operand op path ->
             qualified_value ~column:true env f rs loc
         | _ -> operand_value env op loc)
    | _ -> operand_value env op loc
  in
  if IR.is_bytes_like v.oty then coerce_bytes_to sp v.oexpr v.oty IR.TBytes
  else if v.oty = IR.TOpaqueData then IR.EUnop (IR.UnBData, v.oexpr, sp)
  else if what = "STRING" || what = "UNSTRING" then
    (* A non-byte STRING/UNSTRING operand (SELECT-shadowed table,
       linkage/dynamic list, qualified column) encodes as Data and
       unBData faults at run time, as the legacy raw binding did;
       proven-integer operands keep their lane-37 refusal/digits
       paths above this helper. *)
    coerce_bytes_to sp v.oexpr v.oty IR.TBytes
  else fallback loc (Printf.sprintf "%s operand is not a byte value" what)

let lane37_digits_expr (env : env) (v : oval) (width : int) (loc : Ast.loc) :
    IR.expr =
  env.ctx.digit_fmt_used := true;
  let sp = sp_of loc in
  IR.ECall
    ( "cb_format_digits",
      [ as_int_value v 0 loc; IR.EInt (Z.of_int width, sp) ],
      sp )

let lane37_tainted_bytes_expr (v : oval) (width : int) (loc : Ast.loc) :
    IR.expr =
  let sp = sp_of loc in
  (* Bytes carried through numeric storage can exceed the receiving
     PIC width. Choose the larger of that width and the byte length. *)
  let value = as_int_value v 0 loc in
  let len = IR.EIf (IR.EBinop (IR.Lt, value,
            IR.EInt (Z.shift_left Z.one (8 * width), sp), sp),
            IR.EInt (Z.of_int width, sp), IR.EInt (Z.zero, sp), sp) in
  IR.ETernop (IR.IntegerToByteString, IR.EBool (true, sp), len, value, sp)

let lane37_scalar_desc (d : data_description) : bool =
  (not (lane37_is_group_desc d))
  && d.occurs = None && (not d.occurs_dynamic)
  && d.map_of = None && (not d.optional_item)

let lane37_op_scalar_desc (op : operand) (d : data_description) : bool =
  match op with
  | OpArrayAccess _ | OpQualifiedArray _ ->
      (not (lane37_is_group_desc d))
      && (not d.occurs_dynamic) && d.map_of = None && (not d.optional_item)
  | _ -> lane37_scalar_desc d

let lane37_backed_bytes_expr (env : env) (op : operand) (loc : Ast.loc)
    (what : string) (path : data_description list) : IR.expr =
  let leaf_name =
    match op with
    | OpIdentifier id -> id
    | OpArrayAccess (id, _) -> id
    | OpQualified (f, _) | OpQualifiedMulti (f, _) | OpQualifiedArray (f, _, _)
      -> f
    | _ -> ""
  in
  match find_alias env.ctx leaf_name with
  | Some (_, (idx, base_ty, _, _, _, _)) when IR.is_bytes_like base_ty ->
      bytes_operand_expr env
        (OpIdentifier (List.nth env.ctx.ws idx).wname)
        loc what
  | _ -> (
      match List.find_map (fun d -> d.redefines) path with
      | Some base -> bytes_operand_expr env (OpIdentifier base) loc what
      | None -> bytes_operand_expr env op loc what)

let lane37_bytes_expr (env : env) (op : operand) (loc : Ast.loc)
    (what : string) : IR.expr =
  match lane37_desc_path env.ctx op with
  | Some (path, _) when lane37_byte_backed env.ctx op path ->
      (match op with
       | (OpQualified _ | OpQualifiedMulti _) when List.exists (fun d -> d.redefines <> None && d.subordinates <> []) path ->
           bytes_operand_expr env op loc what
       | _ -> lane37_backed_bytes_expr env op loc what path)
  | Some (path, d)
    when lane37_op_scalar_desc op d
         && not (lane37_column_operand op path)
         && lane37_is_tainted env.ctx op -> (
      match d.picture with
      | Some pic when pic_is_numeric_str pic ->
          let v = operand_value env op loc in
          if IR.is_int_like v.oty then
            lane37_tainted_bytes_expr v (pic_display_length pic) loc
          else bytes_operand_expr env op loc what
      | _ -> bytes_operand_expr env op loc what)
  | _ -> bytes_operand_expr env op loc what

(* INSPECT accepts byte storage, including byte-backed REDEFINES,
   but a proven BINARY or DATA integer is not character data. *)
let inspect_operand env at role op =
  match lane37_desc_path env.ctx op with
  | Some (path, d) when lane37_op_scalar_desc op d
                        && not (lane37_byte_backed env.ctx op path)
                        && not (lane37_is_tainted env.ctx op) ->
      (match d.usage, d.picture with
       | Some (Binary | Data as usage), Some pic when pic_is_numeric_str pic ->
           let name = lane37_display_name op in
           let kind = if usage = Binary then "BINARY" else "DATA" in
           lane37_refuse at "CBL-79"
             (Printf.sprintf
                "INSPECT %s %s is a USAGE %s integer (PIC %s); it holds an integer, not character data; use a DISPLAY item."
                role name kind pic)
       | _ -> ())
  | _ -> ()

let inspect_target env s target loc =
  let at =
    match List.find_opt (fun (st, _) -> st == s) env.ctx.prog.write_span_stmts with
    | Some (_, first :: _) -> first
    | _ -> loc
  in
  inspect_operand env at "target" (OpIdentifier target)

let string_source_expr (env : env) (op : operand) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  match op with
  | OpInteger n ->
      IR.EBytes (Bytes.of_string (string_of_int (abs n)), sp)
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
  | OpQualifiedArray _ -> (
      match lane37_desc_path env.ctx op with
      | Some (path, d)
        when lane37_op_scalar_desc op d
             && not (lane37_column_operand op path) -> (
          let name = lane37_display_name op in
          let backed = lane37_byte_backed env.ctx op path in
          match d.picture with
          | Some pic when pic_is_alpha_str pic ->
              bytes_operand_expr env op loc "STRING"
          | Some pic when pic_is_numeric_str pic ->
              if d.usage = Some Data && d.value = None
                 && Option.is_some (find_ws env.ctx d.name)
                 && (operand_value env op loc).oty = IR.TOpaqueData then
                (* Without a numeric initializer the storage cell starts
                   at the empty byte string. Check dynamic writes at use. *)
                bytes_operand_expr env op loc "STRING"
              else if backed then lane37_bytes_expr env op loc "STRING"
              else if pic_is_signed_str pic then
                if lane37_is_tainted env.ctx op then
                  lane37_bytes_expr env op loc "STRING"
                else
                  lane37_refuse loc "CBL-69"
                    (Printf.sprintf
                       "STRING source %s is signed (PIC %s); use an \
                        unsigned PIC 9 or alphanumeric item."
                       name pic)
              else if lane37_is_tainted env.ctx op then begin
                let v = operand_value env op loc in
                if IR.is_int_like v.oty then
                  lane37_tainted_bytes_expr v (pic_display_length pic) loc
                else bytes_operand_expr env op loc "STRING"
              end else (
                match d.usage with
                | Some Binary ->
                    lane37_refuse loc "CBL-79"
                      (Printf.sprintf
                         "STRING source %s is a USAGE BINARY integer \
                          (PIC %s); it holds an integer, not character \
                          data; use a DISPLAY item."
                         name pic)
                | Some Data ->
                    lane37_refuse loc "CBL-79"
                      (Printf.sprintf
                         "STRING source %s is a USAGE DATA integer \
                          (PIC %s); it holds an integer, not character \
                          data; use a DISPLAY item."
                         name pic)
                | _ -> (
                    let v = operand_value env op loc in
                    if lane37_kind_int v then
                      lane37_digits_expr env v (pic_display_length pic) loc
                    else bytes_operand_expr env op loc "STRING"))
          | Some _ -> bytes_operand_expr env op loc "STRING"
          | None ->
              (* PIC-less integer-proven WS scalar: CBL-73. *)
              let v = operand_value env op loc in
              let holds_int =
                lane37_kind_int v
                || (match d.value with
                    | Some (OpInteger _ | OpDecimal _) -> true
                    | _ -> false)
              in
              if holds_int && (not backed) then
                lane37_refuse loc "CBL-73"
                  (Printf.sprintf
                     "STRING source %s has no PIC; declare PIC 9(n) to \
                      give its digit width."
                     name)
              else bytes_operand_expr env op loc "STRING")
      | _ -> bytes_operand_expr env op loc "STRING")
  | _ -> bytes_operand_expr env op loc "STRING"

(* Only an unaliased fixed WS cell proves its numeric kind for the
   CBL-70/72 checks. LINKAGE, SELECT and overlays are dynamic here. *)
let proven_character_operand ctx op path d =
  lane37_op_scalar_desc op d
  && not (lane37_column_operand op path)
  && (match op with
  | OpArrayAccess (name, _) | OpQualifiedArray (name, _, _) ->
      let names = List.map (fun (x : data_description) -> x.name) path in
      let ws = ctx.prog.data.node.working_storage in
      let rec alias entries =
        List.exists (fun e -> match e.node with
          | ConditionName _ -> false
          | DataDescription a ->
              Option.fold ~none:false ~some:(fun target ->
                List.exists (same_name target) names) a.redefines ||
              alias a.subordinates) entries
      in
      Option.is_some (find_ws ctx name)
      && select_literal ctx name = None
      && not (List.exists (fun a -> a.redefines <> None) path || alias ws)
  | _ -> true)

let lane37_delim_refuse_check (env : env) (what : string) (op : operand)
    (loc : Ast.loc) : unit =
  match op with
  | OpInteger n ->
      lane37_refuse loc "CBL-70"
        (Printf.sprintf
           "%s delimiter must be alphanumeric: it is the numeric \
            literal %d."
           what n)
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
  | OpQualifiedArray _ -> (
      match lane37_desc_path env.ctx op with
      | Some (path, d) when proven_character_operand env.ctx op path d ->
          if lane37_byte_backed env.ctx op path then ()
          else
            let name = lane37_display_name op in
            (match d.picture with
             | Some pic when pic_is_numeric_str pic ->
                 let v = operand_value env op loc in
                 if lane37_kind_int v && not (lane37_is_tainted env.ctx op)
                 then
                   lane37_refuse loc "CBL-70"
                     (Printf.sprintf
                        "%s delimiter must be alphanumeric: %s is \
                         declared as PIC %s."
                        what name pic)
             | None ->
                 let v = operand_value env op loc in
                 if lane37_kind_int v then
                   lane37_refuse loc "CBL-70"
                     (Printf.sprintf
                        "%s delimiter must be alphanumeric: %s holds \
                         an integer value, not bytes."
                        what name)
             | _ -> ())
      | _ -> ())
  | _ -> ()

let unstring_source_check (env : env) (op : operand) (loc : Ast.loc) : unit =
  match op with
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
  | OpQualifiedArray _ -> (
      match lane37_desc_path env.ctx op with
      | Some (path, d) when proven_character_operand env.ctx op path d ->
          if lane37_byte_backed env.ctx op path then ()
          else
            (match d.picture with
             | Some pic when pic_is_numeric_str pic ->
                 let v = operand_value env op loc in
                 if lane37_kind_int v && not (lane37_is_tainted env.ctx op)
                 then
                   lane37_refuse loc "CBL-72"
                     (Printf.sprintf
                        "UNSTRING source %s is numeric (PIC %s); use \
                         an alphanumeric item."
                        (lane37_display_name op) pic)
             | _ -> ())
      | _ -> ())
  | _ -> ()

let unstring_source_expr (env : env) (op : operand) (loc : Ast.loc) :
    IR.expr =
  lane37_bytes_expr env op loc "UNSTRING"

(* Base-behavior LENGTH OF for aliases/tables/tainted scalars: the
   list-count term over the value encoded as Data, so it faults at
   run time (as the legacy term did) instead of failing CIR
   validation on a scalar-typed operand. *)
let length_list_count_expr (v : oval) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  if IR.is_int_like v.oty then
    IR.EListLen (IR.EUnop (IR.IData, as_int_value v 0 loc, sp), sp)
  else if IR.is_bytes_like v.oty then
    IR.EListLen (IR.EUnop (IR.BData, v.oexpr, sp), sp)
  else IR.EListLen (v.oexpr, sp)

let ledger_count (t : Linkage_role.ledger_table) =
  let sp = sp_of t.at in
  let raw, _ = txinfo_accessor sp t.field t.at in
  IR.EListLen ((if t.is_map then IR.EMapKeys (raw, sp) else raw), sp)

let length_of_expr (env : env) (id : string) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  let op = OpIdentifier id in
  match List.find_opt (fun (t : Linkage_role.ledger_table) ->
          same_name t.item.name id && find_ws env.ctx id = None)
          (Linkage_role.ledger_tables env.ctx.prog) with
  | Some t -> ledger_count t
  | None ->
  match lane37_desc_path env.ctx op with
  | Some (path, d) -> (
      if lane37_is_group_desc d && d.occurs = None && not d.occurs_dynamic
      then begin
        let members =
          List.map (fun (m : data_description) -> m.name)
            (Linkage_role.groups d.subordinates)
        in
        let shown =
          let rec take n acc = function
            | [] -> List.rev acc
            | _ when n <= 0 -> List.rev acc
            | x :: xs -> take (n - 1) (x :: acc) xs
          in
          take 3 [] members
        in
        let hint =
          match shown with
          | [] -> "use LENGTH OF its members"
          | _ ->
              let listed = "use LENGTH OF " ^ String.concat ", " shown in
              if List.length members > List.length shown then listed ^ ", ..."
              else listed
        in
        lane37_refuse loc "CBL-71"
          (Printf.sprintf
             "LENGTH OF a group item is not defined in CABOL (members \
              are separate values); %s."
             hint)
      end else if lane37_is_group_desc d then (
        match d.occurs with
        | Some (n, _) -> IR.EInt (Z.of_int n, sp)
        | None ->
            let v = ident_value env id loc in
            IR.EListLen (v.oexpr, sp))
      else if
        d.occurs <> None || d.occurs_dynamic || d.map_of <> None
        || d.redefines <> None
        || List.exists (fun (a : data_description) -> a.redefines <> None) path
        || lane37_byte_backed env.ctx op path
      then
        (match find_alias env.ctx id with
         | Some (_, (widx, IR.TList _, _, _, _, _))
           when widx >= 0 && widx < List.length env.ctx.ws
                && (List.nth env.ctx.ws widx).woccurs <> None ->
             (* Alias of one column of a fixed OCCURS group: LENGTH
                OF the alias is the column length, as for an alias
                of the OCCURS item itself. *)
             let base_leaf = List.nth env.ctx.ws widx in
             let v = ident_value env base_leaf.wname loc in
             IR.EListLen (v.oexpr, sp)
         | _ ->
             let v = ident_value env id loc in
             length_list_count_expr v loc)
      else if lane37_scalar_desc d then (
        match d.picture with
        | Some pic when pic_is_numeric_str pic ->
            let v = ident_value env id loc in
            if lane37_kind_int v && not (lane37_is_tainted env.ctx op) then
              IR.EInt (Z.of_int (pic_display_length pic), sp)
            else length_list_count_expr v loc
        | Some pic when pic_is_alpha_str pic ->
            let v = ident_value env id loc in
            if IR.is_bytes_like v.oty then IR.EUnop (IR.ByteLength, v.oexpr, sp)
            else
              IR.EUnop
                (IR.ByteLength, bytes_operand_expr env op loc "LENGTH OF", sp)
        | _ ->
            let v = ident_value env id loc in
            length_list_count_expr v loc)
      else
        let v = ident_value env id loc in
        IR.EListLen (v.oexpr, sp))
  | None ->
      let v = ident_value env id loc in
      IR.EListLen (v.oexpr, sp)

let cb_format_digits_fn (sp0 : IR.span) : IR.fn_decl =
  let state_ty =
    IR.TRecord
      { name = "CBFMT"; constr_tag = 0; arity = IR.Exact_arity;
        fields = [ ("acc", IR.TBytes); ("place", IR.TInt) ] }
  in
  let accv = "cbf_acc" and idxv = "cbf_i" in
  let state_e = IR.EVar (accv, sp0) in
  let bytes_e = IR.EProject (state_e, 0, sp0) in
  let place_e = IR.EProject (state_e, 1, sp0) in
  let v_e = IR.EVar ("cbf_v", sp0) in
  let abs_e =
    IR.EIf
      ( IR.EBinop (IR.Lt, v_e, IR.EInt (Z.zero, sp0), sp0),
        IR.EBinop (IR.Sub, IR.EInt (Z.zero, sp0), v_e, sp0),
        v_e, sp0 )
  in
  let digit_e =
    IR.EBinop
      ( IR.Add,
        IR.EBinop
          ( IR.Mod,
            IR.EBinop (IR.Div, abs_e, place_e, sp0),
            IR.EInt (Z.of_int 10, sp0), sp0 ),
        IR.EInt (Z.of_int (Char.code '0'), sp0), sp0 )
  in
  let body =
    IR.EForRange
      ({ IR.for_lo = IR.EInt (Z.zero, sp0);
         IR.for_hi = IR.EVar ("cbf_w", sp0);
         IR.for_bound = IR.max_for_range_bound;
         IR.for_acc_ty = state_ty;
         IR.for_acc_init =
           IR.EMakeRecord
             ( state_ty,
               [ IR.EBytes (Bytes.empty, sp0); IR.EInt (Z.one, sp0) ],
               sp0 );
         IR.for_acc = accv;
         IR.for_index = idxv;
         IR.for_stop = None;
         IR.for_body =
           IR.EMakeRecord
             ( state_ty,
               [ IR.EBinop (IR.ConsByte, digit_e, bytes_e, sp0);
                 IR.EBinop (IR.Mul, place_e, IR.EInt (Z.of_int 10, sp0), sp0) ],
               sp0 ) }, sp0)
  in
  { IR.fn_name = "cb_format_digits";
    IR.fn_params = [ ("cbf_v", IR.TInt); ("cbf_w", IR.TInt) ];
    IR.fn_return = IR.TBytes;
    IR.fn_body =
      IR.ELet
        ("cbf_state", state_ty, body,
         IR.EProject (IR.EVar ("cbf_state", sp0), 0, sp0), sp0);
    IR.fn_span = sp0 }

(* The scalar view of a subordinate in a fixed OCCURS group is
   its first cell, just as for a qualified reference. Whole-table
   operators continue to receive the column from operand_value. *)
let scalar_operand env op loc =
  let v = operand_value env op loc in
  match op, v.oty with
  | OpIdentifier name, IR.TList ty ->
      (match find_ws env.ctx name with
       | Some {woccurs = Some _; wpath; _}
          when wpath <> [] || Option.is_some (select_literal env.ctx name) ->
           { oexpr = head_list_value (sp_of loc) v.oexpr ty
               "CBL-CIR: empty OCCURS column"; oty = ty; oscale = v.oscale }
       | _ -> v)
  | _ -> v

let rec arith_value (env : env) (ae : arithmetic_expr node) : oval =
  let loc = ae.loc in
  let sp = sp_of loc in
  match ae.node with
  | AEOperand op ->
      let v = scalar_operand env op loc in
      if IR.is_int_like v.oty then v
      else if v.oty = IR.TBool then
        { oexpr = convert_value IR.TInt 0 v loc; oty = IR.TInt; oscale = 0 }
      else if v.oty = IR.TBytes then
        (* A bytes-typed local binder (MAP key/value) in arithmetic
           keeps the legacy fault: the integer builtin meets a
           bytestring term. Declared storage and literals keep the
           numeric-string conversion. *)
        (match op with
        | OpIdentifier nm
          when find_ws env.ctx nm = None && find_alias env.ctx nm = None
               && vals_lookup env nm <> None ->
            { oexpr = IR.EUnop (IR.UnIData, IR.EUnop (IR.BData, v.oexpr, sp), sp);
              oty = IR.TInt; oscale = 0 }
        | _ -> { oexpr = as_int_value v 0 loc; oty = IR.TInt; oscale = 0 })
      else if v.oty = IR.TOpaqueData then
        (* Unproven (Unknown-kind) operand: unwrap as integer at run
           time, faulting there on non-integer Data exactly as the
           legacy dispatch did, instead of refusing the compile. *)
        { oexpr = IR.EUnop (IR.UnIData, v.oexpr, sp); oty = IR.TInt; oscale = 0 }
      else
        (* A whole-table column, record or SELECT-bound term in an
           arithmetic position: encode to Data and unwrap [unIData] so
           the program compiles and faults at run time on the
           non-integer Data, as the legacy dispatch did. *)
        { oexpr =
            IR.EUnop (IR.UnIData, encode_data v.oexpr v.oty sp, sp);
          oty = IR.TInt; oscale = 0 }
  | AEBinary (l, op, r) ->
      let lv = arith_value env l in
      let rv = arith_value env r in
      (match op with
       | Add | Subtract ->
           let s = max lv.oscale rv.oscale in
           let le = rescale_int lv.oexpr lv.oscale s sp in
           let re = rescale_int rv.oexpr rv.oscale s sp in
           let bop = if op = Add then IR.Add else IR.Sub in
           { oexpr = IR.EBinop (bop, le, re, sp); oty = IR.TInt; oscale = s }
       | Multiply ->
           { oexpr = IR.EBinop (IR.Mul, lv.oexpr, rv.oexpr, sp); oty = IR.TInt;
             oscale = lv.oscale + rv.oscale }
       | Divide ->
           (* quotient at scale lv.oscale: (lv * 10^rv.scale) / rv,
              truncated toward zero *)
           let num =
             if rv.oscale = 0 then lv.oexpr
             else IR.EBinop (IR.Mul, lv.oexpr, IR.EInt (pow10 rv.oscale, sp), sp)
           in
           { oexpr = trunc_div_expr sp num rv.oexpr; oty = IR.TInt;
             oscale = lv.oscale })
  | AELengthOf id ->
      { oexpr = length_of_expr env id loc; oty = IR.TInt; oscale = 0 }

(* Exact rational intermediate for a COMPUTE expression (legacy
   lane86_exact): [(num, den, den_is_one)] for the real value
   [num / den] with [den > 0] by construction (division normalises
   the divisor sign; a zero divisor leaves [den = 0], which the
   rounding division faults on bare statements and the ON SIZE
   ERROR guard routes to the handler). Computed once and rounded
   once at each receiver — no per-operation truncation. The
   [den_is_one] flag keeps all-integer chains free of constant
   denominator multiplies (and of exponential den duplication). *)
let rec arith_exact (env : env) (ae : arithmetic_expr node) :
    IR.expr * IR.expr * bool =
  let loc = ae.loc in
  let sp = sp_of loc in
  let one = IR.EInt (Z.one, sp) in
  match ae.node with
  | AEOperand op ->
      let v = scalar_operand env op loc in
      if IR.is_int_like v.oty then
        ( v.oexpr,
          (if v.oscale = 0 then one else IR.EInt (pow10 v.oscale, sp)),
          v.oscale = 0 )
      else if v.oty = IR.TBool then
        (convert_value IR.TInt 0 v loc, one, true)
      else if v.oty = IR.TBytes then
        (as_int_value v 0 loc, one, true)
      else if v.oty = IR.TOpaqueData then
        (IR.EUnop (IR.UnIData, v.oexpr, sp), one, true)
      else
        ( IR.EUnop (IR.UnIData, encode_data v.oexpr v.oty sp, sp),
          one, true )
  | AELengthOf id -> (length_of_expr env id loc, one, true)
  | AEBinary (l, op, r) ->
      let ln, ld, l1 = arith_exact env l in
      let rn, rd, r1 = arith_exact env r in
      let den_mul () =
        if l1 && r1 then (one, true)
        else if l1 then (rd, false)
        else if r1 then (ld, false)
        else (IR.EBinop (IR.Mul, ld, rd, sp), false)
      in
      (match op with
       | Add | Subtract ->
           let bop = if op = Add then IR.Add else IR.Sub in
           let lt = if r1 then ln else IR.EBinop (IR.Mul, ln, rd, sp) in
           let rt = if l1 then rn else IR.EBinop (IR.Mul, rn, ld, sp) in
           let den, d1 = den_mul () in
           (IR.EBinop (bop, lt, rt, sp), den, d1)
       | Multiply ->
           let den, d1 = den_mul () in
           (IR.EBinop (IR.Mul, ln, rn, sp), den, d1)
       | Divide ->
           let num = if r1 then ln else IR.EBinop (IR.Mul, ln, rd, sp) in
           let den_raw =
             if l1 then rn else IR.EBinop (IR.Mul, ld, rn, sp)
           in
           let neg_den = IR.EBinop (IR.Lt, den_raw, IR.EInt (Z.zero, sp), sp) in
           let den =
             IR.EIf
               ( neg_den,
                 IR.EBinop (IR.Sub, IR.EInt (Z.zero, sp), den_raw, sp),
                 den_raw, sp )
           in
           let num' =
             IR.EIf
               ( neg_den,
                 IR.EBinop (IR.Sub, IR.EInt (Z.zero, sp), num, sp),
                 num, sp )
           in
           (num', den, false))

let cmp_op (op : comparison_op) : IR.binop =
  match op with
  | Equal -> IR.Eq | NotEqual -> IR.Neq | LessThan -> IR.Lt
  | NotLessThan -> IR.Gte | GreaterThan -> IR.Gt | NotGreaterThan -> IR.Lte

(* IS [NOT] OMITTED (CBL-33 boundary (a)): the optional-datum presence
   probe, mirroring the legacy CPS checker
   [Transform_expr.transform_omitted_probe] exactly. Malformed shapes
   raise the legacy [Transform_error] classes — located at the IF for a
   declared-but-wrong shape, [UndefinedCondition] when the name
   resolves to no LINKAGE field — and the CLI integration catches them.
   A target declaring its own 88-level condition named OMITTED never
   reaches here (see [cond_name_value]). *)

let omitted_probe_expr (sp : IR.span) (e : IR.expr) (ty : IR.ty) : IR.expr =
  match ty with
  | IR.TOption { some_tag; none_tag; elem } ->
      let v = fresh "omit_present" in
      IR.EMatchVariant
        ( e,
          [ { IR.arm_tag = some_tag;
              IR.binders = [ (v, elem) ];
              IR.arm_body = IR.EBool (false, sp) };
            { IR.arm_tag = none_tag;
              IR.binders = [];
              IR.arm_body = IR.EBool (true, sp) } ],
          sp )
  | _ ->
      (* A plain DATA field: the legacy probe reads its Constr tag
         (Nothing-like tag 1 answers omitted). *)
      IR.EBinop
        ( IR.Eq,
          IR.EUnop (IR.UnConstrTag, encode_data e ty sp, sp),
          IR.EInt (Z.one, sp),
          sp )

(* Project [rel] from [e] answering the target's presence. An absent
   optional ancestor rejects, matching the legacy probe: its
   identifier read observes the preamble-bound field, which a Nothing
   ancestor never binds (the root datum itself is the exception — its
   omitted-flag is bound either way, see [omitted_probe]). *)
let rec omitted_project (sp : IR.span) (loc : Ast.loc) (e : IR.expr)
    (ty : IR.ty) (rel : string list) : IR.expr =
  match rel with
  | [] -> omitted_probe_expr sp e ty
  | seg :: rest -> (
      match ty with
      | IR.TOption { some_tag; none_tag; elem } ->
          (* Unwrapping a Maybe never consumes a path segment: the
             segment still has to be projected from the payload. *)
          let v = fresh "omit_inner" in
          IR.EMatchVariant
            ( e,
              [ { IR.arm_tag = some_tag;
                  IR.binders = [ (v, elem) ];
                  IR.arm_body =
                    omitted_project sp loc (IR.EVar (v, sp)) elem rel };
                { IR.arm_tag = none_tag;
                  IR.binders = [];
                  IR.arm_body =
                    IR.EReject
                      (IR.TBool, "CBL-CIR: absent optional datum field", sp) } ],
              sp )
      | IR.TRecord { name; fields; _ } ->
          let rec find i = function
            | [] ->
                fallback loc
                  (Printf.sprintf
                     "IS OMITTED field %s not in record type %s (fields: %s)"
                     seg name
                     (String.concat ", " (List.map fst fields)))
            | (n, t) :: tl ->
                if same_name n seg then (i, t) else find (i + 1) tl
          in
          let idx, fty = find 0 fields in
          omitted_project sp loc (IR.EProject (e, idx, sp)) fty rest
      | _ ->
          fallback loc
            (Printf.sprintf "IS OMITTED field %s projected from non-record" seg))

let omitted_probe (env : env) (field : string) (loc : Ast.loc) : IR.expr =
  let ctx = env.ctx in
  let sp = sp_of loc in
  let refuse msg =
    Cabol_cps.Transform_error.raise_located (Some loc) msg
  in
  let undefined () =
    Cabol_cps.Transform_error.raise
      (Cabol_cps.Transform_error.UndefinedCondition (field, "OMITTED"))
  in
  let is_piece nm =
    match nm with Some n -> same_name n field | None -> false
  in
  if is_piece ctx.pieces.txinfo then
    refuse
      (Printf.sprintf
         "IS [NOT] OMITTED tests the optional presence of a datum \
          field; '%s' is the script context's tx-info argument, \
          which is always present and carries no optional wrapper"
         field)
  else if is_piece ctx.pieces.redeemer then
    refuse
      (Printf.sprintf
         "IS [NOT] OMITTED tests the optional presence of a datum \
          field; '%s' is the script context's redeemer argument, \
          which is always present and carries no optional wrapper"
         field)
  else if is_piece ctx.pieces.datum then
    if optional_datum ctx then
      (* The Maybe wrapper itself: Just answers not-omitted whatever
         the payload's own tag, Nothing answers omitted. *)
      omitted_probe_expr sp (bound_payload env sp) (purpose_payload_ty ctx)
    else
      (* A required payload is preamble-enforced present: constant
         NOT-omitted, as in the legacy lowering. *)
      IR.EBool (false, sp)
  else if
    is_piece ctx.pieces.context
    || is_piece ctx.pieces.script_info
    || List.exists
         (fun (rn, _, _) -> same_name rn field)
         ctx.prog.data.node.linkage_records
  then
    refuse
      (Printf.sprintf
         "IS [NOT] OMITTED tests the optional presence of a datum \
          field; '%s' is the script-argument record %s itself and \
          is always present"
         field
         (Option.value ~default:field ctx.pieces.context))
  else
    match
      List.filter
        (fun (p, _, _) -> same_name (List.hd (List.rev p)) field)
        (linkage_paths ctx)
    with
    | [] -> undefined ()
    | (path, (desc : data_description), _) :: _ ->
        if desc.occurs <> None then
          refuse
            (Printf.sprintf
               "IS [NOT] OMITTED requires a plain optional datum \
                field; '%s' is declared OCCURS (a list, not an \
                optional datum)"
               field)
        else if desc.map_of <> None then
          refuse
            (Printf.sprintf
               "IS [NOT] OMITTED requires a plain optional datum \
                field; '%s' is declared MAP-OF (a map, not an \
                optional datum)"
               field)
        else if desc.usage <> Some Data then
          refuse
            (Printf.sprintf
               "IS [NOT] OMITTED requires a USAGE DATA (optional \
                datum) field; '%s' declares a different usage"
               field)
        else (
          match seg_index path ctx.pieces.datum with
          | Some i ->
              let rel = drop_n (i + 1) path in
              if optional_datum ctx then
                omitted_project sp loc (bound_payload env sp)
                  (purpose_payload_ty ctx) rel
              else
                let unwrapped =
                  match env.datum_rec with
                  | Some r -> IR.EVar (r, sp)
                  | None -> bound_payload env sp
                in
                let base =
                  logical_payload sp ctx.datum_shape_ty ctx.datum_ty unwrapped
                in
                omitted_project sp loc base ctx.datum_ty rel
          | None ->
              let v = ident_value env field loc in
              omitted_probe_expr sp v.oexpr v.oty)

let locate_undefined loc f =
  let module E = Cabol_cps.Transform_error in
  try f () with
  | E.Error (E.UndefinedCondition _ as error) ->
      E.raise_located (Some loc) (E.to_string error)

let rec cond_value (env : env) (c : condition node) : IR.expr =
  let loc = c.loc in
  let sp = sp_of loc in
  match c.node with
  | CondTrue -> IR.EBool (true, sp)
  | CondFalse -> IR.EBool (false, sp)
  | CondNot c1 -> IR.EUnop (IR.Not, cond_value env c1, sp)
  | CondAnd (a, b) -> IR.EBinop (IR.And, cond_value env a, cond_value env b, sp)
  | CondOr (a, b) -> IR.EBinop (IR.Or, cond_value env a, cond_value env b, sp)
  | CondCompare (l, op, r) ->
      locate_undefined loc (fun () -> cond_compare env l op r loc)
  | CondIdentifier (cn, field) -> cond_name_value env field None cn loc
  | CondQualified (cn, field, record) -> cond_name_value env field (Some record) cn loc
  | CondContains (list_id, item_id) ->
      mem_value env (ident_value env list_id loc) (ident_value env item_id loc) loc
  | CondContainsOp (list_id, item_op) ->
      mem_value env (ident_value env list_id loc) (operand_value env item_op loc) loc
  | CondIn (item_op, array_id) ->
      mem_value env (ident_value env array_id loc) (operand_value env item_op loc) loc

and cond_compare (env : env) (l : arithmetic_expr node) (op : comparison_op)
    (r : arithmetic_expr node) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  let bytes_side (ae : arithmetic_expr node) =
    match ae.node with
    | AEOperand o ->
        let v = scalar_operand env o ae.loc in
        if IR.is_bytes_like v.oty then Some v else None
    | _ -> None
  in
  let bool_side (ae : arithmetic_expr node) =
    match ae.node with
    | AEOperand o ->
        let v = scalar_operand env o ae.loc in
        if v.oty = IR.TBool then Some v else None
    | _ -> None
  in
  let data_side (ae : arithmetic_expr node) =
    match ae.node with
    | AEOperand o ->
        let v = scalar_operand env o ae.loc in
        if IR.is_data_ty v.oty then Some v else None
    | _ -> None
  in
  match bool_side l, bool_side r with
  | Some lv, Some rv -> (
      match op with
      | Equal -> IR.EBinop (IR.Eq, lv.oexpr, rv.oexpr, sp)
      | NotEqual -> IR.EBinop (IR.Neq, lv.oexpr, rv.oexpr, sp)
      | _ -> fallback loc "boolean function compared with a non-equality operator")
  | _, _ -> (
  match bytes_side l, bytes_side r with
  | Some lv, Some rv -> IR.EBinop (cmp_op op, lv.oexpr, rv.oexpr, sp)
  | _, _ -> (
  match data_side l, data_side r with
  | Some lv, Some rv when op = Equal || op = NotEqual ->
      IR.EBinop (cmp_op op, data_of_oval lv sp, data_of_oval rv sp, sp)
  | Some ({ oty = IR.TList _; _ } as col), _
  | _, Some ({ oty = IR.TList _; _ } as col)
    when op = Equal || op = NotEqual ->
      let other = match data_side l with Some _ -> r | None -> l in
      let scalar = arith_value env other in
      IR.EBinop (cmp_op op, data_of_oval col sp, data_of_oval scalar sp, sp)
  | _ -> (
  match bytes_side l, data_side r with
  | Some lv, Some rv -> (
      match op with
      | Equal ->
          IR.EBinop
            (IR.Eq, encode_data lv.oexpr lv.oty sp,
             encode_data rv.oexpr rv.oty sp, sp)
      | NotEqual ->
          IR.EBinop
            (IR.Neq, encode_data lv.oexpr lv.oty sp,
             encode_data rv.oexpr rv.oty sp, sp)
      | _ -> fallback loc "bytes compared with Data by an ordered operator")
  | _, _ -> (
  match data_side l, bytes_side r with
  | Some lv, Some rv -> (
      match op with
      | Equal ->
          IR.EBinop
            (IR.Eq, encode_data lv.oexpr lv.oty sp,
             encode_data rv.oexpr rv.oty sp, sp)
      | NotEqual ->
          IR.EBinop
            (IR.Neq, encode_data lv.oexpr lv.oty sp,
             encode_data rv.oexpr rv.oty sp, sp)
      | _ -> fallback loc "bytes compared with Data by an ordered operator")
  | _, _ ->
      (* Legacy picture dispatch for unproven/mixed sides: a
         bytestring-shaped side (string literal or alphanumeric PIC
         declaration) selects the bytestring relops, otherwise the
         integer relops; the mismatched side is forced through the
         matching Data unwrap so the ill-typed builtin faults at
         run time instead of converting silently. *)
      let side (ae : arithmetic_expr node) : oval =
        match ae.node with
        | AEOperand o -> scalar_operand env o ae.loc
        | _ -> arith_value env ae
      in
      let lv = side l and rv = side r in
      let is_bs (ae : arithmetic_expr node) =
        match ae.node with
        | AEOperand (OpLiteral _) -> true
        | AEOperand (OpIdentifier "CURRENT-POLICY-ID") -> true
        | AEOperand op -> (
            match lane37_desc_path env.ctx op with
            | Some (_, d) -> (
                match d.picture with
                | Some pic ->
                    String.contains pic 'X' || String.contains pic 'A'
                    || String.contains pic 'x' || String.contains pic 'a'
                | None -> false)
            | None -> false)
        | _ -> false
      in
      (* A map key or loop counter can hide a PIC X declaration.
         Use the live pair's numeric kind before consulting pictures. *)
      if not (IR.is_int_like lv.oty && IR.is_int_like rv.oty)
         && (is_bs l || is_bs r) then begin
        let as_bytes (v : oval) =
          if IR.is_bytes_like v.oty then
            bytes_coerce sp v.oexpr v.oty IR.TBytes
          else if v.oty = IR.TOpaqueData then
            IR.EUnop (IR.UnBData, v.oexpr, sp)
          else if IR.is_int_like v.oty then
            IR.EUnop
              ( IR.UnBData,
                IR.EUnop (IR.IData, rescale_int v.oexpr v.oscale 0 sp, sp),
                sp )
          else if v.oty = IR.TBool then
            IR.EUnop
              ( IR.UnBData,
                IR.EUnop
                  ( IR.IData,
                    IR.EIf
                      ( v.oexpr, IR.EInt (Z.one, sp), IR.EInt (Z.zero, sp),
                        sp ),
                    sp ),
                sp )
          else IR.EUnop (IR.UnBData, encode_data v.oexpr v.oty sp, sp)
        in
        IR.EBinop (cmp_op op, as_bytes lv, as_bytes rv, sp)
      end else begin
        let as_int2 (v : oval) =
          if IR.is_int_like v.oty then v
          else if v.oty = IR.TBool then
            { oexpr = convert_value IR.TInt 0 v loc; oty = IR.TInt; oscale = 0 }
          else if v.oty = IR.TOpaqueData then
            { oexpr = IR.EUnop (IR.UnIData, v.oexpr, sp); oty = IR.TInt; oscale = 0 }
          else if IR.is_bytes_like v.oty then
            { oexpr =
                IR.EUnop
                  ( IR.UnIData,
                    IR.EUnop
                      ( IR.BData,
                        bytes_coerce sp v.oexpr v.oty IR.TBytes, sp ),
                    sp );
              oty = IR.TInt; oscale = 0 }
          else
            { oexpr =
                IR.EUnop (IR.UnIData, encode_data v.oexpr v.oty sp, sp);
              oty = IR.TInt; oscale = 0 }
        in
        let lv = as_int2 lv and rv = as_int2 rv in
        let s = max lv.oscale rv.oscale in
        let le = rescale_int lv.oexpr lv.oscale s sp in
        let re = rescale_int rv.oexpr rv.oscale s sp in
        IR.EBinop (cmp_op op, le, re, sp)
      end))))

and mem_value (env : env) (list_v : oval) (item_v : oval) (loc : Ast.loc) :
    IR.expr =
  let sp = sp_of loc in
  ignore env;
  match list_v.oty with
  | IR.TList et ->
      if IR.equal_ty item_v.oty et then IR.EListMem (item_v.oexpr, list_v.oexpr, sp)
      else if IR.is_bytes_like et && IR.is_bytes_like item_v.oty then
        IR.EListMem (bytes_coerce sp item_v.oexpr item_v.oty et, list_v.oexpr, sp)
      else
        (* Compare heterogeneous elements by their wire Data, retaining
           the distinction between integers and byte strings. *)
        IR.EListMem
          ( data_of_oval item_v sp,
            IR.EUnop (IR.UnListData, data_of_oval list_v sp, sp), sp )
  | IR.TOpaqueData ->
      IR.EListMem (encode_data item_v.oexpr item_v.oty sp, list_v.oexpr, sp)
  | _ -> fallback loc "CONTAINS over a non-list value"

and cond_name_value (env : env) (field : string) (qual : string option)
    (cn : string) (loc : Ast.loc) : IR.expr =
  let sp = sp_of loc in
  (* Per-variable dispatch, as in the legacy checker: a target that
     declares its own 88-level condition named OMITTED keeps the
     condition-name comparison below; the omission probe only captures
     targets with no such declaration. *)
  let var_declares_omitted =
    match List.assoc_opt (upper field) env.ctx.cond_names with
    | Some conds ->
        List.exists (fun (n, _) -> same_name n "OMITTED") conds
    | None -> false
  in
  if upper cn = "OMITTED" && field <> "" && not var_declares_omitted then
    omitted_probe env field loc
  else
    (* A bare 88-level condition (`WHEN <cond>`, `IF <cond>`) carries
       no field name: the parser spells it [CondIdentifier (cond, "")].
       Resolve the owning field from the condition-name table; an
       ambiguous or unknown bare condition stays a fallback. *)
    let resolved_field =
      match qual with
      | Some q -> (match find_ws_qualified env.ctx field [q] with
          | Some leaf -> leaf_key env.ctx leaf | None -> field)
      | None when field <> "" -> field
      | None -> (
          match
            List.filter_map
              (fun (k, cns) ->
                if List.exists (fun (n, _) -> same_name n cn) cns then Some k
                else None)
              env.ctx.cond_names
          with
          | [ one ] -> one
          | [] -> ""
          | _ -> fallback loc (Printf.sprintf "ambiguous condition-name %s" cn))
    in
    if resolved_field = "" then
      fallback loc (Printf.sprintf "unknown condition-name %s" cn)
    else
    let v =
      match qual with
      | Some q -> qualified_value env field [ q ] loc
      | None -> ident_value env resolved_field loc
    in
    match List.assoc_opt (upper resolved_field) env.ctx.cond_names with
    | None -> fallback loc (Printf.sprintf "condition-name %s OF %s" cn field)
    | Some cns -> (
        match List.find_opt (fun (n, _) -> same_name n cn) cns with
        | None -> fallback loc (Printf.sprintf "unknown condition-name %s" cn)
        | Some (_, value) ->
            if IR.is_bytes_like v.oty then
              IR.EBinop (IR.Eq, v.oexpr, IR.EBytes (Bytes.of_string value, sp), sp)
            else if IR.is_int_like v.oty then
              match int_of_string_opt value with
              | Some n -> IR.EBinop (IR.Eq, v.oexpr, rescale_int (IR.EInt (Z.of_int n, sp)) 0 v.oscale sp, sp)
              | None -> IR.EBool (false, sp)
            else fallback loc "condition-name test on non-scalar field")

(* ------------------------------------------------------------------ *)
(* Statement lowering. The state tuple is the WORKING-STORAGE image;  *)
(* every statement maps state → state. REJECT is EReject; ACCEPT /   *)
(* GOBACK terminate the enclosing sequence.                            *)
(* ------------------------------------------------------------------ *)

(* EXIT PERFORM / EXIT PERFORM CYCLE transfer to the innermost
   enclosing inline loop (lane 44, reg_CBL44_perform_control). Give
   that loop two private integer flags (exit / cycle) carried through
   the loop accumulator like user storage, rewrite each transfer to
   a MOVE 1 TO <flag> that truncates its sequence, and guard only
   the suffix following a branch that can transfer with
   [IF exit-flag = 0 AND cycle-flag = 0]. Never descend through
   another PERFORM: a nested inline loop's own [scoped_control]
   owns its transfers, and an EXIT in a PERFORMed paragraph stays
   a located refusal in the paragraph fn copy. The cycle flag is
   reset by a MOVE 0 at the head of the rewritten body, so it
   reads 0 at every iteration entry; CYCLE then needs no loop-level
   plumbing beyond the guard (the next iteration's step / re-test /
   next trip is the ordinary loop continuation), while EXIT is
   additionally folded into the loop's [for_stop] by the caller.
   Both flags are appended whenever either transfer is present. *)
(* Bare RETURNING is a raw position. A datum field has no receiving
   PIC that could justify unwrapping or validating its primitive kind. *)
let returning_value env op loc =
  let normal () = operand_value env op loc in
  match op with
  | OpIdentifier name when vals_lookup env name = None ->
      (match find_alias env.ctx name with
       | Some (_, (idx, ty, _, _, _, window)) when IR.is_bytes_like ty ->
           let base = ident_value env (List.nth env.ctx.ws idx).wname loc in
           {base with oexpr = overlay_window_read (sp_of loc) base.oexpr ty ty window loc}
       | Some _ -> normal ()
       | None ->
           match List.filter (fun (path, _, _) -> suffix_match [name] path)
                   (linkage_paths env.ctx) with
           | [path, desc, _] when desc.picture <> None && desc.redefines = None
                                  && desc.occurs = None && not desc.occurs_dynamic
                                  && not (String.starts_with ~prefix:"CURRENT-" (upper name)) ->
               let rec plain ty = function
                 | [] -> true
                 | n :: rest -> (match ty with
                   | IR.TRecord {fields; _} ->
                       List.exists (fun (f,t) -> same_name f n && plain t rest) fields
                   | _ -> false)
               in
               (match seg_index path env.ctx.pieces.datum with
                | Some i when List.length path > i + 1 &&
                    plain env.ctx.datum_ty (drop_n (i+1) path) ->
                    fst (linkage_value ~raw_leaf:true ~qualified:false ~subs:[] env path desc loc)
                | _ -> normal ())
           | _ -> normal ())
  | OpIdentifier name when (match vals_lookup env name with
        | Some (_, IR.TOpaqueData, _) -> true | _ -> false) ->
      let v = normal () in
      (match find_desc_for_name env.ctx name with
       | Some d when d.occurs <> None ->
           (match ty_of_desc d with
            | IR.TList ty, scale ->
                {oexpr = IR.EUnop (IR.DecodeData ty, v.oexpr, sp_of loc);
                 oty = ty; oscale = scale}
            | _ -> v)
       | _ -> v)
  | OpIdentifier _ when lane37_is_tainted env.ctx op ->
      let v = normal () in
      (match lane37_desc_path env.ctx op with
       | Some (_, {picture = Some pic; _}) when IR.is_int_like v.oty ->
           {oexpr = lane37_tainted_bytes_expr v (pic_display_length pic) loc;
            oty = IR.TBytes; oscale = 0}
       | _ -> v)
  | _ -> normal ()

let rec default_for_ty (sp : IR.span) (ty : IR.ty) (loc : Ast.loc) : IR.expr =
  match ty with
  | IR.TInt | IR.TPosixTime -> IR.EInt (Z.zero, sp)
  | IR.TBool -> IR.EBool (false, sp)
  | IR.TUnit -> IR.EUnit sp
  | IR.TList et -> IR.EListNil (et, sp)
  | IR.TOption { none_tag; _ } -> IR.EMakeVariant (ty, none_tag, [], sp)
  | IR.TBytes -> IR.EBytes (Bytes.empty, sp)
  | IR.THash28 ->
      IR.EUnop (IR.DecodeData IR.THash28,
                IR.EUnop (IR.BData, IR.EBytes (Bytes.make 28 '\000', sp), sp), sp)
  | IR.THash32 ->
      IR.EUnop (IR.DecodeData IR.THash32,
                IR.EUnop (IR.BData, IR.EBytes (Bytes.make 32 '\000', sp), sp), sp)
  | IR.TAssetName ->
      IR.EUnop (IR.DecodeData IR.TAssetName,
                IR.EUnop (IR.BData, IR.EBytes (Bytes.empty, sp), sp), sp)
  | IR.TOpaqueData ->
      IR.EUnop (IR.ListData, IR.EListNil (IR.TOpaqueData, sp), sp)
  | IR.TBlsG1 ->
      (* Compressed BLS12-381 identity point (0xC0 flag byte). *)
      let id = Bytes.make 48 '\000' in
      Bytes.set id 0 '\192';
      IR.EUnop (IR.BlsG1Uncompress, IR.EBytes (id, sp), sp)
  | IR.TBlsG2 ->
      let id = Bytes.make 96 '\000' in
      Bytes.set id 0 '\192';
      IR.EUnop (IR.BlsG2Uncompress, IR.EBytes (id, sp), sp)
  | IR.TBlsMlResult ->
      (* Identity Miller-loop result: pairing of the identities. *)
      IR.EBinop
        ( IR.BlsMillerLoop,
          default_for_ty sp IR.TBlsG1 loc,
          default_for_ty sp IR.TBlsG2 loc,
          sp )
  | _ -> fallback loc "WORKING-STORAGE leaf of composite type without VALUE"

let scoped_control env body loc cont =
  let exit_flag = upper (fresh "loop_exit") in
  let cycle_flag = upper (fresh "loop_cycle") in
  let zero_test flag loc =
    let operand op = make_node (AEOperand op) loc in
    make_node (CondCompare (operand (OpIdentifier flag), Equal, operand (OpInteger 0))) loc
  in
  (* GOBACK RETURNING inside a loop: EHalt inside the recursive loop
     helper returns in place of the accumulator ([THalt] lowers to
     its operand), losing early exit and the return value. Carry
     (flag, value) in the accumulator like the EXIT flags; only the
     outermost carrying loop emits EHalt after the loop, nested
     loops reuse the enclosing carrier. *)
  (* A success without a value uses flag 2, a returned value flag 1.
     Discover both forms before choosing the accumulator type. *)
  let visited = ref [] in
  let has_unit = ref false in
  let rec goback_op_perform (p : perform_stmt) =
    match p with
    | PerformTimes r -> goback_op_stmts r.body
    | PerformVarying r -> goback_op_stmts r.body
    | PerformUntil r -> goback_op_stmts r.body
    | PerformTestAfter q -> goback_op_perform q
    | PerformVaryingMap r -> goback_op_stmts r.body
    | PerformParagraph name -> paragraph name
    | PerformThru {from_para; to_para} ->
        let order = List.map fst env.ctx.para_stmts in
        List.find_map paragraph
          (Option.value (thru_range_opt order (upper from_para) (upper to_para)) ~default:[])
  and paragraph name =
    let name = upper name in
    if List.mem name !visited || not (List.mem name env.ctx.may_halt) then None
    else begin
      visited := name :: !visited;
      Option.bind (List.assoc_opt name env.ctx.para_stmts) goback_op_stmts
    end
  and goback_op_stmts ss =
    let first = List.find_map goback_op_stmts in
    let goback_op_stmts1 (s : statement node) =
      match s.node with
      | GobackStmt (Some op) -> Some op
      | GobackStmt None | AcceptStmt -> has_unit := true; None
      | IfStmt r ->
          (match goback_op_stmts r.then_stmts with
           | Some _ as o -> o
           | None -> (match r.else_stmts with Some es -> goback_op_stmts es | None -> None))
      | EvaluateStmt r ->
          first (List.map snd r.when_clauses @ Option.to_list r.when_other)
      | EvaluateMatchingStmt r ->
          first (List.map (fun (a : when_constr_arm) -> a.arm_stmts) r.arms
                 @ Option.to_list r.when_other)
      | SearchStmt (SearchBasic r) -> first (r.at_end :: List.map snd r.when_clauses)
      | SearchStmt (SearchAll r) -> first [ r.at_end; snd r.when_clause ]
      | AddStmt r -> first (Option.to_list r.on_size_error @ Option.to_list r.not_on_size_error)
      | SubtractStmt r -> first (Option.to_list r.on_size_error @ Option.to_list r.not_on_size_error)
      | ComputeStmt r -> first (Option.to_list r.on_size_error @ Option.to_list r.not_on_size_error)
      | PerformStmt p -> goback_op_perform p
      | _ -> None
    in
    List.find_map goback_op_stmts1 ss
  in
  let goback_ty_scale op =
    let v = returning_value env op loc in
    v.oty, v.oscale
  in
  let own_carrier, carrier, carrier_ty_scale =
    match env.goback_ctx with
    | Some c -> (false, Some c, None)
    | None ->
        if env.in_fn then (false, None, None)
        else
          (match goback_op_stmts body with
           | None when not !has_unit -> (false, None, None)
           | result ->
               let flag = upper (fresh "goback_flag") in
               let valu = upper (fresh "goback_val") in
               (true, Some (flag, valu), Some (match result with Some op -> goback_ty_scale op | None -> IR.TInt, 0)))
  in
  let guard_test loc =
    let base =
      make_node (CondAnd (zero_test exit_flag loc, zero_test cycle_flag loc)) loc
    in
    match carrier with
    | Some (gf, _) -> make_node (CondAnd (base, zero_test gf loc)) loc
    | None -> base
  in
  let set_flag flag loc =
    make_node (MoveStmt (make_node (OpInteger 1) loc, OpIdentifier flag)) loc
  in
  let rec rewrite ss =
    let ex = ref false and cy = ref false and gb = ref false in
    let branch ss =
      let e, c, g, ss = rewrite ss in
      if e then ex := true;
      if c then cy := true;
      if g then gb := true;
      ss
    in
    let opt_branch = Option.map branch in
    match ss with
    | [] -> false, false, false, []
    | ({node = ExitPerformStmt; loc} : statement node) :: _ ->
        true, false, false, [set_flag exit_flag loc]
    | ({node = ExitPerformCycleStmt; loc} : statement node) :: _ ->
        false, true, false, [set_flag cycle_flag loc]
    | s :: rest ->
        let goback_moves =
          match s.node, carrier with
          | (AcceptStmt | GobackStmt None), Some (gf, _) ->
              Some [make_node (MoveStmt (make_node (OpInteger 2) s.loc, OpIdentifier gf)) s.loc]
          | GobackStmt (Some op), Some (gf, gv) ->
              Some
                [ set_flag gf s.loc;
                  make_node (MoveStmt (make_node op s.loc, OpIdentifier gv)) s.loc ]
          | _ -> None
        in
        (match goback_moves with
         | Some ms -> (false, false, true, ms)
         | None ->
        let stmt = match s.node with
          | IfStmt r ->
              IfStmt { r with then_stmts = branch r.then_stmts;
                              else_stmts = opt_branch r.else_stmts }
          | EvaluateStmt r ->
              EvaluateStmt { r with
                when_clauses = List.map (fun (v, b) -> v, branch b) r.when_clauses;
                when_other = opt_branch r.when_other }
          | EvaluateMatchingStmt r ->
              EvaluateMatchingStmt { r with
                arms = List.map (fun a -> { a with arm_stmts = branch a.arm_stmts }) r.arms;
                when_other = opt_branch r.when_other }
          | SearchStmt (SearchBasic r) ->
              SearchStmt (SearchBasic { r with
                at_end = branch r.at_end;
                when_clauses = List.map (fun (c, b) -> c, branch b) r.when_clauses })
          | SearchStmt (SearchAll r) ->
              SearchStmt (SearchAll { r with
                at_end = branch r.at_end;
                when_clause = (fst r.when_clause, branch (snd r.when_clause)) })
          | AddStmt r ->
              AddStmt { r with on_size_error = opt_branch r.on_size_error;
                               not_on_size_error = opt_branch r.not_on_size_error }
          | SubtractStmt r ->
              SubtractStmt { r with on_size_error = opt_branch r.on_size_error;
                                    not_on_size_error = opt_branch r.not_on_size_error }
          | ComputeStmt r ->
              ComputeStmt { r with on_size_error = opt_branch r.on_size_error;
                                   not_on_size_error = opt_branch r.not_on_size_error }
          | PerformStmt p ->
              if Option.is_some carrier then begin
                visited := [];
                has_unit := false;
                if Option.is_some (goback_op_perform p) || !has_unit then gb := true
              end;
              PerformStmt p
          | other -> other
        in
        let later_e, later_c, later_g, rest = rewrite rest in
        let suffix =
          if (!ex || !cy || !gb) && rest <> [] then
            [make_node (IfStmt {condition = guard_test s.loc; then_stmts = rest;
                                else_stmts = None}) s.loc]
          else rest
        in
        (!ex || later_e, !cy || later_c, !gb || later_g, { s with node = stmt } :: suffix))
  in
  match rewrite body with
  | false, false, false, _ -> env, body, None, None, cont, []
  | has_exit, has_cycle, has_gb, body ->
      let sp = sp_of loc in
      let goback_leaves =
        match carrier, carrier_ty_scale with
        | Some (gf, gv), Some (gty, gscale) when own_carrier ->
            [ { wname = gf; widx = List.length env.ctx.ws + 2; wty = IR.TInt;
                wscale = 0; woccurs = None; wloc = loc; wpath = [] };
              { wname = gv; widx = List.length env.ctx.ws + 3; wty = gty;
                wscale = gscale; woccurs = None; wloc = loc; wpath = [] } ]
        | _ -> []
      in
      let leaves =
        List.mapi
          (fun i flag ->
            { wname = flag; widx = List.length env.ctx.ws + i; wty = IR.TInt;
              wscale = 0; woccurs = None; wloc = loc; wpath = [] })
          [exit_flag; cycle_flag]
      in
      let ctx = { env.ctx with ws = env.ctx.ws @ leaves @ goback_leaves } in
      let goback_live =
        match carrier with Some (gf, gv) -> gf :: gv :: env.live_after | None -> env.live_after
      in
      let inner0 =
        List.fold_left
          (fun e flag -> vals_set e flag (IR.EInt (Z.zero, sp), IR.TInt, 0))
          { env with ctx; goback_ctx = carrier;
                     live_after =
                       exit_flag :: cycle_flag :: goback_live }
          [exit_flag; cycle_flag]
      in
      let inner =
        match carrier, carrier_ty_scale with
        | Some (gf, gv), Some (gty, gscale) when own_carrier ->
            let e = vals_set inner0 gf (IR.EInt (Z.zero, sp), IR.TInt, 0) in
            vals_set e gv (default_for_ty sp gty loc, gty, gscale)
        | _ -> inner0
      in
      let left_of flag e =
        IR.EUnop (IR.Not, cond_value e (zero_test flag loc), sp)
      in
      let body =
        if has_cycle then
          make_node (MoveStmt (make_node (OpInteger 0) loc, OpIdentifier cycle_flag)) loc
          :: body
        else body
      in
      let own_names =
        exit_flag :: cycle_flag
        :: (match carrier with
            | Some (gf, gv) when own_carrier -> [gf; gv]
            | _ -> [])
      in
      let resume e =
        let stripped =
          { e with ctx = env.ctx; live_after = env.live_after;
                   goback_ctx = env.goback_ctx;
                   vals = List.filter
                            (fun (nm, _, _, _) -> not (List.mem nm own_names))
                            e.vals }
        in
        if own_carrier && has_gb then
          (match carrier with
           | Some (gf, gv) -> (
               match vals_lookup e gf, vals_lookup e gv with
               | Some (fe, _, _), Some (ve, _, _) ->
                   IR.EIf
                     ( IR.EUnop (IR.Not, IR.EBinop (IR.Eq, fe, IR.EInt (Z.zero, sp), sp), sp),
                       IR.EIf (IR.EBinop (IR.Eq, fe, IR.EInt (Z.one, sp), sp),
                               IR.EHalt (ve, sp), IR.EUnit sp, sp),
                       cont stripped, sp )
               | _ -> cont stripped)
           | None -> cont stripped)
        else cont stripped
      in
      let exit_left = if has_exit then Some (left_of exit_flag) else None in
      let goback_left =
        if has_gb then (match carrier with Some (gf, _) -> Some (left_of gf) | None -> None)
        else None
      in
      let left =
        match exit_left, goback_left with
        | Some l, Some g -> Some (fun e -> IR.EBinop (IR.Or, l e, g e, sp))
        | (Some _ as l), None -> l
        | None, (Some _ as g) -> g
        | None, None -> None
      in
      inner, body, left,
      (if has_cycle then Some (left_of cycle_flag) else None),
      resume,
      (match carrier with Some (gf, gv) when has_gb -> [gf; gv] | _ -> [])

let stop_on_exit sp left env stop =
  match left, stop with
  | None, _ -> stop
  | Some left, None -> Some (left env)
  | Some left, Some other -> Some (IR.EIf (left env, IR.EBool (true, sp), other, sp))

(* STRING / UNSTRING (legacy Lane-31 semantics): byte-verbatim
   transfers into PIC X receivers, pointer/tally updates, and
   would-be out-of-range transfers reject. Delimiter scans reuse
   the INSPECT REPLACING state-machine shape. *)

let scan_state_ty =
  IR.TRecord
    { name = "CBSCAN"; constr_tag = 0; arity = IR.Exact_arity;
      fields = [ ("pos", IR.TInt); ("done", IR.TBool); ("dlen", IR.TInt) ] }

let find_scan (sp : IR.span) (srcv : string) (lenv : string)
    (delims : (string * string) list) (pos_e : IR.expr) : IR.expr =
  (* The loop accumulator is a single integer ([-1] running, else
     [pos * scan_mult + dlen] for a match) decoded into the record
     state once after the loop. A record accumulator forces a
     Data encode/decode of the state on every iteration in the
     backend lowering, which priced the absent-delimiter scan far
     above the lane-31 O3 budget; the packed integer also lets the
     loop stop at the first match. *)
  let scan_mult = 2147483648 in
  let acc = fresh "scanacc" and idxv = fresh "scanidx" in
  let src_e = IR.EVar (srcv, sp) and len_e = IR.EVar (lenv, sp) in
  let idx_e = IR.EVar (idxv, sp) in
  let acc_e = IR.EVar (acc, sp) in
  let try_delims =
    List.fold_right
      (fun (dv, dl) next ->
        let dlen_e = IR.EVar (dl, sp) in
        (* A short suffix is returned as a shorter slice and cannot
           equal the delimiter. The range stop predicate already
           excludes every iteration after the first match. *)
        let window = IR.ETernop (IR.SliceBytes, idx_e, dlen_e, src_e, sp) in
        IR.EIf
          (IR.EBinop (IR.Eq, window, IR.EVar (dv, sp), sp),
           IR.EBinop
             (IR.Add,
              IR.EBinop (IR.Mul, idx_e, IR.EInt (Z.of_int scan_mult, sp), sp),
              dlen_e, sp),
           next, sp))
      delims (IR.EInt (Z.neg Z.one, sp))
  in
  let loop =
    IR.EForRange
      ({ IR.for_lo = pos_e; IR.for_hi = len_e;
         IR.for_bound = IR.max_for_range_bound;
         IR.for_acc_ty = IR.TInt;
         IR.for_acc_init = IR.EInt (Z.neg Z.one, sp);
         IR.for_acc = acc; IR.for_index = idxv;
         IR.for_stop =
           Some (IR.EBinop (IR.Gte, acc_e, IR.EInt (Z.zero, sp), sp));
         IR.for_body = try_delims }, sp)
  in
  let codev = fresh "scancode" in
  let code_e = IR.EVar (codev, sp) in
  let matched = IR.EBinop (IR.Gte, code_e, IR.EInt (Z.zero, sp), sp) in
  let pos_out =
    IR.EIf
      (matched,
       IR.EBinop (IR.Div, code_e, IR.EInt (Z.of_int scan_mult, sp), sp),
       pos_e, sp)
  in
  let dlen_out =
    IR.EIf
      (matched,
       IR.EBinop (IR.Mod, code_e, IR.EInt (Z.of_int scan_mult, sp), sp),
       IR.EInt (Z.zero, sp), sp)
  in
  IR.ELet
    (codev, IR.TInt, loop,
     IR.EMakeRecord (scan_state_ty, [ pos_out; matched; dlen_out ], sp), sp)

let bind_all (sp : IR.span) (bindings : (string * IR.ty * IR.expr) list)
    (body : IR.expr) : IR.expr =
  List.fold_right
    (fun (v, t, e) acc -> IR.ELet (v, t, e, acc, sp))
    bindings body

let pic_width_of_name (ctx : ctx) (loc : Ast.loc) (what : string)
    (name : string) : int =
  match find_desc_for_name ctx name with
  | Some d -> (
      match d.picture with
      | Some pic -> (
          match (parse_pic pic).pic_alpha with
          | Some w -> w
          | None ->
              fallback loc
                (Printf.sprintf "%s %s has no alphanumeric PIC width"
                   what name))
      | None ->
          fallback loc
            (Printf.sprintf "%s %s has no alphanumeric PIC width" what name))
  | None ->
      fallback loc (Printf.sprintf "%s %s is not a declared item" what name)

(* STRING scans from byte zero for one delimiter and only consumes
   the prefix length. Check four consecutive positions per range step,
   in order. A partial final slice cannot match a nonempty delimiter.
   An empty delimiter already matches the first position on any
   nonempty source. The input bound stays in bytes, not blocks. *)
let string_prefix_length sp src len delim dlen =
  let int n = IR.EInt (Z.of_int n, sp) and var n = IR.EVar (n, sp) in
  let op o a b = IR.EBinop (o, a, b, sp) in
  let acc = fresh "prefix" and idx = fresh "block" and pos = fresh "pos" in
  let done_ v = op IR.Gte (var v) (int 0) in
  let rec check offset =
    if offset = 4 then int (-1)
    else
      let i = if offset = 0 then var pos else op IR.Add (var pos) (int offset) in
      let slice = IR.ETernop (IR.SliceBytes, i, var dlen, var src, sp) in
      IR.EIf (op IR.Eq slice (var delim), i, check (offset + 1), sp)
  in
  let loop =
    IR.EForRange
      ({ IR.for_lo = int 0;
         IR.for_hi = op IR.Div (op IR.Add (var len) (int 3)) (int 4);
         IR.for_bound = (IR.max_for_range_bound + 3) / 4;
         IR.for_acc_ty = IR.TInt; IR.for_acc_init = int (-1);
         IR.for_acc = acc; IR.for_index = idx; IR.for_stop = Some (done_ acc);
         IR.for_body = IR.ELet (pos, IR.TInt, op IR.Mul (var idx) (int 4), check 0, sp) }, sp)
  in
  let n = fresh "matchpos" in
  IR.ELet (n, IR.TInt, loop, IR.EIf (done_ n, var n, var len, sp), sp)

let string_ss (env : env) (result_ty : IR.ty) (s : string_stmt)
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  List.iter
    (fun (_, delim) ->
      match delim with
      | Some (DelimitedBy d_op) ->
          lane37_delim_refuse_check env "STRING" d_op loc
      | _ -> ())
    s.sources;
  (match find_ws env.ctx s.target with
   | Some _ -> ()
   | None ->
       fallback loc
         (Printf.sprintf "STRING target %s is not a WORKING-STORAGE leaf"
            s.target));
  let width = pic_width_of_name env.ctx loc "STRING target" s.target in
  let nsrc = List.length s.sources in
  let eff_delim i =
    match snd (List.nth s.sources i) with
    | Some _ as d -> d
    | None ->
        let rec nxt j =
          if j >= nsrc then None
          else
            match snd (List.nth s.sources j) with
            | Some _ as d -> d
            | None -> nxt (j + 1)
        in
        nxt (i + 1)
  in
  let src_vars = List.map (fun _ -> fresh "strsrc") s.sources in
  let delim_vars =
    List.mapi
      (fun i _ ->
        match eff_delim i with
        | Some (DelimitedBy _) -> Some (fresh "strdelim")
        | _ -> None)
      s.sources
  in
  let dlen_vars =
    List.map (Option.map (fun _ -> fresh "strdlen")) delim_vars
  in
  let slen_vars = List.map (fun _ -> fresh "strslen") s.sources in
  let trans_vars = List.map (fun _ -> fresh "strtrans") s.sources in
  let oldv = fresh "strold" and oldlv = fresh "stroldlen" in
  let startv = fresh "strstart" and totalv = fresh "strtotal" in
  let start_expr =
    match s.string_pointer with
    | Some p -> as_int_value (ident_value env p loc) 0 loc
    | None -> IR.EInt (Z.one, sp)
  in
  let old_expr = bytes_operand_expr env (OpIdentifier s.target) loc "STRING"
  in
  let src_bindings =
    List.map2
      (fun (src_op, _) v -> (v, IR.TBytes, string_source_expr env src_op loc))
      s.sources src_vars
    @ List.filter_map
        (fun (i, dv) ->
          match eff_delim i, dv with
          | Some (DelimitedBy d_op), Some v ->
              Some (v, IR.TBytes, lane37_bytes_expr env d_op loc "STRING")
          | _ -> None)
      (List.mapi (fun i dv -> (i, dv)) delim_vars)
    @ List.filter_map
        (fun (dv, dlv) ->
          match dv, dlv with
          | Some dv, Some dlv ->
              Some
                ( dlv, IR.TInt,
                  IR.EUnop (IR.ByteLength, IR.EVar (dv, sp), sp) )
          | _, _ -> None)
      (List.combine delim_vars dlen_vars)
    @ List.map2
      (fun v lv ->
        (lv, IR.TInt, IR.EUnop (IR.ByteLength, IR.EVar (v, sp), sp)))
      src_vars slen_vars
    @ [ (oldv, IR.TBytes, old_expr);
        (oldlv, IR.TInt, IR.EUnop (IR.ByteLength, IR.EVar (oldv, sp), sp));
        (startv, IR.TInt, start_expr) ]
  in
  let trans_bindings =
    List.mapi
      (fun i tv ->
        let len_expr =
          match eff_delim i with
          | Some (DelimitedBy _) ->
              let dv = Option.get (List.nth delim_vars i) in
              let dl = Option.get (List.nth dlen_vars i) in
              string_prefix_length sp (List.nth src_vars i) (List.nth slen_vars i) dv dl
          | _ -> IR.EVar (List.nth slen_vars i, sp)
        in
        (tv, IR.TInt, len_expr))
      trans_vars
  in
  let total_expr =
    List.fold_left
      (fun acc tv ->
        IR.EBinop (IR.Add, acc, IR.EVar (tv, sp), sp))
      (IR.EInt (Z.zero, sp)) trans_vars
  in
  let start_e = IR.EVar (startv, sp) and old_e = IR.EVar (oldv, sp) in
  let oldlen_e = IR.EVar (oldlv, sp) and total_e = IR.EVar (totalv, sp) in
  let prefix_len = IR.EBinop (IR.Sub, start_e, IR.EInt (Z.one, sp), sp) in
  let prefix_e =
    IR.EIf
      (IR.EBinop (IR.Gte, oldlen_e, prefix_len, sp),
       IR.ETernop (IR.SliceBytes, IR.EInt (Z.zero, sp), prefix_len, old_e, sp),
       IR.EBinop
         (IR.AppendBytes, old_e,
          replicate_byte_expr sp
            (IR.EBinop (IR.Sub, prefix_len, oldlen_e, sp))
            (IR.EInt (Z.of_int (Char.code ' '), sp)),
          sp),
       sp)
  in
  let transferred_e =
    List.fold_left2
      (fun acc tv sv ->
        IR.EBinop
          (IR.AppendBytes, acc,
           IR.ETernop
             (IR.SliceBytes, IR.EInt (Z.zero, sp), IR.EVar (tv, sp),
              IR.EVar (sv, sp), sp),
           sp))
      (IR.EBytes (Bytes.empty, sp)) trans_vars src_vars
  in
  let suffix_start = IR.EBinop (IR.Add, prefix_len, total_e, sp) in
  let suffix_e =
    IR.EIf
      (IR.EBinop (IR.Lt, suffix_start, oldlen_e, sp),
       IR.ETernop
         (IR.SliceBytes, suffix_start,
          IR.EBinop (IR.Sub, oldlen_e, suffix_start, sp), old_e, sp),
       IR.EBytes (Bytes.empty, sp), sp)
  in
  let result_e =
    IR.EBinop
      (IR.AppendBytes,
       IR.EBinop (IR.AppendBytes, prefix_e, transferred_e, sp), suffix_e, sp)
  in
  let body =
    assign_ss env (OpIdentifier s.target)
      { oexpr = result_e; oty = IR.TBytes; oscale = 0 }
      loc (fun env' ->
        match s.string_pointer with
        | Some p ->
            assign_ss env' (OpIdentifier p)
              { oexpr = IR.EBinop (IR.Add, start_e, total_e, sp);
                oty = IR.TInt; oscale = 0 }
              loc cont
        | None -> cont env')
  in
  let guard =
    IR.EBinop
      (IR.And,
       IR.EBinop
         (IR.And,
          IR.EBinop (IR.Gte, start_e, IR.EInt (Z.one, sp), sp),
          IR.EBinop
            (IR.Lte, start_e, IR.EInt (Z.of_int width, sp), sp),
          sp),
       IR.EBinop
         (IR.Lte, total_e,
          IR.EBinop
            (IR.Sub, IR.EInt (Z.of_int (width + 1), sp), start_e, sp),
          sp),
       sp)
  in
  let guarded =
    IR.EIf (guard, body,
      IR.EReject (result_ty, "CBL-CIR: STRING overflow", sp), sp)
  in
  bind_all sp src_bindings
    (bind_all sp trans_bindings
       (bind_all sp [ (totalv, IR.TInt, total_expr) ] guarded))

let unstring_ss (env : env) (result_ty : IR.ty) (u : unstring_stmt)
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  unstring_source_check env u.source loc;
  List.iter
    (fun d_op -> lane37_delim_refuse_check env "UNSTRING" d_op loc)
    u.delimiters;
  let srcv = fresh "unsrc" and lenv = fresh "unslen" in
  let startv = fresh "unsstart" in
  let delim_vars = List.map (fun _ -> fresh "undelim") u.delimiters in
  let dlen_vars = List.map (fun _ -> fresh "undlen") u.delimiters in
  let src_e = IR.EVar (srcv, sp) and len_e = IR.EVar (lenv, sp) in
  let start_e = IR.EVar (startv, sp) in
  let delims = List.combine delim_vars dlen_vars in
  let rec finish env pos_e tally_e cont =
    let after_tally =
      match u.tallying with
      | Some t ->
          let old_tally = as_int_value (ident_value env t loc) 0 loc in
          fun env' ->
            assign_ss env' (OpIdentifier t)
              { oexpr = IR.EBinop (IR.Add, old_tally, tally_e, sp);
                oty = IR.TInt; oscale = 0 }
              loc cont
      | None -> cont
    in
    match u.unstring_pointer with
    | Some p ->
        assign_ss env (OpIdentifier p)
          { oexpr = IR.EBinop (IR.Add, pos_e, IR.EInt (Z.one, sp), sp);
            oty = IR.TInt; oscale = 0 }
          loc after_tally
    | None -> after_tally env
  and go env pos_e tally_e targets cont =
    match targets with
    | [] -> finish env pos_e tally_e cont
    | recv :: rest ->
        let statev = fresh "unstate" and fieldv = fresh "unfield"
        and newposv = fresh "unpos" in
        let state_e = IR.EVar (statev, sp) in
        let matchpos = IR.EProject (state_e, 0, sp) in
        let done_e = IR.EProject (state_e, 1, sp) in
        let dlen_m = IR.EProject (state_e, 2, sp) in
        let end_e = IR.EIf (done_e, matchpos, len_e, sp) in
        let field_e =
          IR.EIf
            (IR.EBinop (IR.Lte, pos_e, len_e, sp),
             IR.ETernop
               (IR.SliceBytes, pos_e,
                IR.EBinop (IR.Sub, end_e, pos_e, sp), src_e, sp),
             IR.EBytes (Bytes.empty, sp), sp)
        in
        let newpos_e =
          IR.EIf
            (done_e, IR.EBinop (IR.Add, matchpos, dlen_m, sp), len_e, sp)
        in
        IR.ELet (statev, scan_state_ty, find_scan sp srcv lenv delims pos_e,
          IR.ELet (fieldv, IR.TBytes, field_e,
            IR.ELet (newposv, IR.TInt, newpos_e,
              IR.EIf
                (IR.EBinop (IR.Lt, pos_e, len_e, sp),
                 assign_ss env (OpIdentifier recv)
                   { oexpr = IR.EVar (fieldv, sp);
                     oty = IR.TBytes; oscale = 0 }
                   loc (fun env' ->
                     go env' (IR.EVar (newposv, sp))
                       (IR.EBinop
                          (IR.Add, tally_e, IR.EInt (Z.one, sp), sp))
                       rest cont),
                 go env pos_e tally_e rest cont, sp),
              sp),
            sp),
          sp)
  in
  let start_expr =
    match u.unstring_pointer with
    | Some p -> as_int_value (ident_value env p loc) 0 loc
    | None -> IR.EInt (Z.one, sp)
  in
  let body =
    go env
      (IR.EBinop (IR.Sub, start_e, IR.EInt (Z.one, sp), sp))
      (IR.EInt (Z.zero, sp)) u.targets cont
  in
  let guard =
    IR.EBinop
      (IR.And,
       IR.EBinop (IR.Gte, start_e, IR.EInt (Z.one, sp), sp),
       IR.EBinop (IR.Lte, start_e, len_e, sp), sp)
  in
  let guarded =
    IR.EIf (guard, body,
      IR.EReject (result_ty, "CBL-CIR: UNSTRING pointer out of range", sp), sp)
  in
  let bindings =
    [ (srcv, IR.TBytes, unstring_source_expr env u.source loc);
      (lenv, IR.TInt, IR.EUnop (IR.ByteLength, src_e, sp));
      (startv, IR.TInt, start_expr) ]
    @ List.map2
        (fun d_op dv -> (dv, IR.TBytes, lane37_bytes_expr env d_op loc "UNSTRING"))
        u.delimiters delim_vars
    @ List.map2
        (fun dv dlv ->
          (dlv, IR.TInt, IR.EUnop (IR.ByteLength, IR.EVar (dv, sp), sp)))
        delim_vars dlen_vars
  in
  bind_all sp bindings guarded

let desc_leaf_names (d : data_description) : string list =
  let rec go (d : data_description) =
    upper d.name :: List.concat_map go (Linkage_role.groups d.subordinates)
  in
  go d

let reads_any (names : string list) (reads : string list) : bool =
  List.exists (fun n -> List.mem n reads) names

(* For selected reference inputs, scan [txInfo.reference_inputs] in
   ledger order; the first script-hash match with an inline datum
   whose filters all pass binds the datum. A hash match without an
   inline datum rejects immediately; a filter miss continues the
   walk; exhausting the list rejects "not found". Identical inputs
   are never deduplicated: the fold keeps the first capture. *)
let selected_ref_input_data (env : env) (sel : ref_input_sel) (loc : Ast.loc)
    : IR.expr =
  let ctx = env.ctx in
  let sp = sp_of loc in
  let target : oval =
    match sel.ri_target with
    | ScriptHashLiteral lit ->
        { oexpr = IR.EBytes (hex_bytes_of_string loc lit, sp);
          oty = IR.THash28; oscale = 0 }
    | ScriptHashBinding bn -> select_value ctx bn sp loc
  in
  let opt_ty =
    IR.TVariant
      { name = "CBL_RIF";
        arms =
          [ { IR.arm_tag = 0; IR.arm_name = "Some";
              IR.arm_fields = [ ("v", IR.TOpaqueData) ] };
            { IR.arm_tag = 1; IR.arm_name = "None"; IR.arm_fields = [] } ] }
  in
  let filter_ok (datum_v : string) (elem_v : string) : IR.expr =
    let field_data idx =
      nth_list sp
        (IR.EUnop (IR.UnConstrFields, IR.EVar (datum_v, sp), sp))
        (IR.EInt (Z.of_int idx, sp)) IR.TOpaqueData IR.TOpaqueData
        "CBL-CIR: selected reference input datum field out of range"
    in
    let one = function
      | ReferenceInputContainingAsset (pol_op, name_op) ->
          let pol = operand_value env pol_op loc in
          let nm = operand_value env name_op loc in
          let amount =
            IR.ETxInProj
              (IR.InTxOut (IR.OutAsset { policy = as_bytes_expr sp pol;
                                         token = as_bytes_expr sp nm }),
               IR.EVar (elem_v, sp), sp)
          in
          IR.EBinop (IR.Gt, amount, IR.EInt (Z.zero, sp), sp)
      | ReferenceInputDatumFieldEquals (idx, expected_op) ->
          let expected = operand_value env expected_op loc in
          IR.EBinop (IR.Eq, field_data idx,
                     encode_data expected.oexpr expected.oty sp, sp)
      | ReferenceInputDatumFieldCompare (idx, op, expected_op) ->
          let bop =
            match op with
            | LessThan -> IR.Lt
            | GreaterThan -> IR.Gt
            | NotLessThan -> IR.Gte
            | NotGreaterThan -> IR.Lte
            | Equal | NotEqual ->
                fallback loc
                  "selected reference input datum-field comparisons support \
                   LESS THAN, GREATER THAN, NOT LESS THAN, and NOT GREATER THAN"
          in
          let expected = operand_value env expected_op loc in
          IR.EBinop (bop, IR.EUnop (IR.UnIData, field_data idx, sp),
                     as_int_value expected 0 loc, sp)
      | ReferenceInputDatumFieldConstrTagIs (idx, expected_op) ->
          let expected = operand_value env expected_op loc in
          IR.EBinop (IR.Eq, IR.EUnop (IR.UnConstrTag, field_data idx, sp),
                     as_int_value expected 0 loc, sp)
    in
    List.fold_right
      (fun f acc -> IR.EBinop (IR.And, one f, acc, sp))
      sel.ri_filters (IR.EBool (true, sp))
  in
  let acc = fresh "rifacc" and elem = fresh "rifelem" and idxv = fresh "rifi" in
  let ev = IR.EVar (elem, sp) in
  let pays =
    IR.ETxInProj (IR.InTxOut (IR.OutPaysScript (as_bytes_expr sp target)), ev, sp)
  in
  let datum_v = fresh "rifdatum" in
  let keep = fresh "rifkeep" in
  let captured_body =
    IR.EIf
      (IR.ETxInProj (IR.InTxOut IR.OutHasInlineDatum, ev, sp),
       IR.ELet (datum_v, IR.TOpaqueData,
                IR.ETxInProj (IR.InTxOut IR.OutInlineDatum, ev, sp),
                IR.EIf (filter_ok datum_v elem,
                        IR.EMakeVariant (opt_ty, 0, [ IR.EVar (datum_v, sp) ], sp),
                        IR.EVar (acc, sp), sp),
                sp),
       IR.EReject (opt_ty,
                   "reference input " ^ sel.ri_name ^ " has no inline datum", sp),
       sp)
  in
  let body =
    IR.EMatchVariant (IR.EVar (acc, sp),
      [ { IR.arm_tag = 0; IR.binders = [ (keep, IR.TOpaqueData) ];
          IR.arm_body = IR.EVar (acc, sp) };
        { IR.arm_tag = 1; IR.binders = [];
          IR.arm_body = captured_body } ],
      sp)
  in
  let found =
    IR.EFold ({ IR.fold_coll = IR.TxRefInputs; IR.fold_acc_ty = opt_ty;
                IR.fold_acc_init = IR.EMakeVariant (opt_ty, 1, [], sp);
                IR.fold_acc = acc; IR.fold_elem = elem;
                IR.fold_index = idxv; IR.fold_pred = Some pays;
                IR.fold_body = body }, sp)
  in
  with_option sp IR.TOpaqueData found IR.TOpaqueData
    ("reference input " ^ sel.ri_name ^ " not found") (fun d -> d)

(* Bind the selected reference inputs in [entries] around [body_of],
   in declaration order, threading each decoded datum variable into
   the environment the body is lowered with. *)
let wrap_ref_inputs (env : env) (entries : ref_input_sel list) (loc : Ast.loc)
    (body_of : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  let rec go env entries =
    match entries with
    | [] -> body_of env
    | sel :: rest ->
        let raw = selected_ref_input_data env sel loc in
        let var = fresh "refin" in
        let value =
          if sel.ri_shape_ty = IR.TOpaqueData then raw
          else IR.EUnop (IR.DecodeData sel.ri_shape_ty, raw, sp)
        in
        IR.ELet (var, sel.ri_shape_ty, value,
                 go { env with ref_vars = (upper sel.ri_name, var) :: env.ref_vars } rest,
                 sp)
  in
  go env entries

let ref_inputs_read (ctx : ctx) (reads : string list) : ref_input_sel list =
  List.filter
    (fun (s : ref_input_sel) ->
      match s.ri_desc with
      | Some d -> reads_any (desc_leaf_names d) reads
      | None -> List.mem (upper s.ri_name) reads)
    ctx.ref_inputs

let rec stmts_ss (env : env) (result_ty : IR.ty) (stmts : statement node list)
    (cont : env -> IR.expr) : IR.expr =
  match stmts with
  | [] -> cont env
  | [ s ] -> stmt_ss env result_ty s cont
  | s :: rest ->
      let live_s = stmts_reads env.ctx.cond_names rest @ env.ctx.storage_reads rest @ env.live_after in
      stmt_ss { env with tail_ok = false; live_after = live_s } result_ty s
        (fun env' ->
          stmts_ss { env' with tail_ok = env.tail_ok; live_after = env.live_after }
            result_ty rest cont)

and stmt_ss (env : env) (result_ty : IR.ty) (s : statement node)
    (cont : env -> IR.expr) : IR.expr =
  let loc = s.loc in
  let sp = sp_of loc in
  match s.node with
  | MoveStmt (src, dest)
  | MoveDisclosureStmt (src, dest) ->
      let v =
        (* An untyped Data receiver preserves the storage kind of a
           REDEFINES window, including a slice of a numeric item. *)
        match src.node, dest with
        | op, OpIdentifier name when
            Option.fold ~none:false ~some:(fun (_, slot) -> name = slot) env.goback_ctx ->
            returning_value env op loc
        | OpIdentifier alias, (OpArrayAccess (d, _) | OpIdentifier d)
          when (match find_ws env.ctx d with
                | Some {wty = IR.TOpaqueData | IR.TList IR.TOpaqueData; _} -> true
                | _ -> false) ->
            (match find_alias env.ctx alias with
             | Some (_, (i, ty, _, _, _, window)) when IR.is_int_like ty ->
                 let leaf = List.nth env.ctx.ws i in
                 let base = ident_value env leaf.wname loc in
                 { base with oexpr = overlay_window_read sp base.oexpr ty ty window loc }
             | _ -> operand_value env src.node loc)
        | _ -> operand_value env src.node loc
      in
      (match dest_group_name env.ctx dest with
       | Some gname ->
           if move_source_is_data env src.node v then
             raise
               (Cabol_cps.Transform_error.Error
                  (Cabol_cps.Transform_error.StringRule
                     ( loc,
                       "CBL-85",
                       Printf.sprintf
                         "cannot MOVE a USAGE DATA value into the group %s; \
                          MOVE it into a USAGE DATA item or a PIC field."
                         gname )))
           else cont env
       | None ->
           let v = match src.node, dest, v.oty with
             | OpIdentifier group, OpIdentifier receiver, IR.TList ty
               when Option.is_some (ws_group_desc env.ctx group) &&
                    Option.fold ~none:false ~some:(fun d -> IR.is_bytes_like d.wty)
                      (find_ws env.ctx receiver) ->
                 (* A group with an OCCURS member starts with the first
                    element of its leading column. Preserve its PIC. *)
                 let first = head_list_value sp v.oexpr ty "empty group column" in
                 if IR.is_int_like ty then
                   let width = List.find_map (fun (leaf : ws_leaf) ->
                     if List.exists (same_name group) leaf.wpath then
                       Option.bind (find_desc_for_name env.ctx leaf.wname)
                         (fun d -> Option.map pic_display_length d.picture)
                     else None) env.ctx.ws |> Option.value ~default:1 in
                   { oexpr = lane37_digits_expr env {v with oexpr=first;oty=ty} width loc;
                     oty = IR.TBytes; oscale = 0 }
                 else {v with oexpr=first; oty=ty}
             | _ -> v
           in
           assign_ss env dest
             (unsigned_abs_for_dest env.ctx dest sp v)
             loc cont)
  | MoveCorresponding (srcg, dstg, disclosure) ->
      if disclosure then
        fallback loc "MOVE CORRESPONDING WITH DISCLOSURE"
      else begin
        let pairs = corr_pairs env.ctx.prog loc srcg dstg in
        let assigns =
          List.map
            (fun (src_leaf, dst_leaf, rel) ->
              (OpQualifiedMulti (dst_leaf, rel @ [ dstg ]),
               qualified_value env src_leaf (rel @ [ srcg ]) loc))
            pairs
        in
        let rec go env assigns cont =
          match assigns with
          | [] -> cont env
          | (OpQualifiedMulti (name, quals) as dst_leaf, v) :: tl ->
              let next e = go e tl cont in
              (match find_ws_qualified env.ctx name quals with
               | Some ({woccurs = Some _; _} as leaf)
                 when not (IR.equal_ty leaf.wty v.oty) ->
                   array_assign_ss env (leaf_key env.ctx leaf) [OpInteger 1]
                     (unsigned_abs_for_dest env.ctx dst_leaf sp v)
                     loc next
               | _ ->
                   assign_ss env dst_leaf
                     (unsigned_abs_for_dest env.ctx dst_leaf sp v)
                     loc next)
          | _ -> assert false
        in
        go env assigns cont
      end
  | AddStmt r ->
      arith_assign_ss env `Add r.source.node r.dest loc r.rounded
        r.on_size_error r.not_on_size_error result_ty stmts_ss cont
  | SubtractStmt r ->
      arith_assign_ss env `Sub r.source.node r.dest loc r.rounded
        r.on_size_error r.not_on_size_error result_ty stmts_ss cont
  | ComputeStmt r ->
      (* Bare exact routing (legacy lane 86 r33/r36): a division
         anywhere, a scaled operand, or a scaled receiver routes the
         statement through the exact intermediate truncated once at
         the store; a single top-level integer division over
         division-free operands into signed integer receivers keeps
         the classic lowering (value-identical). *)
      let bare_need_exact =
        let rec has_divide (ae : arithmetic_expr node) : bool =
          match ae.node with
          | AEBinary (_, Divide, _) -> true
          | AEBinary (l, _, rr) -> has_divide l || has_divide rr
          | AEOperand _ | AELengthOf _ -> false
        in
        let rec expr_scale (ae : arithmetic_expr node) : int =
          match ae.node with
          | AEBinary (l, _, rr) -> max (expr_scale l) (expr_scale rr)
          | AEOperand op ->
              (try (operand_value env op loc).oscale with Fallback _ -> 0)
          | AELengthOf _ -> 0
        in
        let recv_rt d =
          match find_ws env.ctx d with
          | Some leaf when IR.is_int_like leaf.wty ->
              (try receiver_rounding env loc "COMPUTE" d leaf.wscale
               with Fallback _ -> (0, 0, true))
          | _ -> (0, 0, true)
        in
        let dests_all = r.dest :: r.extra_dests in
        let es = expr_scale r.expr in
        let hd = has_divide r.expr in
        let single_int_divide =
          es = 0
          && (match r.expr.node with
              | AEBinary (l, Divide, rr) ->
                  (not (has_divide l)) && not (has_divide rr)
              | _ -> false)
          && List.for_all
               (fun d ->
                 let s, t, _ = recv_rt d in
                 s = 0 && t = 0
                 && (match find_ws env.ctx d with
                     | Some leaf ->
                         (match size_bound_opt_of_name env.ctx d leaf.wscale with
                          | Some b -> b.sb_signed
                          | None -> true)
                     | None -> true))
               dests_all
        in
        (hd || es > 0
         || List.exists
              (fun d -> let s, t, _ = recv_rt d in s <> 0 || t <> 0)
              dests_all)
        && not single_int_divide
      in
      if r.on_size_error <> None || r.not_on_size_error <> None then begin
        (* ROUNDED receivers are checked (and stored) on their
           rounded value; unrounded co-receivers keep the exact
           value truncated once at their own scale (legacy
           recv_rvals `Trunc, with the unsigned-receiver abs rule).
           The exact intermediate is bound once around the joined
           arms (see [joined] below). *)
        let has_rounded =
          r.dest_rounded || List.exists (fun b -> b) r.extra_rounded
        in
        let recv_flags = r.dest_rounded :: r.extra_rounded in
        let flag_of i =
          try List.nth recv_flags i with _ -> false
        in
        let exn_v = fresh "exnum" and exd_v = fresh "exden" in
        let ex_num, ex_den =
          if has_rounded then
            let n, d, _ = arith_exact env r.expr in
            (n, d)
          else (IR.EInt (Z.zero, sp), IR.EInt (Z.one, sp))
        in
        let dests = r.dest :: r.extra_dests in
        let v = arith_value env r.expr in
        let nonzero =
          if has_rounded then begin
            let rec exact_divisors (ae : arithmetic_expr node) :
                IR.expr list =
              match ae.node with
              | AEBinary (l, Divide, rr) ->
                  let n, _, _ = arith_exact env rr in
                  n :: (exact_divisors l @ exact_divisors rr)
              | AEBinary (l, _, rr) ->
                  exact_divisors l @ exact_divisors rr
              | AEOperand _ | AELengthOf _ -> []
            in
            List.map
              (fun n ->
                IR.EBinop (IR.Neq, n, IR.EInt (Z.zero, sp), sp))
              (exact_divisors r.expr)
          end else begin
            let rec divisors (ae : arithmetic_expr node) : oval list =
              match ae.node with
              | AEBinary (l, Divide, rr) ->
                  arith_value env rr :: (divisors l @ divisors rr)
              | AEBinary (l, _, rr) -> divisors l @ divisors rr
              | AEOperand _ | AELengthOf _ -> []
            in
            List.map
              (fun dv ->
                IR.EBinop (IR.Neq, dv.oexpr, IR.EInt (Z.zero, sp), sp))
              (divisors r.expr)
          end
        in
        let dest_info =
          List.mapi
            (fun i d ->
              match find_ws env.ctx d with
              | None ->
                  fallback loc
                    (Printf.sprintf
                       "[CBL-86] COMPUTE ON SIZE ERROR receiver %s is not a \
                        WORKING-STORAGE leaf"
                       d)
              | Some leaf ->
                  let bound =
                    size_bound_of_name env.ctx loc "COMPUTE" d leaf.wscale
                  in
                  let rescaled =
                    if has_rounded then begin
                      let slots, tens, signed =
                        receiver_rounding env loc "COMPUTE" d leaf.wscale
                      in
                      let is_r = flag_of i in
                      exact_round_expr sp
                        (IR.EVar (exn_v, sp)) (IR.EVar (exd_v, sp))
                        slots tens is_r
                        ((not is_r) && not signed)
                    end else
                      rescale_int v.oexpr v.oscale leaf.wscale sp
                  in
                  (d, leaf, bound, rescaled))
            dests
        in
        let fits =
          List.map
            (fun (_, _, bound, rescaled) ->
              if has_rounded then size_fit_expr_rounded sp rescaled bound
              else size_fit_expr sp rescaled bound)
            dest_info
        in
        (* The fit expressions embed the result (and any division),
           so they are evaluated only inside the nonzero-divisor
           branch: a zero divisor routes to the ON body (or faults
           for NOT-only) without ever evaluating the quotient. *)
        let fit_guard =
          List.fold_left
            (fun acc e -> IR.EBinop (IR.And, acc, e, sp))
            (IR.EBool (true, sp))
            fits
        in
        let nonzero_all =
          List.fold_left
            (fun acc e -> IR.EBinop (IR.And, acc, e, sp))
            (IR.EBool (true, sp))
            nonzero
        in
        let handler_stmts =
          (match r.on_size_error with Some ss -> ss | None -> [])
          @ (match r.not_on_size_error with Some ss -> ss | None -> [])
        in
        let mods =
          size_join_mods env (List.map upper dests) handler_stmts
        in
        let jty = join_ty_of env.ctx mods in
        let env_b =
          { env with at_top = false; tail_ok = false; exit_ok = false }
        in
        (* Per-receiver stores (legacy lane 86): a fitting receiver
           stores even on the overflow arm, an overflowing receiver
           keeps its old value (or the truncated value for NOT-only),
           and the ON body runs when any receiver overflows. The
           overflow arm binds each receiver to its conditional value
           so handler reads see the stored/preserved mix. *)
        let fit_stores =
          List.map
            (fun (_, _, bound, rescaled) ->
              size_fit_store_expr sp rescaled bound)
            dest_info
        in
        let store_each (expr_of : int -> (string * ws_leaf * size_bound * IR.expr) -> IR.expr) env0 cont =
          let rec go env ds i cont =
            match ds with
            | [] -> cont env
            | ((d, leaf, _, _) as info) :: tl ->
                assign_ss env (OpIdentifier d)
                  { oexpr = expr_of i info; oty = IR.TInt; oscale = leaf.wscale }
                  loc (fun e -> go e tl (i + 1) cont)
          in
          go env0 dest_info 0 cont
        in
        let fit_arm =
          with_arr_cache_saved env (fun () ->
            store_each (fun i _ -> List.nth fit_stores i) env (fun env' ->
              match r.not_on_size_error with
              | Some ss ->
                  stmts_ss
                    { env' with
                      at_top = false; tail_ok = false; exit_ok = false }
                    jty ss (fun e -> build_join e mods sp)
              | None -> build_join env' mods sp))
        in
        let ovf_arm =
          with_arr_cache_saved env (fun () ->
            match r.on_size_error with
            | Some ss ->
                store_each
                  (fun i (d, leaf, _, _) ->
                    let cur_e =
                      match vals_lookup env d with
                      | Some (e, _, _) -> e
                      | None ->
                          fallback loc
                            (Printf.sprintf
                               "[CBL-86] COMPUTE ON SIZE ERROR receiver %s has no current value"
                               d)
                    in
                    ignore leaf;
                    IR.EIf (List.nth fits i, List.nth fit_stores i, cur_e, sp))
                  env_b (fun e0 ->
                    stmts_ss
                      { e0 with at_top = false; tail_ok = false; exit_ok = false }
                      jty ss (fun e -> build_join e mods sp))
            | None ->
                (* NOT-only: per-receiver truncated stores for the
                   overflowing receivers, NOT body skipped. *)
                store_each
                  (fun i (_, _, bound, rescaled) ->
                    IR.EIf (List.nth fits i, List.nth fit_stores i,
                      size_trunc_expr sp rescaled bound, sp))
                  env (fun e -> build_join e mods sp))
        in
        let zero_arm =
          with_arr_cache_saved env (fun () ->
            match r.on_size_error with
            | Some ss ->
                stmts_ss env_b jty ss (fun e -> build_join e mods sp)
            | None ->
                IR.EReject
                  ( jty,
                    "CBL-CIR: division by zero in COMPUTE ON SIZE ERROR",
                    sp ))
        in
        let joined0 =
          IR.EIf (nonzero_all,
            IR.EIf (fit_guard, fit_arm, ovf_arm, sp), zero_arm, sp)
        in
        let joined =
          if has_rounded then
            IR.ELet
              ( exn_v, IR.TInt, ex_num,
                IR.ELet (exd_v, IR.TInt, ex_den, joined0, sp), sp )
          else joined0
        in
        rebind_ss env mods joined cont sp
      end
      else if
        r.dest_rounded || List.exists (fun b -> b) r.extra_rounded
        || bare_need_exact
      then begin
        (* Bare ROUNDED COMPUTE: the exact intermediate, rounded
           once per ROUNDED receiver at its own scale; unrounded
           co-receivers store the exact value truncated once at
           their scale (legacy bare rounded_bare / recv_rvals).
           Non-integer receivers keep the classic value unless
           flagged ROUNDED, which refuses precisely. *)
        let recv_flags = r.dest_rounded :: r.extra_rounded in
        let flag_of i =
          try List.nth recv_flags i with _ -> false
        in
        let dests = r.dest :: r.extra_dests in
        let ex_num, ex_den, _ = arith_exact env r.expr in
        let exn_v = fresh "exnum" and exd_v = fresh "exden" in
        let classic_v = arith_value env r.expr in
        let rec go env ds i cont =
          match ds with
          | [] -> cont env
          | d :: tl ->
              let is_r = flag_of i in
              let store oval =
                assign_ss env (OpIdentifier d) oval loc
                  (fun e -> go e tl (i + 1) cont)
              in
              (match find_ws env.ctx d with
               | Some leaf when IR.is_int_like leaf.wty ->
                   let slots, tens, signed =
                     receiver_rounding env loc "COMPUTE" d leaf.wscale
                   in
                   let val_e =
                     exact_round_expr sp
                       (IR.EVar (exn_v, sp)) (IR.EVar (exd_v, sp))
                       slots tens is_r
                       ((not is_r) && not signed)
                   in
                   let val_e =
                     if is_r then val_e
                     else size_bare_store_expr sp env d leaf.wscale val_e
                   in
                   store { oexpr = val_e; oty = IR.TInt; oscale = slots }
               | Some _ ->
                   if is_r then
                     fallback loc
                       (Printf.sprintf
                          "COMPUTE ROUNDED receiver %s is not a numeric leaf" d)
                   else store classic_v
               | None ->
                   begin
                     let sc =
                       match vals_lookup env d with
                       | Some (_, ty, s) when IR.is_int_like ty -> s
                       | _ -> classic_v.oscale
                     in
                     let val_e =
                       exact_round_expr sp
                         (IR.EVar (exn_v, sp)) (IR.EVar (exd_v, sp))
                         sc 0 is_r false
                     in
                     store { oexpr = val_e; oty = IR.TInt; oscale = sc }
                   end)
        in
        IR.ELet
          ( exn_v, IR.TInt, ex_num,
            IR.ELet
              ( exd_v, IR.TInt, ex_den, go env dests 0 cont, sp ),
            sp )
      end
      else begin
        let v = arith_value env r.expr in
        let dests = r.dest :: r.extra_dests in
        let rec go env ds cont =
          match ds with
          | [] -> cont env
          | d :: tl ->
              let oval =
                match find_ws env.ctx d with
                | Some leaf when IR.is_int_like leaf.wty ->
                    let rescaled =
                      rescale_int v.oexpr v.oscale leaf.wscale sp
                    in
                    { oexpr =
                        size_bare_store_expr sp env d leaf.wscale rescaled;
                      oty = IR.TInt; oscale = leaf.wscale }
                | _ -> v
              in
              assign_ss env (OpIdentifier d) oval loc (fun e -> go e tl cont)
        in
        go env dests cont
      end
  | IfStmt r ->
      let cond = cond_value env r.condition in
      let else_stmts = match r.else_stmts with Some es -> es | None -> [] in
      let ot = seq_outcome_of env.ctx [] r.then_stmts in
      let oe =
        match r.else_stmts with
        | Some es -> seq_outcome_of env.ctx [] es
        | None -> OFall
      in
      let both_exit = ot <> OFall && oe <> OFall in
      if (env.tail_ok
           || (env.exit_ok && both_exit)
           || (env.at_top && terminating_stmts r.then_stmts
               && (match r.else_stmts with Some es -> terminating_stmts es | None -> false)))
         && result_ty = IR.TUnit && not env.in_fn then begin
        let env_b = { env with at_top = false; tail_ok = true; exit_ok = true } in
        let cont_t : env -> IR.expr = fun _ -> IR.EUnit sp in
        let then_e = with_arr_cache_saved env (fun () -> stmts_ss env_b IR.TUnit r.then_stmts cont_t) in
        let else_e =
          match r.else_stmts with
          | Some _ -> with_arr_cache_saved env (fun () -> stmts_ss env_b IR.TUnit else_stmts cont_t)
          | None -> IR.EUnit sp
        in
        IR.EIf (cond, then_e, else_e, sp) |> fun e -> ignore cont; e
      end else if
        (not env.in_fn) && result_ty = IR.TUnit
        && (((ot = OAccept || ot = OExit) && oe = OFall)
            || ((oe = OAccept || oe = OExit) && ot = OFall))
      then begin
        (* One branch always accepts (halting the whole validator);
           the other falls through to the real continuation. Lower
           the falling branch with the continuation rebound inside
           it, and the accepting branch in exit position. Exactly
           one continuation copy is introduced. *)
        let mods = branch_mods env (r.then_stmts @ else_stmts) in
        let jty = join_ty_of env.ctx mods in
        let env_exit = { env with at_top = false; tail_ok = true; exit_ok = true } in
        let env_fall = { env with at_top = false; tail_ok = false; exit_ok = false } in
        let cont_join : env -> IR.expr = fun e -> build_join e mods sp in
        let lower_exit ss =
          with_arr_cache_saved env
            (fun () -> stmts_ss env_exit IR.TUnit ss (fun _ -> IR.EUnit sp))
        in
        let lower_fall ss =
          rebind_ss env mods
            (with_arr_cache_saved env (fun () -> stmts_ss env_fall jty ss cont_join))
            cont sp
        in
        if ot <> OFall then IR.EIf (cond, lower_exit r.then_stmts, lower_fall else_stmts, sp)
        else IR.EIf (cond, lower_fall r.then_stmts, lower_exit else_stmts, sp)
      end else begin
        let mods = branch_mods env (r.then_stmts @ else_stmts) in
        let jty = join_ty_of env.ctx mods in
        let env_b = { env with at_top = false; tail_ok = false; exit_ok = false } in
        let cont_join : env -> IR.expr = fun e -> build_join e mods sp in
        let then_e = with_arr_cache_saved env (fun () -> stmts_ss env_b jty r.then_stmts cont_join) in
        let else_e =
          match r.else_stmts with
          | Some _ -> with_arr_cache_saved env (fun () -> stmts_ss env_b jty else_stmts cont_join)
          | None -> build_join env_b mods sp
        in
        rebind_ss env mods (IR.EIf (cond, then_e, else_e, sp)) cont sp
      end
  | EvaluateStmt r -> evaluate_ss env result_ty r.expr r.when_clauses r.when_other loc cont
  | EvaluateMatchingStmt r ->
      evaluate_matching_ss env result_ty r.scrutinee r.arms r.when_other loc cont
  | PerformStmt p -> perform_ss env result_ty p loc cont
  | CallStmt c -> call_ss env result_ty c loc cont
  | ValidateStmt (ValidateSignature id) ->
      require_context env.ctx.prog loc;
      validate_signature_ss env result_ty id loc cont
  | ValidateStmt (ValidateTimeAfter id) ->
      let v = qualified_ident_value env id loc in
      fence_ss env result_ty IR.StartsAfter v "CBL-CIR: validity start not after deadline" loc cont
  | ValidateStmt (ValidateTimeBefore id) ->
      let v = qualified_ident_value env id loc in
      fence_ss env result_ty IR.EndsBefore v "CBL-CIR: validity range does not end before deadline" loc cont
  | ValidateStmt (ValidateRangeEndAfter id) ->
      let v = qualified_ident_value env id loc in
      require_ss env result_ty
        (IR.EBinop (IR.Gt, IR.EEndpoint (`Upper, sp), as_int_value v 0 loc, sp))
        "CBL-CIR: validity range end not after bound" loc cont
  | ValidateStmt (ValidateSignatureThreshold r) ->
      (match r.threshold_present_flags with
       | Some flags
         when List.length flags <> List.length r.threshold_signers ->
           fallback loc
             "VALIDATE SIGNATURES WHERE list must have the same length as the signer list"
       | Some flags -> begin
           (* Presence-flag form (legacy transform_validate): a flag
              of 1 enables its signer claim — an enabled signer with
              no transaction signatory rejects ("signature not
              found") even at threshold zero; a disabled flag counts
              zero without consulting the signatories. The enabled
              count must reach the threshold. Mirrors the
              COUNT-SIGNATURES-IN intrinsic. *)
           let signer_vals =
             List.map (fun id -> qualified_ident_value env id loc)
               r.threshold_signers
           in
           let flag_vals =
             List.map (fun id -> ident_value env id loc) flags
           in
           let zero = IR.EInt (Z.zero, sp) and one = IR.EInt (Z.one, sp) in
           let signers =
             IR.EUnop (IR.DecodeData (IR.TList IR.TOpaqueData),
               encode_data (IR.ETxSignatories sp) (IR.TList IR.TBytes) sp, sp)
           in
           let rec count = function
             | [] -> zero
             | (present, signer) :: rest ->
                 let enabled =
                   IR.EBinop (IR.Eq, as_int_value present 0 loc, one, sp)
                 in
                 let signed =
                   IR.EListMem (data_of_oval signer sp, signers, sp)
                 in
                 let checked =
                   IR.EIf (signed, one,
                     IR.EReject (IR.TInt, "CBL-CIR: signature not found", sp), sp)
                 in
                 IR.EBinop (IR.Add, IR.EIf (enabled, checked, zero, sp),
                            count rest, sp)
           in
           let need_e =
             as_int_value (operand_value env r.threshold_at_least loc) 0 loc
           in
           let lv = fresh "thrn" in
           IR.ELet (lv, IR.TInt, count (List.combine flag_vals signer_vals),
                    require_ss env result_ty
                      (IR.EBinop (IR.Gte, IR.EVar (lv, sp), need_e, sp))
                      "CBL-CIR: signature threshold not met" loc cont, sp)
         end
       | None -> begin
        let signer_vals = List.map (fun id -> qualified_ident_value env id loc) r.threshold_signers in
        let acc = fresh "thr" and elem = fresh "threl" and idxv = fresh "thri" in
        let is_signer =
          List.fold_left
            (fun acc_e v ->
              let signer = IR.EVar (elem, sp) in
              let cmp =
                if IR.is_bytes_like v.oty then
                  IR.EBinop (IR.Eq, signer, bytes_coerce sp v.oexpr v.oty IR.TBytes, sp)
                else
                  IR.EBinop (IR.Eq, encode_data signer IR.TBytes sp, data_of_oval v sp, sp)
              in
              match acc_e with None -> Some cmp | Some c -> Some (IR.EBinop (IR.Or, c, cmp, sp)))
            None signer_vals
        in
        let present = match is_signer with Some c -> c | None -> IR.EBool (false, sp) in
        let body =
          IR.EIf (present,
                  IR.EBinop (IR.Add, IR.EVar (acc, sp), IR.EInt (Z.one, sp), sp),
                  IR.EVar (acc, sp), sp)
        in
        let fold =
          IR.EFold ({ IR.fold_coll = IR.TxSignatories; IR.fold_acc_ty = IR.TInt;
                      IR.fold_acc_init = IR.EInt (Z.zero, sp);
                      IR.fold_acc = acc; IR.fold_elem = elem;
                      IR.fold_index = idxv; IR.fold_pred = None;
                      IR.fold_body = body }, sp)
        in
        let need_e = as_int_value (operand_value env r.threshold_at_least loc) 0 loc in
        let lv = fresh "thrn" in
        IR.ELet (lv, IR.TInt, fold,
                 require_ss env result_ty
                   (IR.EBinop (IR.Gte, IR.EVar (lv, sp), need_e, sp))
                   "CBL-CIR: signature threshold not met" loc cont, sp)
      end)
  | AssertStmt a -> assert_ss env result_ty None a loc cont
  | RejectStmt msg ->
      IR.EReject (result_ty, (match msg with Some m -> m | None -> "REJECT"), sp)
  | RejectTransactionStmt r ->
      IR.EReject (result_ty, r.reject_code, sp)
  | (AcceptStmt | GobackStmt None) when not env.in_fn && Option.is_some env.goback_ctx ->
      let gf, _ = Option.get env.goback_ctx in
      assign_ss env (OpIdentifier gf)
        { oexpr = IR.EInt (Z.of_int 2, sp); oty = IR.TInt; oscale = 0 } loc cont
  | GobackStmt (Some op) when not env.in_fn && Option.is_some env.goback_ctx ->
      (* Inlined paragraph body inside a carrying loop: record the
         halt in the loop carrier instead of emitting EHalt in the
         recursive helper. The enclosing loop stops on the flag and
         its outermost resume emits the halt with the value. *)
      let gf, gv = Option.get env.goback_ctx in
      let v = returning_value env op loc in
      assign_ss env (OpIdentifier gf)
        { oexpr = IR.EInt (Z.one, sp); oty = IR.TInt; oscale = 0 } loc
        (fun e1 -> assign_ss e1 (OpIdentifier gv) v loc cont)
  | GobackStmt (Some op) when not env.in_fn && result_ty = IR.TUnit ->
      IR.EHalt ((returning_value env op loc).oexpr, sp)
  | GobackStmt _ ->
      (* Legacy [THalt]: GOBACK halts the whole validator successfully
         wherever it executes above the top-level sequence as well as
         in it. In a paragraph fn copy (dead once PERFORM sites inline
         halting paragraphs; see [perform_ss]) keep the local-return
         shape so the copy still typechecks. *)
      if (not env.in_fn) && env.exit_ok && result_ty = IR.TUnit then IR.EUnit sp
      else if env.in_fn then
        (match env.ret_build with
         | Some build -> build env
         | None -> fallback loc "GOBACK without a paragraph return context")
      else if env.at_top && result_ty = IR.TUnit then IR.EUnit sp
      else fallback loc "GOBACK below the top-level sequence"
  | AcceptStmt ->
      if (not env.in_fn) && (env.exit_ok || env.tail_ok || env.at_top) && result_ty = IR.TUnit then IR.EUnit sp
      else if env.in_fn then
        (* Paragraph fn copies of halting paragraphs are never called:
           every PERFORM site inlines them (see [perform_ss]), and the
           entry paragraph's copy is likewise uncalled. The copy must
           still typecheck, so emit a type-correct reject placeholder
           typed at the enclosing result type (fail-closed if ever
           reached). *)
        IR.EReject (result_ty, "CBL-CIR: accept (paragraph fn copy)", sp)
      else fallback loc "ACCEPT below the top-level sequence"
  | DisplayStmt op ->
      let arg = operand_value env op loc in
      IR.ELet (fresh "display", IR.TUnit,
               IR.EUnop (IR.TraceValue "DISPLAY", arg.oexpr, sp), cont env, sp)
  | ContinueStmt -> cont env
  | StringStmt s -> string_ss env result_ty s loc cont
  | UnstringStmt u -> unstring_ss env result_ty u loc cont
  | InspectStmt { target; tallying; for_what } ->
      inspect_target env s target loc;
      (match for_what with
       | (InspectAll id | InspectIdentifier id)
          when IR.is_bytes_like (ident_value env target loc).oty ->
           inspect_operand env loc "search operand" (OpIdentifier id)
       | _ -> ());
      inspect_ss env result_ty target tallying for_what loc cont
  | InspectReplacingStmt { target; replacing; search; replacement } ->
      inspect_target env s target loc;
      inspect_operand env loc "search operand" search;
      inspect_operand env loc "replacement" replacement;
      inspect_replacing_ss env result_ty target replacing search replacement loc cont
  | SetStmt (SetIndex (name, op)) ->
      assign_ss env (OpIdentifier name) (operand_value env op loc) loc cont
  | SetStmt (SetCondition (name, flag)) ->
      (match condition_parents env.ctx.cond_names name with
       | [field, value] ->
           let target = ident_value env field loc in
           let rhs =
             if IR.is_bytes_like target.oty then
               { oexpr = IR.EBytes (Bytes.of_string (if flag then value else ""), sp);
                 oty = IR.TBytes; oscale = 0 }
             else
               match int_of_string_opt value with
               | Some n ->
                   { oexpr = IR.EInt (Z.of_int (if flag then n else 0), sp);
                     oty = IR.TInt; oscale = 0 }
               | None -> fallback loc "non-numeric condition value on numeric parent"
           in
           assign_ss env (OpIdentifier field) rhs loc cont
       | [] ->
           (match find_ws env.ctx name with
            | Some {wty = IR.TList ty; woccurs = Some _; _} when IR.is_int_like ty ->
                array_assign_ss env name [OpInteger 1]
                  {oexpr = IR.EInt ((if flag then Z.one else Z.zero), sp);
                   oty = IR.TInt; oscale = 0} loc cont
            | _ -> fallback loc ("unknown condition-name " ^ name))
       | _ -> fallback loc ("ambiguous condition-name " ^ name))
  | SearchStmt search ->
      let varying_loc =
        match List.find_opt (fun (st, _) -> st == s) env.ctx.prog.write_span_stmts with
        | Some (_, first :: _) -> first
        | _ -> loc
      in
      search_ss env result_ty search ~varying_loc loc cont
  | ExitPerformStmt ->
      fallback loc
        "EXIT PERFORM is only supported directly inside an inline \
         PERFORM loop body"
  | ExitPerformCycleStmt ->
      Cabol_cps.Transform_error.raise_located (Some loc)
        "EXIT PERFORM CYCLE is only supported directly inside an \
         inline PERFORM loop body"
  | ExitCircuitStmt -> fallback loc "EXIT CIRCUIT"

and search_ss (env : env) (result_ty : IR.ty) (s : search_stmt) ~varying_loc
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  let is_all = match s with SearchAll _ -> true | SearchBasic _ -> false in
  let table_name, varying, when_clauses, at_end =
    match s with
    | SearchBasic { table_name; varying; at_end; when_clauses } ->
        (table_name, varying, when_clauses, at_end)
    | SearchAll { table_name; at_end; when_clause } ->
        (* SEARCH ALL ignores the entry index (ISO 2002 14.8.33.3
           format 2): the ALL path always scans from position 1. *)
        (table_name, None, [ when_clause ], at_end)
  in
  let ctx = env.ctx in
  (* Resolve the table descriptor in WORKING-STORAGE first, then in
     LINKAGE (legacy [first_indexed_by_name_entries] order). The scan
     unrolls over the static OCCURS count for leaf and group tables
     alike: WHEN conditions read the elements through the ordinary
     subscript machinery, so only the count and the INDEXED BY name
     are needed here. Dynamic or absent OCCURS keeps the precise
     refusal (the unbounded case). *)
  let rec find_desc_in entries name =
    List.find_map
      (fun (e : data_entry node) ->
        match e.node with
        | ConditionName _ -> None
        | DataDescription d ->
            if same_name d.name name then Some d
            else find_desc_in d.subordinates name)
      entries
  in
  let find_desc_any name =
    match find_desc_in ctx.prog.data.node.working_storage name with
    | Some _ as found -> found
    | None ->
        List.find_map (fun (_, _, entries) -> find_desc_in entries name)
          ctx.prog.data.node.linkage_records
  in
  let find_linkage_desc name =
    List.find_map (fun (_, _, entries) -> find_desc_in entries name)
      ctx.prog.data.node.linkage_records
  in
  let is_index_name_any name =
    let rec scan entries =
      List.exists
        (fun (e : data_entry node) ->
          match e.node with
          | ConditionName _ -> false
          | DataDescription d ->
              (match d.occurs with
               | Some (_, Some idx) -> same_name idx name
               | _ -> false)
              || scan d.subordinates)
        entries
    in
    scan ctx.prog.data.node.working_storage
    || List.exists (fun (_, _, entries) -> scan entries)
         ctx.prog.data.node.linkage_records
  in
  let table_desc = find_desc_any table_name in
  let n, indexed_by =
    match table_desc with
    | Some d when not d.occurs_dynamic ->
        (match d.occurs with
         | Some (count, idx) -> (count, idx)
         | None -> (
             (* REDEFINES alias of a fixed OCCURS WORKING-STORAGE leaf *)
             match find_alias ctx table_name with
             | Some (_, (widx, _, _, _, _, _))
               when List.nth ctx.ws widx |> fun l -> l.woccurs <> None ->
                 (Option.get (List.nth ctx.ws widx).woccurs, None)
             | _ ->
                 (* A group wrapper can name a single fixed table. Do
                    not choose between multiple children or infer a
                    bound from a dynamic declaration. *)
                 match Linkage_role.groups d.subordinates with
                 | [{ occurs = Some (count, _); occurs_dynamic = false; _ }] ->
                     (count, None)
                 | [] when d.subordinates = [] ->
                     (* A scalar (non-OCCURS) table has no elements to
                        scan: SEARCH falls straight to AT END with the
                        VARYING name at its entry position 0. *)
                     (0, None)
                 | _ ->
                     fallback loc
                       (Printf.sprintf
                          "SEARCH requires a fixed OCCURS bound on %s" table_name)))
    | Some _ ->
        fallback loc
          (Printf.sprintf "SEARCH requires a fixed OCCURS bound on %s"
             table_name)
    | None -> (
        match find_ws ctx table_name with
        | Some l -> (
            match l.woccurs with
            | Some count -> (count, None)
            | None ->
                fallback loc
                  (Printf.sprintf
                     "SEARCH requires a fixed OCCURS bound on %s" table_name))
        | None ->
            fallback loc
              (Printf.sprintf "SEARCH over non-WORKING-STORAGE table %s"
                 table_name))
  in
  if n < 0 || n > 256 then
    fallback loc "SEARCH table exceeds the static unroll bound";
  (* Entry values (pre-SEARCH reads). A declared INDEXED BY name with
     no current binding reads 1, the legacy outermost index bind. *)
  let entry_expr_of name =
    match vals_lookup env name with
    | Some (e, ty, sc) when sc = 0 && IR.is_int_like ty -> Some e
    | Some _ -> None
    | None ->
        if find_ws ctx name <> None then
          try
            let v = ident_value env name loc in
            if v.oscale = 0 && IR.is_int_like v.oty then Some v.oexpr
            else None
          with Fallback _ -> None
        else None
  in
  let primary_entry =
    match indexed_by with
    | None -> None
    | Some idx -> (
        match entry_expr_of idx with
        | Some e -> Some e
        | None -> Some (IR.EInt (Z.one, sp)))
  in
  (* VARYING refusals and the parallel-offset rule (legacy lane 65
     B2/B5/N1): on an INDEXED BY table a VARYING name other than the
     table index must be declared; a LINKAGE numeric item refuses
     CBL-57 exactly where the offset rule would read its entry value
     (a WORKING-STORAGE namesake is a WORKING-STORAGE write). *)
  (match indexed_by, varying with
   | Some idx, Some v when not (same_name v idx) ->
       if
         find_ws ctx v = None && vals_lookup env v = None
         && not (is_index_name_any v)
       then
         (match find_desc_any v with
          | None ->
              lane37_refuse varying_loc "CBL-83"
                (Printf.sprintf
                   "%s is not declared (no DATA DIVISION item, INDEXED BY \
                    index, or flow-local binder spells it); SEARCH \
                    VARYING needs a declared data item or index name." v)
          | Some d -> (
              match find_linkage_desc v with
              | None -> ()
              | Some _ -> (
                  let numeric =
                    match d.picture with
                    | Some pic -> (parse_pic pic).pic_num <> None
                    | None ->
                        d.declared_type = Some DtInteger
                        || d.declared_type = Some DtPosixTime
                  in
                  if numeric then
                    lane37_refuse varying_loc "CBL-57"
                      (Printf.sprintf
                         "%s is a LINKAGE item (read-only transaction \
                          input); MOVE it into a WORKING-STORAGE item \
                          and write that." v))))
   | _ -> ());
  (* Parallel VARYING offset [voff = VARYING_entry - INDEX_entry],
     present exactly when the VARYING name reads as an integer at
     entry (flow-local/WS binding, any INDEXED BY name, else None
     keeps the legacy position-literal binding). *)
  let voff_expr =
    match indexed_by, varying, primary_entry with
    | Some idx, Some v, Some entry_e when not (same_name v idx) -> (
        match entry_expr_of v with
        | Some ve -> Some (IR.EBinop (IR.Sub, ve, entry_e, sp))
        | None ->
            if is_index_name_any v then
              Some (IR.EBinop (IR.Sub, IR.EInt (Z.one, sp), entry_e, sp))
            else None)
    | _ -> None
  in
  (* Stepped names (legacy [search_stepped_indices]): on an INDEXED
     BY table the stepped set is the VARYING name (or the table
     index), the table index, and the implicit [<table>_IDX] alias;
     without INDEXED BY it is the implicit alias plus a distinct
     VARYING name. *)
  let implicit_idx = table_name ^ "_IDX" in
  let stepped =
    match indexed_by with
    | None ->
        implicit_idx
        :: (match varying with
            | Some v when not (same_name v implicit_idx) -> [ v ]
            | _ -> [])
    | Some idx ->
        let base =
          match varying with Some v -> [ v ] | None -> [ idx ]
        in
        let base =
          if List.exists (same_name idx) base then base else base @ [ idx ]
        in
        if List.exists (same_name implicit_idx) base then base
        else base @ [ implicit_idx ]
  in
  let all_stmts =
    List.concat_map snd when_clauses @ at_end
  in
  let ws_mods = branch_mods env all_stmts in
  (* Stepped names written by an arm (e.g. SET GI inside a WHEN body)
     are flow locals, not WORKING-STORAGE mods: carry them in the
     same join so the continuation observes the arm's final value. *)
  let writes_all =
    List.concat_map
      (fun (st : statement node) -> stmt_writes ctx.table_indexes ctx.cond_names st.node)
      all_stmts
  in
  let extra_mods =
    List.filter_map
      (fun nm ->
        let up = upper nm in
        if
          List.mem up writes_all && List.mem up env.live_after && find_ws ctx nm = None
          && not (List.mem up ws_mods)
        then Some up
        else None)
      stepped
  in
  let join_names = ws_mods @ extra_mods in
  let all_term =
    List.for_all terminating_stmts (List.map snd when_clauses)
    && terminating_stmts at_end
  in
  let arm_outcomes =
    List.map (fun (_, ss) -> seq_outcome_of env.ctx [] ss) when_clauses
  in
  let at_end_outcome = seq_outcome_of env.ctx [] at_end in
  let all_exit =
    List.for_all (fun o -> o <> OFall) arm_outcomes && at_end_outcome <> OFall
  in
  let tail_mode =
    (not env.in_fn) && result_ty = IR.TUnit
    && (env.tail_ok || (env.at_top && all_term) || (env.exit_ok && all_exit))
  in
  (* Restructuring for always-exiting arms beside falling arms (see
     the EVALUATE case in [evaluate_ss]): a missing [AT END] is a
     falling arm ([[]] has outcome [OFall]), so exiting WHEN arms
     lower in exit position while the exhaustion fallthrough runs
     the real continuation. *)
  let restructure_s =
    (not env.in_fn) && result_ty = IR.TUnit && not tail_mode
    && (List.exists (fun o -> o = OAccept || o = OExit) arm_outcomes
        || at_end_outcome = OAccept || at_end_outcome = OExit)
    && (List.exists (fun o -> o = OFall) arm_outcomes || at_end_outcome = OFall)
  in
  let field_ty m =
    match find_ws ctx m with Some l -> l.wty | None -> IR.TInt
  in
  let field_name m =
    match find_ws ctx m with Some l -> l.wname | None -> m
  in
  let field_scale m =
    match find_ws ctx m with Some l -> l.wscale | None -> 0
  in
  let jty =
    if tail_mode then IR.TUnit
    else
      match join_names with
      | [] -> IR.TUnit
      | [ m ] -> field_ty m
      | _ ->
          IR.TRecord
            { name = "CBOL_JOIN"; constr_tag = 0;
              arity = IR.Exact_arity;
              fields = List.map (fun m -> (field_name m, field_ty m)) join_names }
  in
  let env_b =
    { env with at_top = false; tail_ok = tail_mode; exit_ok = tail_mode }
  in
  let join_value (e : env) m =
    match vals_lookup e m with
    | Some (v, _, _) -> v
    | None -> fallback loc ("SEARCH variable is unassigned: " ^ m)
  in
  let cont_join : env -> IR.expr =
    if tail_mode then (fun _ -> IR.EUnit sp)
    else
      fun e ->
        match join_names with
        | [] -> IR.EUnit sp
        | [ m ] -> join_value e m
        | _ ->
            IR.EMakeRecord (jty, List.map (join_value e) join_names, sp)
  in
  let rebind_join (base : env) (joined : IR.expr) (cont : env -> IR.expr) =
    List.iter (arr_cache_invalidate base) join_names;
    match join_names with
    | [] -> IR.ELet (fresh "j", IR.TUnit, joined, cont base, sp)
    | [ m ] ->
        let j = fresh "j" in
        IR.ELet (j, field_ty m, joined,
          cont (vals_set base m (IR.EVar (j, sp), field_ty m, field_scale m)), sp)
    | _ ->
        let j = fresh "join" in
        let names = List.map (fun _ -> fresh "jp") join_names in
        let env' =
          List.fold_left2
            (fun e m nm ->
              vals_set e m (IR.EVar (nm, sp), field_ty m, field_scale m))
            base join_names names
        in
        let lets =
          List.fold_right2
            (fun m nm acc ->
              let i = List.find_index (String.equal m) join_names |> Option.get in
              IR.ELet (nm, field_ty m, IR.EProject (IR.EVar (j, sp), i, sp), acc, sp))
            join_names names (cont env')
        in
        IR.ELet (j, jty, joined, lets, sp)
  in
  let restore_flags (e : env) : env =
    { e with at_top = env.at_top; tail_ok = env.tail_ok; exit_ok = env.exit_ok }
  in
  (* Value bound to a stepped name at scan position [pos]. *)
  let stepped_value nm pos =
    match voff_expr, varying with
    | Some vo, Some v when same_name nm v ->
        IR.EBinop (IR.Add, IR.EInt (Z.of_int pos, sp), vo, sp)
    | _ -> IR.EInt (Z.of_int pos, sp)
  in
  let bind_position pos e nm =
    let value = stepped_value nm pos in
    match find_desc_for_name env.ctx nm with
    | Some d when d.redefines <> None && d.name <> nm ->
        (* A case-distinct implicit position must not mask the declared
           alias when its exact spelling is used. *)
        {e with vals = (nm, value, IR.TInt, 0) :: e.vals}
    | _ -> vals_set e nm (value, IR.TInt, 0)
  in
  let env_at_pos pos =
    List.fold_left (bind_position pos)
      env_b stepped
  in
  (* A matched arm continues after the SEARCH with the stepped names
     holding the found position (plus the VARYING offset). *)
  let lower_arm env_pos ss =
    if tail_mode then
      with_arr_cache_saved env (fun () -> stmts_ss env_pos IR.TUnit ss (fun _ -> IR.EUnit sp))
    else if restructure_s && seq_outcome_of env.ctx [] ss <> OFall then
      with_arr_cache_saved env
        (fun () ->
          stmts_ss
            { env_pos with at_top = false; tail_ok = true; exit_ok = true }
            IR.TUnit ss (fun _ -> IR.EUnit sp))
    else
      rebind_join (restore_flags env_pos)
        (with_arr_cache_saved env (fun () -> stmts_ss env_pos jty ss cont_join))
        cont
  in
  (* Exhaustion env: the pinned env holds every stepped name at
     [n + 1] (plus offset); the plain env keeps the entry values. *)
  let env_pinned =
    List.fold_left (bind_position (n + 1))
      env_b stepped
  in
  let lower_at_end_with env_e =
    if tail_mode then
      with_arr_cache_saved env (fun () -> stmts_ss env_e IR.TUnit at_end (fun _ -> IR.EUnit sp))
    else if restructure_s && at_end_outcome <> OFall then
      with_arr_cache_saved env
        (fun () ->
          stmts_ss
            { env_e with at_top = false; tail_ok = true; exit_ok = true }
            IR.TUnit at_end (fun _ -> IR.EUnit sp))
    else
      rebind_join (restore_flags env_e)
        (with_arr_cache_saved env (fun () -> stmts_ss env_e jty at_end cont_join))
        cont
  in
  let exhausted =
    match indexed_by with
    | None -> lower_at_end_with (env_at_pos n)
    | Some _ when is_all -> lower_at_end_with env_pinned
    | Some _ -> (
        match primary_entry with
        | Some (IR.EInt (k, _)) ->
            if Z.compare k (Z.of_int n) <= 0 then lower_at_end_with env_pinned
            else lower_at_end_with env_b
        | Some entry_e ->
            IR.EIf
              ( IR.EBinop (IR.Lte, entry_e, IR.EInt (Z.of_int n, sp), sp),
                lower_at_end_with env_pinned,
                lower_at_end_with env_b, sp )
        | None -> lower_at_end_with env_b)
  in
  (* SEARCH (non-ALL) over an INDEXED BY table starts at the entry
     index: positions below it are guarded out. A literal entry is
     resolved statically; SEARCH ALL and non-indexed tables scan
     from 1 unguarded. *)
  let start_pos =
    match indexed_by, is_all, primary_entry with
    | Some _, false, Some (IR.EInt (k, _)) ->
        if Z.compare k (Z.of_int n) > 0 then n + 1
        else if Z.compare k Z.one <= 0 then 1
        else Z.to_int k
    | _ -> 1
  in
  let guard_entry =
    match indexed_by, is_all, primary_entry with
    | Some _, false, Some (entry_e : IR.expr) ->
        (match entry_e with IR.EInt _ -> None | _ -> Some entry_e)
    | _ -> None
  in
  let rec lower_from pos =
    if pos > n then exhausted
    else begin
      let env_pos = env_at_pos pos in
      let rec clauses = function
        | [] -> lower_from (pos + 1)
        | (cond, ss) :: rest ->
            let arm = lower_arm env_pos ss in
            let next = clauses rest in
            (* Keep a single fall-through edge per WHEN. A dynamic
               entry skips earlier comparisons without forcing their
               operands or duplicating the remainder of the scan. *)
            let test = cond_value env_pos cond in
            let enabled = match guard_entry with
              | None -> test
              | Some entry ->
                  IR.EIf (IR.EBinop (IR.Gte, IR.EInt (Z.of_int pos, sp), entry, sp),
                          test, IR.EBool (false, sp), sp)
            in
            IR.EIf (enabled, arm, next, sp)
      in
      with_arr_cache_saved env (fun () -> clauses when_clauses)
    end
  in
  lower_from start_pos

and evaluate_ss (env : env) (result_ty : IR.ty) (expr_id : identifier)
    (when_clauses : (value_or_condition node * statement node list) list)
    (when_other : statement node list option) (loc : Ast.loc)
    (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  if same_name expr_id "FALSE" then
    Cabol_cps.Transform_error.raise_located (Some loc)
      "EVALUATE FALSE is not supported; use EVALUATE TRUE";
  let scrut = qualified_ident_value env expr_id loc in
  (* Each WHEN owns its literals, including both ends of a range. *)
  let clause_condition (vc : value_or_condition node) =
    let loc = vc.loc in
    let sp = sp_of loc in
    match vc.node with
    | ValueCond op -> eq_oval scrut (operand_value env op loc) loc
    | RangeCond (lo, hi) ->
        let lov = operand_value env lo loc in
        let hiv = operand_value env hi loc in
        let s = max scrut.oscale (max lov.oscale hiv.oscale) in
        let comparable v =
          if IR.is_bytes_like scrut.oty then as_tbytes sp v
          else as_int_value v s loc
        in
        let se = comparable scrut in
        IR.EBinop (IR.And,
          IR.EBinop (IR.Gte, se, comparable lov, sp),
          IR.EBinop (IR.Lte, se, comparable hiv, sp), sp)
    | Condition { node = CondIdentifier (name, ""); _ }
      when not (same_name expr_id "TRUE") ->
        (* The grammar cannot distinguish a data item from a bare
           level-88 predicate until the subject is resolved. *)
        if condition_parents env.ctx.cond_names name <> [] then
          Cabol_cps.Transform_error.raise_located (Some loc)
            (Printf.sprintf
               "EVALUATE %s WHEN %s: %s is a condition-name \
                (88-level); condition-names are tested only under \
                EVALUATE TRUE — use EVALUATE TRUE, or compare the \
                subject against a literal or data item"
               expr_id name name);
        let item = locate_undefined loc (fun () -> qualified_ident_value env name loc) in
        eq_oval scrut item loc
    | Condition c -> cond_value env c
  in
  let all_stmts =
    List.concat_map snd when_clauses
    @ (match when_other with Some o -> o | None -> [])
  in
  let mods = branch_mods env all_stmts in
  let all_term =
    List.for_all (fun (_, ss) -> terminating_stmts ss) when_clauses
    && (match when_other with Some o -> terminating_stmts o | None -> false)
  in
  let arm_outcomes =
    List.map (fun (_, ss) -> seq_outcome_of env.ctx [] ss) when_clauses
  in
  let other_outcome =
    match when_other with
    | Some o -> seq_outcome_of env.ctx [] o
    | None -> OFall
  in
  let all_exit =
    List.for_all (fun o -> o <> OFall) arm_outcomes && other_outcome <> OFall
  in
  let tail_mode =
    (not env.in_fn) && result_ty = IR.TUnit
    && (env.tail_ok || (env.at_top && all_term) || (env.exit_ok && all_exit))
  in
  let jty = if tail_mode then IR.TUnit else join_ty_of env.ctx mods in
  let env_b =
    { env with at_top = false; tail_ok = tail_mode; exit_ok = tail_mode }
  in
  (* Restructuring for always-accepting arms beside falling arms
     (see the IF case in [stmt_ss]): exiting arms lower in exit
     position at [TUnit]; falling arms rebind the real continuation
     inside the arm. *)
  let restructure =
    (not env.in_fn) && result_ty = IR.TUnit && not tail_mode
    && (List.exists (fun o -> o = OAccept || o = OExit) arm_outcomes
        || other_outcome = OAccept || other_outcome = OExit)
    && (List.exists (fun o -> o = OFall) arm_outcomes || other_outcome = OFall)
  in
  if restructure then begin
    let env_exit = { env with at_top = false; tail_ok = true; exit_ok = true } in
    let env_fall = { env with at_top = false; tail_ok = false; exit_ok = false } in
    let jty_f = join_ty_of env.ctx mods in
    let cont_join_f : env -> IR.expr = fun e -> build_join e mods sp in
    let lower_arm ss outcome =
      if outcome = OFall then
        rebind_ss env mods
          (with_arr_cache_saved env (fun () -> stmts_ss env_fall jty_f ss cont_join_f))
          cont sp
      else
        with_arr_cache_saved env
          (fun () -> stmts_ss env_exit IR.TUnit ss (fun _ -> IR.EUnit sp))
    in
    let base =
      match when_other with
      | Some ss -> lower_arm ss other_outcome
      | None -> rebind_ss env mods (build_join env_fall mods sp) cont sp
    in
    List.fold_left
      (fun acc ((vc, ss), outcome) ->
        let cond = clause_condition vc in
        IR.EIf (cond, lower_arm ss outcome, acc, sp))
      base (List.rev (List.combine when_clauses arm_outcomes))
  end else begin
  let cont_join : env -> IR.expr =
    if tail_mode then (fun _ -> IR.EUnit sp) else (fun e -> build_join e mods sp)
  in
  let base =
    match when_other with
    | Some ss -> with_arr_cache_saved env (fun () -> stmts_ss env_b jty ss cont_join)
    | None -> (if tail_mode then IR.EUnit sp else build_join env_b mods sp)
  in
  let joined =
    List.fold_left
      (fun acc (vc, ss) ->
        let cond = clause_condition vc in
        IR.EIf (cond, with_arr_cache_saved env (fun () -> stmts_ss env_b jty ss cont_join), acc, sp))
      base (List.rev when_clauses)
  in
  if tail_mode then joined else rebind_ss env mods joined cont sp
  end

and evaluate_matching_ss (env : env) (result_ty : IR.ty) (scrutinee : identifier)
    (arms : when_constr_arm list) (when_other : statement node list option)
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  let scrut = qualified_ident_value env scrutinee loc in
  (* Under SCRIPT-PURPOSE. ANY, an EVALUATE MATCHING on the
     script-info item guards its arms: purpose-specific CURRENT-*
     reads inside a WHEN CONSTR arm are allowed (the arm tag already
     validated the purpose), while WHEN OTHER keeps the caller's
     context and refuses them. *)
  let si_arm =
    match env.ctx.prog.identification.node.script_purpose with
    | Any_purpose -> (
        match env.ctx.pieces.script_info with
        | Some si -> same_name scrutinee si
        | None -> false)
    | _ -> false
  in
  let all_stmts =
    List.concat_map (fun a -> a.arm_stmts) arms
    @ (match when_other with Some o -> o | None -> [])
  in
  let mods0 = branch_mods env all_stmts in
  let bind_mods =
    List.concat_map
      (fun a ->
        List.filter_map
          (fun b ->
            match find_ws env.ctx b with
            | Some l when l.woccurs = None && List.mem (upper b) env.live_after ->
                Some (upper b)
            | _ -> None)
          a.arm_binds)
      arms
  in
  let mods =
    List.filter_map
      (fun l ->
        let up = upper l.wname in
        if List.mem up mods0 || List.mem up bind_mods then Some up else None)
      env.ctx.ws
  in
  let all_term_m =
    List.for_all (fun a -> terminating_stmts a.arm_stmts) arms
    && (match when_other with Some o -> terminating_stmts o | None -> false)
  in
  let arm_outcomes_m =
    List.map (fun a -> seq_outcome_of env.ctx [] a.arm_stmts) arms
  in
  let other_outcome_m =
    match when_other with
    | Some o -> seq_outcome_of env.ctx [] o
    | None -> OFall
  in
  let all_exit_m =
    List.for_all (fun o -> o <> OFall) arm_outcomes_m && other_outcome_m <> OFall
  in
  let tail_mode_m =
    (not env.in_fn) && result_ty = IR.TUnit
    && (env.tail_ok || (env.at_top && all_term_m) || (env.exit_ok && all_exit_m))
  in
  let jty = if tail_mode_m then IR.TUnit else join_ty_of env.ctx mods in
  let env_b =
    { env with at_top = false; tail_ok = tail_mode_m; exit_ok = tail_mode_m }
  in
  let restructure_m =
    (not env.in_fn) && result_ty = IR.TUnit && not tail_mode_m
    && (List.exists (fun o -> o = OAccept || o = OExit) arm_outcomes_m
        || other_outcome_m = OAccept || other_outcome_m = OExit)
    && (List.exists (fun o -> o = OFall) arm_outcomes_m || other_outcome_m = OFall)
  in
  let env_exit = { env with at_top = false; tail_ok = true; exit_ok = true } in
  let env_fall = { env with at_top = false; tail_ok = false; exit_ok = false } in
  let outcome_of_arm (a : when_constr_arm) : seq_outcome =
    match
      List.find_opt
        (fun (x, _) -> x.arm_tag = a.arm_tag)
        (List.combine arms arm_outcomes_m)
    with
    | Some (_, o) -> o
    | None -> OFall
  in
  let cont_join : env -> IR.expr =
    if tail_mode_m then (fun _ -> IR.EUnit sp)
    else fun e ->
      (* A BINARY homonym is a raw pattern field in its arm. Only
         convert it to the declared storage kind on the way out. *)
      let restore e name =
        match find_ws e.ctx name, vals_lookup e name with
        | Some leaf, Some (raw, IR.TOpaqueData, _)
          when List.mem name bind_mods && IR.is_int_like leaf.wty ->
            let v = {oexpr = raw; oty = IR.TOpaqueData; oscale = 0} in
            vals_set e name (convert_value leaf.wty leaf.wscale v loc, leaf.wty, leaf.wscale)
        | _ -> e
      in
      build_join (List.fold_left restore e mods) mods sp
  in
  (match scrut.oty with
   | IR.TVariant { arms = varms; _ } ->
       if when_other <> None then
         fallback loc "EVALUATE MATCHING WHEN OTHER on a variant scrutinee";
       let match_arms =
         List.map
           (fun (va : IR.variant_arm) ->
             match List.find_opt (fun a -> a.arm_tag = va.arm_tag) arms with
             | None -> fallback loc "EVALUATE MATCHING missing a variant arm"
             | Some a ->
                 if List.length a.arm_binds > List.length va.arm_fields then
                   fallback loc "EVALUATE MATCHING binds more fields than the arm carries";
                 let binder_names = List.map (fun _ -> fresh "armf") va.arm_fields in
                 let binders = List.map2 (fun n (_, ft) -> (n, ft)) binder_names va.arm_fields in
                 let outcome_a = outcome_of_arm a in
                 let base_env =
                   if restructure_m then
                     (if outcome_a = OFall then env_fall else env_exit)
                   else env_b
                 in
                 let env1 =
                   List.fold_left2
                     (fun e bind bn ->
                       let bt = snd (List.nth va.arm_fields (List.find_index (fun n -> String.equal n bn) binder_names |> Option.get)) in
                       match find_ws env.ctx bind with
                       | Some leaf when leaf.woccurs = None ->
                           let cv = convert_value leaf.wty leaf.wscale { oexpr = IR.EVar (bn, sp); oty = bt; oscale = 0 } loc in
                           vals_set e bind (cv, leaf.wty, leaf.wscale)
                       | _ -> vals_set e bind (IR.EVar (bn, sp), bt, 0))
                     base_env a.arm_binds binder_names
                 in
                 let env1 =
                   if si_arm then { env1 with si_match = true } else env1
                 in
                 let arm_body =
                   if restructure_m && outcome_a <> OFall then
                     with_arr_cache_saved env
                       (fun () -> stmts_ss env1 IR.TUnit a.arm_stmts (fun _ -> IR.EUnit sp))
                   else if restructure_m then
                     rebind_ss env mods
                       (with_arr_cache_saved env (fun () -> stmts_ss env1 jty a.arm_stmts cont_join))
                       cont sp
                   else
                     with_arr_cache_saved env (fun () -> stmts_ss env1 jty a.arm_stmts cont_join)
                 in
                 { IR.arm_tag = va.arm_tag; IR.binders; IR.arm_body })
           varms
       in
       if tail_mode_m || restructure_m then IR.EMatchVariant (scrut.oexpr, match_arms, sp)
       else rebind_ss env mods (IR.EMatchVariant (scrut.oexpr, match_arms, sp)) cont sp
   | _ ->
       let value = fresh "escrut" in
       let data = IR.EVar (value, sp) in
       let tag_v = fresh "etag" and fields_v = fresh "efields" in
       let tag_e = IR.EVar (tag_v, sp) in
       let fields = IR.EVar (fields_v, sp) in
       let binds_env base a =
         List.fold_left
           (fun e (i, bind) ->
             let fdata =
               nth_list sp fields (IR.EInt (Z.of_int i, sp)) IR.TOpaqueData
                 IR.TOpaqueData "CBL-CIR: constr field out of range"
             in
             match find_ws env.ctx bind with
             | Some leaf when leaf.woccurs = None &&
                 (match corr_find_desc env.ctx.prog.data.node.working_storage bind with
                  | Some d -> d.picture <> None
                  | None -> true) ->
                 let cv = convert_value leaf.wty leaf.wscale { oexpr = fdata; oty = IR.TOpaqueData; oscale = 0 } loc in
                 vals_set e bind (cv, leaf.wty, leaf.wscale)
             | _ -> vals_set e bind (fdata, IR.TOpaqueData, 0))
           base (List.combine (List.init (List.length a.arm_binds) Fun.id) a.arm_binds)
       in
       let base =
         match when_other with
         | Some ss when restructure_m && other_outcome_m <> OFall ->
             with_arr_cache_saved env
               (fun () -> stmts_ss env_exit IR.TUnit ss (fun _ -> IR.EUnit sp))
         | Some ss when restructure_m ->
             rebind_ss env mods
               (with_arr_cache_saved env (fun () -> stmts_ss env_fall jty ss cont_join))
               cont sp
         | Some ss -> with_arr_cache_saved env (fun () -> stmts_ss env_b jty ss cont_join)
         | None when restructure_m ->
             rebind_ss env mods (build_join env_fall mods sp) cont sp
         | None -> (if tail_mode_m then IR.EUnit sp else build_join env_b mods sp)
       in
       let joined =
         List.fold_left
           (fun acc a ->
             let cond = IR.EBinop (IR.Eq, tag_e, IR.EInt (Z.of_int a.arm_tag, sp), sp) in
             let outcome_a = outcome_of_arm a in
             let base_env =
               if restructure_m then
                 (if outcome_a = OFall then env_fall else env_exit)
               else env_b
             in
             let env1 = binds_env base_env a in
             let env1 =
               if si_arm then { env1 with si_match = true } else env1
             in
             let arm_e =
               if restructure_m && outcome_a <> OFall then
                 with_arr_cache_saved env
                   (fun () -> stmts_ss env1 IR.TUnit a.arm_stmts (fun _ -> IR.EUnit sp))
               else if restructure_m then
                 rebind_ss env mods
                   (with_arr_cache_saved env (fun () -> stmts_ss env1 jty a.arm_stmts cont_join))
                   cont sp
               else
                 with_arr_cache_saved env (fun () -> stmts_ss env1 jty a.arm_stmts cont_join)
             in
             IR.EIf (cond, arm_e, acc, sp))
           base (List.rev arms)
       in
       let result =
         if tail_mode_m || restructure_m then joined
         else rebind_ss env mods joined cont sp
       in
       IR.ELet (value, IR.TOpaqueData, data_of_oval scrut sp,
         IR.ELet (fields_v, IR.TList IR.TOpaqueData,
                  IR.EUnop (IR.UnConstrFields, data, sp),
                  IR.ELet (tag_v, IR.TInt, IR.EUnop (IR.UnConstrTag, data, sp),
                           result, sp), sp), sp))

and perform_ss (env : env) (result_ty : IR.ty) (p : perform_stmt)
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  match p with
  | PerformParagraph name -> (
      let up = upper name in
      let punt_note () =
        if
          List.mem up env.ctx.punt_paras
          && Cabol_common.Debug_env.is_enabled "CABOL_DEBUG_PERFORM_PUNTS"
        then
          Printf.eprintf
            "cabol-perform-punt: paragraph %s pasted instead of shared \
             (budget %d)\n%!"
            name env.ctx.perform_budget
      in
      let cycle_text_of_stack () =
        String.concat " -> " (List.rev (up :: env.inline_stack))
      in
      match
        List.find_opt
          (fun (s : scc_info) -> List.mem up s.scc_members)
          env.ctx.sccs
      with
      | Some scc ->
          if scc.scc_may_halt then
            let rotated =
              let rec rotate seen = function
                | [] -> [up]
                | x :: _ as tail when x = up -> tail @ List.rev seen @ [up]
                | x :: xs -> rotate (x :: seen) xs
              in
              rotate [] scc.scc_members
            in
            fallback loc
              (Printf.sprintf
                 "PERFORM cycle (%s): halting paragraph in recursive PERFORM"
                 (String.concat " -> " rotated))
          else begin
            let tag =
              List.fold_left
                (fun (i, found) m -> if m = up then (i, Some i) else (i + 1, found))
                (0, None) scc.scc_members
              |> snd |> Option.get
            in
            let arg_leaves =
              List.filter_map (fun un -> find_ws env.ctx un) scc.scc_param_leaves
            in
            let leaf_args =
              List.map
                (fun leaf ->
                  match vals_lookup env (leaf_key env.ctx leaf) with
                  | Some (e, _, _) -> e
                  | None -> IR.EUnit sp)
                arg_leaves
            in
            let args =
              match env.entry_datum with
              | Some v ->
                  IR.EInt (Z.of_int tag, sp) :: IR.EVar (v, sp) :: leaf_args
              | None -> IR.EInt (Z.of_int tag, sp) :: leaf_args
            in
            rebind_ss env scc.scc_mods
              (IR.ECall (scc.scc_fn_name, args, sp))
              cont sp
          end
      | None when List.mem up env.ctx.may_halt -> (
          (* ACCEPT / GOBACK halt the whole validator in legacy CPS, even
             inside a PERFORMed paragraph: a local fn return would resume
             the caller continuation and diverge. Inline halting
             paragraphs at the PERFORM site so the halt reaches the
             enclosing continuation directly. Cycles and the inlining
             budget refuse (preserved fallback) instead of diverging or
             exploding. *)
          if List.mem up env.inline_stack then
            fallback loc
              (Printf.sprintf
                 "PERFORM cycle (%s): recursive PERFORM of a halting paragraph"
                 (cycle_text_of_stack ()))
          else
            match List.assoc_opt up env.ctx.para_stmts with
            | None ->
                fallback loc
                  (Printf.sprintf "PERFORM of unknown paragraph %s" name)
            | Some ss ->
                let cost = List.length ss in
                if !(env.ctx.inline_budget) < cost then
                  fallback loc
                    "PERFORM inlining budget exceeded for halting paragraph"
                else begin
                  punt_note ();
                  env.ctx.inline_budget := !(env.ctx.inline_budget) - cost;
                  stmts_ss
                    { env with inline_stack = up :: env.inline_stack }
                    result_ty ss
                    (fun e -> cont { e with inline_stack = env.inline_stack })
                end)
      | None when List.mem up env.ctx.shared_paras ->
          let fn_name =
            match List.assoc_opt up env.ctx.fn_names with
            | Some n -> n
            | None ->
                fallback loc
                  (Printf.sprintf "PERFORM of unknown paragraph %s" name)
          in
          let mods =
            match List.assoc_opt up env.ctx.callee_live_mods with
            | Some m -> m
            | None -> []
          in
          let arg_leaves = paragraph_parameters env.ctx up in
          let args =
            List.map
              (fun leaf ->
                match vals_lookup env (leaf_key env.ctx leaf) with
                | Some (e, _, _) -> e
                | None -> IR.EUnit sp)
              arg_leaves
          in
          let args =
            match env.entry_datum with
            | Some v -> IR.EVar (v, sp) :: args
            | None -> args
          in
          rebind_ss env mods (IR.ECall (fn_name, args, sp)) cont sp
      | None -> (
          (* Pasted path: splice the paragraph body at this site under
             the caller's current SSA environment, exactly like the
             legacy pasted form. Datum / redeemer / reference-input
             bindings the callee needs but the caller env lacks are
             bound around the splice, mirroring the paragraph fn
             copies. *)
          if List.mem up env.inline_stack then
            fallback loc
              (Printf.sprintf
                 "PERFORM cycle (%s): recursive PERFORM of a pasted paragraph"
                 (cycle_text_of_stack ()))
          else
            match List.assoc_opt up env.ctx.para_stmts with
            | None ->
                fallback loc
                  (Printf.sprintf "PERFORM of unknown paragraph %s" name)
            | Some ss ->
                punt_note ();
                let reads = stmts_reads env.ctx.cond_names ss in
                let env_p =
                  { env with inline_stack = up :: env.inline_stack; exit_ok = false }
                in
                let datum_wrap body_of =
                  let use_datum =
                    env_p.entry_datum = None
                    && env_p.datum_rec = None
                    && env_p.datum_var = None
                    && (match env.ctx.datum_desc with
                        | Some dd -> reads_any (desc_leaf_names dd) reads
                        | None -> false)
                  in
                  if use_datum then
                    let dn = fresh "datum" in
                    IR.ELet
                      ( dn,
                        purpose_payload_ty env.ctx,
                        purpose_payload env.ctx sp,
                        body_of { env_p with datum_var = Some dn },
                        sp )
                  else body_of env_p
                in
                let redeemer_wrap env0 body_of =
                  let use_redeemer =
                    env0.redeemer_var = None
                    && (match env.ctx.redeemer_desc with
                        | Some rd -> reads_any (desc_leaf_names rd) reads
                        | None -> false)
                  in
                  if use_redeemer then
                    let rn = fresh "redeemer" in
                    IR.ELet
                      ( rn,
                        env.ctx.redeemer_shape_ty,
                        IR.ERedeemer (env.ctx.redeemer_shape_ty, sp),
                        body_of { env0 with redeemer_var = Some rn },
                        sp )
                  else body_of env0
                in
                datum_wrap (fun e1 ->
                    redeemer_wrap e1 (fun e2 ->
                        wrap_ref_inputs e2 (ref_inputs_read env.ctx reads) loc
                          (fun e3 ->
                            stmts_ss e3 result_ty ss (fun out ->
                              cont { env with vals = out.vals;
                                     length_sources = out.length_sources }))))))
  | PerformThru { from_para; to_para } -> (
      (* Execute the inclusive procedure-division range in order by
         chaining the ordinary paragraph calls; unknown or reversed
         ranges keep the precise refusal legacy gives. *)
      match thru_range_opt (List.map fst env.ctx.para_stmts) from_para to_para with
      | None ->
          if not (List.exists (fun (nm, _) -> same_name nm from_para) env.ctx.fn_names) then
            fallback loc (Printf.sprintf "PERFORM THRU: paragraph '%s' not found" from_para)
          else if not (List.exists (fun (nm, _) -> same_name nm to_para) env.ctx.fn_names) then
            fallback loc (Printf.sprintf "PERFORM THRU: paragraph '%s' not found" to_para)
          else fallback loc "PERFORM THRU range is reversed"
      | Some range ->
          (* A later paragraph can read a loop result that is dead
             after the range itself. Include each remaining call in
             the same liveness calculation as a written-out sequence. *)
          let calls = List.map (fun name ->
            make_node (PerformStmt (PerformParagraph name)) loc) range in
          stmts_ss env result_ty calls cont)
  | PerformTimes r ->
      let at = r.count.loc in
      let count_v = locate_undefined at (fun () -> operand_value env r.count.node at) in
      (match r.count.node with
       | OpIdentifier name when IR.is_bytes_like count_v.oty ->
           Cabol_cps.Transform_error.raise_located (Some at)
             ("PERFORM TIMES count " ^ name ^ " is not numeric")
       | _ -> ());
      let hi = as_int_value count_v 0 at in
      perform_loop_ss env sp (IR.EInt (Z.zero, sp)) hi r.body [] cont loc
  | PerformVarying r ->
      perform_varying_ss env result_ty r.varying r.from r.by r.until r.body false loc cont
  | PerformUntil r ->
      perform_until_ss env result_ty r.until r.body false loc cont
  | PerformTestAfter inner -> (
      match inner with
      | PerformTimes _ -> perform_ss env result_ty inner loc cont
      | PerformUntil r ->
          perform_until_ss env result_ty r.until r.body true loc cont
      | PerformVarying r ->
          perform_varying_ss env result_ty r.varying r.from r.by r.until r.body true loc cont
      | _ -> fallback loc "PERFORM WITH TEST AFTER (non-TIMES/UNTIL/VARYING)")
  | PerformVaryingMap r ->
      let mv = iteration_map env r.map_name (ident_value env r.map_name loc) loc in
      (match mv.oty with
       | IR.TMap { key; value } ->
           let env, body, left, cycle, cont, goback_mods =
             scoped_control env r.body loc cont
           in
           if Option.is_some cycle then
             fallback loc
               "EXIT PERFORM CYCLE is not supported in PERFORM \
                VARYING ... IN ... (MAP) loops: restructure with IF \
                or an UNTIL/VARYING loop";
           (* Declared items are shadowed for one iteration. For a
              fresh implicit item that is read after the loop, keep
              the last entry and the type's initial value on zero trips. *)
           let outer = env.ctx in
           let carry (env, names) (name, ty) =
             if not (List.mem (upper name) env.live_after)
                || Option.is_some (find_ws env.ctx name)
                || Option.is_some (vals_lookup env name)
                || declared_non_storage_name env.ctx name
             then env, names
             else
               let initial = match vals_lookup env name with
                 | Some (e, t, _) when IR.equal_ty t ty -> e
                 | _ -> default_for_ty sp ty loc
               in
               let leaf = { wname = name; widx = List.length env.ctx.ws;
                 wty = ty; wscale = 0; woccurs = None; wloc = loc; wpath = [] } in
               let ctx = { env.ctx with ws = env.ctx.ws @ [leaf] } in
               vals_set { env with ctx } name (initial, ty, 0), upper name :: names
           in
           let env, entries = List.fold_left carry (env, [])
             [r.key_var, key; r.value_var, value] in
           let mods0 = mods_of_stmts env.ctx body in
           let mods =
             List.filter_map
               (fun l ->
                 let up = upper l.wname in
                 if List.mem up entries ||
                    (List.mem up mods0 && not (same_name l.wname r.key_var
                    || same_name l.wname r.value_var)) then Some up else None)
               env.ctx.ws
           in
           let mods = mods @ List.filter (fun m -> not (List.mem m mods)) goback_mods in
           let acc_ty = join_ty_of env.ctx mods in
           (* An always-halting body (ACCEPT/GOBACK on every path)
              lowers in exit position when the fold accumulator is
              Unit, as in the SEARCH/UNTIL tail modes. *)
           let tail_mode =
             (not env.in_fn) && acc_ty = IR.TUnit
             && seq_outcome_of env.ctx [] body <> OFall
           in
           let acc = fresh "macc" and kv = fresh "mk" and vv = fresh "mv" in
           let iter_env = { (loop_env env mods acc sp) with live_after = mods @ env.live_after } in
           let env_body =
             let e0 = vals_set iter_env r.key_var (IR.EVar (kv, sp), key, 0) in
             let e1 = vals_set e0 r.value_var (IR.EVar (vv, sp), value, 0) in
             (* The binder has the map's declared kind, including
                when it shadows a PIC item of a different kind. *)
             e1
           in
           let env_body = { env_body with at_top = false; tail_ok = tail_mode; exit_ok = tail_mode } in
           let body =
             let cont_join : env -> IR.expr = fun e -> build_join e mods sp in
             let body_e =
               with_arr_cache_saved env (fun () -> stmts_ss env_body acc_ty body cont_join)
             in
             (* EXIT PERFORM completes the fold at once: once the
                exit flag is set, later entries are no-op trips. *)
             match left with
             | None -> body_e
             | Some left ->
                 IR.EIf (left env_body, build_join env_body mods sp, body_e, sp)
           in
           let loop =
             IR.EMapFold ({ IR.map_fold_map = mv.oexpr;
                            IR.map_fold_acc_ty = acc_ty;
                            IR.map_fold_acc_init = build_join env mods sp;
                            IR.map_fold_acc = acc; IR.map_fold_key = kv;
                            IR.map_fold_value = vv; IR.map_fold_body = body }, sp)
           in
           rebind_ss env mods loop
             (fun e -> cont { e with ctx = outer;
                expired_entries = entries @ e.expired_entries }) sp
       | _ -> fallback loc "PERFORM VARYING over a non-map value")

and perform_loop_ss (env : env) (sp : IR.span) (lo : IR.expr) (hi : IR.expr)
    (body : statement node list) (extra_mods : string list)
    (cont : env -> IR.expr) (loc : Ast.loc) : IR.expr =
  let env, body, left, _cycle, cont, goback_mods = scoped_control env body loc cont in
  let mods0 = mods_of_stmts env.ctx body in
  let body_reads = stmts_reads env.ctx.cond_names body in
  (* Carry every leaf the body may modify: a leaf written in one
     iteration and read in the next (loop-carried), after the loop,
     or only inside a PERFORMed paragraph must stay in the
     accumulator. The old direct-read filter dropped all three. *)
  let mods =
    List.filter_map
      (fun l ->
        let up = upper l.wname in
        if List.mem up extra_mods || List.mem up goback_mods || List.mem up mods0 then Some up else None)
      env.ctx.ws
  in
  let acc_ty = join_ty_of env.ctx mods in
  let acc = fresh "acc" and idxv = fresh "idx" in
  let env_body =
    { (loop_env env mods acc sp) with live_after = mods @ body_reads @ env.live_after }
  in
  let cont_join : env -> IR.expr = fun e -> build_join e mods sp in
  let body_e =
    with_arr_cache_saved env (fun () -> stmts_ss env_body acc_ty body cont_join)
  in
  ignore idxv;
  let loop =
    IR.EForRange ({ IR.for_lo = lo; IR.for_hi = hi;
                    IR.for_bound = IR.max_for_range_bound;
                    IR.for_acc_ty = acc_ty;
                    IR.for_acc_init = build_join env mods sp;
                    IR.for_acc = acc; IR.for_index = idxv;
                    IR.for_stop = stop_on_exit sp left env_body None;
                    IR.for_body = body_e }, sp)
  in
  rebind_ss env mods loop cont sp

and perform_varying_ss (env : env) result_ty (varying : identifier)
    (from_op : operand node) (by_op : operand node)
    (until : condition node) (body : statement node list)
    (test_after : bool)
    (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  let env, body, left, _cycle, cont, goback_mods = scoped_control env body loc cont in
  (* Canonical WORKING-STORAGE leaf for an identifier: a REDEFINES alias
     name maps to its base leaf, so writes through either name meet. *)
  let canon (id : string) : string =
    match find_alias env.ctx id with
    | Some (_, (idx, _, _, _, _, _)) -> upper (List.nth env.ctx.ws idx).wname
    | None -> upper id
  in
  let varying_canon = canon varying in
  (* The varying item is a WORKING-STORAGE leaf (or its REDEFINES
     alias), a live local binder, or an implicit local introduced by
     this loop (legacy CPS binds undeclared loop counters). Declared
     LINKAGE / group / script-parameter names stay refused. *)
  (* A SELECT may share its spelling with an OCCURS item. The
     VARYING variable is a scalar, not the homonymous column. *)
  let env =
    match find_ws env.ctx varying, select_literal env.ctx varying with
    | Some ({wty = IR.TList _; _} as l), Some _ ->
        let ws = List.map (fun x -> if x.widx = l.widx then
          {x with wty = IR.TInt; wscale = 0; woccurs = None} else x) env.ctx.ws in
        vals_set {env with ctx = {env.ctx with ws}} varying (IR.EInt (Z.zero, sp), IR.TInt, 0)
    | _ -> env
  in
  let leaf_opt =
    match find_ws env.ctx varying with
    | Some l -> Some l
    | None -> (
        match find_alias env.ctx varying with
        | Some (_, (idx, _, _, _, _, _)) -> Some (List.nth env.ctx.ws idx)
        | None -> None)
  in
  (match leaf_opt with
   | Some l when l.wscale <> 0 ->
       fallback loc "PERFORM VARYING over a scaled (fraction) variable"
   | Some _ -> ()
   | None ->
       if declared_non_storage_name env.ctx varying then
         fallback loc "PERFORM VARYING variable is not a WORKING-STORAGE leaf");
  (* Transitive body writes: direct assignments, writes in paragraphs
     PERFORMed from the body (the callee_mods fixpoint behind
     [mods_of_stmts]), and REDEFINES alias writes expanded to the base
     leaf. The bound is fixed, but an identifier step can change. *)
  let mods0 = mods_of_stmts env.ctx body in
  let counter_written = List.mem varying_canon mods0 in
  let direct_writes = List.concat_map (fun (n : statement node) ->
      stmt_writes env.ctx.table_indexes env.ctx.cond_names n.node) body in
  if counter_written && Option.is_some (find_alias env.ctx varying) then
    fallback loc "PERFORM VARYING body assigns a REDEFINES counter";
  (* Step: a positive literal, or an identifier with a
     runtime positivity guard. A nonpositive literal refuses at compile
     time; a nonpositive identifier step rejects at runtime. Neither
     may be accepted as a (diverging or mis-stepped) loop. *)
  let step_expr_outer, step_reads, step_is_literal =
    match by_op.node with
    | OpInteger n ->
        if n <= 0 then
          fallback loc "PERFORM VARYING BY nonpositive literal step";
        (IR.EInt (Z.of_int n, sp), [], true)
    | op ->
        let v = operand_value env op loc in
        (as_int_value v 0 loc, List.map canon (operand_reads op), false)
  in
  let mutable_step =
    List.mem varying_canon step_reads
    || List.exists (fun r -> List.mem r mods0) step_reads
  in
  (* Only an explicit write to the step variable itself is visible
     in the body SSA environment. Aliases and callee side effects
     cannot stand in for a proven local update. *)
  if mutable_step then begin
    match by_op.node with
    | OpIdentifier id when find_alias env.ctx id = None
                           && List.mem (upper id) direct_writes -> ()
    | _ -> fallback loc "PERFORM VARYING BY step changes indirectly"
  end;
  (* UNTIL direction, normalized to [varying OP bound] before deriving
     the trip count. Only upper-bound tests terminate under a positive
     step: [varying > bound] (strict) and [varying >= bound]
     (inclusive), in either operand order. Reversed [bound IS NOT LESS
     THAN varying] is [bound >= varying], i.e. [varying <= bound]: a
     lower-bound test that never becomes true as varying grows, so
     refuse it (Review #9). Equality tests can be skipped over by a
     step other than 1 (unreachable bound): refuse rather than accept
     a diverging program. *)
  let is_varying_ae (ae : arithmetic_expr node) : bool =
    match ae.node with
    | AEOperand (OpIdentifier id) -> String.equal (canon id) varying_canon
    | _ -> false
  in
  (* The left disjunct still proves a finite range. The right
     disjunct may stop the loop earlier and reads the current state. *)
  let limit, stop = match until.node with
    | CondOr (limit, stop) -> limit, Some stop
    | _ -> until, None
  in
  if test_after && Option.is_some stop then
    fallback loc
      "PERFORM WITH TEST AFTER VARYING UNTIL with an OR disjunct";
  let reachable bound =
    match from_op.node, by_op.node, bound.node with
    | OpInteger lo, OpInteger step, AEOperand (OpInteger hi) ->
        hi >= lo && Z.equal (Z.rem (Z.sub (Z.of_int hi) (Z.of_int lo)) (Z.of_int step)) Z.zero
    | _ -> false
  in
  (* A body write invalidates the closed-form trip count. Use the
     loop-carried counter and test the actual condition on every trip.
     Independent stop conditions also need this path (including TEST AFTER). *)
  let independent_limit = match limit.node with
    | CondCompare (lhs, _, rhs) -> not (is_varying_ae lhs || is_varying_ae rhs)
    | _ -> false
  in
  let checked_range = counter_written || independent_limit in
  let dynamic = mutable_step || checked_range in
  let bound_ae, inclusive =
    match limit.node with
    | _ when independent_limit -> make_node (AEOperand (OpInteger 0)) loc, false
    | CondCompare (lhs, op, rhs) ->
        if is_varying_ae lhs && not (is_varying_ae rhs) then
          (rhs,
           match op with
           | GreaterThan -> false
           | NotLessThan -> true
           | Equal when reachable rhs -> true
           | Equal ->
               fallback loc
                 "PERFORM VARYING UNTIL equality (the step may skip the bound; unreachable)"
           | _ ->
               fallback loc
                 "PERFORM VARYING UNTIL direction (only > bound or >= bound terminate for a positive step)")
        else if is_varying_ae rhs && not (is_varying_ae lhs) then
          (lhs,
           match op with
           | LessThan -> false (* bound < varying <=> varying > bound *)
           | NotGreaterThan -> true (* bound <= varying <=> varying >= bound *)
           | Equal when reachable lhs -> true
           | Equal ->
               fallback loc
                 "PERFORM VARYING UNTIL equality (the step may skip the bound; unreachable)"
           | _ ->
               fallback loc
                 "PERFORM VARYING UNTIL direction (bound IS NOT LESS THAN varying means varying <= bound; unsupported for a positive step)")
        else
          fallback loc "PERFORM VARYING UNTIL does not test the varying variable"
    | _ -> fallback loc "PERFORM VARYING UNTIL shape"
  in
  let bound_reads = List.map canon (arith_reads bound_ae) in
  if
    List.mem varying_canon bound_reads
    || List.exists (fun r -> List.mem r mods0) bound_reads
  then
    fallback loc
      "PERFORM VARYING UNTIL bound mentions the varying variable or is assigned in the loop body (directly, via PERFORM, or through REDEFINES)";
  let bound_expr = as_int_value (arith_value env bound_ae) 0 loc in
  let from_expr = as_int_value (operand_value env from_op.node loc) 0 loc in
  (* Length-bounded unit traversal: [FROM 1 BY 1 UNTIL varying > LENGTH
     OF <list>] with no early-exit/stop disjunct lowers to one [EFold]
     over the list instead of an index range that re-indexes the list
     ([EListAt]/dropList) on every trip. The fold element is seeded
     into the array cache under the 1-based varying binder, so an
     in-body [<list>(varying)] access is the fold element itself; any
     other index form misses the cache and keeps the general path.
     The [max_for_range_bound] trip guard of [EForRange] is preserved
     as an explicit length check on the fold path. *)
  let fold_path : (IR.collection * IR.ty * string) option =
    if dynamic || Option.is_some left || Option.is_some stop || inclusive || not step_is_literal
       || test_after then None
    else
      let bound_list =
        match bound_expr with
        | IR.EListLen (list_e, _) -> Some list_e
        | IR.EVar (j, _) -> List.assoc_opt j env.length_sources
        | _ -> None
      in
      match by_op.node, from_op.node, bound_list with
      | OpInteger 1, OpInteger 1, Some list_e -> (
          match list_e with
          | IR.ETxOutputs _ -> Some (IR.TxOutputs, IR.TOpaqueData, "txout")
          | IR.ETxSignatories _ ->
              (* Iterate the raw cells. Only a source read of a signatory
                 may force its bytes decoder, including inside a branch. *)
              let raw = encode_data list_e (IR.TList IR.TBytes) sp in
              Some (IR.UserList raw, IR.TBytes, "txsig")
          | IR.ETxInputs _ -> Some (IR.TxInputs, IR.TOpaqueData, "txin")
          | IR.ETxRefInputs _ -> Some (IR.TxRefInputs, IR.TOpaqueData, "txrefin")
          | IR.ETxCerts _ -> Some (IR.TxCerts, IR.TOpaqueData, "txcerts")
          | _ -> None)
      | _ -> None
  in
  (* A loop-carried value is needed only if a later iteration can
     observe it before a full overwrite, or if it is live on exit.
     Include indirect reads in PERFORMs and aliases. Only unconditional
     whole-cell writes kill the incoming value. *)
  let reads_before =
    List.fold_right (fun (s : statement node) live ->
      let killed =
        match s.node with
        | MoveStmt (_, OpIdentifier n) -> Some (canon n)
        | CallStmt c -> Option.map canon c.returning
        | _ -> None
      in
      env.ctx.storage_reads [s] @ List.filter (fun n -> Some n <> killed) live)
      body []
  in
  let stop_reads = match stop with None -> [] | Some c -> List.map canon (cond_reads env.ctx.cond_names c) in
  let carried = env.live_after @ step_reads @ stop_reads @ reads_before
    @ (if independent_limit then List.map canon (cond_reads env.ctx.cond_names until) else []) in
  let mods =
    List.filter_map
      (fun l ->
        let up = upper l.wname in
        if String.equal up varying_canon then
          (if dynamic || List.mem up env.live_after || List.mem up stop_reads then Some up else None)
        else if List.mem up mods0 && List.mem up carried then Some up else None)
      env.ctx.ws
  in
  let mods = mods @ List.filter (fun m -> not (List.mem m mods)) goback_mods in
  let acc_ty = join_ty_of env.ctx mods in
  let acc = fresh "vacc" and idxv = fresh "vidx" in
  let stepv = fresh "vstep" and fromv = fresh "vfrom" and boundv = fresh "vbound" in
  let sv = IR.EVar (stepv, sp) and fv = IR.EVar (fromv, sp) and bv = IR.EVar (boundv, sp) in
  let zero = IR.EInt (Z.zero, sp) and one = IR.EInt (Z.one, sp) in
  (* Finite trip count over the unit-step range index: strict
     [varying > bound] runs while [varying <= bound], inclusive
     [varying >= bound] runs while [varying < bound]. Zero trips when
     FROM already satisfies UNTIL. The division is only evaluated
     under the step-positivity guard for identifier steps. *)
  (* WITH TEST AFTER (body, test, step-if-false) runs the body one
     extra time at the first value satisfying UNTIL, so the trip
     count gains one and the iteration join below keeps the
     pre-step counter whenever UNTIL already holds. *)
  let trips =
    (* Every completed increment is positive. Unit steps give a finite
       upper bound even if the body rewrites the BY operand. *)
    let sv = if dynamic then one else sv in
    let trips =
      if inclusive then
        IR.EIf (IR.EBinop (IR.Gte, fv, bv, sp), zero,
          IR.EBinop (IR.Div,
            IR.EBinop (IR.Sub,
              IR.EBinop (IR.Add, IR.EBinop (IR.Sub, bv, fv, sp), sv, sp), one, sp),
            sv, sp), sp)
      else
        IR.EIf (IR.EBinop (IR.Gt, fv, bv, sp), zero,
          IR.EBinop (IR.Add,
            IR.EBinop (IR.Div, IR.EBinop (IR.Sub, bv, fv, sp), sv, sp), one, sp), sp)
    in
    if checked_range then IR.EInt (Z.of_int IR.max_for_range_bound, sp)
    else if test_after then IR.EBinop (IR.Add, trips, one, sp) else trips
  in
  let init_env = vals_set env varying (fv, IR.TInt, 0) in
  let current = loop_env
    { env with live_after = mods @ env.live_after } mods acc sp in
  let wrapped =
    match fold_path with
    | Some (coll, elem_ty, base_key) ->
        let elemv = fresh "velem" and fidx = fresh "vfidx" and vone = fresh "vone" in
        let fenv_body =
          vals_set current varying (IR.EVar (vone, sp), IR.TInt, 0)
        in
        let cell = IR.EVar (elemv, sp) in
        let read = match elem_ty with
          | IR.TBytes -> IR.EUnop (IR.UnBData, cell, sp)
          | _ -> cell
        in
        let fbody_e =
          with_arr_cache_saved env (fun () ->
            env.arr_cache :=
              (base_key ^ "\000" ^ vone, (read, elem_ty, 0))
              :: !(env.arr_cache);
            let cont_join : env -> IR.expr =
              fun e ->
                let index = IR.EBinop (IR.Add, IR.EVar (vone, sp), one, sp) in
                build_join (vals_set e varying (index, IR.TInt, 0)) mods sp
            in
            stmts_ss fenv_body acc_ty body cont_join)
        in
        let fold_body =
          IR.ELet (vone, IR.TInt,
            IR.EBinop (IR.Add, IR.EVar (fidx, sp), one, sp), fbody_e, sp)
        in
        let loop =
          IR.EFold ({ IR.fold_coll = coll; IR.fold_acc_ty = acc_ty;
                      IR.fold_acc_init = build_join init_env mods sp;
                      IR.fold_acc = acc; IR.fold_elem = elemv;
                      IR.fold_index = fidx; IR.fold_pred = None;
                      IR.fold_body = fold_body }, sp)
        in
        let guarded =
          IR.EIf (IR.EBinop (IR.Lte, bv,
                    IR.EInt (Z.of_int IR.max_for_range_bound, sp), sp), loop,
            IR.EReject (acc_ty,
              "CBL-CIR: PERFORM VARYING trip bound exceeded", sp), sp)
        in
        IR.ELet (fromv, IR.TInt, from_expr,
          IR.ELet (boundv, IR.TInt, bound_expr, guarded, sp), sp)
    | None ->
      let advance e =
        let step = as_int_value (operand_value e by_op.node loc) 0 loc in
        let v = (ident_value e varying loc).oexpr in
        let x = fresh "step" in
        let xv = IR.EVar (x, sp) in
        IR.ELet (x, IR.TInt, step,
          IR.EIf (IR.EBinop (IR.Gt, xv, zero, sp),
            IR.EBinop (IR.Add, v, xv, sp),
            IR.EReject (IR.TInt, "CBL-CIR: PERFORM VARYING BY step must be positive", sp), sp), sp)
      in
      let first = IR.EBinop (IR.Eq, IR.EVar (idxv, sp), zero, sp) in
      let env_body =
        if dynamic then
          (* TEST AFTER checks the previous body's result before the
             increment, so advance on entry except on the first trip. *)
          if test_after then
            vals_set current varying (IR.EIf (first, fv, advance current, sp), IR.TInt, 0)
          else current
        else
          vals_set current varying
            (IR.EBinop (IR.Add, fv,
               IR.EBinop (IR.Mul, IR.EVar (idxv, sp), sv, sp), sp), IR.TInt, 0)
      in
      let body_e =
        let cont_join : env -> IR.expr =
          fun e ->
            let next = IR.EBinop (IR.Add, fv,
              IR.EBinop (IR.Mul,
                IR.EBinop (IR.Add, IR.EVar (idxv, sp), one, sp), sv, sp), sp) in
            let current = (ident_value e varying loc).oexpr in
            let next = if dynamic then advance e else next in
            let index =
              if dynamic && test_after then current
              else match left with
              | None ->
                  if test_after then
                    IR.EIf (cond_value e until, current, next, sp)
                  else next
              | Some left ->
                  if test_after then
                    IR.EIf (left e, current,
                      IR.EIf (cond_value e until, current, next, sp), sp)
                  else IR.EIf (left e, current, next, sp)
            in
            let e2 = vals_set e varying (index, IR.TInt, 0) in
            build_join e2 mods sp
        in
        with_arr_cache_saved env (fun () -> stmts_ss env_body acc_ty body cont_join)
      in
      let stop_test =
        if dynamic then
          let done_ = cond_value current until in
          Some (if test_after then IR.EIf (first, IR.EBool (false, sp), done_, sp)
                else done_)
        else Option.map (cond_value current) stop
      in
      let loop =
        IR.EForRange ({ IR.for_lo = zero; IR.for_hi = trips;
                        IR.for_bound = IR.max_for_range_bound;
                        IR.for_acc_ty = acc_ty;
                        IR.for_acc_init = build_join init_env mods sp;
                        IR.for_acc = acc; IR.for_index = idxv;
                        IR.for_stop = stop_on_exit sp left current stop_test;
                        IR.for_body = body_e }, sp)
      in
      let guarded =
        if step_is_literal || dynamic then loop
        else
          IR.EIf (IR.EBinop (IR.Gt, sv, zero, sp), loop,
            IR.EReject (acc_ty,
              "CBL-CIR: PERFORM VARYING BY step must be positive", sp), sp)
      in
        IR.ELet (stepv, IR.TInt, (if dynamic then one else step_expr_outer),
          IR.ELet (fromv, IR.TInt, from_expr,
            IR.ELet (boundv, IR.TInt, bound_expr, guarded, sp), sp), sp)
  in
  let cont =
    match leaf_opt, vals_lookup env varying with
    | Some l, Some previous when l.wname <> varying
        && corr_find_desc env.ctx.prog.data.node.working_storage varying = None ->
        (* The inner, case-distinct counter shadows the caller's slot. *)
        (fun e -> cont (vals_set e varying previous))
    | _ -> cont
  in
  let resume e =
    if not checked_range then cont e
    else
      let done_ = stop_on_exit sp left e (Some (cond_value e until)) in
      IR.EIf (Option.get done_, cont e,
        IR.EReject (result_ty,
          "CBL-CIR: PERFORM VARYING bound exhausted before condition held", sp), sp)
  in
  rebind_ss env mods wrapped resume sp

and perform_until_ss (env : env) (result_ty : IR.ty)
    (until : condition node) (body : statement node list)
    (test_after : bool) (loc : Ast.loc) (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  let env, body, left, _cycle, cont, goback_mods = scoped_control env body loc cont in
  (* Test in the current state and return immediately on success.
     The post-check below distinguishes exhaustion from normal exit. *)
  let mods = mods_of_stmts env.ctx body in
  let mods = mods @ List.filter (fun m -> not (List.mem m mods)) goback_mods in
  let hi = IR.EInt (Z.of_int IR.max_for_range_bound, sp) in
  let acc_ty = join_ty_of env.ctx mods in
  let acc = fresh "uacc" and idxv = fresh "uidx" in
  let env_body =
    { (loop_env env mods acc sp) with
      live_after = mods @ cond_reads env.ctx.cond_names until @ stmts_reads env.ctx.cond_names body @ env.live_after }
  in
  let cond_body = cond_value env_body until in
  let cont_join : env -> IR.expr = fun e -> build_join e mods sp in
  let body_e =
    with_arr_cache_saved env (fun () -> stmts_ss env_body acc_ty body cont_join)
  in
  let zero = IR.EInt (Z.zero, sp) in
  let stop =
    if test_after then
      IR.EIf (IR.EBinop (IR.Eq, IR.EVar (idxv, sp), zero, sp),
              IR.EBool (false, sp), cond_body, sp)
    else cond_body
  in
  let loop =
    IR.EForRange
      ({ IR.for_lo = zero; IR.for_hi = hi;
         IR.for_bound = IR.max_for_range_bound;
         IR.for_acc_ty = acc_ty;
         IR.for_acc_init = build_join env mods sp;
         IR.for_acc = acc; IR.for_index = idxv;
         IR.for_stop = stop_on_exit sp left env_body (Some stop); IR.for_body = body_e }, sp)
  in
  rebind_ss env mods loop
    (fun env' ->
      let done_ = stop_on_exit sp left env' (Some (cond_value env' until)) in
      IR.EIf (Option.get done_,
        cont env',
        IR.EReject (result_ty,
          "CBL-CIR: PERFORM UNTIL bound exhausted before condition held", sp),
        sp))
    sp

and call_ss (env : env) (result_ty : IR.ty) (c : call_stmt) (loc : Ast.loc)
    (cont : env -> IR.expr) : IR.expr =
  let sp = sp_of loc in
  (* CALLs whose result is intrinsically Data: a RETURNING variable
     holds the raw Data so later Data consumers see it directly,
     instead of a bytes conversion that faults on Constr/Map/List
     payloads. *)
  let data_bound_call up =
    match up with
    | "OWN-SCRIPT-CREDENTIAL" | "REWARD-CREDENTIAL"
    | "DATA-CONSTR-FIELD-DATA" | "READ-OUTPUT-DATUM"
    | "READ-INPUT-DATUM-FIELD-DATA" | "READ-OUTPUT-DATUM-FIELD-DATA"
    | "READ-REFERENCE-INPUT-DATUM-FIELD-DATA" | "MAP-VALUE-OF-KEY" -> true
    | _ -> false
  in
  match c.call_target with
  | CallIdentifier id -> (
      (* Evaluate the target once. A candidate can be inadmissible
         for this argument list, but a source diagnostic or a failure
         in the continuation must never turn into a runtime rejection. *)
      let target = operand_value env (OpIdentifier id) loc in
      let name_v = fresh "calltarget" in
      let dispatch_names = Cabol_validation.Type_checker.canonical_call_names
        @ ["blake2b"; "sha2_256"] in
      (* Check each overload with closed, typed placeholders. The
         actual arguments may refer to local SSA names whose scope is
         only available to the validator after the joins are built. *)
      let args = List.map (fun op ->
          let v = operand_value env op loc in
          { v with oexpr = IR.EReject (v.oty, "argument", sp) })
          c.using_params in
      let compatible name =
        match upper name with
        | "VALIDATE-TIME-AT-OR-BEFORE" | "VALIDATE-TIME-AT-OR-AFTER" ->
            not (context_free env.ctx.prog)
        | _ ->
            let v = intrinsic_value ~operands:args env name c.using_params loc in
            let probe =
              { IR.prog_name = "dispatch"; language_id = Some "cabol"; purpose = None; script_params = [];
                check_policy = IR.Strict_lengths; source_path = env.ctx.source_path;
                fns = []; body = v.oexpr } in
            (not (context_free env.ctx.prog)
              || Cabol_backend.Cardano_ir_lower.needed_txinfo_fields probe = [])
            && Result.is_ok (IR.typeof_expr probe [] v.oexpr)
      in
      let exception Rest of exn in
      let continuation e =
        try cont e with (Fallback _ | Call_diagnostics.Refusal _ | Cabol_cps.Transform_error.Error _) as exn -> raise (Rest exn)
      in
      let candidate name next =
        let branch =
          try if not (compatible name) then None else
            Some (with_arr_cache_saved env (fun () ->
            call_ss env result_ty {c with call_target = CallLiteral name}
              loc continuation))
          with
          | Rest exn -> raise exn
          | Cabol_cps.Transform_error.Error (Cabol_cps.Transform_error.InvalidCallUsage _) -> None
          | Cabol_cps.Transform_error.Error (Cabol_cps.Transform_error.Located (_, msg))
            when String.starts_with ~prefix:"Invalid CALL usage:" msg -> None
          | Call_diagnostics.Refusal _ -> None
          | Fallback _ -> None
        in
        match branch with
        | None -> next
        | Some body ->
            IR.EIf (IR.EBinop (IR.Eq, IR.EVar (name_v, sp),
                     IR.EBytes (Bytes.of_string name, sp), sp), body, next, sp)
      in
      let unknown = IR.EReject (result_ty, "Unknown or invalid CALL target: " ^ id, sp) in
      IR.ELet (name_v, IR.TBytes, as_tbytes sp target,
               List.fold_right candidate dispatch_names unknown, sp))
  | CallLiteral name -> (
      let up = upper name in
      let using_params = c.using_params and returning = c.returning in
      Call_diagnostics.check_call ~loc ~name ~using_params ~returning;
      (* The seven string/unit builtins name their exact usage on refusal
         (H5): wrong operand count or a missing RETURNING variable is an
         [InvalidCallUsage], never a silent tolerance. *)
      let usage_error msg =
        Cabol_cps.Transform_error.raise
          (Cabol_cps.Transform_error.InvalidCallUsage msg)
      in
      (match up with
       | "APPEND-STRING" ->
           if List.length using_params <> 2 || returning = None then
             usage_error "append-string requires 2 input(s) and a return variable"
       | "EQUALS-STRING" ->
           if List.length using_params <> 2 || returning = None then
             usage_error "equals-string requires 2 input(s) and a return variable"
       | "ENCODE-UTF8" ->
           if List.length using_params <> 1 || returning = None then
             usage_error "encode-utf8 requires 1 input(s) and a return variable"
       | "DECODE-UTF8" ->
           if List.length using_params <> 1 || returning = None then
             usage_error "decode-utf8 requires 1 input(s) and a return variable"
       | "CHOOSE-DATA" ->
           if List.length using_params <> 7 || returning = None then
             usage_error
               "choose-data requires (data, constr, map, list, int, \
                bytestring, string) branches and a RETURNING variable"
       | "CHOOSE-UNIT" ->
           if List.length using_params <> 1 || returning = None then
             usage_error "choose-unit requires one operand and a RETURNING variable"
       | "MK-NIL-PAIR-DATA" ->
           if using_params <> [] || returning = None then
             usage_error
               "mk-nil-pair-data takes no parameters and requires a \
                RETURNING variable"
       | _ -> ());
      if up = "VALIDATE-TIME-AT-OR-BEFORE" || up = "VALIDATE-TIME-AT-OR-AFTER" then begin
        match c.using_params with
        | [ OpLiteral _ ] ->
            let relation =
              if up = "VALIDATE-TIME-AT-OR-BEFORE" then "BEFORE" else "AFTER"
            in
            Cabol_cps.Transform_error.raise_located (Some loc)
              ("VALIDATE TIME-RANGE IS AT OR " ^ relation ^ " requires a numeric time bound")
        | [ bound_op ] ->
            let v = operand_value env bound_op loc in
            let kind =
              if up = "VALIDATE-TIME-AT-OR-BEFORE" then IR.EndsAtOrBefore
              else IR.StartsAtOrAfter
            in
            fence_ss env result_ty kind v "CBL-CIR: validity fence" loc cont
        | _ -> fallback loc "validate-time fence arity"
      end else begin
        if Family_datums.is_call_spelling name && c.returning = None then
          fallback loc
            (Printf.sprintf "%s requires a RETURNING variable" name);
        let v = intrinsic_value env name c.using_params loc in
        match c.returning with
        | Some dest
          when data_bound_call up && v.oty = IR.TOpaqueData
               && find_ws env.ctx dest <> None ->
            (* Data-bound results (legacy [mark_data_bound]): the
               RETURNING variable holds the raw Data, so later reads
               feed Data consumers (credential equality,
               withdrawal-at-credential, datum-field reads) without a
               bytes re-wrap that would fault on a Constr payload. *)
            bind_or_inline env dest IR.TOpaqueData 0 v.oexpr sp cont
        | Some dest when v.oty = IR.TBool &&
            (match find_ws env.ctx dest with
             | Some l -> IR.is_bytes_like l.wty || l.wty = IR.TOpaqueData
             | _ -> false) ->
            let n = convert_value IR.TInt 0 v loc in
            (match find_ws env.ctx dest with
             | Some l when IR.is_bytes_like l.wty -> bind_or_inline env dest IR.TInt 0 n sp cont
             | _ -> assign_ss env (OpIdentifier dest)
                      {oexpr = n; oty = IR.TInt; oscale = 0} loc cont)
        | Some dest -> assign_ss env (OpIdentifier dest) v loc cont
        | None ->
            let dv = fresh "callret" in
            IR.ELet (dv, v.oty, v.oexpr, cont env, sp)
      end)


let init_expr_of_leaf (ctx : ctx) (leaf : ws_leaf) (sp : IR.span) : IR.expr =
  let dummy_env =
    { ctx; vals = []; in_fn = false; para = None; at_top = false; tail_ok = false; exit_ok = false; inline_stack = []; live_after = []; ref_vars = []; datum_var = None; datum_rec = None; entry_datum = None; redeemer_var = None; length_sources = []; arr_cache = ref []; ret_build = None; si_match = false; goback_ctx = None; expired_entries = [] }
  in
  let rec find_desc matches (entries : data_entry node list) =
    List.find_map (fun e -> match e.node with
      | ConditionName _ -> None
      | DataDescription d ->
          if matches e.loc d then Some d else find_desc matches d.subordinates)
      entries
  in
  let initial_value () =
    let ws = ctx.prog.data.node.working_storage in
    let desc = match find_desc (fun l d -> l = leaf.wloc && same_name d.name leaf.wname) ws with
      | Some _ as d -> d
      | None -> find_desc (fun _ d -> same_name d.name leaf.wname) ws in
    Option.bind desc (fun d -> d.value)
  in
  if List.exists (fun (_, idx) -> same_name idx leaf.wname) ctx.table_indexes
     && corr_find_desc ctx.prog.data.node.working_storage leaf.wname = None
  then IR.EInt (Z.one, sp)
  else (match leaf.wty with
  | IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult ->
      default_for_ty sp leaf.wty leaf.wloc
  | _ -> (
  match leaf.woccurs with
  | Some n -> (
      let elem_ty =
        match leaf.wty with IR.TList et -> et | t -> t
      in
      let elem_expr =
        match initial_value () with
        | Some op -> (
            match op with
            | OpIdentifier id when upper id = "LOW-VALUES" ->
                default_for_ty sp elem_ty leaf.wloc
            | _ ->
                let v = operand_value dummy_env op leaf.wloc in
                convert_value elem_ty leaf.wscale v leaf.wloc)
        | None -> default_for_ty sp elem_ty leaf.wloc
      in
      let rec repeat k =
        if k <= 0 then IR.EListNil (elem_ty, sp)
        else IR.EListCons (elem_expr, repeat (k - 1), sp)
      in
      if n <= array_unroll_limit then repeat n
      else
        (* A static OCCURS may have hundreds of rows in each column.
           Build the list with exactly n iterations, keeping the CPS
           structure independent of the declared capacity. VALUE is
           evaluated once and every row starts with the same value. *)
        let cell = fresh "cell" and acc = fresh "rows" in
        let init =
          IR.EForRange
            ({ IR.for_lo = IR.EInt (Z.zero, sp);
               IR.for_hi = IR.EInt (Z.of_int n, sp);
               IR.for_bound = n;
               IR.for_acc_ty = leaf.wty;
               IR.for_acc_init = IR.EListNil (elem_ty, sp);
               IR.for_acc = acc; IR.for_index = fresh "row";
               IR.for_stop = None;
               IR.for_body = IR.EListCons (IR.EVar (cell, sp), IR.EVar (acc, sp), sp) },
             sp)
        in
        IR.ELet (cell, elem_ty, elem_expr, init, sp))
  | None -> (
      match initial_value () with
      | Some op -> (
          match op with
          | OpIdentifier id when upper id = "LOW-VALUES" ->
              default_for_ty sp leaf.wty leaf.wloc
          | OpInteger n when IR.is_bytes_like leaf.wty ->
              IR.EBytes (Bytes.of_string (string_of_int n), sp)
          | _ ->
              let v = operand_value dummy_env op leaf.wloc in
              convert_value leaf.wty leaf.wscale v leaf.wloc)
      | None when leaf.wty = IR.TOpaqueData &&
          (match find_desc (fun l d -> l = leaf.wloc && same_name d.name leaf.wname)
                   ctx.prog.data.node.working_storage with
           | Some { usage = Some Data; _ } -> true | _ -> false) ->
          IR.EUnop (IR.BData, IR.EBytes (Bytes.empty, sp), sp)
      | None -> default_for_ty sp leaf.wty leaf.wloc)))

(* Resolve COBOL layout before lowering. REDEFINES aliases occupy no
   wire position, whereas even a typed FILLER consumes one. *)
(* DEPENDING ON names a count supplied by the ledger decoder. Resolve it
   once, before lowering statements. A count cannot be shared between
   independently sized collections or rebound by the procedure. *)
let ledger_counts ctx =
  let tables = Linkage_role.ledger_tables ctx.prog in
  let data = ctx.prog.data.node in
  let rec check entries =
    List.iter (fun e -> match e.node with
      | ConditionName _ -> ()
      | DataDescription d ->
          if d.occurs_depending <> None &&
             not (List.exists (fun (t : Linkage_role.ledger_table) -> t.item == d) tables)
          then fallback e.loc "OCCURS DEPENDING ON requires a TxInfo collection";
          check d.subordinates) entries in
  check data.working_storage;
  check data.ledger_storage;
  check data.witness_storage;
  List.iter (fun (_, _, es) -> check es) data.linkage_records;
  List.fold_left (fun counts (t : Linkage_role.ledger_table) ->
    match t.item.occurs_depending with
    | None -> counts
    | Some (_, name) ->
        let refuse why = fallback t.at ("DEPENDING ON " ^ name ^ " " ^ why) in
        if List.mem_assoc (upper name) counts then refuse "is already bound to a collection";
        let desc = match corr_find_desc data.working_storage name with
          | Some d when d.redefines = None && d.occurs = None && not d.occurs_dynamic -> d
          | _ -> refuse "requires a scalar WORKING-STORAGE integer" in
        (match List.filter (fun l -> same_name l.wname name) ctx.ws with
         | [{wty = IR.TInt; wscale = 0; woccurs = None; _}] -> ()
         | _ -> refuse "requires a unique scalar integer");
        (match desc.picture with
         | Some pic -> (match (parse_pic pic).pic_num with
            | Some (digits, 0) when digits >= String.length (string_of_int t.maximum) -> ()
            | _ -> refuse "needs an integer picture wide enough for the maximum count")
         | None -> ());
        List.iter (fun (p : paragraph node) ->
          let ss = List.concat p.node.sentences in
          let writes = corr_dest_leaves ctx.prog ss @
            List.concat_map (fun n -> stmt_writes ctx.table_indexes ctx.cond_names n.node) ss in
          if List.exists (same_name name) writes then refuse "is a read-only ledger count")
          ctx.prog.procedure.node.paragraphs;
        (upper name, ledger_count t) :: counts) [] tables

let linkage_layout (prog : program) =
  let module L = Cabol_backend.Cardano_ir_lower in
  let records = prog.data.node.linkage_records in
  let skip = List.filter_map (function SelectReferenceInput (n, _, _) -> Some n
    | _ -> None) prog.environment.node.reference_inputs in
  let pieces = Linkage_role.of_records ~skip records in
  let physical children =
    Linkage_role.groups children
    |> List.filter (fun (d : data_description) -> d.redefines = None)
  in
  let named name entries = match name with
    | None -> None
    | Some n -> List.find_opt (fun (d : data_description) -> same_name d.name n) entries
  in
  let children = match pieces.context with
    | None -> []
    | Some root -> (match List.find_opt (fun (n, _, _) -> same_name n root) records with
        | None -> []
        | Some (_, _, children) -> physical children)
  in
  let rec shape (d : data_description) =
    if same_name d.name "FILLER" then None
    else
      let item = match d.tag, physical d.subordinates with
        | Some (TagNumber tag, _), (_ :: _ as fields) ->
            Some (L.Record (tag, List.map shape fields))
        | _ -> (match d.declared_type with
            | Some (DtInteger | DtPosixTime) -> Some (L.Scalar IR.TInt)
            | Some DtByteString -> Some (L.Scalar IR.TBytes)
            | Some DtPaymentKeyHash -> Some (L.Scalar IR.THash28)
            | Some DtPosixTimeRange -> Some L.Time_range
            | None -> None)
      in
      Option.map (fun item ->
        let item =
          if d.occurs_dynamic || d.occurs_depending <> None then
            let element = match fst (ty_of_desc d), item with
              | IR.TList ty, L.Scalar _ -> L.Scalar ty
              | _ -> item in
            L.Items (None, element)
          else match d.occurs with
            | Some (n, _) -> L.Items (Some n, item)
            | None -> item
        in
        if d.optional_item then L.Optional item else item) item
  in
  let fields ~tx name =
    match named name children with
    | Some { tag = Some _; subordinates; _ } ->
        let fields = physical subordinates in
        List.mapi (fun i (d : data_description) ->
          let index = Option.value d.field_index ~default:i in
          Option.map (fun item ->
            if index < 0 || (tx && index >= Cabol_common.Purpose_payload.txinfo_arity)
            then fallback prog.data.loc
                (Printf.sprintf "%s at %s position %d is outside the ledger record" d.name (if tx then "TxInfo" else "ScriptInfo") index);
            index, item) (shape d)) fields
        |> List.filter_map Fun.id
    | _ -> []
  in
  let entry = match prog.procedure.node.paragraphs with
    | first :: _ -> first.loc
    | [] -> prog.procedure.loc in
  let bounds = Linkage_role.ledger_tables prog
    |> List.map (fun (t : Linkage_role.ledger_table) ->
         t.field, L.Cardinality {minimum=t.minimum; maximum=t.maximum;
                                 is_map=t.is_map; at=sp_of t.at}) in
  { L.entry = sp_of entry;
    tx_fields = bounds @ fields ~tx:true pieces.txinfo;
    redeemer_shape = Option.bind (named pieces.redeemer children) shape;
    info_fields = (match prog.identification.node.script_purpose with
      | Named _ -> fields ~tx:false pieces.script_info
      | _ -> []) }

let lower_unlocked ?(source_path = "") (prog : program) :
    (IR.program, D.t list) result =
  try
    fresh_counter := 0;
    ignore (linkage_layout prog);
    let ctx = build_ctx prog source_path in
    let counts = ledger_counts ctx in
    let purpose =
      match prog.identification.node.script_purpose with
      | Named Spending -> Some Cabol_kernel.Script_context.Spending
      | Named Minting -> Some Cabol_kernel.Script_context.Minting
      | Named Rewarding -> Some Cabol_kernel.Script_context.Rewarding
      | Named Certifying -> Some Cabol_kernel.Script_context.Certifying
      | Named Voting -> Some Cabol_kernel.Script_context.Voting
      | Named Proposing -> Some Cabol_kernel.Script_context.Proposing
      | Any_purpose | No_context -> None
    in
    let script_params =
      List.map (fun (nm, _) -> (nm, param_ty ctx nm)) prog.script_parameters
    in
    let dummy_loc =
      match prog.procedure.node.paragraphs with
      | p :: _ -> p.loc
      | [] -> dummy_loc
    in
    let sp0 = sp_of dummy_loc in
    let main_stmts = entry_stmts prog.procedure.node.paragraphs in
    (* A leading absence guard is a strict match on the optional datum.
       The Some arm has already decoded the payload. Thread it through
       PERFORMs, retaining wire reads for qualified ScriptInfo fields.
       Later or conditional guards cannot establish this invariant. *)
    let guard =
      match main_stmts, ctx.pieces.datum with
      | { node = IfStmt { condition = { node = CondIdentifier (cn, field); loc };
                          then_stmts = [{ node = RejectStmt msg; loc = rloc }];
                          else_stmts = None; _ }; _ } :: rest, Some dn
        when
          upper cn = "OMITTED"
          && same_name dn field
          && optional_datum ctx
          && not
               (match List.assoc_opt (upper field) ctx.cond_names with
                | Some cs ->
                    List.exists (fun (n, _) -> same_name n "OMITTED") cs
                | None -> false) ->
          Some (sp_of loc, sp_of rloc, Option.value ~default:"REJECT" msg, rest)
      | _ -> None
    in
    let fns =
      List.map
        (fun (p : paragraph node) ->
          let mods =
            match List.assoc_opt (upper p.node.name) ctx.callee_live_mods with
            | Some m -> m
            | None -> []
          in
          let ret_ty = join_ty_of ctx mods in
          let param_leaves = paragraph_parameters ctx p.node.name in
          let param_names = List.map (fun leaf -> fresh ("arg_" ^ leaf.wname)) param_leaves in
          let vals0 =
            List.concat (List.map2
              (fun leaf pn ->
                (upper leaf.wname, IR.EVar (pn, sp0), leaf.wty, leaf.wscale)
                :: (if String.equal (leaf_key ctx leaf) (upper leaf.wname) then []
                    else [ (leaf_key ctx leaf, IR.EVar (pn, sp0), leaf.wty, leaf.wscale) ]))
              param_leaves param_names)
          in
          let para_stmts_all = paragraph_stmts p in
          let para_reads = stmts_reads ctx.cond_names para_stmts_all in
          let datum_name = fresh "datum" in
          let redeemer_name = fresh "redeemer" in
          let use_datum =
            match ctx.datum_desc with
            | Some dd -> reads_any (desc_leaf_names dd) para_reads
            | None -> false
          in
          let use_redeemer =
            match ctx.redeemer_desc with
            | Some rd -> reads_any (desc_leaf_names rd) para_reads
            | None -> false
          in
          let entry_datum = Option.map (fun _ -> fresh "payload") guard in
          let datum_rec = Option.map (fun _ -> fresh "record") entry_datum in
          let use_datum = use_datum && Option.is_none entry_datum in
          let env0 : env =
            { ctx; vals = vals0; in_fn = true; para = Some p.node.name;
              at_top = false; tail_ok = false; exit_ok = false; inline_stack = []; live_after = mods;
              ref_vars = [];
              datum_var = (if use_datum then Some datum_name else None);
              datum_rec; entry_datum;
              redeemer_var = (if use_redeemer then Some redeemer_name else None);
              length_sources = []; arr_cache = ref [];
              ret_build = Some (fun e -> build_join e mods sp0); si_match = false; goback_ctx = None; expired_entries = [] }
          in
          let body0 =
            wrap_ref_inputs env0 (ref_inputs_read ctx para_reads) dummy_loc
              (fun envr ->
                stmts_ss envr ret_ty para_stmts_all
                  (fun e ->
                    (* Fault injection exercises the typed return invariant.
                       Debug_env gates the switch out of release builds. *)
                    let ret =
                      if Cabol_common.Debug_env.is_enabled "CABOL_DEBUG_NO_SHARED_TAIL_THREAD"
                      then IR.EUnit sp0 else build_join e mods sp0
                    in
                    match ret, ret_ty with
                    | IR.EUnit _, ty when ty <> IR.TUnit ->
                        fallback p.loc (Printf.sprintf "[CBL-86] shared paragraph %s returned unit instead of its live state" p.node.name)
                    | _ -> ret))
          in
          let body =
            let b =
              if use_redeemer then
                IR.ELet (redeemer_name, ctx.redeemer_shape_ty,
                         IR.ERedeemer (ctx.redeemer_shape_ty, sp0), body0, sp0)
              else body0
            in
            match entry_datum, datum_rec with
            | Some v, Some r ->
                IR.ELet (r, ctx.datum_shape_ty, IR.EVar (v, sp0), b, sp0)
            | _ when use_datum ->
              IR.ELet (datum_name, purpose_payload_ty ctx,
                       purpose_payload ctx sp0, b, sp0)
            | _ -> b
          in
          let params = List.map2 (fun leaf pn -> (pn, leaf.wty)) param_leaves param_names in
          let params =
            match entry_datum with
            | Some v -> (v, ctx.datum_shape_ty) :: params
            | None -> params
          in
          { IR.fn_name = p.node.name;
            IR.fn_params = params;
            IR.fn_return = ret_ty;
            IR.fn_body = body;
            IR.fn_span = sp_of p.loc })
        (List.filter
           (fun (p : paragraph node) -> List.mem (upper p.node.name) ctx.shared_paras)
           prog.procedure.node.paragraphs)
    in
    (* Cyclic SCCs: one merged mutually recursive function per SCC,
       dispatched on a tag parameter (see [scc_info]). *)
    let scc_fns =
      List.map
        (fun (scc : scc_info) ->
          let ret_ty = join_ty_of ctx scc.scc_mods in
          let param_leaves =
            List.filter_map (fun un -> find_ws ctx un) scc.scc_param_leaves
          in
          let tag_name = fresh "tag" in
          let param_names =
            List.map (fun leaf -> fresh ("arg_" ^ leaf.wname)) param_leaves
          in
          let vals0 =
            List.concat (List.map2
              (fun leaf pn ->
                (upper leaf.wname, IR.EVar (pn, sp0), leaf.wty, leaf.wscale)
                :: (if String.equal (leaf_key ctx leaf) (upper leaf.wname) then []
                    else [ (leaf_key ctx leaf, IR.EVar (pn, sp0), leaf.wty, leaf.wscale) ]))
              param_leaves param_names)
          in
          let entry_datum = Option.map (fun _ -> fresh "payload") guard in
          let datum_rec = Option.map (fun _ -> fresh "record") entry_datum in
          let arm_for member_up =
            let para =
              List.find
                (fun (p : paragraph node) -> upper p.node.name = member_up)
                prog.procedure.node.paragraphs
            in
            let ss = paragraph_stmts para in
            let reads = stmts_reads ctx.cond_names ss in
            let datum_name = fresh "datum" and redeemer_name = fresh "redeemer" in
            let use_datum =
              (match ctx.datum_desc with
               | Some dd -> reads_any (desc_leaf_names dd) reads
               | None -> false)
              && Option.is_none entry_datum
            in
            let use_redeemer =
              match ctx.redeemer_desc with
              | Some rd -> reads_any (desc_leaf_names rd) reads
              | None -> false
            in
            let env0 : env =
              { ctx; vals = vals0; in_fn = true; para = Some para.node.name;
                at_top = false; tail_ok = false; exit_ok = false; inline_stack = [];
                live_after = scc.scc_mods;
                ref_vars = [];
                datum_var = (if use_datum then Some datum_name else None);
                datum_rec; entry_datum;
                redeemer_var =
                  (if use_redeemer then Some redeemer_name else None);
                length_sources = []; arr_cache = ref [];
                ret_build = Some (fun e -> build_join e scc.scc_mods sp0);
                si_match = false; goback_ctx = None; expired_entries = [] }
            in
            let body0 =
              wrap_ref_inputs env0 (ref_inputs_read ctx reads) dummy_loc
                (fun envr ->
                  stmts_ss envr ret_ty ss
                    (fun e -> build_join e scc.scc_mods sp0))
            in
            let b =
              if use_redeemer then
                IR.ELet (redeemer_name, ctx.redeemer_shape_ty,
                        IR.ERedeemer (ctx.redeemer_shape_ty, sp0), body0, sp0)
              else body0
            in
            match entry_datum, datum_rec with
            | Some v, Some r ->
                IR.ELet (r, ctx.datum_shape_ty, IR.EVar (v, sp0), b, sp0)
            | _ when use_datum ->
                IR.ELet (datum_name, purpose_payload_ty ctx,
                        purpose_payload ctx sp0, b, sp0)
            | _ -> b
          in
          let dispatch =
            let rec go idx = function
              | [] ->
                  IR.EReject
                    (ret_ty, "CBL-CIR: PERFORM cycle tag out of range", sp0)
              | m :: rest ->
                  let body = arm_for m in
                  if rest = [] then body
                  else
                    IR.EIf
                      ( IR.EBinop
                          ( IR.Eq, IR.EVar (tag_name, sp0),
                            IR.EInt (Z.of_int idx, sp0), sp0 ),
                        body, go (idx + 1) rest, sp0 )
            in
            go 0 scc.scc_members
          in
          let leaf_params =
            List.map2 (fun leaf pn -> (pn, leaf.wty)) param_leaves param_names
          in
          let params =
            (tag_name, IR.TInt)
            :: (match entry_datum with
                | Some v -> (v, ctx.datum_shape_ty) :: leaf_params
                | None -> leaf_params)
          in
          { IR.fn_name = scc.scc_fn_name;
            IR.fn_params = params;
            IR.fn_return = ret_ty;
            IR.fn_body = dispatch;
            IR.fn_span = sp0 })
      ctx.sccs
    in
    let fns = fns @ scc_fns in
    let helper_fns =
      let seen = ref [] in
      List.filter_map
        (fun (_, fn_name) ->
          if List.mem fn_name !seen then None
          else begin
            seen := fn_name :: !seen;
            Some fn_name
          end)
        ctx.helpers
      |> List.map (fun fn_name ->
           match fn_name with
           | "cb_data_field" ->
               { IR.fn_name = fn_name;
                 IR.fn_params = [ ("cbh_d", IR.TOpaqueData); ("cbh_i", IR.TInt) ];
                 IR.fn_return = IR.TOpaqueData;
                 IR.fn_body =
                   with_option sp0 IR.TOpaqueData
                     (IR.EListAt (IR.EUnop (IR.UnConstrFields, IR.EVar ("cbh_d", sp0), sp0),
                                  IR.EVar ("cbh_i", sp0), sp0))
                     IR.TOpaqueData "CBL-CIR: data-constr-field index out of range"
                     (fun x -> x);
                 IR.fn_span = sp0 }
           | "cb_paid_pubkey" ->
               { IR.fn_name = fn_name;
                 IR.fn_params =
                   [ ("cbh_pkh", IR.TBytes); ("cbh_pol", IR.TBytes); ("cbh_nm", IR.TBytes) ];
                 IR.fn_return = IR.TInt;
                 IR.fn_body =
                   fold_ledger_pred sp0 IR.TxOutputs
                     (fun elem ->
                       IR.ETxOutProj (IR.OutPaysPkh (IR.EVar ("cbh_pkh", sp0)), IR.EVar (elem, sp0), sp0))
                     (fun elem acc ->
                       IR.EBinop (IR.Add, IR.EVar (acc, sp0),
                                  IR.ETxOutProj
                                    (IR.OutAsset { policy = IR.EVar ("cbh_pol", sp0);
                                                   token = IR.EVar ("cbh_nm", sp0) },
                                     IR.EVar (elem, sp0), sp0), sp0));
                 IR.fn_span = sp0 }
           | "cb_nth_out_asset" ->
               { IR.fn_name = fn_name;
                 IR.fn_params =
                   [ ("cbh_idx", IR.TInt); ("cbh_pol", IR.TBytes); ("cbh_nm", IR.TBytes) ];
                 IR.fn_return = IR.TInt;
                 IR.fn_body =
                   with_option sp0 IR.TInt
                     (IR.EListAt (IR.ETxOutputs sp0, IR.EVar ("cbh_idx", sp0), sp0))
                     IR.TOpaqueData "CBL-CIR: value-of-nth-*-asset index out of range"
                     (fun out ->
                       IR.ETxOutProj
                         (IR.OutAsset { policy = IR.EVar ("cbh_pol", sp0);
                                        token = IR.EVar ("cbh_nm", sp0) }, out, sp0));
                 IR.fn_span = sp0 }
           | _ -> failwith "internal: unknown helper fn")
    in
    let fns = fns @ helper_fns in
    let body =
      let init_names = List.map (fun _ -> fresh "init") ctx.ws in
      let vals0 =
        List.concat (List.map2
          (fun leaf n ->
            (upper leaf.wname, IR.EVar (n, sp0), leaf.wty, leaf.wscale)
            :: (if String.equal (leaf_key ctx leaf) (upper leaf.wname) then []
                else [ (leaf_key ctx leaf, IR.EVar (n, sp0), leaf.wty, leaf.wscale) ]))
          ctx.ws init_names)
      in
      let main_reads = stmts_reads ctx.cond_names main_stmts in
      let datum_name = fresh "datum" in
      let redeemer_name = fresh "redeemer" in
      (* The tagged datum boundary checks the payload at entry even
         when the program never reads it (a malformed never-consumed
         datum rejects, exactly as a consumed one does). The Maybe
         decode passes an absent datum, so only an OPTIONAL datum in
         a tagged ScriptInfo is forced; untagged records keep the
         legacy unchecked bind. *)
      let datum_boundary =
        optional_datum ctx
        && Linkage_role.si_tagged prog.data.node.linkage_records ctx.pieces
        && ctx.datum_shape_ty <> IR.TOpaqueData
      in
      let use_datum =
        datum_boundary
        || (match ctx.datum_desc with
            | Some dd -> reads_any (desc_leaf_names dd) main_reads
            | None -> false)
      in
      let use_redeemer =
        match ctx.redeemer_desc with
        | Some rd -> reads_any (desc_leaf_names rd) main_reads
        | None -> false
      in
      let env0 : env =
        { ctx; vals = vals0; in_fn = false; para = None; at_top = true;
          tail_ok = true; exit_ok = true; inline_stack = []; live_after = [];
          ref_vars = [];
          datum_var = (if use_datum then Some datum_name else None);
          datum_rec = None; entry_datum = None;
          redeemer_var = (if use_redeemer then Some redeemer_name else None);
          length_sources = []; arr_cache = ref [];
          ret_build = None; si_match = false; goback_ctx = None; expired_entries = [] }
      in
      let run env ss = stmts_ss env IR.TUnit ss (fun _ -> IR.EUnit sp0) in
      let main_e =
        wrap_ref_inputs env0 ctx.ref_inputs dummy_loc (fun envr ->
          match guard with
          | None -> run envr main_stmts
          | Some (sp, rloc, msg, rest) ->
              let v = fresh "payload" in
              let r = fresh "record" in
              let env = { envr with datum_rec = Some r; entry_datum = Some v } in
              IR.EMatchVariant (bound_payload envr sp,
                [{ IR.arm_tag = 0; binders = [(v, ctx.datum_shape_ty)];
                   arm_body = IR.ELet (r, ctx.datum_shape_ty, IR.EVar (v, sp),
                                       run env rest, sp) };
                 { IR.arm_tag = 1; binders = [];
                   arm_body = IR.EReject (IR.TUnit, msg, rloc) }], sp))
      in
      let with_inits =
        List.fold_right2
          (fun leaf n acc ->
            let init = match List.assoc_opt (upper leaf.wname) counts with
              | Some count -> count
              | None -> init_expr_of_leaf ctx leaf sp0 in
            IR.ELet (n, leaf.wty, init, acc, sp0))
          ctx.ws init_names main_e
      in
      let b =
        if use_redeemer then
          IR.ELet (redeemer_name, ctx.redeemer_shape_ty,
                   IR.ERedeemer (ctx.redeemer_shape_ty, sp0), with_inits, sp0)
        else with_inits
      in
      if use_datum then
        IR.ELet (datum_name, purpose_payload_ty ctx,
                 purpose_payload ctx sp0, b, sp0)
      else b
    in
    let prog_name = prog.identification.node.contract_id in
    let fns =
      if !(ctx.digit_fmt_used) then fns @ [ cb_format_digits_fn sp0 ]
      else fns
    in
    let program =
      { IR.prog_name; language_id = Some "cabol"; IR.purpose; IR.script_params;
        IR.check_policy = IR.Strict_lengths;
        IR.source_path; IR.fns; IR.body }
    in
    if context_free prog && Cabol_backend.Cardano_ir_lower.needed_txinfo_fields program <> [] then
      require_context prog prog.procedure.loc;
    (match IR.validate ~allow_self_recursion:true program with
     | Ok () -> Ok program
     | Error diags -> Error diags)
  with Fallback f -> Error [ to_diag f ]

(* Retain source-check codes and the original zero-based span for editor
   ranges. A name clash may carry multiple independent source diagnostics. *)
let source_diagnostics error =
  let module E = Cabol_cps.Transform_error in
  let at ?loc code message =
    D.error ~code ~message ?primary:(Option.map sp_of loc)
      ~origin:D.Lowering ~language_id:"cabol" ()
  in
  match error with
  | E.LinkageWrite (loc, msg) -> [at ~loc "CBL-57" msg]
  | E.DuplicateWsLinkage pairs ->
      List.map (fun (loc, msg) -> at ~loc "CBL-61" msg) pairs
  | E.AmbiguousName (loc, msg) -> [at ~loc "CBL-77" msg]
  | E.StringRule (loc, code, msg) -> [at ~loc code msg]
  | E.Located (loc, msg) ->
      (match E.located_refusal_code msg with
       | None -> [at ?loc "CBL-SOURCE" msg]
       | Some code ->
           let i = String.index msg ']' + 1 in
           [at ?loc code (String.trim (String.sub msg i (String.length msg - i)))])
  | other -> [at "CBL-SOURCE" (E.to_string other)]

(* Fresh binder names must remain local to one compilation, including
   concurrent language-server requests. The backend has a separate lock. *)
let name_lock = Mutex.create ()

(* Report incompatible datum views at the use site before the picture
   checker interprets the same read as a mixed-type comparison. *)
let check_datum_views (prog : program) =
  let records = prog.data.node.linkage_records in
  let pieces = Linkage_role.of_records ~skip:(List.filter_map (function
    | SelectReferenceInput (n, _, _) -> Some n | _ -> None)
    prog.environment.node.reference_inputs) records in
  let fields = Linkage_role.si_child_descs records pieces in
  match List.find_opt (fun (d : data_description) ->
    Option.fold ~none:false ~some:(same_name d.name) pieces.datum) fields with
  | None -> ()
  | Some base ->
      List.iter (fun (alias : data_description) ->
        if Option.fold ~none:false ~some:(same_name base.name) alias.redefines &&
            not (same_layout ~root:true alias base) then
          let names = desc_leaf_names alias in
          List.iter (fun (para : paragraph node) ->
            List.iter (List.iter (fun (stmt : statement node) ->
              if reads_any names (stmt_reads [] stmt.node) then
                check_alias_layout stmt.loc alias base)) para.node.sentences)
            prog.procedure.node.paragraphs) fields

(* SELECT UTXO-REFERENCE literals bind eagerly in the legacy
   lowering: a malformed "<hex>#<index>" is the binder format error
   even when the name is never read (odd-length hex stays silent in
   the CBL-88 width check, which is not the binder's business). *)
let check_select_utxo_literals prog =
  let loc = prog.identification.loc in
  List.iter
    (fun st ->
      match st with
      | SelectUtxo (_, lit) -> (
          match String.split_on_char '#' lit with
          | [ hx; idx ] ->
              ignore (hex_bytes_of_string loc hx);
              (match int_of_string_opt idx with
               | Some _ -> ()
               | None ->
                   fallback loc "malformed UTXO-REFERENCE index in SELECT")
          | _ -> fallback loc "malformed UTXO-REFERENCE in SELECT")
      | _ -> ())
    prog.environment.node.reference_inputs

let checked_program ?source_path prog =
  Mutex.lock name_lock;
  Fun.protect ~finally:(fun () -> Mutex.unlock name_lock) (fun () ->
    check_datum_views prog;
    Cabol_cps.Source_checks.validate prog;
    (try
       check_select_utxo_literals prog;
       lower_unlocked ?source_path prog
     with
     | Call_diagnostics.Refusal (loc, msg) ->
         Cabol_cps.Transform_error.raise_located (Some loc) msg
     | Fallback f -> Error [ to_diag f ]))

let with_source_diagnostics f =
  try f () with Cabol_cps.Transform_error.Error e -> Error (source_diagnostics e)

let lower_program ?source_path prog =
  with_source_diagnostics (fun () -> checked_program ?source_path prog)

let lower_and_validate = lower_program

let lower_cps_exn ~source_path ~policy prog =
  match checked_program ~source_path prog with
  | Error ds -> Error ds
  | Ok ir ->
      Cabol_backend.Cardano_ir_lower.lower_program ~cabol_checks:policy ~cabol_layout:(linkage_layout prog)
        ~context_free:(context_free prog) ir

let lower_cps ~source_path ~policy prog =
  with_source_diagnostics (fun () -> lower_cps_exn ~source_path ~policy prog)

let compile ~source_path ~policy (config : Cabol_backend.Backend_config.t) prog =
  let module Phases = Cabol_common.Phase_timings in
  match Phases.with_phase Phases.Transform (fun () -> lower_program ~source_path prog) with
  | Error ds -> Error ds
  | Ok ir ->
      let params = List.filter_map
        (fun (sp : Cabol_backend.Backend_config.script_param) ->
          Option.map (fun data -> sp.sp_name, data) sp.sp_data)
        config.script_params in
      let policy = Cabol_common.Check_policy.with_d2_for_level config.optimization policy in
      Cabol_backend.Cardano_ir_lower.compile ~requested_optimization:config.optimization
        ~params ~cabol_checks:policy ~cabol_layout:(linkage_layout prog) ~context_free:(context_free prog)
        ~debug_labels:(Cabol_common.Debug_env.is_enabled "CABOL_DEBUG_CIR_LABELS")
        config ir
