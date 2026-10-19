(** m8 — the script argument is one value, and narrowing is the single
    operation that proves a constructor.

    The record view declared the purpose, the datum shape and the redeemer as
    peers beside the legs. That models the V1/V2 argument triple: under V3 the
    ledger passes ONE value,

      ScriptContext = Constr 0 [ TxInfo, Redeemer, ScriptInfo ]

    and the datum is not the redeemer's sibling — it is three levels down, in
    the Spending variant of ScriptInfo, wrapped in a Maybe, with the TxOutRef
    as its actual sibling. The narrowing view spells what the ledger hands
    over, and reaches everything by a path from it:

      :- plutus(v3).
      :- context(Ctx).

      script(Ctx, spending(_Ref, just(D))),
      datum(D, vesting_datum(Beneficiary, Deadline)),
      tx(Ctx, Tx),
      signatories(Tx, Signers), member(Beneficiary, Signers),
      validity_from(Tx, From), From >= Deadline.

    [:- residual_sc.] is optional sugar that selects this residual route.
    [member/2] and the other narrowing goals already state the query.

    Three declarations from the earlier views are gone and nothing replaces
    them. [:- purpose(...)] — narrowing [script(Ctx, ...)] states the purpose,
    and it lowers to [declare_purpose] at the outermost position, so the gate
    cannot disagree with the legs. [datum_type(...)] / [datum(_)] — the datum
    is [just(D)] in the pattern, narrowed by [datum(D, shape)] like everything
    else. The ignore markers — with one argument there is nothing to leave
    unbound: a program either writes a path or does not.

    Narrowing appears exactly twice because the shape has two sums:
    [ctx.script] is a six-way sum and [s.datum] a two-way one. Unification is
    both the proof and the binding — a context that does not match fails,
    which is the fail-closed semantics the other three surfaces have to spell
    out. The Maybe is honest: [just(D)] rejects a context whose ScriptInfo
    carries Nothing, and [_] in that position accepts it.

    The ledger shape is not defined here. {!Cabol_common.Ledger_v3} is the
    vocabulary: what variants ScriptInfo has, what each carries, what the
    fields are named. This module maps the lowercase surface spelling onto
    those names and refuses what the shared shape refuses — a wrong arity or
    an unknown variant is a located error whose text comes from Ledger_v3, so
    a ledger change is not something this frontend can quietly miss.

    Scope is the clause, which for a one-purpose residual program is the
    whole source: unification needs no [with] body. The rules that make bare
    names safe still hold, in the datalog way. An unresolved name is an
    error, never a literal — [member(B, S)] with [B] bound nowhere is refused
    at its line, it does not quietly become the literal "B". A name bound by
    two narrowings is reported as a collision. And every binding must be
    read: a field narrowed but never used has no decode kind and no reason to
    exist — write [_] in its position, the way [_Ref] skips the TxOutRef. *)

module L = Cabol_common.Ledger_v3
module Arts = Cabol_backend.Backend_artifacts

(** L48 (defect campaign 2026-09-13): internal invariant refutations in the
    residual SC surfaces raise this typed error carrying the refused
    payload instead of [assert false]; the CLI boundary renders it as a
    CLOG-E-INTERNAL diagnostic. Shared with [Residual_sc_surface] (which
    already depends on this module). *)
exception Internal_invariant of string

(** The surrounding guard has already refused every [Error]; if one appears
    anyway, report it through [Internal_invariant] instead of crashing. *)
let invariant_unwrap ~site = function
  | Ok value -> value
  | Error payload -> raise (Internal_invariant (site ^ ": " ^ payload))

let ( let* ) = Result.bind

(* ---------- text helpers, same spelling as the residual surface ---------- *)

let squish text =
  let buffer = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\t' && c <> '\r' then Buffer.add_char buffer c)
    text;
  Buffer.contents buffer

let starts_with_ci line prefix =
  String.starts_with ~prefix (String.lowercase_ascii line)

let is_ident_char c =
  (c >= 'A' && c <= 'Z')
  || (c >= 'a' && c <= 'z')
  || (c >= '0' && c <= '9')
  || c = '_'

(* Datalog convention, as everywhere in this surface: an uppercase initial
   names a variable, [_] and [_Name] are anonymous, lowercase names atoms. *)
let is_var_token token =
  let n = String.length token in
  n > 0 && token.[0] >= 'A' && token.[0] <= 'Z'
  && String.for_all is_ident_char token

(** [always_accept.] / [accept.] — FC00, a genuine always-true goal. *)
let is_always_accept_line line =
  let low = String.lowercase_ascii (String.trim line) in
  let n = String.length low in
  if n = 0 || low.[n - 1] <> '.' then false
  else
    let body = String.trim (String.sub low 0 (n - 1)) in
    body = "always_accept" || body = "accept"

let is_label_token token =
  let n = String.length token in
  n > 0 && token.[0] >= 'a' && token.[0] <= 'z'
  && String.for_all is_ident_char token

(** Split a [`:- name.] or [`:- name(arg).] directive line; [None] when the
    line is not a well-formed dotted directive. Mirrors the residual surface's
    [split_directive]; kept local so the two route modules do not depend on
    each other for spelling. *)
let directive_split line =
  let s = String.trim line in
  let n = String.length s in
  if n = 0 || s.[n - 1] <> '.' then None
  else
    let body = String.trim (String.sub s 0 (n - 1)) in
    let bl = String.length body in
    if bl < 2 || body.[0] <> ':' || body.[1] <> '-' then None
    else
      let rest = String.trim (String.sub body 2 (bl - 2)) in
      if rest = "" then None
      else
        match String.index_opt rest '(' with
        | None -> Some (String.lowercase_ascii rest, None)
        | Some open_pos -> (
            match String.rindex_opt rest ')' with
            | Some close_pos when close_pos > open_pos ->
                let name =
                  String.lowercase_ascii (String.trim (String.sub rest 0 open_pos))
                in
                let arg = String.sub rest (open_pos + 1) (close_pos - open_pos - 1) in
                Some (name, Some arg)
            | _ -> None)

