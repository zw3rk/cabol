(** CBL-77 candidacy and rendering core, extracted verbatim (minus the
    lowering-context seam) from the legacy CPS transform so source-only
    validation can refuse ambiguous names without any CPS lowering.
    Declaration collection lives in [Transform_context]
    ([cbl77_collect_decls], retained). *)

open Cabol_common.Ast
open Transform_context
module Error = Transform_error

let same_ident a b = String.uppercase_ascii a = String.uppercase_ascii b

let cbl77_data_named decls name =
  List.filter
    (fun d -> (not d.c77_cond) && same_ident d.c77_spelling name)
    decls

(** Candidates for a bare 88 condition-name reference: every 88 of
    that name, matched case-SENSITIVELY like the lowering's own
    [List.find]/[List.assoc] scan ([transform_condition_identifier]). *)
let cbl77_cond_named decls cond =
  List.filter (fun d -> d.c77_cond && d.c77_spelling = cond) decls

(** Candidates for a qualified 88 reference [cond OF var] (the
    OMITTED landing shape): 88s of that name under parents spelled
    exactly [var], like the lowering's [List.assoc var_name]. *)
let cbl77_cond_qualified decls cond var =
  List.filter
    (fun d ->
      d.c77_cond && d.c77_spelling = cond && d.c77_parent = Some var)
    decls

(** Candidates for a qualified reference [field OF Q1 OF Q2 ...]
    (nearest-first [records]) under the COBOL qualification rule (C1):
    every non-88 declaration named [field] (WORKING-STORAGE and
    LINKAGE) whose ancestor chain contains Q1, Q2, ... in that order
    (ancestors, not necessarily adjacent; the outermost record name or
    the LINKAGE section record counts as an ancestor). More than one
    such declaration -> CBL-77; exactly one -> that declaration. *)
let cbl77_qualified_multi decls field records =
  List.filter
    (fun d ->
      (not d.c77_cond)
      && same_ident d.c77_spelling field
      && Field_resolver.qualifiers_match ~ancestors:d.c77_path records)
    decls

(** Render each candidate as the shortest unique qualification under
    the C1 rule (C3): fewest qualifiers; ties: the qualifier nearest
    the item, then declaration order. Example: bare N with G.A.N and
    H.A.N -> [N OF G, N OF H], not [N OF A OF G]. For data names the
    qualifiers may skip levels ([N OF G] skips A); uniqueness is judged
    with [qualifiers_match] (case-insensitive, like the lowering's
    [same_ident]). For 88s the old contiguous-suffix rule stays (their
    qualification is [COND OF PARENT], case-sensitive like the
    lowering's [List.assoc]). A top-level item (or a LINKAGE record
    name itself) renders bare. When no qualification sets a candidate
    apart (the same qualification spelled twice), the full path renders
    and the section is appended so the message still names two
    declarations. J2 (user decision 2026-10-31, A4 precedence): such
    indistinguishable twins print ONCE with their count ([SIGNATORY OF
    TX-INFO OF SCRIPT-CONTEXT (LINKAGE, declared 2 times)]), never as
    two identical suggestions; singletons keep the bare section
    annotation. *)
let cbl77_base_renders ?(all : cbl77_decl list option) cands =
  (* Candidate lists never mix 88s with data names (each [cbl77_*_named]
     filters one class), so one normalizer serves the whole render.
     E4: data suggestions are judged unique among ALL declarations of
     the name ([all]), not just the narrowed matches ([cands]), so each
     suggestion itself compiles. *)
  let all_data =
    match all with Some a -> a | None -> cands
  in
  let norm s =
    if List.exists (fun d -> d.c77_cond) cands then s
    else String.uppercase_ascii s
  in
  (* All non-empty subsequences of [ancestors] (outermost-first),
     preserving order, with their indices. Each is a possible
     qualification; written nearest-first. *)
  let subsequences ancestors =
    let n = List.length ancestors in
    let arr = Array.of_list ancestors in
    let rec go i chosen =
      if i = n then (if chosen = [] then [] else [ List.rev chosen ])
      else go (i + 1) chosen @ go (i + 1) ((arr.(i), i) :: chosen)
    in
    go 0 []
  in
  let render_data_candidate d =
    let ancestors = d.c77_path in
    let n = List.length ancestors in
    let subs = subsequences ancestors in
    (* E4: uniquely names [d] when no other declaration of the same
       name (among ALL, not just [cands]) contains its qualifiers. *)
    let uniquely_names sub_out =
      let quals_near = List.rev (List.map fst sub_out) in
      not
        (List.exists
           (fun other ->
             other != d
             && same_ident other.c77_spelling d.c77_spelling
             && Field_resolver.qualifiers_match ~ancestors:other.c77_path
                  quals_near)
           all_data)
    in
    let uniq_subs = List.filter uniquely_names subs in
    match uniq_subs with
    | [] -> None
    | _ ->
        let key_of sub_out =
          let idxs = List.map snd sub_out in
          let len = List.length sub_out in
          (* Distances nearest-first: nearer (smaller) is better. *)
          let dists_near =
            List.rev_map (fun idx -> (n - 1) - idx) idxs
          in
          (len, dists_near)
        in
        let best =
          List.sort
            (fun a b -> compare (key_of a) (key_of b))
            uniq_subs
          |> List.hd
        in
        let quals_near = List.rev (List.map fst best) in
        Some
          (d.c77_spelling ^ " OF " ^ String.concat " OF " quals_near)
  in
  let suffixes d =
    let rec loop tail = function
      | [] -> []
      | parent :: rest ->
          let tail' = tail @ [ parent ] in
          let rendered =
            d.c77_spelling ^ " OF " ^ String.concat " OF " tail'
          in
          rendered :: loop tail' rest
    in
    d.c77_spelling :: loop [] (List.rev d.c77_path)
  in
  let all_suffixes = List.map suffixes cands in
  let all_keys = List.map (List.map norm) all_suffixes in
  let render_one_old suffix_list key_list =
    let rec pick ss ks =
      match ss, ks with
      | [], _ -> List.hd (List.rev suffix_list)
      | s :: rest, k :: krest ->
          let others = List.filter (fun l -> l != key_list) all_keys in
          if List.exists (List.mem k) others then pick rest krest else s
      | _ :: _, [] -> List.hd (List.rev suffix_list)
    in
    pick suffix_list key_list
  in
  (* Each candidate's base render with its J2 qualifiability: a data
     candidate is qualifiable when a qualification denotes exactly it
     among ALL same-name declarations (E4); an 88 is qualifiable when
     its shortest unique suffix names it alone among the candidates. *)
  let rendered, qualifiable =
    if List.exists (fun d -> d.c77_cond) cands then
      let rs = List.map2 render_one_old all_suffixes all_keys in
      let quals =
        List.map
          (fun r ->
            List.length
              (List.filter
                 (fun r' -> String.equal (norm r') (norm r))
                 rs)
            = 1)
          rs
      in
      (rs, quals)
    else
      List.split
        (List.map
           (fun d ->
             match render_data_candidate d with
             | Some r -> (r, true)
             | None -> (
                 match List.rev (suffixes d) with
                 | last :: _ -> (last, false)
                 | [] -> (d.c77_spelling, false)))
           cands)
  in
  (rendered, qualifiable)

