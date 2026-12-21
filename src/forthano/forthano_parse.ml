(** Forthano parser: declarations, word definitions with mandatory
    stack effects, and structured control ([IF]/[CASE]/[DO]/[FOLD-*]).

    [( ... )] tokens are stack effects only directly after [: <name>];
    elsewhere they are comments. [BEGIN ... UNTIL] is refused in v1
    ([FRTH-E-UNBOUNDED]); [INVARIANT ... ;] is preserved for Wave 3. *)
open Forthano_ast
open Forthano_lex

type parser = { toks : token array; mutable pos : int; path : string }

let mk_span p l0 c0 l1 c1 =
  { Cabol_backend.Diagnostic.filename = p; line_start = l0; line_end = l1;
    col_start = c0; col_end = c1 }

let cur_span p =
  if p.pos < Array.length p.toks then p.toks.(p.pos).tok_span
  else if Array.length p.toks > 0 then
    p.toks.(Array.length p.toks - 1).tok_span
  else mk_span p.path 1 0 1 0

let fail p code msg = raise (Refuse (code, cur_span p, msg))

let peek p = if p.pos < Array.length p.toks then Some p.toks.(p.pos) else None

let next p =
  match peek p with
  | Some t -> p.pos <- p.pos + 1; t
  | None -> fail p "FRTH-E-PARSE" "unexpected end of input"

let word_lower = function
  | { tok = TWord w; _ } -> Some (lower w)
  | _ -> None

let at_word p w =
  match peek p with Some t -> word_lower t = Some w | None -> false

let expect_word p w =
  if at_word p w then next p
  else fail p "FRTH-E-PARSE" (Printf.sprintf "expected %s" (String.uppercase_ascii w))

let next_word p what =
  match next p with
  | { tok = TWord w; tok_span = sp } -> (w, sp)
  | t -> raise (Refuse ("FRTH-E-PARSE", t.tok_span, "expected " ^ what))

let next_int p what =
  match next p with
  | { tok = TInt z; tok_span = _ } -> z
  | t -> raise (Refuse ("FRTH-E-PARSE", t.tok_span, "expected integer " ^ what))

let skip_parens p =
  let rec go () =
    match peek p with
    | Some { tok = TParen _; _ } -> ignore (next p); go ()
    | _ -> ()
  in
  go ()

let split_on_char = String.split_on_char

let parse_field_token tok sp =
  let parts = split_on_char ':' tok in
  match parts with
  | [ name; ty ] when name <> "" && ty <> "" ->
      { fd_name = name; fd_lower = lower name; fd_ty_name = ty; fd_span = sp }
  | _ ->
      raise (Refuse ("FRTH-E-PARSE", sp,
                       "expected FIELD:TYPE, got " ^ tok))

let parse_record p =
  let (name, name_sp) = next_word p "record name" in
  let tag_z = next_int p "record tag" in
  let tag =
    if Z.compare tag_z (Z.of_int 1000000) > 0 || Z.compare tag_z Z.zero < 0 then
      fail p "FRTH-E-PARSE" "record tag out of range";
    Z.to_int tag_z
  in
  let fields = ref [] in
  let done_ = ref false in
  while not !done_ do
    skip_parens p;
    if at_word p "end" then (ignore (next p); done_ := true)
    else
      let (w, sp) = next_word p "record field" in
      fields := parse_field_token w sp :: !fields
  done;
  { td_name = name; td_lower = lower name; td_kind = Record_kind; td_tag = tag;
    td_fields = List.rev !fields; td_arms = []; td_span = name_sp }

let is_int_text s =
  let n = String.length s in
  let i0 = if n > 0 && s.[0] = '-' then 1 else 0 in
  if n = 0 || i0 >= n then false
  else
    let rec go i =
      i >= n || ((s.[i] >= '0' && s.[i] <= '9') && go (i + 1))
    in
    go i0 && s.[i0] >= '0' && s.[i0] <= '9'

