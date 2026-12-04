(* Karda locked surface: the program parser and the per-form ownership gate
   (M2 split). *)
open Locked_ast
open Locked_lex
(* ------------------------------------------------------------------ *)
(* Parser                                                              *)
(* ------------------------------------------------------------------ *)

type parser_state = { toks : ltoken array; mutable idx : int }

exception Parse_fail of S.span * string

let pfail span message = raise (Parse_fail (span, message))

let pcurrent (p : parser_state) =
  if p.idx < Array.length p.toks then Some p.toks.(p.idx) else None

let ppeek p = Option.map (fun t -> t.tok) (pcurrent p)

let ptake (p : parser_state) =
  let t = pcurrent p in
  if p.idx < Array.length p.toks then p.idx <- p.idx + 1;
  t

let tok_span (t : ltoken) =
  span_of ~line:t.line ~start_col:t.col ~end_col:t.end_col

let pexpect (p : parser_state) (kind : token) what =
  match pcurrent p with
  | Some t when t.tok = kind ->
      ignore (ptake p);
      t
  | Some _ ->
      pfail (tok_span (Option.get (pcurrent p))) (Printf.sprintf "expected %s" what)
  | None ->
      pfail (point_span ~line:1 ~col:1) (Printf.sprintf "expected %s" what)

let expect_ident (p : parser_state) what =
  match ptake p with
  | Some t -> (
      match t.tok with
      | TIdent name -> (name, tok_span t)
      | _ -> pfail (tok_span t) ("expected " ^ what))
  | None -> pfail (point_span ~line:1 ~col:1) ("expected " ^ what)

(* Expression precedence (low → high): | ; & ; comparisons + in ; + ;
   * ; reductions; atoms with postfix key lookup / index-at-depth. *)
let rec parse_expr p = parse_or p
and parse_or p =
  let rec loop left =
    match ppeek p with
    | Some TBar ->
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        let right = parse_and p in
        loop (EOr (left, right, tok_span t))
    | _ -> left
  in
  loop (parse_and p)
and parse_and p =
  let rec loop left =
    match ppeek p with
    | Some TAmp ->
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        let right = parse_cmp p in
        loop (EAnd (left, right, tok_span t))
    | _ -> left
  in
  loop (parse_cmp p)
and parse_cmp p =
  let left = parse_add p in
  let node =
    match ppeek p with
    | Some (TGe | TGt | TLe | TLt | TEq | TNe | TIn) ->
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        let right = parse_add p in
        (match t.tok with
         | TGe -> ECmp (Ge, left, right, tok_span t)
         | TGt -> ECmp (Gt, left, right, tok_span t)
         | TLe -> ECmp (Le, left, right, tok_span t)
         | TLt -> ECmp (Lt, left, right, tok_span t)
         | TEq -> ECmp (Eq, left, right, tok_span t)
         | TNe -> ECmp (Ne, left, right, tok_span t)
         | TIn -> EIn (left, right, tok_span t)
         | _ -> assert false)
    | _ -> left
  in
  (* Extension F: LIST where MASK selects per-row (the older masked-quantity
     leg). Comparison-level like `in`: the mask reads at `&` level so a
     conjunction mask needs no parens. *)
  (match ppeek p with
   | Some TWhere ->
       let t = Option.get (pcurrent p) in
       ignore (ptake p);
       EWhere (node, parse_and p, tok_span t)
   | _ -> node)
and parse_add p =
  let rec loop left =
    match ppeek p with
    | Some TPlus ->
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        let right = parse_mul p in
        loop (EAdd (left, right, tok_span t))
    | _ -> left
  in
  loop (parse_mul p)
and parse_mul p =
  (* B4: `*` binds tighter than `+`, mirroring the older route's
     precedence (WO-M-K product over sum). *)
  let rec loop left =
    match ppeek p with
    | Some TStar ->
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        let right = parse_reduce p in
        loop (EMul (left, right, tok_span t))
    | _ -> left
  in
  loop (parse_reduce p)
and parse_reduce p =
  match ppeek p with
  | Some (TSumRed | TAllRed) ->
      (* q's reduce applies to the expression at its right — the corpus
         spells the element-wise threshold idiom `+/x=y` (CU-052:93, the
         count of matching positions), so the operand parses at comparison
         level. *)
      let t = Option.get (pcurrent p) in
      ignore (ptake p);
      let operand = parse_cmp p in
      (match t.tok with
       | TSumRed -> EReduce (RSum, operand, tok_span t)
       | _ -> EReduce (RAll, operand, tok_span t))
  | _ -> parse_postfix p