(** Render the candidate list for a message: base renders when they
    already tell every candidate apart; otherwise the section-annotated
    renders with J2 grouping (indistinguishable twins print once with
    their count). Candidates keep declaration order. *)
let cbl77_render_candidates ?(all : cbl77_decl list option) cands =
  let rendered, _ = cbl77_base_renders ?all cands in
  let norm_render r =
    if List.exists (fun d -> d.c77_cond) cands then r
    else String.uppercase_ascii r
  in
  let distinct =
    List.length
      (List.sort_uniq String.compare (List.map norm_render rendered))
    = List.length rendered
  in
  if distinct then rendered
  else
    let sections =
      List.map
        (fun d -> if d.c77_ws then "WORKING-STORAGE" else "LINKAGE")
        cands
    in
    let grouped =
      List.fold_left
        (fun acc (r, s) ->
          let key = norm_render r ^ "\x00" ^ s in
          match
            List.find_opt (fun (k, _, _, _) -> String.equal k key) acc
          with
          | Some _ ->
              List.map
                (fun (k, r0, s0, n) ->
                  if String.equal k key then (k, r0, s0, n + 1)
                  else (k, r0, s0, n))
                acc
          | None -> acc @ [ (key, r, s, 1) ])
        [] (List.combine rendered sections)
    in
    List.map
      (fun (_, r, s, n) ->
        if n = 1 then r ^ " (" ^ s ^ ")"
        else Printf.sprintf "%s (%s, declared %d times)" r s n)
      grouped

(** J2: true when at least one candidate has a qualification denoting
    exactly it; otherwise no qualification can help. *)
let cbl77_any_qualifiable ?(all : cbl77_decl list option) cands =
  let _, qualifiable = cbl77_base_renders ?all cands in
  List.exists (fun q -> q) qualifiable

(** [N is ambiguous (N OF H, N OF G); qualify it] — the user-approved
    CBL-77 message shape. [ref_spelling] is the reference as authored
    ([N] or [N OF G]); candidates render in declaration order. [all]
    is the full same-name declaration list for E4 (defaults to [cands]
    for 88s and bare data where they coincide). J2: the advice is
    "; qualify it" only when at least one candidate is qualifiable,
    otherwise "; rename one". *)
let cbl77_message ?(all : cbl77_decl list option) ref_spelling cands =
  Printf.sprintf "%s is ambiguous (%s)%s" ref_spelling
    (String.concat ", " (cbl77_render_candidates ?all cands))
    (if cbl77_any_qualifiable ?all cands then "; qualify it"
     else "; rename one")