let parse_variant p ~is_enum =
  let (name, name_sp) = next_word p "variant name" in
  let arms = ref [] in
  let cur : arm_decl option ref = ref None in
  let flush () =
    match !cur with Some a -> arms := a :: !arms; cur := None | None -> ()
  in
  let done_ = ref false in
  while not !done_ do
    skip_parens p;
    if at_word p "end" then (ignore (next p); flush (); done_ := true)
    else begin
      let (w, sp) = next_word p "variant arm" in
      let parts = split_on_char ':' w in
      match parts with
      | arm_name :: tag_s :: rest
        when arm_name <> "" && is_int_text tag_s ->
          flush ();
          let tag_z = Z.of_string tag_s in
          if Z.compare tag_z (Z.of_int 1000000) > 0 || Z.compare tag_z Z.zero < 0 then
            fail p "FRTH-E-PARSE" "arm tag out of range";
          let fields = ref [] in
          let rec pairs = function
            | [] -> ()
            | f :: t :: tl ->
                fields :=
                  { fd_name = f; fd_lower = lower f; fd_ty_name = t; fd_span = sp }
                  :: !fields;
                pairs tl
            | [_] ->
                raise (Refuse ("FRTH-E-PARSE", sp,
                                 "variant arm needs FIELD:TYPE pairs"))
          in
          pairs rest;
          cur :=
            Some
              { ad_name = arm_name; ad_lower = lower arm_name;
                ad_tag = Z.to_int tag_z; ad_fields = List.rev !fields;
                ad_span = sp }
      | [ field_name; ty_s ] ->
          (match !cur with
          | Some a when not is_enum ->
              cur :=
                Some
                  { a with
                    ad_fields =
                      a.ad_fields
                      @ [ { fd_name = field_name; fd_lower = lower field_name;
                            fd_ty_name = ty_s; fd_span = sp } ] }
          | _ ->
              raise (Refuse ("FRTH-E-PARSE", sp,
                               "expected ARM:TAG[:FIELD:TYPE...], got " ^ w)))
      | _ ->
          raise (Refuse ("FRTH-E-PARSE", sp,
                           "expected ARM:TAG[:FIELD:TYPE...], got " ^ w))
    end
  done;
  { td_name = name; td_lower = lower name;
    td_kind = (if is_enum then Enum_kind else Variant_kind);
    td_tag = 0; td_fields = []; td_arms = List.rev !arms; td_span = name_sp }

let parse_effect p =
  match next p with
  | { tok = TParen words; tok_span = sp } ->
      let rec split acc_ins = function
        | [] -> (List.rev acc_ins, [], false)
        | "--" :: rest -> (List.rev acc_ins, rest, true)
        | w :: rest ->
            let (ins, outs, saw) = split ((w, sp) :: acc_ins) rest in
            (ins, outs, saw)
      in
      let (ins, out_words, saw_sep) = split [] words in
      if not saw_sep then
        raise (Refuse ("FRTH-E-EFFECT", sp, "stack effect must contain --"));
      if List.exists (fun w -> w = "--") out_words then
        raise (Refuse ("FRTH-E-EFFECT", sp, "stack effect has multiple --"));
      { eff_in = ins;
        eff_out = List.map (fun w -> (w, sp)) out_words }
  | t ->
      raise (Refuse ("FRTH-E-EFFECT", t.tok_span,
                       "every word needs a mandatory ( in -- out ) stack effect"))