and parse_postfix p =
  let atom = parse_atom p in
  let rec loop e =
    match pcurrent p with
    | Some ({ tok = TSym key; _ } as t) ->
        ignore (ptake p);
        loop (EKey (e, key, tok_span t))
    | Some ({ tok = TLbrack; line; col; _ } as open_t) -> (
        ignore (ptake p);
        match e with
        | EName ("bytes", _) ->
            (* The byte views (R4BS re-base): the `bytes` domain is
               reserved at the parser — bytes[`key(args)] parses here and
               the checker types it; any other shape in the domain refuses
               located. *)
            loop (parse_byte_view p ~open_t ~line ~col)
        | _ -> (
        match ppeek p with
        | Some (TSym k1) ->
            let t1 = Option.get (pcurrent p) in
            ignore (ptake p);
            (match ppeek p with
             | Some TSemi -> (
                 ignore (ptake p);
                 match ppeek p with
                 | Some (TSym "asset") when k1 = "mint"
                    && p.idx + 1 < Array.length p.toks
                    && (match p.toks.(p.idx + 1).tok with
                       | TLParen -> true
                       | _ -> false) -> (
                     (* The mint view (R3-MK's policy leg):
                        tx[`mint;`asset(`script;"<hex tn>")].  The policy
                        slot parses generically (symbol or literal) so the
                        checker refuses non-`script` slots located with the
                        FAM-2/KRD-12 wording.  Without the argument paren the
                        path falls through to the generic index arm: the
                        checker refuses it (the view needs its token name). *)
                     ignore (ptake p);
                     ignore
                       (pexpect p TLParen
                          "`(` (the mint view spells tx[`mint;`asset(`script;\"<token-name>\")])");
                     let slot =
                       match pcurrent p with
                       | Some { tok = TSym "script"; line; col; end_col; _ } ->
                           ignore (ptake p);
                           SlotScript (span_of ~line ~start_col:col ~end_col)
                       | Some { tok = TSym name; line; col; end_col; _ } ->
                           ignore (ptake p);
                           SlotSym (name, span_of ~line ~start_col:col ~end_col)
                       | Some { tok = TStr text; line; col; end_col; _ } ->
                           ignore (ptake p);
                           SlotBytes (text, span_of ~line ~start_col:col ~end_col)
                       | Some t ->
                           pfail (tok_span t)
                             "the mint view's policy slot is the symbolic `script, as in tx[`mint;`asset(`script;\"<token-name>\")]"
                       | None ->
                           pfail (tok_span open_t)
                             "the mint view's policy slot is missing"
                     in
                     ignore
                       (pexpect p TSemi
                          "`;` between the mint view's policy slot and the token name");
                     let tn =
                       match pcurrent p with
                       | Some { tok = TStr tn; _ } ->
                           ignore (ptake p);
                           tn
                       | Some t ->
                           pfail (tok_span t)
                             "expected the token name string in the mint view, as in tx[`mint;`asset(`script;\"6e6674\")]"
                       | None ->
                           pfail (tok_span open_t)
                             "expected the token name string in the mint view"
                     in
                     ignore (pexpect p TRParen "`)` closing the mint view's asset arguments");
                     let close = pexpect p TRbrack "`]` closing the mint view" in
                     let sp =
                       span_of ~line ~start_col:col ~end_col:close.end_col
                     in
                     loop (EMintAsset (slot, tn, sp)))
                 | Some (TSym "count_at") when k1 = "mint" -> (
                     (* The per-policy mint census (R4MV):
                        tx[`mint;`count_at(`script)] — the distinct token
                        names minted under the policy slot ([`script] = the
                        context-derived own policy id).  The policy slot
                        parses generically so the checker refuses
                        non-`script` slots with the FAM-2/KRD-12 wording. *)
                     ignore (ptake p);
                     ignore
                       (pexpect p TLParen
                          "`(` (the mint census spells tx[`mint;`count_at(`script)])");
                     let slot =
                       match pcurrent p with
                       | Some { tok = TSym "script"; line; col; end_col; _ } ->
                           ignore (ptake p);
                           SlotScript (span_of ~line ~start_col:col ~end_col)
                       | Some { tok = TSym name; line; col; end_col; _ } ->
                           ignore (ptake p);
                           SlotSym (name, span_of ~line ~start_col:col ~end_col)
                       | Some { tok = TStr text; line; col; end_col; _ } ->
                           ignore (ptake p);
                           SlotBytes (text, span_of ~line ~start_col:col ~end_col)
                       | Some u ->
                           pfail (tok_span u)
                             "the mint census's policy slot is the symbolic `script, as in tx[`mint;`count_at(`script)]"
                       | None ->
                           pfail (tok_span open_t)
                             "the mint census's policy slot is missing"
                     in
                     ignore
                       (pexpect p TRParen
                          "`)` closing the mint census's arguments");
                     let close = pexpect p TRbrack "`]` closing the mint census" in
                     let sp =
                       span_of ~line ~start_col:col ~end_col:close.end_col
                     in
                     loop (EMintCountAt (slot, sp)))
                 | Some (TSym "count") when k1 = "mint" ->
                     (* The whole-mint census (R4MV): tx[`mint;`count] — the
                        number of distinct (policy, token) assets the whole
                        mint map carries. *)
                     let t2 = Option.get (pcurrent p) in
                     ignore (ptake p);
                     let close = pexpect p TRbrack "`]` closing the mint census" in
                     let sp =
                       span_of ~line ~start_col:col ~end_col:close.end_col
                     in
                     ignore t2;
                     loop (EMintCount sp)
                 | Some (TSym "paid_to") when k1 = "outputs"
                    && p.idx + 1 < Array.length p.toks
                    && (match p.toks.(p.idx + 1).tok with
                       | TLParen -> true
                       | _ -> false) -> (
                     (* The outputs paid-to view (extension A, r2 lane 90):
                        tx[`outputs;`paid_to(KEY)] — the lovelace sum over
                        distinct outputs whose payment credential is KEY
                        (bytewise).  KEY parses as a full expression (a 0x
                        literal, a declared key field, a name, or quoted
                        bytes — a bytewise filter value, not a key slot).
                        Without the argument paren the path falls through
                        to the generic index arm: the checker refuses it
                        (the view needs its filter key). *)
                     ignore (ptake p);
                     ignore
                       (pexpect p TLParen
                          "`(` (the paid-to view spells tx[`outputs;`paid_to(KEY)])");
                     let key = parse_expr p in
                     ignore
                       (pexpect p TRParen
                          "`)` closing the paid-to view's key argument");
                     let close = pexpect p TRbrack "`]` closing the paid-to view" in
                     let sp =
                       span_of ~line ~start_col:col ~end_col:close.end_col
                     in
                     loop (EPaidTo (key, sp)))
                 | Some (TSym k2) ->
                     ignore (ptake p);
                     (* Further `;`symbol keys extend the depth path (M1: the
                        R2 three-key context paths). *)
                     let keys = ref [ k2; k1 ] in
                     let rec more_keys () =
                       match ppeek p with
                       | Some TSemi ->
                           ignore (ptake p);
                           (match ppeek p with
                            | Some (TSym k) ->
                                ignore (ptake p);
                                keys := k :: !keys;
                                more_keys ()
                            | Some _ ->
                                pfail
                                  (tok_span (Option.get (pcurrent p)))
                                  "expected a backtick symbol as the next depth key"
                            | None ->
                                pfail (point_span ~line:1 ~col:1)
                                  "expected a backtick symbol")
                       | _ -> ()
                     in
                     more_keys ();
                     let close = pexpect p TRbrack "`]`" in
                     let sp =
                       span_of ~line ~start_col:col ~end_col:close.end_col
                     in
                     ignore t1;
                     loop (EIndex (e, List.rev !keys, sp))
                 | Some _ ->
                     pfail
                       (tok_span (Option.get (pcurrent p)))
                       "expected a backtick symbol as the second depth key"
                 | None ->
                     pfail (point_span ~line:1 ~col:1)
                       "expected a second backtick symbol")
             | Some TRbrack ->
                 (* one-depth index: not an attested locked view (the census
                    attests tx[`validity;`from] / tx[`validity;`to] only) *)
                 let close = Option.get (pcurrent p) in
                 ignore (ptake p);
                 pfail (span_of ~line ~start_col:col ~end_col:close.end_col)
                   "index-at-depth needs two keys, as in tx[`validity;`from]"
             | Some _ ->
                 pfail
                   (tok_span (Option.get (pcurrent p)))
                   "expected a backtick symbol after `[`"
             | None ->
                 pfail (point_span ~line:1 ~col:1)
                   "expected a backtick symbol after `[`")
        | Some _ ->
            (* A user-lambda call f[a1;…] (M2: inlined where applied) or a
               projection f[a1;…;] (the trailing elided slot leaves ≥1
               parameter open). *)
            (match e with
             | EName (name, name_span) ->
                 let args = ref [] in
                 let elided = ref false in
                 let rec args_loop () =
                   match ppeek p with
                   | Some TRbrack -> ignore (ptake p)
                   | _ ->
                       args := parse_arg p :: !args;
                       (match ppeek p with
                        | Some TSemi ->
                            ignore (ptake p);
                            (match ppeek p with
                             | Some TRbrack ->
                                 elided := true;
                                 ignore (ptake p)
                             | _ -> args_loop ())
                        | Some TRbrack -> ignore (ptake p)
                        | Some _ ->
                            pfail (tok_span (Option.get (pcurrent p)))
                              "expected `;` or `]` in the argument list"
                        | None ->
                            pfail (point_span ~line:1 ~col:1)
                              "expected `]` closing the argument list")
                 in
                 args_loop ();
                 if !elided then EProj (name, List.rev !args, name_span)
                 else ECall (name, List.rev !args, name_span)
             | _ ->
                 pfail (span_of ~line ~start_col:col ~end_col:(col + 1))
                   "expected a backtick symbol after `[`")
        | None ->
            pfail (point_span ~line:open_t.line ~col:open_t.col)
              "expected `[`"))
    | Some { tok = TIdent _ | TInt _ | TStr _ | TBool _ | TLParen; _ } -> (
        (* M2 prefix application: `f x` applies the name to one argument.
           Anything else followed by an atom keeps its existing error
           downstream. *)
        match e with
        | EName (name, name_span) ->
            let arg = parse_postfix p in
            loop (ECall (name, [ arg ], name_span))
        | _ -> e)
    | _ -> e
  in
  loop atom