(** Render a declaration location the CBL-61 way (D4 1-based columns):
    [line:col] in the reference's own file, [file:line:col] across files
    (COPY-expanded declarations carry their copybook filename). *)
let cbl84_decl_at here loc =
  if String.equal loc.filename here then
    Printf.sprintf "%d:%d" loc.line_start (loc.col_start + 1)
  else
    Printf.sprintf "%s:%d:%d" loc.filename loc.line_start
      (loc.col_start + 1)

(** CBL-84 (user decision 2026-11-11, "names are case-sensitive"): a
    reference spelled [ref_spelling] at [loc] matches no declaration
    exactly but matches the denotable DATA DIVISION declaration [d]
    case-insensitively. Raised through the generic located-refusal
    constructor like CBL-83 (same Cardano gate; Midnight unaffected). *)
let refuse_case_mismatch loc ref_spelling decl_spelling decl_at =
  Error.raise
    (Error.StringRule
       ( loc,
         "CBL-84",
         Printf.sprintf "%s is not declared; did you mean %s (declared at %s)? \
                          Names are case-sensitive."
           ref_spelling decl_spelling decl_at ))

(** Lane 69 r20 (controller decision, rule 2): the r15/r18
    out-of-flow "does not reach this use" refusal is gone. An
    exact-spelled read the flow does not carry lowers exactly as on
    main — main's value where main compiles, and where main dies
    with an unlocated [BE-CPS-WF] free variable the backend now
    reports the same failure located (rule 3). *)

let refuse_case_mismatch_at loc ref_spelling (d : cbl77_decl) =
  refuse_case_mismatch loc ref_spelling d.c77_spelling
    (cbl84_decl_at loc.filename d.c77_loc)

(** Raise [Transform_error.AmbiguousName] at [loc] when [cands] holds
    more than one declaration; otherwise return unit. CBL-84: exactly
    one candidate spelled differently than the reference is a
    case-only mismatch (the declarations-kept-CI rule means two
    declarations differing only by case still arrive here as two
    candidates and keep their CBL-77). *)
let refuse_ambiguous_at ?(all : cbl77_decl list option) loc ref_spelling cands =
  if List.length cands > 1 then
    Error.raise
      (Error.AmbiguousName (loc, cbl77_message ?all ref_spelling cands))
  else
    match cands with
    | [ d ] when (not d.c77_cond) && d.c77_spelling <> ref_spelling ->
        refuse_case_mismatch_at loc ref_spelling d
    | _ -> ()


(** The denotable declaration spelled exactly [spelling], if any. *)
let find_exact_decl decls spelling =
  List.find_opt
    (fun (d : cbl77_decl) -> d.c77_spelling = spelling)
    decls

let cbl84_consumed_indices ancestors records =
  let n = List.length ancestors in
  let rec scan i qs acc =
    match qs with
    | [] -> Some (List.rev acc)
    | q :: rest ->
        let rec find j =
          if j >= n then None
          else if same_ident (List.nth ancestors j) q then
            scan (j + 1) rest (j :: acc)
          else find (j + 1)
        in
        find i
  in
  match scan 0 (List.rev records) [] with
  | None -> None
  | Some rev_aligned -> Some (List.rev rev_aligned)

(** Lane 69 r10 (R9-B4): the ancestor of the resolved leaf [d] at
    path index [idx] — the declaration the qualified resolution
    actually reaches. The ancestor's full chain (its path plus its
    own spelling) is the consumed prefix of the leaf's path, which
    disambiguates same-named ancestors in different records (B's GRP
    vs A's GRP) as a declaration-tree fact. Falls back to the first
    same-spelled declaration (today's behavior) when no chain
    matches, and to a spelling-rewritten leaf copy after that, so a
    refusal never breaks. *)
let cbl84_ancestor_decl decls d idx =
  let rec take n xs =
    if n <= 0 then []
    else
      match xs with
      | [] -> []
      | x :: rest -> x :: take (n - 1) rest
  in
  let want = take (idx + 1) d.c77_path in
  match
    List.find_opt
      (fun (dd : cbl77_decl) -> dd.c77_path @ [ dd.c77_spelling ] = want)
      decls
  with
  | Some g -> g
  | None -> (
      let a =
        match List.nth_opt d.c77_path idx with
        | Some a -> a
        | None -> ""
      in
      match
        List.find_opt (fun (dd : cbl77_decl) -> dd.c77_spelling = a)
          decls
      with
      | Some g -> g
      | None -> { d with c77_spelling = a })


let cbl77_scoped_replace_cands decls source field =
  List.filter
    (fun d ->
      (not d.c77_cond)
      && same_ident d.c77_spelling field
      && List.exists (fun a -> same_ident a source) d.c77_path)
    decls