(** Detection for the route dispatcher: a [`:- context(...)] directive or a
    [script(...)] goal marks the source as a narrowing-view program. Neither
    spelling exists in any earlier surface, so the views cannot overlap. *)
let is_marker (line : string) : bool =
  match directive_split line with
  | Some ("context", _) -> true
  | _ -> starts_with_ci line "script("

(* ---------- patterns ---------- *)

(** One argument position of a goal. [P_lit] is a quoted string, [P_atom] a
    lowercase word; only [member] and [authority_spent] accept literals,
    everything else binds. *)
type pat =
  | P_var of string
  | P_anon
  | P_lit of string
  | P_atom of string
  | P_fun of string * pat list
  | P_int of string

(** Split an argument list on its top-level commas. Parentheses nest and
    quotes protect — [spending(_Ref, just(D))] is one argument, not three. *)
let split_args (s : string) : string list option =
  let parts = ref [] in
  let cur = Buffer.create 16 in
  let depth = ref 0 in
  let in_quote = ref false in
  let escaped = ref false in
  let bad = ref false in
  String.iter
    (fun c ->
      if !escaped then (Buffer.add_char cur c; escaped := false)
      else if !in_quote then begin
        if c = '\\' then escaped := true
        else begin
          Buffer.add_char cur c;
          if c = '"' then in_quote := false
        end
      end
      else
        match c with
        | '"' -> Buffer.add_char cur c; in_quote := true
        | '(' -> Buffer.add_char cur c; incr depth
        | ')' ->
            Buffer.add_char cur c;
            decr depth;
            if !depth < 0 then bad := true
        | ',' when !depth = 0 ->
            parts := Buffer.contents cur :: !parts;
            Buffer.clear cur
        | _ -> Buffer.add_char cur c)
    s;
  parts := Buffer.contents cur :: !parts;
  if !bad || !in_quote || !depth <> 0 then None
  else Some (List.map String.trim (List.rev !parts))

let leading_ident s =
  let n = String.length s in
  let rec go i = if i < n && is_ident_char s.[i] then go (i + 1) else i in
  go 0

let pat_spelling (p : pat) : string =
  match p with
  | P_var v -> v
  | P_anon -> "_"
  | P_lit l -> Printf.sprintf "%S" l
  | P_atom a -> a
  | P_int i -> i
  | P_fun (name, _) -> name ^ "(...)"

let rec parse_pat (s : string) : (pat, string) result =
  let s = String.trim s in
  let n = String.length s in
  if n = 0 then Error "an empty position"
  else if s.[0] = '_' then
    if String.for_all is_ident_char s then Ok P_anon
    else Error (Printf.sprintf "%S is not a name; write _ or _Name" s)
  else if s.[0] = '"' then
    if n >= 2 && s.[n - 1] = '"' then Ok (P_lit (String.sub s 1 (n - 2)))
    else Error (Printf.sprintf "%S is not a balanced quoted literal" s)
  else if (s.[0] >= '0' && s.[0] <= '9') || (s.[0] = '-' && n > 1) then
    let digits = if s.[0] = '-' then String.sub s 1 (n - 1) else s in
    if String.for_all (fun c -> c >= '0' && c <= '9') digits then Ok (P_int s)
    else Error (Printf.sprintf "%S is not an integer" s)
  else if s.[0] >= 'A' && s.[0] <= 'Z' then
    if String.for_all is_ident_char s then Ok (P_var s)
    else Error (Printf.sprintf "%S is not a name; variables are uppercase" s)
  else if s.[0] >= 'a' && s.[0] <= 'z' then
    let ident_len = leading_ident s in
    let ident = String.sub s 0 ident_len in
    let rest = String.trim (String.sub s ident_len (n - ident_len)) in
    let rn = String.length rest in
    if rest = "" then Ok (P_atom ident)
    else if rest.[0] = '(' && rn >= 2 && rest.[rn - 1] = ')' then
      let inner = String.trim (String.sub rest 1 (rn - 2)) in
      if inner = "" then Ok (P_fun (ident, []))
      else
        match split_args inner with
        | None -> Error (Printf.sprintf "%S has unbalanced parentheses" s)
        | Some args ->
            let rec loop acc = function
              | [] -> Ok (List.rev acc)
              | arg :: rest -> (
                  match parse_pat arg with
                  | Ok p -> loop (p :: acc) rest
                  | Error m -> Error m)
            in
            let* pats = loop [] args in
            Ok (P_fun (ident, pats))
    else Error (Printf.sprintf "%S trails after the name %S" rest ident)
  else Error (Printf.sprintf "%S is not a term" s)

(** A [name(A, B, ...)] goal, or a bare [name]. Arguments are parsed as
    patterns; the two literal-taking goals accept what [parse_pat] calls a
    literal. *)
let goal_of_string (body : string) : (string * pat list, string) result =
  match String.index_opt body '(' with
  | None ->
      if body <> "" && String.for_all is_ident_char body then Ok (body, [])
      else Error (Printf.sprintf "residual SC surface: %S is not a goal" body)
  | Some i ->
      if not (String.ends_with ~suffix:")" body) then
        Error (Printf.sprintf "residual SC surface: %S is missing its ')'" body)
      else
        let name = String.trim (String.sub body 0 i) in
        if not (is_label_token name) then
          Error (Printf.sprintf "residual SC surface: %S is not a goal name" name)
        else
          let inner =
            String.trim (String.sub body (i + 1) (String.length body - i - 2))
          in
          if inner = "" then Ok (name, [])
          else
            match split_args inner with
            | None ->
                Error
                  (Printf.sprintf
                     "residual SC surface: %S has unbalanced parentheses"
                     body)
            | Some args ->
                let rec loop acc = function
                  | [] -> Ok (List.rev acc)
                  | a :: rest -> (
                      match parse_pat a with
                      | Ok p -> loop (p :: acc) rest
                      | Error m ->
                          Error (Printf.sprintf "residual SC surface: %s" m))
                in
                let* pats = loop [] args in
                Ok (name, pats)

(* ---------- the program ---------- *)

(** One bound field of a datum or redeemer record, with its decode kind
    resolved from the field's uses. [fb_index] counts every declared
    position, [_] skips included, because the on-chain walk is positional. *)
type field_binding = {
  fb_var : string;
  fb_kind : Cabol_backend.Residual_sc_fragment.datum_element;
  fb_index : int;
}

type datum_shape = {
  ds_name : string;
  ds_var : string;  (* the just(...) variable being narrowed *)
  ds_fields : field_binding list;
  ds_line : int;
}

type redeemer_shape =
  | R_bare of {
      var : string;
      kind : Cabol_backend.Residual_sc_fragment.datum_element;
      line : int;
    }
  | R_record of { name : string; fields : field_binding list; line : int }

type member_leg =
  | M_lit of string
  | M_var of string

type deadline_leg =
  | Dd_lit of int
  | Dd_var of string

(** A validated narrowing-view program. [p_variant] carries the script
    narrowing — which constructor was proven, hence the purpose — and
    [p_datum_var] whether the Maybe was narrowed at all. *)
type program = {
  p_target : Cabol_backend.Backend_config.target;
  p_ctx : string;
  p_ctx_line : int;
  p_variant : L.variant_def;
  p_script_line : int;
  p_tx_line : int option;  (* Some l iff a tx(Ctx, Tx) goal names line l *)
  p_datum_var : string option;  (* Some D iff the pattern is just(D) *)
  p_datum : datum_shape option;
  p_redeemer : redeemer_shape option;
  p_members : (member_leg * int) list;
  p_deadline : (deadline_leg * int) option;
  p_mint_one : bool;
  p_authority : (string * int) option;
  p_always_accept : bool;
}

(* The six variants, in tag order, spelled by the shared vocabulary — an
   unknown-variant diagnostic quotes this rather than a local list. *)
let variant_catalog () =
  String.concat "; "
    (List.map
       (fun (v : L.variant_def) ->
          Printf.sprintf "%s(%s)" v.L.variant_name
            (String.concat ", "
               (List.map (fun (f : L.field) -> f.L.name) v.L.variant_fields)))
       L.script_info)

let variant_field_names (v : L.variant_def) =
  String.concat ", " (List.map (fun (f : L.field) -> f.L.name) v.L.variant_fields)

(* ---------- the line pass ---------- *)

(** A field as declared, before its kind is resolved from uses. *)
type field_raw = { fr_var : string; fr_index : int }

(** Parse and validate a narrowing-view source. The line pass answers what a
    single line can (spelling, duplicates, the ledger shape of the script
    pattern); the post-pass resolves every name against every binding, so
    declaration and use order never matters. Both report the first failure
    with its line. *)
let parse (lines : (int * string) list) : (program, string * int option) result =
  let module FK = Cabol_backend.Residual_sc_fragment in
  let err = ref None in
  let err_line = ref None in
  let fail lineno msg =
    if !err = None then (err_line := Some lineno; err := Some msg)
  in
  let version = ref None in
  let ctx = ref None in
  let script = ref None in
  let datum = ref None in
  let redeemer = ref None in
  let tx = ref None in
  let signers = ref None in
  let validity = ref None in
  let members = ref [] in
  let deadline = ref None in
  let mint_one = ref false in
  let authority = ref None in
  let mint_line = ref 0 in
  let always_accept = ref false in
  let always_accept_line = ref 0 in
  let parse_version lineno arg =
    match String.lowercase_ascii (squish arg) with
    | "v1" -> Some Cabol_backend.Backend_config.Cardano_uplc_v1
    | "v2" -> Some Cabol_backend.Backend_config.Cardano_uplc_v2
    | "v3" -> Some Cabol_backend.Backend_config.Cardano_uplc_v3
    | v ->
        fail lineno
          (Printf.sprintf
             "residual SC surface: unsupported Plutus version %S: expected \
              plutus(v1), plutus(v2), or plutus(v3)"
             v);
        None
  in
  (* The script pattern, checked against the shared ledger shape here: the
     variant must exist, the arity must match, and every position except the
     Spending Maybe binds nothing — no leg reads those fields yet, and a
     binding with no reader has no kind and no meaning. *)
  let parse_script lineno pat =
    match pat with
    | P_fun (name, args) -> (
        let resolved =
          String.lowercase_ascii name |> String.capitalize_ascii |> L.variant
        in
        match resolved with
        | None ->
            fail lineno
              (Printf.sprintf
                 "residual SC surface: script narrows one of the six V3 \
                  ScriptInfo variants — %s; found %S"
                 (variant_catalog ()) name);
            None
        | Some variant -> (
            let want = List.length variant.L.variant_fields in
            let got = List.length args in
            if want <> got then (
              fail lineno
                (Printf.sprintf
                   "residual SC surface: %s carries %s in the V3 ledger \
                    (%s); the pattern has %d"
                   variant.L.variant_name
                   (if want = 1 then "one field"
                    else Printf.sprintf "%d fields" want)
                   (variant_field_names variant)
                   got);
              None)
            else
              let rec walk (fs : L.field list) as_ =
                match (fs, as_) with
                | [], [] -> Ok None
                | f :: frest, a :: arest -> (
                    let is_maybe =
                      String.equal variant.L.variant_name "Spending"
                      && String.equal f.L.name "datum"
                    in
                    if is_maybe then
                      match a with
                      | P_anon ->
                          walk frest arest |> Result.map (fun _ -> None)
                      | P_fun ("just", [ P_var d ]) ->
                          walk frest arest |> Result.map (fun _ -> Some d)
                      | P_fun ("just", [ p ]) ->
                          Error
                            (Printf.sprintf
                               "residual SC surface: just(D) binds the datum \
                                for a datum(D, name(Fields)) goal; %s narrows \
                                the record, not the Maybe"
                               (pat_spelling p))
                      | P_fun ("nothing", _) | P_atom "nothing" ->
                          Error
                            "residual SC surface: requiring an absent datum \
                             is not wired — the backend reads the datum but \
                             cannot prove Nothing; narrow it with just(D) or \
                             leave the position as _"
                      | other ->
                          Error
                            (Printf.sprintf
                               "residual SC surface: the Maybe position of \
                                Spending takes just(D) or _; %s is not one"
                               (pat_spelling other))
                    else
                      match a with
                      | P_anon -> walk frest arest
                      | P_var v ->
                          Error
                            (Printf.sprintf
                               "residual SC surface: %s is bound in the %s \
                                field of the %s variant, but no leg reads it \
                                yet — write _ (or _%s) in its position"
                               v f.L.name variant.L.variant_name v)
                      | other ->
                          Error
                            (Printf.sprintf
                               "residual SC surface: the %s field of the %s \
                                variant binds _ or a variable; %s is not one"
                               f.L.name variant.L.variant_name
                               (pat_spelling other)))
                | (leftover_fields, leftover_args) ->
                    raise
                      (Internal_invariant
                         (Printf.sprintf
                            "residual_sc_narrowing: variant %s field/argument                              walk mismatch (fields %d, arguments %d)"
                            variant.L.variant_name
                            (List.length leftover_fields)
                            (List.length leftover_args)))
              in
              match walk variant.L.variant_fields args with
              | Error m ->
                  fail lineno m;
                  None
              | Ok datum_var -> Some (variant, datum_var)))
    | other ->
        fail lineno
          (Printf.sprintf
             "residual SC surface: the script goal narrows a ScriptInfo \
              variant: script(Ctx, spending(_Ref, just(D))); %s is not one"
             (pat_spelling other));
        None
  in
  (* The record shapes of the datum and the redeemer: positional fields, each
     a variable or _. Kinds are not written — the post-pass resolves them
     from uses. A shape that binds nothing would narrow nothing — the walk
     would never run and the proof would silently vanish — so at least one
     field is named. *)
  let parse_shape ~subject lineno shape_pat =
    match shape_pat with
    | P_fun (name, args) ->
        if not (is_label_token name) then
          (fail lineno
             (Printf.sprintf
                "residual SC surface: the %s record name %S must be a \
                 lowercase name"
                subject name);
           None)
        else
          let rec loop idx = function
            | [] -> Ok []
            | a :: rest -> (
                match a with
                | P_anon -> (
                    match loop (idx + 1) rest with
                    | Ok bs -> Ok ({ fr_var = ""; fr_index = idx } :: bs)
                    | Error m -> Error m)
                | P_var v -> (
                    match loop (idx + 1) rest with
                    | Ok bs ->
                        Ok ({ fr_var = v; fr_index = idx } :: bs)
                    | Error m -> Error m)
                | other ->
                    Error
                      (Printf.sprintf
                         "residual SC surface: a %s field binds a variable \
                          or _; %s is not one"
                         subject (pat_spelling other)))
          in
          (match loop 0 args with
           | Error m ->
               fail lineno m;
               None
           | Ok fields ->
               if List.for_all (fun field -> field.fr_var = "") fields then
                 (fail lineno
                    (Printf.sprintf
                       "residual SC surface: %s(%s) narrows nothing — every \
                        position is _; name at least one field"
                       subject name);
                  None)
               else Some (name, fields))
    | other ->
        fail lineno
          (Printf.sprintf
             "residual SC surface: the %s narrows a record: name(Field, ...); \
              %s is not one"
             subject (pat_spelling other));
        None
  in
  let old_leg_spelling =
    "the earlier surfaces' legs hide the path; this view writes it: \
     tx(Ctx, Tx), signatories(Tx, S), member(B, S), validity_from(Tx, F), \
     F >= N"
  in
  List.iter
    (fun (lineno, line) ->
      if !err = None then err_line := Some lineno;
      if !err = None then begin
        let trimmed = String.trim line in
        match directive_split line with
        | Some ("residual_sc", None) ->
            (* Optional sugar: selects the residual route. The goals already
               state the query. *)
            ()
        | Some ("residual_sc", Some _) ->
            fail lineno
              "residual SC surface: the residual goal takes no argument \
               (:- residual_sc.)"
        | Some ("plutus", Some arg) ->
            if !version <> None then
              fail lineno "residual SC surface: duplicate :- plutus declarations"
            else
              (match parse_version lineno arg with
               | Some target -> version := Some (target, lineno)
               | None -> ())
        | Some ("plutus", None) ->
            fail lineno
              "residual SC surface: the Plutus version declaration needs an \
               argument: :- plutus(v3)."
        | Some ("context", Some arg) ->
            let name = String.trim arg in
            if !ctx <> None then
              fail lineno "residual SC surface: duplicate :- context declarations"
            else if not (is_var_token name) then
              fail lineno
                "residual SC surface: :- context names the script argument \
                 with an uppercase variable: :- context(Ctx)."
            else ctx := Some (name, lineno)
        | Some ("context", None) ->
            fail lineno
              "residual SC surface: the context declaration names the \
               argument: :- context(Ctx)."
        | Some ("purpose", _) ->
            fail lineno
              "residual SC surface: the purpose is the narrowing — state it \
               as script(Ctx, spending(...)); the :- purpose declaration is \
               the record view's spelling"
        | Some (name, _) ->
            fail lineno
              (Printf.sprintf
                 "residual SC surface: unexpected directive :- %s; the \
                  narrowing view allows plutus, context, and residual_sc"
                 name)
        | None ->
            if String.length trimmed >= 2 && String.sub trimmed 0 2 = ":-" then
              fail lineno
                "residual SC surface: a directive ends with '.' — :- \
                 plutus(v3). or :- context(Ctx)."
            else
              (* A goal line ends with '.' or ',': the design writes the body
                 as one conjunction across lines, the earlier views as one
                 fact per line. Both spell the same single conjunction, and
                 one line may carry several goals — the design's
                 [signatories(Tx, Signers), member(B, Signers),] does. *)
              let n = String.length trimmed in
              if n = 0 then ()
              else if trimmed.[n - 1] <> '.' && trimmed.[n - 1] <> ',' then
                fail lineno
                  "residual SC surface: every goal ends with '.' or ','"
              else begin
                let body = String.trim (String.sub trimmed 0 (n - 1)) in
                match split_args body with
                | None ->
                    fail lineno
                      "residual SC surface: the goal line has unbalanced \
                       parentheses"
                | Some goals ->
                  List.iter
                    (fun goal ->
                       let trimmed = goal in
                       let body = goal in
                       let low = String.lowercase_ascii goal in
                if starts_with_ci trimmed "datum_type(" then
                  fail lineno
                    "residual SC surface: datum_type is the record view's \
                     declaration; this view reaches the datum through \
                     just(D) and narrows it with datum(D, name(Fields))"
                else if starts_with_ci trimmed "datum(" then begin
                  match goal_of_string body with
                  | Error m -> fail lineno m
                  | Ok (_, args) -> (
                      match args with
                      | ([] | [ _ ]) ->
                          fail lineno
                            "residual SC surface: datum(...) field declarations \
                             are the earlier views; this view narrows the \
                             datum bound by just(D): datum(D, name(Fields))"
                      | [ d; shape ] -> (
                          if !datum <> None then
                            fail lineno
                              "residual SC surface: the datum is narrowed twice"
                          else
                            match d with
                            | P_var v -> (
                                match parse_shape ~subject:"datum" lineno shape with
                                | Some (name, fields) ->
                                    datum := Some (v, name, fields, lineno)
                                | None -> ())
                            | other ->
                                fail lineno
                                  (Printf.sprintf
                                     "residual SC surface: datum narrows the \
                                      Maybe payload bound by just(...); %s is \
                                      not a variable"
                                     (pat_spelling other)))
                      | _ ->
                          fail lineno
                            "residual SC surface: malformed datum goal (expected \
                             datum(D, name(Field, ...)))")
                end
                else if starts_with_ci trimmed "redeemer(" then begin
                  match goal_of_string body with
                  | Error m -> fail lineno m
                  | Ok (_, args) -> (
                      match args with
                      | [] | [ _ ] ->
                          fail lineno
                            "residual SC surface: the redeemer declaration is \
                             the record view's; this view projects the path: \
                             redeemer(Ctx, R) or redeemer(Ctx, name(Fields))"
                      | [ used_ctx; shape ] ->
                          if !redeemer <> None then
                            fail lineno
                              "residual SC surface: the redeemer is projected \
                               twice"
                          else begin
                            let ctx_name =
                              match used_ctx with
                              | P_var v -> v
                              | other -> pat_spelling other
                            in
                            match shape with
                            | P_var v ->
                                redeemer := Some (ctx_name, `Bare (v, lineno))
                            | P_anon ->
                                fail lineno
                                  "residual SC surface: there is no ignore \
                                   marker — a program either projects a value \
                                   or does not mention it; drop the redeemer \
                                   goal or bind it"
                            | _ -> (
                                match
                                  parse_shape ~subject:"redeemer" lineno shape
                                with
                                | Some (name, fields) ->
                                    redeemer :=
                                      Some (ctx_name, `Record (name, fields, lineno))
                                | None -> ())
                          end
                      | _ ->
                          fail lineno
                            "residual SC surface: malformed redeemer goal \
                             (expected redeemer(Ctx, R) or \
                             redeemer(Ctx, name(Field, ...)))")
                end
                else if is_always_accept_line trimmed then begin
                  if !always_accept then
                    fail lineno
                      "residual SC surface: duplicate always_accept goals"
                  else (
                    always_accept := true;
                    always_accept_line := lineno)
                end
                else if
                  starts_with_ci trimmed "tx_signed_by("
                  || starts_with_ci trimmed "tx_lower_bound("
                  || starts_with_ci trimmed "tx_paid_to("
                  || starts_with_ci trimmed "tx_redeemer_message("
                  || starts_with_ci trimmed "tx_redeemer_sha256("
                  || starts_with_ci low "tx_signer_count"
                then fail lineno ("residual SC surface: " ^ old_leg_spelling)
                else if
                  String.starts_with ~prefix:"fact " low
                  || String.starts_with ~prefix:"rule " low
                  || String.starts_with ~prefix:"threshold" low
                  || String.starts_with ~prefix:"forbid" low
                  || String.starts_with ~prefix:"predicate" low
                  || String.starts_with ~prefix:"column" low
                then
                  fail lineno
                    "residual SC surface: FACT/RULE/THRESHOLD not allowed on \
                     residual_sc route (use normal CardaLog path)"
                else if body = "mints_exactly_one" then begin
                  if !mint_one then
                    fail lineno
                      "residual SC surface: duplicate mints_exactly_one facts"
                  else (mint_one := true; mint_line := lineno)
                end
                else if starts_with_ci trimmed "authority_spent(" then begin
                  match goal_of_string body with
                  | Error m -> fail lineno m
                  | Ok (_, args) -> (
                      match args with
                      | [ txid; P_int idx ] ->
                          let tx_name =
                            match txid with
                            | P_lit l -> l
                            | P_atom a -> a
                            | other ->
                                pat_spelling other (* refused below, nonempty *)
                          in
                          (match int_of_string_opt idx with
                           | Some index when index >= 0 && tx_name <> "" -> (
                               match
                                 Cabol_backend.Residual_line_dsl
                                 .normalize_source_txid ~line:lineno tx_name
                               with
                               | Ok tx_norm ->
                                   if !authority <> None then
                                     fail lineno
                                       "residual SC surface: duplicate \
                                        authority_spent facts"
                                   else (
                                     authority := Some (tx_norm, index);
                                     mint_line := lineno)
                               | Error (msg, line) -> fail line msg)
                           | _ ->
                               fail lineno
                                 "residual SC surface: authority_spent expects \
                                  (\"<tx-id>\", <non-negative index>)")
                      | _ ->
                          fail lineno
                            "residual SC surface: authority_spent expects \
                             (\"<tx-id>\", <index>)")
                end
                else if
                  (not (String.contains trimmed '('))
                  && (String.contains trimmed '>'
                      || String.contains trimmed '<'
                      || String.contains trimmed '=')
                then begin
                  (* The comparison leg, the only operator: the left side is
                     the validity lower bound, the right a literal or a
                     narrowed field. *)
                  match String.index_opt trimmed '>' with
                  | Some i
                    when i + 1 < String.length trimmed && trimmed.[i + 1] = '='
                  -> (
                      let lhs = String.trim (String.sub trimmed 0 i) in
                      let rhs =
                        String.trim
                          (String.sub trimmed (i + 2)
                             (String.length trimmed - i - 2))
                      in
                      if String.contains rhs '>' || String.contains rhs '<' then
                        fail lineno
                          "residual SC surface: >= is the only comparison"
                      else if !deadline <> None then
                        fail lineno
                          "residual SC surface: the validity lower bound is \
                           compared twice"
                      else if not (is_var_token lhs) then
                        fail lineno
                          (Printf.sprintf
                             "residual SC surface: the left of >= is the \
                              validity lower bound, a variable bound by \
                              validity_from(Tx, From); %S is not one"
                             lhs)
                      else
                        match int_of_string_opt rhs with
                        | Some d -> deadline := Some (lhs, Dd_lit d, lineno)
                        | None ->
                            if is_var_token rhs then
                              deadline := Some (lhs, Dd_var rhs, lineno)
                            else
                              fail lineno
                                (Printf.sprintf
                                   "residual SC surface: the right of >= is \
                                    an integer or a narrowed field; %S is \
                                    neither"
                                   rhs))
                  | _ ->
                      fail lineno "residual SC surface: >= is the only comparison"
                end
                else
                  match goal_of_string body with
                  | Error m -> fail lineno m
                  | Ok (name, args) -> (
                      match String.lowercase_ascii name with
                      | "script" -> (
                          let parsed =
                            match args with
                            | [ P_var v; pat ] -> Some (v, pat)
                            | [ other; _ ] ->
                                fail lineno
                                  (Printf.sprintf
                                     "residual SC surface: script's first \
                                      argument is the script argument, an \
                                      uppercase variable; %s is not one"
                                     (pat_spelling other));
                                None
                            | _ ->
                                fail lineno
                                  "residual SC surface: malformed script goal \
                                   (expected script(Ctx, spending(_Ref, \
                                    just(D))))";
                                None
                          in
                          if !script <> None then
                            fail lineno
                              "residual SC surface: the script purpose is \
                               narrowed twice; one narrowing states the purpose"
                          else
                            match parsed with
                            | Some (v, pat) -> (
                                match parse_script lineno pat with
                                | Some (variant, datum_var) ->
                                    script := Some (v, variant, datum_var, lineno)
                                | None -> ())
                            | None -> ())
                      | "tx" -> (
                          match args with
                          | [ P_var c; P_var t ] ->
                              if !tx <> None then
                                fail lineno
                                  "residual SC surface: the transaction is \
                                   projected twice"
                              else tx := Some (c, t, lineno)
                          | [ _; P_anon ] ->
                              fail lineno
                                "residual SC surface: tx(Ctx, _) names nothing; \
                                 bind the transaction or drop the goal"
                          | _ ->
                              fail lineno
                                "residual SC surface: malformed tx goal \
                                 (expected tx(Ctx, Tx))")
                      | "signatories" -> (
                          match args with
                          | [ P_var t; P_var s ] ->
                              if !signers <> None then
                                fail lineno
                                  "residual SC surface: the signatories are \
                                   projected twice"
                              else signers := Some (t, s, lineno)
                          | _ ->
                              fail lineno
                                "residual SC surface: malformed signatories \
                                 goal (expected signatories(Tx, Signers))")
                      | "validity_from" -> (
                          match args with
                          | [ P_var t; P_var f ] ->
                              if !validity <> None then
                                fail lineno
                                  "residual SC surface: the validity lower \
                                   bound is projected twice"
                              else validity := Some (t, f, lineno)
                          | _ ->
                              fail lineno
                                "residual SC surface: malformed validity_from \
                                 goal (expected validity_from(Tx, From))")
                      | "member" -> (
                          match args with
                          | [ probe; P_var s ] -> (
                              match probe with
                              | P_var v ->
                                  members := (M_var v, s, lineno) :: !members
                              | P_lit l | P_atom l -> (
                                  match
                                    Cabol_backend.Residual_line_dsl
                                    .normalize_source_keyhash ~line:lineno l
                                  with
                                  | Ok key ->
                                      members := (M_lit key, s, lineno) :: !members
                                  | Error (msg, _) -> fail lineno msg)
                              | other ->
                                  fail lineno
                                    (Printf.sprintf
                                       "residual SC surface: member compares a \
                                        key or a narrowed field; %s is not one"
                                       (pat_spelling other)))
                          | _ ->
                              fail lineno
                                "residual SC surface: malformed member goal \
                                 (expected member(Key, Signers))")
                      | other ->
                          ignore other;
                          fail lineno
                            (Printf.sprintf
                               "residual SC surface: substantive line %S is \
                                not a narrowing-view goal"
                               trimmed))
                    ) goals
              end
      end)
    lines;
  (* ---------- the post-pass: declaredness, paths, kinds ---------- *)
  let located msg line = Error (msg, Some line) in
  match !err with
  | Some msg -> Error (msg, !err_line)
  | None ->
      (* [:- residual_sc.] is optional sugar. The script narrowing, member/2,
         and the other goals already state the residual query. *)
      if !version = None then
        located
          "residual SC surface: the program does not declare its Plutus \
           version; state :- plutus(v3)."
          (match !ctx with Some (_, l) -> l | None -> 1)
      else if !ctx = None then
        located
          "residual SC surface: the program does not name its script \
           argument; state :- context(Ctx)."
          (match !version with Some (_, l) -> l | None -> 1)
      else
        let ctx_name, ctx_line = Option.get !ctx in
        let target, _ = Option.get !version in
        if !script = None then
          located
            "residual SC surface: the program does not narrow its script \
             purpose; state script(Ctx, spending(_Ref, just(D)))"
            ctx_line
        else
          let script_ctx, variant, datum_var, script_line = Option.get !script in
          (* Every goal that takes the context must name the declared
             argument — an unrecognized name is an error, never a different
             root. *)
          let ctx_uses =
            [ [ (script_ctx, script_line, "script") ];
              (match !tx with
               | Some (c, _, l) -> [ (c, l, "tx") ]
               | None -> []);
              (match !redeemer with
               | Some (c, `Bare (_, l)) -> [ (c, l, "redeemer") ]
               | Some (c, `Record (_, _, l)) -> [ (c, l, "redeemer") ]
               | None -> []) ]
            |> List.concat
          in
          let ctx_mismatch =
            List.find_opt (fun (c, _, _) -> not (String.equal c ctx_name)) ctx_uses
          in
          (* The two narrowings must agree: just(D) without a record to read,
             or a record without the just that reaches it. *)
          let just_datum_mismatch =
            match (datum_var, !datum) with
            | Some d, None ->
                Some
                  ( Printf.sprintf
                      "residual SC surface: just(%s) narrows the datum; \
                       follow it with datum(%s, name(Fields))"
                      d d,
                    script_line )
            | None, Some (dv, _, _, dline) ->
                Some
                  ( Printf.sprintf
                      "residual SC surface: the datum goal narrows %s, but \
                       the script pattern left the Maybe unwritten; write \
                       just(%s) in spending(_, just(%s))"
                      dv dv dv,
                    dline )
            | Some d, Some (dv, _, _, dline) when not (String.equal d dv) ->
                Some
                  ( Printf.sprintf
                      "residual SC surface: datum narrows the Maybe payload \
                       bound by just(%s); %s is not it"
                      d dv,
                    dline )
            | _ -> None
          in
          let mint_misclaim =
            if
              (not !mint_one) && !authority = None
              || String.equal variant.L.variant_name "Minting"
            then None
            else
              Some
                ( Printf.sprintf
                    "residual SC surface: mints_exactly_one/authority_spent \
                     claim the Minting purpose; this program narrows %s"
                    variant.L.variant_name,
                  !mint_line )
          in
          let always_accept_mix =
            if not !always_accept then None
            else if
              !members <> [] || !deadline <> None || !mint_one
              || !authority <> None
            then
              Some
                ( "residual SC surface: always_accept states no condition and \
                   cannot be combined with other facts",
                  !always_accept_line )
            else None
          in
          (* The binding table: one entry per name the source binds. *)
          let datum_fields_raw =
            match !datum with
            | Some (_, name, fields, dline) ->
                List.filter_map
                  (fun (fr : field_raw) ->
                    if fr.fr_var = "" then None
                    else
                      Some
                        ( fr.fr_var,
                          Printf.sprintf "datum field %d of %s"
                            (fr.fr_index + 1) name,
                          dline ))
                  fields
            | None -> []
          in
          let redeemer_fields_raw, redeemer_bare_raw =
            match !redeemer with
            | Some (_, `Record (name, fields, rline)) ->
                ( List.filter_map
                    (fun (fr : field_raw) ->
                      if fr.fr_var = "" then None
                      else
                        Some
                          ( fr.fr_var,
                            Printf.sprintf "redeemer field %d of %s"
                              (fr.fr_index + 1) name,
                            rline ))
                    fields,
                [] )
            | Some (_, `Bare (v, rline)) -> ([], [ (v, "the redeemer", rline) ])
            | None -> ([], [])
          in
          let path_raw =
            [ [ (ctx_name, "the script argument", ctx_line) ];
              (match !tx with
               | Some (_, t, l) -> [ (t, "the transaction", l) ]
               | None -> []);
              (match !signers with
               | Some (_, s, l) -> [ (s, "the signatories list", l) ]
               | None -> []);
              (match !validity with
               | Some (_, f, l) -> [ (f, "the validity lower bound", l) ]
               | None -> []) ]
            |> List.concat
          in
          let just_raw =
            match datum_var with
            | Some d -> [ (d, "the datum bound by just(...)", script_line) ]
            | None -> []
          in
          let bindings =
            just_raw @ datum_fields_raw @ redeemer_fields_raw @ redeemer_bare_raw
            @ path_raw
          in
          (* A name bound by two narrowings is a collision, reported at the
             later binding — the one that introduced it. *)
          let find_dup () =
            let sorted =
              List.sort (fun (_, _, a) (_, _, b) -> compare a b) bindings
            in
            let rec scan prev = function
              | [] -> None
              | (name, desc, line) :: rest -> (
                  match
                    List.find_opt
                      (fun (n, _, l) -> String.equal n name && l <> line)
                      prev
                  with
                  | Some (_, earlier_desc, _) ->
                      Some (name, earlier_desc, desc, line)
                  | None -> scan ((name, desc, line) :: prev) rest)
            in
            scan [] sorted
          in
          (* Kinds are resolved from uses: member demands bytes, >= demands
             an integer. A field with no use has no kind — and no reason to
             exist. *)
          let member_uses =
            List.filter_map
              (function
                | M_var v, _, l -> Some (v, l, `Bytes)
                | _ -> None)
              !members
          in
          let deadline_use =
            match !deadline with
            | Some (_, Dd_var v, l) -> [ (v, l, `Int) ]
            | _ -> []
          in
          let uses = member_uses @ deadline_use in
          let field_vars =
            List.map (fun (v, _, _) -> v) (datum_fields_raw @ redeemer_fields_raw
                                           @ redeemer_bare_raw)
          in
          let kind_of_var v =
            let v_uses =
              List.filter (fun (u, _, _) -> String.equal u v) uses
            in
            match v_uses with
            | [] -> `None
            | [ (_, _, k) ] -> `One k
            | (_, _, k1) :: _ ->
                if List.for_all (fun (_, _, k) -> k = k1) v_uses then `One k1
                else
                  (* the conflicting use is the later one *)
                  let later =
                    List.fold_left
                      (fun acc (_, l, k) -> if k <> k1 && l > acc then l else acc)
                      0 v_uses
                  in
                  `Conflict later
          in
          let path_desc v =
            List.find_opt
              (fun (n, _, _) -> String.equal n v)
              path_raw
          in
          let member_problems =
            List.filter_map
              (fun (leg, s, l) ->
                match leg with
                | M_lit _ -> (
                    (* the list argument must be the signatories variable *)
                    match !signers with
                    | None ->
                        Some
                          ( "residual SC surface: member reads a list bound \
                             by signatories(Tx, Signers); state that goal",
                            l )
                    | Some (_, sv, _) ->
                        if String.equal s sv then None
                        else
                          Some
                            ( Printf.sprintf
                                "residual SC surface: member's second \
                                 argument is the signatories list; %s is not \
                                 it"
                                s,
                              l ))
                | M_var v -> (
                    let list_problem =
                      match !signers with
                      | None ->
                          Some
                            ( "residual SC surface: member reads a list bound \
                               by signatories(Tx, Signers); state that goal",
                              l )
                      | Some (_, sv, _) ->
                          if String.equal s sv then None
                          else
                            Some
                              ( Printf.sprintf
                                  "residual SC surface: member's second \
                                   argument is the signatories list; %s is \
                                   not it"
                                  s,
                                l )
                    in
                    match list_problem with
                    | Some p -> Some p
                    | None -> (
                        if List.mem v field_vars then None
                        else
                          match path_desc v with
                          | Some (_, desc, _) ->
                              Some
                                ( Printf.sprintf
                                    "residual SC surface: member compares \
                                     public key hashes; %s is %s"
                                    v desc,
                                  l )
                          | None ->
                              Some
                                ( Printf.sprintf
                                    "residual SC surface: member names %s, \
                                     which no datum or redeemer narrowing \
                                     binds"
                                    v,
                                  l ))))
              (List.rev !members)
          in
          let deadline_problem =
            match !deadline with
            | None -> None
            | Some (lhs, Dd_lit _, l) ->
                let vproblem =
                  match !validity with
                  | None ->
                      Some
                        ( "residual SC surface: the left of >= is the \
                           validity lower bound; state \
                           validity_from(Tx, From)",
                          l )
                  | Some (_, fv, _) ->
                      if String.equal lhs fv then None
                      else
                        Some
                          ( Printf.sprintf
                              "residual SC surface: the left of >= is the \
                               validity lower bound %s; %s is not it"
                              fv lhs,
                            l )
                in
                vproblem
            | Some (lhs, Dd_var v, l) ->
                let vproblem =
                  match !validity with
                  | None ->
                      Some
                        ( "residual SC surface: the left of >= is the \
                           validity lower bound; state \
                           validity_from(Tx, From)",
                          l )
                  | Some (_, fv, _) ->
                      if String.equal lhs fv then None
                      else
                        Some
                          ( Printf.sprintf
                              "residual SC surface: the left of >= is the \
                               validity lower bound %s; %s is not it"
                              fv lhs,
                            l )
                in
                match vproblem with
                | Some p -> Some p
                | None -> (
                    if List.mem v field_vars then None
                    else
                      match path_desc v with
                      | Some (_, desc, _) ->
                          Some
                            ( Printf.sprintf
                                "residual SC surface: >= compares times; %s \
                                 is %s"
                                v desc,
                              l )
                      | None ->
                          Some
                            ( Printf.sprintf
                                "residual SC surface: >= names %s, which no \
                                 datum or redeemer narrowing binds"
                                v,
                              l ))
          in
          let path_arg_problems =
            List.concat
              [ (match (!signers, !tx) with
                 | Some (t, _, l), Some (_, tv, _) ->
                     if String.equal t tv then []
                     else
                       [ ( Printf.sprintf
                             "residual SC surface: signatories projects the \
                              transaction; %s is not it — the transaction is \
                              %s"
                             t tv,
                           l ) ]
                 | Some (_, _, l), None ->
                     [ ( "residual SC surface: signatories projects the \
                          transaction; state tx(Ctx, Tx) first",
                         l ) ]
                 | None, _ -> []);
                (match (!validity, !tx) with
                 | Some (t, _, l), Some (_, tv, _) ->
                     if String.equal t tv then []
                     else
                       [ ( Printf.sprintf
                             "residual SC surface: validity_from projects the \
                              transaction; %s is not it — the transaction is \
                              %s"
                             t tv,
                           l ) ]
                 | Some (_, _, l), None ->
                     [ ( "residual SC surface: validity_from projects the \
                          transaction; state tx(Ctx, Tx) first",
                         l ) ]
                 | None, _ -> []) ]
          in
          (* Path bindings must be read too: the transaction by a path from
             it, the signatories list by a member, the validity lower bound by
             a comparison. Field bindings are the kind pass's business — a
             field with no use has no kind. *)
          let unused_problem =
            let used name =
              List.exists (fun (u, _, _) -> String.equal u name) uses
              || List.exists (fun (_, s, _) -> String.equal s name) !members
              || (match !signers with
                  | Some (t, _, _) -> String.equal t name
                  | None -> false)
              || (match !validity with
                  | Some (t, _, _) -> String.equal t name
                  | None -> false)
              || (match !deadline with
                  | Some (lhs, _, _) -> String.equal lhs name
                  | None -> false)
            in
            List.find_map
              (fun (name, _, line) ->
                if String.equal name ctx_name || used name then None
                else Some (name, line))
              path_raw
          in
          let kind_problem =
            List.find_map
              (fun (v, desc, line) ->
                match kind_of_var v with
                | `None ->
                    Some
                    ( Printf.sprintf
                        "residual SC surface: %s (%s) is bound but never \
                         read; write _ in its position or read it"
                        v desc,
                      line )
                | `One _ -> None
                | `Conflict l ->
                    Some
                      ( Printf.sprintf
                          "residual SC surface: %s is read both as a public \
                           key hash (member) and as a time (>=)"
                          v,
                        l ))
              (datum_fields_raw @ redeemer_fields_raw @ redeemer_bare_raw)
          in
          let first_problem =
            match ctx_mismatch with
            | Some (c, l, goal) ->
                Some
                  ( Printf.sprintf
                      "residual SC surface: the %s goal names the argument \
                       %s, but the argument is %s (declared on line %d)"
                      goal c ctx_name ctx_line,
                    l )
            | None -> (
                match just_datum_mismatch with
                | Some p -> Some p
                | None -> (
                    match mint_misclaim with
                    | Some p -> Some p
                    | None -> (
                    match always_accept_mix with
                    | Some p -> Some p
                    | None -> (
                        match find_dup () with
                        | Some (name, earlier_desc, later_desc, line) ->
                            Some
                              ( Printf.sprintf
                                  "residual SC surface: %s is bound twice — \
                                   %s and %s; a name has one binding"
                                  name earlier_desc later_desc,
                                line )
                        | None -> (
                            match member_problems with
                            | p :: _ -> Some p
                            | [] -> (
                                match deadline_problem with
                                | Some p -> Some p
                                | None -> (
                                    match path_arg_problems with
                                    | p :: _ -> Some p
                                    | [] -> (
                                        match unused_problem with
                                        | Some (name, line) ->
                                            Some
                                              ( Printf.sprintf
                                                  "residual SC surface: %s \
                                                   is bound but never read; \
                                                   drop the goal or read a \
                                                   path from it"
                                                  name,
                                                line )
                                        | None -> kind_problem))))))))
          in
          match first_problem with
          | Some (msg, line) -> located msg line
          | None ->
              let kinds =
                List.filter_map
                  (fun (v, _, _) ->
                    match kind_of_var v with
                    | `One `Bytes -> Some (v, FK.Datum_bytes)
                    | `One `Int -> Some (v, FK.Datum_int)
                    | _ -> None)
                  (datum_fields_raw @ redeemer_fields_raw @ redeemer_bare_raw)
              in
              let kind v =
                match List.assoc_opt v kinds with
                | Some k -> k
                | None ->
                    invalid_arg
                      ("cardalog residual SC narrowing: no kind resolved for "
                     ^ v)
              in
              let datum_shape =
                match !datum with
                | Some (dv, name, fields, dline) ->
                    Some
                      { ds_name = name;
                        ds_var = dv;
                        ds_fields =
                          List.map
                            (fun (fr : field_raw) ->
                              { fb_var = fr.fr_var;
                                fb_kind =
                                  (if fr.fr_var = "" then FK.Datum_int
                                   else kind fr.fr_var);
                                fb_index = fr.fr_index })
                            fields;
                        ds_line = dline }
                | None -> None
              in
              let redeemer_shape =
                match !redeemer with
                | Some (_, `Bare (v, rline)) ->
                    Some (R_bare { var = v; kind = kind v; line = rline })
                | Some (_, `Record (name, fields, rline)) ->
                    Some
                      (R_record
                         { name;
                           fields =
                             List.filter_map
                               (fun (fr : field_raw) ->
                                 if fr.fr_var = "" then None
                                 else
                                   Some
                                     { fb_var = fr.fr_var;
                                       fb_kind = kind fr.fr_var;
                                       fb_index = fr.fr_index })
                               fields;
                           line = rline })
                | None -> None
              in
              Ok
                {
                  p_target = target;
                  p_ctx = ctx_name;
                  p_ctx_line = ctx_line;
                  p_variant = variant;
                  p_script_line = script_line;
                  p_tx_line =
                    (match !tx with
                    | Some (_, _, lineno) -> Some lineno
                    | None -> None);
                  p_datum_var = datum_var;
                  p_datum = datum_shape;
                  p_redeemer = redeemer_shape;
                  p_members =
                    List.rev_map (fun (leg, _, l) -> (leg, l)) !members;
                  p_deadline =
                    (match !deadline with
                     | Some (_, Dd_lit d, l) -> Some (Dd_lit d, l)
                     | Some (_, Dd_var v, l) -> Some (Dd_var v, l)
                     | None -> None);
                  p_mint_one = !mint_one;
                  p_authority = !authority;
                  p_always_accept = !always_accept;
                }

(* ---------- lowering ---------- *)

(** Map the shared vocabulary's variant names onto the backend's purpose
    constructors — the one place this frontend spells the correspondence. *)
let guard_of_variant (v : L.variant_def) :
    Cabol_backend.Residual_sc_fragment.guard_purpose =
  match v.L.variant_name with
  | "Minting" -> Cabol_backend.Residual_sc_fragment.Guard_minting
  | "Spending" -> Cabol_backend.Residual_sc_fragment.Guard_spending
  | "Rewarding" -> Cabol_backend.Residual_sc_fragment.Guard_rewarding
  | "Certifying" -> Cabol_backend.Residual_sc_fragment.Guard_certifying
  | "Voting" -> Cabol_backend.Residual_sc_fragment.Guard_voting
  | "Proposing" -> Cabol_backend.Residual_sc_fragment.Guard_proposing
  | other ->
      invalid_arg
        ("cardalog residual SC narrowing: Ledger_v3 names no variant " ^ other)

let kernel_purpose_of_variant (v : L.variant_def) :
    Cabol_kernel.Script_context.purpose =
  match Cabol_kernel.Script_context.purpose_of_string v.L.variant_name with
  | Some p -> p
  | None ->
      invalid_arg
        ("cardalog residual SC narrowing: no kernel purpose for "
       ^ v.L.variant_name)

(** Lower a validated program. The narrowing's purpose is declared at the
    outermost position, so the gate is what the source narrowed and cannot
    disagree with the legs; inside it, the datum fields, the redeemer, the
    mint facts, then the legs — the same composition order the record view
    used, so the outermost guard is the only one that could ever apply. One
    artifact serves every agreement: every compared value is read on chain
    from the bound variables, not folded in from the source. *)
let compile_with ?requested_optimization ?(residual_mode = Arts.Residual) (p : program) :
    Cabol_backend.Compile.compile_outcome =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let module Enrolled = Cabol_backend.Enrolled_sc_fragment in
  let fail m = invalid_arg ("cardalog residual SC narrowing: " ^ m) in
  let output_context = Cardalog_public_private.current_output () in
  let loc line =
    { Cabol_common.Ast.filename =
        (match output_context with
        | Some context -> context.source_file
        | None -> "cardalog-residual-sc.clog");
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  (* Each constructor receives the root occurrence it actually projects.
     Inner fragments keep their own sites when the outer fragment wraps them.
     Raw program callers retain their original line-only locations. *)
  let occurrence_site select name line : Fragment.site =
    let fallback = site name line in
    match output_context with
    | None -> fallback
    | Some context ->
        { fallback with loc =
            Option.value (select context.occurrences) ~default:fallback.loc }
  in
  let script_site = occurrence_site (fun origins -> origins.script) in
  let tx_site = occurrence_site (fun origins -> origins.transaction) in
  let redeemer_site = occurrence_site (fun origins -> origins.redeemer) in
  let get x = match x with
    | Ok v -> v
    | Error e -> fail (Fragment.error_message e)
  in
  let guard = guard_of_variant p.p_variant in
  let ctx = p.p_ctx in
  let scope = get (Fragment.scope "cardalog-m8-narrowing") in
  (* The innermost demand: the validity comparison, then the member legs in
     source order, reading bound variables by source name. The standalone
     [core] keeps the baseline nesting (each leg decodes ScriptContext and
     TxInfo again); [core_in_context] reads the same values from one shared
     decoded context instead. Every site, reject, and bound-variable lookup
     is identical, so only repeated decodes disappear. *)
  let lookup_bound bound var =
    match List.assoc_opt var bound with
    | Some binder -> binder
    | None -> fail ("variable " ^ var ^ " is not bound by a narrowing")
  in
  let core_in_context (context : Fragment.decoded_context)
      (bound : (string * string) list) =
    let lookup = lookup_bound bound in
    let accept =
      get (Fragment.unit_success ~scope ~site:(site "m8-accept" 1))
    in
    let validity =
      match p.p_deadline with
      | None -> accept
      | Some (Dd_lit d, line) ->
          get
            (Fragment.validity_starts_at_or_after_in_context ~context
               ~deadline:d ~site:(tx_site "m8-validity" line)
               ~reject:"cardalog: the validity range starts before the \
                        required time"
               ~success:accept)
      | Some (Dd_var v, line) ->
          get
            (Fragment.validity_starts_at_or_after_bound_in_context ~context
               ~deadline_var:(lookup v)
               ~site:(tx_site ("m8-validity-" ^ v) line)
               ~reject:
                 ("cardalog: the validity range starts before " ^ v)
               ~success:accept)
    in
    let _, folded =
      List.fold_left
        (fun (i, acc) (leg, line) ->
          match leg with
          | M_lit key ->
              let pkh =
                match
                  Cabol_backend.Residual_line_dsl.normalize_source_keyhash
                    ~line key
                with
                | Ok bytes -> bytes
                | Error (msg, _) -> fail msg
              in
              ( i + 1,
                get
                  (Enrolled.signer_present_in_context
                    ~bounds:Enrolled.bounds
                     ~overflow_site:(tx_site ("m8-member-" ^ string_of_int i) line)
                     ~overflow_reject:"CardaLog signatories exceed enrolled bound"
                     ~context
                     ~pkh:(Bytes.of_string pkh)
                     ~site:(tx_site ("m8-member-" ^ string_of_int i) line)
                     ~reject:"cardalog: the required signer is absent"
                     ~success:acc ()) )
          | M_var v ->
              ( i + 1,
                get
                  (Enrolled.signer_present_bound_in_context
                    ~bounds:Enrolled.bounds
                     ~overflow_site:
                       (tx_site
                          ("m8-member-bound-" ^ string_of_int i)
                          line)
                     ~overflow_reject:
                       "cardalog: the signatories list exceeds MAX 8"
                     ~context ~pkh_var:(lookup v)
                     ~site:(tx_site ("m8-member-" ^ string_of_int i) line)
                     ~reject:(v ^ " did not sign")
                     ~success:acc ()) ))
        (0, validity) p.p_members
    in
    folded
  in
  let core (bound : (string * string) list) =
    let lookup var =
      match List.assoc_opt var bound with
      | Some binder -> binder
      | None -> fail ("variable " ^ var ^ " is not bound by a narrowing")
    in
    let accept =
      get (Fragment.unit_success ~scope ~site:(site "m8-accept" 1))
    in
    let validity =
      match p.p_deadline with
      | None -> accept
      | Some (Dd_lit d, line) ->
          get
            (Fragment.validity_starts_at_or_after ~scope ~context_var:ctx
               ~deadline:d ~site:(tx_site "m8-validity" line)
               ~reject:"cardalog: the validity range starts before the \
                        required time"
               ~success:accept)
      | Some (Dd_var v, line) ->
          get
            (Fragment.validity_starts_at_or_after_bound ~scope
               ~context_var:ctx ~deadline_var:(lookup v)
               ~site:(tx_site ("m8-validity-" ^ v) line)
               ~reject:
                 ("cardalog: the validity range starts before " ^ v)
               ~success:accept)
    in
    let _, folded =
      List.fold_left
        (fun (i, acc) (leg, line) ->
          match leg with
          | M_lit key ->
              let pkh =
                match
                  Cabol_backend.Residual_line_dsl.normalize_source_keyhash
                    ~line key
                with
                | Ok bytes -> bytes
                | Error (msg, _) -> fail msg
              in
              ( i + 1,
                get
                  (Enrolled.signer_present
                    ~bounds:Enrolled.bounds ~scope ~context_var:ctx
                     ~pkh:(Bytes.of_string pkh)
                     ~overflow_site:(tx_site ("m8-member-" ^ string_of_int i) line)
                     ~overflow_reject:"CardaLog signatories exceed enrolled bound"
                     ~site:(tx_site ("m8-member-" ^ string_of_int i) line)
                     ~reject:"cardalog: the required signer is absent"
                     ~success:acc) )
          | M_var v ->
              ( i + 1,
                get
                  (Enrolled.signer_present_bound
                    ~bounds:Enrolled.bounds
                     ~overflow_site:
                       (tx_site
                          ("m8-member-bound-" ^ string_of_int i)
                          line)
                     ~overflow_reject:
                       "cardalog: the signatories list exceeds MAX 8"
                     ~scope ~context_var:ctx ~pkh_var:(lookup v)
                     ~site:(tx_site ("m8-member-" ^ string_of_int i) line)
                     ~reject:(v ^ " did not sign")
                     ~success:acc) ))
        (0, validity) p.p_members
    in
    folded
  in
  (* The mint facts wrap the core; they exist only under Minting, which the
     post-pass checked against the narrowing. *)
  let with_mint inner =
    if not p.p_mint_one then inner
    else
      get
        (Enrolled.minting_exactly_one_token
          ~bounds:Enrolled.bounds ~scope ~context_var:ctx
           ~site:(script_site "m8-mint-one" p.p_script_line)
           ~reject:"cardalog: policy must mint exactly one token" ~success:inner)
  in
  let with_authority inner =
    match p.p_authority with
    | None -> inner
    | Some (tx_id, index) ->
        get
          (Enrolled.minting_authority_input_spent
            ~bounds:Enrolled.bounds ~scope ~context_var:ctx
             ~tx_id:(Bytes.of_string tx_id) ~index
             ~site:(script_site "m8-mint-authority" p.p_script_line)
             ~reject:"cardalog: authority reference must be spent exactly once"
             ~success:inner)
  in
  (* The redeemer exists under every purpose, so its binders carry the
     narrowed purpose explicitly. *)
  let under_redeemer ~bound body =
    match p.p_redeemer with
    | Some (R_bare { var; kind; line }) ->
        Fragment.with_redeemer_value ~purpose:guard ~scope ~context_var:ctx
          ~element:kind ~site:(redeemer_site ("m8-redeemer-" ^ var) line)
          ~reject:("cardalog: the redeemer " ^ var ^ " is unreadable")
          ~body:(fun binder -> body ((var, binder) :: bound))
    | Some (R_record { name; fields; line }) ->
        let rec bind remaining bound =
          match remaining with
          | [] -> body bound
          | fb :: rest ->
              Fragment.with_redeemer_field ~purpose:guard ~scope
                ~context_var:ctx ~index:fb.fb_index ~element:fb.fb_kind
                ~site:
                  (redeemer_site
                     (Printf.sprintf "m8-redeemer-%s-%d" name fb.fb_index)
                     line)
                ~reject:
                  (Printf.sprintf
                     "cardalog: field %s of the redeemer record %s is \
                      unreadable"
                     fb.fb_var name)
                ~body:(fun binder ->
                  bind rest ((fb.fb_var, binder) :: bound))
        in
        bind fields bound
    | None -> body bound
  in
  (* A record redeemer read from one shared decoded context instead of
     re-decoding ScriptContext per field. The index, element, site, reject,
     and binder are identical to [under_redeemer]'s record case — which the
     backend documents as cost-only — so checks are unchanged. There is no
     bare-value entry point from a decoded context, so callers keep bare
     redeemers (and the Minting-only mint facts) on the standalone nesting. *)
  let under_redeemer_in_context (context : Fragment.decoded_context) ~bound
      body =
    match p.p_redeemer with
    | Some (R_record { name; fields; line }) ->
        let rec bind remaining bound =
          match remaining with
          | [] -> body bound
          | fb :: rest ->
              Fragment.with_redeemer_field_in_context ~context
                ~index:fb.fb_index ~element:fb.fb_kind
                ~site:
                  (redeemer_site
                     (Printf.sprintf "m8-redeemer-%s-%d" name fb.fb_index)
                     line)
                ~reject:
                  (Printf.sprintf
                     "cardalog: field %s of the redeemer record %s is \
                      unreadable"
                     fb.fb_var name)
                ~body:(fun binder ->
                  bind rest ((fb.fb_var, binder) :: bound))
        in
        bind fields bound
    | None -> body bound
    | Some (R_bare _) ->
        fail
          "cardalog residual SC narrowing: bare redeemers keep the standalone \
           nesting"
  in
  (* The datum envelope parameters shared by both nestings: the Constr 0 tag
     and exact arity over every declared position, the shape site/reject that
     used to guard the repeated walks, and the projected (non-skipped)
     fields. *)
  let datum_envelope =
    match p.p_datum with
    | None -> None
    | Some ds ->
        let arity =
          List.fold_left
            (fun count field -> max count (field.fb_index + 1))
            0 ds.ds_fields
        in
        let fields =
          List.filter (fun field -> field.fb_var <> "") ds.ds_fields
        in
        let shape_site =
          script_site ("m8-datum-" ^ ds.ds_name ^ "-shape") ds.ds_line
        in
        let shape_reject =
          Printf.sprintf
            "cardalog: datum record %s must be Constr 0 with exactly %d %s"
            ds.ds_name arity (if arity = 1 then "field" else "fields")
        in
        Some (ds, arity, shape_site, shape_reject, fields)
  in
  (* Project every datum field from one decoded envelope without re-decoding
     ScriptContext, ScriptInfo, Maybe, or the datum constructor. The envelope
     handle may come from the standalone checked scope or from the combined
     envelope+context scope; both hand the same adopted bindings to the same
     projections. *)
  let rec bind_datum_fields ds datum remaining bound body =
    match remaining with
    | [] -> body bound
    | fb :: rest ->
        Fragment.with_datum_field_in_decoded ~datum
          ~index:fb.fb_index ~element:fb.fb_kind
          ~site:
            (script_site
               (Printf.sprintf "m8-datum-%s-%d" ds.ds_name fb.fb_index)
               ds.ds_line)
          ~reject:
            (Printf.sprintf
               "cardalog: field %s of the datum record %s is unreadable"
               fb.fb_var ds.ds_name)
          ~body:(fun binder ->
            bind_datum_fields ds datum rest ((fb.fb_var, binder) :: bound)
              body)
  in
  (* One datum decode per program: the checked envelope below walks
     ScriptInfo, proves Spending, proves Just alongside the retained explicit
     Nothing rejection, and checks the Constr 0 tag and exact arity once;
     every field then projects from that decoded pair without re-decoding
     ScriptContext, ScriptInfo, Maybe, or the datum constructor. The shape
     site/reject that used to guard the repeated walks now guards this
     single scope, so the envelope check is unchanged. The envelope stays
     inside the decoded context, preserving the baseline failure order
     (context/TxInfo decode first, datum envelope second). *)
  let under_datum body =
    match datum_envelope with
    | Some (ds, arity, shape_site, shape_reject, fields) -> (
        match fields with
        | [] ->
            (* No projected field: keep the legacy envelope-only guard,
               exactly as the old walk left it — the retained Nothing
               predicate in the shared wrapper below belongs to projecting
               paths only. *)
            let* inner = body [] in
            Fragment.guard_spending_datum_constr ~scope ~context_var:ctx
              ~constr_tag:0 ~constr_arity:arity ~site:shape_site
              ~reject:shape_reject ~success:inner
        | _ :: _ ->
            Fragment.with_spending_datum_checked ~scope ~context_var:ctx
              ~constr_tag:0 ~constr_arity:arity ~site:shape_site
              ~reject:shape_reject
              ~body:(fun datum -> bind_datum_fields ds datum fields [] body))
    | None -> body []
  in
  let context_reject =
    Printf.sprintf
      "cardalog: malformed ScriptContext or the script does not run for the \
       %s purpose"
      p.p_variant.L.variant_name
  in
  let decoder_site = script_site "m8-script-context" p.p_script_line in
  (* The shared decode erased the per-leg context walks whose emitted uses
     the tx occurrence owned. Anchor that occurrence in the shared datum
     envelope's outermost rejection, so it keeps emitted uses at zero
     accepting-path cost. The baseline keeps its own per-leg walks and
     takes no anchor. *)
  let tx_ownership_site =
    tx_site "m8-tx-context-ownership"
      (match p.p_tx_line with Some line -> line | None -> p.p_script_line)
  in
  (* The baseline nesting: one decoded context outside, then the datum
     envelope, the redeemer, and the legs, each decoding ScriptContext and
     TxInfo again. Programs that need a standalone wrapper around the legs
     (a bare redeemer binder, or the Minting-only mint facts) keep exactly
     this shape: a standalone fragment cannot consume an owned one. *)
  let fragment_baseline () =
    get
      (Fragment.with_decoded_context ~purpose:guard ~scope ~context_var:ctx
         ~decoder_use_site:decoder_site ~stable_projection_site:None
         ~reject:context_reject
         ~body:(fun _context ->
           under_datum (fun bound ->
               under_redeemer ~bound (fun bound ->
                   Ok (with_authority (with_mint (core bound)))))))
  in
  (* One decoded context with one checked datum envelope under it per path:
     the outer scope proves the purpose gate and the ScriptContext/TxInfo
     tags and shapes first, then the Maybe Just/Nothing, tag, and arity
     envelope, and the datum fields, the record redeemer fields, the member
     legs, and the validity leg all project from those shared bindings. This
     is the baseline read order (context/TxInfo decode before the datum
     envelope); decoding the envelope first would let a malformed datum stop
     the context checks the baseline runs first. Each Data object is decoded
     and each pair projected once per path; every site and reject is
     unchanged, so only the repeated decodes disappear. Kept behind
     a thunk: the baseline stays the whole program wherever a standalone
     wrapper must enclose the legs, and building the shared shape there
     would fail closed on ownership. *)
  let fragment_shared () =
    match datum_envelope with
    | Some (ds, arity, shape_site, shape_reject, fields) -> (
        match fields with
        | [] -> fragment_baseline ()
        | _ :: _ ->
            get
              (Fragment.with_context_then_checked_spending_datum
                 ~purpose:guard ~scope
                 ~context_var:ctx ~constr_tag:0 ~constr_arity:arity
                 ~envelope_site:shape_site ~envelope_reject:shape_reject
                 ~decoder_use_site:decoder_site ~stable_projection_site:None
                 ~context_reject:context_reject
                 ?tx_ownership_site:(Some tx_ownership_site)
                 ~body:(fun datum context ->
                   bind_datum_fields ds datum fields []
                     (fun bound ->
                       under_redeemer_in_context context ~bound
                         (fun bound ->
                           Ok (core_in_context context bound))))))
    | None ->
        let body context =
          under_redeemer_in_context context ~bound:[] (fun bound ->
              Ok (core_in_context context bound))
        in
        (* No datum envelope here, so there is no envelope rejection to
           anchor: datumless shared programs keep the current attribution.
           No test or manifest program takes this path today. *)
        get
          (Fragment.with_decoded_context ~purpose:guard ~scope
             ~context_var:ctx ~decoder_use_site:decoder_site
             ~stable_projection_site:None ~reject:context_reject ~body)
  in
  (* Canonical V3 ScriptContext shape plus the narrowed purpose, even when
     a rule does not inspect every field. *)
  let fragment =
    match p.p_redeemer with
    | Some (R_bare _) -> fragment_baseline ()
    | _ when p.p_mint_one || p.p_authority <> None -> fragment_baseline ()
    | _ -> fragment_shared ()
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"cardalog-m8-narrowing"
      ~params:[ ctx ] ~body:(Fragment.term fragment) ()
  in
  let source_map_locs =
    match output_context with
    | None -> None
    | Some context ->
        Some
          (match Fragment.to_source_map_locs ~output_file:context.output_file fragment with
          | Ok locs -> locs
          | Error error -> fail (Fragment.error_message error))
  in
  (* Only the parameter declaration uses the explicit fallback table. Uses
     are already located by their owning projection constructors above. *)
  let source_map_locs =
    match output_context, source_map_locs with
    | Some context, Some locs ->
        let locs = Cardalog_public_private.node_source_map_locs locs in
        let declaration = Option.value context.occurrences.declaration
          ~default:(loc p.p_ctx_line) in
        Some { locs with loc_map = (ctx, declaration) ::
          List.remove_assoc ctx locs.loc_map }
    | _ -> source_map_locs
  in
  let source_files =
    match output_context with
    | None -> []
    | Some context ->
        [ { Cabol_backend.Backend_input.path = context.source_file;
            content = Some context.source } ]
  in
  let config =
    let c = Cabol_backend.Backend_config.default () in
    { c with
      target = p.p_target;
      language_id = "cardalog";
      language_version = "0.0.0";
      optimization =
        (match output_context with
        | Some context -> context.optimization
        | None when residual_mode = Arts.Residual ->
            Option.value (Cardalog_public_private.unmapped_optimization ())
              ~default:Cabol_common.Optimization_level.default
        | None -> Cabol_common.Optimization_level.default);
      pretty = true;
      emit_source_map = Option.is_some source_map_locs;
      residual_mode = Some residual_mode }
  in
  let input : Cabol_backend.Backend_input.t =
    { program;
      source_files;
      field_strategy = No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some (kernel_purpose_of_variant p.p_variant);
      source_map_locs }
  in
  Cabol_backend.Compile.compile_from_cps ?requested_optimization config input
let compile ?residual_mode __p1 =
  compile_with ?residual_mode __p1