and parse_atom p =
  match ptake p with
  | Some ({ tok = TInt v; line; col; end_col; _ } as t) ->
      ignore t;
      EInt (v, span_of ~line ~start_col:col ~end_col)
  | Some ({ tok = TBool v; line; col; end_col; _ } as t) ->
      ignore t;
      EBool (v, span_of ~line ~start_col:col ~end_col)
  | Some ({ tok = TStr v; line; col; end_col; _ } as t) ->
      ignore t;
      EStr (v, span_of ~line ~start_col:col ~end_col)
  | Some ({ tok = THash hex; line; col; end_col; _ } as t) ->
      ignore t;
      (* FAM-2: the PubKeyHash literal is validated here — exactly 56 hex
         characters (28 bytes). The lexer guarantees hex digits, so the
         decode below cannot fail. *)
      let span = span_of ~line ~start_col:col ~end_col in
      if String.length hex <> 56 then
        pfail span
          (Printf.sprintf
             "a PubKeyHash literal is 0x followed by exactly 56 hex \
              characters (28 bytes), as in \
              0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3; \
              this literal has %d hex characters"
             (String.length hex))
      else
        let byte i =
          let v c =
            match c with
            | '0' .. '9' -> Char.code c - Char.code '0'
            | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
            | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
            | _ -> assert false
          in
          Char.chr (v hex.[i] * 16 + v hex.[i + 1])
        in
        let bytes = Bytes.init 28 (fun i -> byte (2 * i)) in
        EHash (bytes, span)
  | Some ({ tok = TSym name; line; col; end_col; _ } as t) ->
      ignore t;
      (* FAM-2: a bare backtick symbol is not a value — and in particular
         never a key. Symbols name record keys, check classes and validator
         entries; a payment key hash in value position spells 0x followed
         by 56 hex characters. *)
      pfail (span_of ~line ~start_col:col ~end_col)
        (Printf.sprintf
           "a backtick symbol (`%s) is not a value on the locked surface: \
            symbols name record keys, check classes and validator entries, \
            never values. A payment key hash in value position spells 0x \
            followed by 56 hex characters (28 bytes), as in 0x070a...; a \
            datum key reads through its record, as in datum`%s (FAM-2)"
           name name)
  | Some ({ tok = TIdent name; line; col; end_col; _ } as t) ->
      ignore t;
      EName (name, span_of ~line ~start_col:col ~end_col)
  | Some ({ tok = TLParen; _ } as t) ->
      ignore t;
      let inner = parse_expr p in
      (match ppeek p with
       | Some TRParen ->
           ignore (ptake p);
           inner
       | Some _ ->
           pfail (tok_span (Option.get (pcurrent p))) "expected `)`"
       | None -> pfail (point_span ~line:1 ~col:1) "expected `)`")
  | Some ({ tok = TBar; line; col; end_col; _ } as t) ->
      ignore t;
      (* LD-K1: a prefix `|` is q/K reverse, which the locked expression
         grammar does not support (`|` is infix or). Name the refusal
         instead of the generic "expected an expression". *)
      pfail (span_of ~line ~start_col:col ~end_col)
        "`|` (reverse) is not supported in Karda"
  | Some ({ tok = TLbrack; line; col; _ } as open_t) ->
      ignore open_t;
      (* Extension D: [e1; e2; …] is a byte-list literal. Elements parse at
         expression level and separate with `;`; the list is never empty
         (the older array route refuses [] the same way). *)
      (match ppeek p with
       | Some TRbrack ->
           pfail
             (span_of ~line ~start_col:col ~end_col:(col + 1))
             "array literals must be nonempty"
       | _ ->
           let rec loop acc =
             let e = parse_expr p in
             (match ppeek p with
              | Some TSemi ->
                  ignore (ptake p);
                  loop (e :: acc)
              | Some TRbrack ->
                  ignore (ptake p);
                  EList
                    ( List.rev (e :: acc),
                      span_of ~line ~start_col:col
                        ~end_col:(col + 1) )
              | Some _ ->
                  pfail
                    (tok_span (Option.get (pcurrent p)))
                    "expected `;` or `]` in a list literal"
              | None ->
                  pfail (point_span ~line:1 ~col:1)
                    "expected `;` or `]` in a list literal")
           in
           loop [])
  | Some t -> pfail (tok_span t) "expected an expression"
  | None -> pfail (point_span ~line:1 ~col:1) "expected an expression"

(** The byte views (R4BS re-base): bytes[`key(args)] with the fixed
    arities — [len(x)], [int(x)], [at(x;i)], [concat(x;y)],
    [slice(x;from;to)].  Arguments parse at expression level; the checker
    types the byte operands against the byte domain and the index/length
    arguments against Integer (KRD-09).  Every other shape in the domain
    refuses located. *)
and parse_byte_view p ~open_t ~line ~col =
  let expected_arity key =
    match key with
    | "len" | "int" -> Some 1
    | "at" | "concat" -> Some 2
    | "slice" -> Some 3
    | _ -> None
  in
  match pcurrent p with
  | Some ({ tok = TSym key; _ } as key_t) -> (
      ignore (ptake p);
      match expected_arity key with
      | None ->
          pfail (tok_span key_t)
            (Printf.sprintf
               "unknown byte view bytes[`%s…]: the byte domain spells \
                bytes[`len(x)], bytes[`at(x;i)], bytes[`slice(x;from;to)], \
                bytes[`concat(x;y)], and bytes[`int(x)]"
               key)
      | Some arity ->
          ignore
            (pexpect p TLParen "`(` (byte views spell bytes[`key(arg; …)])");
          let rec args_loop need acc =
            if need = 0 then List.rev acc
            else
              let arg = parse_expr p in
              if need = 1 then
                match ppeek p with
                | Some TRParen ->
                    ignore (ptake p);
                    List.rev (arg :: acc)
                | Some _ ->
                    pfail (tok_span (Option.get (pcurrent p)))
                      (Printf.sprintf "expected `)` closing bytes[`%s(" key)
                | None -> pfail (tok_span open_t) "expected `)`"
              else
                match ppeek p with
                | Some TSemi ->
                    ignore (ptake p);
                    args_loop (need - 1) (arg :: acc)
                | Some _ ->
                    pfail (tok_span (Option.get (pcurrent p)))
                      (Printf.sprintf
                         "expected `;` between the bytes[`%s(…)] arguments"
                         key)
                | None ->
                    pfail (tok_span open_t)
                      (Printf.sprintf
                         "expected %d more argument(s) in bytes[`%s(…)]"
                         (need - 1) key)
          in
          let args = args_loop arity [] in
          let close = pexpect p TRbrack "`]` closing the byte view" in
          EByteView
            (key, args, span_of ~line ~start_col:col ~end_col:close.end_col))
  | Some t ->
      pfail (tok_span t)
        "the byte views spell bytes[`key(args)] — expected a backtick view \
         key (`len / `at / `slice / `concat / `int)"
  | None ->
      pfail (tok_span open_t) "expected a backtick byte-view key after `[`"