let rec parse_seq p stops =
  let stmts = ref [] in
  let push s = stmts := s :: !stmts in
  let rec loop () =
    match peek p with
    | None ->
        fail p "FRTH-E-PARSE" "unexpected end of input in word body"
    | Some t -> (
        match word_lower t with
        | Some w when List.mem w stops -> ()
        | Some w when List.mem ";" stops
                      && List.mem w [ "entry"; "record"; "variant"; "enum"; "param"; ":"; "invariant" ] ->
            (* Wave P1: a top-level starter inside a word body means the
               closing [;] is missing — one crisp diagnostic, no cascade. *)
            raise (Refuse ("FRTH-E-PARSE", t.tok_span,
                             Printf.sprintf "missing ';' to close word definition before %s"
                               (String.uppercase_ascii w)))
        | _ -> (
            match t.tok with
            | TParen _ -> ignore (next p); loop ()
            | TInt z -> ignore (next p); push { s_node = S_int z; s_span = t.tok_span }; loop ()
            | THex b -> ignore (next p); push { s_node = S_bytes b; s_span = t.tok_span }; loop ()
            | TStr b -> ignore (next p); push { s_node = S_bytes b; s_span = t.tok_span }; loop ()
            | TWord w -> (
                let lw = lower w in
                if lw = "if" then begin
                  ignore (next p);
                  let then_body = parse_seq p [ "else"; "then" ] in
                  let else_body =
                    if at_word p "else" then begin
                      ignore (next p);
                      parse_seq p [ "then" ]
                    end else []
                  in
                  ignore (expect_word p "then");
                  push { s_node = S_if { then_body; else_body }; s_span = t.tok_span };
                  loop ()
                end else if lw = "case" then begin
                  ignore (next p);
                  let (arms, default_body) = parse_case p in
                  push { s_node = S_case { arms; default_body }; s_span = t.tok_span };
                  loop ()
                end else if lw = "do" then begin
                  ignore (next p);
                  (match !stmts with
                  | zero_stmt :: limit_stmt :: rest_rev
                    when (match zero_stmt.s_node with S_int z -> Z.equal z Z.zero | _ -> false) ->
                      let limit =
                        match limit_stmt.s_node with
                        | S_int z -> Lit_limit z
                        | S_word wn -> Param_limit (wn, limit_stmt.s_span)
                        | _ ->
                            raise (Refuse ("FRTH-E-LOOP", t.tok_span,
                                             "DO needs <limit> 0 DO"))
                      in
                      (* The limit token must be a literal or a PARAM name;
                         literal 0 terminator was pattern-matched above. *)
                      let body = parse_seq p [ "loop" ] in
                      ignore (expect_word p "loop");
                      stmts := { s_node = S_do_loop { limit; body }; s_span = t.tok_span } :: rest_rev;
                      loop ()
                  | _ ->
                      raise (Refuse ("FRTH-E-LOOP", t.tok_span,
                                       "DO needs <limit> 0 DO (bound <= 4096)")))
                end else if
                  lw = "fold-tx-outputs" || lw = "fold-tx-mint"
                  || lw = "fold-tx-inputs" || lw = "fold-list"
                then begin
                  ignore (next p);
                  let kind =
                    match lw with
                    | "fold-tx-outputs" -> Fold_tx_outputs
                    | "fold-tx-mint" -> Fold_tx_mint
                    | "fold-tx-inputs" -> Fold_tx_inputs
                    | _ -> Fold_list
                  in
                  let body = parse_seq p [ "endfold" ] in
                  ignore (expect_word p "endfold");
                  push { s_node = S_fold { kind; body }; s_span = t.tok_span };
                  loop ()
                end else if lw = "begin" then
                  raise (Refuse ("FRTH-E-UNBOUNDED", t.tok_span,
                                   "BEGIN ... UNTIL is dropped in v1; use DO ... LOOP or FOLD-*"))
                else if lw = "true" then begin
                  ignore (next p);
                  push { s_node = S_bool true; s_span = t.tok_span };
                  loop ()
                end else if lw = "false" then begin
                  ignore (next p);
                  push { s_node = S_bool false; s_span = t.tok_span };
                  loop ()
                end else if lw = "else" || lw = "then" || lw = "loop"
                         || lw = "endfold" || lw = "endof" || lw = "endcase"
                         || lw = ";"
                then
                  raise (Refuse ("FRTH-E-PARSE", t.tok_span,
                                   "unexpected " ^ String.uppercase_ascii w))
                else begin
                  ignore (next p);
                  push { s_node = S_word w; s_span = t.tok_span };
                  loop ()
                end)))
  in
  loop ();
  List.rev !stmts

and parse_case p =
  let arms = ref [] in
  let default_body = ref None in
  let rec loop () =
    match peek p with
    | None -> fail p "FRTH-E-PARSE" "unterminated CASE"
    | Some t -> (
        match word_lower t with
        | Some "endcase" -> ignore (next p)
        | Some ("default" | "default:" | "otherwise") ->
            ignore (next p);
            if at_word p "of" then ignore (next p);
            let body = parse_seq p [ "endcase" ] in
            default_body := Some body;
            loop ()
        | Some _ ->
            let (arm_name, arm_sp) = next_word p "CASE arm name" in
            if at_word p "of" then ignore (next p)
            else fail p "FRTH-E-PARSE" "CASE arm needs OF";
            let body = parse_seq p [ "endof" ] in
            ignore (expect_word p "endof");
            arms := (arm_name, body, arm_sp) :: !arms;
            loop ()
        | None ->
            (match t.tok with
            | TParen _ -> ignore (next p); loop ()
            | _ ->
                raise (Refuse ("FRTH-E-PARSE", t.tok_span,
                                 "CASE arm name expected"))))
  in
  loop ();
  (List.rev !arms, !default_body)

