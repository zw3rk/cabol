(** Pretty-printer for CPS AST *)

open Cps_ast
open Format

(** Print a value *)
let pp_value fmt = function
  | VInt n -> fprintf fmt "%d" n
  | VString s -> fprintf fmt "%S" s
  | VBool b -> fprintf fmt "%b" b
  | VUnit -> fprintf fmt "()"
  | VBuiltin b -> fprintf fmt "builtin:%s" b

(** Print a primitive operation *)
let pp_primop fmt = function
  | PAdd -> fprintf fmt "+"
  | PSub -> fprintf fmt "-"
  | PMul -> fprintf fmt "*"
  | PDiv -> fprintf fmt "/"
  | PEq -> fprintf fmt "=="
  | PLt -> fprintf fmt "<"
  | PLte -> fprintf fmt "<="
  | PConcat -> fprintf fmt "concat"
  | PLength -> fprintf fmt "length"
  | PValidateSignature -> fprintf fmt "validateSignature"
  | PValidateTimeAfter -> fprintf fmt "validateTimeAfter"
  | PValidateTimeBefore -> fprintf fmt "validateTimeBefore"
  | PAssertOutputHasValue -> fprintf fmt "assertOutputHasValue"
  | PAssertOutputHasDatum -> fprintf fmt "assertOutputHasDatum"
  | PAssertOutputMatches -> fprintf fmt "assertOutputMatches"
  | PAssertMintedValue -> fprintf fmt "assertMintedValue"
  | PGetDatum -> fprintf fmt "getDatum"
  | PGetRedeemer -> fprintf fmt "getRedeemer"
  | PGetScriptContext -> fprintf fmt "getScriptContext"
  | PGetSignatories -> fprintf fmt "getSignatories"
  | PListContains -> fprintf fmt "listContains"
  | PListLength -> fprintf fmt "listLength"
  | PListNth -> fprintf fmt "listNth"
  | PHeadList -> fprintf fmt "headList"
  | PTailList -> fprintf fmt "tailList"
  | PSha256 -> fprintf fmt "sha2_256"
  | PSha3_256 -> fprintf fmt "sha3_256"
  | PBlake2b_256 -> fprintf fmt "blake2b_256"
  | PVerifyEd25519Signature -> fprintf fmt "verifyEd25519Signature"
  | PAppendByteString -> fprintf fmt "appendByteString"
  | PSliceByteString -> fprintf fmt "sliceByteString"
  | PLengthOfByteString -> fprintf fmt "lengthOfByteString"
  | PEqualsByteString -> fprintf fmt "equalsByteString"
  | PLessThanByteString -> fprintf fmt "lessThanByteString"
  | PUnConstrData -> fprintf fmt "unConstrData"
  | PFstPair -> fprintf fmt "fstPair"
  | PSndPair -> fprintf fmt "sndPair"
  | PNullList -> fprintf fmt "nullList"
  | PUnIData -> fprintf fmt "unIData"
  | PUnBData -> fprintf fmt "unBData"
  | PConstrData -> fprintf fmt "constrData"
  | PListData -> fprintf fmt "listData"
  | PUnListData -> fprintf fmt "unListData"
  | PIData -> fprintf fmt "iData"
  | PBData -> fprintf fmt "bData"
  | PEqualsData -> fprintf fmt "equalsData"
  | PError -> fprintf fmt "error"
  | PTrace -> fprintf fmt "trace"

(** Print a pattern *)
let rec pp_pattern fmt = function
  | PVar x -> fprintf fmt "%s" x
  | PValue v -> pp_value fmt v
  | PRecord fields ->
      fprintf fmt "{@[<hv>";
      pp_print_list
        ~pp_sep:(fun fmt () -> fprintf fmt ",@ ")
        (fun fmt (l, p) -> fprintf fmt "%s:@ %a" l pp_pattern p)
        fmt fields;
      fprintf fmt "@]}"
  | PWildcard -> fprintf fmt "_"

(** Print a term *)
let rec pp_term fmt = function
  | TValue v -> pp_value fmt v
  | TVar x -> fprintf fmt "%s" x
  | TLet (x, e1, e2) ->
      fprintf fmt "@[<v>let %s =@ %a in@ %a@]" x pp_term e1 pp_term e2
  | TLetCont (k, params, e1, e2) ->
      fprintf fmt "@[<v>letcont %s(%a) =@ %a in@ %a@]" k
        (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt ", ") pp_print_string)
        params pp_term e1 pp_term e2
  | TApp (f, args) ->
      fprintf fmt "@[<hv>(%a@ %a)@]" pp_term f
        (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt "@ ") pp_term)
        args
  | TContApp (k, args) ->
      fprintf fmt "@[<hv>jump %s(%a)@]" k
        (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt ",@ ") pp_term)
        args
  | TPrimApp (op, args, k) ->
      fprintf fmt "@[<hv>%a(%a) -> %s@]" pp_primop op
        (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt ",@ ") pp_term)
        args k
  | TIf (test, t, f) ->
      fprintf fmt "@[<v>if %a then@ %a@ else@ %a@]" pp_term test pp_term t
        pp_term f
  | TRecord fields ->
      fprintf fmt "{@[<hv>";
      pp_print_list
        ~pp_sep:(fun fmt () -> fprintf fmt ",@ ")
        (fun fmt (l, t) -> fprintf fmt "%s =@ %a" l pp_term t)
        fmt fields;
      fprintf fmt "@]}"
  | TSelect (e, l) -> fprintf fmt "%a.%s" pp_term e l
  | TCase (e, cases, default) ->
      fprintf fmt "@[<v>case %a of" pp_term e;
      List.iter
        (fun (p, t) -> fprintf fmt "@ | %a ->@ %a" pp_pattern p pp_term t)
        cases;
      Option.iter (fun t -> fprintf fmt "@ | _ ->@ %a" pp_term t) default;
      fprintf fmt "@]"
  | THalt e -> fprintf fmt "halt(%a)" pp_term e
  | TError msg -> fprintf fmt "error(%S)" msg

(** Print a program *)
let pp_program fmt prog =
  fprintf fmt "@[<v>CPS Contract: %s@," prog.name;
  fprintf fmt "Parameters: %a@,"
    (pp_print_list ~pp_sep:(fun fmt () -> fprintf fmt ", ") pp_print_string)
    prog.params;
  fprintf fmt "Body:@,%a@]" pp_term prog.body

(** Convert to string *)
let term_to_string t = asprintf "%a" pp_term t

let program_to_string p = asprintf "%a" pp_program p