and parse_arg p =
  (* M2: a call argument is an expression or a Module.Type reference (a
     static type argument). *)
  match pcurrent p with
  | Some { tok = TIdent m; line; col; end_col; _ }
    when p.idx + 2 < Array.length p.toks
         && p.toks.(p.idx + 1).tok = TDot
         && (match p.toks.(p.idx + 2).tok with TIdent _ -> true | _ -> false)
    ->
      ignore (ptake p);
      ignore (ptake p);
      let (t, tspan) = expect_ident p "the declared type name" in
      ETypeRef ((m, span_of ~line ~start_col:col ~end_col), (t, tspan))
  | _ -> parse_expr p

(* Program-level grammar:

   program := (import | unchecked | lambda_def | combinator_bind | export_stmt)*
   import          := `imports` `:` sym_vector `;`
   unchecked       := `unchecked` `:` sym_vector `;`
                      sym is ledgerContext | faultGuards | purpose
   lambda_def      := ident `:` `{` `[` params `]` body `}` (`;`)?
   combinator_bind := ident `:` `PlutusV3` `.` `spendingValidator`
                      `[` ident `.` ident `;` expr `]` (`;`)?
   export_stmt     := `PlutusV3` `.` `exportValidator`
                      `[` sym `;` expr `]` (`;`)?

   A lambda body is `;`-separated units: require[...] / bindings, with the
   last unit — when it is a bare expression — the lambda's value.  A
   trailing binding without a following expression is the value (q's
   statement-value rule: the corpus's helpers all end with a bare name, the
   fixture ends with the `1b` atom). *)

let check_class_names = "ledgerContext, faultGuards, purpose"

let check_class_of = function
  | "ledgerContext" -> Some Cabol_common.Check_policy.Ledger_context
  | "faultGuards" -> Some Cabol_common.Check_policy.Fault_guards
  | "purpose" -> Some Cabol_common.Check_policy.Purpose
  | _ -> None

let unknown_check_message name =
  Printf.sprintf
    "unknown check class `%s`; the classes are %s" name check_class_names

let parse_sym_vector (p : parser_state) : (string * S.span) list =
  let rec loop acc =
    match pcurrent p with
    | Some ({ tok = TSym name; _ } as t) ->
        ignore (ptake p);
        loop ((name, tok_span t) :: acc)
    | _ -> List.rev acc
  in
  loop []

(** Parse one lambda body: statements and optional final expression. *)
let rec parse_lambda_body (p : parser_state) :
    (stmt * S.span) list * (expr * S.span) option =
  parse_block p ~close:TRbrace ~what:"the lambda body" ~allow_final:true

(** Parse one dispatch arm body: statements only (no trailing value). *)
and parse_arm_block (p : parser_state) : (stmt * S.span) list =
  let (stmts, final) =
    parse_block p ~close:TRbrack ~what:"the arm body" ~allow_final:false
  in
  match final with
  | None -> stmts
  | Some _ -> assert false (* [parse_block] refuses finals when asked *)

(** Parse a statement block ending at [close]: a lambda body (final bare
    expression allowed) or a dispatch arm body (statements only). *)