let parse_word_def p colon_sp =
  let (name, _name_sp) = next_word p "word name after :" in
  let eff = parse_effect p in
  let body = parse_seq p [ ";" ] in
  let semi_sp = cur_span p in
  ignore (expect_word p ";");
  { wd_name = name; wd_lower = lower name; wd_effect = eff; wd_body = body;
    wd_span = colon_sp; wd_end_span = semi_sp }


let show_token = function
  | TWord w -> w
  | TInt z -> Z.to_string z
  | THex b -> "0x" ^ String.concat "" (List.init (Bytes.length b) (fun i -> Printf.sprintf "%02x" (Char.code (Bytes.get b i))))
  | TStr b -> "\"" ^ Bytes.to_string b ^ "\""
  | TParen ws -> "(" ^ String.concat " " ws ^ ")"

let parse_source ~path source =
  let toks = lex ~path source in
  let p = { toks = Array.of_list toks; pos = 0; path } in
  let types = ref [] and params = ref [] and words = ref [] in
  let entry = ref None and invariants = ref [] in
  let finish () =
    { prog_types = List.rev !types; prog_params = List.rev !params;
      prog_words = List.rev !words; prog_entry = !entry;
      prog_invariants = List.rev !invariants;
      prog_span =
        (if Array.length p.toks > 0 then p.toks.(0).tok_span
         else mk_span path 1 0 1 0) }
  in
  let rec top () =
    match peek p with
    | None -> finish ()
    | Some t -> (
        match t.tok with
        | TParen _ -> ignore (next p); top ()
        | TWord w -> (
            let lw = lower w in
            if lw = "record" then begin
              ignore (next p);
              types := parse_record p :: !types;
              top ()
            end else if lw = "variant" then begin
              ignore (next p);
              types := parse_variant p ~is_enum:false :: !types;
              top ()
            end else if lw = "enum" then begin
              ignore (next p);
              types := parse_variant p ~is_enum:true :: !types;
              top ()
            end else if lw = "param" then begin
              ignore (next p);
              let (nm, nsp) = next_word p "PARAM name" in
              let (ty, tsp) = next_word p "PARAM type" in
              let _ = tsp in
              params :=
                { pd_name = nm; pd_lower = lower nm; pd_ty_name = ty;
                  pd_span = nsp }
                :: !params;
              top ()
            end else if lw = "entry" then begin
              ignore (next p);
              let (pw, psp) = next_word p "ENTRY purpose" in
              (match purpose_of_string (lower pw) with
              | None ->
                  raise (Refuse ("FRTH-E-PURPOSE", psp,
                                   "unknown ENTRY purpose " ^ pw))
              | Some purpose ->
                  if Option.is_some !entry then
                    raise (Refuse ("FRTH-E-PARSE", psp,
                                     "exactly one ENTRY per file in v1"));
                  let (wn, wsp) = next_word p "ENTRY word" in
                  entry := Some (purpose, wn, wsp);
                  top ())
            end else if lw = "invariant" then begin
              ignore (next p);
              let toks = ref [] in
              let done_ = ref false in
              while not !done_ do
                match peek p with
                | None -> fail p "FRTH-E-PARSE" "unterminated INVARIANT"
                | Some tt ->
                    if word_lower tt = Some ";" then
                      (ignore (next p); done_ := true)
                    else (toks := show_token tt.tok :: !toks; ignore (next p))
              done;
              let toks = List.rev !toks in
              let nm =
                match toks with a :: _ -> Some a | [] -> None
              in
              invariants :=
                { inv_name = nm; inv_tokens = toks; inv_span = t.tok_span }
                :: !invariants;
              top ()
            end else if w = ":" then begin
              ignore (next p);
              words := parse_word_def p t.tok_span :: !words;
              top ()
            end else
              raise (Refuse ("FRTH-E-PARSE", t.tok_span,
                               "unexpected top-level token " ^ w)))
        | _ ->
            raise (Refuse ("FRTH-E-PARSE", t.tok_span,
                             "unexpected top-level literal")))
  in
  top ()