and parse_block (p : parser_state) ~(close : token) ~(what : string)
    ~(allow_final : bool) : (stmt * S.span) list * (expr * S.span) option =
  let stmts = ref [] in
  let final = ref None in
  let close_msg = Printf.sprintf "expected `%s` closing %s"
    (match close with TRbrace -> "}" | TRbrack -> "]" | _ -> "?") what in
  let seq_msg = Printf.sprintf "expected `;` or `%s` in %s"
    (match close with TRbrace -> "}" | TRbrack -> "]" | _ -> "?") what in
  let rec unit_loop () =
    match ppeek p with
    | Some t when t = close -> ignore (ptake p)
    | Some (TIdent "require") -> (
        let kw_t = Option.get (pcurrent p) in
        let kw_span = tok_span kw_t in
        ignore (ptake p);
        ignore (pexpect p TLbrack "`[` (require takes [\"msg\"; condition])");
        (match ppeek p with
         | Some (TStr message) ->
             ignore (ptake p);
             ignore (pexpect p TSemi "`;` between the require message and its condition");
             let cond = parse_expr p in
             ignore (pexpect p TRbrack "`]` closing the require");
             stmts := (SRequire (message, cond, kw_span), kw_span) :: !stmts;
             after_unit ()
         | Some _ ->
             pfail (tok_span (Option.get (pcurrent p)))
               "require takes a message string first: require[\"message\"; condition]"
         | None ->
             pfail kw_span "expected the require message string"))
    | Some (TIdent _) ->
        (* binding or final expression: a unit starting with a name is a
           binding when a colon follows the name, otherwise the head of the
           final expression (e.g. the corpus's `coveredCount>=1` unit). *)
        let name_t = Option.get (pcurrent p) in
        let colon_next =
          p.idx + 1 < Array.length p.toks
          && (match p.toks.(p.idx + 1).tok with TColon -> true | _ -> false)
        in
        let bracket_next =
          p.idx + 1 < Array.length p.toks
          && (match p.toks.(p.idx + 1).tok with TLbrack -> true | _ -> false)
        in
        let on_next =
          (match name_t.tok with TIdent "on" -> true | _ -> false)
          && bracket_next
        in
        if on_next then begin
          (* Extension C: [on[…]] is a statement keyword like [require]:
             redeemer Constr dispatch, never a call (KRD-06). *)
          ignore (ptake p);
          let on_span = tok_span name_t in
          parse_on_stmt p ~on_span stmts;
          after_unit ()
        end
        else if colon_next then begin
          ignore (ptake p);
          ignore (ptake p);
          let name =
            match name_t.tok with
            | TIdent name -> name
            | _ -> assert false
          in
          (match ppeek p with
           | Some (TIdent "Constr") when constr_decl_next p ->
               (* Extension C: [Name: Constr TAG […]] declares a redeemer
                  variant; it emits nothing. *)
               parse_constr_decl p ~name ~name_span:(tok_span name_t) stmts;
               after_unit ()
           | Some (TIdent _) when cast_spending_next p ->
               (* Extension E: [Name: Spending $ subject] narrows the
                  script info to the spending purpose. *)
               parse_cast_spending p ~name ~name_span:(tok_span name_t)
                 stmts;
               after_unit ()
           | Some (TIdent _) when cast_nominal_next p ->
               (* Extension E: [Name: M.T $ subject] casts the cell to the
                  declared datum type. *)
               parse_cast_nominal p ~name ~name_span:(tok_span name_t) stmts;
               after_unit ()
           | _ ->
               let value = parse_expr p in
               stmts :=
                 (SBind (name, value, tok_span name_t), tok_span name_t)
                 :: !stmts;
               after_unit ())
        end
        else begin
          (* An expression unit headed by a name: the lambda's final
             expression before the closer, a bare expression statement
             before `;` (M2: evaluated for its effects, e.g. a helper
             call). *)
          let value = parse_expr p in
          let span =
            match value with
            | EBool (_, sp) | EInt (_, sp) | EStr (_, sp) | EHash (_, sp) -> sp
            | EName (_, sp) | EKey (_, _, sp) | EIndex (_, _, sp)
            | EMintAsset (_, _, sp) | EMintCountAt (_, sp) | EMintCount sp
            | EPaidTo (_, sp) | EList (_, sp)
            | EIn (_, _, sp) | ECmp (_, _, _, sp) | EWhere (_, _, sp) | EAnd (_, _, sp)
            | EOr (_, _, sp) | EAdd (_, _, sp) | EMul (_, _, sp)
            | EReduce (_, _, sp)
            | EByteView (_, _, sp)
            | ECall (_, _, sp) | EProj (_, _, sp) | ECast (_, _, sp) -> sp
            | ETypeRef ((_, sp), _) -> sp
          in
          (match ppeek p with
           | Some TSemi ->
               ignore (ptake p);
               stmts := (SExpr (value, span), span) :: !stmts;
               unit_loop ()
           | Some t when t = close ->
               if allow_final then begin
                 final := Some (value, span);
                 ignore (ptake p)
               end
               else
                 pfail span
                   "an arm body is a statement list: every unit ends with \
                    `;`, and a trailing bare expression is not a value"
           | Some _ ->
               pfail (tok_span (Option.get (pcurrent p))) seq_msg
           | None -> pfail (point_span ~line:1 ~col:1) close_msg)
        end
    | Some _ ->
        (* A non-name expression unit (1b, 0b, a comparison, …): final
           before the closer, a bare statement before `;` (M2). *)
        let value = parse_expr p in
        let span =
          match value with
          | EBool (_, sp) | EInt (_, sp) | EStr (_, sp) | EHash (_, sp) -> sp
          | EName (_, sp) | EKey (_, _, sp) | EIndex (_, _, sp)
          | EMintAsset (_, _, sp) | EMintCountAt (_, sp) | EMintCount sp
          | EPaidTo (_, sp) | EList (_, sp)
          | EIn (_, _, sp) | ECmp (_, _, _, sp) | EWhere (_, _, sp) | EAnd (_, _, sp)
          | EOr (_, _, sp) | EAdd (_, _, sp) | EMul (_, _, sp)
          | EReduce (_, _, sp)
          | EByteView (_, _, sp)
          | ECall (_, _, sp) | EProj (_, _, sp) | ECast (_, _, sp) -> sp
          | ETypeRef ((_, sp), _) -> sp
        in
        (match ppeek p with
         | Some TSemi ->
             ignore (ptake p);
             stmts := (SExpr (value, span), span) :: !stmts;
             unit_loop ()
         | Some t when t = close ->
             if allow_final then begin
               final := Some (value, span);
               ignore (ptake p)
             end
             else
               pfail span
                 "an arm body is a statement list: every unit ends with \
                  `;`, and a trailing bare expression is not a value"
         | Some _ ->
             pfail (tok_span (Option.get (pcurrent p))) seq_msg
         | None -> pfail (point_span ~line:1 ~col:1) close_msg)
    | None -> pfail (point_span ~line:1 ~col:1) close_msg
  and after_unit () =
    match ppeek p with
    | Some TSemi ->
        ignore (ptake p);
        unit_loop ()
    | Some t when t = close -> ignore (ptake p)
    | Some _ ->
        pfail (tok_span (Option.get (pcurrent p))) seq_msg
    | None ->
        pfail (point_span ~line:1 ~col:1) close_msg
  in
  unit_loop ();
  (List.rev !stmts, !final)

(** Extension C lookahead: [Constr TAG [] with a tag integer and a field
    list open next, so [Name: Constr …] is a redeemer variant declaration
    and not a binding whose value merely starts with a name. *)
and constr_decl_next (p : parser_state) : bool =
  p.idx + 2 < Array.length p.toks
  && (match p.toks.(p.idx + 1).tok with TInt _ -> true | _ -> false)
  && (match p.toks.(p.idx + 2).tok with TLbrack -> true | _ -> false)

(** Extension E lookahead: [Purpose $] with a name purpose and the dollar
    next, so [Name: Spending $ subject] is a purpose narrowing and not a
    binding whose value merely starts with a name. *)
and cast_spending_next (p : parser_state) : bool =
  p.idx + 1 < Array.length p.toks
  && (match p.toks.(p.idx + 1).tok with TDollar -> true | _ -> false)

(** Extension E lookahead: [M.T $] with the dotted type and the dollar
    next, so [Name: M.T $ subject] is a datum cast. *)
and cast_nominal_next (p : parser_state) : bool =
  p.idx + 3 < Array.length p.toks
  && (match p.toks.(p.idx + 1).tok with TDot -> true | _ -> false)
  && (match p.toks.(p.idx + 2).tok with TIdent _ -> true | _ -> false)
  && (match p.toks.(p.idx + 3).tok with TDollar -> true | _ -> false)

(** Extension E: parse [Spending $ subject] after [Name:] (the purpose is
    current). Pushes the narrowing binding; the caller runs [after_unit]. *)
and parse_cast_spending (p : parser_state) ~(name : string)
    ~(name_span : S.span) (stmts : (stmt * S.span) list ref) : unit =
  let purpose_t = Option.get (ptake p) in
  let purpose_span = tok_span purpose_t in
  let purpose =
    match purpose_t.tok with TIdent purpose -> purpose | _ -> assert false
  in
  ignore (pexpect p TDollar "`$` (a purpose narrowing spells Purpose $ cell)");
  let subject = parse_expr p in
  let target =
    if String.equal purpose "Spending" then CastSpending purpose_span
    else if String.equal purpose "Minting" then CastMinting purpose_span
    else if String.equal purpose "Certifying" then CastCertifying purpose_span
    else if String.equal purpose "Voting" then CastVoting purpose_span
    else if String.equal purpose "Proposing" then CastProposing purpose_span
    else if String.equal purpose "Rewarding" then CastRewarding purpose_span
    else
      pfail purpose_span
        (Printf.sprintf
           "purpose `%s` does not narrow on the locked surface: only \
            Spending, Minting, Rewarding, Certifying, Voting and Proposing \
            narrow (other purposes are a located refusal, not a fallback)"
           purpose)
  in
  stmts :=
    (SBind (name, ECast (target, subject, purpose_span), name_span), name_span)
    :: !stmts

(** Extension E: parse [M.T $ subject] after [Name:] (the module is
    current). Pushes the datum-cast binding; the caller runs [after_unit]. *)
and parse_cast_nominal (p : parser_state) ~(name : string)
    ~(name_span : S.span) (stmts : (stmt * S.span) list ref) : unit =
  let module_t = Option.get (ptake p) in
  let module_span = tok_span module_t in
  let modname =
    match module_t.tok with TIdent modname -> modname | _ -> assert false
  in
  ignore (ptake p);
  let (tname, tspan) = expect_ident p "the declared type name" in
  ignore (pexpect p TDollar "`$` (a datum cast spells M.T $ cell)");
  let subject = parse_expr p in
  stmts :=
    ( SBind
        ( name,
          ECast
            ( CastNominal ((modname, module_span), (tname, tspan)), subject,
              module_span ),
          name_span ),
      name_span )
    :: !stmts

(** Extension C: parse [Constr TAG [f: TYPE; …]] after [Name:] (the
    [Constr] keyword is current). Pushes [SConstrDecl]; the caller runs
    [after_unit] for the trailing separator. *)
and parse_constr_decl (p : parser_state) ~(name : string)
    ~(name_span : S.span) (stmts : (stmt * S.span) list ref) : unit =
  ignore (ptake p);
  let tag =
    match pcurrent p with
    | Some ({ tok = TInt n; _ } as t) ->
        ignore (ptake p);
        let span = tok_span t in
        if Z.lt n Z.zero then
          pfail span
            "a Constr tag is a natural number: negative tags have no ledger \
             meaning";
        if not (Z.fits_int n) then
          pfail span
            "a Constr tag fits in an integer: this tag is too large for any \
             ledger constructor";
        Z.to_int n
    | Some t ->
        pfail (tok_span t)
          "a Constr declaration spells its tag as an integer: \
           `Name: Constr TAG [field: Type; …]`"
    | None ->
        pfail name_span
          "a Constr declaration spells its tag as an integer: \
           `Name: Constr TAG [field: Type; …]`"
  in
  ignore (pexpect p TLbrack "`[` opening the Constr field list");
  let rec fields_loop acc =
    match ppeek p with
    | Some TRbrack ->
        ignore (ptake p);
        List.rev acc
    | Some (TIdent fname) ->
        ignore (ptake p);
        let fspan = tok_span (Option.get (pcurrent p)) in
        ignore (pexpect p TColon "`:` between the field name and its type");
        let ftype =
          match ppeek p with
          | Some (TIdent "ByteString") -> FTBytes
          | Some (TIdent "Integer") -> FTInt
          | Some (TIdent "Boolean") -> FTBool
          | Some (TIdent other) ->
              pfail
                (tok_span (Option.get (pcurrent p)))
                (Printf.sprintf
                   "unknown Constr field type `%s`: redeemer fields are \
                    ByteString, Integer or Boolean" other)
          | _ ->
              pfail
                (match pcurrent p with
                 | Some t -> tok_span t
                 | None -> fspan)
                "a Constr field spells its type by name: `field: ByteString`, \
                 `field: Integer` or `field: Boolean`"
        in
        ignore (ptake p);
        (match ppeek p with
         | Some TSemi ->
             ignore (ptake p);
             fields_loop ((fname, ftype, fspan) :: acc)
         | Some TRbrack ->
             ignore (ptake p);
             List.rev ((fname, ftype, fspan) :: acc)
         | _ ->
             pfail
               (match pcurrent p with
                | Some t -> tok_span t
                | None -> fspan)
               "expected `;` between Constr fields or `]` closing the field \
                list")
    | _ ->
        pfail
          (match pcurrent p with
           | Some t -> tok_span t
           | None -> name_span)
          "a Constr field list holds `name: Type` fields: `[]` declares an \
           empty (tag-only) variant"
  in
  let fields = fields_loop [] in
  stmts :=
    ( SConstrDecl { cdname = name; cdtag = tag; cdfields = fields; cdspan = name_span },
      name_span )
    :: !stmts

(** Extension C: parse [on[SCRUT; Name: [stmts]; …; other: reject "msg"]]
    after [on] (the bracket is current). Pushes [SOn]; the caller runs
    [after_unit] for the trailing separator. *)
and parse_on_stmt (p : parser_state) ~(on_span : S.span)
    (stmts : (stmt * S.span) list ref) : unit =
  ignore (pexpect p TLbrack "`[` opening the dispatch scrutinee");
  let scrut = parse_expr p in
  ignore (pexpect p TSemi "`;` between the dispatch scrutinee and its arms");
  let rec arms_loop acc =
    match ppeek p with
    | Some (TIdent arm) ->
        let arm_t = Option.get (pcurrent p) in
        let arm_span = tok_span arm_t in
        ignore (ptake p);
        ignore (pexpect p TColon "`:` after the arm name");
        if arm = "other" then (
          (match ppeek p with
           | Some (TIdent "reject") -> ignore (ptake p)
           | _ ->
               pfail
                 (match pcurrent p with
                  | Some t -> tok_span t
                  | None -> arm_span)
                 "the fallback arm spells `other: reject \"message\"`");
          match ppeek p with
          | Some (TStr message) ->
              ignore (ptake p);
              ignore
                (pexpect p TRbrack
                   "`]` closing the dispatch after the reject message");
              (List.rev acc, (message, arm_span))
          | _ ->
              pfail
                (match pcurrent p with
                 | Some t -> tok_span t
                 | None -> arm_span)
                "the fallback arm spells `other: reject \"message\"`")
        else (
          ignore (pexpect p TLbrack "`[` opening the arm body");
          let body = parse_arm_block p in
          ignore (pexpect p TSemi "`;` between the dispatch arms");
          arms_loop ((arm, body, arm_span) :: acc))
    | _ ->
        pfail
          (match pcurrent p with
           | Some t -> tok_span t
           | None -> on_span)
          "a dispatch arm spells `Name: [statements; …]`, closed by \
           `other: reject \"message\"`"
  in
  let (arms, reject_msg) = arms_loop [] in
  stmts :=
    ( SOn
        {
          on_scrut = (scrut, span_of_expr scrut);
          on_arms = arms;
          on_reject = reject_msg;
          on_span;
        },
      on_span )
    :: !stmts

(** Parse a lambda definition tail: `{[params] body}` after the already
    consumed `name:`. Shared by programs and M4 libraries. *)
let parse_lambda_tail (p : parser_state) ~(name : string)
    ~(name_span : S.span) : lambda =
  ignore (ptake p);
  (* `{` — the caller peeked it *)
  ignore (pexpect p TLbrack "`[` starting the parameter list");
  let params = ref [] in
  let rec params_loop () =
    match ppeek p with
    | Some (TIdent _) ->
        let (pname, _) = expect_ident p "a parameter name" in
        params := pname :: !params;
        (match ppeek p with
         | Some TSemi ->
             ignore (ptake p);
             params_loop ()
         | Some TRbrack -> ()
         | Some _ ->
             pfail (tok_span (Option.get (pcurrent p)))
               "expected `;` or `]` in the parameter list"
         | None ->
             pfail (point_span ~line:1 ~col:1)
               "expected `]` closing the parameter list")
    | Some TRbrack -> ()
    | Some _ ->
        pfail (tok_span (Option.get (pcurrent p)))
          "expected a parameter name"
    | None ->
        pfail (point_span ~line:1 ~col:1)
          "expected `]` closing the parameter list"
  in
  params_loop ();
  ignore (pexpect p TRbrack "`]` closing the parameter list");
  let (stmts, final) = parse_lambda_body p in
  (match ppeek p with
   | Some TSemi -> ignore (ptake p)
   | _ -> ());
  { lrole = RolePlain;
    lname = name;
    lparams = List.rev !params;
    lbody = stmts;
    lfinal = final;
    lspan = name_span }

let parse_program (p : parser_state) : program =
  let imports = ref [] in
  let import_span = ref None in
  let unchecked = ref [] in
  let lambdas = ref [] in
  let combinators = ref [] in
  let exports = ref [] in
  let take_export ~kw_span =
    ignore (pexpect p TLbrack "`[` (exportValidator[`name; value])");
    match ppeek p with
    | Some (TSym sym) ->
        let sym_t = Option.get (pcurrent p) in
        ignore (ptake p);
        ignore (pexpect p TSemi "`;` between the entry symbol and the value");
        let value = parse_expr p in
        ignore (pexpect p TRbrack "`]` closing the exportValidator");
        (match ppeek p with
         | Some TSemi -> ignore (ptake p)
         | _ -> ());
        (match value with
         | EName (value_name, _) ->
             exports :=
               !exports
               @ [ { esym = (sym, tok_span sym_t);
                     evalue = (value_name, kw_span);
                     espan = kw_span } ]
         | _ ->
             pfail kw_span
               "exportValidator's second argument is the registered binding's name")
    | Some _ ->
        pfail (tok_span (Option.get (pcurrent p)))
          "exportValidator takes a backtick symbol naming the entry first"
    | None -> pfail kw_span "expected the exportValidator symbol"
  in
  let rec loop () =
    match ppeek p with
    | None -> ()
    | Some (TIdent "imports") -> (
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        ignore (pexpect p TColon "`:` after `imports`");
        let syms = parse_sym_vector p in
        ignore (pexpect p TSemi "`;` closing the imports line");
        if syms = [] then
          pfail (tok_span t)
            "imports takes a backtick symbol vector, as in imports:`PlutusV3`VestingDatumV1;";
        imports := !imports @ syms;
        import_span := Some (tok_span t);
        loop ())
    | Some (TIdent "unchecked") -> (
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        ignore (pexpect p TColon "`:` after `unchecked`");
        let syms = parse_sym_vector p in
        ignore (pexpect p TSemi "`;` closing the unchecked line");
        if syms = [] then
          pfail (tok_span t)
            ("unchecked takes a backtick symbol vector, as in \
              unchecked:`ledgerContext`faultGuards`purpose;");
        List.iter
          (fun (name, span) ->
            match check_class_of name with
            | Some _ -> ()
            | None -> pfail span (unknown_check_message name))
          syms;
        unchecked := !unchecked @ syms;
        loop ())
    | Some (TIdent "PlutusV3") -> (
        let kw = Option.get (pcurrent p) in
        let kw_span = tok_span kw in
        ignore (ptake p);
        ignore (pexpect p TDot "`.` after `PlutusV3`");
        match ppeek p with
        | Some (TIdent "exportValidator") ->
            ignore (ptake p);
            take_export ~kw_span;
            loop ()
        | Some _ ->
            pfail (tok_span (Option.get (pcurrent p)))
              "expected `exportValidator` after `PlutusV3.` at the top level"
        | None ->
            pfail kw_span "expected `exportValidator` after `PlutusV3.`")
    | Some (TIdent name) -> (
        let name_t = Option.get (pcurrent p) in
        let name_span = tok_span name_t in
        ignore (ptake p);
        ignore (pexpect p TColon "`:` after the binding name");
        match ppeek p with
        | Some TLbrace ->
            let lam = parse_lambda_tail p ~name ~name_span in
            lambdas := !lambdas @ [ lam ];
            loop ()
        | Some (TIdent "PlutusV3") -> (
            let kw = Option.get (pcurrent p) in
            let kw_span = tok_span kw in
            ignore (ptake p);
            ignore (pexpect p TDot "`.` after `PlutusV3`");
            match ppeek p with
            | Some (TIdent name2) when name2 <> "exportValidator" -> (
                (* M4: any PlutusV3 name applies; the checker resolves it
                   through the library's combinator declarations. *)
                let comb_t = Option.get (pcurrent p) in
                ignore (ptake p);
                ignore
                  (pexpect p TLbrack
                     (Printf.sprintf "`[` (PlutusV3.%s[...])" name2));
                (* A `Module.Type;` head declares the datum type; otherwise
                   the policy name stands alone. *)
                let has_declared_type =
                  p.idx + 3 < Array.length p.toks
                  && (match p.toks.(p.idx).tok with TIdent _ -> true | _ -> false)
                  && p.toks.(p.idx + 1).tok = TDot
                  && (match p.toks.(p.idx + 2).tok with TIdent _ -> true | _ -> false)
                  && p.toks.(p.idx + 3).tok = TSemi
                in
                let declared =
                  if has_declared_type then (
                    let (module_name, module_span) =
                      expect_ident p "the imported module name"
                    in
                    ignore
                      (pexpect p TDot
                         "`.` between the module and the datum type");
                    let (type_name, type_span) =
                      expect_ident p "the declared datum type name"
                    in
                    ignore
                      (pexpect p TSemi
                         "`;` between the datum type and the policy");
                    Some ((module_name, module_span), (type_name, type_span)))
                  else None
                in
                let policy = parse_expr p in
                ignore
                  (pexpect p TRbrack
                     (Printf.sprintf "`]` closing the PlutusV3.%s application"
                        name2));
                (match ppeek p with
                 | Some TSemi -> ignore (ptake p)
                 | _ -> ());
                (match policy with
                 | EName (policy_name, _) ->
                     let cmodule = Option.map fst declared in
                     let ctype = Option.map snd declared in
                     combinators :=
                       !combinators
                       @ [ { cbind = name;
                             ccomb = (name2, tok_span comb_t);
                             cmodule;
                             ctype;
                             cpolicy = (policy_name, kw_span);
                             cspan = name_span } ]
                 | _ ->
                     pfail name_span
                       (Printf.sprintf
                          "PlutusV3.%s's policy argument is the policy \
                           lambda's name" name2));
                loop ())
            | Some (TIdent "exportValidator") ->
                ignore (ptake p);
                take_export ~kw_span;
                loop ()
            | Some _ ->
                pfail (tok_span (Option.get (pcurrent p)))
                  "expected a combinator name or `exportValidator` after \
                   `PlutusV3.`"
            | None ->
                pfail kw_span
                  "expected a combinator name or `exportValidator` after \
                   `PlutusV3.`")
        | Some _ ->
            pfail (tok_span (Option.get (pcurrent p)))
              "expected `{[` (a lambda definition) or `PlutusV3.` (a combinator) after `:`"
        | None ->
            pfail name_span
              "expected `{[` or `PlutusV3.` after `:`")
    | Some _ ->
        pfail (tok_span (Option.get (pcurrent p)))
          "expected `imports:`, `unchecked:`, a lambda definition, or the PlutusV3 combinators"
  in
  loop ();
  { pimports = !imports;
    pimport_span = !import_span;
    punchecked = !unchecked;
    plambdas = !lambdas;
    pcombinators = !combinators;
    pexports = !exports }

(** Header directives ``unchecked:`ledgerContext`faultGuards`purpose;``.

    A class named here is off. The scan reads the lexed tokens, so every
    layout the program parser accepts (spaces, line breaks) acts the same;
    only a top-level [unchecked] followed by [:] is a header, and bracketed
    bodies are skipped by depth. An unknown symbol is a located error that
    lists the three names. *)
let scan_unchecked_tokens ~(filename : string) (toks : ltoken list) :
    (Cabol_common.Check_policy.source_directive list, S.span * string) result =
  let arr = Array.of_list toks in
  let n = Array.length arr in
  let directives = ref [] in
  let rec symbols i kw acc =
    if i >= n then
      Error (tok_span kw, "expected `;` closing the unchecked line")
    else
      match arr.(i).tok with
      | TSym name -> (
          match check_class_of name with
          | None ->
              Error
                ( point_span ~line:arr.(i).line ~col:(arr.(i).col + 1),
                  unknown_check_message name )
          | Some klass ->
              symbols (i + 1) kw
                (* D4 (lane 36 R3): the lexer column [kw.col] is 1-based;
                   the shared directive stores the 0-based CABOL loc
                   convention — [origin_text] and the karda print sites
                   add the one back. *)
                ({ Cabol_common.Check_policy.klass;
                   file = filename;
                   line = kw.line;
                   column = kw.col - 1 }
                :: acc))
      | TSemi ->
          if acc = [] then
            Error
              ( tok_span kw,
                "unchecked takes a backtick symbol vector, as in \
                 unchecked:`ledgerContext`faultGuards`purpose;" )
          else Ok (i + 1, List.rev acc)
      | _ ->
          Error
            ( tok_span arr.(i),
              "expected a backtick check-class symbol or `;`" )
  in
  let rec walk i depth =
    if i >= n then Ok !directives
    else
      let t = arr.(i) in
      match t.tok with
      | TLbrace | TLbrack | TLParen -> walk (i + 1) (depth + 1)
      | TRbrace | TRbrack | TRParen -> walk (i + 1) (max 0 (depth - 1))
      | TIdent "unchecked"
        when depth = 0 && i + 1 < n && arr.(i + 1).tok = TColon -> (
          match symbols (i + 2) t [] with
          | Error _ as error -> error
          | Ok (j, found) ->
              directives := !directives @ found;
              walk j depth)
      | _ -> walk (i + 1) depth
  in
  walk 0 0

(** Line-oriented fallback for sources that do not lex (never locked
    programs): it keeps the route refusal working on other routes. The
    keyword tolerates spaces before the colon, as the parser does. *)
let scan_unchecked_lines ~(filename : string) (src : string) :
    (Cabol_common.Check_policy.source_directive list, S.span * string) result =
  let lines = String.split_on_char '\n' src in
  let directives = ref [] in
  let failure = ref None in
  let fail span message = failure := Some (span, message) in
  List.iteri
    (fun idx line ->
      if !failure = None then
        let line_no = idx + 1 in
        let len = String.length line in
        let rec skip i =
          if i < len && (line.[i] = ' ' || line.[i] = '\t' || line.[i] = '\r')
          then skip (i + 1)
          else i
        in
        let start = skip 0 in
        let keyword = "unchecked" in
        let kw_len = String.length keyword in
        let is_keyword =
          start < len && line.[start] <> '/'
          && start + kw_len <= len
          && String.sub line start kw_len = keyword
          && (start + kw_len = len
             || not (is_ident_char line.[start + kw_len]))
        in
        if is_keyword then
          let after_kw = skip (start + kw_len) in
          if after_kw < len && line.[after_kw] = ':' then
            let kw_col = start + 1 in
            let kw_span = point_span ~line:line_no ~col:kw_col in
            let rec symbols j acc =
              let j = skip j in
              if j >= len then
                fail kw_span "expected `;` closing the unchecked line"
              else if line.[j] = ';' then
                if acc = [] then
                  fail kw_span
                    "unchecked takes a backtick symbol vector, as in \
                     unchecked:`ledgerContext`faultGuards`purpose;"
                else
                  let after = skip (j + 1) in
                  if after < len && line.[after] <> '/' then
                    fail
                      (point_span ~line:line_no ~col:(after + 1))
                      "expected the end of the unchecked line after `;`"
                  else directives := !directives @ List.rev acc
              else if line.[j] = '`' then
                let name_at = j + 1 in
                let rec ident k =
                  if k < len && is_ident_char line.[k] then ident (k + 1)
                  else k
                in
                let name_end = ident name_at in
                if name_end = name_at then
                  fail
                    (point_span ~line:line_no ~col:(j + 1))
                    "expected a check-class symbol after the backtick"
                else
                  let name = String.sub line name_at (name_end - name_at) in
                  let span = point_span ~line:line_no ~col:(name_at + 1) in
                  match check_class_of name with
                  | None -> fail span (unknown_check_message name)
                  | Some klass ->
                      symbols name_end
                        (* D4 (lane 36 R3): [kw_col] is the 1-based
                           keyword column used for error spans; the
                           shared directive stores it 0-based. *)
                        ({ Cabol_common.Check_policy.klass;
                           file = filename;
                           line = line_no;
                           column = kw_col - 1 }
                        :: acc)
              else
                fail
                  (point_span ~line:line_no ~col:(j + 1))
                  "expected a backtick check-class symbol or `;`"
            in
            symbols (after_kw + 1) [])
    lines;
  match !failure with
  | Some error -> Error error
  | None -> Ok !directives

let scan_unchecked ~(filename : string) (src : string) :
    (Cabol_common.Check_policy.source_directive list, S.span * string) result =
  match lex src with
  | Ok toks -> scan_unchecked_tokens ~filename toks
  | Error _ -> scan_unchecked_lines ~filename src

(* ------------------------------------------------------------------ *)
(* Route ownership — per-form, comment-aware                           *)
(* ------------------------------------------------------------------ *)

(** [true] when the source uses a locked-surface spelling OUTSIDE comments:
    an [imports:] line start, the PlutusV3.spendingValidator /
    rewardingValidator / mintingValidator / certifyingValidator /
    votingValidator / proposingValidator / validator / anyValidator /
    exportValidator combinator spellings, or a top-level q lambda
    definition ([name:{[…]).
    Canonical (pre-lock) programs carry none of these spellings (verified
    over every canonical example and every test source in this lane), so
    the gate is additive: it never reroutes a program that parsed before. *)
let owns (src : string) : bool =
  let n = String.length src in
  let prefix_matches prefix i =
    let len = String.length prefix in
    i + len <= n && String.sub src i len = prefix
  in
  (* [imports:] is only a locked spelling at a line start (optionally
     indented); the combinators are locked spellings anywhere outside
     comments. *)
  let at_line_head i =
    let rec back j =
      if j < 0 then true
      else
        match src.[j] with
        | ' ' | '\t' -> back (j - 1)
        | '\n' -> true
        | _ -> false
    in
    back (i - 1)
  in
  (* A top-level lambda definition: [name:{[] where [name] is an identifier
     preceded only by whitespace back to the line start. *)
  let lambda_def_at i =
    let name_end = i in
    let rec name_start j =
      if j >= 0 && is_ident_char src.[j] then name_start (j - 1) else j + 1
    in
    let ns = name_start (name_end - 1) in
    ns < name_end
    && is_ident_start src.[ns]
    && at_line_head ns
  in
  let rec scan i =
    if i >= n then false
    else
      let ch = src.[i] in
      if ch = '\n' then scan (i + 1)
      else if ch = ' ' || ch = '\t' || ch = '\r' then scan (i + 1)
      else if ch = '/' then (
        (* slash comment (line start or after whitespace, or //): skip it *)
        let after_ws = i = 0 || (match src.[i - 1] with ' ' | '\t' | '\r' | '\n' -> true | _ -> false) in
        let double = i + 1 < n && src.[i + 1] = '/' in
        if after_ws || double then
          let rec eol j = if j >= n || src.[j] = '\n' then j else eol (j + 1) in
          scan (eol i)
        else scan (i + 1))
  else if (at_line_head i && prefix_matches "imports:" i)
          || prefix_matches "PlutusV3.spendingValidator[" i
          || prefix_matches "PlutusV3.rewardingValidator[" i
          || prefix_matches "PlutusV3.mintingValidator[" i
          || prefix_matches "PlutusV3.certifyingValidator[" i
          || prefix_matches "PlutusV3.votingValidator[" i
          || prefix_matches "PlutusV3.proposingValidator[" i
          || prefix_matches "PlutusV3.validator[" i
          || prefix_matches "PlutusV3.anyValidator[" i
          || prefix_matches "PlutusV3.exportValidator[" i then true
      else if prefix_matches ":{[" i && lambda_def_at i then true
      else scan (i + 1)
  in
  scan 0

