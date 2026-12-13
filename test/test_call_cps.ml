open OUnit2
open Cabol_parser
open Cabol_cps

let rec contains_primop primop = function
  | Cps_ast.TLocated (_, term) -> contains_primop primop term
  | Cps_ast.TPrimApp (op, args, _) ->
      op = primop || List.exists (contains_primop primop) args
  | Cps_ast.TLet (_, e1, e2) ->
      contains_primop primop e1 || contains_primop primop e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      contains_primop primop e1 || contains_primop primop e2
  | Cps_ast.TIf (c, t, f) ->
      contains_primop primop c || contains_primop primop t
      || contains_primop primop f
  | Cps_ast.TApp (fn, args) ->
      contains_primop primop fn || List.exists (contains_primop primop) args
  | Cps_ast.TContApp (_, args) ->
      List.exists (contains_primop primop) args
  | Cps_ast.TSelect (term, _) -> contains_primop primop term
  | Cps_ast.THalt term -> contains_primop primop term
  | Cps_ast.TConstr (_, fields) -> List.exists (contains_primop primop) fields
  | Cps_ast.TCase (scrutinee, branches) ->
      contains_primop primop scrutinee || List.exists (contains_primop primop) branches
  | _ -> false

let rec count_primop primop = function
  | Cps_ast.TLocated (_, term) -> count_primop primop term
  | Cps_ast.TPrimApp (op, args, _) ->
      (if op = primop then 1 else 0)
      + List.fold_left
          (fun acc arg -> acc + count_primop primop arg)
          0 args
  | Cps_ast.TLet (_, e1, e2) ->
      count_primop primop e1 + count_primop primop e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      count_primop primop e1 + count_primop primop e2
  | Cps_ast.TIf (c, t, f) ->
      count_primop primop c + count_primop primop t + count_primop primop f
  | Cps_ast.TApp (fn, args) ->
      count_primop primop fn
      + List.fold_left
          (fun acc arg -> acc + count_primop primop arg)
          0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun acc arg -> acc + count_primop primop arg)
        0 args
  | Cps_ast.TSelect (term, _) -> count_primop primop term
  | Cps_ast.THalt term -> count_primop primop term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + count_primop primop arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      count_primop primop scrutinee
      + List.fold_left (fun acc arg -> acc + count_primop primop arg) 0 branches
  | _ -> 0

(* Every V3 program carries a preamble that validates the script purpose and
   the outer ScriptContext shapes (bd59814, "fix(cps): guard V3 purpose and
   outer shapes"). That preamble emits primops of its own, so a whole-body
   count is the user program's lowering plus a fixed overhead.

   The tests below are about what the *user program* lowers to, so subtract
   the preamble's contribution instead of folding it into each expected
   number. Folding it in would cost the constants their meaning -- "the user
   code does N null checks" would become "N null checks plus whatever the
   preamble happens to do" -- and the next preamble change would break every
   count at once with nothing to say why.

   The baseline is measured, not hard-coded, so it tracks the preamble. It is
   also pinned by [test_v3_preamble_primop_baseline] below, so a preamble
   change shows up as one explicit failure there rather than being silently
   absorbed here. *)
let v3_preamble_baseline_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. v3-preamble-baseline.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        ACCEPT.

END CONTRACT v3-preamble-baseline.
|}

let v3_preamble_primop_count primop =
  match
    Parse.parse_string ~filename:"v3_preamble_baseline.cabol"
      v3_preamble_baseline_source
  with
  | Ok prog -> count_primop primop (Cir_fixture.lower prog).body
  | Error err ->
      failwith
        ("v3 preamble baseline failed to parse: " ^ Parse.format_error err)

(** [count_primop] minus the fixed contribution of the V3 preamble. *)
(* Lane 95: the untagged spending preamble takes one of two Maybe paths.
   The baseline above measures the datum-ignoring dispatch, so a reader
   program (historical Just requirement: one fewer tag compare, one
   fewer arity proof) gets the dispatch delta added back; every other
   primop costs the same on both paths. The path is detected by the
   dispatch's Nothing-arity error text, which only it emits. *)
let rec takes_nonreader_maybe_path = function
  | Cps_ast.TLocated (_, term) -> takes_nonreader_maybe_path term
  | Cps_ast.TError msg -> msg = "S-02A: invalid Spending Nothing arity"
  | Cps_ast.TPrimApp (_, args, _) ->
      List.exists takes_nonreader_maybe_path args
  | Cps_ast.TLet (_, e1, e2) ->
      takes_nonreader_maybe_path e1 || takes_nonreader_maybe_path e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      takes_nonreader_maybe_path e1 || takes_nonreader_maybe_path e2
  | Cps_ast.TIf (c, t, f) ->
      takes_nonreader_maybe_path c || takes_nonreader_maybe_path t
      || takes_nonreader_maybe_path f
  | Cps_ast.TApp (fn, args) ->
      takes_nonreader_maybe_path fn
      || List.exists takes_nonreader_maybe_path args
  | Cps_ast.TContApp (_, args) -> List.exists takes_nonreader_maybe_path args
  | Cps_ast.TSelect (term, _) -> takes_nonreader_maybe_path term
  | Cps_ast.THalt term -> takes_nonreader_maybe_path term
  | Cps_ast.TConstr (_, fields) -> List.exists takes_nonreader_maybe_path fields
  | Cps_ast.TCase (scrutinee, branches) ->
      takes_nonreader_maybe_path scrutinee || List.exists takes_nonreader_maybe_path branches
  | _ -> false

(* Lane 95 r2 N2: the list-case-first dispatch compares the tag in
   each arm (two PEq nodes in both trees) and proves the Just tail
   with one null test, so the ignorer tree carries the same two null
   tests as the reader's explicit arity walk (fields-empty plus
   tail-empty vs the walk's two position tests): no PNullList delta
   to add back for readers. *)
let maybe_dispatch_extra = function
  | Cps_ast.PEq -> 1
  | _ -> 0

let count_user_primop primop body =
  count_primop primop body - v3_preamble_primop_count primop
  + (if takes_nonreader_maybe_path body then 0
     else maybe_dispatch_extra primop)

let rec count_builtin name = function
  | Cps_ast.TLocated (_, term) -> count_builtin name term
  | Cps_ast.TValue (Cps_ast.VBuiltin builtin) ->
      if builtin = name then 1 else 0
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc arg -> acc + count_builtin name arg)
        0 args
  | Cps_ast.TLet (_, e1, e2) ->
      count_builtin name e1 + count_builtin name e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      count_builtin name e1 + count_builtin name e2
  | Cps_ast.TIf (c, t, f) ->
      count_builtin name c + count_builtin name t + count_builtin name f
  | Cps_ast.TApp (fn, args) ->
      count_builtin name fn
      + List.fold_left
          (fun acc arg -> acc + count_builtin name arg)
          0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun acc arg -> acc + count_builtin name arg)
        0 args
  | Cps_ast.TSelect (term, _) -> count_builtin name term
  | Cps_ast.THalt term -> count_builtin name term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + count_builtin name arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      count_builtin name scrutinee
      + List.fold_left (fun acc arg -> acc + count_builtin name arg) 0 branches
  | _ -> 0

let rec count_if_with_literal_bool_condition expected = function
  | Cps_ast.TLocated (_, term) ->
      count_if_with_literal_bool_condition expected term
  | Cps_ast.TIf (cond, then_term, else_term) ->
      let here =
        match cond with
        | Cps_ast.TValue (Cps_ast.VBool value) when value = expected -> 1
        | _ -> 0
      in
      here
      + count_if_with_literal_bool_condition expected cond
      + count_if_with_literal_bool_condition expected then_term
      + count_if_with_literal_bool_condition expected else_term
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc arg -> acc + count_if_with_literal_bool_condition expected arg)
        0 args
  | Cps_ast.TLet (_, e1, e2) ->
      count_if_with_literal_bool_condition expected e1
      + count_if_with_literal_bool_condition expected e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      count_if_with_literal_bool_condition expected e1
      + count_if_with_literal_bool_condition expected e2
  | Cps_ast.TApp (fn, args) ->
      count_if_with_literal_bool_condition expected fn
      + List.fold_left
          (fun acc arg -> acc + count_if_with_literal_bool_condition expected arg)
          0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun acc arg -> acc + count_if_with_literal_bool_condition expected arg)
        0 args
  | Cps_ast.TSelect (term, _) ->
      count_if_with_literal_bool_condition expected term
  | Cps_ast.THalt term -> count_if_with_literal_bool_condition expected term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + count_if_with_literal_bool_condition expected arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      count_if_with_literal_bool_condition expected scrutinee
      + List.fold_left (fun acc arg -> acc + count_if_with_literal_bool_condition expected arg) 0 branches
  | _ -> 0

let rec contains_if_then_error message = function
  | Cps_ast.TLocated (_, term) -> contains_if_then_error message term
  | Cps_ast.TIf (cond, then_term, else_term) ->
      (match then_term with
       | Cps_ast.TError msg when msg = message -> true
       | _ -> false)
      || contains_if_then_error message cond
      || contains_if_then_error message then_term
      || contains_if_then_error message else_term
  | Cps_ast.TPrimApp (_, args, _) ->
      List.exists (contains_if_then_error message) args
  | Cps_ast.TLet (_, e1, e2) ->
      contains_if_then_error message e1
      || contains_if_then_error message e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      contains_if_then_error message e1
      || contains_if_then_error message e2
  | Cps_ast.TApp (fn, args) ->
      contains_if_then_error message fn
      || List.exists (contains_if_then_error message) args
  | Cps_ast.TContApp (_, args) ->
      List.exists (contains_if_then_error message) args
  | Cps_ast.TSelect (term, _) -> contains_if_then_error message term
  | Cps_ast.THalt term -> contains_if_then_error message term
  | Cps_ast.TConstr (_, fields) -> List.exists (contains_if_then_error message) fields
  | Cps_ast.TCase (scrutinee, branches) ->
      contains_if_then_error message scrutinee || List.exists (contains_if_then_error message) branches
  | _ -> false

let rec count_let_binding name = function
  | Cps_ast.TLocated (_, term) -> count_let_binding name term
  | Cps_ast.TLet (bound, e1, e2) ->
      (if bound = name then 1 else 0)
      + count_let_binding name e1
      + count_let_binding name e2
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc arg -> acc + count_let_binding name arg)
        0 args
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      count_let_binding name e1 + count_let_binding name e2
  | Cps_ast.TIf (c, t, f) ->
      count_let_binding name c + count_let_binding name t
      + count_let_binding name f
  | Cps_ast.TApp (fn, args) ->
      count_let_binding name fn
      + List.fold_left
          (fun acc arg -> acc + count_let_binding name arg)
          0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun acc arg -> acc + count_let_binding name arg)
        0 args
  | Cps_ast.TSelect (term, _) -> count_let_binding name term
  | Cps_ast.THalt term -> count_let_binding name term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + count_let_binding name arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      count_let_binding name scrutinee
      + List.fold_left (fun acc arg -> acc + count_let_binding name arg) 0 branches
  | _ -> 0

let has_prefix prefix value =
  let prefix_len = String.length prefix in
  String.length value >= prefix_len
  && String.sub value 0 prefix_len = prefix

let rec count_let_binding_prefix prefix = function
  | Cps_ast.TLocated (_, term) -> count_let_binding_prefix prefix term
  | Cps_ast.TLet (bound, e1, e2) ->
      (if has_prefix prefix bound then 1 else 0)
      + count_let_binding_prefix prefix e1
      + count_let_binding_prefix prefix e2
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc arg -> acc + count_let_binding_prefix prefix arg)
        0 args
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      count_let_binding_prefix prefix e1
      + count_let_binding_prefix prefix e2
  | Cps_ast.TIf (c, t, f) ->
      count_let_binding_prefix prefix c
      + count_let_binding_prefix prefix t
      + count_let_binding_prefix prefix f
  | Cps_ast.TApp (fn, args) ->
      count_let_binding_prefix prefix fn
      + List.fold_left
          (fun acc arg -> acc + count_let_binding_prefix prefix arg)
          0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun acc arg -> acc + count_let_binding_prefix prefix arg)
        0 args
  | Cps_ast.TSelect (term, _) -> count_let_binding_prefix prefix term
  | Cps_ast.THalt term -> count_let_binding_prefix prefix term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + count_let_binding_prefix prefix arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      count_let_binding_prefix prefix scrutinee
      + List.fold_left (fun acc arg -> acc + count_let_binding_prefix prefix arg) 0 branches
  | _ -> 0

let rec count_var_ref name = function
  | Cps_ast.TLocated (_, term) -> count_var_ref name term
  | Cps_ast.TVar var -> if var = name then 1 else 0
  | Cps_ast.TLet (_, e1, e2) ->
      count_var_ref name e1 + count_var_ref name e2
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc arg -> acc + count_var_ref name arg)
        0 args
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      count_var_ref name e1 + count_var_ref name e2
  | Cps_ast.TIf (c, t, f) ->
      count_var_ref name c + count_var_ref name t
      + count_var_ref name f
  | Cps_ast.TApp (fn, args) ->
      count_var_ref name fn
      + List.fold_left
          (fun acc arg -> acc + count_var_ref name arg)
          0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun acc arg -> acc + count_var_ref name arg)
        0 args
  | Cps_ast.TSelect (term, _) -> count_var_ref name term
  | Cps_ast.THalt term -> count_var_ref name term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + count_var_ref name arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      count_var_ref name scrutinee
      + List.fold_left (fun acc arg -> acc + count_var_ref name arg) 0 branches
  | _ -> 0

let rec count_app_callee_prefix prefix = function
  | Cps_ast.TLocated (_, term) -> count_app_callee_prefix prefix term
  | Cps_ast.TApp (Cps_ast.TVar callee, args) ->
      (if has_prefix prefix callee then 1 else 0)
      + List.fold_left
          (fun acc arg -> acc + count_app_callee_prefix prefix arg)
          0 args
  | Cps_ast.TApp (fn, args) ->
      count_app_callee_prefix prefix fn
      + List.fold_left
          (fun acc arg -> acc + count_app_callee_prefix prefix arg)
          0 args
  | Cps_ast.TLet (_, e1, e2) ->
      count_app_callee_prefix prefix e1
      + count_app_callee_prefix prefix e2
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc arg -> acc + count_app_callee_prefix prefix arg)
        0 args
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      count_app_callee_prefix prefix e1
      + count_app_callee_prefix prefix e2
  | Cps_ast.TIf (c, t, f) ->
      count_app_callee_prefix prefix c
      + count_app_callee_prefix prefix t
      + count_app_callee_prefix prefix f
  | Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun acc arg -> acc + count_app_callee_prefix prefix arg)
        0 args
  | Cps_ast.TSelect (term, _) -> count_app_callee_prefix prefix term
  | Cps_ast.THalt term -> count_app_callee_prefix prefix term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + count_app_callee_prefix prefix arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      count_app_callee_prefix prefix scrutinee
      + List.fold_left (fun acc arg -> acc + count_app_callee_prefix prefix arg) 0 branches
  | _ -> 0

let rec count_letcont_prefix prefix = function
  | Cps_ast.TLocated (_, term) -> count_letcont_prefix prefix term
  | Cps_ast.TLetCont (cont, _, e1, e2) ->
      (if has_prefix prefix cont then 1 else 0)
      + count_letcont_prefix prefix e1
      + count_letcont_prefix prefix e2
  | Cps_ast.TLet (_, e1, e2) ->
      count_letcont_prefix prefix e1 + count_letcont_prefix prefix e2
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc arg -> acc + count_letcont_prefix prefix arg)
        0 args
  | Cps_ast.TIf (c, t, f) ->
      count_letcont_prefix prefix c + count_letcont_prefix prefix t
      + count_letcont_prefix prefix f
  | Cps_ast.TApp (fn, args) ->
      count_letcont_prefix prefix fn
      + List.fold_left
          (fun acc arg -> acc + count_letcont_prefix prefix arg)
          0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun acc arg -> acc + count_letcont_prefix prefix arg)
        0 args
  | Cps_ast.TSelect (term, _) -> count_letcont_prefix prefix term
  | Cps_ast.THalt term -> count_letcont_prefix prefix term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + count_letcont_prefix prefix arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      count_letcont_prefix prefix scrutinee
      + List.fold_left (fun acc arg -> acc + count_letcont_prefix prefix arg) 0 branches
  | _ -> 0

let rec count_letcont_param_prefix prefix = function
  | Cps_ast.TLocated (_, term) -> count_letcont_param_prefix prefix term
  | Cps_ast.TLetCont (_, params, e1, e2) ->
      List.fold_left
        (fun acc param -> if has_prefix prefix param then acc + 1 else acc)
        0 params
      + count_letcont_param_prefix prefix e1
      + count_letcont_param_prefix prefix e2
  | Cps_ast.TLet (_, e1, e2) ->
      count_letcont_param_prefix prefix e1
      + count_letcont_param_prefix prefix e2
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc arg -> acc + count_letcont_param_prefix prefix arg)
        0 args
  | Cps_ast.TIf (c, t, f) ->
      count_letcont_param_prefix prefix c
      + count_letcont_param_prefix prefix t
      + count_letcont_param_prefix prefix f
  | Cps_ast.TApp (fn, args) ->
      count_letcont_param_prefix prefix fn
      + List.fold_left
          (fun acc arg -> acc + count_letcont_param_prefix prefix arg)
          0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun acc arg -> acc + count_letcont_param_prefix prefix arg)
        0 args
  | Cps_ast.TSelect (term, _) -> count_letcont_param_prefix prefix term
  | Cps_ast.THalt term -> count_letcont_param_prefix prefix term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + count_letcont_param_prefix prefix arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      count_letcont_param_prefix prefix scrutinee
      + List.fold_left (fun acc arg -> acc + count_letcont_param_prefix prefix arg) 0 branches
  | _ -> 0

let string_of_int_list xs =
  "[" ^ String.concat "; " (List.map string_of_int xs) ^ "]"

let string_of_int_list_option = function
  | None -> "None"
  | Some xs -> "Some " ^ string_of_int_list xs

let rec contains_pbdata_wrapping_select = function
  | Cps_ast.TLocated (_, term) -> contains_pbdata_wrapping_select term
  | Cps_ast.TPrimApp (Cps_ast.PBData, [ Cps_ast.TSelect _ ], _) -> true
  | Cps_ast.TPrimApp (_, args, _) ->
      List.exists contains_pbdata_wrapping_select args
  | Cps_ast.TLet (_, e1, e2) ->
      contains_pbdata_wrapping_select e1
      || contains_pbdata_wrapping_select e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      contains_pbdata_wrapping_select e1
      || contains_pbdata_wrapping_select e2
  | Cps_ast.TIf (c, t, f) ->
      contains_pbdata_wrapping_select c
      || contains_pbdata_wrapping_select t
      || contains_pbdata_wrapping_select f
  | Cps_ast.TApp (fn, args) ->
      contains_pbdata_wrapping_select fn
      || List.exists contains_pbdata_wrapping_select args
  | Cps_ast.TContApp (_, args) ->
      List.exists contains_pbdata_wrapping_select args
  | Cps_ast.TSelect (term, _) -> contains_pbdata_wrapping_select term
  | Cps_ast.THalt term -> contains_pbdata_wrapping_select term
  | Cps_ast.TConstr (_, fields) -> List.exists contains_pbdata_wrapping_select fields
  | Cps_ast.TCase (scrutinee, branches) ->
      contains_pbdata_wrapping_select scrutinee || List.exists contains_pbdata_wrapping_select branches
  | _ -> false

let rec contains_pbdata_wrapping_literal = function
  | Cps_ast.TLocated (_, term) -> contains_pbdata_wrapping_literal term
  | Cps_ast.TPrimApp
      ( Cps_ast.PBData,
        [ operand ],
        _ )
    when (let rec is_literal = function
            | Cps_ast.TLocated (_, term) -> is_literal term
            | Cps_ast.TValue (Cps_ast.VByteString _) -> true
            | _ -> false
          in
          is_literal operand) ->
      true
  | Cps_ast.TPrimApp (_, args, _) ->
      List.exists contains_pbdata_wrapping_literal args
  | Cps_ast.TLet (_, e1, e2) ->
      contains_pbdata_wrapping_literal e1
      || contains_pbdata_wrapping_literal e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      contains_pbdata_wrapping_literal e1
      || contains_pbdata_wrapping_literal e2
  | Cps_ast.TIf (c, t, f) ->
      contains_pbdata_wrapping_literal c
      || contains_pbdata_wrapping_literal t
      || contains_pbdata_wrapping_literal f
  | Cps_ast.TApp (fn, args) ->
      contains_pbdata_wrapping_literal fn
      || List.exists contains_pbdata_wrapping_literal args
  | Cps_ast.TContApp (_, args) ->
      List.exists contains_pbdata_wrapping_literal args
  | Cps_ast.TSelect (term, _) -> contains_pbdata_wrapping_literal term
  | Cps_ast.THalt term -> contains_pbdata_wrapping_literal term
  | Cps_ast.TConstr (_, fields) -> List.exists contains_pbdata_wrapping_literal fields
  | Cps_ast.TCase (scrutinee, branches) ->
      contains_pbdata_wrapping_literal scrutinee || List.exists contains_pbdata_wrapping_literal branches
  | _ -> false

let test_call_sha256_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-sha256.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 INPUT-DATA PIC X(32).
01 HASH-RESULT PIC X(64).

PROCEDURE DIVISION.
    MAIN.
        MOVE "test data                       " TO INPUT-DATA.
        CALL "sha256" USING INPUT-DATA RETURNING HASH-RESULT.
        GO-BACK.

END CONTRACT test-sha256.
|} in
  match Parse.parse_string ~filename:"test_sha256.cabol" code with
  | Ok prog ->
      (* Transform to CPS *)
      let cps = Cir_fixture.lower prog in
      
      (* Check that sha256 primitive is used *)
      let rec contains_sha256 = function
        | Cps_ast.TLocated (_, term) -> contains_sha256 term
        | Cps_ast.TPrimApp (Cps_ast.PSha256, _, _) -> true
        | Cps_ast.TLet (_, e1, e2) -> contains_sha256 e1 || contains_sha256 e2
        | Cps_ast.TLetCont (_, _, e1, e2) -> contains_sha256 e1 || contains_sha256 e2
        | Cps_ast.TIf (_, t, f) -> contains_sha256 t || contains_sha256 f
        | Cps_ast.TConstr (_, fields) -> List.exists contains_sha256 fields
        | Cps_ast.TCase (scrutinee, branches) ->
            contains_sha256 scrutinee || List.exists contains_sha256 branches
        | _ -> false
      in
      let located term = Cps_ast.TLocated (prog.environment.loc, term) in
      List.iter
        (fun wrap ->
          assert_bool "contains_sha256: expected node"
            (contains_sha256 (wrap (Cps_ast.TPrimApp (Cps_ast.PSha256, [], "k"))));
          assert_bool "contains_sha256: reject different node"
            (not (contains_sha256 (wrap (Cps_ast.TPrimApp (Cps_ast.PBlake2b_256, [], "k"))))))
        [ (fun term -> term); located; (fun term -> located (located term)) ];
      assert_bool "compiled CPS retains its source location"
        (match cps.body with
         | Cps_ast.TLocated (loc, _) -> loc.filename = "test_sha256.cabol"
         | _ -> false);
      assert_bool "CPS should contain SHA256 primitive" (contains_sha256 cps.body)
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_blake2b_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-blake2b.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 INPUT-DATA PIC X(32).
01 HASH-RESULT PIC X(64).

PROCEDURE DIVISION.
    MAIN.
        CALL "blake2b_256" USING INPUT-DATA RETURNING HASH-RESULT.
        GO-BACK.

END CONTRACT test-blake2b.
|} in
  match Parse.parse_string ~filename:"test_blake2b.cabol" code with
  | Ok prog ->
      (* Transform to CPS *)
      let cps = Cir_fixture.lower prog in
      
      (* Check that blake2b primitive is used *)
      let rec contains_blake2b = function
        | Cps_ast.TLocated (_, term) -> contains_blake2b term
        | Cps_ast.TPrimApp (Cps_ast.PBlake2b_256, _, _) -> true
        | Cps_ast.TLet (_, e1, e2) -> contains_blake2b e1 || contains_blake2b e2
        | Cps_ast.TLetCont (_, _, e1, e2) -> contains_blake2b e1 || contains_blake2b e2
        | Cps_ast.TIf (_, t, f) -> contains_blake2b t || contains_blake2b f
        | Cps_ast.TConstr (_, fields) -> List.exists contains_blake2b fields
        | Cps_ast.TCase (scrutinee, branches) ->
            contains_blake2b scrutinee || List.exists contains_blake2b branches
        | _ -> false
      in
      let located term = Cps_ast.TLocated (prog.environment.loc, term) in
      List.iter
        (fun wrap ->
          assert_bool "contains_blake2b: expected node"
            (contains_blake2b (wrap (Cps_ast.TPrimApp (Cps_ast.PBlake2b_256, [], "k"))));
          assert_bool "contains_blake2b: reject different node"
            (not (contains_blake2b (wrap (Cps_ast.TPrimApp (Cps_ast.PSha256, [], "k"))))))
        [ (fun term -> term); located; (fun term -> located (located term)) ];
      assert_bool "compiled CPS retains its source location"
        (match cps.body with
         | Cps_ast.TLocated (loc, _) -> loc.filename = "test_blake2b.cabol"
         | _ -> false);
      assert_bool "CPS should contain Blake2b primitive" (contains_blake2b cps.body)
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_get_time_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-time.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 CURRENT-TIME PIC 9(10).

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SCRIPT-TRANSACTION.
   10 SCR-CURRENT-TIME PIC 9(10).
05 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "get-current-time" RETURNING CURRENT-TIME.
        GO-BACK.

END CONTRACT test-time.
|} in
  match Parse.parse_string ~filename:"test_time.cabol" code with
  | Ok prog ->
      (* Transform to CPS *)
      let cps = Cir_fixture.lower prog in
      
      (* Check that TSelect is used to access SCR-CURRENT-TIME *)
      let rec contains_time_select = function
        | Cps_ast.TLocated (_, term) -> contains_time_select term
        | Cps_ast.TSelect (_, "SCR-CURRENT-TIME") -> true
        | Cps_ast.TLet (_, e1, e2) -> contains_time_select e1 || contains_time_select e2
        | Cps_ast.TLetCont (_, _, e1, e2) -> contains_time_select e1 || contains_time_select e2
        | Cps_ast.TIf (_, t, f) -> contains_time_select t || contains_time_select f
        | Cps_ast.TConstr (_, fields) -> List.exists contains_time_select fields
        | Cps_ast.TCase (scrutinee, branches) ->
            contains_time_select scrutinee || List.exists contains_time_select branches
        | _ -> false
      in
      let located term = Cps_ast.TLocated (prog.environment.loc, term) in
      List.iter
        (fun wrap ->
          assert_bool "contains_time_select: expected node"
            (contains_time_select (wrap (Cps_ast.TSelect (Cps_ast.TVar "ctx", "SCR-CURRENT-TIME"))));
          assert_bool "contains_time_select: reject different node"
            (not (contains_time_select (wrap (Cps_ast.TSelect (Cps_ast.TVar "ctx", "OTHER-FIELD"))))))
        [ (fun term -> term); located; (fun term -> located (located term)) ];
      assert_bool "compiled CPS retains its source location"
        (match cps.body with
         | Cps_ast.TLocated (loc, _) -> loc.filename = "test_time.cabol"
         | _ -> false);
      assert_bool "CPS should contain field selection for current time" (contains_time_select cps.body)
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_unknown_function _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unknown.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.

PROCEDURE DIVISION.
    MAIN.
        CALL "unknown-function".
        GO-BACK.

END CONTRACT test-unknown.
|} in
  match Parse.parse_string ~filename:"test_unknown.cabol" code with
  | Ok prog ->
      (* L13: unknown static CALL now refuses at transform time with a
         located diagnostic instead of lowering to a runtime TError
         artifact (DEBT-RC-CABOL-BUILTIN-ARGS: every transform-running
         subcommand reports the same located diagnostic). The old pin
         expected the unlocated InvalidCallUsage; the refusal contract
         now carries the CALL statement's file/line/column. *)
      (match
         (try
            ignore (Cir_fixture.lower prog);
            None
          with Cabol_cps.Transform_error.Error err -> Some err)
       with
      | None -> assert_failure "expected the unknown CALL to raise"
      | Some (Cabol_cps.Transform_error.Located (Some loc, message)) ->
          assert_equal ~msg:"diagnostic names the source file"
            "test_unknown.cabol" loc.filename;
          assert_equal ~msg:"diagnostic names the CALL line" 14
            loc.line_start;
          assert_equal ~msg:"diagnostic names the unknown call"
            "Invalid CALL usage: Unknown function: unknown-function" message
      | Some err ->
          assert_failure
            ("expected a located diagnostic, got: "
            ^ Cabol_cps.Transform_error.to_string err))

  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_assert_because_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-assert-because.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        ASSERT OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT
           BECAUSE "pool continuation missing".
        ACCEPT.

END CONTRACT test-assert-because.
|} in
  match Parse.parse_string ~filename:"test_assert_because.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let rec contains_reason = function
        | Cps_ast.TLocated (_, term) -> contains_reason term
        | Cps_ast.TError msg -> msg = "pool continuation missing"
        | Cps_ast.TLet (_, e1, e2) -> contains_reason e1 || contains_reason e2
        | Cps_ast.TLetCont (_, _, e1, e2) ->
            contains_reason e1 || contains_reason e2
        | Cps_ast.TIf (_, t, f) -> contains_reason t || contains_reason f
        | Cps_ast.TApp (fn, args) ->
            contains_reason fn || List.exists contains_reason args
        | Cps_ast.TPrimApp (_, args, _) -> List.exists contains_reason args
        | Cps_ast.TContApp (_, args) -> List.exists contains_reason args
        | Cps_ast.TSelect (term, _) -> contains_reason term
        | Cps_ast.THalt term -> contains_reason term
        | Cps_ast.TConstr (_, fields) -> List.exists contains_reason fields
        | Cps_ast.TCase (scrutinee, branches) ->
            contains_reason scrutinee || List.exists contains_reason branches
        | _ -> false
      in
      let located term = Cps_ast.TLocated (prog.environment.loc, term) in
      List.iter
        (fun wrap ->
          assert_bool "contains_reason: expected node"
            (contains_reason (wrap (Cps_ast.TError "pool continuation missing")));
          assert_bool "contains_reason: reject different node"
            (not (contains_reason (wrap (Cps_ast.TError "other reason")))))
        [ (fun term -> term); located; (fun term -> located (located term)) ];
      assert_bool "compiled CPS retains its source location"
        (match cps.body with
         | Cps_ast.TLocated (loc, _) -> loc.filename = "test_assert_because.cabol"
         | _ -> false);
      assert_bool
        "ASSERT ... BECAUSE should lower custom failure reason"
        (contains_reason cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_serialise_data_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-serialise-data.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 42.
77 WS-MESSAGE PIC X(64).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 AMOUNT PIC S9(18) USAGE LOVELACE.

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION SERIALISE-DATA(AMOUNT) TO WS-MESSAGE.
        ACCEPT.

END CONTRACT test-serialise-data.
|} in
  match Parse.parse_string ~filename:"test_serialise_data.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let rec contains_serialise_data = function
        | Cps_ast.TLocated (_, term) -> contains_serialise_data term
        | Cps_ast.TPrimApp (Cps_ast.PSerialiseData, _, _) -> true
        | Cps_ast.TLet (_, e1, e2) ->
            contains_serialise_data e1 || contains_serialise_data e2
        | Cps_ast.TLetCont (_, _, e1, e2) ->
            contains_serialise_data e1 || contains_serialise_data e2
        | Cps_ast.TIf (_, t, f) ->
            contains_serialise_data t || contains_serialise_data f
        | Cps_ast.TApp (fn, args) ->
            contains_serialise_data fn || List.exists contains_serialise_data args
        | Cps_ast.TPrimApp (_, args, _) ->
            List.exists contains_serialise_data args
        | Cps_ast.TContApp (_, args) ->
            List.exists contains_serialise_data args
        | Cps_ast.TSelect (term, _) -> contains_serialise_data term
        | Cps_ast.THalt term -> contains_serialise_data term
        | Cps_ast.TConstr (_, fields) -> List.exists contains_serialise_data fields
        | Cps_ast.TCase (scrutinee, branches) ->
            contains_serialise_data scrutinee || List.exists contains_serialise_data branches
        | _ -> false
      in
      let located term = Cps_ast.TLocated (prog.environment.loc, term) in
      List.iter
        (fun wrap ->
          assert_bool "contains_serialise_data: expected node"
            (contains_serialise_data (wrap (Cps_ast.TPrimApp (Cps_ast.PSerialiseData, [], "k"))));
          assert_bool "contains_serialise_data: reject different node"
            (not (contains_serialise_data (wrap (Cps_ast.TPrimApp (Cps_ast.PBData, [], "k"))))))
        [ (fun term -> term); located; (fun term -> located (located term)) ];
      assert_bool "compiled CPS retains its source location"
        (match cps.body with
         | Cps_ast.TLocated (loc, _) -> loc.filename = "test_serialise_data.cabol"
         | _ -> false);
      assert_bool
        "FUNCTION SERIALISE-DATA should lower to serialiseData"
        (contains_serialise_data cps.body)
	  | Error err ->
	      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_index_bytestring_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-index-bytestring.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT PIC X(8).
77 WS-BYTE PIC 9(3) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE "abcd    " TO WS-INPUT.
        COMPUTE WS-BYTE = FUNCTION INDEX-BYTES(WS-INPUT, 0).
        ACCEPT.

END CONTRACT test-index-bytestring.
|} in
  match Parse.parse_string ~filename:"test_index_bytestring.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let rec contains_index_bytestring = function
        | Cps_ast.TLocated (_, term) -> contains_index_bytestring term
        | Cps_ast.TPrimApp (Cps_ast.PIndexByteString, _, _) -> true
        | Cps_ast.TLet (_, e1, e2) ->
            contains_index_bytestring e1 || contains_index_bytestring e2
        | Cps_ast.TLetCont (_, _, e1, e2) ->
            contains_index_bytestring e1 || contains_index_bytestring e2
        | Cps_ast.TIf (_, t, f) ->
            contains_index_bytestring t || contains_index_bytestring f
        | Cps_ast.TApp (fn, args) ->
            contains_index_bytestring fn || List.exists contains_index_bytestring args
        | Cps_ast.TPrimApp (_, args, _) ->
            List.exists contains_index_bytestring args
        | Cps_ast.TContApp (_, args) ->
            List.exists contains_index_bytestring args
        | Cps_ast.TSelect (term, _) -> contains_index_bytestring term
        | Cps_ast.THalt term -> contains_index_bytestring term
        | Cps_ast.TConstr (_, fields) -> List.exists contains_index_bytestring fields
        | Cps_ast.TCase (scrutinee, branches) ->
            contains_index_bytestring scrutinee || List.exists contains_index_bytestring branches
        | _ -> false
      in
      let located term = Cps_ast.TLocated (prog.environment.loc, term) in
      List.iter
        (fun wrap ->
          assert_bool "contains_index_bytestring: expected node"
            (contains_index_bytestring (wrap (Cps_ast.TPrimApp (Cps_ast.PIndexByteString, [], "k"))));
          assert_bool "contains_index_bytestring: reject different node"
            (not (contains_index_bytestring (wrap (Cps_ast.TPrimApp (Cps_ast.PLengthOfByteString, [], "k"))))))
        [ (fun term -> term); located; (fun term -> located (located term)) ];
      assert_bool "compiled CPS retains its source location"
        (match cps.body with
         | Cps_ast.TLocated (loc, _) -> loc.filename = "test_index_bytestring.cabol"
         | _ -> false);
      assert_bool
        "FUNCTION INDEX-BYTES should lower to indexByteString"
        (contains_index_bytestring cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_less_than_equals_bytestring_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-less-than-equals-bytestring.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-LEFT PIC X(8).
77 WS-RIGHT PIC X(8).
77 WS-OK PIC 9(1) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE "aa      " TO WS-LEFT.
        MOVE "bb      " TO WS-RIGHT.
        COMPUTE WS-OK = FUNCTION LESS-THAN-EQUALS-BYTESTRING(WS-LEFT, WS-RIGHT).
        IF WS-OK = 1
           ACCEPT
        ELSE
           REJECT
        END-IF.

END CONTRACT test-less-than-equals-bytestring.
|} in
  match Parse.parse_string ~filename:"test_less_than_equals_bytestring.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let rec contains_less_than_equals_bytestring = function
        | Cps_ast.TLocated (_, term) -> contains_less_than_equals_bytestring term
        | Cps_ast.TPrimApp (Cps_ast.PLessThanEqualsByteString, _, _) -> true
        | Cps_ast.TLet (_, e1, e2) ->
            contains_less_than_equals_bytestring e1
            || contains_less_than_equals_bytestring e2
        | Cps_ast.TLetCont (_, _, e1, e2) ->
            contains_less_than_equals_bytestring e1
            || contains_less_than_equals_bytestring e2
        | Cps_ast.TIf (_, t, f) ->
            contains_less_than_equals_bytestring t
            || contains_less_than_equals_bytestring f
        | Cps_ast.TApp (fn, args) ->
            contains_less_than_equals_bytestring fn
            || List.exists contains_less_than_equals_bytestring args
        | Cps_ast.TPrimApp (_, args, _) ->
            List.exists contains_less_than_equals_bytestring args
        | Cps_ast.TContApp (_, args) ->
            List.exists contains_less_than_equals_bytestring args
        | Cps_ast.TSelect (term, _) ->
            contains_less_than_equals_bytestring term
        | Cps_ast.THalt term -> contains_less_than_equals_bytestring term
        | Cps_ast.TConstr (_, fields) -> List.exists contains_less_than_equals_bytestring fields
        | Cps_ast.TCase (scrutinee, branches) ->
            contains_less_than_equals_bytestring scrutinee || List.exists contains_less_than_equals_bytestring branches
        | _ -> false
      in
      let located term = Cps_ast.TLocated (prog.environment.loc, term) in
      List.iter
        (fun wrap ->
          assert_bool "contains_less_than_equals_bytestring: expected node"
            (contains_less_than_equals_bytestring (wrap (Cps_ast.TPrimApp (Cps_ast.PLessThanEqualsByteString, [], "k"))));
          assert_bool "contains_less_than_equals_bytestring: reject different node"
            (not (contains_less_than_equals_bytestring (wrap (Cps_ast.TPrimApp (Cps_ast.PLessThanByteString, [], "k"))))))
        [ (fun term -> term); located; (fun term -> located (located term)) ];
      assert_bool "compiled CPS retains its source location"
        (match cps.body with
         | Cps_ast.TLocated (loc, _) -> loc.filename = "test_less_than_equals_bytestring.cabol"
         | _ -> false);
      assert_bool
        "FUNCTION LESS-THAN-EQUALS-BYTESTRING should lower to lessThanEqualsByteString"
        (contains_less_than_equals_bytestring cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_bytes_builtins_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bytes-builtins.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-LEFT PIC X(8).
77 WS-RIGHT PIC X(8).
77 WS-BYTES PIC X(32).
77 WS-N PIC 9(4) VALUE 1.
77 WS-OK PIC 9(1) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE "aa      " TO WS-LEFT.
        MOVE "bb      " TO WS-RIGHT.
        MOVE FUNCTION APPEND-BYTESTRING(WS-LEFT, WS-RIGHT) TO WS-BYTES.
        MOVE FUNCTION SLICE-BYTES(0, 1, WS-BYTES) TO WS-BYTES.
        MOVE FUNCTION CONS-BYTES(1, WS-BYTES) TO WS-BYTES.
        MOVE FUNCTION AND-BYTESTRING(FALSE, WS-LEFT, WS-RIGHT) TO WS-BYTES.
        MOVE FUNCTION OR-BYTESTRING(FALSE, WS-LEFT, WS-RIGHT) TO WS-BYTES.
        MOVE FUNCTION XOR-BYTESTRING(FALSE, WS-LEFT, WS-RIGHT) TO WS-BYTES.
        MOVE FUNCTION COMPLEMENT-BYTESTRING(WS-BYTES) TO WS-BYTES.
        MOVE FUNCTION SHIFT-BYTESTRING(WS-BYTES, 1) TO WS-BYTES.
        MOVE FUNCTION ROTATE-BYTESTRING(WS-BYTES, 1) TO WS-BYTES.
        MOVE FUNCTION WRITE-BIT-BYTESTRING(WS-BYTES, 0, TRUE) TO WS-BYTES.
        MOVE FUNCTION INTEGER-TO-BYTESTRING(TRUE, 4, WS-N) TO WS-BYTES.
        COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(WS-BYTES).
        COMPUTE WS-N = FUNCTION BYTESTRING-TO-INTEGER(FALSE, WS-BYTES).
        COMPUTE WS-OK = FUNCTION EQUALS-BYTES(WS-LEFT, WS-LEFT).
        COMPUTE WS-OK = FUNCTION LT-BYTES(WS-LEFT, WS-RIGHT).
        COMPUTE WS-OK = FUNCTION LESS-THAN-EQUALS-BYTESTRING(WS-LEFT, WS-RIGHT).
        COMPUTE WS-OK = FUNCTION TEST-BIT-BYTESTRING(WS-BYTES, 0).
        IF WS-OK = 1
           ACCEPT
        ELSE
           REJECT
        END-IF.

END CONTRACT test-bytes-builtins.
|} in
  match Parse.parse_string ~filename:"test_bytes_builtins.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let expected =
        [
          (Cps_ast.PAppendByteString, "APPEND-BYTESTRING");
          (Cps_ast.PSliceByteString, "SLICE-BYTES");
          (Cps_ast.PConsByteString, "CONS-BYTES");
          (Cps_ast.PAndByteString, "AND-BYTESTRING");
          (Cps_ast.POrByteString, "OR-BYTESTRING");
          (Cps_ast.PXorByteString, "XOR-BYTESTRING");
          (Cps_ast.PComplementByteString, "COMPLEMENT-BYTESTRING");
          (Cps_ast.PShiftByteString, "SHIFT-BYTESTRING");
          (Cps_ast.PRotateByteString, "ROTATE-BYTESTRING");
          (Cps_ast.PWriteBitByteString, "WRITE-BIT-BYTESTRING");
          (Cps_ast.PIntegerToByteString, "INTEGER-TO-BYTESTRING");
          (Cps_ast.PLengthOfByteString, "LENGTH-BYTESTRING");
          (Cps_ast.PByteStringToInteger, "BYTESTRING-TO-INTEGER");
          (Cps_ast.PEqualsByteString, "EQUALS-BYTES");
          (Cps_ast.PLessThanByteString, "LT-BYTES");
          (Cps_ast.PLessThanEqualsByteString, "LESS-THAN-EQUALS-BYTESTRING");
          (Cps_ast.PTestBitByteString, "TEST-BIT-BYTESTRING");
        ]
      in
      List.iter
        (fun (primop, label) ->
          assert_bool
            (Printf.sprintf "FUNCTION %s should lower to the bytes builtin" label)
            (contains_primop primop cps.body))
        expected
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_integer_arithmetic_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-integer-arithmetic-functions.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-LEFT PIC S9(18) USAGE COMP-5 VALUE 17.
77 WS-RIGHT PIC S9(18) USAGE COMP-5 VALUE 5.
77 WS-RESULT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        COMPUTE WS-RESULT = FUNCTION ADD-INTEGER(WS-LEFT, WS-RIGHT).
        COMPUTE WS-RESULT = FUNCTION SUBTRACT-INTEGER(WS-LEFT, WS-RIGHT).
        COMPUTE WS-RESULT = FUNCTION MULTIPLY-INTEGER(WS-LEFT, WS-RIGHT).
        COMPUTE WS-RESULT = FUNCTION DIVIDE-INTEGER(WS-LEFT, WS-RIGHT).
        COMPUTE WS-RESULT = FUNCTION QUOTIENT-INTEGER(WS-LEFT, WS-RIGHT).
        COMPUTE WS-RESULT = FUNCTION REMAINDER-INTEGER(WS-LEFT, WS-RIGHT).
        COMPUTE WS-RESULT = FUNCTION MOD-INTEGER(WS-LEFT, WS-RIGHT).
        ACCEPT.

END CONTRACT test-integer-arithmetic-functions.
|} in
  match Parse.parse_string ~filename:"test_integer_arithmetic_functions.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let expected =
        [
          (Cps_ast.PAdd, "ADD-INTEGER");
          (Cps_ast.PSub, "SUBTRACT-INTEGER");
          (Cps_ast.PMul, "MULTIPLY-INTEGER");
          (Cps_ast.PDiv, "DIVIDE-INTEGER");
          (Cps_ast.PQuotient, "QUOTIENT-INTEGER");
          (Cps_ast.PRemainder, "REMAINDER-INTEGER");
          (Cps_ast.PMod, "MOD-INTEGER");
        ]
      in
      List.iter
        (fun (primop, label) ->
          assert_bool
            (Printf.sprintf "FUNCTION %s should lower to the integer builtin" label)
            (contains_primop primop cps.body))
        expected
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_integer_comparison_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-integer-comparison-functions.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-LEFT PIC S9(18) USAGE COMP-5 VALUE 17.
77 WS-RIGHT PIC S9(18) USAGE COMP-5 VALUE 5.
77 WS-OK PIC 9(1) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        COMPUTE WS-OK = FUNCTION EQ-INTEGER(WS-LEFT, WS-RIGHT).
        COMPUTE WS-OK = FUNCTION LESS-THAN-INTEGER(WS-RIGHT, WS-LEFT).
        COMPUTE WS-OK = FUNCTION LE-INTEGER(WS-RIGHT, WS-LEFT).
        IF WS-OK = 1
           ACCEPT
        ELSE
           REJECT
        END-IF.

END CONTRACT test-integer-comparison-functions.
|} in
  match Parse.parse_string ~filename:"test_integer_comparison_functions.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let expected =
        [
          (Cps_ast.PEq, "EQ-INTEGER");
          (Cps_ast.PLt, "LESS-THAN-INTEGER");
          (Cps_ast.PLte, "LE-INTEGER");
        ]
      in
      List.iter
        (fun (primop, label) ->
          assert_bool
            (Printf.sprintf "FUNCTION %s should lower to the integer comparison builtin" label)
            (contains_primop primop cps.body))
        expected
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_tx_valid_endpoints_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-tx-valid-endpoint-functions.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-FROM PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-TO PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION TX-VALID-FROM() TO WS-FROM.
        MOVE FUNCTION TX-VALID-TO() TO WS-TO.
        ACCEPT.

END CONTRACT test-tx-valid-endpoint-functions.
|} in
  match Parse.parse_string ~filename:"test_tx_valid_endpoint_functions.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "FUNCTION TX-VALID-FROM/TO should decode validity range constructor data"
        (count_primop Cps_ast.PUnConstrData cps.body >= 4);
      assert_bool
        "FUNCTION TX-VALID-FROM/TO should unwrap finite bounds as integers"
        (count_primop Cps_ast.PUnIData cps.body >= 2)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_data_wrappers_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-data-wrapper-functions.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 17.
77 WS-BYTES PIC X(8).
77 WS-DATA USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION I-DATA(WS-N) TO WS-DATA.
        COMPUTE WS-N = FUNCTION UN-I-DATA(WS-DATA).
        MOVE FUNCTION B-DATA(WS-BYTES) TO WS-DATA.
        MOVE FUNCTION UN-B-DATA(WS-DATA) TO WS-BYTES.
        ACCEPT.

END CONTRACT test-data-wrapper-functions.
|} in
  match Parse.parse_string ~filename:"test_data_wrapper_functions.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let expected =
        [
          (Cps_ast.PIData, "I-DATA");
          (Cps_ast.PUnIData, "UN-I-DATA");
          (Cps_ast.PBData, "B-DATA");
          (Cps_ast.PUnBData, "UN-B-DATA");
        ]
      in
      List.iter
        (fun (primop, label) ->
          assert_bool
            (Printf.sprintf "FUNCTION %s should lower to the Data builtin" label)
            (contains_primop primop cps.body))
        expected
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_data_equality_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-data-equality-functions.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 17.
77 WS-BYTES PIC X(8).
77 WS-DATA USAGE DATA.
77 WS-OK PIC 9(1) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION I-DATA(WS-N) TO WS-DATA.
        COMPUTE WS-OK = FUNCTION EQ-DATA(WS-DATA, WS-DATA).
        COMPUTE WS-OK = FUNCTION EQ-DATA(
           FUNCTION B-DATA(WS-BYTES),
           FUNCTION B-DATA(WS-BYTES)).
        COMPUTE WS-OK = FUNCTION EQ-DATA(
           FUNCTION I-DATA(WS-N),
           FUNCTION I-DATA(WS-N)).
        ACCEPT.

END CONTRACT test-data-equality-functions.
|} in
  match Parse.parse_string ~filename:"test_data_equality_functions.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:
        "FUNCTION EQ-DATA should lower to equalsData"
        3
        (count_primop Cps_ast.PEqualsData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_constr_data_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-constr-data-function.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-TAG PIC S9(18) USAGE COMP-5 VALUE 2.
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 17.
77 WS-BYTES PIC X(8).
77 WS-DATA USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION CONSTR-DATA(
            WS-TAG,
            FUNCTION LIST-DATA(WS-N, WS-BYTES))
            TO WS-DATA.
        ACCEPT.

END CONTRACT test-constr-data-function.
|} in
  match Parse.parse_string ~filename:"test_constr_data_function.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let expected =
        [
          (Cps_ast.PListData, "LIST-DATA");
          (Cps_ast.PUnListData, "CONSTR-DATA fields");
          (Cps_ast.PConstrData, "CONSTR-DATA");
        ]
      in
      List.iter
        (fun (primop, label) ->
          assert_bool
            (Printf.sprintf "FUNCTION %s should lower to the Data builtin" label)
            (contains_primop primop cps.body))
        expected
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_list_accessors_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-list-accessor-functions.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 17.
77 WS-BYTES PIC X(8).
77 WS-LIST USAGE DATA.
77 WS-HEAD USAGE DATA.
77 WS-TAIL USAGE DATA.
77 WS-EMPTY PIC X(1).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION LIST-DATA(WS-N, WS-BYTES) TO WS-LIST.
        MOVE FUNCTION HEAD-LIST(WS-LIST) TO WS-HEAD.
        MOVE FUNCTION TAIL-LIST(WS-LIST) TO WS-TAIL.
        IF FUNCTION NULL-LIST(WS-TAIL)
           MOVE "Y" TO WS-EMPTY
        END-IF.
        ACCEPT.

END CONTRACT test-list-accessor-functions.
|} in
  match Parse.parse_string ~filename:"test_list_accessor_functions.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let expected =
        [
          (Cps_ast.PListData, "LIST-DATA or TAIL-LIST");
          (Cps_ast.PUnListData, "list accessors");
          (Cps_ast.PHeadList, "HEAD-LIST");
          (Cps_ast.PTailList, "TAIL-LIST");
          (Cps_ast.PNullList, "NULL-LIST");
        ]
      in
      List.iter
        (fun (primop, label) ->
          assert_bool
            (Printf.sprintf "FUNCTION %s should lower to the list builtin" label)
            (contains_primop primop cps.body))
        expected
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_address_value_helpers_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-address-value-helper-functions.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT SELLER-ADDRESS ASSIGN TO ADDRESS AT
        KEY-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef11".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-POLICY PIC X(28) USAGE POLICY-ID.
77 WS-NAME PIC X(8) USAGE ASSET-NAME.
77 WS-MIN PIC S9(18) USAGE COMP-5 VALUE 2000000.
77 WS-SUM PIC S9(18) USAGE COMP-5.
77 WS-COUNT PIC S9(18) USAGE COMP-5.
77 WS-IN-SUM PIC S9(18) USAGE COMP-5.
77 WS-IN-COUNT PIC S9(18) USAGE COMP-5.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION SUM-OUTPUT-VALUE-AT-ADDRESS(
           SELLER-ADDRESS, WS-POLICY, WS-NAME) TO WS-SUM.
        MOVE FUNCTION COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(
           SELLER-ADDRESS, WS-MIN) TO WS-COUNT.
        MOVE FUNCTION SUM-INPUT-VALUE-AT-ADDRESS(
           SELLER-ADDRESS, WS-POLICY, WS-NAME) TO WS-IN-SUM.
        MOVE FUNCTION COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(
           SELLER-ADDRESS, WS-MIN) TO WS-IN-COUNT.
        ACCEPT.

END CONTRACT test-address-value-helper-functions.
|} in
  match Parse.parse_string ~filename:"test_address_value_helpers.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let expected =
        [
          (Cps_ast.PEqualsData, "address equality");
          (Cps_ast.PUnMapData, "value map access");
          (Cps_ast.PUnConstrData, "resolved input traversal");
          (Cps_ast.PAdd, "sum/count accumulation");
          (Cps_ast.PLte, "lovelace-at-least threshold");
        ]
      in
      List.iter
        (fun (primop, label) ->
          assert_bool
            (Printf.sprintf
               "address value FUNCTION helper should lower %s"
               label)
            (contains_primop primop cps.body))
        expected
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_function_count_signatures_in_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-count-signatures-in-function.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-SIGNER-COUNT PIC S9(18) USAGE COMP-5.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MULTISIG-TRANSACTION.
   10 FILLER PIC X(1).
05 MULTISIG-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 MULTISIG-DATUM.
   15 PRESENT-0 PIC S9(18) USAGE COMP-5.
   15 SIGNER-0 PIC X(56).
   15 PRESENT-1 PIC S9(18) USAGE COMP-5.
   15 SIGNER-1 PIC X(56).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION COUNT-SIGNATURES-IN(
           PRESENT-0 OF MULTISIG-DATUM,
           SIGNER-0 OF MULTISIG-DATUM,
           PRESENT-1 OF MULTISIG-DATUM,
           SIGNER-1 OF MULTISIG-DATUM)
           TO WS-SIGNER-COUNT.
        ACCEPT.

END CONTRACT test-count-signatures-in-function.
|} in
  match Parse.parse_string ~filename:"test_count_signatures_in_function.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let expected =
        [
          (Cps_ast.PUnListData, "signatory list decoding");
          (Cps_ast.PEqualsData, "signer equality");
          (Cps_ast.PEq, "present flag equality");
          (Cps_ast.PAdd, "signature count accumulation");
        ]
      in
      List.iter
        (fun (primop, label) ->
          assert_bool
            (Printf.sprintf
               "COUNT-SIGNATURES-IN FUNCTION should lower %s"
               label)
            (contains_primop primop cps.body))
        expected
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_validate_signature_uses_bounded_signatories_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-validate-signature-bounded-signatories.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 EXPECTED-SIGNER PIC X(56).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 10 TIMES.
      15 SCR-SIGNATORY-PKH PIC X(56).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 BENEFICIARY-PKH PIC X(56).

PROCEDURE DIVISION.
    MAIN.
        MOVE BENEFICIARY-PKH TO EXPECTED-SIGNER.
        VALIDATE SIGNATURE OF EXPECTED-SIGNER.
    ACCEPT.

END CONTRACT test-validate-signature-bounded-signatories.
|} in
  match Parse.parse_string ~filename:"test_validate_signature_bounded_signatories.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded VALIDATE SIGNATURE should not use recursive list membership"
        0
        (count_primop Cps_ast.PListContains cps.body);
      assert_bool
        "VALIDATE SIGNATURE should decode txInfo.signatories"
        (contains_primop Cps_ast.PUnListData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded VALIDATE SIGNATURE should null-check each declared slot"
        10
        (count_user_primop Cps_ast.PNullList cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded VALIDATE SIGNATURE should compare each declared slot"
        10
        (count_primop Cps_ast.PEqualsData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_validate_signature_single_bound_skips_final_tail_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-validate-signature-single-bound.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 EXPECTED-SIGNER PIC X(56).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 1 TIMES.
      15 SCR-SIGNATORY-PKH PIC X(56).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 BENEFICIARY-PKH PIC X(56).

PROCEDURE DIVISION.
    MAIN.
        MOVE BENEFICIARY-PKH TO EXPECTED-SIGNER.
        VALIDATE SIGNATURE OF EXPECTED-SIGNER.
        ACCEPT.

END CONTRACT test-validate-signature-single-bound.
|} in
  match Parse.parse_string ~filename:"test_validate_signature_single_bound.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"one-slot bounded VALIDATE SIGNATURE should not use recursive list membership"
        0
        (count_primop Cps_ast.PListContains cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one-slot bounded VALIDATE SIGNATURE should check exactly one slot"
        1
        (count_user_primop Cps_ast.PNullList cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one-slot bounded VALIDATE SIGNATURE should compare exactly one slot"
        1
        (count_primop Cps_ast.PEqualsData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one-slot bounded VALIDATE SIGNATURE should not tail after the final slot"
        0
        (count_letcont_prefix "sig_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_validate_signature_two_bounds_keeps_intermediate_tail_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-validate-signature-two-bounds.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 EXPECTED-SIGNER PIC X(56).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 2 TIMES.
      15 SCR-SIGNATORY-PKH PIC X(56).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 BENEFICIARY-PKH PIC X(56).

PROCEDURE DIVISION.
    MAIN.
        MOVE BENEFICIARY-PKH TO EXPECTED-SIGNER.
        VALIDATE SIGNATURE OF EXPECTED-SIGNER.
        ACCEPT.

END CONTRACT test-validate-signature-two-bounds.
|} in
  match Parse.parse_string ~filename:"test_validate_signature_two_bounds.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"two-slot bounded VALIDATE SIGNATURE should not use recursive list membership"
        0
        (count_primop Cps_ast.PListContains cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two-slot bounded VALIDATE SIGNATURE should check two declared slots"
        2
        (count_user_primop Cps_ast.PNullList cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two-slot bounded VALIDATE SIGNATURE should compare two declared slots"
        2
        (count_primop Cps_ast.PEqualsData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two-slot bounded VALIDATE SIGNATURE should tail only between slots"
        1
        (count_letcont_prefix "sig_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_validate_signature_falls_back_to_list_contains_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-validate-signature-list-contains.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 EXPECTED-SIGNER PIC X(56).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 BENEFICIARY-PKH PIC X(56).

PROCEDURE DIVISION.
    MAIN.
        MOVE BENEFICIARY-PKH TO EXPECTED-SIGNER.
        VALIDATE SIGNATURE OF EXPECTED-SIGNER.
        ACCEPT.

END CONTRACT test-validate-signature-list-contains.
|} in
  match Parse.parse_string ~filename:"test_validate_signature_list_contains.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded VALIDATE SIGNATURE should use shared list membership"
        1
        (count_primop Cps_ast.PListContains cps.body);
      assert_bool
        "unbounded VALIDATE SIGNATURE should decode txInfo.signatories"
        (contains_primop Cps_ast.PUnListData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded VALIDATE SIGNATURE should leave recursion to PListContains codegen"
        0
        (count_user_primop Cps_ast.PNullList cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded VALIDATE SIGNATURE should leave equality to PListContains codegen"
        0
        (count_primop Cps_ast.PEqualsData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_script_count_calls_use_bounded_txinfo_fields_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-count-calls.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-INPUTS.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-OUTPUTS.
        ACCEPT.

END CONTRACT test-bounded-script-count-calls.
|} in
  match Parse.parse_string ~filename:"test_bounded_script_count_calls.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded script count helpers should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded script count helpers should null-check declared slots"
        (count_primop Cps_ast.PNullList cps.body >= 5);
      assert_bool
        "bounded script count helpers should still decode TxInfo lists"
        (contains_primop Cps_ast.PUnListData cps.body);
      assert_bool
        "bounded script count helpers should compare script hashes"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded script count helpers should construct one cached ScriptCredential"
        (count_primop Cps_ast.PConstrData cps.body >= 1
         && count_primop Cps_ast.PMkCons cps.body >= 1
         && count_primop Cps_ast.PMkNilData cps.body >= 1);
      assert_equal
        ~printer:string_of_int
        ~msg:"selected script hash should build one cached ScriptCredential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded input count should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "cti_bound_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output count should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "cto_bound_script_cred" cps.body);
      assert_bool
        "bounded script count calls should still materialize integer counts"
        (count_primop Cps_ast.PAdd cps.body > 0);
      assert_equal
        ~printer:string_of_int
        ~msg:"two bounded inputs should tail only between declared slots"
        1
        (count_letcont_param_prefix "cti_bound_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"three bounded outputs should skip only the final tail"
        2
        (count_letcont_param_prefix "cto_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_dynamic_script_count_uses_local_script_credential_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-dynamic-script-count-call.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-SCRIPT-HASH PIC X(56) USAGE SCRIPT-HASH.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING EXPECTED-SCRIPT-HASH OF SPEND-REDEEMER
             RETURNING WS-INPUTS.
        ACCEPT.

END CONTRACT test-dynamic-script-count-call.
|} in
  match Parse.parse_string ~filename:"test_dynamic_script_count_call.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"dynamic script hash should not create selected credential cache"
        0
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"dynamic script hash should build a local ScriptCredential"
        1
        (count_letcont_param_prefix "cti_bound_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded dynamic script count should avoid recursive walkers"
        0
        (count_builtin "fix" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_outputs_cache_txinfo_field_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-output-field-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-VALUE PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-OUTPUTS.
        CALL "sum-output-value-at-script"
             USING POOL-SCRIPT POLICY-ID ASSET-NAME
             RETURNING WS-VALUE.
        ACCEPT.

END CONTRACT test-bounded-output-field-cache.
|} in
  match Parse.parse_string ~filename:"test_bounded_output_field_cache.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output helpers should bind txInfo.outputs once"
        1
        (count_letcont_param_prefix "v3_txinfo_field_2_data" cps.body);
      assert_bool
        "bounded output helpers should reuse cached txInfo.outputs"
        (count_var_ref "v3_txinfo_field_2_list" cps.body >= 2);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output helpers should decode txInfo.outputs once"
        1
        (count_letcont_param_prefix "v3_txinfo_field_2_list" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"output-only cache should not bind txInfo.inputs"
        0
        (count_letcont_param_prefix "v3_txinfo_field_0_data" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_single_input_cache_txinfo_field_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-single-input-field-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-VALUE PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-INPUTS.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT POLICY-ID ASSET-NAME
             RETURNING WS-VALUE.
        ACCEPT.

END CONTRACT test-single-input-field-cache.
|} in
  match Parse.parse_string ~filename:"test_single_input_field_cache.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"one-slot bounded input helpers should bind txInfo.inputs once"
        1
        (count_letcont_param_prefix "v3_txinfo_field_0_data" cps.body);
      assert_bool
        "one-slot bounded input helpers should reuse cached txInfo.inputs"
        (count_var_ref "v3_txinfo_field_0_data" cps.body >= 2);
      assert_equal
        ~printer:string_of_int
        ~msg:"input-only cache should not bind txInfo.outputs"
        0
        (count_letcont_param_prefix "v3_txinfo_field_2_data" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_multi_input_does_not_cache_txinfo_field_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-multi-input-no-field-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-VALUE PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-INPUTS.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT POLICY-ID ASSET-NAME
             RETURNING WS-VALUE.
        ACCEPT.

END CONTRACT test-multi-input-no-field-cache.
|} in
  match Parse.parse_string ~filename:"test_multi_input_no_field_cache.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"multi-slot bounded input helpers should not bind txInfo.inputs"
        0
        (count_letcont_param_prefix "v3_txinfo_field_0_data" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"multi-input-only cache should not bind txInfo.outputs"
        0
        (count_letcont_param_prefix "v3_txinfo_field_2_data" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"multi-slot bounded input helpers should still avoid fix walkers"
        0
        (count_builtin "fix" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_script_count_reject_guards_use_boolean_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-count-guards.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-INPUTS.
        IF WS-INPUTS IS NOT EQUAL TO 2
           REJECT BECAUSE "bad script input count"
        END-IF.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-OUTPUTS.
        IF WS-OUTPUTS IS NOT EQUAL TO 3
           REJECT BECAUSE "bad script output count"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-script-count-guards.
|} in
  match Parse.parse_string ~filename:"test_bounded_script_count_guards.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded count reject guards should not materialize integer counts"
        0
        (count_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded count reject guards should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded count reject guards should still compare script hashes"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"selected script hash should build one cached ScriptCredential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"exact input count guard should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "cti_exact_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"exact output count guard should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "cto_exact_script_cred" cps.body);
      assert_bool
        "bounded count reject guards should null-check declared slots"
        (count_primop Cps_ast.PNullList cps.body >= 5);
      assert_equal
        ~printer:string_of_int
        ~msg:"exact two-input count should tail only between declared slots"
        1
        (count_letcont_param_prefix "cti_exact_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"exact three-output count should skip only the final tail"
        2
        (count_letcont_param_prefix "cto_exact_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_script_count_reject_guards_allow_zero_below_bound _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-count-zero-guards.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-INPUTS.
        IF WS-INPUTS IS NOT EQUAL TO 0
           REJECT BECAUSE "bad script input count"
        END-IF.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-OUTPUTS.
        IF WS-OUTPUTS IS NOT EQUAL TO 0
           REJECT BECAUSE "bad script output count"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-script-count-zero-guards.
|} in
  match Parse.parse_string ~filename:"test_bounded_script_count_zero_guards.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"zero count reject guards should not materialize integer counts"
        0
        (count_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"zero count reject guards should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "zero count reject guards should still compare script hashes"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"selected script hash should build one cached ScriptCredential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"zero input count guard should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "cti_eq_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"zero output count guard should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "cto_eq_script_cred" cps.body);
      assert_bool
        "zero count reject guards should null-check declared slots"
        (count_primop Cps_ast.PNullList cps.body >= 4);
      assert_equal
        ~printer:string_of_int
        ~msg:"zero two-input count should tail only between declared slots"
        1
        (count_letcont_param_prefix "cti_eq_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"zero two-output count should tail only between declared slots"
        1
        (count_letcont_param_prefix "cto_eq_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_script_count_reject_guards_fuse_nonzero_below_bound _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-count-nonzero-guard.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-INPUTS.
        IF WS-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad script input count"
        END-IF.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-OUTPUTS.
        IF WS-OUTPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad script output count"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-script-count-nonzero-guard.
|} in
  match Parse.parse_string ~filename:"test_bounded_script_count_nonzero_guard.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"nonzero sub-bound count guard should still avoid fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"exact-one-of-two count guards should not materialize integer counts"
        0
        (count_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"selected script hash should build one cached ScriptCredential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one-of-two input count guard should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "cti_one2_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one-of-two output count guard should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "cto_one2_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fused input count guard should not rebind the discarded RETURNING variable"
        1
        (count_let_binding "WS-INPUTS" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fused output count guard should not rebind the discarded RETURNING variable"
        1
        (count_let_binding "WS-OUTPUTS" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_input_script_two_count_guards_fuse_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-input-script-two-count-guards.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT FIRST-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".
    SELECT SECOND-SCRIPT ASSIGN TO
        SCRIPT-HASH "cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-FIRST-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-SECOND-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING FIRST-SCRIPT
             RETURNING WS-FIRST-INPUTS.
        IF WS-FIRST-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad first script input count"
        END-IF.
        CALL "count-tx-inputs-at-script"
             USING SECOND-SCRIPT
             RETURNING WS-SECOND-INPUTS.
        IF WS-SECOND-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad second script input count"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-input-script-two-count-guards.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_input_script_two_count_guards.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"two input count guards should avoid fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two input count guards should avoid materialized integer counts"
        0
        (count_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two input count guards should avoid standalone exact-one scans"
        0
        (count_letcont_param_prefix "cti_one2_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single-use selected script hashes should not build credential caches"
        0
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two input count guards should build the first local ScriptCredential"
        1
        (count_letcont_param_prefix
           "cti_two_one_first_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two input count guards should build the second local ScriptCredential"
        1
        (count_letcont_param_prefix
           "cti_two_one_second_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two input count guards should tail only between declared slots"
        1
        (count_letcont_param_prefix "cti_two_one_tail" cps.body);
      assert_bool
        "two input count guards should preserve distinct reject branches"
        (count_primop Cps_ast.PEq cps.body >= 2)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_input_script_two_count_guard_keeps_reused_result_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-input-script-two-count-guard-reuse.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT FIRST-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".
    SELECT SECOND-SCRIPT ASSIGN TO
        SCRIPT-HASH "cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-FIRST-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-SECOND-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING FIRST-SCRIPT
             RETURNING WS-FIRST-INPUTS.
        IF WS-FIRST-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad first script input count"
        END-IF.
        CALL "count-tx-inputs-at-script"
             USING SECOND-SCRIPT
             RETURNING WS-SECOND-INPUTS.
        IF WS-SECOND-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad second script input count"
        END-IF.
        IF WS-FIRST-INPUTS < 99
           ACCEPT
        ELSE
           ACCEPT
        END-IF.

END CONTRACT test-bounded-input-script-two-count-guard-reuse.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_input_script_two_count_guard_reuse.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"two input count fusion should not fire when a result is reused"
        0
        (count_letcont_param_prefix
           "cti_two_one_first_script_cred" cps.body);
      assert_bool
        "reused input count should keep the materialized integer count"
        (count_primop Cps_ast.PAdd cps.body > 0);
      assert_equal
        ~printer:string_of_int
        ~msg:"reused-count fallback should still avoid recursive walkers"
        0
        (count_builtin "fix" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_input_count_output_count_value_guards_fuse_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-input-count-output-count-value-guards.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT FIRST-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".
    SELECT SECOND-SCRIPT ASSIGN TO
        SCRIPT-HASH "cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-FIRST-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-SECOND-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-FIRST-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING FIRST-SCRIPT
             RETURNING WS-FIRST-INPUTS.
        IF WS-FIRST-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad first script input count"
        END-IF.
        CALL "count-tx-inputs-at-script"
             USING SECOND-SCRIPT
             RETURNING WS-SECOND-INPUTS.
        IF WS-SECOND-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad second script input count"
        END-IF.
        CALL "count-tx-outputs-at-script"
             USING FIRST-SCRIPT
             RETURNING WS-FIRST-OUTPUTS.
        IF WS-FIRST-OUTPUTS IS NOT EQUAL TO 0
           REJECT BECAUSE "bad first script output count"
        END-IF.
        CALL "sum-input-value-at-script"
             USING FIRST-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        IF WS-INPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad input token total"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-input-count-output-count-value-guards.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_input_count_output_count_value_guards.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"count/count/output/value fusion should avoid fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"count/count/value fusion should avoid standalone two-count scan"
        0
        (count_letcont_param_prefix
           "cti_two_one_first_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"count/count/value fusion should avoid standalone input value scan"
        0
        (count_letcont_param_prefix "siv_bound_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"only the repeatedly used selected script should build a credential cache"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"count/count/value fusion should reuse first cached ScriptCredential"
        0
        (count_letcont_param_prefix
           "cti_two_value_first_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single-use second script should build a local ScriptCredential"
        1
        (count_letcont_param_prefix
           "cti_two_value_second_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"intervening output guard should reuse cached ScriptCredential"
        0
        (count_letcont_param_prefix "cto_eq_script_cred" cps.body);
      assert_bool
        "fused input counts and value should compare script and asset keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "fused input counts and value should preserve ordered reject branches"
        (count_primop Cps_ast.PEq cps.body >= 4)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_input_count_output_value_fusion_requires_same_value_hash _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-input-count-output-value-different-hash.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT FIRST-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".
    SELECT SECOND-SCRIPT ASSIGN TO
        SCRIPT-HASH "cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd".
    SELECT THIRD-SCRIPT ASSIGN TO
        SCRIPT-HASH "efefefefefefefefefefefefefefefefefefefefefefefefefefefef".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-FIRST-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-SECOND-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-FIRST-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING FIRST-SCRIPT
             RETURNING WS-FIRST-INPUTS.
        IF WS-FIRST-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad first script input count"
        END-IF.
        CALL "count-tx-inputs-at-script"
             USING SECOND-SCRIPT
             RETURNING WS-SECOND-INPUTS.
        IF WS-SECOND-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad second script input count"
        END-IF.
        CALL "count-tx-outputs-at-script"
             USING FIRST-SCRIPT
             RETURNING WS-FIRST-OUTPUTS.
        IF WS-FIRST-OUTPUTS IS NOT EQUAL TO 0
           REJECT BECAUSE "bad first script output count"
        END-IF.
        CALL "sum-input-value-at-script"
             USING THIRD-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        IF WS-INPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad input token total"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-input-count-output-value-different-hash.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_input_count_output_value_different_hash.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"broader count/value fusion should require a counted value hash"
        0
        (count_letcont_param_prefix
           "cti_two_value_first_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"only the repeatedly used selected script should build a credential cache"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fallback should still fuse the adjacent two input counts with cached credentials"
        0
        (count_letcont_param_prefix
           "cti_two_one_first_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"different single-use value hash should keep a local input value scan credential"
        1
        (count_letcont_param_prefix "siv_bound_script_cred" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_input_count_output_value_fusion_keeps_reused_result_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-input-count-output-value-reuse.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT FIRST-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".
    SELECT SECOND-SCRIPT ASSIGN TO
        SCRIPT-HASH "cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-FIRST-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-SECOND-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-FIRST-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING FIRST-SCRIPT
             RETURNING WS-FIRST-INPUTS.
        IF WS-FIRST-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad first script input count"
        END-IF.
        CALL "count-tx-inputs-at-script"
             USING SECOND-SCRIPT
             RETURNING WS-SECOND-INPUTS.
        IF WS-SECOND-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad second script input count"
        END-IF.
        CALL "count-tx-outputs-at-script"
             USING FIRST-SCRIPT
             RETURNING WS-FIRST-OUTPUTS.
        IF WS-FIRST-OUTPUTS IS NOT EQUAL TO 0
           REJECT BECAUSE "bad first script output count"
        END-IF.
        CALL "sum-input-value-at-script"
             USING FIRST-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        IF WS-INPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad input token total"
        END-IF.
        DISPLAY WS-FIRST-INPUTS.
        ACCEPT.

END CONTRACT test-bounded-input-count-output-value-reuse.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_input_count_output_value_reuse.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"count/value fusion should not fire when a count result is reused"
        0
        (count_letcont_param_prefix
           "cti_two_value_first_script_cred" cps.body);
      assert_bool
        "reused input count should keep materialized count arithmetic"
        (count_primop Cps_ast.PAdd cps.body > 0)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_script_count_then_value_guard_fuses_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-count-value-guard.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-OUTPUTS.
        IF WS-OUTPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad script output count"
        END-IF.
        CALL "sum-output-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        IF WS-OUTPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad script output token total"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-script-count-value-guard.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_script_count_value_guard.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"count+value fused guard should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"count+value fused guard should not materialize sums"
        0
        (count_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"count+value fused guard should avoid standalone count helper"
        0
        (count_letcont_param_prefix "cto_one2_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"count+value fused guard should avoid standalone value helper"
        0
        (count_letcont_param_prefix "sov_bound_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single fused count+value use should not build a selected credential cache"
        0
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"count+value fused guard should build one local ScriptCredential"
        1
        (count_letcont_param_prefix
           "sov_one_value_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two-output count+value fused guard should tail once"
        1
        (count_letcont_param_prefix "sov_one_value_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"count+value fused guard should specialize literal false state"
        0
        (count_if_with_literal_bool_condition false cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"count+value fused guard should specialize literal true state"
        0
        (count_if_with_literal_bool_condition true cps.body);
      assert_bool
        "count+value fused guard should still compare script and asset keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "count+value fused guard should preserve distinct reject branches"
        (count_primop Cps_ast.PEq cps.body >= 3)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_script_count_then_value_guard_requires_value_bounds _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-count-value-guard-no-value-bounds.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-OUTPUTS.
        IF WS-OUTPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad script output count"
        END-IF.
        CALL "sum-output-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        IF WS-OUTPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad script output token total"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-script-count-value-guard-no-value-bounds.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_script_count_value_guard_no_value_bounds.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:
          "count+value fused guard should require bounded output value maps"
        0
        (count_letcont_param_prefix
           "sov_one_value_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"selected script hash should build one cached ScriptCredential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"standalone exact-one count guard should still fuse with cached credential"
        0
        (count_letcont_param_prefix "cto_one2_script_cred" cps.body);
      assert_bool
        "unbounded output value map should retain the recursive asset scan"
        (count_builtin "fix" cps.body > 0)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_exact_output_count_flow_lowers_lovelace_sum_guard_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-exact-output-count-flow-lovelace-sum.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT BANK-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".
    SELECT ACCOUNT-SCRIPT ASSIGN TO
        SCRIPT-HASH "cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-BANK-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-ACCOUNT-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-BANK-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-LOVELACE PIC S9(18) USAGE LOVELACE.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING BANK-SCRIPT
             RETURNING WS-BANK-OUTPUTS.
        IF WS-BANK-OUTPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad bank continuation"
        END-IF.
        CALL "count-tx-outputs-at-script"
             USING ACCOUNT-SCRIPT
             RETURNING WS-ACCOUNT-OUTPUTS.
        IF WS-ACCOUNT-OUTPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad account continuation"
        END-IF.
        CALL "sum-output-value-at-script"
             USING BANK-SCRIPT "" ""
             RETURNING WS-BANK-LOVELACE.
        IF WS-BANK-LOVELACE IS NOT EQUAL TO EXPECTED-LOVELACE
           REJECT BECAUSE "bad bank lovelace"
        END-IF.
        ACCEPT.

END CONTRACT test-exact-output-count-flow-lovelace-sum.
|} in
  match
    Parse.parse_string
      ~filename:"test_exact_output_count_flow_lovelace_sum.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:
          "exact-one output flow should avoid aggregate lovelace addition"
        0
        (count_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:
          "exact-one output flow should avoid the bounded aggregate lovelace helper"
        0
        (count_letcont_param_prefix "sov_lov_bound_tail" cps.body);
      assert_bool
        "exact-one output flow should use the unique-output lovelace helper"
        (count_let_binding_prefix "sov_lov_one_expected" cps.body > 0);
      assert_bool
        "expected linkage lovelace should be unwrapped before comparison"
        (contains_primop Cps_ast.PUnIData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_script_count_guard_keeps_count_when_result_reused _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-count-guard-reuse.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-INPUTS.
        IF WS-INPUTS IS NOT EQUAL TO 2
           REJECT BECAUSE "bad script input count"
        END-IF.
        IF WS-INPUTS < 99
           ACCEPT
        ELSE
           ACCEPT
        END-IF.

END CONTRACT test-bounded-script-count-guard-reuse.
|} in
  match Parse.parse_string ~filename:"test_bounded_script_count_guard_reuse.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "count guard should keep integer count when the result is reused later"
        (count_primop Cps_ast.PAdd cps.body > 0);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded reused count should still avoid recursive walkers"
        0
        (count_builtin "fix" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_unbounded_script_count_reject_guard_keeps_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-script-count-guard.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-INPUTS.
        IF WS-INPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad script input count"
        END-IF.
        ACCEPT.

END CONTRACT test-unbounded-script-count-guard.
|} in
  match Parse.parse_string ~filename:"test_unbounded_script_count_guard.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded count reject guards should keep recursive walkers"
        1
        (count_builtin "fix" cps.body);
      assert_bool
        "unbounded count reject guards should still materialize integer counts"
        (count_primop Cps_ast.PAdd cps.body > 0)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_script_count_calls_without_bounds_keep_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-script-count-calls.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-INPUTS.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-OUTPUTS.
        ACCEPT.

END CONTRACT test-unbounded-script-count-calls.
|} in
  match Parse.parse_string ~filename:"test_unbounded_script_count_calls.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded script count helpers should keep recursive walkers"
        2
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded script count helpers should keep one null-check per walker"
        2
        (count_user_primop Cps_ast.PNullList cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_script_lovelace_sums_use_bounded_txinfo_fields_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-lovelace-sums.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-OUTPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT "" ""
             RETURNING WS-INPUT-LOVELACE.
        CALL "sum-output-value-at-script"
             USING POOL-SCRIPT "" ""
             RETURNING WS-OUTPUT-LOVELACE.
        ACCEPT.

END CONTRACT test-bounded-script-lovelace-sums.
|} in
  match Parse.parse_string ~filename:"test_bounded_script_lovelace_sums.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded script lovelace sums should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded script lovelace sums should null-check declared slots"
        (count_primop Cps_ast.PNullList cps.body >= 2);
      assert_bool
        "bounded script lovelace sums should compare script hashes"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"selected script hash should build one cached ScriptCredential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded input lovelace sum should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "siv_lov_bound_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output lovelace sum should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "sov_lov_bound_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded script lovelace sums should share one ADA Data key"
        1
        (count_letcont_param_prefix "ada" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded input script lovelace sum should not rebuild ADA Data"
        0
        (count_letcont_param_prefix "siv_lov_bound_ada_data" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output script lovelace sum should not rebuild ADA Data"
        0
        (count_letcont_param_prefix "sov_lov_bound_ada_data" cps.body);
      assert_bool
        "bounded script lovelace sums should add matching lovelace"
        (contains_primop Cps_ast.PAdd cps.body);
      assert_bool
        "bounded script lovelace sums should decode value maps"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one bounded input lovelace slot should not tail after its final add"
        0
        (count_letcont_param_prefix "siv_lov_bound_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one bounded output lovelace slot should not tail after its final add"
        0
        (count_letcont_param_prefix "sov_lov_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_script_lovelace_sums_without_bounds_keep_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-script-lovelace-sums.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-OUTPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT "" ""
             RETURNING WS-INPUT-LOVELACE.
        CALL "sum-output-value-at-script"
             USING POOL-SCRIPT "" ""
             RETURNING WS-OUTPUT-LOVELACE.
        ACCEPT.

END CONTRACT test-unbounded-script-lovelace-sums.
|} in
  match Parse.parse_string ~filename:"test_unbounded_script_lovelace_sums.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "unbounded script lovelace sums should keep recursive walkers"
        (count_builtin "fix" cps.body >= 2);
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded script lovelace sums should not allocate unused ADA Data cache"
        0
        (count_letcont_param_prefix "ada" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_script_asset_sums_use_bounded_value_maps_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-asset-sums.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-FUNCTION-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-FUNCTION-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        CALL "sum-output-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        MOVE FUNCTION SUM-INPUT-VALUE-AT-SCRIPT(
             POOL-SCRIPT,
             EXPECTED-POLICY-ID OF SPEND-REDEEMER,
             EXPECTED-ASSET-NAME OF SPEND-REDEEMER)
             TO WS-FUNCTION-INPUT-ASSET.
        MOVE FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT(
             POOL-SCRIPT,
             EXPECTED-POLICY-ID OF SPEND-REDEEMER,
             EXPECTED-ASSET-NAME OF SPEND-REDEEMER)
             TO WS-FUNCTION-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-bounded-script-asset-sums.
|} in
  match Parse.parse_string ~filename:"test_bounded_script_asset_sums.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded script asset sums should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded script asset sums should null-check declared slots"
        (count_primop Cps_ast.PNullList cps.body >= 4);
      assert_bool
        "bounded script asset sums should compare script hashes and asset keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"selected script hash should build one cached ScriptCredential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded input asset sums should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "siv_bound_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output asset sums should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "sov_bound_script_cred" cps.body);
      assert_bool
        "bounded script asset sums should decode nested value maps"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_bool
        "bounded script asset sums should add matching quantities"
        (contains_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded outputs should decode the cached txInfo output list once"
        1
        (count_letcont_param_prefix "v3_txinfo_field_2_list" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one bounded input asset slot should not tail after its final add"
        0
        (count_letcont_param_prefix "siv_bound_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one bounded output asset slot should not tail after its final add"
        0
        (count_letcont_param_prefix "sov_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_script_asset_sums_without_value_bounds_keep_value_walkers_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-script-asset-sums-missing-value-bounds.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        CALL "sum-output-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-script-asset-sums-missing-value-bounds.
|} in
  match Parse.parse_string
          ~filename:"test_script_asset_sums_missing_value_bounds.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "missing value-map bounds should retain recursive value walkers"
        (count_builtin "fix" cps.body >= 2);
      assert_bool
        "outer input/output scans should still use declared bounded slots"
        (count_primop Cps_ast.PNullList cps.body >= 2)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_value_sum_reject_guards_fuse_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-value-sum-guards.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-PAID-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        IF WS-INPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad input token total"
        END-IF.
        CALL "sum-output-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        IF WS-OUTPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad output token total"
        END-IF.
        CALL "sum-output-value-at-address"
             USING SELLER-ADDRESS EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-PAID-ASSET.
        IF WS-PAID-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad paid token total"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-value-sum-guards.
|} in
  match Parse.parse_string ~filename:"test_bounded_value_sum_guards.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded value-sum reject guards should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fused repeated redeemer fields should share one record field-list cache"
        1
        (count_let_binding_prefix
           "link_fields_cached_spend_redeemer"
           cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fused repeated policy keys should bind one first-use cache"
        1
        (count_let_binding_prefix "link_cached_expected_policy_id" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fused repeated asset names should bind one first-use cache"
        1
        (count_let_binding_prefix "link_cached_expected_asset_name" cps.body);
      List.iter
        (fun name ->
          assert_equal
            ~printer:string_of_int
            ~msg:
              (Printf.sprintf
                 "fused value-sum guard should not rebind discarded %s"
                 name)
            1
            (count_let_binding name cps.body))
        [ "WS-INPUT-ASSET"; "WS-OUTPUT-ASSET"; "WS-PAID-ASSET" ];
      assert_bool
        "fused value-sum guards should still compare addresses/script hashes and asset keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"selected script hash should build one cached ScriptCredential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fused input value-sum guard should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "siv_bound_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fused output value-sum guard should reuse the cached ScriptCredential"
        0
        (count_letcont_param_prefix "sov_bound_script_cred" cps.body);
      assert_bool
        "fused value-sum guards should compare summed amounts with expected literals"
        (contains_primop Cps_ast.PEq cps.body);
      assert_bool
        "fused value-sum guards should still add matching bounded quantities"
        (contains_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two bounded input asset slots should tail only between slots"
        1
        (count_letcont_param_prefix "siv_bound_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two bounded output asset slots should tail only between slots"
        1
        (count_letcont_param_prefix "sov_bound_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two bounded output-address asset slots should tail only between slots"
        1
        (count_letcont_param_prefix "soad_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_single_fused_value_sum_guard_does_not_cache_linkage_keys_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-single-fused-value-sum-guard-no-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        IF WS-INPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad input token total"
        END-IF.
        ACCEPT.

END CONTRACT test-single-fused-value-sum-guard-no-cache.
|} in
  match
    Parse.parse_string
      ~filename:"test_single_fused_value_sum_guard_no_cache.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"single fused value-sum guard should not cache record fields"
        0
        (count_let_binding_prefix
           "link_fields_cached_spend_redeemer"
           cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single fused value-sum guard should not cache linkage keys"
        0
        (count_let_binding_prefix "link_cached_expected_policy_id" cps.body
         + count_let_binding_prefix "link_cached_expected_asset_name" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_output_address_lovelace_sum_reject_guard_fuses_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-output-address-lovelace-sum-guard.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-PAID-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-at-address"
             USING SELLER-ADDRESS "" ""
             RETURNING WS-PAID-LOVELACE.
        IF WS-PAID-LOVELACE IS NOT EQUAL TO 42
           REJECT BECAUSE "bad lovelace total"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-output-address-lovelace-sum-guard.
|} in
  match Parse.parse_string
          ~filename:"test_bounded_output_address_lovelace_sum_guard.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output-address lovelace sum guard should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fused lovelace sum guard should not rebind discarded result"
        1
        (count_let_binding "WS-PAID-LOVELACE" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"fused lovelace sum guard should not use asset map scans"
        0
        (count_letcont_prefix "voab" cps.body);
      assert_bool
        "fused lovelace sum guard should use the direct lovelace path"
        (count_letcont_prefix "lov" cps.body > 0);
      assert_bool
        "fused lovelace sum guard should compare against the expected literal"
        (contains_primop Cps_ast.PEq cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one bounded output-address lovelace slot should not tail after its final add"
        0
        (count_letcont_param_prefix "soad_lov_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_value_sum_reject_guard_keeps_result_when_reused _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-value-sum-guard-reuse.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-COPY PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        IF WS-INPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad input token total"
        END-IF.
        COMPUTE WS-COPY = WS-INPUT-ASSET.
        ACCEPT.

END CONTRACT test-bounded-value-sum-guard-reuse.
|} in
  match Parse.parse_string ~filename:"test_bounded_value_sum_guard_reuse.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded reused value-sum guard should still avoid fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "reused value-sum result should keep the RETURNING binding"
        (count_let_binding "WS-INPUT-ASSET" cps.body > 1)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_unbounded_value_sum_reject_guard_keeps_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-value-sum-guard.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        IF WS-INPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad input token total"
        END-IF.
        ACCEPT.

END CONTRACT test-unbounded-value-sum-guard.
|} in
  match Parse.parse_string ~filename:"test_unbounded_value_sum_guard.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "unbounded value-sum reject guard should keep recursive walkers"
        (count_builtin "fix" cps.body >= 1);
      assert_bool
        "unbounded value-sum guard should keep the RETURNING binding"
        (count_let_binding "WS-INPUT-ASSET" cps.body > 1)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_mint_asset_value_uses_bounded_value_maps_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-mint-asset-value.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-FUNCTION-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 SCR-MINT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-MINT-VALUE-TOKENS OCCURS 1 TIMES.
05 MINT-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-mint-asset"
             USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-MINTED.
        MOVE FUNCTION VALUE-OF-MINT-ASSET(
             CURRENT-POLICY-ID,
             EXPECTED-ASSET-NAME OF MINT-REDEEMER)
             TO WS-FUNCTION-MINTED.
        ACCEPT.

END CONTRACT test-bounded-mint-asset-value.
|} in
  match Parse.parse_string ~filename:"test_bounded_mint_asset_value.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded mint asset lookup should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded mint asset lookup should null-check declared value-map slots"
        (count_primop Cps_ast.PNullList cps.body >= 4);
      assert_bool
        "bounded mint asset lookup should compare policy and token keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded mint asset lookup should decode txInfo.mint"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_value_map_single_slots_skip_final_tails_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-value-map-single-slots.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 SCR-MINT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-MINT-VALUE-TOKENS OCCURS 1 TIMES.
05 MINT-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-mint-asset"
             USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-MINTED.
        ACCEPT.

END CONTRACT test-bounded-value-map-single-slots.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_value_map_single_slots.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"single-slot bounded value-map lookup should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single-slot bounded value-map policy scan should not tail after final slot"
        0
        (count_letcont_prefix "voab_pol_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single-slot bounded value-map token scan should not tail after final slot"
        0
        (count_letcont_prefix "voab_tok_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_value_map_multi_slots_keep_intermediate_tails_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-value-map-multi-slots.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 SCR-MINT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-MINT-VALUE-TOKENS OCCURS 2 TIMES.
05 MINT-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-mint-asset"
             USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-MINTED.
        ACCEPT.

END CONTRACT test-bounded-value-map-multi-slots.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_value_map_multi_slots.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"multi-slot bounded value-map lookup should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two-policy bounded value-map scan should tail only between slots"
        1
        (count_letcont_prefix "voab_pol_tail" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two-token bounded value-map scan should tail only between slots for each policy branch"
        2
        (count_letcont_prefix "voab_tok_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_indexed_input_asset_one_policy_bound_stops_after_first_slot_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-indexed-input-asset-one-policy-bound.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        ACCEPT.

END CONTRACT test-indexed-input-asset-one-policy-bound.
|} in
  match
    Parse.parse_string
      ~filename:"test_indexed_input_asset_one_policy_bound.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"one-policy indexed input asset lookup should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one-policy indexed input asset lookup should stop after first policy"
        0
        (count_letcont_prefix "voab_pol_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_indexed_input_asset_two_policy_bound_scans_second_slot_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-indexed-input-asset-two-policy-bound.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        ACCEPT.

END CONTRACT test-indexed-input-asset-two-policy-bound.
|} in
  match
    Parse.parse_string
      ~filename:"test_indexed_input_asset_two_policy_bound.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"two-policy indexed input asset lookup should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two-policy indexed input asset lookup should scan the second policy slot"
        1
        (count_letcont_prefix "voab_pol_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_mint_asset_value_without_bounds_keeps_value_walkers_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-mint-asset-value-missing-bounds.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 FILLER PIC X(1).
05 MINT-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-mint-asset"
             USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-MINTED.
        ACCEPT.

END CONTRACT test-mint-asset-value-missing-bounds.
|} in
  match Parse.parse_string
          ~filename:"test_mint_asset_value_missing_bounds.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"missing mint value-map bounds should retain recursive value walkers"
        2
        (count_builtin "fix" cps.body);
      assert_bool
        "missing mint value-map bounds should still decode txInfo.mint"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_indexed_input_output_asset_values_use_bounded_maps_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-indexed-asset-values.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-FUNCTION-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-FUNCTION-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        MOVE FUNCTION VALUE-OF-INPUT-ASSET(
             0,
             EXPECTED-POLICY-ID OF SPEND-REDEEMER,
             EXPECTED-ASSET-NAME OF SPEND-REDEEMER)
             TO WS-FUNCTION-INPUT-ASSET.
        MOVE FUNCTION VALUE-OF-OUTPUT-ASSET(
             0,
             EXPECTED-POLICY-ID OF SPEND-REDEEMER,
             EXPECTED-ASSET-NAME OF SPEND-REDEEMER)
             TO WS-FUNCTION-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-bounded-indexed-asset-values.
|} in
  match Parse.parse_string ~filename:"test_bounded_indexed_asset_values.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded indexed asset lookups should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded indexed asset lookups should access input/output lists"
        (contains_primop Cps_ast.PUnListData cps.body);
      assert_bool
        "bounded indexed asset lookups should decode tx output values"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_bool
        "bounded indexed asset lookups should compare policy and token keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded indexed non-lovelace lookups should use bounded asset map scans"
        (count_letcont_prefix "voab" cps.body > 0)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_repeated_indexed_asset_values_cache_pair_lists_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-repeated-indexed-asset-value-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 "" ""
             RETURNING WS-INPUT-LOVELACE.
        CALL "value-of-input-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        CALL "value-of-output-asset"
             USING 0 "" ""
             RETURNING WS-OUTPUT-LOVELACE.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-repeated-indexed-asset-value-cache.
|} in
  match
    Parse.parse_string
      ~filename:"test_repeated_indexed_asset_value_cache.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"repeated input[0].value lookups should bind one pair-list cache"
        1
        (count_let_binding_prefix "via_cached_outer" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"repeated output[0].value lookups should bind one pair-list cache"
        1
        (count_let_binding_prefix "voa_cached_outer" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"cached input[0].value should be decoded once"
        1
        (count_letcont_param_prefix "via_outer_unmap" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"cached output[0].value should be decoded once"
        1
        (count_letcont_param_prefix "voa_outer_unmap" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"cached indexed lookups should not emit recursive walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"value-only repeats should not add TxOut field-list caches"
        0
        (count_let_binding_prefix "voa_cached_toflds" cps.body
         + count_let_binding_prefix "via_cached_toflds" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_repeated_indexed_asset_values_cache_linkage_keys_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-repeated-indexed-asset-key-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-repeated-indexed-asset-key-cache.
|} in
  match
    Parse.parse_string
      ~filename:"test_repeated_indexed_asset_key_cache.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"repeated linkage policy key should bind one first-use cache"
        1
        (count_let_binding_prefix "link_cached_expected_policy_id" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"repeated linkage asset key should bind one first-use cache"
        1
        (count_let_binding_prefix "link_cached_expected_asset_name" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"linkage key caches should not add recursive walkers"
        0
        (count_builtin "fix" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_repeated_bounded_asset_values_share_lookup_function_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-repeated-bounded-asset-lookup-function.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-repeated-bounded-asset-lookup-function.
|} in
  match
    Parse.parse_string
      ~filename:"test_repeated_bounded_asset_lookup_function.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"repeated bounded asset lookups should bind one shared function"
        1
        (count_let_binding_prefix "voab_lookup_fn" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"shared bounded lookup function should be applied at both sites"
        2
        (count_app_callee_prefix "voab_lookup_fn" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"policy scan body should be emitted once for the shared function"
        2
        (count_letcont_prefix "voab_pol_null" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_single_bounded_asset_value_does_not_share_lookup_function_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-single-bounded-asset-lookup-function.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-single-bounded-asset-lookup-function.
|} in
  match
    Parse.parse_string
      ~filename:"test_single_bounded_asset_lookup_function.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"single bounded lookup should remain open-coded"
        0
        (count_let_binding_prefix "voab_lookup_fn" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single bounded lookup should still emit the bounded scan"
        2
        (count_letcont_prefix "voab_pol_null" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_asset_values_with_different_bounds_do_not_share_function_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-asset-lookup-different-bounds.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-bounded-asset-lookup-different-bounds.
|} in
  match
    Parse.parse_string
      ~filename:"test_bounded_asset_lookup_different_bounds.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded lookups with different declared limits must not share"
        0
        (count_let_binding_prefix "voab_lookup_fn" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"different bounds should keep both policy scan shapes"
        3
        (count_letcont_prefix "voab_pol_null" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_repeated_linkage_record_siblings_cache_fields_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-repeated-linkage-record-field-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-A PIC S9(18) USAGE COMP-5.
   10 EXPECTED-B PIC S9(18) USAGE COMP-5.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        IF WS-A IS NOT EQUAL TO EXPECTED-A
           REJECT
        END-IF.
        IF WS-B IS NOT EQUAL TO EXPECTED-B
           REJECT
        END-IF.
        ACCEPT.

END CONTRACT test-repeated-linkage-record-field-cache.
|} in
  match
    Parse.parse_string
      ~filename:"test_repeated_linkage_record_field_cache.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"sibling linkage fields should share one record field-list cache"
        1
        (count_let_binding_prefix
           "link_fields_cached_spend_redeemer"
           cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_single_linkage_record_field_does_not_cache_fields_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-single-linkage-record-field-no-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-A PIC S9(18) USAGE COMP-5.
   10 EXPECTED-B PIC S9(18) USAGE COMP-5.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        IF WS-A IS NOT EQUAL TO EXPECTED-A
           REJECT
        END-IF.
        ACCEPT.

END CONTRACT test-single-linkage-record-field-no-cache.
|} in
  match
    Parse.parse_string
      ~filename:"test_single_linkage_record_field_no_cache.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"single linkage field use should not add a record field-list cache"
        0
        (count_let_binding_prefix
           "link_fields_cached_spend_redeemer"
           cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_short_circuit_linkage_field_does_not_cache_fields_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-short-circuit-linkage-record-field-no-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-GUARD PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-A PIC S9(18) USAGE COMP-5.
   10 EXPECTED-B PIC S9(18) USAGE COMP-5.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        IF WS-GUARD IS EQUAL TO 1
           AND WS-A IS NOT EQUAL TO EXPECTED-A
           REJECT
        END-IF.
        IF WS-B IS NOT EQUAL TO EXPECTED-B
           REJECT
        END-IF.
        ACCEPT.

END CONTRACT test-short-circuit-linkage-record-field-no-cache.
|} in
  match
    Parse.parse_string
      ~filename:"test_short_circuit_linkage_record_field_no_cache.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:
          "field use behind AND short-circuit should not hoist record cache"
        0
        (count_let_binding_prefix
           "link_fields_cached_spend_redeemer"
           cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_single_indexed_asset_value_does_not_cache_pair_list_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-single-indexed-asset-value-no-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-single-indexed-asset-value-no-cache.
|} in
  match
    Parse.parse_string
      ~filename:"test_single_indexed_asset_value_no_cache.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"single-use indexed value lookup should not add a pair-list cache"
        0
        (count_let_binding_prefix "voa_cached_outer" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single-use indexed value lookup should still decode its value map"
        1
        (count_letcont_param_prefix "voa_outer_unmap" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single-use linkage asset keys should not add first-use caches"
        0
        (count_let_binding_prefix "link_cached_expected_policy_id" cps.body
         + count_let_binding_prefix "link_cached_expected_asset_name" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_indexed_output_value_then_assert_caches_txout_fields_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-indexed-output-value-assert-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-output-asset"
             USING 0 "" ""
             RETURNING WS-OUTPUT-LOVELACE.
        ASSERT OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT.
        ACCEPT.

END CONTRACT test-indexed-output-value-assert-cache.
|} in
  match
    Parse.parse_string
      ~filename:"test_indexed_output_value_assert_cache.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"value followed by output assertion should bind one TxOut field-list cache"
        1
        (count_let_binding_prefix "voa_cached_toflds" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"cached output TxOut fields should be decoded once"
        1
        (count_letcont_param_prefix "voa_out_fields" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single indexed value plus assertion should not add a value-map cache"
        0
        (count_let_binding_prefix "voa_cached_outer" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single output script assertion should not build a selected credential cache"
        0
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single output script assertion should keep the local credential tag check"
        1
        (count_letcont_param_prefix "ash_pc_pair" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single output script assertion should not use cached credential equality"
        0
        (count_letcont_param_prefix "ash_cred_eq" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_repeated_output_script_assert_reuses_selected_credential_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-output-script-assert-selected-credential.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-COUNT.
        ASSERT OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT.
        ACCEPT.

END CONTRACT test-output-script-assert-selected-credential.
|} in
  match
    Parse.parse_string
      ~filename:"test_output_script_assert_selected_credential.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"repeated output script assertion should build one selected credential cache"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output script count should reuse the selected credential cache"
        0
        (count_letcont_param_prefix "cto_bound_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"cached output script assertion should skip local credential destructuring"
        0
        (count_letcont_param_prefix "ash_pc_pair" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"cached output script assertion should compare whole credentials"
        1
        (count_letcont_param_prefix "ash_cred_eq" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_exact_output_count_guard_proves_following_script_assert_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-output-count-proves-script-assert.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "bad continuation"
        END-IF.
        ASSERT OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT.
        ACCEPT.

END CONTRACT test-output-count-proves-script-assert.
|} in
  match
    Parse.parse_string
      ~filename:"test_output_count_proves_script_assert.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"exact count guard should reuse one selected credential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"exact count guard should not build a local output-count credential"
        0
        (count_letcont_param_prefix "cto_exact_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"proven output script assertion should skip local credential destructuring"
        0
        (count_letcont_param_prefix "ash_pc_pair" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"proven output script assertion should skip cached credential equality"
        0
        (count_letcont_param_prefix "ash_cred_eq" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"proven script-only assertion should not bind an unused TxOut field cache"
        0
        (count_letcont_param_prefix "voa_cached_toflds" cps.body
         + count_let_binding_prefix "voa_cached_toflds" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_count_guard_does_not_prove_multislot_script_assert_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-output-count-multislot-keeps-script-assert.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "bad continuation"
        END-IF.
        ASSERT OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT.
        ACCEPT.

END CONTRACT test-output-count-multislot-keeps-script-assert.
|} in
  match
    Parse.parse_string
      ~filename:"test_output_count_multislot_keeps_script_assert.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"multi-slot count guard should still build one selected credential"
        1
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"multi-slot count guard should not prove output 0's script hash"
        1
        (count_letcont_param_prefix "ash_cred_eq" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_count_guard_does_not_prove_mutable_hash_assert_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-output-count-mutable-hash-keeps-script-assert.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-SCRIPT-HASH PIC X(56) USAGE SCRIPT-HASH.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING EXPECTED-SCRIPT-HASH
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "bad continuation"
        END-IF.
        ASSERT OUTPUT 0 AT SCRIPT-HASH EXPECTED-SCRIPT-HASH.
        ACCEPT.

END CONTRACT test-output-count-mutable-hash-keeps-script-assert.
|} in
  match
    Parse.parse_string
      ~filename:"test_output_count_mutable_hash_keeps_script_assert.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"non-selected script hash should not build a selected credential"
        0
        (count_letcont_param_prefix "selected_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"non-selected count guard should keep its local credential"
        1
        (count_letcont_param_prefix "cto_exact1_script_cred" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"non-selected count guard should not prove the later assertion"
        1
        (count_letcont_param_prefix "ash_pc_pair" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"non-selected assertion should reuse the count guard's TxOut fields"
        1
        (count_letcont_param_prefix "voa_cached_toflds" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_exact_output_count_guard_keeps_continuing_datum_assertion_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-output-count-proves-continuing-script-only.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 NEW-AMOUNT PIC S9(18) USAGE COMP-5.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 OWNER-PKH PIC X(28) USAGE PKH.
   15 AMOUNT PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "bad continuation"
        END-IF.
        ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT
           HAS-DATUM FROM SPEND-DATUM
              REPLACING AMOUNT BY NEW-AMOUNT
           BECAUSE "bad continuation datum".
        ACCEPT.

END CONTRACT test-output-count-proves-continuing-script-only.
|} in
  match
    Parse.parse_string
      ~filename:"test_output_count_proves_continuing_script_only.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"proven continuing output should skip script credential equality"
        0
        (count_letcont_param_prefix "ash_cred_eq" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"continuing output should still build and compare the expected datum"
        1
        (count_let_binding_prefix "adatum_tag" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:
          "final continuing datum clause should avoid an extra sequence binder"
        1
        (count_let_binding_prefix "assert_unit" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"continuing output should reuse fields decoded by the exact count guard"
        1
        (count_letcont_param_prefix "voa_cached_toflds" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"continuing output should not re-decode output fields after the guard"
        0
        (count_letcont_param_prefix "voa_out_fields" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_continuing_datum_clause_sequences_following_value_clause_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-continuing-datum-sequences-value.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 NEW-AMOUNT PIC S9(18) USAGE COMP-5.
   10 EXPECTED-LOVELACE PIC S9(18) USAGE LOVELACE.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 OWNER-PKH PIC X(28) USAGE PKH.
   15 AMOUNT PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "bad continuation"
        END-IF.
        ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT
           HAS-DATUM FROM SPEND-DATUM
              REPLACING AMOUNT BY NEW-AMOUNT
           HAS-VALUE "" "" IS EXPECTED-LOVELACE.
        ACCEPT.

END CONTRACT test-continuing-datum-sequences-value.
|} in
  match
    Parse.parse_string
      ~filename:"test_continuing_datum_sequences_value.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"datum clause followed by value clause should keep sequencing binders"
        2
        (count_let_binding_prefix "assert_unit" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_exact_input_count_guard_caches_following_value_fields_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-input-count-caches-following-value.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "bad spend"
        END-IF.
        CALL "value-of-input-asset"
             USING 0 "" ""
             RETURNING WS-LOVELACE.
        ACCEPT.

END CONTRACT test-input-count-caches-following-value.
|} in
  match
    Parse.parse_string
      ~filename:"test_input_count_caches_following_value.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"exact input guard should keep the empty-list rejection check"
        1
        (count_letcont_param_prefix "cti_exact1_empty" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"exact input guard should bind one reusable TxOut field cache"
        1
        (count_letcont_param_prefix "via_cached_toflds" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"following input value lookup should not re-decode resolved fields"
        0
        (count_letcont_param_prefix "via_out_fields" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_exact_input_count_guard_skips_unused_field_cache_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-input-count-skips-unused-cache.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "bad spend"
        END-IF.
        ACCEPT.

END CONTRACT test-input-count-skips-unused-cache.
|} in
  match
    Parse.parse_string
      ~filename:"test_input_count_skips_unused_cache.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"script-only input count guard should not bind an unused field cache"
        0
        (count_letcont_param_prefix "via_cached_toflds" cps.body
         + count_let_binding_prefix "via_cached_toflds" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_input_count_guard_keeps_multislot_value_decode_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-input-count-multislot-keeps-value-decode.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script"
             USING POOL-SCRIPT
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "bad spend"
        END-IF.
        CALL "value-of-input-asset"
             USING 0 "" ""
             RETURNING WS-LOVELACE.
        ACCEPT.

END CONTRACT test-input-count-multislot-keeps-value-decode.
|} in
  match
    Parse.parse_string
      ~filename:"test_input_count_multislot_keeps_value_decode.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"multi-slot count guard should not bind exact-one field cache"
        0
        (count_letcont_param_prefix "via_cached_toflds" cps.body
         + count_let_binding_prefix "via_cached_toflds" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"multi-slot following input value lookup should decode fields itself"
        1
        (count_letcont_param_prefix "via_out_fields" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* Pins what the V3 preamble costs, so [count_user_primop] cannot silently
   absorb a change to it. If the preamble gains or loses a check, this is the
   one test that fails, and it says so directly. The shape-independence
   claim is checked too: a context with OCCURS 10 TIMES must cost the same
   preamble as a single-FILLER one, since the preamble validates the outer
   ScriptContext rather than the declared fields. *)
let test_v3_preamble_primop_baseline _ =
  (* 8 historical + 4 from the lane-48 Spending TxOutRef payload check
     (the TxOutRef kind, the tag, and the two field kinds). Lane 57
     removes the fifth, the Constr-kind probe dominated by the outer
     require_ledger_kind on the same var (one PEq). The null-check
     count below gains 3 from the same check: the 2-field TxOutRef
     constructor is walked with an explicit null test per position
     (2 steps + the end-of-list test), so no short or long list
     reaches a TailList fault. Lane 95 adds the datum-ignoring
     Maybe dispatch to the measured (non-reader FILLER) baseline: one
     more tag compare (Nothing vs Just, +1 PEq). Lane 95 r2 N2
     reshapes the dispatch list-case-first: fields-empty plus
     tail-empty (2 PNullList, same as the reader's explicit arity
     walk), one fewer null test than the tag-first shape's 3. *)
  assert_equal ~printer:string_of_int
    ~msg:"V3 preamble equality checks" 13
    (v3_preamble_primop_count Cps_ast.PEq);
  assert_equal ~printer:string_of_int
    ~msg:"V3 preamble null checks" 29
    (v3_preamble_primop_count Cps_ast.PNullList);
  let bounded_shape =
    Str.global_replace
      (Str.regexp_string "05 SPEND-TRANSACTION.\n   10 FILLER PIC X(1).\n")
      "05 SPEND-TRANSACTION.\n   10 SCR-SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 10 TIMES.\n      15 SCR-SIGNATORY-PKH PIC X(56).\n"
      v3_preamble_baseline_source
  in
  (* Without this the test would pass vacuously if the substitution missed:
     bounded_shape would just be the baseline again, and 4 = 4 would prove
     nothing about shape independence. *)
  assert_bool "bounded shape substitution actually applied"
    (bounded_shape <> v3_preamble_baseline_source);
  match
    Parse.parse_string ~filename:"v3_preamble_bounded.cabol" bounded_shape
  with
  | Ok prog ->
      let body = (Cir_fixture.lower prog).body in
      (* Same count as the baseline pin above (and the lane-95
         dispatch, also shape-independent): the preamble validates
         the outer ScriptContext rather than the declared fields. *)
      assert_equal ~printer:string_of_int
        ~msg:"V3 preamble is independent of the declared context shape" 29
        (count_primop Cps_ast.PNullList body)
  | Error err ->
      assert_failure
        ("v3 preamble bounded shape failed to parse: " ^ Parse.format_error err)

let test_not_equal_reject_guard_uses_direct_equality_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-not-equal-reject-direct-equality.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 1.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 2.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        IF WS-A IS NOT EQUAL TO WS-B
           REJECT BECAUSE "mismatch"
        END-IF.
        ACCEPT.

END CONTRACT test-not-equal-reject-direct-equality.
|} in
  match
    Parse.parse_string
      ~filename:"test_not_equal_reject_direct_equality.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"direct reject guard should compare equality once"
        1
        (count_user_primop Cps_ast.PEq cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"direct reject guard should not materialize a NotEqual boolean"
        0
        (count_let_binding_prefix "eq_result" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_not_equal_non_reject_keeps_boolean_inversion_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-not-equal-non-reject-keeps-bool.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 1.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 2.
77 WS-FLAG PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        IF WS-A IS NOT EQUAL TO WS-B
           MOVE 1 TO WS-FLAG
        END-IF.
        ACCEPT.

END CONTRACT test-not-equal-non-reject-keeps-bool.
|} in
  match
    Parse.parse_string
      ~filename:"test_not_equal_non_reject_keeps_bool.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"non-reject NotEqual should still produce a boolean value"
        1
        (count_let_binding_prefix "eq_result" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_not_equal_reject_with_else_keeps_boolean_inversion_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-not-equal-reject-with-else-keeps-bool.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 1.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 2.
77 WS-FLAG PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        IF WS-A IS NOT EQUAL TO WS-B
           REJECT BECAUSE "mismatch"
        ELSE
           MOVE 1 TO WS-FLAG
        END-IF.
        ACCEPT.

END CONTRACT test-not-equal-reject-with-else-keeps-bool.
|} in
  match
    Parse.parse_string
      ~filename:"test_not_equal_reject_with_else_keeps_bool.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"reject IF with ELSE should keep normal NotEqual condition"
        1
        (count_let_binding_prefix "eq_result" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_indexed_asset_value_caches_are_per_index_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-indexed-asset-value-cache-per-index.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTPUT-0-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-OUTPUT-1-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-OUTPUT-0-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-1-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-output-asset"
             USING 0 "" ""
             RETURNING WS-OUTPUT-0-LOVELACE.
        CALL "value-of-output-asset"
             USING 1 "" ""
             RETURNING WS-OUTPUT-1-LOVELACE.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-0-ASSET.
        CALL "value-of-output-asset"
             USING 1 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-1-ASSET.
        ACCEPT.

END CONTRACT test-indexed-asset-value-cache-per-index.
|} in
  match
    Parse.parse_string
      ~filename:"test_indexed_asset_value_cache_per_index.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"output[0] and output[1] value lookups should use separate caches"
        2
        (count_let_binding_prefix "voa_cached_outer" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"output[0] and output[1] value maps should each decode once"
        2
        (count_letcont_param_prefix "voa_outer_unmap" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_indexed_input_output_lovelace_values_use_direct_lovelace_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-indexed-lovelace-values.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-OUTPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-FUNCTION-INPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-FUNCTION-OUTPUT-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 "" ""
             RETURNING WS-INPUT-LOVELACE.
        CALL "value-of-output-asset"
             USING 0 "" ""
             RETURNING WS-OUTPUT-LOVELACE.
        MOVE FUNCTION VALUE-OF-INPUT-ASSET(0, "", "")
             TO WS-FUNCTION-INPUT-LOVELACE.
        MOVE FUNCTION VALUE-OF-OUTPUT-ASSET(0, "", "")
             TO WS-FUNCTION-OUTPUT-LOVELACE.
        ACCEPT.

END CONTRACT test-indexed-lovelace-values.
|} in
  match Parse.parse_string ~filename:"test_indexed_lovelace_values.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"indexed lovelace lookups should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"indexed lovelace lookups should not use bounded asset map scans"
        0
        (count_letcont_prefix "voab" cps.body);
      assert_bool
        "indexed lovelace lookups should use the direct lovelace path"
        (count_letcont_prefix "lov" cps.body > 0);
      assert_bool
        "indexed lovelace lookups should still decode value maps"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"repeated indexed lovelace lookups should share one ADA Data key"
        1
        (count_letcont_param_prefix "ada" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"cached indexed input lovelace lookups should not rebuild ADA Data"
        0
        (count_letcont_param_prefix "via_lov_ada_data" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"cached indexed output lovelace lookups should not rebuild ADA Data"
        0
        (count_letcont_param_prefix "voa_lov_ada_data" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_single_indexed_lovelace_value_keeps_local_ada_data_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-single-indexed-lovelace-value.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-LOVELACE PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION VALUE-OF-OUTPUT-ASSET(0, "", "")
             TO WS-LOVELACE.
        ACCEPT.

END CONTRACT test-single-indexed-lovelace-value.
|} in
  match Parse.parse_string
          ~filename:"test_single_indexed_lovelace_value.cabol" code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"single indexed lovelace lookup should not allocate global ADA Data"
        0
        (count_letcont_param_prefix "ada" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"single indexed output lovelace lookup should keep local ADA Data"
        1
        (count_letcont_param_prefix "voa_lov_ada_data" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_asset_value_function_reject_guards_fuse_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-asset-value-function-guards.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-MINT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-MINT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 MINT-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION VALUE-OF-MINT-ASSET(
             CURRENT-POLICY-ID,
             EXPECTED-ASSET-NAME OF MINT-REDEEMER)
             TO WS-MINTED.
        IF WS-MINTED IS NOT EQUAL TO 1
           REJECT BECAUSE "bad mint"
        END-IF.
        MOVE FUNCTION VALUE-OF-INPUT-ASSET(
             0,
             EXPECTED-POLICY-ID OF MINT-REDEEMER,
             EXPECTED-ASSET-NAME OF MINT-REDEEMER)
             TO WS-INPUT-ASSET.
        IF WS-INPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad input"
        END-IF.
        MOVE FUNCTION VALUE-OF-OUTPUT-ASSET(
             0,
             EXPECTED-POLICY-ID OF MINT-REDEEMER,
             EXPECTED-ASSET-NAME OF MINT-REDEEMER)
             TO WS-OUTPUT-ASSET.
        IF WS-OUTPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad output"
        END-IF.
        ACCEPT.

END CONTRACT test-asset-value-function-guards.
|} in
  match Parse.parse_string ~filename:"test_asset_value_function_guards.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded asset-value function guards should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      List.iter
        (fun name ->
          assert_equal
            ~printer:string_of_int
            ~msg:
              (Printf.sprintf
                 "fused asset-value function guard should not rebind %s"
                 name)
            1
            (count_let_binding name cps.body))
        [ "WS-MINTED"; "WS-INPUT-ASSET"; "WS-OUTPUT-ASSET" ];
      assert_bool
        "fused asset-value function guards should compare asset keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "fused asset-value function guards should compare amounts"
        (contains_primop Cps_ast.PEq cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_asset_value_function_reject_guard_keeps_non_exact_guard_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-asset-value-function-non-exact-guard.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 SCR-MINT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-MINT-VALUE-TOKENS OCCURS 1 TIMES.
05 MINT-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION VALUE-OF-MINT-ASSET(
             CURRENT-POLICY-ID,
             EXPECTED-ASSET-NAME OF MINT-REDEEMER)
             TO WS-MINTED.
        IF WS-MINTED < 1
           REJECT BECAUSE "mint too small"
        END-IF.
        ACCEPT.

END CONTRACT test-asset-value-function-non-exact-guard.
|} in
  match Parse.parse_string
          ~filename:"test_asset_value_function_non_exact_guard.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "non-exact asset-value guard should keep the MOVE binding"
        (count_let_binding "WS-MINTED" cps.body > 1)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_asset_value_function_reject_guard_keeps_result_when_reused_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-asset-value-function-reused-guard.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-COPY PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 SCR-MINT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-MINT-VALUE-TOKENS OCCURS 1 TIMES.
05 MINT-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION VALUE-OF-MINT-ASSET(
             CURRENT-POLICY-ID,
             EXPECTED-ASSET-NAME OF MINT-REDEEMER)
             TO WS-MINTED.
        IF WS-MINTED IS NOT EQUAL TO 1
           REJECT BECAUSE "bad mint"
        END-IF.
        COMPUTE WS-COPY = WS-MINTED.
        ACCEPT.

END CONTRACT test-asset-value-function-reused-guard.
|} in
  match Parse.parse_string
          ~filename:"test_asset_value_function_reused_guard.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "reused asset-value result should keep the MOVE binding"
        (count_let_binding "WS-MINTED" cps.body > 1)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_compute_reject_guard_fuses_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-compute-reject-guard-fuses.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT PIC S9(18) USAGE COMP-5 VALUE 2.
77 WS-OUTPUT PIC S9(18) USAGE COMP-5 VALUE 3.
77 MINIMUM-TIP PIC S9(18) USAGE COMP-5 VALUE 1.
77 WS-REQUIRED PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        COMPUTE WS-REQUIRED = WS-INPUT + MINIMUM-TIP.
        IF WS-OUTPUT < WS-REQUIRED
           REJECT BECAUSE "tip too small"
        END-IF.
        ACCEPT.

END CONTRACT test-compute-reject-guard-fuses.
|} in
  match Parse.parse_string ~filename:"test_compute_reject_guard_fuses.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"fused compute reject guard should not rebind discarded result"
        1
        (count_let_binding "WS-REQUIRED" cps.body);
      assert_bool
        "fused compute reject guard should inline the arithmetic expression"
        (contains_primop Cps_ast.PAdd cps.body);
      assert_bool
        "fused compute reject guard should preserve the comparison"
        (contains_primop Cps_ast.PLt cps.body);
      assert_bool
        "fused compute reject guard should reject when comparison is true"
        (contains_if_then_error "tip too small" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_compute_reject_guard_keeps_nonmatching_condition_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-compute-reject-guard-nonmatching-condition.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT PIC S9(18) USAGE COMP-5 VALUE 2.
77 WS-OUTPUT PIC S9(18) USAGE COMP-5 VALUE 3.
77 MINIMUM-TIP PIC S9(18) USAGE COMP-5 VALUE 1.
77 WS-REQUIRED PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        COMPUTE WS-REQUIRED = WS-INPUT + MINIMUM-TIP.
        IF WS-OUTPUT < 99
           REJECT BECAUSE "output too small"
        END-IF.
        ACCEPT.

END CONTRACT test-compute-reject-guard-nonmatching-condition.
|} in
  match
    Parse.parse_string
      ~filename:"test_compute_reject_guard_nonmatching_condition.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "nonmatching compute reject guard should keep the COMPUTE binding"
        (count_let_binding "WS-REQUIRED" cps.body > 1)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_compute_reject_guard_keeps_result_when_reused_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-compute-reject-guard-reused-result.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT PIC S9(18) USAGE COMP-5 VALUE 2.
77 WS-OUTPUT PIC S9(18) USAGE COMP-5 VALUE 3.
77 MINIMUM-TIP PIC S9(18) USAGE COMP-5 VALUE 1.
77 WS-REQUIRED PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-COPY PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        COMPUTE WS-REQUIRED = WS-INPUT + MINIMUM-TIP.
        IF WS-OUTPUT < WS-REQUIRED
           REJECT BECAUSE "tip too small"
        END-IF.
        COMPUTE WS-COPY = WS-REQUIRED.
        ACCEPT.

END CONTRACT test-compute-reject-guard-reused-result.
|} in
  match
    Parse.parse_string
      ~filename:"test_compute_reject_guard_reused_result.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "reused compute reject guard should keep the COMPUTE binding"
        (count_let_binding "WS-REQUIRED" cps.body > 1)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_indexed_input_output_asset_values_without_bounds_keep_value_walkers_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-indexed-asset-values-missing-bounds.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        ACCEPT.

END CONTRACT test-indexed-asset-values-missing-bounds.
|} in
  match Parse.parse_string
          ~filename:"test_indexed_asset_values_missing_bounds.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "missing indexed value-map bounds should retain recursive value walkers"
        (count_builtin "fix" cps.body >= 4);
      assert_bool
        "unbounded indexed lookups should still decode selected values"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_value_of_input_asset_rejects_non_literal_index_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-value-of-input-asset-nonliteral-index.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-INDEX PIC S9(18) USAGE COMP-5.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING EXPECTED-INDEX EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-ASSET.
        ACCEPT.

END CONTRACT test-value-of-input-asset-nonliteral-index.
|} in
  match Parse.parse_string
          ~filename:"test_value_of_input_asset_nonliteral_index.cabol"
          code
  with
  | Ok prog ->
      assert_raises
        (Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.InvalidCallUsage
              "value-of-input-asset N must be an integer literal"))
        (fun () -> ignore (Cir_fixture.lower prog))
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_continuing_output_lovelace_value_uses_bounded_outputs_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-continuing-output-lovelace-value.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 EXPECTED-LOVELACE PIC S9(18) USAGE LOVELACE.

PROCEDURE DIVISION.
    MAIN.
        ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT
           COUNT 1
           HAS-VALUE "" "" IS EXPECTED-LOVELACE.
        ACCEPT.

END CONTRACT test-bounded-continuing-output-lovelace-value.
|} in
  match Parse.parse_string
          ~filename:"test_bounded_continuing_output_lovelace_value.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded continuing lovelace value should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded continuing lovelace value should null-check declared output"
        (contains_primop Cps_ast.PNullList cps.body);
      assert_bool
        "bounded continuing lovelace value should decode value maps"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_bool
        "bounded continuing lovelace value should compare script hashes"
        (contains_primop Cps_ast.PEqualsData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_continuing_output_lovelace_value_without_bounds_keeps_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-continuing-output-lovelace-value.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 EXPECTED-LOVELACE PIC S9(18) USAGE LOVELACE.

PROCEDURE DIVISION.
    MAIN.
        ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT
           COUNT 1
           HAS-VALUE "" "" IS EXPECTED-LOVELACE.
        ACCEPT.

END CONTRACT test-unbounded-continuing-output-lovelace-value.
|} in
  match Parse.parse_string
          ~filename:"test_unbounded_continuing_output_lovelace_value.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:
          "unbounded continuing output should keep only the COUNT walker"
        1
        (count_builtin "fix" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_datum_from_keeps_qualified_linkage_data_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-output-datum-from-qualified-linkage-data.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 NEXT-PAYLOAD USAGE DATA.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 OWNER-PKH PIC X(28) USAGE PKH.
   15 PAYLOAD USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        ASSERT OUTPUT 0 HAS-DATUM FROM SPEND-DATUM
           REPLACING PAYLOAD BY NEXT-PAYLOAD OF SPEND-REDEEMER.
        ACCEPT.

END CONTRACT test-output-datum-from-qualified-linkage-data.
|} in
  match Parse.parse_string
          ~filename:"test_output_datum_from_qualified_linkage_data.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "datum-from should construct an expected datum"
        (contains_primop Cps_ast.PConstrData cps.body);
      assert_bool
        "datum-from should cons expected datum fields"
        (contains_primop Cps_ast.PMkCons cps.body);
      assert_bool
        "qualified linkage fields are already Data and must not be wrapped with BData"
        (not (contains_pbdata_wrapping_select cps.body))
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_datum_constr_literal_bytes_still_wraps_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-output-datum-constr-literal-bytes-wrap.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 OWNER-PKH PIC X(28) USAGE PKH.
   15 RAW-PAYLOAD USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        ASSERT OUTPUT 0 HAS-DATUM FROM SPEND-DATUM
           REPLACING OWNER-PKH BY "owner".
        ACCEPT.

END CONTRACT test-output-datum-constr-literal-bytes-wrap.
|} in
  match Parse.parse_string
          ~filename:"test_output_datum_constr_literal_bytes_wrap.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let located term = Cps_ast.TLocated (prog.environment.loc, term) in
      let wrappers =
        [ (fun term -> term); located; (fun term -> located (located term)) ]
      in
      let literal = Cps_ast.TValue (Cps_ast.VByteString (Bytes.of_string "owner")) in
      List.iter
        (fun wrap ->
          List.iter
            (fun wrap_operand ->
              let bytes = wrap_operand literal in
              assert_bool "PBData accepts a byte literal through locations"
                (contains_pbdata_wrapping_literal
                   (wrap (Cps_ast.TPrimApp (Cps_ast.PBData, [ bytes ], "k"))));
              List.iter
                (fun term ->
                  assert_bool "PBData literal check rejects wrong operation, arity or payload"
                    (not (contains_pbdata_wrapping_literal (wrap term))))
                [ Cps_ast.TPrimApp (Cps_ast.PIData, [ bytes ], "k");
                  Cps_ast.TPrimApp (Cps_ast.PBData, [], "k");
                  Cps_ast.TPrimApp (Cps_ast.PBData, [ bytes; bytes ], "k") ];
              List.iter
                (fun payload ->
                  assert_bool "PBData requires a byte literal operand"
                    (not (contains_pbdata_wrapping_literal
                      (wrap (Cps_ast.TPrimApp
                        (Cps_ast.PBData, [ wrap_operand payload ], "k"))))))
                [ Cps_ast.TValue (Cps_ast.VInt 1);
                  Cps_ast.TValue (Cps_ast.VString "owner");
                  Cps_ast.TVar "owner";
                  Cps_ast.TSelect (Cps_ast.TVar "ctx", "OWNER-PKH");
                  Cps_ast.TPrimApp (Cps_ast.PSha256, [ literal ], "k") ])
            wrappers)
        wrappers;
      assert_bool "compiled CPS retains its source location"
        (match cps.body with
         | Cps_ast.TLocated (loc, _) ->
             loc.filename = "test_output_datum_constr_literal_bytes_wrap.cabol"
         | _ -> false);
      assert_bool
        "literal bytes in datum constructors should still be wrapped as Data.B"
        (contains_pbdata_wrapping_literal cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_address_lovelace_call_uses_bounded_outputs_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-output-address-lovelace-call.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-PAYMENTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.
   15 PRICE-LOVELACE PIC S9(18) USAGE LOVELACE.

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-address-with-lovelace-at-least"
             USING SELLER-ADDRESS PRICE-LOVELACE
             RETURNING WS-PAYMENTS.
        ACCEPT.

END CONTRACT test-bounded-output-address-lovelace-call.
|} in
  match Parse.parse_string ~filename:"test_bounded_output_address_lovelace_call.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output-address lovelace helper should not emit a fix walker"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded output-address lovelace helper should null-check declared slots"
        (count_primop Cps_ast.PNullList cps.body >= 2);
      assert_bool
        "bounded output-address lovelace helper should compare full addresses"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded output-address lovelace helper should compare lovelace threshold"
        (contains_primop Cps_ast.PLte cps.body);
      assert_bool
        "bounded output-address lovelace helper should decode output values"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two bounded output-address count slots should tail only between slots"
        1
        (count_letcont_param_prefix "coal_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_bounded_output_address_lovelace_reject_guard_uses_exists_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-output-address-lovelace-guard.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-PAYMENTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.
   15 PRICE-LOVELACE PIC S9(18) USAGE LOVELACE.

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-address-with-lovelace-at-least"
             USING SELLER-ADDRESS PRICE-LOVELACE
             RETURNING WS-PAYMENTS.
        IF WS-PAYMENTS < 1
           REJECT BECAUSE "missing seller payment"
        END-IF.
        ACCEPT.

END CONTRACT test-bounded-output-address-lovelace-guard.
|} in
  match Parse.parse_string ~filename:"test_bounded_output_address_lovelace_guard.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded lovelace reject guard should not materialize an integer count"
        0
        (count_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded lovelace reject guard should not emit a fix walker"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded lovelace reject guard should compare full addresses"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded lovelace reject guard should compare lovelace threshold"
        (contains_primop Cps_ast.PLte cps.body);
      assert_bool
        "bounded lovelace reject guard should decode output values"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two bounded output-address exists slots should tail only between slots"
        1
        (count_letcont_param_prefix "coal_exists_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_address_lovelace_call_without_bounds_keeps_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-output-address-lovelace-call.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-PAYMENTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.
   15 PRICE-LOVELACE PIC S9(18) USAGE LOVELACE.

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-address-with-lovelace-at-least"
             USING SELLER-ADDRESS PRICE-LOVELACE
             RETURNING WS-PAYMENTS.
        ACCEPT.

END CONTRACT test-unbounded-output-address-lovelace-call.
|} in
  match Parse.parse_string ~filename:"test_unbounded_output_address_lovelace_call.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded output-address lovelace helper should keep recursive walker"
        1
        (count_builtin "fix" cps.body);
      assert_bool
        "unbounded output-address lovelace helper should null-check the walker and ADA maps"
        (count_primop Cps_ast.PNullList cps.body >= 3)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_address_asset_sum_uses_bounded_outputs_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-output-address-asset-sum-call.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-QUANTITY PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET  PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-at-address"
             USING SELLER-ADDRESS EXPECTED-POLICY EXPECTED-ASSET
             RETURNING WS-QUANTITY.
        ACCEPT.

END CONTRACT test-bounded-output-address-asset-sum-call.
|} in
  match Parse.parse_string
          ~filename:"test_bounded_output_address_asset_sum_call.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output-address asset sum should remove output and value walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded output-address asset sum should null-check declared outputs and value maps"
        (count_primop Cps_ast.PNullList cps.body >= 3);
      assert_bool
        "bounded output-address asset sum should compare full addresses and asset keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded output-address asset sum should decode output values"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:
          "one-slot output-address asset sum should not materialize an accumulator add"
        0
        (count_primop Cps_ast.PAdd cps.body);
      assert_bool
        "bounded non-lovelace output-address asset sum should use asset map scans"
        (count_letcont_prefix "voab" cps.body > 0);
      assert_equal
        ~printer:string_of_int
        ~msg:"one bounded output-address asset slot should not tail after its final add"
        0
        (count_letcont_param_prefix "soad_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_address_asset_sum_two_slots_keeps_accumulator_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-output-address-asset-sum-two-slots.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-QUANTITY PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET  PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-at-address"
             USING SELLER-ADDRESS EXPECTED-POLICY EXPECTED-ASSET
             RETURNING WS-QUANTITY.
        ACCEPT.

END CONTRACT test-bounded-output-address-asset-sum-two-slots.
|} in
  match Parse.parse_string
          ~filename:"test_bounded_output_address_asset_sum_two_slots.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"two-slot output-address asset sum should still avoid fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "two-slot output-address asset sum should keep the accumulator add"
        (contains_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two-slot output-address asset sum should tail only between slots"
        1
        (count_letcont_param_prefix "soad_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_address_lovelace_sum_uses_direct_lovelace_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-output-address-lovelace-sum-call.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-QUANTITY PIC S9(18) USAGE LOVELACE VALUE 0.
77 WS-FUNCTION-QUANTITY PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-at-address"
             USING SELLER-ADDRESS "" ""
             RETURNING WS-QUANTITY.
        MOVE FUNCTION SUM-OUTPUT-VALUE-AT-ADDRESS(
             SELLER-ADDRESS OF SPEND-DATUM, "", "")
             TO WS-FUNCTION-QUANTITY.
        ACCEPT.

END CONTRACT test-bounded-output-address-lovelace-sum-call.
|} in
  match Parse.parse_string
          ~filename:"test_bounded_output_address_lovelace_sum_call.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output-address lovelace sum should not emit fix walkers"
        0
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output-address lovelace sum should not use asset map scans"
        0
        (count_letcont_prefix "voab" cps.body);
      assert_bool
        "bounded output-address lovelace sum should use direct lovelace lookup"
        (count_letcont_prefix "lov" cps.body > 0);
      assert_bool
        "bounded output-address lovelace sum should compare full addresses"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded output-address lovelace sum should decode output values"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_bool
        "bounded output-address lovelace sum should add matching quantities"
        (contains_primop Cps_ast.PAdd cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"repeated output-address lovelace sums should share one ADA Data key"
        1
        (count_letcont_param_prefix "ada" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output-address lovelace sum should not rebuild ADA Data"
        0
        (count_letcont_param_prefix "soad_lov_bound_ada_data" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"one bounded output-address lovelace slot should not tail after its final add"
        0
        (count_letcont_param_prefix "soad_lov_bound_tail" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let nested_output_address_asset_sum_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-nested-output-address-asset-sum-call.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-QUANTITY PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 SOLD-ASSET.
      15 EXPECTED-POLICY PIC X(56) USAGE POLICY-ID.
      15 EXPECTED-ASSET  PIC X(64) USAGE ASSET-NAME.
   10 UNUSED-GROUP.
      15 UNUSED-FIELD PIC X(8).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-at-address"
             USING SELLER-ADDRESS
                   EXPECTED-POLICY OF SOLD-ASSET OF SPEND-REDEEMER
                   EXPECTED-ASSET OF SOLD-ASSET OF SPEND-REDEEMER
             RETURNING WS-QUANTITY.
        ACCEPT.

END CONTRACT test-nested-output-address-asset-sum-call.
|}

let test_nested_linkage_call_operands_keep_field_position_chain _ =
  match
    Parse.parse_string
      ~filename:"test_nested_output_address_asset_sum_call.cabol"
      nested_output_address_asset_sum_contract
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let field_info = Field_analysis.analyze_program prog cps in
      assert_equal
        ~printer:string_of_int_list_option
        ~msg:"nested policy field should retain group and leaf positions"
        (Some [0; 0])
        (Field_analysis.get_field_position_chain field_info "SPEND-REDEEMER"
           ["SOLD-ASSET"; "EXPECTED-POLICY"]);
      assert_equal
        ~printer:string_of_int_list_option
        ~msg:"nested token field should retain group and leaf positions"
        (Some [0; 1])
        (Field_analysis.get_field_position_chain field_info "SPEND-REDEEMER"
           ["SOLD-ASSET"; "EXPECTED-ASSET"]);
      assert_equal
        ~printer:string_of_int_list_option
        ~msg:"unused nested groups should still be filtered out"
        None
        (Field_analysis.get_field_position_chain field_info "SPEND-REDEEMER"
           ["UNUSED-GROUP"; "UNUSED-FIELD"])
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_multi_qualified_call_operands_remain_linkage_data_cps _ =
  match
    Parse.parse_string
      ~filename:"test_nested_output_address_asset_sum_call.cabol"
      nested_output_address_asset_sum_contract
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "explicit multi-qualified linkage operands are already Data"
        (not (contains_pbdata_wrapping_select cps.body));
      assert_bool
        "asset lookup should still compare Data keys"
        (contains_primop Cps_ast.PEqualsData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_address_asset_sum_without_value_bounds_keeps_value_walkers_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-output-address-asset-sum-no-value-bounds.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-QUANTITY PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET  PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-at-address"
             USING SELLER-ADDRESS EXPECTED-POLICY EXPECTED-ASSET
             RETURNING WS-QUANTITY.
        ACCEPT.

END CONTRACT test-bounded-output-address-asset-sum-no-value-bounds.
|} in
  match Parse.parse_string
          ~filename:"test_bounded_output_address_asset_sum_no_value_bounds.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded outputs without value bounds should keep exact value-map walkers"
        2
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded outputs without value bounds should still decode output values"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_address_asset_sum_without_bounds_keeps_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-output-address-asset-sum-call.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-QUANTITY PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET  PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-at-address"
             USING SELLER-ADDRESS EXPECTED-POLICY EXPECTED-ASSET
             RETURNING WS-QUANTITY.
        ACCEPT.

END CONTRACT test-unbounded-output-address-asset-sum-call.
|} in
  match Parse.parse_string
          ~filename:"test_unbounded_output_address_asset_sum_call.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded output-address asset sum should keep the output walker plus value lookups"
        3
        (count_builtin "fix" cps.body);
      assert_bool
        "unbounded output-address asset sum should still decode output values"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_output_address_lovelace_sum_without_bounds_keeps_output_walker_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-output-address-lovelace-sum-call.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-QUANTITY PIC S9(18) USAGE LOVELACE VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 SELLER-ADDRESS USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-at-address"
             USING SELLER-ADDRESS "" ""
             RETURNING WS-QUANTITY.
        ACCEPT.

END CONTRACT test-unbounded-output-address-lovelace-sum-call.
|} in
  match Parse.parse_string
          ~filename:"test_unbounded_output_address_lovelace_sum_call.cabol"
          code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded output-address lovelace sum should keep only the output walker"
        1
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded output-address lovelace sum should not use asset map walkers"
        0
        (count_letcont_prefix "lookup" cps.body);
      assert_bool
        "unbounded output-address lovelace sum should use direct lovelace lookup"
        (count_letcont_prefix "lov" cps.body > 0);
      assert_bool
        "unbounded output-address lovelace sum should decode output values"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_read_output_datum_field_uses_bounded_outputs_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-read-output-datum-field.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTPUT-BALANCE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "read-output-datum-field-int"
             USING POOL-SCRIPT 0
             RETURNING WS-OUTPUT-BALANCE.
        ACCEPT.

END CONTRACT test-bounded-read-output-datum-field.
|} in
  match Parse.parse_string ~filename:"test_bounded_read_output_datum_field.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded output datum reader should not emit a fix walker"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded output datum reader should null-check declared output slots"
        (count_primop Cps_ast.PNullList cps.body >= 2);
      assert_bool
        "bounded output datum reader should compare script hashes"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded output datum reader should inspect OutputDatum constructors"
        (contains_primop Cps_ast.PUnConstrData cps.body);
      assert_bool
        "bounded output datum reader should unwrap integer datum fields"
        (contains_primop Cps_ast.PUnIData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_read_output_datum_field_without_bounds_keeps_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-read-output-datum-field.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTPUT-BALANCE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "read-output-datum-field-int"
             USING POOL-SCRIPT 0
             RETURNING WS-OUTPUT-BALANCE.
        ACCEPT.

END CONTRACT test-unbounded-read-output-datum-field.
|} in
  match Parse.parse_string ~filename:"test_unbounded_read_output_datum_field.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded output datum reader should keep recursive walker"
        1
        (count_builtin "fix" cps.body);
      assert_bool
        "unbounded output datum reader should still decode datum fields"
        (contains_primop Cps_ast.PUnIData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_read_input_datum_field_uses_bounded_inputs_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-read-input-datum-field.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-BALANCE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "read-input-datum-field-int"
             USING POOL-SCRIPT 0
             RETURNING WS-INPUT-BALANCE.
        ACCEPT.

END CONTRACT test-bounded-read-input-datum-field.
|} in
  match Parse.parse_string ~filename:"test_bounded_read_input_datum_field.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded input datum reader should not emit a fix walker"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded input datum reader should null-check declared input slots"
        (count_primop Cps_ast.PNullList cps.body >= 2);
      assert_bool
        "bounded input datum reader should compare script hashes"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded input datum reader should inspect TxInInfo and OutputDatum constructors"
        (contains_primop Cps_ast.PUnConstrData cps.body);
      assert_bool
        "bounded input datum reader should unwrap integer datum fields"
        (contains_primop Cps_ast.PUnIData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_read_input_datum_field_without_bounds_keeps_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-read-input-datum-field.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-BALANCE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "read-input-datum-field-int"
             USING POOL-SCRIPT 0
             RETURNING WS-INPUT-BALANCE.
        ACCEPT.

END CONTRACT test-unbounded-read-input-datum-field.
|} in
  match Parse.parse_string ~filename:"test_unbounded_read_input_datum_field.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded input datum reader should keep recursive walker"
        1
        (count_builtin "fix" cps.body);
      assert_bool
        "unbounded input datum reader should still decode datum fields"
        (contains_primop Cps_ast.PUnIData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_read_reference_input_datum_field_uses_bounded_reference_inputs_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-read-reference-input-datum-field.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-ORACLE-VALUE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-REFERENCE-INPUTS FIELD-INDEX REFERENCE-INPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "read-reference-input-datum-field-int"
             USING POOL-SCRIPT 0
             RETURNING WS-ORACLE-VALUE.
        ACCEPT.

END CONTRACT test-bounded-read-reference-input-datum-field.
|} in
  match Parse.parse_string
          ~filename:"test_bounded_read_reference_input_datum_field.cabol"
          code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded reference input datum reader should not emit a fix walker"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded reference input datum reader should null-check declared reference inputs"
        (count_primop Cps_ast.PNullList cps.body >= 2);
      assert_bool
        "bounded reference input datum reader should compare script hashes"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded reference input datum reader should inspect TxInInfo and OutputDatum constructors"
        (contains_primop Cps_ast.PUnConstrData cps.body);
      assert_bool
        "bounded reference input datum reader should unwrap integer datum fields"
        (contains_primop Cps_ast.PUnIData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_read_reference_input_datum_field_without_bounds_keeps_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-read-reference-input-datum-field.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-ORACLE-VALUE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "read-reference-input-datum-field-int"
             USING POOL-SCRIPT 0
             RETURNING WS-ORACLE-VALUE.
        ACCEPT.

END CONTRACT test-unbounded-read-reference-input-datum-field.
|} in
  match Parse.parse_string
          ~filename:"test_unbounded_read_reference_input_datum_field.cabol"
          code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded reference input datum reader should keep recursive walker"
        1
        (count_builtin "fix" cps.body);
      assert_bool
        "unbounded reference input datum reader should still decode datum fields"
        (contains_primop Cps_ast.PUnIData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_read_reference_input_datum_field_data_uses_bounded_reference_inputs_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-read-reference-input-datum-field-data.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT ORACLE-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-ORACLE-DATA USAGE DATA.
77 WS-MATCH PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-REFERENCE-INPUTS FIELD-INDEX REFERENCE-INPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "read-reference-input-datum-field-data"
             USING ORACLE-SCRIPT 0
             RETURNING WS-ORACLE-DATA.
        CALL "data-equals"
             USING WS-ORACLE-DATA WS-ORACLE-DATA
             RETURNING WS-MATCH.
        ACCEPT.

END CONTRACT test-bounded-read-reference-input-datum-field-data.
|} in
  match Parse.parse_string
          ~filename:"test_bounded_read_reference_input_datum_field_data.cabol"
          code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded reference input datum data reader should not emit a fix walker"
        0
        (count_builtin "fix" cps.body);
      assert_bool
        "bounded reference input datum data reader should null-check declared reference inputs"
        (count_primop Cps_ast.PNullList cps.body >= 2);
      assert_bool
        "bounded reference input datum data reader should compare script hashes and raw data"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"raw reference input datum reader should not unwrap integer data"
        0
        (count_primop Cps_ast.PUnIData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"raw reference input datum reader should not unwrap bytes data"
        0
        (count_primop Cps_ast.PUnBData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_read_reference_input_datum_field_data_without_bounds_keeps_recursive_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-unbounded-read-reference-input-datum-field-data.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT ORACLE-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-ORACLE-DATA USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "read-reference-input-datum-field-data"
             USING ORACLE-SCRIPT 0
             RETURNING WS-ORACLE-DATA.
        ACCEPT.

END CONTRACT test-unbounded-read-reference-input-datum-field-data.
|} in
  match Parse.parse_string
          ~filename:"test_unbounded_read_reference_input_datum_field_data.cabol"
          code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded reference input datum data reader should keep recursive walker"
        1
        (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"raw unbounded reference input datum reader should not unwrap integer data"
        0
        (count_primop Cps_ast.PUnIData cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"raw unbounded reference input datum reader should not unwrap bytes data"
        0
        (count_primop Cps_ast.PUnBData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_nested_perform_keeps_linkage_accumulator_unwrapped_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-nested-perform-linkage-accumulator.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-TOTAL PIC 9(10).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 LOOP-DATUM.
   15 MAX-COUNT PIC 9(10).
   15 TOTAL PIC 9(10).

PROCEDURE DIVISION.
    MAIN.
        MOVE TOTAL TO WS-TOTAL.
        PERFORM VARYING I FROM 1 BY 1 UNTIL I > MAX-COUNT
            ADD I TO WS-TOTAL
        END-PERFORM.
        PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
            PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
                ADD J TO WS-TOTAL
            END-PERFORM
        END-PERFORM.
        ACCEPT.

END CONTRACT test-nested-perform-linkage-accumulator.
|} in
  match
    Parse.parse_string ~filename:"test_nested_perform_linkage_accumulator.cabol"
      code
  with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:
          "nested PERFORM must not decode an already-unwrapped linkage accumulator"
        2
        (count_user_primop Cps_ast.PUnIData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* ------------------------------------------------------------------
   V-C gap-closure value probes (WO-VC, gap-closure-2026-10-03).

   Every new CALL name ships (a) a positive lowering test with
   concrete primop assertions — bounded variants must NOT emit fix
   walkers, unbounded ones must — and (b) a malformed-use test
   asserting the located (file:line:col) diagnostic. *)

let rec vc_contains_terror msg = function
  | Cps_ast.TLocated (_, term) -> vc_contains_terror msg term
  | Cps_ast.TError m -> m = msg
  | Cps_ast.TPrimApp (_, args, _) ->
      List.exists (vc_contains_terror msg) args
  | Cps_ast.TLet (_, e1, e2) ->
      vc_contains_terror msg e1 || vc_contains_terror msg e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      vc_contains_terror msg e1 || vc_contains_terror msg e2
  | Cps_ast.TIf (c, t, f) ->
      vc_contains_terror msg c || vc_contains_terror msg t
      || vc_contains_terror msg f
  | Cps_ast.TApp (fn, args) ->
      vc_contains_terror msg fn || List.exists (vc_contains_terror msg) args
  | Cps_ast.TContApp (_, args) ->
      List.exists (vc_contains_terror msg) args
  | Cps_ast.TSelect (term, _) -> vc_contains_terror msg term
  | Cps_ast.THalt term -> vc_contains_terror msg term
  | Cps_ast.TConstr (_, fields) -> List.exists (vc_contains_terror msg) fields
  | Cps_ast.TCase (scrutinee, branches) ->
      vc_contains_terror msg scrutinee || List.exists (vc_contains_terror msg) branches
  | _ -> false

(** Assert that [code] transforms to a Located error with exactly
    [expected_msg] at [expected_line]:col_start of the parsed file
    (round-2 review F4: the column is part of the exact file:line:col
    position the located-diagnostic law demands). The pinned value is
    the RAW [col_start] field — 0-based, so the 8-space-indented CALL
    statements below pin 8; diagnostics PRINT it 1-based as
    file:line:col+1 (e.g. vc_malformed.cabol:18:9). *)
let vc_expect_located_error expected_msg expected_line expected_col code =
  match Parse.parse_string ~filename:"vc_malformed.cabol" code with
  | Ok prog ->
      (try
         ignore (Cir_fixture.lower prog);
         assert_failure ("expected located transform error: " ^ expected_msg)
       with
       | Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
           assert_equal ~printer:(fun s -> s) expected_msg msg;
           assert_equal ~printer:string_of_int expected_line
             loc.Cabol_common.Ast.line_start;
           assert_equal ~printer:string_of_int expected_col
             loc.Cabol_common.Ast.col_start;
           assert_bool "located diagnostic names the source file"
             (loc.Cabol_common.Ast.filename = "vc_malformed.cabol")
       | Cabol_cps.Transform_error.Error other ->
           assert_failure
             ("expected Located error, got: "
              ^ Cabol_cps.Transform_error.to_string other))
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_sum_output_value_of_asset_bounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-sum-out-asset-bnd.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-of-asset"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUT-ASSET.
        ACCEPT.

END CONTRACT test-vc-sum-out-asset-bnd.
|} in
  match Parse.parse_string ~filename:"test_vc_sum_out_asset_bnd.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded outputs side sum should not emit fix walkers"
        0 (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded outputs side sum should add one delta per declared slot"
        2 (count_user_primop Cps_ast.PAdd cps.body);
      assert_bool
        "bounded outputs side sum should compare policy and token keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "bounded outputs side sum should decode each slot's value map"
        (count_user_primop Cps_ast.PUnMapData cps.body >= 2);
      assert_bool
        "bounded outputs side sum should null-check declared slots"
        (count_user_primop Cps_ast.PNullList cps.body >= 8)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_sum_output_value_of_asset_unbounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-sum-out-asset-free.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-of-asset"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUT-ASSET.
        ACCEPT.

END CONTRACT test-vc-sum-out-asset-free.
|} in
  match Parse.parse_string ~filename:"test_vc_sum_out_asset_free.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "unbounded outputs side sum should keep a recursive walker"
        (count_builtin "fix" cps.body >= 1);
      assert_bool
        "unbounded outputs side sum should accumulate with addition"
        (contains_primop Cps_ast.PAdd cps.body);
      assert_bool
        "unbounded outputs side sum should compare asset keys"
        (contains_primop Cps_ast.PEqualsData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_sum_reference_input_value_of_asset_cps _ =
  let bounded = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-sum-ref-in-bnd.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-REF-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-REF-INPUTS FIELD-INDEX REFERENCE-INPUTS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-reference-input-value-of-asset"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-REF-ASSET.
        ACCEPT.

END CONTRACT test-vc-sum-ref-in-bnd.
|} in
  let unbounded = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-sum-ref-in-free.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-REF-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-reference-input-value-of-asset"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-REF-ASSET.
        ACCEPT.

END CONTRACT test-vc-sum-ref-in-free.
|} in
  let assert_bounded (cps : Cps_ast.program) =
    (* The side scan honors the declared OCCURS bound (one delta per
       slot, no side walker), but each per-slot asset lookup keeps its
       two-level map walkers: reference inputs have no declared
       value-map bound names, so [value_of_asset_lookup] walks the
       maps. *)
    assert_equal
      ~printer:string_of_int
      ~msg:"bounded reference-input sum should add one delta per slot"
      1 (count_user_primop Cps_ast.PAdd cps.body);
    assert_equal
      ~printer:string_of_int
      ~msg:"bounded reference-input sum keeps one outer and one inner \
            map walker per slot"
      2 (count_builtin "fix" cps.body);
    assert_bool
      "bounded reference-input sum should decode the reference-input list"
      (contains_primop Cps_ast.PUnListData cps.body);
    assert_bool
      "bounded reference-input sum should unwrap the TxInInfo wrapper"
      (contains_primop Cps_ast.PUnConstrData cps.body);
    assert_bool
      "bounded reference-input sum should compare asset keys"
      (contains_primop Cps_ast.PEqualsData cps.body)
  in
  let assert_unbounded (cps : Cps_ast.program) =
    assert_bool
      "unbounded reference-input sum should keep the side walker plus \
       the per-slot map walkers"
      (count_builtin "fix" cps.body >= 3);
    assert_bool
      "unbounded reference-input sum should accumulate with addition"
      (contains_primop Cps_ast.PAdd cps.body)
  in
  (match Parse.parse_string ~filename:"test_vc_sum_ref_in_bnd.cabol" bounded with
   | Ok prog -> assert_bounded (Cir_fixture.lower prog)
   | Error err ->
       assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err)));
  (match Parse.parse_string ~filename:"test_vc_sum_ref_in_free.cabol" unbounded with
   | Ok prog -> assert_unbounded (Cir_fixture.lower prog)
   | Error err ->
       assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err)))

let test_vc_side_lovelace_sums_bounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-side-lovelace-bnd.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-IN-LOV PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUT-LOV PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-lovelace"
             RETURNING WS-IN-LOV.
        CALL "sum-output-lovelace"
             RETURNING WS-OUT-LOV.
        ACCEPT.

END CONTRACT test-vc-side-lovelace-bnd.
|} in
  match Parse.parse_string ~filename:"test_vc_side_lovelace_bnd.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded side lovelace sums should not emit fix walkers"
        0 (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"two sides over two slots should add exactly four deltas"
        4 (count_user_primop Cps_ast.PAdd cps.body);
      assert_bool
        "lovelace reads should compare the empty ADA keys"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "lovelace reads should decode value maps"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_side_lovelace_sums_unbounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-side-lovelace-free.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-IN-LOV PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUT-LOV PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-input-lovelace"
             RETURNING WS-IN-LOV.
        CALL "sum-output-lovelace"
             RETURNING WS-OUT-LOV.
        ACCEPT.

END CONTRACT test-vc-side-lovelace-free.
|} in
  match Parse.parse_string ~filename:"test_vc_side_lovelace_free.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"two unbounded side lovelace sums should emit two walkers"
        2 (count_builtin "fix" cps.body);
      assert_bool
        "unbounded lovelace sums should accumulate with addition"
        (contains_primop Cps_ast.PAdd cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_count_side_at_script_with_asset_bounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-count-with-asset-bnd.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-CARRYING PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script-with-asset"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-CARRYING.
        ACCEPT.

END CONTRACT test-vc-count-with-asset-bnd.
|} in
  match Parse.parse_string ~filename:"test_vc_count_with_asset_bnd.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded with-asset census should not emit fix walkers"
        0 (count_builtin "fix" cps.body);
      assert_bool
        "with-asset census should build the script credential"
        (count_primop Cps_ast.PConstrData cps.body >= 1
         && count_primop Cps_ast.PMkCons cps.body >= 1
         && count_primop Cps_ast.PMkNilData cps.body >= 1);
      assert_bool
        "with-asset census should compare script hashes"
        (contains_primop Cps_ast.PEqualsData cps.body);
      assert_bool
        "with-asset census should decide presence with a quantity \
         comparison (0 < amount)"
        (count_user_primop Cps_ast.PLt cps.body >= 2);
      assert_equal
        ~printer:string_of_int
        ~msg:"with-asset census should add one per declared slot at most"
        2 (count_user_primop Cps_ast.PAdd cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_count_side_at_script_with_asset_unbounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-count-with-asset-free.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-CARRYING PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script-with-asset"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-CARRYING.
        ACCEPT.

END CONTRACT test-vc-count-with-asset-free.
|} in
  match Parse.parse_string ~filename:"test_vc_count_with_asset_free.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "unbounded with-asset census should keep a recursive walker"
        (count_builtin "fix" cps.body >= 1);
      assert_bool
        "unbounded with-asset census should decide presence with a \
         quantity comparison"
        (count_user_primop Cps_ast.PLt cps.body >= 1)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_count_inputs_at_script_with_asset_bounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-count-in-with-asset.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-CARRYING PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs-at-script-with-asset"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-CARRYING.
        ACCEPT.

END CONTRACT test-vc-count-in-with-asset.
|} in
  match Parse.parse_string ~filename:"test_vc_count_in_with_asset.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded inputs with-asset census should not emit fix walkers"
        0 (count_builtin "fix" cps.body);
      assert_bool
        "inputs with-asset census should unwrap the TxInInfo wrapper"
        (contains_primop Cps_ast.PUnConstrData cps.body);
      assert_bool
        "inputs with-asset census should decide presence with a \
         quantity comparison"
        (count_user_primop Cps_ast.PLt cps.body >= 2);
      assert_equal
        ~printer:string_of_int
        ~msg:"inputs with-asset census should add one per declared slot at most"
        2 (count_user_primop Cps_ast.PAdd cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_count_output_assets_bounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-count-out-assets.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-ASSET-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-output-assets"
             USING 0
             RETURNING WS-ASSET-COUNT.
        ACCEPT.

END CONTRACT test-vc-count-out-assets.
|} in
  match Parse.parse_string ~filename:"test_vc_count_out_assets.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded asset census should not emit fix walkers"
        0 (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded asset census should add once per outer and inner slot"
        6 (count_user_primop Cps_ast.PAdd cps.body);
      assert_bool
        "bounded asset census should decode the outer and inner maps"
        (count_user_primop Cps_ast.PUnMapData cps.body >= 2)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_count_output_assets_unbounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-count-out-assets-free.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-ASSET-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-output-assets"
             USING 0
             RETURNING WS-ASSET-COUNT.
        ACCEPT.

END CONTRACT test-vc-count-out-assets-free.
|} in
  match Parse.parse_string ~filename:"test_vc_count_out_assets_free.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"unbounded asset census should emit the inner and outer walkers"
        2 (count_builtin "fix" cps.body);
      assert_bool
        "unbounded asset census should decode maps"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_count_input_and_mint_assets_bounded_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-count-in-mint-assets.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-IN-ASSETS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-MINT-ASSETS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-MINT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-MINT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-input-assets"
             USING 0
             RETURNING WS-IN-ASSETS.
        CALL "count-mint-assets"
             RETURNING WS-MINT-ASSETS.
        ACCEPT.

END CONTRACT test-vc-count-in-mint-assets.
|} in
  match Parse.parse_string ~filename:"test_vc_count_in_mint_assets.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded input/mint asset censuses should not emit fix walkers"
        0 (count_builtin "fix" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"each bounded census over one outer/one inner slot adds twice"
        4 (count_user_primop Cps_ast.PAdd cps.body);
      assert_bool
        "mint asset census should decode txInfo.mint as a map"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_nth_input_asset_runtime_index_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-nth-in-asset.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-NTH-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 REQUESTED-INDEX PIC S9(18) USAGE COMP-5.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-nth-input-asset"
             USING REQUESTED-INDEX OF SPEND-REDEEMER
                   EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-NTH-ASSET.
        ACCEPT.

END CONTRACT test-vc-nth-in-asset.
|} in
  match Parse.parse_string ~filename:"test_vc_nth_in_asset.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "runtime-indexed input read should walk with a fix combinator"
        (count_builtin "fix" cps.body >= 1);
      assert_bool
        "runtime-indexed input read should decrement the index"
        (contains_primop Cps_ast.PSub cps.body);
      assert_bool
        "runtime-indexed input read should compare the index against zero"
        (contains_primop Cps_ast.PEq cps.body);
      assert_bool
        "runtime-indexed input read should unwrap the LINKAGE index field"
        (contains_primop Cps_ast.PUnIData cps.body);
      assert_bool
        "runtime-indexed input read should fail closed past the last input"
        (vc_contains_terror
           "value-of-nth-input-asset: input index out of range" cps.body);
      assert_bool
        "runtime-indexed input read should compare asset keys"
        (contains_primop Cps_ast.PEqualsData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_vc_nth_output_asset_runtime_index_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-nth-out-asset.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-IDX PIC S9(18) USAGE COMP-5 VALUE 1.
77 WS-NTH-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-nth-output-asset"
             USING WS-IDX EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-NTH-ASSET.
        ACCEPT.

END CONTRACT test-vc-nth-out-asset.
|} in
  match Parse.parse_string ~filename:"test_vc_nth_out_asset.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "runtime-indexed output read should walk with a fix combinator"
        (count_builtin "fix" cps.body >= 1);
      assert_bool
        "runtime-indexed output read should decrement the index"
        (contains_primop Cps_ast.PSub cps.body);
      assert_bool
        "runtime-indexed output read should fail closed past the last output"
        (vc_contains_terror
           "value-of-nth-output-asset: output index out of range" cps.body);
      assert_bool
        "runtime-indexed output read should decode each element's value map"
        (contains_primop Cps_ast.PUnMapData cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* Compile-level gate (round-2 review F2): every new CALL name must
   compile end-to-end through the FULL pipeline — the same
   Backend.Compile.compile_from_cps entry point
   [dune exec cabol -- compile] drives — in BOTH the unbounded and the
   bounded configuration. The transform-shape tests above cannot see
   backend well-formedness failures: the round-1 unbounded walkers
   passed them while [compile] rejected the program with [BE-CPS-WF]
   Free variable in CPS. Each test below is a minimal program per
   spelling; a regression that leaves any walker ill-formed fails
   here. *)
module Backend = Cabol_backend

let vc_expect_compiles ~label code =
  match Parse.parse_string ~filename:(label ^ ".cabol") code with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program ->
      let cps, _synthetic_locs =
        Cir_fixture.lower_with_locations program
      in
      let field_info = Field_analysis.analyze_program program cps in
      let input : Backend.Backend_input.t =
        { program = cps;
          source_files =
            [ { path = label ^ ".cabol"; content = Some code } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None }
      in
      let outcome =
        Backend.Compile.compile_from_cps
          (Backend.Backend_config.default ())
          input
      in
      (match outcome.artifacts with
       | Some _ -> ()
       | None ->
           assert_failure
             (Printf.sprintf "%s: compile failed: %s" label
                (String.concat "; "
                   (List.map Backend.Diagnostic.to_string
                      outcome.diagnostics))))

(* Shared minimal SPENDING contract template for the compile gate:
   [tx_section] is the SPEND-TRANSACTION body (a FILLER for the
   unbounded configuration, the matching OCCURS declarations for the
   bounded one), [redeemer] the SPEND-REDEEMER body, [main_body] the
   procedure paragraphs. [on_chain_io] adds the ON-CHAIN-IO SELECT
   SCRIPT-HASH declaration the at-script censuses need. *)
let vc_compile_program ~on_chain_io ~contract_id ~tx_section
    ~redeemer ~main_body =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
%s
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-RESULT PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
%s
05 SPEND-REDEEMER.
%s
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT %s.
|}
    contract_id
    (if on_chain_io then
       {|
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".|}
     else "")
    tx_section redeemer main_body contract_id

(* SPEND-TRANSACTION bodies: unbounded (fresh-contract default) and
   the bounded configurations — side OCCURS bounds, value-map OCCURS
   bounds, and both together, as the LINKAGE names them. *)
let vc_unbounded_tx = "   10 FILLER PIC X(1)."

let vc_bounded_outputs_tx =
  "   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES."

let vc_bounded_inputs_tx =
  "   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES."

let vc_bounded_ref_inputs_tx =
  "   10 SCR-REF-INPUTS FIELD-INDEX REFERENCE-INPUTS OCCURS 1 TIMES."

let vc_bounded_output_value_maps_tx =
  {|   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 2 TIMES.|}

let vc_bounded_input_value_maps_tx =
  {|   10 SCR-INPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 2 TIMES.|}

let vc_bounded_mint_value_maps_tx =
  {|   10 SCR-MINT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-MINT-VALUE-TOKENS OCCURS 2 TIMES.|}

let vc_bounded_outputs_value_tx =
  {|   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 2 TIMES.|}

let vc_bounded_inputs_value_tx =
  {|   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 2 TIMES.|}

(* SPEND-REDEEMER bodies. *)
let vc_redeemer_filler = "   10 FILLER PIC X(1)."

let vc_redeemer_policy_name =
  {|   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.|}

let vc_redeemer_nth =
  {|   10 REQUESTED-INDEX PIC S9(18) USAGE COMP-5.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.|}

(* The two at-script census probes take the script hash as an
   ON-CHAIN-IO SELECT SCRIPT-HASH name (already-Data passthrough) —
   the shape a real contract writes. *)
let vc_with_asset_program ~contract_id ~tx_section call_name =
  vc_compile_program ~on_chain_io:true ~contract_id ~tx_section
    ~redeemer:vc_redeemer_policy_name
    ~main_body:
      (Printf.sprintf
         {|        CALL "%s"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-RESULT.|}
         call_name)

let test_vc_compile_sum_output_value_of_asset _ =
  let call = {|
        CALL "sum-output-value-of-asset"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_sum_out_asset_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-out-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_policy_name ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_sum_out_asset_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-out-bnd"
       ~tx_section:vc_bounded_outputs_tx ~redeemer:vc_redeemer_policy_name
       ~main_body:call)

let test_vc_compile_sum_output_lovelace_empty_keys _ =
  let call = {|
        CALL "sum-output-value-of-asset"
             USING "" ""
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_sum_out_lov_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-out-lov-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_filler ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_sum_out_lov_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-out-lov-bnd"
       ~tx_section:vc_bounded_outputs_tx ~redeemer:vc_redeemer_filler ~main_body:call)

let test_vc_compile_sum_reference_input_value_of_asset _ =
  let call = {|
        CALL "sum-reference-input-value-of-asset"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_sum_ref_in_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-ref-in-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_policy_name ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_sum_ref_in_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-ref-in-bnd"
       ~tx_section:vc_bounded_ref_inputs_tx ~redeemer:vc_redeemer_policy_name
       ~main_body:call)

let test_vc_compile_sum_reference_input_lovelace_empty_keys _ =
  let call = {|
        CALL "sum-reference-input-value-of-asset"
             USING "" ""
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_sum_ref_lov_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-ref-lov-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_filler ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_sum_ref_lov_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-ref-lov-bnd"
       ~tx_section:vc_bounded_ref_inputs_tx ~redeemer:vc_redeemer_filler ~main_body:call)

let test_vc_compile_sum_input_lovelace _ =
  let call = {|
        CALL "sum-input-lovelace"
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_sum_in_lov_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-in-lov-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_filler ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_sum_in_lov_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-in-lov-bnd"
       ~tx_section:vc_bounded_inputs_tx ~redeemer:vc_redeemer_filler ~main_body:call)

let test_vc_compile_sum_output_lovelace _ =
  let call = {|
        CALL "sum-output-lovelace"
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_sum_out_lovp_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-out-lovp-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_filler ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_sum_out_lovp_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-sum-out-lovp-bnd"
       ~tx_section:vc_bounded_outputs_tx ~redeemer:vc_redeemer_filler ~main_body:call)

let test_vc_compile_count_outputs_at_script_with_asset _ =
  vc_expect_compiles ~label:"test_vc_compile_cwa_free"
    (vc_with_asset_program ~contract_id:"test-vc-compile-cwa-free"
       ~tx_section:vc_unbounded_tx
       "count-tx-outputs-at-script-with-asset");
  vc_expect_compiles ~label:"test_vc_compile_cwa_bnd"
    (vc_with_asset_program ~contract_id:"test-vc-compile-cwa-bnd"
       ~tx_section:vc_bounded_outputs_value_tx
       "count-tx-outputs-at-script-with-asset")

let test_vc_compile_count_inputs_at_script_with_asset _ =
  vc_expect_compiles ~label:"test_vc_compile_cwi_free"
    (vc_with_asset_program ~contract_id:"test-vc-compile-cwi-free"
       ~tx_section:vc_unbounded_tx
       "count-tx-inputs-at-script-with-asset");
  vc_expect_compiles ~label:"test_vc_compile_cwi_bnd"
    (vc_with_asset_program ~contract_id:"test-vc-compile-cwi-bnd"
       ~tx_section:vc_bounded_inputs_value_tx
       "count-tx-inputs-at-script-with-asset")

let test_vc_compile_count_output_assets _ =
  let call = {|
        CALL "count-output-assets"
             USING 0
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_cao_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-cao-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_filler ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_cao_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-cao-bnd"
       ~tx_section:vc_bounded_output_value_maps_tx
       ~redeemer:vc_redeemer_filler ~main_body:call)

let test_vc_compile_count_input_assets _ =
  let call = {|
        CALL "count-input-assets"
             USING 0
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_cai_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-cai-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_filler ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_cai_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-cai-bnd"
       ~tx_section:vc_bounded_input_value_maps_tx
       ~redeemer:vc_redeemer_filler ~main_body:call)

let test_vc_compile_count_mint_assets _ =
  let call = {|
        CALL "count-mint-assets"
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_cam_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-cam-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_filler ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_cam_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-cam-bnd"
       ~tx_section:vc_bounded_mint_value_maps_tx
       ~redeemer:vc_redeemer_filler ~main_body:call)

let test_vc_compile_value_of_nth_input_asset _ =
  let call = {|
        CALL "value-of-nth-input-asset"
             USING REQUESTED-INDEX OF SPEND-REDEEMER
                   EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_nth_in_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-nth-in-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_nth ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_nth_in_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-nth-in-bnd"
       ~tx_section:vc_bounded_inputs_value_tx ~redeemer:vc_redeemer_nth ~main_body:call)

let test_vc_compile_value_of_nth_output_asset _ =
  let call = {|
        CALL "value-of-nth-output-asset"
             USING REQUESTED-INDEX OF SPEND-REDEEMER
                   EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-RESULT.|} in
  vc_expect_compiles ~label:"test_vc_compile_nth_out_free"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-nth-out-free"
       ~tx_section:vc_unbounded_tx ~redeemer:vc_redeemer_nth ~main_body:call);
  vc_expect_compiles ~label:"test_vc_compile_nth_out_bnd"
    (vc_compile_program ~on_chain_io:false ~contract_id:"test-vc-compile-nth-out-bnd"
       ~tx_section:vc_bounded_outputs_value_tx ~redeemer:vc_redeemer_nth ~main_body:call)
(* Malformed-use diagnostics: every new probe refuses at transform
   time with a Located file:line:col error. *)
let test_vc_located_diagnostics _ =
  let malformed_call call_sentence = Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-vc-malformed.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-IDX PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT test-vc-malformed.
|} call_sentence in
  vc_expect_located_error
    "sum-output-value-of-asset requires (policy, name) and a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"sum-output-value-of-asset\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "sum-reference-input-value-of-asset requires (policy, name) and a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"sum-reference-input-value-of-asset\" USING WS-A.");
  vc_expect_located_error
    "sum-input-lovelace takes no USING params and requires a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"sum-input-lovelace\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "sum-output-lovelace takes no USING params and requires a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"sum-output-lovelace\" USING WS-A.");
  vc_expect_located_error
    "count-tx-outputs-at-script-with-asset requires (script-hash, policy, name) and a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"count-tx-outputs-at-script-with-asset\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "count-tx-inputs-at-script-with-asset requires (script-hash, policy, name) and a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"count-tx-inputs-at-script-with-asset\" USING WS-A WS-A.");
  vc_expect_located_error
    "count-output-assets N must be an integer literal"
    18 8
    (malformed_call
       "        CALL \"count-output-assets\" USING WS-IDX RETURNING WS-B.");
  vc_expect_located_error
    "count-input-assets requires (N : Integer) and a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"count-input-assets\" USING 0.");
  vc_expect_located_error
    "count-mint-assets takes no USING params and requires a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"count-mint-assets\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "value-of-nth-input-asset requires (index, policy, name) and a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"value-of-nth-input-asset\" USING WS-IDX WS-A.");
  vc_expect_located_error
    "value-of-nth-output-asset requires (index, policy, name) and a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"value-of-nth-output-asset\" USING WS-IDX WS-A RETURNING WS-B.")


(* ------------------------------------------------------------------ *)
(* M-C gap-closure value probes (WO-M-C): arithmetic beyond +/-.       *)
(*                                                                     *)
(* The COBOL word-form MOD desugars to the FUNCTION MOD-INTEGER tree;  *)
(* these probes pin what that shares with the * and / glyph operators: *)
(* - CPS: the word form lowers through PMod; / through PDiv; * through *)
(*   PMul (datum-driven operands, so the optimizer cannot fold them    *)
(*   away);                                                            *)
(* - codegen identity: A MOD B and FUNCTION MOD-INTEGER(A, B) compile  *)
(*   to byte-identical UPLC text;                                      *)
(* - sign semantics, evaluated on concrete inputs through the FULL     *)
(*   pipeline and the in-tree CEK reference (Cabol_backend             *)
(*   .Eval_reference): / is quotientInteger (truncates toward zero),   *)
(*   MOD is modInteger (Haskell mod, sign follows the divisor);        *)
(* - the zero-divisor law: a runtime zero divisor fails the script     *)
(*   (fail-closed), never a default value.                             *)
(*                                                                     *)
(* ScriptContext shape (Data fed to the compiled validator):           *)
(*   Constr 0 [ C; R; SCRIPT-INFO ]                                    *)
(*   C / R = Constr 0 [ B filler ]  (the FILLER PIC X(1) groups)       *)
(*   SCRIPT-INFO = Constr 0 [ D ] with D = Constr 0 [ I n; I d ]       *)
(*   for the LINKAGE datum fields D-N / D-D.                           *)
(* ------------------------------------------------------------------ *)

module Mc_uplc = Cabol_uplc.Uplc_ast
module Mc_cek = Cabol_backend.Eval_reference

let mc_arith_program computation =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-mc-arith.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-RATE PIC S9(18) USAGE COMP-5 VALUE 7.
77 WS-OUT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 D-N PIC S9(18) USAGE COMP-5.
   15 D-D PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
    MAIN.
%s
        GOBACK RETURNING WS-OUT.

END CONTRACT test-mc-arith.
|}
    computation

let mc_cond_program condition =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-mc-arith.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 D-N PIC S9(18) USAGE COMP-5.
   15 D-D PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
    MAIN.
        IF %s
           REJECT BECAUSE "condition fired"
        END-IF.
        ACCEPT.

END CONTRACT test-mc-arith.
|}
    condition

(* Compile through the FULL backend pipeline (the `cabol compile` entry
   point) and return the artifacts, whose [uplc_program] the CEK can
   evaluate. *)
let mc_compile_artifacts ~label code =
  match Parse.parse_string ~filename:(label ^ ".cabol") code with
  | Error err ->
      assert_failure (Printf.sprintf "%s: parse error: %s" label (Parse.format_error err))
  | Ok program ->
      let cps, _synthetic_locs = Cir_fixture.lower_with_locations program in
      let field_info = Field_analysis.analyze_program program cps in
      let input : Backend.Backend_input.t =
        { program = cps;
          source_files = [ { path = label ^ ".cabol"; content = Some code } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None }
      in
      let outcome =
        Backend.Compile.compile_from_cps (Backend.Backend_config.default ()) input
      in
      (match outcome.artifacts with
       | Some artifacts -> artifacts
       | None ->
           assert_failure
             (Printf.sprintf "%s: compile failed: %s" label
                (String.concat "; "
                   (List.map Backend.Diagnostic.to_string outcome.diagnostics))))

(* The exact Data the compiled V3 shape walk accepts, read off the
   destructuring sequence of a compiled probe (mulv.uplc):
   - ctx          = Constr 0 [txinfo; redeemer; scriptinfo]   (tag 0)
   - txinfo       = Constr 0 [f1 .. f16]                      (exactly 16
                     fields; the LINKAGE FILLERs drop them)
   - redeemer     = unused here; any Data
   - scriptinfo   = Constr 1 [txoutref; maybeDatum]           (tag 1 =
                     SPENDING)
   - maybeDatum   = Constr 0 [datum]                          (Just)
   - datum        = the LINKAGE D record: Constr 0 [D-N; D-D]  *)
let mc_ctx_data ~n ~d =
  let txinfo =
    (Mc_uplc.Constr (Z.zero, List.init 16 (fun _ -> Mc_uplc.I Z.zero)) : Mc_uplc.data)
  in
  let redeemer = Mc_uplc.I Z.zero in
  (* The spent outref is a ledger TxOutRef (Constr 0 [txid bytes;
     index]); a bare integer there is not ledger-buildable and the
     purpose gate rejects it. *)
  let scriptinfo =
    (Mc_uplc.Constr
      ( Z.of_int 1,
        [ Mc_uplc.Constr
            ( Z.zero,
              [ Mc_uplc.B (Bytes.of_string "txid"); Mc_uplc.I Z.zero ] );
          Mc_uplc.Constr
            ( Z.zero,
              [ Mc_uplc.Constr
                  (Z.zero, [ Mc_uplc.I (Z.of_int n); Mc_uplc.I (Z.of_int d) ]) ] ) ] ) : Mc_uplc.data)
  in
  Mc_uplc.Data ((Mc_uplc.Constr (Z.zero, [ txinfo; redeemer; scriptinfo ]) : Mc_uplc.data))

(* Compile [code], feed the ScriptContext Data, evaluate with the CEK,
   and assert the program halts on the exact integer [expected]. *)
let mc_eval_integer ~label ~n ~d ~expected code =
  let artifacts = mc_compile_artifacts ~label code in
  match Mc_cek.run_applied artifacts.uplc_program [ mc_ctx_data ~n ~d ] with
  | Mc_cek.Success (Mc_cek.VConst (Mc_uplc.Integer z)) ->
      assert_equal
        ~printer:Z.to_string ~msg:(label ^ ": computed value")
        (Z.of_int expected) z
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected Success Integer %d, got %s" label expected
           (Mc_cek.string_of_outcome other))

(* R4PI (residual-closure 2026-10-13, positional-io lane): concrete-case
   evaluation of the runtime-indexed positional probes through the FULL
   pipeline + the in-tree reference CEK. The index is datum-carried (the
   CBL-32 scenario: the index originates in script data), the
   inputs/outputs lists carry chain-shaped TxOuts with Map Values, and
   the empty-policy/empty-name literals read each element's lovelace
   (the CBL-31 convention). Value-level law: exact halt integer on the
   accept path, fail-closed Fault on the past-the-end and negative
   paths — never a 0 substitution. *)
let pi_nth_program ~probe =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-pi-nth.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-NTH-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 REQUESTED-INDEX PIC S9(18) USAGE COMP-5.
   15 D-PAD PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
    MAIN.
        CALL "%s"
             USING REQUESTED-INDEX OF D "" ""
             RETURNING WS-NTH-ASSET.
        GOBACK RETURNING WS-NTH-ASSET.

END CONTRACT test-pi-nth.
|}
    probe

(* TxInfo = Constr 0 [inputs; ref-inputs; outputs; f3..f15]: the probes
   walk fields 0/2 as Data lists; the chain-shaped elements mirror
   Sc_fixture's S1 encodings (TxInInfo = Constr 0 [TxOutRef, TxOut];
   TxOut = Constr 0 [address; Map Value; NoOutputDatum; Nothing];
   ADA-only Value = Map [("", Map [("", I lovelace)])]). *)
let pi_ctx_data ~out_lovelaces ~in_lovelaces ~idx =
  let txout lov =
    (Mc_uplc.Constr
      ( Z.zero,
        [ Mc_uplc.B (Bytes.of_string "addr");
          Mc_uplc.Map
            [ ( Mc_uplc.B (Bytes.of_string ""),
                Mc_uplc.Map [ (Mc_uplc.B (Bytes.of_string ""), Mc_uplc.I (Z.of_int lov)) ] );
            ];
          Mc_uplc.Constr (Z.zero, []);
          Mc_uplc.Constr (Z.one, []) ] ) : Mc_uplc.data)
  in
  let txin lov =
    (Mc_uplc.Constr
      ( Z.zero,
        [ Mc_uplc.Constr
            (Z.zero, [Mc_uplc.B (Bytes.of_string "txid"); Mc_uplc.I Z.zero]);
          txout lov ] ) : Mc_uplc.data)
  in
  let txinfo =
    (Mc_uplc.Constr
      ( Z.zero,
        Mc_uplc.DataList (List.map txin in_lovelaces)
        :: Mc_uplc.DataList []
        :: Mc_uplc.DataList (List.map txout out_lovelaces)
        :: List.init 13 (fun _ -> Mc_uplc.I Z.zero) ) : Mc_uplc.data)
  in
  Mc_uplc.Data
    ((Mc_uplc.Constr
       ( Z.zero,
         [ txinfo;
           Mc_uplc.I Z.zero;
           Mc_uplc.Constr
             ( Z.of_int 1,
               [ (* Ledger TxOutRef (Constr 0 [txid bytes; index]): a
                    bare integer there is not ledger-buildable and the
                    purpose gate rejects it. *)
                 Mc_uplc.Constr
                   (Z.zero,
                    [ Mc_uplc.B (Bytes.of_string "txid"); Mc_uplc.I Z.zero ]);
                 Mc_uplc.Constr
                   ( Z.zero,
                     [ Mc_uplc.Constr
                         (Z.zero, [Mc_uplc.I (Z.of_int idx); Mc_uplc.I Z.zero]) ] ) ] ) ] ) : Mc_uplc.data))

let pi_eval_nth ~probe ~out_lovelaces ~in_lovelaces ~idx =
  let artifacts =
    mc_compile_artifacts ~label:"test-pi-nth"
      (pi_nth_program ~probe)
  in
  Mc_cek.run_applied artifacts.uplc_program
    [ pi_ctx_data ~out_lovelaces ~in_lovelaces ~idx ]

let test_pi_nth_output_asset_concrete_value _ =
  (* Two outputs; the datum-carried index selects exactly one. *)
  let at_idx idx =
    pi_eval_nth ~probe:"value-of-nth-output-asset"
      ~out_lovelaces:[1_000_000; 4_200_000] ~in_lovelaces:[7_000_000] ~idx
  in
  (match at_idx 1 with
   | Mc_cek.Success (Mc_cek.VConst (Mc_uplc.Integer v)) ->
       assert_bool
         (Printf.sprintf "nth-output read index 1: expected 4200000, got %s"
            (Z.to_string v))
         (Z.equal v (Z.of_int 4_200_000))
   | other ->
       assert_failure
         (Printf.sprintf "nth-output read index 1: expected halt 4200000, got %s"
            (Mc_cek.string_of_outcome other)));
  (match at_idx 0 with
   | Mc_cek.Success (Mc_cek.VConst (Mc_uplc.Integer v)) ->
       assert_bool
         (Printf.sprintf "nth-output read index 0: expected 1000000, got %s"
            (Z.to_string v))
         (Z.equal v (Z.of_int 1_000_000))
   | other ->
       assert_failure
         (Printf.sprintf "nth-output read index 0: expected halt 1000000, got %s"
            (Mc_cek.string_of_outcome other)))

let test_pi_nth_output_asset_fail_closed _ =
  (* Past-the-end and negative datum indexes error the script — the
     probe never substitutes 0 for an absent position (CBL-32 DON'T). *)
  let at_idx idx =
    pi_eval_nth ~probe:"value-of-nth-output-asset"
      ~out_lovelaces:[1_000_000; 4_200_000] ~in_lovelaces:[7_000_000] ~idx
  in
  (match at_idx 2 with
   | Mc_cek.Failure _ -> ()
   | other ->
       assert_failure
         (Printf.sprintf "nth-output read index 2: expected fail-closed fault, got %s"
            (Mc_cek.string_of_outcome other)));
  (match at_idx (-1) with
   | Mc_cek.Failure _ -> ()
   | other ->
       assert_failure
         (Printf.sprintf "nth-output read index -1: expected fail-closed fault, got %s"
            (Mc_cek.string_of_outcome other)))

let test_pi_nth_input_asset_concrete_value _ =
  (* Inputs side: TxInInfo wrapper decode (resolved TxOut at field 1),
     datum-carried index 0 reads the first input's lovelace. *)
  match
    pi_eval_nth ~probe:"value-of-nth-input-asset"
      ~out_lovelaces:[1_000_000; 4_200_000] ~in_lovelaces:[7_000_000] ~idx:0
  with
  | Mc_cek.Success (Mc_cek.VConst (Mc_uplc.Integer v)) ->
      assert_bool
        (Printf.sprintf "nth-input read index 0: expected 7000000, got %s"
           (Z.to_string v))
        (Z.equal v (Z.of_int 7_000_000))
  | other ->
      assert_failure
        (Printf.sprintf "nth-input read index 0: expected halt 7000000, got %s"
           (Mc_cek.string_of_outcome other))

(* Word MOD lowers through PMod (the shared FUNCTION MOD-INTEGER
   primop); the glyph operators lower through PDiv / PMul. Datum-driven
   operands keep the optimizer from constant-folding the probes. *)
let test_mc_word_mod_lowers_to_pmod_cps _ =
  match
    Parse.parse_string
      ~filename:"mc-pmod.cabol"
      (mc_arith_program "        COMPUTE WS-OUT = D-N MOD D-D.")
  with
  | Ok program ->
      let cps = Cir_fixture.lower program in
      assert_bool "word MOD should lower to PMod (FUNCTION MOD-INTEGER shared primop)"
        (contains_primop Cps_ast.PMod cps.body);
      assert_bool "word MOD should unwrap the datum operand with UnIData"
        (contains_primop Cps_ast.PUnIData cps.body)
  | Error e -> assert_failure (Parse.format_error e)

let test_mc_glyph_div_and_mul_lower_to_pdiv_pmul_cps _ =
  let assert_glyph computation primop label =
    match
      Parse.parse_string ~filename:"mc-glyph.cabol" (mc_arith_program computation)
    with
    | Ok program ->
        let cps = Cir_fixture.lower program in
        assert_bool (label ^ " should lower to the integer builtin primop")
          (contains_primop primop cps.body)
    | Error e -> assert_failure (Parse.format_error e)
  in
  assert_glyph "        COMPUTE WS-OUT = D-N / D-D." Cps_ast.PDiv "/";
  assert_glyph "        COMPUTE WS-OUT = D-N * D-D." Cps_ast.PMul "*"

(* Codegen identity: the two spellings produce byte-identical UPLC. *)
let test_mc_word_and_function_mod_identical_uplc _ =
  let word =
    mc_compile_artifacts ~label:"mc-word-mod"
      (mc_arith_program "        COMPUTE WS-OUT = D-N MOD D-D.")
  in
  let fn =
    mc_compile_artifacts ~label:"mc-fn-mod"
      (mc_arith_program
         "        COMPUTE WS-OUT = FUNCTION MOD-INTEGER(D-N, D-D).")
  in
  assert_equal ~printer:(fun s -> s)
    ~msg:"A MOD B and FUNCTION MOD-INTEGER(A, B) must compile to identical UPLC"
    word.uplc_text fn.uplc_text

(* Sign matrix — each row is evaluated through the compiled UPLC on the
   CEK reference, whose integer builtins follow Haskell semantics
   (eval_reference.ml: quotientInteger = Z.div truncating; modInteger =
   Haskell mod, sign of divisor). *)
let test_mc_mul_value_datum_times_ws_constant _ =
  mc_eval_integer ~label:"mc-mul" ~n:6 ~d:0 ~expected:42
    (mc_arith_program "        COMPUTE WS-OUT = D-N * WS-RATE.")

let test_mod_sign_follows_divisor _ =
  (* (-7) mod 2 = 1 (a remainderInteger would give -1). *)
  mc_eval_integer ~label:"mc-mod-neg-pos" ~n:(-7) ~d:2 ~expected:1
    (mc_arith_program "        COMPUTE WS-OUT = D-N MOD D-D.")

let test_mod_negative_divisor _ =
  (* 7 mod (-2) = -1 (sign of the divisor). *)
  mc_eval_integer ~label:"mc-mod-pos-neg" ~n:7 ~d:(-2) ~expected:(-1)
    (mc_arith_program "        COMPUTE WS-OUT = D-N MOD D-D.")

let test_mod_positive_case _ =
  mc_eval_integer ~label:"mc-mod-pos" ~n:7 ~d:2 ~expected:1
    (mc_arith_program "        COMPUTE WS-OUT = D-N MOD D-D.")

(* / is quotientInteger: truncates TOWARD ZERO (Haskell quot), NOT the
   floor of divideInteger — (-7)/2 = -3, floor would give -4, and
   7/(-2) = -3, floor would give -4. *)
let test_div_truncates_toward_zero_negative_dividend _ =
  mc_eval_integer ~label:"mc-div-neg-pos" ~n:(-7) ~d:2 ~expected:(-3)
    (mc_arith_program "        COMPUTE WS-OUT = D-N / D-D.")

let test_div_truncates_toward_zero_negative_divisor _ =
  mc_eval_integer ~label:"mc-div-pos-neg" ~n:7 ~d:(-2) ~expected:(-3)
    (mc_arith_program "        COMPUTE WS-OUT = D-N / D-D.")

let test_div_positive_case _ =
  mc_eval_integer ~label:"mc-div-pos" ~n:7 ~d:2 ~expected:3
    (mc_arith_program "        COMPUTE WS-OUT = D-N / D-D.")

(* Runtime zero-divisor law: both failing operators abort the script on
   the CEK — fail-closed, no default value, no silent accept. *)
let test_mc_runtime_div_by_zero_fails_closed _ =
  let artifacts =
    mc_compile_artifacts ~label:"mc-div-zero"
      (mc_arith_program "        COMPUTE WS-OUT = D-N / D-D.")
  in
  match Mc_cek.run_applied artifacts.uplc_program [ mc_ctx_data ~n:7 ~d:0 ] with
  | Mc_cek.Failure msg ->
      assert_bool
        "quotientInteger zero divisor should be named in the failure"
        (let n = String.length "divide by zero" in
         let rec loop i =
           i + n <= String.length msg
           && (String.sub msg i n = "divide by zero" || loop (i + 1))
         in
         loop 0)
  | other ->
      assert_failure
        ("runtime / by zero must fail closed, got: "
       ^ Mc_cek.string_of_outcome other)

let test_mc_runtime_mod_by_zero_fails_closed _ =
  let artifacts =
    mc_compile_artifacts ~label:"mc-mod-zero"
      (mc_arith_program "        COMPUTE WS-OUT = D-N MOD D-D.")
  in
  match Mc_cek.run_applied artifacts.uplc_program [ mc_ctx_data ~n:7 ~d:0 ] with
  | Mc_cek.Failure _ -> ()
  | other ->
      assert_failure
        ("runtime MOD by zero must fail closed, got: "
       ^ Mc_cek.string_of_outcome other)

(* Constant-route MOD: no ModInteger folding exists, so the CEK really
   evaluates the builtin on WS literals too. *)
let test_mc_mod_constant_route_evaluates _ =
  mc_eval_integer ~label:"mc-mod-const" ~n:0 ~d:0 ~expected:1
    (mc_arith_program "        COMPUTE WS-OUT = 7 MOD 2.")

(* Word MOD inside an IF condition, evaluated: the evenness guard
   rejects odd D-N and accepts even D-N. *)
let test_mc_mod_in_condition_evaluates _ =
  let artifacts =
    mc_compile_artifacts ~label:"mc-mod-cond"
      (mc_cond_program "D-N MOD 2 IS NOT EQUAL TO 0")
  in
  let even = Mc_cek.run_applied artifacts.uplc_program [ mc_ctx_data ~n:8 ~d:2 ] in
  let odd = Mc_cek.run_applied artifacts.uplc_program [ mc_ctx_data ~n:7 ~d:2 ] in
  assert_bool "D-N = 8: 8 MOD 2 = 0, guard false, should accept"
    (Mc_cek.is_unit_success even);
  assert_bool "D-N = 7: 7 MOD 2 = 1, guard true, should reject"
    (Mc_cek.is_failure odd)

(* ------------------------------------------------------------------ *)
(* I-C gap-closure own-script identity (WO-I-C, gap-closure-2026-10-03).

   The running validator's own credential must come from the
   transaction context, never from a literal (FAM-2).  Each new CALL
   form ships (a) a positive lowering test with concrete primop
   assertions, (b) a full-backend compile gate, and (c) a malformed
   or unsupported-purpose use asserting the located file:line:col
   diagnostic. *)

let rec ic_count_var_use name = function
  | Cps_ast.TLocated (_, term) -> ic_count_var_use name term
  | Cps_ast.TVar var -> if var = name then 1 else 0
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left (fun acc arg -> acc + ic_count_var_use name arg) 0 args
  | Cps_ast.TLet (_, e1, e2) ->
      ic_count_var_use name e1 + ic_count_var_use name e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      ic_count_var_use name e1 + ic_count_var_use name e2
  | Cps_ast.TIf (c, t, f) ->
      ic_count_var_use name c + ic_count_var_use name t
      + ic_count_var_use name f
  | Cps_ast.TApp (fn, args) ->
      ic_count_var_use name fn
      + List.fold_left (fun acc arg -> acc + ic_count_var_use name arg) 0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left (fun acc arg -> acc + ic_count_var_use name arg) 0 args
  | Cps_ast.TSelect (term, _) -> ic_count_var_use name term
  | Cps_ast.THalt term -> ic_count_var_use name term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + ic_count_var_use name arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      ic_count_var_use name scrutinee
      + List.fold_left (fun acc arg -> acc + ic_count_var_use name arg) 0 branches
  | _ -> 0

(* The RETURNING-binding delta: a CALL must add exactly one binding
   of its RETURNING name (a TLet binding or a TLetCont continuation
   parameter — the lowering may use either) on top of the
   WORKING-STORAGE initialization binding the same program makes
   without the CALL. *)
let rec ic_count_bindings name = function
  | Cps_ast.TLocated (_, term) -> ic_count_bindings name term
  | Cps_ast.TLet (bound, e1, e2) ->
      ((if bound = name then 1 else 0)
       + ic_count_bindings name e1 + ic_count_bindings name e2)
  | Cps_ast.TLetCont (_, params, e1, e2) ->
      ((if List.mem name params then 1 else 0)
       + ic_count_bindings name e1 + ic_count_bindings name e2)
  | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left (fun acc arg -> acc + ic_count_bindings name arg) 0 args
  | Cps_ast.TIf (c, t, f) ->
      ic_count_bindings name c + ic_count_bindings name t
      + ic_count_bindings name f
  | Cps_ast.TApp (fn, args) ->
      ic_count_bindings name fn
      + List.fold_left (fun acc arg -> acc + ic_count_bindings name arg) 0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left (fun acc arg -> acc + ic_count_bindings name arg) 0 args
  | Cps_ast.TSelect (term, _) -> ic_count_bindings name term
  | Cps_ast.THalt term -> ic_count_bindings name term
  | Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc arg -> acc + ic_count_bindings name arg) 0 fields
  | Cps_ast.TCase (scrutinee, branches) ->
      ic_count_bindings name scrutinee
      + List.fold_left (fun acc arg -> acc + ic_count_bindings name arg) 0 branches
  | _ -> 0

let ic_assert_returning_bound_once ~label ~with_calls ~without_calls var =
  let count code =
    match Parse.parse_string ~filename:(label ^ ".cabol") code with
    | Ok prog ->
        ic_count_bindings var (Cir_fixture.lower prog).body
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: parse error: %s" label (Parse.format_error err))
  in
  assert_equal
    ~printer:string_of_int
    ~msg:(Printf.sprintf "%s: the CALL should add exactly one binding of %s"
            label var)
    1 (count with_calls - count without_calls)

(* Credential results are typed SSA bindings. Observe the raw Data
   passed into the RETURNING operand without a global marking table. *)
let assert_credential_result program =
  let module IR = Cabol_backend.Cardano_ir in
  let rec check = function
    | IR.ELet (_, IR.TOpaqueData,
               (IR.EScriptInfoArg (IR.SIRewardCred, _) |
                IR.EBinop (IR.ConstrData, _, _, _)), _, _) -> true
    | IR.ELet (_, _, bound, body, _) -> check bound || check body
    | IR.EDispatch (arms, _) ->
        List.exists (fun arm -> check arm.IR.dispatch_body) arms
    | IR.EIf (_, then_branch, else_branch, _) ->
        check then_branch || check else_branch
    | IR.EMatchVariant (scrutinee, arms, _) ->
        check scrutinee
        || List.exists (fun arm -> check arm.IR.arm_body) arms
    | IR.EMakeVariant (_, _, fields, _) -> List.exists check fields
    | IR.EProject (term, _, _) -> check term
    | IR.ECall (_, args, _) -> List.exists check args
    | IR.EUnop (_, term, _) -> check term
    | IR.EBinop (_, left, right, _) -> check left || check right
    | IR.ETernop (_, a, b, c, _) -> check a || check b || check c
    | IR.EListCons (head, tail, _) -> check head || check tail
    | _ -> false
  in
  match Cabol_cir.lower_program program with
  | Ok ir -> check ir.body
  | Error ds -> assert_failure
      (String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string ds))

let test_ic_own_script_credential_spending_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-own-cred-spend.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        ACCEPT.

END CONTRACT test-ic-own-cred-spend.
|} in
  match Parse.parse_string ~filename:"test_ic_own_cred_spend.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "own-script-credential should keep the unbounded spent-input \
         scan walker"
        (count_builtin "fix" cps.body >= 1);
      assert_bool
        "own-script-credential should match the spent input by TxOutRef \
         equality against CURRENT-SPENDING-UTXO"
        (count_user_primop Cps_ast.PEqualsData cps.body >= 1);
      assert_bool
        "own-script-credential should fail closed when the spending \
         input is not among txInfo.inputs"
        (vc_contains_terror
           "I-C: the spending input is not among txInfo.inputs \
            (fail-closed)"
           cps.body);
      ic_assert_returning_bound_once
        ~label:"test-ic-own-cred-spend" ~with_calls:code
        ~without_calls:
          (Str.global_replace (Str.regexp_string
             "        CALL \"own-script-credential\" RETURNING WS-OWN-CRED.\n")
             "" code)
        "WS-OWN-CRED";
      assert_bool
        "own-script-credential should register its result as Data-bound \
         for downstream CALL arguments"
        (assert_credential_result prog)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_ic_own_script_identity_minting_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-own-cred-mint.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).
77 WS-OWN-HASH PIC X(56).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 FILLER PIC X(1).
05 MINT-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        ACCEPT.

END CONTRACT test-ic-own-cred-mint.
|} in
  match Parse.parse_string ~filename:"test_ic_own_cred_mint.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "Minting own-script-credential should rebuild ScriptCredential \
         over the preamble-validated CURRENT-POLICY-ID"
        (count_primop Cps_ast.PConstrData cps.body >= 1);
      assert_bool
        "Minting own-script-hash should unwrap the policy id payload to \
         a raw bytestring"
        (count_user_primop Cps_ast.PUnBData cps.body >= 1);
      let without_calls =
        Str.global_replace
          (Str.regexp_string
             "        CALL \"own-script-credential\" RETURNING WS-OWN-CRED.\n")
          "" code
      in
      let without_calls =
        Str.global_replace
          (Str.regexp_string
             "        CALL \"own-script-hash\" RETURNING WS-OWN-HASH.\n")
          "" without_calls
      in
      ic_assert_returning_bound_once
        ~label:"test-ic-own-cred-mint" ~with_calls:code
        ~without_calls "WS-OWN-CRED";
      ic_assert_returning_bound_once
        ~label:"test-ic-own-cred-mint" ~with_calls:code
        ~without_calls "WS-OWN-HASH"
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_ic_own_script_identity_rewarding_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-own-cred-reward.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).
77 WS-OWN-HASH PIC X(56).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 REWARD-TRANSACTION.
   10 FILLER PIC X(1).
05 REWARD-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        ACCEPT.

END CONTRACT test-ic-own-cred-reward.
|} in
  match Parse.parse_string ~filename:"test_ic_own_cred_reward.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "Rewarding own-script-credential should reuse the \
         preamble-bound CURRENT-STAKE-CRED"
        (ic_count_var_use "CURRENT-STAKE-CRED" cps.body >= 2);
      assert_bool
        "Rewarding own-script-hash should validate the stake credential \
         is a ScriptCredential before unwrapping"
        (vc_contains_terror
           "I-C: the running validator's own credential is not a \
            ScriptCredential (fail-closed)"
           cps.body);
      let without_calls =
        Str.global_replace
          (Str.regexp_string
             "        CALL \"own-script-credential\" RETURNING WS-OWN-CRED.\n")
          "" code
      in
      let without_calls =
        Str.global_replace
          (Str.regexp_string
             "        CALL \"own-script-hash\" RETURNING WS-OWN-HASH.\n")
          "" without_calls
      in
      ic_assert_returning_bound_once
        ~label:"test-ic-own-cred-reward" ~with_calls:code
        ~without_calls "WS-OWN-CRED";
      ic_assert_returning_bound_once
        ~label:"test-ic-own-cred-reward" ~with_calls:code
        ~without_calls "WS-OWN-HASH"
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_ic_own_script_hash_spending_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-own-hash-spend.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-HASH PIC X(56).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        ACCEPT.

END CONTRACT test-ic-own-hash-spend.
|} in
  match Parse.parse_string ~filename:"test_ic_own_hash_spend.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "Spending own-script-hash should keep the spent-input scan walker"
        (count_builtin "fix" cps.body >= 1);
      assert_bool
        "Spending own-script-hash should gate on the ScriptCredential tag"
        (vc_contains_terror
           "I-C: the running validator's own credential is not a \
            ScriptCredential (fail-closed)"
           cps.body);
      assert_bool
        "Spending own-script-hash should unwrap the hash payload to a \
         raw bytestring"
        (count_user_primop Cps_ast.PUnBData cps.body >= 1);
      assert_equal
        ~printer:string_of_int
        ~msg:"own-script-hash should bind its RETURNING variable"
        1 (count_let_binding "WS-OWN-HASH" cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_ic_script_credential_equals_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-cred-equals.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).
77 WS-IS-MINE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 ROLE-CREDENTIAL USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "script-credential-equals"
             USING ROLE-CREDENTIAL OF SPEND-DATUM WS-OWN-CRED
             RETURNING WS-IS-MINE.
        ACCEPT.

END CONTRACT test-ic-cred-equals.
|} in
  match Parse.parse_string ~filename:"test_ic_cred_equals.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"script-credential-equals should compare payloads bytewise \
              with exactly one EqualsByteString"
        1 (count_primop Cps_ast.PEqualsByteString cps.body);
      assert_bool
        "script-credential-equals should compare the credential tags"
        (count_user_primop Cps_ast.PEq cps.body >= 1);
      assert_bool
        "script-credential-equals should unwrap both payloads, so a \
         non-bytestring credential shape fails closed"
        (count_user_primop Cps_ast.PUnBData cps.body >= 2);
      ic_assert_returning_bound_once
        ~label:"test-ic-cred-equals" ~with_calls:code
        ~without_calls:
          (Str.global_replace
             (Str.regexp_string
                "        CALL \"script-credential-equals\"\n             USING ROLE-CREDENTIAL OF SPEND-DATUM WS-OWN-CRED\n             RETURNING WS-IS-MINE.\n")
             "" code)
        "WS-IS-MINE"
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_ic_count_tx_outputs_at_own_script_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-count-own.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-CONTINUE-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-own-script" RETURNING WS-CONTINUE-COUNT.
        ACCEPT.

END CONTRACT test-ic-count-own.
|} in
  match Parse.parse_string ~filename:"test_ic_count_own.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal
        ~printer:string_of_int
        ~msg:"bounded outputs census should add no fix walker beyond the \
              spent-input identity scan"
        1 (count_builtin "fix" cps.body);
      assert_bool
        "own-script census should build the own ScriptCredential once \
         for the per-output comparison"
        (count_primop Cps_ast.PConstrData cps.body >= 1);
      assert_bool
        "own-script census should match the spent input and the output \
         credentials by Data equality"
        (count_user_primop Cps_ast.PEqualsData cps.body >= 2);
      ic_assert_returning_bound_once
        ~label:"test-ic-count-own" ~with_calls:code
        ~without_calls:
          (Str.global_replace
             (Str.regexp_string
                "        CALL \"count-tx-outputs-at-own-script\" RETURNING WS-CONTINUE-COUNT.\n")
             "" code)
        "WS-CONTINUE-COUNT"
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_ic_value_paid_to_own_script_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-paid-own.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-PAID PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "value-paid-to-own-script"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-PAID.
        ACCEPT.

END CONTRACT test-ic-paid-own.
|} in
  match Parse.parse_string ~filename:"test_ic_paid_own.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "unbounded value-paid-to-own-script should keep a recursive \
         outputs walker on top of the identity derivation"
        (count_builtin "fix" cps.body >= 2);
      assert_bool
        "value-paid-to-own-script should decode each output's value map"
        (contains_primop Cps_ast.PUnMapData cps.body);
      assert_bool
        "value-paid-to-own-script should accumulate the asset amounts"
        (contains_primop Cps_ast.PAdd cps.body);
      ic_assert_returning_bound_once
        ~label:"test-ic-paid-own" ~with_calls:code
        ~without_calls:
          (Str.global_replace
             (Str.regexp_string
                "        CALL \"value-paid-to-own-script\"\n             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME\n             RETURNING WS-PAID.\n")
             "" code)
        "WS-PAID"
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* Full-backend compile gates: every I-C form must survive
   parse → CPS → UPLC well-formedness, not just the transform. *)
let ic_identity_program ~purpose ~main_body =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-compile-%s.
SCRIPT-PURPOSE. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).
77 WS-OWN-HASH PIC X(56).
77 WS-IS-MINE PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-CONTINUE-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-PAID PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 ROLE-CREDENTIAL USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT test-ic-compile-%s.
|} (String.lowercase_ascii purpose) purpose main_body
    (String.lowercase_ascii purpose)

let test_ic_compile_spending_identity_surface _ =
  vc_expect_compiles ~label:"test_ic_compile_spending"
    (ic_identity_program ~purpose:"SPENDING" ~main_body:
       {|
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        CALL "script-credential-equals"
             USING ROLE-CREDENTIAL OF SPEND-DATUM WS-OWN-CRED
             RETURNING WS-IS-MINE.
        CALL "count-tx-outputs-at-own-script" RETURNING WS-CONTINUE-COUNT.
        CALL "value-paid-to-own-script"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-PAID.|})

let test_ic_compile_minting_identity_surface _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-compile-mint.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).
77 WS-OWN-HASH PIC X(56).
77 WS-CONTINUE-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 FILLER PIC X(1).
05 MINT-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        CALL "count-tx-outputs-at-own-script" RETURNING WS-CONTINUE-COUNT.
        ACCEPT.

END CONTRACT test-ic-compile-mint.
|} in
  vc_expect_compiles ~label:"test_ic_compile_minting" code

let test_ic_compile_rewarding_identity_surface _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-compile-reward.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).
77 WS-OWN-HASH PIC X(56).
77 WS-IS-MINE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 REWARD-TRANSACTION.
   10 FILLER PIC X(1).
05 REWARD-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        CALL "script-credential-equals" USING WS-OWN-CRED WS-OWN-CRED
             RETURNING WS-IS-MINE.
        ACCEPT.

END CONTRACT test-ic-compile-reward.
|} in
  vc_expect_compiles ~label:"test_ic_compile_rewarding" code

(* Located diagnostics: exact file:line:col for arity misuse and for
   the purposes whose ScriptInfo carries no own credential. *)
let test_ic_located_diagnostics _ =
  let malformed_call call_sentence = Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-malformed.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-C PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT test-ic-malformed.
|} call_sentence in
  vc_expect_located_error
    "own-script-credential takes no USING params and requires a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"own-script-credential\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "own-script-hash takes no USING params and requires a RETURNING variable"
    18 8
    (malformed_call "        CALL \"own-script-hash\" USING WS-A.");
  vc_expect_located_error
    "script-credential-equals requires (declared-credential, context-credential) and a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"script-credential-equals\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "count-tx-outputs-at-own-script takes no USING params and requires a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"count-tx-outputs-at-own-script\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "value-paid-to-own-script requires (policy, name) and a RETURNING variable"
    18 8
    (malformed_call
       "        CALL \"value-paid-to-own-script\" USING WS-A.");
  let purpose_reject_program purpose call_sentence =
    Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-ic-purpose-reject.
SCRIPT-PURPOSE. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT test-ic-purpose-reject.
|} purpose call_sentence
  in
  vc_expect_located_error
    "own-script-credential requires a purpose whose ScriptInfo carries the running script's own credential (SPENDING, MINTING or REWARDING); CERTIFYING ScriptInfo carries no own credential"
    16 8
    (purpose_reject_program "CERTIFYING"
       "        CALL \"own-script-credential\" RETURNING WS-A.");
  vc_expect_located_error
    "own-script-hash requires a purpose whose ScriptInfo carries the running script's own credential (SPENDING, MINTING or REWARDING); VOTING ScriptInfo carries no own credential"
    16 8
    (purpose_reject_program "VOTING"
       "        CALL \"own-script-hash\" RETURNING WS-A.");
  vc_expect_located_error
    "count-tx-outputs-at-own-script requires a purpose whose ScriptInfo carries the running script's own credential (SPENDING, MINTING or REWARDING); PROPOSING ScriptInfo carries no own credential"
    16 8
    (purpose_reject_program "PROPOSING"
       "        CALL \"count-tx-outputs-at-own-script\" RETURNING WS-A.");
  vc_expect_located_error
    "value-paid-to-own-script requires a purpose whose ScriptInfo carries the running script's own credential (SPENDING, MINTING or REWARDING); CERTIFYING ScriptInfo carries no own credential"
    16 8
    (purpose_reject_program "CERTIFYING"
       "        CALL \"value-paid-to-own-script\" USING \"aa\" \"bb\" RETURNING WS-A.")

(* ------------------------------------------------------------------ *)
(* T-C gap-closure (WO-T-C, gap-closure-2026-10-03): the inclusive     *)
(* upper-bound validity fence VALIDATE TIME-RANGE IS AT OR BEFORE      *)
(* <operand>, the fail-closed infinite-upper-bound corner, and the     *)
(* readable upper endpoint FUNCTION TX-VALID-TO() (reused, not         *)
(* re-added). The parser desugars the new spelling into the            *)
(* validate-time-at-or-before CALL-registry primitive (src/cps/        *)
(* transform.ml) because the shared validate_type ADT lives in         *)
(* src/common/ast.ml, outside the lane ACL.                            *)
(*                                                                     *)
(* Tests are value-level: the full pipeline (parse -> CPS -> backend)  *)
(* is evaluated on hand-built V3 ScriptContexts whose txInfo           *)
(* .valid_range (field 7) carries the Interval under test — closed vs  *)
(* strict closure, boundary ticks t-1/t/t+1, and NegInf/PosInf.        *)
(* ------------------------------------------------------------------ *)

module Tc_eval = Cabol_backend.Eval_reference

(* Bound pieces (Plutus Interval): Bound = Constr 0 [Extended, Closure];
   Extended = NegInf Constr 0 [] | Finite Constr 1 [I t] | PosInf
   Constr 2 []; Closure = Data Bool (Constr 1 [] closed/inclusive,
   Constr 0 [] strict/exclusive). *)
let tc_finite_ext t =
  (Cabol_uplc.Uplc_ast.Constr (Z.of_int 1, [Cabol_uplc.Uplc_ast.I (Z.of_int t)]) :
   Cabol_uplc.Uplc_ast.data)
let tc_neg_inf_ext =
  (Cabol_uplc.Uplc_ast.Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data)
let tc_pos_inf_ext =
  (Cabol_uplc.Uplc_ast.Constr (Z.of_int 2, []) : Cabol_uplc.Uplc_ast.data)
let tc_closed_cl =
  (Cabol_uplc.Uplc_ast.Constr (Z.one, []) : Cabol_uplc.Uplc_ast.data)
let tc_strict_cl =
  (Cabol_uplc.Uplc_ast.Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data)
let tc_bound ext closure =
  (Cabol_uplc.Uplc_ast.Constr (Z.zero, [ext; closure]) :
   Cabol_uplc.Uplc_ast.data)

(* The c01 teaching context with txInfo.valid_range (field 7) spliced. *)
let tc_ctx ~upper_ext ~upper_cl =
  let sc =
    Cabol_kernel.Sc_fixture.to_script_context_data
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
  in
  let vr =
    (Cabol_uplc.Uplc_ast.Constr
      (Z.zero,
       [tc_bound (tc_finite_ext 0) tc_closed_cl; tc_bound upper_ext upper_cl]) : Cabol_uplc.Uplc_ast.data)
  in
  match sc with
  | Cabol_uplc.Uplc_ast.Constr (t, txinfo :: rest) -> (
      match txinfo with
      | Cabol_uplc.Uplc_ast.Constr (tt, fields) ->
          (Cabol_uplc.Uplc_ast.Constr
             ( t,
               (Cabol_uplc.Uplc_ast.Constr
                  (tt, List.mapi (fun i f -> if i = 7 then vr else f) fields) :
                Cabol_uplc.Uplc_ast.data)
               :: rest ) :
           Cabol_uplc.Uplc_ast.data)
      | d ->
          (Cabol_uplc.Uplc_ast.Constr (t, d :: rest) :
           Cabol_uplc.Uplc_ast.data))
  | d -> d

type tc_outcome =
  | Tc_accept
  | Tc_reject of string
  | Tc_compile_failed of string
  | Tc_unsupported of string

let tc_eval source sc =
  match Parse.parse_string ~filename:"tc_fence.cabol" source with
  | Error err -> Tc_compile_failed ("parse: " ^ Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cir_fixture.lower ast in
        let field_info = Field_analysis.analyze_program ast cps_prog in
        let input : Cabol_backend.Backend_input.t =
          { program = cps_prog;
            source_files = [];
            field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None }
        in
        match
          (Cabol_backend.Compile.compile_from_cps
             (Cabol_backend.Backend_config.default ())
             input).artifacts
        with
        | None -> Tc_compile_failed "compile_from_cps produced no artifacts"
        | Some arts -> (
            match Tc_eval.evaluate_validator_with_data arts sc with
            | Tc_eval.Success _ -> Tc_accept
            | Tc_eval.Failure msg -> Tc_reject msg
            | Tc_eval.Unsupported msg -> Tc_unsupported msg)
      with
      | Cabol_cps.Transform_error.Error e ->
          Tc_compile_failed (Cabol_cps.Transform_error.to_string e))

let tc_expect_accept ~label source sc =
  match tc_eval source sc with
  | Tc_accept -> ()
  | Tc_reject msg | Tc_unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)
  | Tc_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* [Tc_unsupported] is a distinct failure here on purpose: an evaluator
   gap must never count as a rejection (no faked gates). *)
let tc_expect_reject ~label source sc =
  match tc_eval source sc with
  | Tc_reject _ -> ()
  | Tc_accept ->
      assert_failure (Printf.sprintf "%s: expected reject, got accept" label)
  | Tc_unsupported msg ->
      assert_failure (Printf.sprintf "%s: unsupported eval: %s" label msg)
  | Tc_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* Fence contract template; [stmt] is the PROCEDURE statement under
   test. WS bound 1000 (POSIX ms). *)
let tc_fence_source stmt =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TC-FENCE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-EXPIRY PIC S9(18) USAGE COMP-5 VALUE 1000.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TX.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TC-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT TC-FENCE.
|}
    stmt

(* 1-based line of the first occurrence of [needle] (reg_M8 idiom). *)
let tc_line_of source needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then invalid_arg ("not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  let idx = find 0 in
  let before = String.sub source 0 idx in
  List.length (String.split_on_char '\n' before)

let tc_inclusive_src =
  tc_fence_source "        VALIDATE TIME-RANGE IS AT OR BEFORE WS-EXPIRY."

let tc_strict_src =
  tc_fence_source "        VALIDATE TIME-RANGE IS BEFORE WS-EXPIRY."

(* (a)+(b) Positive semantics + boundary ticks against the WS bound
   1000. Closed upper bound v ("valid through v", effective end v):
   inclusive accepts iff v <= 1000; strict iff v < 1000. Strict upper
   bound v (effective end v-1): inclusive accepts iff v-1 <= 1000;
   strict iff v-1 < 1000. *)
let test_tc_at_or_before_boundary_ticks _ =
  let closed_upper v =
    tc_ctx ~upper_ext:(tc_finite_ext v) ~upper_cl:tc_closed_cl
  in
  let strict_upper v =
    tc_ctx ~upper_ext:(tc_finite_ext v) ~upper_cl:tc_strict_cl
  in
  (* closed upper bounds t-1 / t / t+1 *)
  tc_expect_accept ~label:"closed upper t-1 (999)" tc_inclusive_src
    (closed_upper 999);
  tc_expect_accept ~label:"closed upper t (1000)" tc_inclusive_src
    (closed_upper 1000);
  tc_expect_reject ~label:"closed upper t+1 (1001)" tc_inclusive_src
    (closed_upper 1001);
  (* strict upper bounds v = t / t+1 / t+2 (effective end 999/1000/1001) *)
  tc_expect_accept ~label:"strict upper v=t (eff 999)" tc_inclusive_src
    (strict_upper 1000);
  tc_expect_accept ~label:"strict upper v=t+1 (eff 1000)" tc_inclusive_src
    (strict_upper 1001);
  tc_expect_reject ~label:"strict upper v=t+2 (eff 1001)" tc_inclusive_src
    (strict_upper 1002)

(* Strict vs non-strict discriminated on identical contexts (the
   one-tick corner class CU-112 et al. record): on a closed upper
   bound equal to the bound t the inclusive fence accepts while the
   strict fence rejects; same split on a strict upper bound whose
   effective end equals t. *)
let test_tc_strict_vs_inclusive_one_tick _ =
  let closed_at_t =
    tc_ctx ~upper_ext:(tc_finite_ext 1000) ~upper_cl:tc_closed_cl
  in
  tc_expect_accept ~label:"inclusive accepts closed bound == t"
    tc_inclusive_src closed_at_t;
  tc_expect_reject ~label:"strict rejects closed bound == t" tc_strict_src
    closed_at_t;
  let strict_eff_at_t =
    tc_ctx ~upper_ext:(tc_finite_ext 1001) ~upper_cl:tc_strict_cl
  in
  tc_expect_accept ~label:"inclusive accepts strict bound eff == t"
    tc_inclusive_src strict_eff_at_t;
  tc_expect_reject ~label:"strict rejects strict bound eff == t"
    tc_strict_src strict_eff_at_t

(* (c) Infinite upper bound: the fence demands a finite upper bound.
   PosInf / NegInf make the inclusive fence FALSE — its own clean
   TError (the message is stripped by codegen, so the evaluator sees
   the "error term" failure), fail-closed, never a wall clock, never
   a sentinel integer. A lowering WITHOUT the Extended-tag gate would
   crash with "headList: empty list" instead — this assertion is what
   witnesses the gate. *)
let test_tc_infinite_upper_bound_fail_closed _ =
  let check ~label ctx =
    match tc_eval tc_inclusive_src ctx with
    | Tc_reject "error term" -> ()
    | Tc_reject msg ->
        assert_failure
          (Printf.sprintf
             "%s: expected the fence's own error term (Extended-tag gate), \
              got %s" label msg)
    | Tc_accept ->
        assert_failure
          (Printf.sprintf "%s: fence must fail closed, never accept" label)
    | Tc_unsupported msg | Tc_compile_failed msg ->
        assert_failure (Printf.sprintf "%s: %s" label msg)
  in
  check ~label:"PosInf upper"
    (tc_ctx ~upper_ext:tc_pos_inf_ext ~upper_cl:tc_closed_cl);
  check ~label:"NegInf upper"
    (tc_ctx ~upper_ext:tc_neg_inf_ext ~upper_cl:tc_closed_cl)

(* The strict fence's infinite corner on its pre-existing lowering
   (untouched by this lane — see TC-REPORT): rejection today comes
   from a runtime headList error on the empty Extended field list,
   not from the fence's own diagnostic. What this test pins is the
   fail-closed PROPERTY: never an accept on a non-finite upper
   bound. *)
let test_tc_strict_fence_infinite_corner_fail_closed _ =
  let check ~label ctx =
    match tc_eval tc_strict_src ctx with
    | Tc_reject _ -> ()
    | Tc_accept ->
        assert_failure
          (Printf.sprintf "%s + IS BEFORE must reject (fail closed)" label)
    | Tc_unsupported msg | Tc_compile_failed msg ->
        assert_failure (Printf.sprintf "%s + IS BEFORE: %s" label msg)
  in
  check ~label:"PosInf upper"
    (tc_ctx ~upper_ext:tc_pos_inf_ext ~upper_cl:tc_closed_cl);
  check ~label:"NegInf upper"
    (tc_ctx ~upper_ext:tc_neg_inf_ext ~upper_cl:tc_closed_cl)

(* Literal bound (integer operand path): same ticks as the WS bound. *)
let test_tc_literal_bound_fence _ =
  let src =
    tc_fence_source "        VALIDATE TIME-RANGE IS AT OR BEFORE 1000."
  in
  let closed_upper v =
    tc_ctx ~upper_ext:(tc_finite_ext v) ~upper_cl:tc_closed_cl
  in
  tc_expect_accept ~label:"literal bound, closed t" src (closed_upper 1000);
  tc_expect_reject ~label:"literal bound, closed t+1" src (closed_upper 1001)

(* CPS shape: the inclusive fence compares with lessThanEqualsInteger
   (and must not use the strict comparison); the untouched strict
   fence keeps lessThanInteger and must not have gained the inclusive
   one. The Extended-tag gate itself is witnessed semantically by
   test_tc_infinite_upper_bound_fail_closed (a gate-free lowering
   crashes with the headList error, not the fence's error term). *)
let test_tc_fence_cps_shape _ =
  let shape src ~label =
    match Parse.parse_string ~filename:"tc_shape.cabol" src with
    | Ok prog ->
        let cps = Cir_fixture.lower prog in
        (count_primop Cps_ast.PLte cps.body, count_primop Cps_ast.PLt cps.body)
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: parse error: %s" label (Parse.format_error err))
  in
  let inclusive_lte, inclusive_lt = shape tc_inclusive_src ~label:"inclusive" in
  (* bound_effective_endpoint duplicates the comparison continuation into
     its strict/closed branches, so >= 1, not exactly 1 *)
  assert_bool "inclusive fence lowers to lessThanEqualsInteger"
    (inclusive_lte >= 1);
  assert_equal
    ~msg:"inclusive fence must not use the strict lessThanInteger"
    ~printer:string_of_int 0 inclusive_lt;
  let strict_lte, strict_lt = shape tc_strict_src ~label:"strict" in
  assert_bool "strict fence keeps its lessThanInteger lowering (untouched)"
    (strict_lt >= 1);
  assert_equal
    ~msg:"strict fence must not gain the inclusive comparison"
    ~printer:string_of_int 0 strict_lte

(* (d) Located runtime diagnostic: the fence's reject term is wrapped
   in TLocated carrying the fence statement's exact file:line:col. *)
let test_tc_fence_reject_is_located _ =
  match Parse.parse_string ~filename:"tc_fence_loc.cabol" tc_inclusive_src with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      let expected_line = tc_line_of tc_inclusive_src "VALIDATE TIME-RANGE" in
      let rec contains_error = function
        | Cps_ast.TError _ -> true
        | Cps_ast.TLocated (_, term) -> contains_error term
        | Cps_ast.TPrimApp (_, args, _k) -> List.exists contains_error args
        | Cps_ast.TLet (_, bound, body) ->
            contains_error bound || contains_error body
        | Cps_ast.TLetCont (_, _, handler, body) ->
            contains_error handler || contains_error body
        | Cps_ast.TApp (fn, args) ->
            contains_error fn || List.exists contains_error args
        | Cps_ast.TContApp (_, args) -> List.exists contains_error args
        | Cps_ast.TIf (c, t, e) ->
            contains_error c || contains_error t || contains_error e
        | Cps_ast.TSelect (term, _) -> contains_error term
        | Cps_ast.THalt term -> contains_error term
        | Cps_ast.TConstr (_, fields) -> List.exists contains_error fields
        | Cps_ast.TCase (s, branches) ->
            contains_error s || List.exists contains_error branches
        | Cps_ast.TValue _ | Cps_ast.TVar _ -> false
      in
      let rec find_at_line line = function
        | Cps_ast.TLocated (loc, inner)
          when loc.Cabol_common.Ast.line_start = line && contains_error inner ->
            Some (loc, inner)
        | Cps_ast.TLocated (_, inner) -> find_at_line line inner
        | Cps_ast.TPrimApp (_, args, _k) -> List.find_map (find_at_line line) args
        | Cps_ast.TLet (_, bound, body) ->
            List.find_map (find_at_line line) [ bound; body ]
        | Cps_ast.TLetCont (_, _, handler, body) ->
            List.find_map (find_at_line line) [ handler; body ]
        | Cps_ast.TApp (fn, args) ->
            List.find_map (find_at_line line) (fn :: args)
        | Cps_ast.TContApp (_, args) -> List.find_map (find_at_line line) args
        | Cps_ast.TIf (c, t, e) -> List.find_map (find_at_line line) [ c; t; e ]
        | Cps_ast.TSelect (term, _) | Cps_ast.THalt term ->
            find_at_line line term
        | Cps_ast.TConstr (_, fields) ->
            List.find_map (find_at_line line) fields
        | Cps_ast.TCase (s, branches) ->
            List.find_map (find_at_line line) (s :: branches)
        | Cps_ast.TValue _ | Cps_ast.TVar _ | Cps_ast.TError _ -> None
      in
      (match find_at_line expected_line cps.body with
       | Some (loc, _) ->
           assert_equal
             ~msg:"fence reject diagnostic column points at the statement start"
             ~printer:string_of_int 8
             loc.Cabol_common.Ast.col_start;
           assert_bool "diagnostic names the source file"
             (String.equal loc.Cabol_common.Ast.filename "tc_fence_loc.cabol")
       | None ->
           assert_failure
             (Printf.sprintf
                "no located error term found at the fence statement line %d"
                expected_line))
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* Compile-time refusal of a non-integer bound, located at the fence
   statement (reject-on-malformed, no defaults). *)
let test_tc_malformed_bound_located _ =
  let src =
    tc_fence_source "        VALIDATE TIME-RANGE IS AT OR BEFORE \"not-a-time\"."
  in
  let expected_line = tc_line_of src "VALIDATE TIME-RANGE" in
  match Parse.parse_string ~filename:"tc_fence_bad.cabol" src with
  | Ok prog ->
      (try
         ignore (Cir_fixture.lower prog);
         assert_failure "expected located refusal of a string-literal bound"
       with
       | Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
           assert_bool "refusal names the fence"
           (try
              ignore
                (Str.search_forward (Str.regexp_string "IS AT OR BEFORE") msg 0);
              true
            with Not_found -> false);
           assert_equal
             ~msg:"refusal line points at the fence statement"
             ~printer:string_of_int expected_line
             loc.Cabol_common.Ast.line_start;
           assert_equal ~printer:string_of_int 8
             loc.Cabol_common.Ast.col_start
       | Cabol_cps.Transform_error.Error other ->
           assert_failure
             ("expected Located error, got: "
             ^ Cabol_cps.Transform_error.to_string other))
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* Missing bound is a located parse error on the fence statement's
   line. *)
let test_tc_missing_bound_parse_error _ =
  let src = tc_fence_source "        VALIDATE TIME-RANGE IS AT OR BEFORE." in
  let expected_line = tc_line_of src "VALIDATE TIME-RANGE" in
  match Parse.parse_string ~filename:"tc_missing.cabol" src with
  | Ok _ ->
      assert_failure "expected a parse error for a fence without a bound"
  | Error err ->
      assert_equal
        ~msg:"missing-bound parse error points at the fence statement line"
        ~printer:string_of_int expected_line err.line

(* Direct CALL misuse of the fence primitive refuses with a located
   diagnostic (V-C convention for post-2026-10 registry entries).
   The misused template puts the CALL on the same line the well-formed
   template reserves for ACCEPT. *)
let test_tc_call_misuse_located _ =
  let call_line = tc_line_of tc_inclusive_src "        VALIDATE TIME-RANGE" in
  vc_expect_located_error
    "validate-time-at-or-before takes exactly one USING bound (POSIX ms) \
     and no RETURNING variable"
    call_line 8
    (tc_fence_source "        CALL \"validate-time-at-or-before\".");
  vc_expect_located_error
    "validate-time-at-or-before takes exactly one USING bound (POSIX ms) \
     and no RETURNING variable"
    call_line 8
    (tc_fence_source
       "        CALL \"validate-time-at-or-before\" USING WS-EXPIRY \
        RETURNING WS-EXPIRY.")

(* The validity-interval UPPER bound stays readable as a value through
   the existing FUNCTION TX-VALID-TO() (commit 3b93b07ee, reused — not
   re-added, not shadowed): the closure-decoded effective endpoint
   (strict upper v -> v-1, closed -> v) compared with LE-INTEGER. *)
let test_tc_valid_to_readable_endpoint _ =
  let src =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TC-VALID-TO-READ.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-END PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-LIMIT PIC S9(18) USAGE COMP-5 VALUE 1000.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TX.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TC-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION TX-VALID-TO() TO WS-END.
        IF WS-END IS GREATER THAN WS-LIMIT
           REJECT BECAUSE "validity end past the limit"
        END-IF.
        ACCEPT.

END CONTRACT TC-VALID-TO-READ.
|}
  in
  (* strict upper 1001 -> effective end 1000 <= 1000: accept *)
  tc_expect_accept ~label:"tx-valid-to strict 1001 reads 1000" src
    (tc_ctx ~upper_ext:(tc_finite_ext 1001) ~upper_cl:tc_strict_cl);
  (* strict upper 1002 -> effective end 1001 > 1000: reject *)
  tc_expect_reject ~label:"tx-valid-to strict 1002 reads 1001" src
    (tc_ctx ~upper_ext:(tc_finite_ext 1002) ~upper_cl:tc_strict_cl);
  (* closed upper 1000 -> effective end 1000 <= 1000: accept *)
  tc_expect_accept ~label:"tx-valid-to closed 1000 reads 1000" src
    (tc_ctx ~upper_ext:(tc_finite_ext 1000) ~upper_cl:tc_closed_cl)


(* ------------------------------------------------------------------ *)
(* XR gap-closure rewarding boundary (WO-XR-cabol, gap-closure-        *)
(* 2026-10-03): the REWARDING purpose boundary — the stake credential  *)
(* being rewarded (reward-credential over the preamble-validated       *)
(* CURRENT-STAKE-CRED) and the withdrawals view (txInfo.wdrl, TxInfo   *)
(* field 6, Map Credential -> Lovelace) as presence/count/quantity     *)
(* probes.                                                             *)
(*                                                                     *)
(* Tests are value-level (the T-C harness shape): the full pipeline    *)
(* (parse -> CPS -> backend) is evaluated on the in-tree CEK reference *)
(* against hand-built concrete V3 ScriptContext fixtures — a rewarding *)
(* fixture (ScriptInfo Constr 2 [Credential]) and spending fixtures    *)
(* both; the wrong-purpose case rejects at the preamble S-02A tag      *)
(* gate, and reward-credential under a non-REWARDING declared purpose  *)
(* is a compile-time located reject.                                   *)
(*                                                                     *)
(* Message surfaces: the backend lowers every TError to a bare         *)
(* UPLC (error), so CEK-level rejections of policy branches report     *)
(* "error term"; the diagnostic strings themselves are pinned at CPS   *)
(* level (vc_contains_terror / vc_expect_located_error), the I-C       *)
(* convention. CEK builtin failures carry their own names and are      *)
(* asserted verbatim where they are the pinned contract.               *)
(* ------------------------------------------------------------------ *)

(* The rewarding policy under test: the transaction's redeemer carries
   the DECLARED expected recipient credential (the role-config leg), the
   ScriptInfo stake credential must equal it, the transaction must
   actually withdraw that stake credential (the claim), at a policy
   floor amount. Exercises reward-credential, script-credential-equals
   against a declared credential (LINKAGE USAGE DATA field),
   count-tx-withdrawals-at-credential and
   withdrawal-lovelace-at-credential. *)
let xr_reward_policy_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XR-REWARD-POLICY.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-STAKE-CRED PIC X(200).
77 WS-CLAIM-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-CLAIM-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-IS-EXPECTED PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 REWARD-TRANSACTION.
   10 FILLER PIC X(1).
05 REWARD-REDEEMER.
   10 EXPECTED-CRED USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-STAKE-CRED.
        CALL "script-credential-equals"
             USING EXPECTED-CRED OF REWARD-REDEEMER WS-STAKE-CRED
             RETURNING WS-IS-EXPECTED.
        IF WS-IS-EXPECTED IS NOT EQUAL TO 1
           REJECT BECAUSE "reward paid to unexpected stake credential"
        END-IF.
        CALL "count-tx-withdrawals-at-credential"
             USING WS-STAKE-CRED
             RETURNING WS-CLAIM-COUNT.
        IF WS-CLAIM-COUNT IS LESS THAN 1
           REJECT BECAUSE "reward not claimed in this transaction"
        END-IF.
        CALL "withdrawal-lovelace-at-credential"
             USING WS-STAKE-CRED
             RETURNING WS-CLAIM-AMOUNT.
        IF WS-CLAIM-AMOUNT IS LESS THAN 1000000
           REJECT BECAUSE "reward amount below policy floor"
        END-IF.
        ACCEPT.

END CONTRACT XR-REWARD-POLICY.
|}

(* Concrete V3 fixtures. Credential = Constr 0 [B pkh] (pubkey) /
   Constr 1 [B sh] (script). wdrl = Map Credential (I lovelace).
   ScriptInfo: REWARDING = Constr 2 [cred]; SPENDING = the mc_ shape
   (Constr 1 [I outref; Just Constr 0 [Constr 0 [I; I]]]). *)
let xr_pubkey_cred hash =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero, [ Cabol_uplc.Uplc_ast.B (Bytes.of_string hash) ]) : Cabol_uplc.Uplc_ast.data)
let xr_script_cred hash =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.one, [ Cabol_uplc.Uplc_ast.B (Bytes.of_string hash) ]) : Cabol_uplc.Uplc_ast.data)
let xr_lovelace n = Cabol_uplc.Uplc_ast.I (Z.of_int n)

(* TxInfo = Constr 0 [exactly 16 fields, canonical V3 order]; only
   field 6 (wdrl) carries interesting data — the canonical preamble's
   field walk needs all sixteen. *)
let xr_txinfo ~wdrl =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ Cabol_uplc.Uplc_ast.DataList [];          (*  0 inputs *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  1 referenceInputs *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  2 outputs *)
       xr_lovelace 0;                            (*  3 fee *)
       Cabol_uplc.Uplc_ast.Map [];               (*  4 mint *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  5 certificates *)
       wdrl;                                     (*  6 wdrl — the view under test *)
       Cabol_uplc.Uplc_ast.Constr
         (Z.zero,
          [ Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.Constr
                   (Z.one, [ xr_lovelace 0 ]); tc_closed_cl ]);
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero, [ tc_pos_inf_ext; tc_closed_cl ]) ]); (* 7 valid_range *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  8 signatories *)
       Cabol_uplc.Uplc_ast.Map [];               (*  9 redeemers *)
       Cabol_uplc.Uplc_ast.Map [];               (* 10 datums *)
       Cabol_uplc.Uplc_ast.B Bytes.empty;        (* 11 txId *)
       Cabol_uplc.Uplc_ast.Map [];               (* 12 votes *)
       Cabol_uplc.Uplc_ast.DataList [];          (* 13 proposalProcedures *)
       Cabol_uplc.Uplc_ast.Constr (Z.one, []);   (* 14 treasury (Nothing) *)
       Cabol_uplc.Uplc_ast.Constr (Z.one, []) ]) : Cabol_uplc.Uplc_ast.data) (* 15 donation (Nothing) *)

let xr_ctx_data ~redeemer ~scriptinfo ~wdrl =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ xr_txinfo ~wdrl;
       redeemer;
       scriptinfo ]) : Cabol_uplc.Uplc_ast.data)

(* The rewarding fixture: ScriptInfo = Constr 2 [stake credential],
   withdrawals map claiming that same credential, and the redeemer
   carrying the declared expected recipient credential. *)
let xr_rewarding_ctx ~redeemer_expected ~cred ~entries ~amount =
  xr_ctx_data
    ~redeemer:
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.zero, [ xr_script_cred redeemer_expected ]) : Cabol_uplc.Uplc_ast.data))
    ~scriptinfo:((Cabol_uplc.Uplc_ast.Constr (Z.of_int 2, [ cred ]) : Cabol_uplc.Uplc_ast.data))
    ~wdrl:(Cabol_uplc.Uplc_ast.Map
             ((cred, xr_lovelace amount) :: entries))

(* The spending fixture (mc_ctx_data shape, tag 1 + Just datum). *)
let xr_spending_ctx =
  xr_ctx_data ~redeemer:(xr_lovelace 0)
    ~scriptinfo:
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.one,
          [ (* Ledger TxOutRef (Constr 0 [txid bytes; index]): a bare
               integer there is not ledger-buildable and the purpose
               gate rejects it. *)
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.B (Bytes.of_string "txid");
                 xr_lovelace 0 ]);
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.Constr
                   (Z.zero, [ xr_lovelace 0; xr_lovelace 0 ]) ]) ]) : Cabol_uplc.Uplc_ast.data))
    ~wdrl:(Cabol_uplc.Uplc_ast.Map [])

type xr_outcome =
  | Xr_accept
  | Xr_reject of string
  | Xr_compile_failed of string
  | Xr_unsupported of string

let xr_eval source sc =
  match Parse.parse_string ~filename:"xr_reward_boundary.cabol" source with
  | Error err -> Xr_compile_failed ("parse: " ^ Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cir_fixture.lower ast in
        let field_info = Field_analysis.analyze_program ast cps_prog in
        let input : Cabol_backend.Backend_input.t =
          { program = cps_prog;
            source_files = [];
            field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None }
        in
        match
          (Cabol_backend.Compile.compile_from_cps
             (Cabol_backend.Backend_config.default ())
             input).artifacts
        with
        | None -> Xr_compile_failed "compile_from_cps produced no artifacts"
        | Some arts -> (
            match Tc_eval.evaluate_validator_with_data arts sc with
            | Tc_eval.Success _ -> Xr_accept
            | Tc_eval.Failure msg -> Xr_reject msg
            | Tc_eval.Unsupported msg -> Xr_unsupported msg)
      with
      | Cabol_cps.Transform_error.Error e ->
          Xr_compile_failed (Cabol_cps.Transform_error.to_string e))

let xr_expect_accept ~label source sc =
  match xr_eval source sc with
  | Xr_accept -> ()
  | Xr_reject msg | Xr_unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)
  | Xr_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* An evaluator gap must never count as a rejection (no faked gates). *)
let xr_expect_reject ~label source sc =
  match xr_eval source sc with
  | Xr_reject _ -> ()
  | Xr_accept ->
      assert_failure (Printf.sprintf "%s: expected reject, got accept" label)
  | Xr_unsupported msg ->
      assert_failure (Printf.sprintf "%s: unsupported eval: %s" label msg)
  | Xr_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* (a) The rewarding boundary on concrete V3 fixtures: the claimed,
   floor-satisfaying reward to the declared recipient accepts; the
   unclaimed / other-recipient / below-floor cases reject. *)
let test_xr_rewarding_policy_accepts_claimed_reward _ =
  xr_expect_accept
    ~label:"reward policy accepts the claimed reward"
    xr_reward_policy_source
    (xr_rewarding_ctx ~redeemer_expected:"mypolicyhash"
       ~cred:(xr_script_cred "mypolicyhash")
       ~entries:[] ~amount:2_000_000)

let test_xr_rewarding_policy_rejects_unclaimed_reward _ =
  (* Empty withdrawals map: no entry claims the stake credential, so
     the count probe reads 0 and the policy rejects. *)
  xr_expect_reject
    ~label:"reward policy rejects an empty withdrawals view"
    xr_reward_policy_source
    (xr_ctx_data
       ~redeemer:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.zero, [ xr_script_cred "mypolicyhash" ]) : Cabol_uplc.Uplc_ast.data))
       ~scriptinfo:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.of_int 2, [ xr_script_cred "mypolicyhash" ]) : Cabol_uplc.Uplc_ast.data))
       ~wdrl:(Cabol_uplc.Uplc_ast.Map []))

let test_xr_rewarding_policy_rejects_other_recipient _ =
  (* The redeemer declares a DIFFERENT recipient credential than the
     ScriptInfo names: the declared-credential equality leg rejects
     before the count probe (the fixture's withdrawal map does claim
     the ScriptInfo credential, so only the equality leg can reject). *)
  xr_expect_reject
    ~label:"reward policy rejects another stake credential"
    xr_reward_policy_source
    (xr_rewarding_ctx ~redeemer_expected:"otherpoolhash"
       ~cred:(xr_script_cred "mypolicyhash")
       ~entries:[] ~amount:9_000_000)

let test_xr_rewarding_policy_rejects_below_floor _ =
  xr_expect_reject
    ~label:"reward policy rejects a below-floor amount"
    xr_reward_policy_source
    (xr_rewarding_ctx ~redeemer_expected:"mypolicyhash"
       ~cred:(xr_script_cred "mypolicyhash")
       ~entries:[] ~amount:999_999)

(* Wrong-purpose fixtures: a REWARDING program run against a SPENDING
   ScriptInfo rejects at the preamble tag gate (fail-closed), and a
   SPENDING program against the rewarding fixture rejects the mirror
   way. The S-02A diagnostic strings are pinned at CPS level below. *)
let test_xr_rewarding_program_on_spending_fixture_rejects _ =
  xr_expect_reject
    ~label:"rewarding program on spending fixture"
    xr_reward_policy_source
    xr_spending_ctx

let test_xr_rewarding_preamble_arity_fail_closed _ =
  xr_expect_reject
    ~label:"rewarding ScriptInfo arity 0"
    xr_reward_policy_source
    (xr_ctx_data
       ~redeemer:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.zero, [ xr_script_cred "mypolicyhash" ]) : Cabol_uplc.Uplc_ast.data))
       ~scriptinfo:((Cabol_uplc.Uplc_ast.Constr (Z.of_int 2, []) : Cabol_uplc.Uplc_ast.data))
       ~wdrl:(Cabol_uplc.Uplc_ast.Map []))

let test_xr_spending_program_on_rewarding_fixture_rejects _ =
  let src = tc_fence_source
      "        VALIDATE TIME-RANGE IS AT OR BEFORE WS-EXPIRY."
  in
  xr_expect_reject
    ~label:"spending program on rewarding fixture"
    src
    (xr_ctx_data
       ~redeemer:(xr_lovelace 0)
       ~scriptinfo:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.of_int 2, [ xr_script_cred "mypolicyhash" ]) : Cabol_uplc.Uplc_ast.data))
       ~wdrl:(Cabol_uplc.Uplc_ast.Map []))

(* The preamble's S-02A gate strings are pinned at CPS level (the
   backend lowers TErrors to bare UPLC error, so the CEK cannot carry
   them). *)
let test_xr_preamble_s02a_terror_strings _ =
  let check ~label ~needle source =
    match Parse.parse_string ~filename:"xr_s02a.cabol" source with
    | Error err ->
        assert_failure (Printf.sprintf "%s: parse %s" label
                          (Parse.format_error err))
    | Ok prog ->
        let cps = Cir_fixture.lower prog in
        assert_bool
          (Printf.sprintf "%s: expected CPS TError %S" label needle)
          (vc_contains_terror needle cps.body)
  in
  check ~label:"rewarding tag gate" ~needle:"S-02A: invalid Rewarding ScriptInfo tag"
    xr_reward_policy_source;
  check ~label:"spending tag gate"
    ~needle:"S-02A: invalid Spending ScriptInfo tag"
    (tc_fence_source "        VALIDATE TIME-RANGE IS AT OR BEFORE WS-EXPIRY.")

(* sum-withdrawal-lovelace / count-tx-withdrawals evaluated on
   concrete entries, plus the missing-key-is-zero law. *)
let xr_lovelace_sum_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XR-WDRL-SUM.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-TOTAL PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-ENTRY-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OTHER-CRED PIC X(200).
77 WS-OTHER-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 77.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 REWARD-TRANSACTION.
   10 FILLER PIC X(1).
05 REWARD-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-withdrawal-lovelace" RETURNING WS-TOTAL.
        CALL "count-tx-withdrawals" RETURNING WS-ENTRY-COUNT.
        CALL "withdrawal-lovelace-at-credential"
             USING WS-OTHER-CRED
             RETURNING WS-OTHER-AMOUNT.
        COMPUTE WS-TOTAL = WS-TOTAL + WS-OTHER-AMOUNT + WS-ENTRY-COUNT.
        GOBACK RETURNING WS-TOTAL.

END CONTRACT XR-WDRL-SUM.
|}

let test_xr_withdrawal_lovelace_sums_and_missing_key_is_zero _ =
  let artifacts =
    mc_compile_artifacts ~label:"xr-wdrl-sum" xr_lovelace_sum_source in
  let eval entries =
    match
      Tc_eval.run_applied artifacts.uplc_program
        [ Cabol_uplc.Uplc_ast.Data
            (xr_ctx_data
               ~redeemer:(xr_lovelace 0)
               ~scriptinfo:
                 ((Cabol_uplc.Uplc_ast.Constr
                    (Z.of_int 2, [ xr_script_cred "mypolicyhash" ]) : Cabol_uplc.Uplc_ast.data))
               ~wdrl:
                 (Cabol_uplc.Uplc_ast.Map
                    ((xr_script_cred "mypolicyhash", xr_lovelace 1_000)
                     :: entries))) ]
    with
    | Tc_eval.Success (Tc_eval.VConst (Cabol_uplc.Uplc_ast.Integer z)) ->
        Z.to_int z
    | other ->
        assert_failure
          (Printf.sprintf "xr-wdrl-sum: expected integer, got %s"
             (Tc_eval.string_of_outcome other))
  in
  (* sum 1000 + other entry 500 + absent-key read 0 + entry count 2. *)
  assert_equal ~printer:string_of_int ~msg:"two-entry sum + absent key"
    1502
    (eval [ (xr_pubkey_cred "somepkh", xr_lovelace 500) ]);
  (* sum 1000 + no other entries + absent-key read 0 + entry count 1. *)
  assert_equal ~printer:string_of_int ~msg:"single-entry sum + absent key"
    1001 (eval [])

let test_xr_stake_key_predicate_composition _ =
  (* "Was the reward paid to a stake KEY (pubkey credential) rather
     than a script?" — the sanctioned data-constr-tag composition over
     reward-credential (no new predicate form needed). *)
  let src =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XR-STAKE-KEY.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-STAKE-CRED PIC X(200).
77 WS-CRED-TAG PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-CLAIM-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 REWARD-TRANSACTION.
   10 FILLER PIC X(1).
05 REWARD-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-STAKE-CRED.
        CALL "data-constr-tag" USING WS-STAKE-CRED RETURNING WS-CRED-TAG.
        IF WS-CRED-TAG IS NOT EQUAL TO 0
           REJECT BECAUSE "reward must go to a stake key"
        END-IF.
        CALL "count-tx-withdrawals-at-credential"
             USING WS-STAKE-CRED
             RETURNING WS-CLAIM-COUNT.
        IF WS-CLAIM-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "reward not claimed exactly once"
        END-IF.
        ACCEPT.

END CONTRACT XR-STAKE-KEY.
|}
  in
  let ctx cred =
    xr_ctx_data ~redeemer:(xr_lovelace 0)
      ~scriptinfo:((Cabol_uplc.Uplc_ast.Constr (Z.of_int 2, [ cred ]) : Cabol_uplc.Uplc_ast.data))
      ~wdrl:
        (Cabol_uplc.Uplc_ast.Map [ (cred, xr_lovelace 2_000_000) ])
  in
  xr_expect_accept ~label:"stake-key predicate accepts pubkey credential"
    src (ctx (xr_pubkey_cred "stakepkh1234"));
  xr_expect_reject ~label:"stake-key predicate rejects script credential"
    src (ctx (xr_script_cred "scriptshhash"))

(* CPS-shape pins: reward-credential reuses the preamble-bound
   CURRENT-STAKE-CRED and registers its result Data-bound; the
   withdrawals probes lower to the UnMapData pair-list fold with
   PEqualsData key matches and UnIData lovelace unwraps; each RETURNING
   adds exactly one binding (the I-C delta convention). *)
let test_xr_reward_credential_rewarding_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-xr-reward-cred.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-STAKE-CRED PIC X(200).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 REWARD-TRANSACTION.
   10 FILLER PIC X(1).
05 REWARD-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-STAKE-CRED.
        ACCEPT.

END CONTRACT test-xr-reward-cred.
|} in
  match Parse.parse_string ~filename:"test_xr_reward_cred.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_bool
        "reward-credential should reuse the preamble-bound \
         CURRENT-STAKE-CRED"
        (ic_count_var_use "CURRENT-STAKE-CRED" cps.body >= 1);
      assert_bool
        "reward-credential should register its result as Data-bound for \
         downstream CALL arguments"
        (assert_credential_result prog);
      let without_calls =
        Str.global_replace
          (Str.regexp_string
             "        CALL \"reward-credential\" RETURNING WS-STAKE-CRED.\n")
          "" code
      in
      ic_assert_returning_bound_once
        ~label:"test-xr-reward-cred" ~with_calls:code
        ~without_calls "WS-STAKE-CRED"
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_xr_withdrawals_probes_cps _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-xr-wdrl-probes.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-STAKE-CRED PIC X(200).
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 REWARD-TRANSACTION.
   10 FILLER PIC X(1).
05 REWARD-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-STAKE-CRED.
        CALL "count-tx-withdrawals" RETURNING WS-COUNT.
        CALL "count-tx-withdrawals-at-credential"
             USING WS-STAKE-CRED
             RETURNING WS-COUNT.
        CALL "sum-withdrawal-lovelace" RETURNING WS-AMOUNT.
        CALL "withdrawal-lovelace-at-credential"
             USING WS-STAKE-CRED
             RETURNING WS-AMOUNT.
        ACCEPT.

END CONTRACT test-xr-wdrl-probes.
|} in
  (* Delta counts over a purpose-matched no-CALL control: the
     count_user_primop preamble baseline is a SPENDING program, whose
     preamble's PNullList shape differs from the REWARDING preamble, so
     the fold contribution is pinned by delta on this same source. *)
  let count_in code counter =
    match Parse.parse_string ~filename:"test_xr_wdrl_probes.cabol" code with
    | Ok prog -> counter (Cir_fixture.lower prog).body
    | Error err ->
        assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))
  in
  let without_calls =
    List.fold_left
      (fun acc needle ->
         Str.global_replace (Str.regexp_string needle) "" acc)
      code
      [ "        CALL \"count-tx-withdrawals\" RETURNING WS-COUNT.\n";
        "        CALL \"count-tx-withdrawals-at-credential\"\n             USING WS-STAKE-CRED\n             RETURNING WS-COUNT.\n";
        "        CALL \"sum-withdrawal-lovelace\" RETURNING WS-AMOUNT.\n";
        "        CALL \"withdrawal-lovelace-at-credential\"\n             USING WS-STAKE-CRED\n             RETURNING WS-AMOUNT.\n" ]
  in
  let delta primop ~msg ~expected =
    assert_equal ~printer:string_of_int ~msg expected
      (count_in code (count_primop primop)
       - count_in without_calls (count_primop primop))
  in
  delta Cps_ast.PUnMapData
    ~msg:"the four withdrawals probes should decode the txInfo.wdrl Map           with UnMapData (one each)" ~expected:4;
  delta Cps_ast.PEqualsData
    ~msg:"the two at-credential probes should match keys with           PEqualsData (exactly one each)" ~expected:2;
  delta Cps_ast.PUnIData
    ~msg:"the lovelace probes should unwrap entry values with UnIData           (one each)" ~expected:2;
  delta Cps_ast.PNullList
    ~msg:"each fold should terminate on the empty pair list" ~expected:4;
  (* fix walkers: one per probe *)
  assert_equal ~printer:string_of_int
    ~msg:"each withdrawals probe should keep its own unbounded fix walker"
    4 (count_in code (count_builtin "fix")
       - count_in without_calls (count_builtin "fix"))

(* (b) Located diagnostics: reward-credential under a non-REWARDING
   declared purpose is a compile-time located reject (the rewarding
   boundary never fabricates the stake credential — under SPENDING the
   I-C own-script-credential would silently return the spent input's
   payment credential, a different thing), and every arity misuse is
   a located reject. *)
let test_xr_reward_credential_wrong_purpose_located _ =
  let purpose_reject_program purpose =
    Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-xr-purpose-reject.
SCRIPT-PURPOSE. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC X(200).

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-A.
        ACCEPT.

END CONTRACT test-xr-purpose-reject.
|} purpose
  in
  List.iter
    (fun purpose ->
       vc_expect_located_error
         (Printf.sprintf
            "reward-credential requires SCRIPT-PURPOSE. REWARDING. (the \
             stake credential exists only in Rewarding ScriptInfo); %s \
             ScriptInfo carries no reward credential"
            purpose)
         16 8
         (purpose_reject_program purpose))
    [ "SPENDING"; "MINTING"; "CERTIFYING"; "VOTING"; "PROPOSING" ]

let test_xr_withdrawals_probe_misuse_located _ =
  let malformed_call call_sentence = Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-xr-malformed.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT test-xr-malformed.
|} call_sentence in
  vc_expect_located_error
    "count-tx-withdrawals takes no USING params and requires a RETURNING \
     variable"
    17 8
    (malformed_call
       "        CALL \"count-tx-withdrawals\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "count-tx-withdrawals-at-credential requires (credential) and a \
     RETURNING variable"
    17 8
    (malformed_call
       "        CALL \"count-tx-withdrawals-at-credential\" RETURNING WS-B.");
  vc_expect_located_error
    "sum-withdrawal-lovelace takes no USING params and requires a \
     RETURNING variable"
    17 8
    (malformed_call
       "        CALL \"sum-withdrawal-lovelace\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "withdrawal-lovelace-at-credential requires (credential) and a \
     RETURNING variable"
    17 8
    (malformed_call
       "        CALL \"withdrawal-lovelace-at-credential\" USING WS-A.")

(* R4CL lane (residual-closure 2026-10-05 list-traversal class): the
   total-count probes count-tx-inputs / count-tx-outputs — the
   list-length walk proper over txInfo.inputs / txInfo.outputs.  Value
   matrix on concrete V3 fixtures (0/1/3 entries), the
   exactly-one-total-output REJECT leg (CU-214's named missing probe),
   the fail-closed non-list field, the no-element-inspection codegen
   law, and the located misuse diagnostics. *)

(* TxInfo = the canonical 16-field V3 shape with fields 0 (inputs) and
   2 (outputs) parameterized; elements are plausible minimal TxOut /
   TxInInfo shapes (the count never inspects them — that is the law
   under test, so the elements carry no data the count could need). *)
let r4cl_txinfo ~(inputs : Cabol_uplc.Uplc_ast.data list)
    ~(outputs : Cabol_uplc.Uplc_ast.data list) =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ Cabol_uplc.Uplc_ast.DataList inputs;    (*  0 inputs *)
       Cabol_uplc.Uplc_ast.DataList [];        (*  1 referenceInputs *)
       Cabol_uplc.Uplc_ast.DataList outputs;   (*  2 outputs *)
       xr_lovelace 0;                            (*  3 fee *)
       Cabol_uplc.Uplc_ast.Map [];               (*  4 mint *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  5 certificates *)
       Cabol_uplc.Uplc_ast.Map [];               (*  6 wdrl *)
       Cabol_uplc.Uplc_ast.Constr
         (Z.zero,
          [ Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.Constr
                   (Z.one, [ xr_lovelace 0 ]); tc_closed_cl ]);
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero, [ tc_pos_inf_ext; tc_closed_cl ]) ]); (* 7 valid_range *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  8 signatories *)
       Cabol_uplc.Uplc_ast.Map [];               (*  9 redeemers *)
       Cabol_uplc.Uplc_ast.Map [];               (* 10 datums *)
       Cabol_uplc.Uplc_ast.B Bytes.empty;        (* 11 txId *)
       Cabol_uplc.Uplc_ast.Map [];               (* 12 votes *)
       Cabol_uplc.Uplc_ast.DataList [];          (* 13 proposalProcedures *)
       Cabol_uplc.Uplc_ast.Constr (Z.one, []);   (* 14 treasury (Nothing) *)
       Cabol_uplc.Uplc_ast.Constr (Z.one, []) ]) : Cabol_uplc.Uplc_ast.data) (* 15 donation (Nothing) *)

let r4cl_spending_ctx ~inputs ~outputs =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ r4cl_txinfo ~inputs ~outputs;
       xr_lovelace 0;
       Cabol_uplc.Uplc_ast.Constr
         (Z.one,
          [ (* Ledger TxOutRef (Constr 0 [txid bytes; index]): a bare
               integer there is not ledger-buildable and the purpose
               gate rejects it. *)
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.B (Bytes.of_string "txid");
                 xr_lovelace 0 ]);
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.Constr
                   (Z.zero, [ xr_lovelace 0; xr_lovelace 0 ]) ]) ]) ]) : Cabol_uplc.Uplc_ast.data)

let r4cl_counts_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. R4CL-COUNTS.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-TOTAL PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 T.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-inputs" RETURNING WS-INS.
        CALL "count-tx-outputs" RETURNING WS-OUTS.
        COMPUTE WS-TOTAL = WS-INS + WS-OUTS.
        GOBACK RETURNING WS-TOTAL.

END CONTRACT R4CL-COUNTS.
|}

let r4cl_eval_total ~inputs ~outputs =
  let artifacts =
    mc_compile_artifacts ~label:"r4cl-counts" r4cl_counts_source in
  match
    Tc_eval.run_applied artifacts.uplc_program
      [ Cabol_uplc.Uplc_ast.Data (r4cl_spending_ctx ~inputs ~outputs) ]
  with
  | Tc_eval.Success (Tc_eval.VConst (Cabol_uplc.Uplc_ast.Integer z)) ->
      Z.to_int z
  | other ->
      assert_failure
        (Printf.sprintf "r4cl-counts: expected integer, got %s"
           (Tc_eval.string_of_outcome other))

let test_r4cl_total_counts_value_matrix _ =
  (* 0 + 0, 1 + 2, 3 + 1 — the exact side counts, empty side reads 0. *)
  assert_equal ~printer:string_of_int ~msg:"empty tx counts 0" 0
    (r4cl_eval_total ~inputs:[] ~outputs:[]);
  assert_equal ~printer:string_of_int ~msg:"1 input + 2 outputs counts 3" 3
    (r4cl_eval_total ~inputs:[ xr_lovelace 0 ] ~outputs:[ xr_lovelace 0;
                                                        xr_lovelace 0 ]);
  assert_equal ~printer:string_of_int ~msg:"3 inputs + 1 output counts 4" 4
    (r4cl_eval_total ~inputs:[ xr_lovelace 0; xr_lovelace 0; xr_lovelace 0 ]
       ~outputs:[ xr_lovelace 0 ])

let test_r4cl_exactly_one_total_output_reject_leg _ =
  (* The CU-214 shape: "exactly-one-total-output" keyed on the TOTAL
     count, not an at-script variant. *)
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. R4CL-ONE-OUT.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUTS PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 T.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs" RETURNING WS-OUTS.
        IF WS-OUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "expected exactly one total output"
        END-IF.
        ACCEPT.

END CONTRACT R4CL-ONE-OUT.
|}
  in
  let outs n = List.init n (fun _ -> xr_lovelace 0) in
  xr_expect_accept ~label:"r4cl one-output accepts at 1" source
    (r4cl_spending_ctx ~inputs:[] ~outputs:(outs 1));
  xr_expect_reject ~label:"r4cl one-output rejects at 0" source
    (r4cl_spending_ctx ~inputs:[] ~outputs:[]);
  xr_expect_reject ~label:"r4cl one-output rejects at 2" source
    (r4cl_spending_ctx ~inputs:[] ~outputs:(outs 2))

let test_r4cl_count_non_list_field_fails_closed _ =
  (* A txInfo whose inputs field is an Integer, not a list: the probe
     faults at the UnListData untag — never a zero count. *)
  let artifacts =
    mc_compile_artifacts ~label:"r4cl-counts" r4cl_counts_source in
  let ctx =
    Cabol_uplc.Uplc_ast.Data
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.zero,
          [ Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ xr_lovelace 7;                       (* 0 inputs — NOT a list *)
                 Cabol_uplc.Uplc_ast.DataList [];     (* 1 referenceInputs *)
                 Cabol_uplc.Uplc_ast.DataList [];
                 xr_lovelace 0;
                 Cabol_uplc.Uplc_ast.Map [];
                 Cabol_uplc.Uplc_ast.DataList [];
                 Cabol_uplc.Uplc_ast.Map [];
                 Cabol_uplc.Uplc_ast.Constr (Z.one, []);
                 Cabol_uplc.Uplc_ast.DataList [];
                 Cabol_uplc.Uplc_ast.Map [];
                 Cabol_uplc.Uplc_ast.Map [];
                 Cabol_uplc.Uplc_ast.B Bytes.empty;
                 Cabol_uplc.Uplc_ast.Map [];
                 Cabol_uplc.Uplc_ast.DataList [];
                 Cabol_uplc.Uplc_ast.Constr (Z.one, []);
                 Cabol_uplc.Uplc_ast.Constr (Z.one, []) ]);
            xr_lovelace 0;
            Cabol_uplc.Uplc_ast.Constr
              (Z.one,
               [ xr_lovelace 0;
                 Cabol_uplc.Uplc_ast.Constr
                   (Z.zero,
                    [ Cabol_uplc.Uplc_ast.Constr
                        (Z.zero, [ xr_lovelace 0; xr_lovelace 0 ]) ]) ]) ]) : Cabol_uplc.Uplc_ast.data))
  in
  (match Tc_eval.run_applied artifacts.uplc_program [ ctx ] with
   | Tc_eval.Failure _ -> ()
   | other ->
       assert_failure
         (Printf.sprintf
            "r4cl-counts: non-list inputs field must fail the CEK, got %s"
            (Tc_eval.string_of_outcome other)))

let test_r4cl_total_count_codegen_elements_uninspected _ =
  (* Codegen identity: each total-count probe adds exactly one fix
     walker, one UnListData, and one NullList check — and NO HeadList:
     elements are never inspected (a count is a length, not a
     validation). *)
  let count_in code counter =
    match
      Parse.parse_string ~filename:"r4cl_codegen.cabol" code with
    | Ok prog -> counter (Cir_fixture.lower prog).body
    | Error err ->
        assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))
  in
  let without_calls =
    List.fold_left
      (fun acc needle ->
         Str.global_replace (Str.regexp_string needle) "" acc)
      r4cl_counts_source
      [ "        CALL \"count-tx-inputs\" RETURNING WS-INS.\n";
        "        CALL \"count-tx-outputs\" RETURNING WS-OUTS.\n" ]
  in
  let delta counter ~msg ~expected =
    assert_equal ~printer:string_of_int ~msg expected
      (count_in r4cl_counts_source counter
       - count_in without_calls counter)
  in
  delta (count_primop Cps_ast.PUnListData)
    ~msg:"each total-count probe untags its side once" ~expected:2;
  delta (count_primop Cps_ast.PNullList)
    ~msg:"each fold terminates on the empty list" ~expected:2;
  assert_equal ~printer:string_of_int
    ~msg:"each probe keeps its own unbounded fix walker" 2
    (count_in r4cl_counts_source (count_builtin "fix")
     - count_in without_calls (count_builtin "fix"))
  (* The "elements are never inspected" law is pinned at the VALUE
     level by test_r4cl_total_counts_value_matrix: its elements are
     plain integers (I 0), not TxOut shapes — a walker that unpacked
     elements the way the at-script counts do would fault UnConstrData
     on every one of them, yet the counts return exactly N. *)

let test_r4cl_total_count_misuse_located _ =
  let malformed_call call_sentence = Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-r4cl-malformed.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT test-r4cl-malformed.
|} call_sentence in
  vc_expect_located_error
    "count-tx-inputs takes no USING params and requires a RETURNING \
     variable"
    17 8
    (malformed_call
       "        CALL \"count-tx-inputs\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "count-tx-outputs takes no USING params and requires a RETURNING \
     variable"
    17 8
    (malformed_call
       "        CALL \"count-tx-outputs\" USING WS-A RETURNING WS-B.")

(* MC lane (R3 minting wave): the MINTING purpose boundary on concrete
   V3 fixtures — value-level accept/reject through the full pipeline
   and the reference CEK, the fail-closed wrong-purpose law on both
   sides (runtime S-02A preamble gates, compile-time located identity
   gate), and the FAM-2 identity leg (policy id read from ScriptInfo
   only, never fabricated).

   MintingScript = Constr 0 [B currency-symbol] (transform.ml
   with_scriptinfo Minting arm: tag gate, exact-list arity gate,
   UnBData+PBData roundtrip gate, binds CURRENT-POLICY-ID).
   txInfo.mint = Map CurrencySymbol (Map TokenName Integer): the
   value-of-mint-asset / count-mint-assets probes fold it; a burn
   reads as a negative quantity, an absent key as 0. *)
let mcm_policy_id = "mcpolicyidhash"
let mcm_asset_name = "mcasset"

let mcm_mint ~entries =
  Cabol_uplc.Uplc_ast.Map entries

let mcm_txinfo ~mint =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ Cabol_uplc.Uplc_ast.DataList [];          (*  0 inputs *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  1 referenceInputs *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  2 outputs *)
       xr_lovelace 0;                            (*  3 fee *)
       mint;                                     (*  4 mint — the view under test *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  5 certificates *)
       Cabol_uplc.Uplc_ast.Map [];               (*  6 wdrl *)
       Cabol_uplc.Uplc_ast.Constr
         (Z.zero,
          [ Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.Constr
                   (Z.one, [ xr_lovelace 0 ]); tc_closed_cl ]);
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero, [ tc_pos_inf_ext; tc_closed_cl ]) ]); (* 7 valid_range *)
       Cabol_uplc.Uplc_ast.DataList [];          (*  8 signatories *)
       Cabol_uplc.Uplc_ast.Map [];               (*  9 redeemers *)
       Cabol_uplc.Uplc_ast.Map [];               (* 10 datums *)
       Cabol_uplc.Uplc_ast.B Bytes.empty;        (* 11 txId *)
       Cabol_uplc.Uplc_ast.Map [];               (* 12 votes *)
       Cabol_uplc.Uplc_ast.DataList [];          (* 13 proposalProcedures *)
       Cabol_uplc.Uplc_ast.Constr (Z.one, []);   (* 14 treasury (Nothing) *)
       Cabol_uplc.Uplc_ast.Constr (Z.one, []) ]) : Cabol_uplc.Uplc_ast.data) (* 15 donation (Nothing) *)

let mcm_ctx_data ~redeemer ~scriptinfo ~mint =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ mcm_txinfo ~mint;
       redeemer;
       scriptinfo ]) : Cabol_uplc.Uplc_ast.data)

(* The minting fixture: ScriptInfo = Constr 0 [B policy id], the mint
   map minting one asset under that policy, the redeemer naming the
   expected asset. *)
let mcm_minting_ctx ~asset_name ~mint ~policy_payload =
  mcm_ctx_data
    ~redeemer:
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.zero, [ Cabol_uplc.Uplc_ast.B (Bytes.of_string asset_name) ]) : Cabol_uplc.Uplc_ast.data))
    ~scriptinfo:
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.zero, [ Cabol_uplc.Uplc_ast.B (Bytes.of_string policy_payload) ]) : Cabol_uplc.Uplc_ast.data))
    ~mint

let mcm_one_asset_mint ~policy ~name ~qty =
  mcm_mint
    ~entries:[
      ( Cabol_uplc.Uplc_ast.B (Bytes.of_string policy),
        Cabol_uplc.Uplc_ast.Map
          [ ( Cabol_uplc.Uplc_ast.B (Bytes.of_string name),
              xr_lovelace qty ) ] ) ]

(* The one-shot minting policy the value tests run: the minted
   quantity of (own policy id, redeemer-named asset) must equal the
   policy floor exactly, and the mint must carry exactly one asset
   class. CURRENT-POLICY-ID is read bare — the context is the only
   source of the policy id (FAM-2). *)
let mcm_policy_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MC-MINT-POLICY.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-ASSET-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 FILLER PIC X(1).
05 MINT-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-mint-asset"
             USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-MINTED.
        IF WS-MINTED IS NOT EQUAL TO 1000
           REJECT BECAUSE "mint quantity deviates from policy"
        END-IF.
        CALL "count-mint-assets" RETURNING WS-ASSET-COUNT.
        IF WS-ASSET-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "policy mints exactly one asset class"
        END-IF.
        ACCEPT.

END CONTRACT MC-MINT-POLICY.
|}

(* The identity leg: own-script-hash, the bare CURRENT-POLICY-ID and
   own-script-credential all read the same context-derived policy id
   and match the redeemer-declared values only when the fixture says
   so. *)
let mcm_identity_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MC-MINT-IDENTITY.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-HASH PIC X(200).
77 WS-OWN-CRED PIC X(200).
77 WS-IS-EXPECTED PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 FILLER PIC X(1).
05 MINT-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-CRED USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        IF WS-OWN-HASH IS NOT EQUAL TO EXPECTED-POLICY-ID OF MINT-REDEEMER
           REJECT BECAUSE "own script hash is not the declared policy id"
        END-IF.
        IF CURRENT-POLICY-ID IS NOT EQUAL TO
           EXPECTED-POLICY-ID OF MINT-REDEEMER
           REJECT BECAUSE "policy id mismatch"
        END-IF.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "script-credential-equals"
             USING EXPECTED-CRED OF MINT-REDEEMER WS-OWN-CRED
             RETURNING WS-IS-EXPECTED.
        IF WS-IS-EXPECTED IS NOT EQUAL TO 1
           REJECT BECAUSE "own credential is not the declared script credential"
        END-IF.
        ACCEPT.

END CONTRACT MC-MINT-IDENTITY.
|}

(* The identity fixture: the redeemer declares the expected policy id
   bytestring and the expected ScriptCredential (Constr 1 [B hash]). *)
let mcm_identity_ctx ~declared_policy ~scriptinfo_policy =
  mcm_ctx_data
    ~redeemer:
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.zero,
          [ Cabol_uplc.Uplc_ast.B (Bytes.of_string declared_policy);
            xr_script_cred scriptinfo_policy ]) : Cabol_uplc.Uplc_ast.data))
    ~scriptinfo:
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.zero,
          [ Cabol_uplc.Uplc_ast.B
              (Bytes.of_string scriptinfo_policy) ]) : Cabol_uplc.Uplc_ast.data))
    ~mint:(mcm_mint ~entries:[])

type mcm_outcome =
  | Mcm_accept
  | Mcm_reject of string
  | Mcm_compile_failed of string
  | Mcm_unsupported of string

let mcm_eval source sc =
  match Parse.parse_string ~filename:"mc_mint_boundary.cabol" source with
  | Error err -> Mcm_compile_failed ("parse: " ^ Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cir_fixture.lower ast in
        let field_info = Field_analysis.analyze_program ast cps_prog in
        let input : Cabol_backend.Backend_input.t =
          { program = cps_prog;
            source_files = [];
            field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None }
        in
        match
          (Cabol_backend.Compile.compile_from_cps
             (Cabol_backend.Backend_config.default ())
             input).artifacts
        with
        | None -> Mcm_compile_failed "compile_from_cps produced no artifacts"
        | Some arts -> (
            match Tc_eval.evaluate_validator_with_data arts sc with
            | Tc_eval.Success _ -> Mcm_accept
            | Tc_eval.Failure msg -> Mcm_reject msg
            | Tc_eval.Unsupported msg -> Mcm_unsupported msg)
      with
      | Cabol_cps.Transform_error.Error e ->
          Mcm_compile_failed (Cabol_cps.Transform_error.to_string e))

let mcm_expect_accept ~label source sc =
  match mcm_eval source sc with
  | Mcm_accept -> ()
  | Mcm_reject msg | Mcm_unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)
  | Mcm_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* An evaluator gap must never count as a rejection (no faked gates). *)
let mcm_expect_reject ~label source sc =
  match mcm_eval source sc with
  | Mcm_reject _ -> ()
  | Mcm_accept ->
      assert_failure (Printf.sprintf "%s: expected reject, got accept" label)
  | Mcm_unsupported msg ->
      assert_failure (Printf.sprintf "%s: unsupported eval: %s" label msg)
  | Mcm_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* (a) The policy on concrete minting fixtures: the exact one-asset
   mint accepts; wrong quantity, wrong redeemer asset, a second asset
   class, and a burn (negative quantity) each reject on a distinct
   leg. *)
let test_mcm_mint_policy_accepts_exact_mint _ =
  mcm_expect_accept
    ~label:"mint policy accepts the exact one-asset mint"
    mcm_policy_source
    (mcm_minting_ctx ~asset_name:mcm_asset_name
       ~mint:(mcm_one_asset_mint ~policy:mcm_policy_id
                ~name:mcm_asset_name ~qty:1000)
       ~policy_payload:mcm_policy_id)

let test_mcm_mint_policy_rejects_wrong_quantity _ =
  mcm_expect_reject
    ~label:"mint policy rejects a deviating quantity"
    mcm_policy_source
    (mcm_minting_ctx ~asset_name:mcm_asset_name
       ~mint:(mcm_one_asset_mint ~policy:mcm_policy_id
                ~name:mcm_asset_name ~qty:999)
       ~policy_payload:mcm_policy_id)

let test_mcm_mint_policy_rejects_other_asset_name _ =
  (* The redeemer names an asset the transaction does not mint: the
     quantity probe reads 0 (absent key) and the floor leg rejects. *)
  mcm_expect_reject
    ~label:"mint policy rejects an un-minted asset name"
    mcm_policy_source
    (mcm_minting_ctx ~asset_name:"otherasset"
       ~mint:(mcm_one_asset_mint ~policy:mcm_policy_id
                ~name:mcm_asset_name ~qty:1000)
       ~policy_payload:mcm_policy_id)

let test_mcm_mint_policy_rejects_extra_asset_class _ =
  mcm_expect_reject
    ~label:"mint policy rejects a second asset class"
    mcm_policy_source
    (mcm_minting_ctx ~asset_name:mcm_asset_name
       ~mint:
         (mcm_mint
            ~entries:[
              ( Cabol_uplc.Uplc_ast.B (Bytes.of_string mcm_policy_id),
                Cabol_uplc.Uplc_ast.Map
                  [ ( Cabol_uplc.Uplc_ast.B (Bytes.of_string mcm_asset_name),
                      xr_lovelace 1000 );
                    ( Cabol_uplc.Uplc_ast.B (Bytes.of_string "extra"),
                      xr_lovelace 1 ) ] ) ])
       ~policy_payload:mcm_policy_id)

let test_mcm_mint_policy_rejects_burn _ =
  (* value-of-mint-asset reads the signed quantity: a burn of the same
     asset is -1000, not 1000 — the policy refuses it. *)
  mcm_expect_reject
    ~label:"mint policy rejects a burn of the policy asset"
    mcm_policy_source
    (mcm_minting_ctx ~asset_name:mcm_asset_name
       ~mint:(mcm_one_asset_mint ~policy:mcm_policy_id
                ~name:mcm_asset_name ~qty:(-1000))
       ~policy_payload:mcm_policy_id)

(* The identity leg on concrete fixtures: every identity view is the
   ScriptInfo currency symbol (FAM-2, context-derived) — accept when
   the redeemer declares the fixture's policy id, reject when it
   declares another. *)
let test_mcm_identity_leg_accepts_declared_policy _ =
  mcm_expect_accept
    ~label:"identity legs accept the declared policy id"
    mcm_identity_source
    (mcm_identity_ctx ~declared_policy:mcm_policy_id
       ~scriptinfo_policy:mcm_policy_id)

let test_mcm_identity_leg_rejects_other_policy _ =
  mcm_expect_reject
    ~label:"identity legs reject another policy id"
    mcm_identity_source
    (mcm_identity_ctx ~declared_policy:"otherpolicyhash"
       ~scriptinfo_policy:mcm_policy_id)

(* Wrong-purpose runtime law: the same policy program on a SPENDING
   ScriptInfo fails at the preamble tag gate before any policy leg
   runs; malformed minting ScriptInfo shapes (arity 0 / arity 2 /
   non-bytestring payload / wrong tag) fail closed too. *)
let test_mcm_policy_on_spending_fixture_rejects _ =
  mcm_expect_reject
    ~label:"minting program on spending fixture"
    mcm_policy_source
    xr_spending_ctx

let test_mcm_preamble_arity_fail_closed _ =
  mcm_expect_reject
    ~label:"minting ScriptInfo arity 0"
    mcm_policy_source
    (mcm_ctx_data
       ~redeemer:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.zero,
             [ Cabol_uplc.Uplc_ast.B (Bytes.of_string mcm_asset_name) ]) : Cabol_uplc.Uplc_ast.data))
       ~scriptinfo:((Cabol_uplc.Uplc_ast.Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data))
       ~mint:(mcm_mint ~entries:[]))

let test_mcm_preamble_extra_field_fail_closed _ =
  mcm_expect_reject
    ~label:"minting ScriptInfo arity 2"
    mcm_policy_source
    (mcm_ctx_data
       ~redeemer:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.zero,
             [ Cabol_uplc.Uplc_ast.B (Bytes.of_string mcm_asset_name) ]) : Cabol_uplc.Uplc_ast.data))
       ~scriptinfo:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.zero,
             [ Cabol_uplc.Uplc_ast.B (Bytes.of_string mcm_policy_id);
               Cabol_uplc.Uplc_ast.B (Bytes.of_string "extra") ]) : Cabol_uplc.Uplc_ast.data))
       ~mint:(mcm_mint ~entries:[]))

let test_mcm_preamble_non_bytestring_payload_fail_closed _ =
  mcm_expect_reject
    ~label:"minting ScriptInfo integer payload"
    mcm_policy_source
    (mcm_ctx_data
       ~redeemer:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.zero,
             [ Cabol_uplc.Uplc_ast.B (Bytes.of_string mcm_asset_name) ]) : Cabol_uplc.Uplc_ast.data))
       ~scriptinfo:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.zero, [ xr_lovelace 5 ]) : Cabol_uplc.Uplc_ast.data))
       ~mint:(mcm_mint ~entries:[]))

let test_mcm_preamble_wrong_tag_fail_closed _ =
  mcm_expect_reject
    ~label:"minting ScriptInfo tag 7"
    mcm_policy_source
    (mcm_ctx_data
       ~redeemer:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.zero,
             [ Cabol_uplc.Uplc_ast.B (Bytes.of_string mcm_asset_name) ]) : Cabol_uplc.Uplc_ast.data))
       ~scriptinfo:
         ((Cabol_uplc.Uplc_ast.Constr
            (Z.of_int 7,
             [ Cabol_uplc.Uplc_ast.B (Bytes.of_string mcm_policy_id) ]) : Cabol_uplc.Uplc_ast.data))
       ~mint:(mcm_mint ~entries:[]))

let test_mcm_spending_program_on_minting_fixture_rejects _ =
  let src = tc_fence_source
      "        VALIDATE TIME-RANGE IS AT OR BEFORE WS-EXPIRY."
  in
  mcm_expect_reject
    ~label:"spending program on minting fixture"
    src
    (mcm_minting_ctx ~asset_name:mcm_asset_name
       ~mint:(mcm_one_asset_mint ~policy:mcm_policy_id
                ~name:mcm_asset_name ~qty:1000)
       ~policy_payload:mcm_policy_id)

(* The preamble's S-02A gate strings for the Minting arm, pinned at
   CPS level (the backend lowers TErrors to bare UPLC error, so the
   CEK cannot carry them). *)
let test_mcm_preamble_s02a_terror_strings _ =
  let cps =
    match Parse.parse_string ~filename:"mc_s02a.cabol" mcm_policy_source with
    | Error err ->
        assert_failure (Printf.sprintf "parse %s" (Parse.format_error err))
    | Ok prog -> (Cir_fixture.lower prog).body
  in
  assert_bool "expected the Minting tag gate TError"
    (vc_contains_terror "S-02A: invalid Minting ScriptInfo tag" cps);
  assert_bool "expected the Minting arity gate TError"
    (vc_contains_terror "S-02A: invalid Minting ScriptInfo arity" cps);
  assert_bool "expected the Minting currency roundtrip gate TError"
    (vc_contains_terror
       "S-02A: invalid Minting currency symbol payload" cps)

(* (b) Located wrong-purpose diagnostics: a bare CURRENT-POLICY-ID
   under each of the other five declared purposes is a compile-time
   located reject naming the owning purpose — never a substitution
   (under SPENDING the policy id does not exist anywhere in the
   ScriptInfo), and never the old mislabeled "[BE-CPS-WF] Free
   variable in CPS (compiler bug)" backend failure. *)
let test_mcm_current_policy_id_wrong_purpose_located _ =
  let purpose_reject_program purpose =
    Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-mc-purpose-reject.
SCRIPT-PURPOSE. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-B PIC X(64).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-mint-asset"
             USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-A.
        ACCEPT.

END CONTRACT test-mc-purpose-reject.
|} purpose
  in
  List.iter
    (fun purpose ->
       vc_expect_located_error
         (Printf.sprintf
            "CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING. (the \
             policy id exists only in Minting ScriptInfo); %s ScriptInfo \
             carries no policy id"
            purpose)
         23 8
         (purpose_reject_program purpose))
    [ "SPENDING"; "CERTIFYING"; "REWARDING"; "VOTING"; "PROPOSING" ]

(* The gate covers the whole preamble-bound identity family: each name
   under a purpose that does not bind it is a located reject naming
   its own owner (the minting wave closes the class, not just the one
   name — the live probe that opened this lane hit every member of it
   through the same funnel). *)
let test_mcm_scriptinfo_family_gate_located _ =
  let move_program ~purpose ~name =
    Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-mc-family-gate.
SCRIPT-PURPOSE. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC X(200).

PROCEDURE DIVISION.
    MAIN.
        MOVE %s TO WS-A.
        ACCEPT.

END CONTRACT test-mc-family-gate.
|} purpose name
  in
  let cases =
    [ ("MINTING", "CURRENT-STAKE-CRED", "REWARDING", "Rewarding",
       "stake credential");
      ("SPENDING", "CURRENT-VOTER", "VOTING", "Voting", "voter");
      ("REWARDING", "CURRENT-CERTIFICATE", "CERTIFYING", "Certifying",
       "governed certificate");
      ("CERTIFYING", "CURRENT-PROPOSAL", "PROPOSING", "Proposing",
       "governance proposal");
      ("MINTING", "CURRENT-SPENDING-UTXO", "SPENDING", "Spending",
       "spent UTXO reference");
      ("VOTING", "CURRENT-POLICY-ID", "MINTING", "Minting", "policy id") ]
  in
  List.iter
    (fun (purpose, name, owner, owner_title, desc) ->
       vc_expect_located_error
         (Printf.sprintf
            "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
             ScriptInfo); %s ScriptInfo carries no %s"
            name owner desc owner_title purpose desc)
         16 8
         (move_program ~purpose ~name))
    cases

(* The gate must not fire for the owning purpose: a MINTING program
   reading CURRENT-POLICY-ID still compiles through the full backend
   (guards against over-gating the surface). *)
let test_mcm_gate_own_purpose_still_compiles _ =
  vc_expect_compiles ~label:"mc-own-purpose-policyid" mcm_policy_source

(* R4MV lane (mint-field views in spending): the per-policy mint
   census probe count-mint-assets-under-policy — value-level
   accept/reject through the full pipeline (parse → CPS → backend)
   evaluated by the reference CEK on concrete V3 SPENDING fixtures.

   txInfo.mint = Map CurrencySymbol (Map TokenName Integer): the probe
   counts the distinct token names the map carries under the queried
   policy (burn entries count; an absent policy reads 0). The queried
   policy rides the REDEEMER — external-policy configuration, never a
   source literal (FAM-2). Combined with count-mint-assets the
   "whole mint == under-policy census" spelling states "nothing else
   minted under any other policy". *)
let r4mv_policy_a = "r4mv-policy-a"
let r4mv_policy_b = "r4mv-policy-b"

let r4mv_two_policy_mint =
  Cabol_uplc.Uplc_ast.Map
    [ ( Cabol_uplc.Uplc_ast.B (Bytes.of_string r4mv_policy_a),
        Cabol_uplc.Uplc_ast.Map
          [ ( Cabol_uplc.Uplc_ast.B (Bytes.of_string "alpha"),
              xr_lovelace 5 );
            ( Cabol_uplc.Uplc_ast.B (Bytes.of_string "beta"),
              xr_lovelace (-2)) ] );
      ( Cabol_uplc.Uplc_ast.B (Bytes.of_string r4mv_policy_b),
        Cabol_uplc.Uplc_ast.Map
          [ ( Cabol_uplc.Uplc_ast.B (Bytes.of_string "gamma"),
              xr_lovelace 1 ) ] ) ]

let r4mv_one_policy_mint =
  Cabol_uplc.Uplc_ast.Map
    [ ( Cabol_uplc.Uplc_ast.B (Bytes.of_string r4mv_policy_a),
        Cabol_uplc.Uplc_ast.Map
          [ ( Cabol_uplc.Uplc_ast.B (Bytes.of_string "alpha"),
              xr_lovelace 5 );
            ( Cabol_uplc.Uplc_ast.B (Bytes.of_string "beta"),
              xr_lovelace (-2)) ] ) ]

let r4mv_burn_only_mint =
  Cabol_uplc.Uplc_ast.Map
    [ ( Cabol_uplc.Uplc_ast.B (Bytes.of_string r4mv_policy_a),
        Cabol_uplc.Uplc_ast.Map
          [ ( Cabol_uplc.Uplc_ast.B (Bytes.of_string "alpha"),
              xr_lovelace (-1)) ] ) ]

(* The spending fixture: ScriptInfo = Constr 1 [TxOutRef; Just datum]
   (the xr_spending_ctx shape), the mint map under test at TxInfo
   field 4, the queried policy in the redeemer. *)
let r4mv_spending_ctx ~policy ~mint =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ mcm_txinfo ~mint;
       Cabol_uplc.Uplc_ast.Constr
         (Z.zero, [ Cabol_uplc.Uplc_ast.B (Bytes.of_string policy) ]);
       Cabol_uplc.Uplc_ast.Constr
         (Z.one,
          [ (* Ledger TxOutRef (Constr 0 [txid bytes; index]): a bare
               integer there is not ledger-buildable and the purpose
               gate rejects it. *)
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.B (Bytes.of_string "txid");
                 xr_lovelace 0 ]);
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.Constr
                   (Z.zero, [ xr_lovelace 0; xr_lovelace 0 ]) ]) ]) ]) : Cabol_uplc.Uplc_ast.data)

(* The census contract: the redeemer names the policy; the artifact
   demands exactly two distinct names under it and that the whole
   mint carry nothing beyond them. *)
let r4mv_census_source ~expected_under ~expect_nothing_else =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. R4MV-MINT-CENSUS.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-UNDER PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-WHOLE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 TARGET-POLICY PIC X(56) USAGE POLICY-ID.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-mint-assets-under-policy"
             USING TARGET-POLICY OF SPEND-REDEEMER
             RETURNING WS-UNDER.
        IF WS-UNDER IS NOT EQUAL TO %d
           REJECT BECAUSE "mint census deviates under the policy"
        END-IF.
        CALL "count-mint-assets" RETURNING WS-WHOLE.
        IF WS-WHOLE IS NOT EQUAL TO %s
           REJECT BECAUSE "nothing else minted under another policy"
        END-IF.
        ACCEPT.

END CONTRACT R4MV-MINT-CENSUS.
|}
    expected_under
    (if expect_nothing_else then "WS-UNDER" else "WS-WHOLE")

let r4mv_expect_accept ~label source sc =
  match mcm_eval source sc with
  | Mcm_accept -> ()
  | Mcm_reject msg | Mcm_unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)
  | Mcm_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

let r4mv_expect_reject ~label source sc =
  match mcm_eval source sc with
  | Mcm_reject _ -> ()
  | Mcm_accept ->
      assert_failure (Printf.sprintf "%s: expected reject, got accept" label)
  | Mcm_unsupported msg ->
      assert_failure (Printf.sprintf "%s: unsupported eval: %s" label msg)
  | Mcm_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* (a) The exact two-name census under the queried policy accepts when
   the whole mint matches (nothing minted elsewhere). *)
let test_r4mv_census_accepts_exact_two_names _ =
  r4mv_expect_accept
    ~label:"per-policy census accepts the exact two-name mint"
    (r4mv_census_source ~expected_under:2 ~expect_nothing_else:true)
    (r4mv_spending_ctx ~policy:r4mv_policy_a ~mint:r4mv_one_policy_mint)

(* (b) A foreign policy entry fails the nothing-else leg even though
   the under-policy census is exact. *)
let test_r4mv_census_rejects_foreign_policy_entry _ =
  r4mv_expect_reject
    ~label:"per-policy census rejects a foreign-policy mint entry"
    (r4mv_census_source ~expected_under:2 ~expect_nothing_else:true)
    (r4mv_spending_ctx ~policy:r4mv_policy_a ~mint:r4mv_two_policy_mint)

(* (c) A deviating under-policy census rejects. *)
let test_r4mv_census_rejects_deviating_count _ =
  r4mv_expect_reject
    ~label:"per-policy census rejects a deviating name count"
    (r4mv_census_source ~expected_under:1 ~expect_nothing_else:false)
    (r4mv_spending_ctx ~policy:r4mv_policy_a ~mint:r4mv_one_policy_mint)

(* (d) An absent policy reads 0: the zero-census claim accepts, a
   nonzero claim over the same ledger rejects. *)
let test_r4mv_census_absent_policy_reads_zero _ =
  r4mv_expect_accept
    ~label:"per-policy census reads 0 for an absent policy"
    (r4mv_census_source ~expected_under:0 ~expect_nothing_else:false)
    (r4mv_spending_ctx ~policy:"no-such-policy" ~mint:r4mv_one_policy_mint);
  r4mv_expect_reject
    ~label:"per-policy census rejects a nonzero claim on an absent policy"
    (r4mv_census_source ~expected_under:1 ~expect_nothing_else:false)
    (r4mv_spending_ctx ~policy:"no-such-policy" ~mint:r4mv_one_policy_mint)

(* (e) A burn entry counts: the empty-mint / burn-only ledger shapes
   the census serves (CU-016/CU-092 burn legs). *)
let test_r4mv_census_counts_burn_entries _ =
  r4mv_expect_accept
    ~label:"per-policy census counts a burn-only mint entry"
    (r4mv_census_source ~expected_under:1 ~expect_nothing_else:true)
    (r4mv_spending_ctx ~policy:r4mv_policy_a ~mint:r4mv_burn_only_mint)

(* (f) Located usage refusals: the census probe is per-form gated —
   missing USING and extra USING both refuse with the usage message at
   the CALL sentence. *)
let r4mv_malformed_call call_sentence =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-r4mv-malformed.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT test-r4mv-malformed.
|} call_sentence

let test_r4mv_census_usage_refusals_located _ =
  vc_expect_located_error
    "count-mint-assets-under-policy requires (policy) and a RETURNING \
     variable"
    17 8
    (r4mv_malformed_call
       "        CALL \"count-mint-assets-under-policy\" RETURNING WS-B.");
  vc_expect_located_error
    "count-mint-assets-under-policy requires (policy) and a RETURNING \
     variable"
    17 8
    (r4mv_malformed_call
       "        CALL \"count-mint-assets-under-policy\" USING WS-A WS-B \
            RETURNING WS-B.")

(* CO lane (CBL-33 boundary (a)): IS [NOT] OMITTED value-level
   semantics — the full pipeline (parse → CPS → backend) evaluated by
   the reference CEK on concrete V3 fixtures.

   Contract shape = the locked fixture's spending LINKAGE:
   VESTING-DATUM is the S-02A purpose payload (the top-level optional;
   Plutus Maybe — Just = Constr 0 [payload], Nothing = Constr 1 []),
   and CLAIM-WINDOW is a second optional nested INSIDE the payload —
   the shape whose presence probe is fully evaluated at runtime. *)

(* The CO-OMIT-CEK contract template; [datum_tag] is the declared tag
   of the optional payload root (the R2 fix tests pin that the
   omission answer does not depend on it). *)
let co_omitted_contract_source_with_tag ~datum_tag ~guard_stmt =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CO-OMIT-CEK.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
   02 TX-INFO USAGE DATA TAG 0.
      03 FILLER USAGE DATA.
   02 REDEEMER USAGE DATA.
   02 SPENDING-INFO USAGE DATA TAG SPENDING.
      03 SPENDING-REF USAGE DATA TAG 0.
         04 TX-ID PIC X(32) USAGE BYTE-STRING.
         04 TX-INDEX USAGE INTEGER.
      03 VESTING-DATUM USAGE DATA TAG %d OPTIONAL.
         04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
         04 CLAIM-WINDOW USAGE DATA TAG 0 OPTIONAL.

PROCEDURE DIVISION USING SCRIPT-CONTEXT.
    CLAIM.
%s
END CONTRACT CO-OMIT-CEK.
|}
    datum_tag guard_stmt

let co_omitted_contract_source ~guard_stmt =
  co_omitted_contract_source_with_tag ~datum_tag:0 ~guard_stmt

let co_just d = (Cabol_uplc.Uplc_ast.Constr (Z.zero, [ d ]) : Cabol_uplc.Uplc_ast.data)

let co_nothing = (Cabol_uplc.Uplc_ast.Constr (Z.one, []) : Cabol_uplc.Uplc_ast.data)

(* VestingDatum = Constr 0 [B beneficiary; CLAIM-WINDOW]. *)
let co_vesting_datum ~window =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ Cabol_uplc.Uplc_ast.B (Bytes.make 28 '\000'); window ]) : Cabol_uplc.Uplc_ast.data)

(* CLAIM-WINDOW payload = Constr 0 [I start] under its own Maybe. *)
let co_window ~start =
  co_just ((Cabol_uplc.Uplc_ast.Constr (Z.zero, [ xr_lovelace start ]) : Cabol_uplc.Uplc_ast.data))

(* Spending ScriptInfo = Constr 1 [TxOutRef, Maybe Datum]. *)
let co_spending_scriptinfo ~maybe_datum =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.one,
     [ Cabol_uplc.Uplc_ast.Constr
         (Z.zero, [ Cabol_uplc.Uplc_ast.B Bytes.empty; xr_lovelace 0 ]);
       maybe_datum ]) : Cabol_uplc.Uplc_ast.data)

let co_ctx ~maybe_datum =
  xr_ctx_data ~redeemer:(xr_lovelace 0)
    ~wdrl:(Cabol_uplc.Uplc_ast.Map [])
    ~scriptinfo:(co_spending_scriptinfo ~maybe_datum)

(* The nested optional's presence probe on concrete payloads: both
   spellings on both datum shapes — the four truth-table cells. *)
let test_co_omitted_nested_window_presence_semantics _ =
  let not_omitted =
    co_omitted_contract_source
      ~guard_stmt:
        {|

        IF CLAIM-WINDOW IS NOT OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "CLAIM WINDOW OMITTED"
        END-IF.
|}
  in
  xr_expect_accept ~label:"nested window present, IS NOT OMITTED"
    not_omitted
    (co_ctx
       ~maybe_datum:(co_just (co_vesting_datum ~window:(co_window ~start:1000))));
  xr_expect_reject ~label:"nested window absent, IS NOT OMITTED" not_omitted
    (co_ctx ~maybe_datum:(co_just (co_vesting_datum ~window:co_nothing)))

let test_co_omitted_nested_window_inverted_semantics _ =
  let omitted =
    co_omitted_contract_source
      ~guard_stmt:
        {|

        IF CLAIM-WINDOW IS OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "CLAIM WINDOW PRESENT"
        END-IF.
|}
  in
  xr_expect_accept ~label:"nested window absent, IS OMITTED" omitted
    (co_ctx ~maybe_datum:(co_just (co_vesting_datum ~window:co_nothing)));
  xr_expect_reject ~label:"nested window present, IS OMITTED" omitted
    (co_ctx
       ~maybe_datum:(co_just (co_vesting_datum ~window:(co_window ~start:1000))))

(* The LOCK spelling itself: the top-level optional payload. Just → the
   body runs and the probe answers on the payload tag (present);
   Nothing → the S-02A preamble fails the script before the body, so
   the omission gate is fail-closed end to end, never silently true. *)
let test_co_lock_form_omission_gate_semantics _ =
  let lock_spelling =
    co_omitted_contract_source
      ~guard_stmt:
        {|

        IF VESTING-DATUM IS NOT OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "SPENDING DATUM IS REQUIRED"
        END-IF.
|}
  in
  xr_expect_accept ~label:"vesting datum Just, IS NOT OMITTED" lock_spelling
    (co_ctx
       ~maybe_datum:(co_just (co_vesting_datum ~window:co_nothing)));
  xr_expect_reject ~label:"vesting datum Nothing fails closed" lock_spelling
    (co_ctx ~maybe_datum:co_nothing)

(* R2 fix evidence (review finding 1, case 1/1b): the payload root is
   preamble-enforced present, so the omission answer must not depend
   on the payload's own Constr tag. The S-02A preamble consumes the
   Maybe wrapper and binds the UNWRAPPED payload, so the round-1 tag
   probe actually read the payload's own tag: a TAG 1 payload
   (present) answered "omitted". The fixed lowering answers the
   constant NOT-omitted — both spellings agree with presence whatever
   tag the payload carries. *)
let co_root_tag1_payload =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.one,
     [ Cabol_uplc.Uplc_ast.B (Bytes.make 28 '\000'); co_window ~start:1000 ]) : Cabol_uplc.Uplc_ast.data)

let test_co_root_payload_tag_independent_semantics _ =
  let not_omitted =
    co_omitted_contract_source_with_tag ~datum_tag:1
      ~guard_stmt:
        {|

        IF VESTING-DATUM IS NOT OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "SPENDING DATUM IS REQUIRED"
        END-IF.
|}
  in
  let omitted =
    co_omitted_contract_source_with_tag ~datum_tag:1
      ~guard_stmt:
        {|

        IF VESTING-DATUM IS OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "SPENDING DATUM PRESENT"
        END-IF.
|}
  in
  let omitted_tag0 =
    co_omitted_contract_source
      ~guard_stmt:
        {|

        IF VESTING-DATUM IS OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "SPENDING DATUM PRESENT"
        END-IF.
|}
  in
  (* A present payload whose own tag is 1 (not the Maybe-Just 0):
     previously the ELSE branch ran on this present datum. *)
  xr_expect_accept ~label:"TAG 1 payload present, IS NOT OMITTED"
    not_omitted (co_ctx ~maybe_datum:(co_just co_root_tag1_payload));
  xr_expect_reject ~label:"TAG 1 payload present, IS OMITTED" omitted
    (co_ctx ~maybe_datum:(co_just co_root_tag1_payload));
  (* The canonical TAG 0 payload answers the inverted spelling the
     same way: present means not omitted. *)
  xr_expect_reject ~label:"TAG 0 payload present, IS OMITTED" omitted_tag0
    (co_ctx
       ~maybe_datum:(co_just (co_vesting_datum ~window:co_nothing)))

(* R2 fix evidence (review finding 1, cases 2-3): the REDEEMER root is
   an always-present script argument whose shape no preamble pins to
   the Maybe convention, so an omission test on it refuses at COMPILE
   time and the evaluator never runs — a Maybe-shaped Constr-1
   redeemer previously read as "omitted" and an integer redeemer
   errored in unConstrData at runtime. The refusal is
   shape-independent: both runtime shapes fail the same located
   compile check. *)
let test_co_root_redeemer_refuses_before_runtime _ =
  let contains needle msg =
    try
      ignore (Str.search_forward (Str.regexp_string needle) msg 0);
      true
    with Not_found -> false
  in
  let redeemer_probe =
    co_omitted_contract_source
      ~guard_stmt:
        {|

        IF REDEEMER IS NOT OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "REDEEMER REQUIRED"
        END-IF.
|}
  in
  let expect_compile_refusal ~label redeemer =
    let sc =
      xr_ctx_data ~redeemer ~wdrl:(Cabol_uplc.Uplc_ast.Map [])
        ~scriptinfo:(co_spending_scriptinfo
                       ~maybe_datum:(co_just
                                       (co_vesting_datum ~window:co_nothing)))
    in
    match xr_eval redeemer_probe sc with
    | Xr_compile_failed msg ->
        assert_bool
          (Printf.sprintf "%s: refusal names the redeemer root (got: %s)"
             label msg)
          (contains "always present" msg && contains "redeemer argument" msg)
    | Xr_accept ->
        assert_failure (label ^ ": expected compile refusal, got accept")
    | Xr_reject msg | Xr_unsupported msg ->
        assert_failure
          (label ^ ": refusal must fire at compile, got runtime: " ^ msg)
  in
  (* Maybe-shaped redeemer (Constr 1 [I 7]) — review case 2. *)
  expect_compile_refusal ~label:"Constr-1 redeemer"
    ((Cabol_uplc.Uplc_ast.Constr (Z.one, [ xr_lovelace 7 ]) : Cabol_uplc.Uplc_ast.data));
  (* Plain integer redeemer (I 5) — review case 3. *)
  expect_compile_refusal ~label:"integer redeemer" (xr_lovelace 5)

(* The lowering ships its sourcemap: the LOCK-spelling contract built
   with the source-map flag emits a populated source_map_v3 alongside
   the UPLC (the probe terms inherit the statement/condition TLocated
   spans, so the map needs no special casing for the new form). *)
let test_co_lock_form_emits_source_map _ =
  let source =
    co_omitted_contract_source
      ~guard_stmt:
        {|

        IF VESTING-DATUM IS NOT OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "SPENDING DATUM IS REQUIRED"
        END-IF.
|}
  in
  match Parse.parse_string ~filename:"co_omit_map.cabol" source with
  | Error err -> assert_failure (Printf.sprintf "parse: %s" (Parse.format_error err))
  | Ok program ->
      let cps, _synthetic = Cir_fixture.lower_with_locations program in
      let field_info = Field_analysis.analyze_program program cps in
      let input : Cabol_backend.Backend_input.t =
        { program = cps;
          source_files =
            [ { path = "co_omit_map.cabol"; content = Some source } ];
          field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None }
      in
      let config =
        { (Cabol_backend.Backend_config.default ()) with
          Cabol_backend.Backend_config.emit_source_map = true }
      in
      match (Cabol_backend.Compile.compile_from_cps config input).artifacts with
      | None -> assert_failure "compile produced no artifacts"
      | Some arts -> (
          match arts.source_map_v3 with
          | Some json when String.length json > 2 -> ()
          | Some _ -> assert_failure "emitted an empty source map"
          | None ->
              assert_failure "emit_source_map produced no source_map_v3")

(* ------------------------------------------------------------------ *)
(* XC lane (R3 wave 2): the CERTIFYING / VOTING / PROPOSING purpose    *)
(* boundaries, value-level.                                            *)
(*                                                                     *)
(* The boundary carrier at the XC base: the V3 preamble's              *)
(* with_scriptinfo arms bind CURRENT-CERTIFICATE / CURRENT-CERT-INDEX, *)
(* CURRENT-VOTER, CURRENT-PROPOSAL / CURRENT-PROPOSAL-INDEX only after *)
(* the fail-closed S-02A tag / exact-arity / integer-roundtrip gates   *)
(* (transform.ml with_scriptinfo); the bare names are per-purpose      *)
(* compile-gated in the identifier funnel (the R3 minting wave's       *)
(* require_scriptinfo_name_purpose); the value legs walk the bound     *)
(* Data with the generic data-constr-tag / data-constr-field-{int,     *)
(* bytes,data} family (lift_operand_to_data passes the preamble-bound  *)
(* Data names through unwrapped) and compose with the I-C forms.       *)
(*                                                                     *)
(* These tests prove the policy legs on concrete V3 fixtures through   *)
(* the full pipeline (parse → CPS → backend → reference CEK): accept   *)
(* on the sanctioned shape, a distinct reject leg per policy case,     *)
(* wrong-purpose runtime rejects at the S-02A tag gates, malformed     *)
(* ScriptInfo rejects, the exact S-02A TError strings at CPS level,    *)
(* and the per-purpose located compile diagnostics for the five        *)
(* cert/vote/prop identity names under wrong purposes.                 *)
(*                                                                     *)
(* Wire shapes (only what is load-bearing for the fixtures):           *)
(*   CertifyingScript = Constr 3 [I idx; TxCert]; TxCert register =    *)
(*   Constr 0 [Credential], deregister = Constr 1 [Credential] (the    *)
(*   repo-pinned genTxCert indices 0/1; tags ≥ 2 not load-bearing      *)
(*   here). Voter: CommitteeVoter = Constr 0 [Credential], DRepVoter   *)
(*   = Constr 1 [DRep], DRep always-abstain = Constr 1 [].             *)
(*   ProposalProcedure = Constr 0 [I deposit; Credential; GovAction];  *)
(*   only the action's tag index is pinned (2 = the treasury-          *)
(*   withdrawals arm in the V3 enumeration).                           *)
(* ------------------------------------------------------------------ *)

let xc_txinfo = xr_txinfo ~wdrl:(Cabol_uplc.Uplc_ast.Map [])

let xc_ctx_data ~redeemer ~scriptinfo =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero, [ xc_txinfo; redeemer; scriptinfo ]) : Cabol_uplc.Uplc_ast.data)

let xc_certifying_si ~idx ~cert =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.of_int 3, [ xr_lovelace idx; cert ]) : Cabol_uplc.Uplc_ast.data)

let xc_voting_si voter =
  (Cabol_uplc.Uplc_ast.Constr (Z.of_int 4, [ voter ]) : Cabol_uplc.Uplc_ast.data)

let xc_proposing_si ~idx ~proc =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.of_int 5, [ xr_lovelace idx; proc ]) : Cabol_uplc.Uplc_ast.data)

let xc_cert_register cred =
  (Cabol_uplc.Uplc_ast.Constr (Z.zero, [ cred ]) : Cabol_uplc.Uplc_ast.data)
let xc_cert_deregister cred =
  (Cabol_uplc.Uplc_ast.Constr (Z.one, [ cred ]) : Cabol_uplc.Uplc_ast.data)
let xc_committee_voter cred =
  (Cabol_uplc.Uplc_ast.Constr (Z.zero, [ cred ]) : Cabol_uplc.Uplc_ast.data)
let xc_drep_voter drep =
  (Cabol_uplc.Uplc_ast.Constr (Z.one, [ drep ]) : Cabol_uplc.Uplc_ast.data)
let xc_drep_always_abstain = (Cabol_uplc.Uplc_ast.Constr (Z.one, []) : Cabol_uplc.Uplc_ast.data)
let xc_proposal ~deposit ~action =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ xr_lovelace deposit; xr_pubkey_cred "proposer-return-addr"; action ]) : Cabol_uplc.Uplc_ast.data)
let xc_action_treasury =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.of_int 2, [ Cabol_uplc.Uplc_ast.Map [] ]) : Cabol_uplc.Uplc_ast.data)
let xc_action_no_confidence =
  (Cabol_uplc.Uplc_ast.Constr (Z.of_int 3, []) : Cabol_uplc.Uplc_ast.data)
let xc_redeemer1 d =
  (Cabol_uplc.Uplc_ast.Constr (Z.zero, [ d ]) : Cabol_uplc.Uplc_ast.data)
let xc_redeemer0 = (Cabol_uplc.Uplc_ast.Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data)

(* The certifying policy: the certificate index must be the sanctioned
   position (CURRENT-CERT-INDEX read bare), the certificate must be a
   registration (Constr tag 0 via data-constr-tag), and its field-0
   Credential must equal the redeemer-declared credential (the I-C
   composition — the declared side rides the redeemer, FAM-2). *)
let xc_cert_policy_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XC-CERT-POLICY.
SCRIPT-PURPOSE. CERTIFYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-CERT-INDEX PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-CERT-TAG PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-CERT-CRED PIC X(200).
77 WS-IS-EXPECTED PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 CERT-TRANSACTION.
   10 FILLER PIC X(1).
05 CERT-REDEEMER.
   10 EXPECTED-CRED USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        MOVE CURRENT-CERT-INDEX TO WS-CERT-INDEX.
        IF WS-CERT-INDEX IS NOT EQUAL TO 0
           REJECT BECAUSE "certificate is not at the sanctioned index"
        END-IF.
        CALL "data-constr-tag"
             USING CURRENT-CERTIFICATE
             RETURNING WS-CERT-TAG.
        IF WS-CERT-TAG IS NOT EQUAL TO 0
           REJECT BECAUSE "only stake registrations are sanctioned"
        END-IF.
        CALL "data-constr-field-data"
             USING CURRENT-CERTIFICATE 0
             RETURNING WS-CERT-CRED.
        CALL "script-credential-equals"
             USING EXPECTED-CRED OF CERT-REDEEMER WS-CERT-CRED
             RETURNING WS-IS-EXPECTED.
        IF WS-IS-EXPECTED IS NOT EQUAL TO 1
           REJECT BECAUSE "certificate key is not the declared credential"
        END-IF.
        ACCEPT.

END CONTRACT XC-CERT-POLICY.
|}

(* The voting policy: the voter must be a committee voter (tag 0) and
   its field-0 Credential must equal the redeemer-declared committee
   member. *)
let xc_vote_policy_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XC-VOTE-POLICY.
SCRIPT-PURPOSE. VOTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-VOTER-TAG PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-VOTER-CRED PIC X(200).
77 WS-IS-EXPECTED PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 VOTE-TRANSACTION.
   10 FILLER PIC X(1).
05 VOTE-REDEEMER.
   10 EXPECTED-CRED USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "data-constr-tag"
             USING CURRENT-VOTER
             RETURNING WS-VOTER-TAG.
        IF WS-VOTER-TAG IS NOT EQUAL TO 0
           REJECT BECAUSE "only committee voters are sanctioned"
        END-IF.
        CALL "data-constr-field-data"
             USING CURRENT-VOTER 0
             RETURNING WS-VOTER-CRED.
        CALL "script-credential-equals"
             USING EXPECTED-CRED OF VOTE-REDEEMER WS-VOTER-CRED
             RETURNING WS-IS-EXPECTED.
        IF WS-IS-EXPECTED IS NOT EQUAL TO 1
           REJECT BECAUSE "voter is not the declared committee member"
        END-IF.
        ACCEPT.

END CONTRACT XC-VOTE-POLICY.
|}

(* The proposing policy: the proposal must sit at the sanctioned index
   (CURRENT-PROPOSAL-INDEX read bare), carry a deposit at or above the
   floor (field 0 via data-constr-field-int), and propose the
   sanctioned governance action kind (field 2, tag-checked). *)
let xc_prop_policy_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XC-PROP-POLICY.
SCRIPT-PURPOSE. PROPOSING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-PROP-INDEX PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-DEPOSIT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-ACTION-TAG PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-ACTION PIC X(200).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 PROP-TRANSACTION.
   10 FILLER PIC X(1).
05 PROP-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE CURRENT-PROPOSAL-INDEX TO WS-PROP-INDEX.
        IF WS-PROP-INDEX IS NOT EQUAL TO 0
           REJECT BECAUSE "proposal is not at the sanctioned index"
        END-IF.
        CALL "data-constr-field-int"
             USING CURRENT-PROPOSAL 0
             RETURNING WS-DEPOSIT.
        IF WS-DEPOSIT IS LESS THAN 1000000
           REJECT BECAUSE "deposit below the policy floor"
        END-IF.
        CALL "data-constr-field-data"
             USING CURRENT-PROPOSAL 2
             RETURNING WS-ACTION.
        CALL "data-constr-tag"
             USING WS-ACTION
             RETURNING WS-ACTION-TAG.
        IF WS-ACTION-TAG IS NOT EQUAL TO 2
           REJECT BECAUSE "only treasury withdrawals are sanctioned"
        END-IF.
        ACCEPT.

END CONTRACT XC-PROP-POLICY.
|}

(* (a) Certifying boundary on concrete fixtures: the sanctioned
   registration at index 0 with the declared credential accepts; a
   wrong index, a deregistration (tag 1), and a foreign key each
   reject on their own policy leg. *)
let test_xc_cert_policy_accepts_sanctioned_registration _ =
  xr_expect_accept
    ~label:"cert policy accepts the sanctioned registration"
    xc_cert_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "certkeyhash"))
       ~scriptinfo:(xc_certifying_si ~idx:0
                      ~cert:(xc_cert_register
                               (xr_pubkey_cred "certkeyhash"))))

let test_xc_cert_policy_rejects_wrong_index _ =
  xr_expect_reject
    ~label:"cert policy rejects a foreign certificate index"
    xc_cert_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "certkeyhash"))
       ~scriptinfo:(xc_certifying_si ~idx:4
                      ~cert:(xc_cert_register
                               (xr_pubkey_cred "certkeyhash"))))

let test_xc_cert_policy_rejects_deregistration _ =
  (* Same index, same credential — only the certificate kind (tag 1
     deregistration vs tag 0 registration) differs, so only the kind
     leg can reject. *)
  xr_expect_reject
    ~label:"cert policy rejects a deregistration certificate"
    xc_cert_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "certkeyhash"))
       ~scriptinfo:(xc_certifying_si ~idx:0
                      ~cert:(xc_cert_deregister
                               (xr_pubkey_cred "certkeyhash"))))

let test_xc_cert_policy_rejects_foreign_key _ =
  (* Registration, right index — only the field-0 credential differs
     from the redeemer-declared one. *)
  xr_expect_reject
    ~label:"cert policy rejects another certificate key"
    xc_cert_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "certkeyhash"))
       ~scriptinfo:(xc_certifying_si ~idx:0
                      ~cert:(xc_cert_register
                               (xr_pubkey_cred "otherkeyhash"))))

(* (b) Voting boundary on concrete fixtures: the committee voter whose
   credential matches the declared member accepts; a DRep voter (role
   tag 1) and a foreign committee member reject on their own legs. *)
let test_xc_vote_policy_accepts_declared_committee_member _ =
  xr_expect_accept
    ~label:"vote policy accepts the declared committee member"
    xc_vote_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "voterkeyhash"))
       ~scriptinfo:(xc_voting_si
                      (xc_committee_voter
                         (xr_pubkey_cred "voterkeyhash"))))

let test_xc_vote_policy_rejects_drep_voter _ =
  (* A DRep voter (always-abstain DRep payload) — the role-tag leg
     rejects before the credential leg can run. *)
  xr_expect_reject
    ~label:"vote policy rejects a DRep voter"
    xc_vote_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "voterkeyhash"))
       ~scriptinfo:(xc_voting_si
                      (xc_drep_voter xc_drep_always_abstain)))

let test_xc_vote_policy_rejects_other_committee_member _ =
  xr_expect_reject
    ~label:"vote policy rejects a foreign committee member"
    xc_vote_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "voterkeyhash"))
       ~scriptinfo:(xc_voting_si
                      (xc_committee_voter
                         (xr_pubkey_cred "otherkeyhash"))))

(* (c) Proposing boundary on concrete fixtures: the sanctioned
   treasury-withdrawals proposal at index 0 with a floor-satisfying
   deposit accepts; a below-floor deposit, a different action kind,
   and a foreign proposal index each reject on their own legs. *)
let test_xc_prop_policy_accepts_sanctioned_proposal _ =
  xr_expect_accept
    ~label:"prop policy accepts the sanctioned proposal"
    xc_prop_policy_source
    (xc_ctx_data ~redeemer:xc_redeemer0
       ~scriptinfo:(xc_proposing_si ~idx:0
                      ~proc:(xc_proposal ~deposit:2_000_000
                               ~action:xc_action_treasury)))

let test_xc_prop_policy_rejects_below_floor_deposit _ =
  xr_expect_reject
    ~label:"prop policy rejects a below-floor deposit"
    xc_prop_policy_source
    (xc_ctx_data ~redeemer:xc_redeemer0
       ~scriptinfo:(xc_proposing_si ~idx:0
                      ~proc:(xc_proposal ~deposit:999_999
                               ~action:xc_action_treasury)))

let test_xc_prop_policy_rejects_wrong_action _ =
  (* Right index, floor-satisfying deposit — only the action tag
     (NoConfidence instead of the sanctioned kind) differs. *)
  xr_expect_reject
    ~label:"prop policy rejects an unsanctioned action kind"
    xc_prop_policy_source
    (xc_ctx_data ~redeemer:xc_redeemer0
       ~scriptinfo:(xc_proposing_si ~idx:0
                      ~proc:(xc_proposal ~deposit:2_000_000
                               ~action:xc_action_no_confidence)))

let test_xc_prop_policy_rejects_wrong_index _ =
  xr_expect_reject
    ~label:"prop policy rejects a foreign proposal index"
    xc_prop_policy_source
    (xc_ctx_data ~redeemer:xc_redeemer0
       ~scriptinfo:(xc_proposing_si ~idx:4
                      ~proc:(xc_proposal ~deposit:2_000_000
                               ~action:xc_action_treasury)))

(* (d) Wrong-purpose runtime law: each policy program run against a
    sibling purpose's ScriptInfo fails closed at the preamble's S-02A
    tag gate before any policy leg runs (the CEK sees the lowered
    error — the reason string is pinned at CPS level below, the
    I-C/T-C convention). *)
let test_xc_cert_program_on_spending_fixture_rejects _ =
  xr_expect_reject
    ~label:"certifying program on spending fixture"
    xc_cert_policy_source xr_spending_ctx

let test_xc_vote_program_on_certifying_fixture_rejects _ =
  xr_expect_reject
    ~label:"voting program on certifying fixture"
    xc_vote_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "voterkeyhash"))
       ~scriptinfo:(xc_certifying_si ~idx:0
                      ~cert:(xc_cert_register
                               (xr_pubkey_cred "certkeyhash"))))

let test_xc_prop_program_on_voting_fixture_rejects _ =
  xr_expect_reject
    ~label:"proposing program on voting fixture"
    xc_prop_policy_source
    (xc_ctx_data ~redeemer:xc_redeemer0
       ~scriptinfo:(xc_voting_si
                      (xc_committee_voter
                         (xr_pubkey_cred "voterkeyhash"))))

(* (e) Malformed ScriptInfo fail-closed (one shape per purpose here;
   the full short/long/wrong-tag/wrong-primitive matrix for all six
   purposes lives in test_v3_preamble.ml). *)
let test_xc_cert_si_short_fields_reject _ =
  xr_expect_reject
    ~label:"certifying ScriptInfo arity 1"
    xc_cert_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "certkeyhash"))
       ~scriptinfo:((Cabol_uplc.Uplc_ast.Constr
                      (Z.of_int 3, [ xr_lovelace 0 ]) : Cabol_uplc.Uplc_ast.data)))

let test_xc_cert_si_non_integer_index_reject _ =
  xr_expect_reject
    ~label:"certifying ScriptInfo bytestring index"
    xc_cert_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "certkeyhash"))
       ~scriptinfo:((Cabol_uplc.Uplc_ast.Constr
                      (Z.of_int 3,
                       [ Cabol_uplc.Uplc_ast.B
                           (Bytes.of_string "not-an-index");
                         xc_cert_register
                           (xr_pubkey_cred "certkeyhash") ]) : Cabol_uplc.Uplc_ast.data)))

let test_xc_vote_si_empty_fields_reject _ =
  xr_expect_reject
    ~label:"voting ScriptInfo arity 0"
    xc_vote_policy_source
    (xc_ctx_data
       ~redeemer:(xc_redeemer1 (xr_pubkey_cred "voterkeyhash"))
       ~scriptinfo:((Cabol_uplc.Uplc_ast.Constr (Z.of_int 4, []) : Cabol_uplc.Uplc_ast.data)))

let test_xc_prop_si_long_fields_reject _ =
  xr_expect_reject
    ~label:"proposing ScriptInfo arity 3"
    xc_prop_policy_source
    (xc_ctx_data ~redeemer:xc_redeemer0
       ~scriptinfo:((Cabol_uplc.Uplc_ast.Constr
                      (Z.of_int 5,
                       [ xr_lovelace 0;
                         xc_proposal ~deposit:2_000_000
                           ~action:xc_action_treasury;
                         Cabol_uplc.Uplc_ast.Constr (Z.zero, []) ]) : Cabol_uplc.Uplc_ast.data)))

let test_xc_prop_si_non_integer_index_reject _ =
  xr_expect_reject
    ~label:"proposing ScriptInfo bytestring index"
    xc_prop_policy_source
    (xc_ctx_data ~redeemer:xc_redeemer0
       ~scriptinfo:((Cabol_uplc.Uplc_ast.Constr
                      (Z.of_int 5,
                       [ Cabol_uplc.Uplc_ast.B
                           (Bytes.of_string "not-an-index");
                         xc_proposal ~deposit:2_000_000
                           ~action:xc_action_treasury ]) : Cabol_uplc.Uplc_ast.data)))

(* (f) The S-02A gate strings for the three arms, pinned at CPS level
   (the backend lowers TErrors to bare UPLC error, so the CEK cannot
   carry them — the MC lane's convention). *)
let xc_s02a_terror_strings source =
  match Parse.parse_string ~filename:"xc_s02a.cabol" source with
  | Error err ->
      assert_failure (Printf.sprintf "parse %s" (Parse.format_error err))
  | Ok prog -> (Cir_fixture.lower prog).body

let test_xc_preamble_s02a_terror_strings _ =
  let cert_cps = xc_s02a_terror_strings xc_cert_policy_source in
  assert_bool "expected the Certifying tag gate TError"
    (vc_contains_terror "S-02A: invalid Certifying ScriptInfo tag"
       cert_cps);
  assert_bool "expected the Certifying arity gate TError"
    (vc_contains_terror "S-02A: invalid Certifying ScriptInfo arity"
       cert_cps);
  assert_bool "expected the Certifying index roundtrip gate TError"
    (vc_contains_terror
       "S-02A: invalid Certifying certificate index payload" cert_cps);
  let vote_cps = xc_s02a_terror_strings xc_vote_policy_source in
  assert_bool "expected the Voting tag gate TError"
    (vc_contains_terror "S-02A: invalid Voting ScriptInfo tag" vote_cps);
  assert_bool "expected the Voting arity gate TError"
    (vc_contains_terror "S-02A: invalid Voting ScriptInfo arity"
       vote_cps);
  let prop_cps = xc_s02a_terror_strings xc_prop_policy_source in
  assert_bool "expected the Proposing tag gate TError"
    (vc_contains_terror "S-02A: invalid Proposing ScriptInfo tag"
       prop_cps);
  assert_bool "expected the Proposing arity gate TError"
    (vc_contains_terror "S-02A: invalid Proposing ScriptInfo arity"
       prop_cps);
  assert_bool "expected the Proposing index roundtrip gate TError"
    (vc_contains_terror
       "S-02A: invalid Proposing proposal index payload" prop_cps)

(* (g) Per-purpose located compile diagnostics: each of the five
   cert/vote/prop identity names under a declared purpose that does
   not bind it is a located reject at the referencing statement,
   naming the owning purpose — never a substitution, never the old
   mislabeled "[BE-CPS-WF] Free variable" backend failure. The MOVE
   result is never read, so this also pins the dead-code leg (the
   spelling is the violation; liveness is irrelevant). *)
let xc_wrong_purpose_program ~purpose ~name =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-xc-family-gate.
SCRIPT-PURPOSE. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC X(200).

PROCEDURE DIVISION.
    MAIN.
        MOVE %s TO WS-A.
        ACCEPT.

END CONTRACT test-xc-family-gate.
|} purpose name

let test_xc_cert_names_wrong_purpose_located _ =
  List.iter
    (fun purpose ->
       List.iter
         (fun (name, desc) ->
            vc_expect_located_error
              (Printf.sprintf
                 "%s requires SCRIPT-PURPOSE. CERTIFYING. (the %s exists \
                  only in Certifying ScriptInfo); %s ScriptInfo carries \
                  no %s"
                 name desc purpose desc)
              16 8
              (xc_wrong_purpose_program ~purpose ~name))
         [ ("CURRENT-CERTIFICATE", "governed certificate");
           ("CURRENT-CERT-INDEX", "certificate index") ])
    [ "SPENDING"; "MINTING"; "REWARDING"; "VOTING"; "PROPOSING" ]

let test_xc_voter_name_wrong_purpose_located _ =
  List.iter
    (fun purpose ->
       vc_expect_located_error
         (Printf.sprintf
            "CURRENT-VOTER requires SCRIPT-PURPOSE. VOTING. (the voter \
             exists only in Voting ScriptInfo); %s ScriptInfo carries \
             no voter"
            purpose)
         16 8
         (xc_wrong_purpose_program
            ~purpose ~name:"CURRENT-VOTER"))
    [ "SPENDING"; "MINTING"; "REWARDING"; "CERTIFYING"; "PROPOSING" ]

let test_xc_proposal_names_wrong_purpose_located _ =
  List.iter
    (fun purpose ->
       List.iter
         (fun (name, desc) ->
            vc_expect_located_error
              (Printf.sprintf
                 "%s requires SCRIPT-PURPOSE. PROPOSING. (the %s exists \
                  only in Proposing ScriptInfo); %s ScriptInfo carries \
                  no %s"
                 name desc purpose desc)
              16 8
              (xc_wrong_purpose_program ~purpose ~name))
         [ ("CURRENT-PROPOSAL", "governance proposal");
           ("CURRENT-PROPOSAL-INDEX", "proposal index") ])
    [ "SPENDING"; "MINTING"; "REWARDING"; "VOTING"; "CERTIFYING" ]

(* (h) Over-gate guard: the gate must not fire for the owning purpose
   — each policy program compiles through the full backend (their CEK
   accepts above are the stronger end-to-end form of the same guard). *)
let test_xc_own_purpose_policies_still_compile _ =
  vc_expect_compiles ~label:"xc-cert-policy" xc_cert_policy_source;
  vc_expect_compiles ~label:"xc-vote-policy" xc_vote_policy_source;
  vc_expect_compiles ~label:"xc-prop-policy" xc_prop_policy_source


(* ------------------------------------------------------------------ *)
(*  R4-P1/cabol — SCRIPT-PARAMETERS SECTION (CBL-41, lane R4P1C).      *)
(*                                                                     *)
(*  The sanctioned parameter spelling: the first DATA DIVISION section  *)
(*  declares LEADING binders; values come ONLY from the deployment      *)
(*  sidecar at compile time (SUB-PARAM-1). The compile path below is    *)
(*  the CLI's own path: parse → CPS → Apply_params.parse_and_bind       *)
(*  against the program's declaration → Compile.compile_from_cps with   *)
(*  Backend_config.script_params. Applied-instance semantics are        *)
(*  proven through the reference evaluator on concrete spending V3      *)
(*  fixtures — the sidecar VALUE changes the verdict.                   *)
(* ------------------------------------------------------------------ *)

module Sp_apply = Cabol_backend.Apply_params

(* The fee-lock policy: the applied FEE-THRESHOLD parameter must equal
   42 (the sidecar value IS the compared value; nothing in source
   carries it). *)
let sp_fee_lock_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SP-FEE-LOCK.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
SCRIPT-PARAMETERS SECTION.
05 FEE-THRESHOLD USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
   02 TX-INFO           USAGE DATA TAG 0.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
   02 REDEEMER          USAGE DATA.
   02 SPENDING-INFO     USAGE DATA TAG SPENDING.
      03 FILLER         USAGE DATA.
      03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
         04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
CLAIM.
    CALL "data-equals" USING FEE-THRESHOLD 42 RETURNING FEE-OK.
    IF FEE-OK IS EQUAL TO 1
        ACCEPT
    ELSE
        REJECT BECAUSE "FEE PARAM MISMATCH"
    END-IF.
END CONTRACT SP-FEE-LOCK.
|}

(* Two leading binders: binder ORDER is declaration order — the
   sidecar's first entry must land in OWNER, the second in FEE. *)
let sp_two_param_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SP-TWO-PARAM.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
SCRIPT-PARAMETERS SECTION.
05 OWNER-PKH USAGE DATA.
05 FEE-THRESHOLD USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
   02 TX-INFO           USAGE DATA TAG 0.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
   02 REDEEMER          USAGE DATA.
   02 SPENDING-INFO     USAGE DATA TAG SPENDING.
      03 FILLER         USAGE DATA.
      03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
         04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
CLAIM.
    CALL "data-equals" USING OWNER-PKH "owner-pkh" RETURNING OWNER-OK.
    CALL "data-equals" USING FEE-THRESHOLD 42 RETURNING FEE-OK.
    IF OWNER-OK IS EQUAL TO 1
        IF FEE-OK IS EQUAL TO 1
            ACCEPT
        ELSE
            REJECT BECAUSE "FEE PARAM MISMATCH"
        END-IF
    ELSE
        REJECT BECAUSE "OWNER PARAM MISMATCH"
    END-IF.
END CONTRACT SP-TWO-PARAM.
|}

(* A CONSTR parameter consumed through the existing data-constr family
   (the dossier's sanctioned consumption surface). *)
let sp_constr_param_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SP-CONSTR-PARAM.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
SCRIPT-PARAMETERS SECTION.
05 CONFIG-RECORD USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
   02 TX-INFO           USAGE DATA TAG 0.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
      03 FILLER         USAGE DATA.
   02 REDEEMER          USAGE DATA.
   02 SPENDING-INFO     USAGE DATA TAG SPENDING.
      03 FILLER         USAGE DATA.
      03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
         04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
CLAIM.
    CALL "data-constr-field-int" USING CONFIG-RECORD 0 RETURNING MIN-DEPOSIT.
    IF MIN-DEPOSIT IS GREATER THAN OR EQUAL TO 100
        ACCEPT
    ELSE
        REJECT BECAUSE "DEPOSIT BELOW PARAM FLOOR"
    END-IF.
END CONTRACT SP-CONSTR-PARAM.
|}

exception Sp_sidecar_error of string

type sp_compile_outcome =
  | Sp_compiled of
      Cabol_backend.Backend_artifacts.t
      * Cabol_backend.Diagnostic.t list
  | Sp_compile_failed of string
  | Sp_sidecar_refused of string

(* The CLI's own compile path, in-process. *)
let sp_compile ?(filename = "sp_params.cabol") ?sidecar_text source =
  match Parse.parse_string ~filename source with
  | Error err -> Sp_compile_failed ("parse: " ^ Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cir_fixture.lower ast in
        let field_info = Field_analysis.analyze_program ast cps_prog in
        let input : Cabol_backend.Backend_input.t =
          { program = cps_prog;
            source_files = [];
            field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None }
        in
        let declared =
          List.map fst ast.Cabol_common.Ast.script_parameters
        in
        let script_params =
          match sidecar_text with
          | None ->
              (* No --params flag: declared-unvalued audit mode, exactly
                 what cabol.ml wires for the compile verb. *)
              List.map
                (fun name ->
                   { Cabol_backend.Backend_config.sp_name = name;
                     sp_data = None })
                declared
          | Some text ->
              (match
                 Sp_apply.parse_and_bind ~declared
                   ~path:"sp.sidecar.json" ~text
               with
               | Ok params -> params
               | Error diags ->
                   raise (Sp_sidecar_error
                            (String.concat "\n"
                               (List.map
                                  Cabol_backend.Diagnostic.to_string
                                  diags))))
        in
        (* Ruling 25: the applied-instance shape pins the O1 lowering. *)
        let config =
          { (Cabol_backend.Backend_config.default ()) with script_params;
            optimization = Cabol_common.Optimization_level.O1 }
        in
        let outcome = Cabol_backend.Compile.compile_from_cps config input in
        (match outcome.artifacts with
         | None -> Sp_compile_failed "compile produced no artifacts"
         | Some arts -> Sp_compiled (arts, outcome.diagnostics))
      with
      | Sp_sidecar_error msg -> Sp_sidecar_refused msg
      | Cabol_cps.Transform_error.Error e ->
          Sp_compile_failed (Cabol_cps.Transform_error.to_string e))


type sp_eval_outcome =
  | Sp_accept
  | Sp_reject of string
  | Sp_unsupported of string
  | Sp_compile_failed of string
  | Sp_sidecar_refused of string

let sp_eval sidecar_text source sc =
  match sp_compile ~sidecar_text source with
  | Sp_compile_failed msg -> Sp_compile_failed msg
  | Sp_sidecar_refused msg -> Sp_sidecar_refused msg
  | Sp_compiled (arts, _) -> (
      match Tc_eval.evaluate_validator_with_data arts sc with
      | Tc_eval.Success _ -> Sp_accept
      | Tc_eval.Failure msg -> Sp_reject msg
      | Tc_eval.Unsupported msg -> Sp_unsupported msg)

let sp_expect_accept ~label sidecar_text source sc =
  match sp_eval sidecar_text source sc with
  | Sp_accept -> ()
  | Sp_reject msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got reject: %s" label msg)
  | Sp_unsupported msg ->
      assert_failure (Printf.sprintf "%s: unsupported eval: %s" label msg)
  | Sp_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)
  | Sp_sidecar_refused msg ->
      assert_failure (Printf.sprintf "%s: sidecar refused: %s" label msg)

let sp_expect_reject ~label sidecar_text source sc =
  match sp_eval sidecar_text source sc with
  | Sp_reject _ -> ()
  | Sp_accept ->
      assert_failure (Printf.sprintf "%s: expected reject, got accept" label)
  | Sp_unsupported msg ->
      assert_failure (Printf.sprintf "%s: unsupported eval: %s" label msg)
  | Sp_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)
  | Sp_sidecar_refused msg ->
      assert_failure (Printf.sprintf "%s: sidecar refused: %s" label msg)

(* Sidecar CBOR: 18 2a = I 42; 18 2b = I 43; 44 6f776e... = byte
   string; d8 79 81 18 64 = Constr 0 [I 100]. *)
let sp_fee_42 = {|{"params": [{"name": "FEE-THRESHOLD", "data": "182a"}]}|}
let sp_fee_43 = {|{"params": [{"name": "FEE-THRESHOLD", "data": "182b"}]}|}
let sp_two_ok =
  (* 49 6f776e65722d706b68 = byte string "owner-pkh" (9 bytes) *)
  {|{"params": [{"name": "OWNER-PKH", "data": "496f776e65722d706b68"},
                {"name": "FEE-THRESHOLD", "data": "182a"}]}|}
(* Swap the two entries: the values decode fine, but the ORDER violates
   the binder-order law — hard located refusal (BE-PARAM-NAME). *)
let sp_two_swapped =
  {|{"params": [{"name": "FEE-THRESHOLD", "data": "182a"},
                {"name": "OWNER-PKH", "data": "496f776e65722d706b68"}]}|}
let sp_constr_100 = {|{"params": [{"name": "CONFIG-RECORD", "data": "d879811864"}]}|}
let sp_constr_99  = {|{"params": [{"name": "CONFIG-RECORD", "data": "d879811863"}]}|}

(* The spending context of the SP programs: their VESTING-DATUM declares
   one child (BENEFICIARY, a PAYMENT-KEY-HASH), so the datum is a one-field
   Just payload holding a 28-byte hash. (xr_spending_ctx carries a
   two-field datum of integers; a declared TAG group is an exact record
   and a declared type is checked, so that context is malformed for these
   programs.) *)
let sp_spending_ctx =
  xr_ctx_data ~redeemer:(xr_lovelace 0)
    ~scriptinfo:
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.one,
          [ (* Ledger TxOutRef (Constr 0 [txid bytes; index]): a bare
               integer there is not ledger-buildable and the purpose
               gate rejects it. *)
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.B (Bytes.of_string "txid");
                 xr_lovelace 0 ]);
            Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.Constr
                   (Z.zero,
                    [ Cabol_uplc.Uplc_ast.B (Bytes.make 28 'b') ]) ]) ]) : Cabol_uplc.Uplc_ast.data))
    ~wdrl:(Cabol_uplc.Uplc_ast.Map [])

(* (a) The sidecar VALUE decides the verdict through the applied
   instance: fee 42 accepts, fee 43 rejects — on the same source. *)
let test_sp_fee_lock_accepts_applied_value _ =
  sp_expect_accept ~label:"fee-lock fee=42" sp_fee_42 sp_fee_lock_source
    sp_spending_ctx

let test_sp_fee_lock_rejects_other_value _ =
  sp_expect_reject ~label:"fee-lock fee=43" sp_fee_43 sp_fee_lock_source
    sp_spending_ctx

(* (b) The reject is the policy's own guard: the lowered CPS carries the
   TError string — UPLC (error) has no payload, so the evaluator's
   Failure text is generic; the reason is asserted at CPS level. *)
let rec sp_contains_terror needle = function
  | Cps_ast.TLocated (_, term) -> sp_contains_terror needle term
  | Cps_ast.TError msg -> msg = needle
  | Cps_ast.TLet (_, bound, body) ->
      sp_contains_terror needle bound || sp_contains_terror needle body
  | Cps_ast.TLetCont (_, _, handler, body) ->
      sp_contains_terror needle handler || sp_contains_terror needle body
  | Cps_ast.TIf (c, t, f) ->
      sp_contains_terror needle c || sp_contains_terror needle t
      || sp_contains_terror needle f
  | Cps_ast.TPrimApp (_, args, _) ->
      List.exists (sp_contains_terror needle) args
  | Cps_ast.TApp (fn, args) ->
      sp_contains_terror needle fn || List.exists (sp_contains_terror needle) args
  | Cps_ast.TContApp (_, args) ->
      List.exists (sp_contains_terror needle) args
  | Cps_ast.TSelect (term, _) -> sp_contains_terror needle term
  | Cps_ast.THalt term -> sp_contains_terror needle term
  | Cps_ast.TConstr (_, fields) -> List.exists (sp_contains_terror needle) fields
  | Cps_ast.TCase (s, branches) ->
      sp_contains_terror needle s
      || List.exists (sp_contains_terror needle) branches
  | TValue _ | TVar _ -> false

let test_sp_fee_lock_reject_reason _ =
  match Parse.parse_string sp_fee_lock_source with
  | Error err -> assert_failure ("parse: " ^ Parse.format_error err)
  | Ok ast ->
      let cps = Cir_fixture.lower ast in
      assert_bool
        "the fee-mismatch guard must lower to the policy's own TError"
        (sp_contains_terror "FEE PARAM MISMATCH" cps.Cps_ast.body)

(* (c) Determinism / hash-after-apply: same (source, sidecar) →
   byte-identical instance, same fingerprint, same params digest; a
   different value → different fingerprint AND digest. *)
let test_sp_determinism_and_hash_after_apply _ =
  match
    (sp_compile ~sidecar_text:sp_fee_42 sp_fee_lock_source,
     sp_compile ~sidecar_text:sp_fee_42 sp_fee_lock_source,
     sp_compile ~sidecar_text:sp_fee_43 sp_fee_lock_source)
  with
  | Sp_compiled (a1, _), Sp_compiled (a2, _), Sp_compiled (b, _) ->
      assert_bool "same sidecar → byte-identical uplc_text"
        (a1.Cabol_backend.Backend_artifacts.uplc_text
         = a2.Cabol_backend.Backend_artifacts.uplc_text);
      assert_bool "same sidecar → equal build_fingerprint"
        (a1.Cabol_backend.Backend_artifacts.build_fingerprint
         = a2.Cabol_backend.Backend_artifacts.build_fingerprint);
      let info_of arts =
        match arts.Cabol_backend.Backend_artifacts.script_params_info with
        | Some info -> info
        | None -> assert_failure "applied compile must stamp script_params_info"
      in
      let i1 = info_of a1 and i2 = info_of a2 and ib = info_of b in
      assert_bool "same sidecar → equal params_digest"
        (i1.Cabol_backend.Backend_artifacts.params_digest
         = i2.Cabol_backend.Backend_artifacts.params_digest);
      assert_bool "different value → different build_fingerprint \
                   (hash-after-apply distinguishes instances)"
        (a1.Cabol_backend.Backend_artifacts.build_fingerprint
         <> b.Cabol_backend.Backend_artifacts.build_fingerprint);
      assert_bool "different value → different params_digest"
        (i1.Cabol_backend.Backend_artifacts.params_digest
         <> ib.Cabol_backend.Backend_artifacts.params_digest);
      assert_equal ~msg:"params_names in declaration order"
        (Some ["FEE-THRESHOLD"])
        (Some i1.Cabol_backend.Backend_artifacts.params_names);
      assert_equal ~msg:"applied mode stamped"
        Cabol_backend.Backend_artifacts.Params_applied
        i1.Cabol_backend.Backend_artifacts.params_mode
  | _ -> assert_failure "all three compiles should succeed"

(* (d) The applied instance ends with exactly [ctx] leading: the FEE
   binder is substituted away; only the V3 context binder remains. *)
let test_sp_applied_instance_is_one_binder _ =
  match sp_compile ~sidecar_text:sp_fee_42 sp_fee_lock_source with
  | Sp_compiled (arts, _) ->
      let text = arts.Cabol_backend.Backend_artifacts.uplc_text in
      let prefix = "(program 1.1.0\n(lam cir_ctx_1" in
      assert_bool
        (Printf.sprintf
           "applied instance should start with the cir_ctx_1 binder only; got: %s"
           (String.sub text 0 (min 80 (String.length text))))
        (String.length text >= String.length prefix
         && String.sub text 0 (String.length prefix) = prefix);
      assert_bool "no unsubstituted FEE binder may remain"
        (not (Str.string_match (Str.regexp ".*lam FEE_THRES.*") text 0))
  | _ -> assert_failure "applied compile should succeed"

(* (e) Two parameters: binder order is declaration order — the second
   sidecar entry lands in FEE-THRESHOLD (proven by the accept), and an
   out-of-order sidecar is a hard located refusal. *)
let test_sp_two_params_accept_in_declaration_order _ =
  sp_expect_accept ~label:"two params in order" sp_two_ok
    sp_two_param_source sp_spending_ctx

let test_sp_swapped_sidecar_refused_located _ =
  match sp_compile ~sidecar_text:sp_two_swapped sp_two_param_source with
  | Sp_sidecar_refused msg ->
      assert_bool "refusal names BE-PARAM-NAME"
        (try ignore (Str.search_forward (Str.regexp_string "BE-PARAM-NAME") msg 0);
             true
         with Not_found -> false);
      assert_bool "refusal is located in the sidecar file"
        (try
           ignore
             (Str.search_forward
                (Str.regexp_string "sp.sidecar.json") msg 0);
           true
         with Not_found -> false)
  | _ -> assert_failure "swapped sidecar must be refused"

(* (f) CONSTR parameter consumed through the existing data-constr
   family: the applied value's field decides the verdict. *)
let test_sp_constr_param_floor_accepts _ =
  sp_expect_accept ~label:"constr param floor 100" sp_constr_100
    sp_constr_param_source sp_spending_ctx

let test_sp_constr_param_below_floor_rejects _ =
  sp_expect_reject ~label:"constr param floor 99" sp_constr_99
    sp_constr_param_source sp_spending_ctx

(* (g) Audit honesty: with no sidecar the compile still succeeds but is
   the curried AUDIT form — warning stamped, leading binder kept, mode
   Params_audit, NOT deployable. *)
let test_sp_no_sidecar_is_audit_form _ =
  match sp_compile sp_fee_lock_source with
  | Sp_compiled (arts, diags) ->
      let info =
        match arts.Cabol_backend.Backend_artifacts.script_params_info with
        | Some info -> info
        | None -> assert_failure "audit compile must stamp script_params_info"
      in
      assert_equal ~msg:"audit mode stamped"
        Cabol_backend.Backend_artifacts.Params_audit
        info.Cabol_backend.Backend_artifacts.params_mode;
      let text = arts.Cabol_backend.Backend_artifacts.uplc_text in
      assert_bool "audit form keeps the FEE binder curried"
        (try
           ignore (Str.search_forward (Str.regexp_string "lam FEE_THRESHOLD") text 0);
           true
         with Not_found -> false);
      assert_bool
        "an unconditional BE-PARAM-AUDIT warning must accompany the audit form"
        (List.exists
           (fun (d : Cabol_backend.Diagnostic.t) ->
              try
                ignore
                  (Str.search_forward
                     (Str.regexp_string "BE-PARAM-AUDIT")
                     (Cabol_backend.Diagnostic.to_string d) 0);
                true
              with Not_found -> false)
           diags)
  | _ -> assert_failure "audit compile should succeed"

(* (h) Additive-only at the seam: a program WITHOUT the section is the
   plain compile — no params stamp. *)
let test_sp_program_without_section_has_no_params_stamp _ =
  let plain =
    "{|\nIDENTIFICATION DIVISION.\nCONTRACT-ID. SP-PLAIN.\n|}" in
  ignore plain;
  let source =
    Str.global_replace
      (Str.regexp_string
         "SCRIPT-PARAMETERS SECTION.\n05 FEE-THRESHOLD USAGE DATA.\n")
      "" sp_fee_lock_source
    |> Str.global_replace
         (Str.regexp
            "CALL \"data-equals\" USING FEE-THRESHOLD 42 RETURNING FEE-OK.\n[ \t]*IF FEE-OK IS EQUAL TO 1\n[ \t]*ACCEPT\n[ \t]*ELSE\n[ \t]*REJECT BECAUSE \"FEE PARAM MISMATCH\"\n[ \t]*END-IF.")
         "ACCEPT."
  in
  assert_bool "section and its references removed"
    (not
       (Str.string_match (Str.regexp ".*SCRIPT-PARAMETERS.*") source 0)
     && not
          (Str.string_match (Str.regexp ".*FEE-THRESHOLD.*") source 0));
  match sp_compile source with
  | Sp_compiled (arts, _) ->
      assert_equal ~msg:"no section → no params stamp"
        None
        arts.Cabol_backend.Backend_artifacts.script_params_info
  | _ -> assert_failure "plain compile should succeed"

(* (i) The migrated samples pass the validator that [cabol compile]
   runs ([Validator.validate_program], src/cabol.ml): the SCRIPT-PURPOSE
   paragraph, TAG SPENDING and one item per spending script-info field
   leave no PURP error. [sp_compile] above skips that step. *)
let test_sp_samples_pass_purpose_validation _ =
  List.iter
    (fun (label, source) ->
      match Parse.parse_string ~filename:(label ^ ".cabol") source with
      | Error err ->
          assert_failure (label ^ ": parse: " ^ Parse.format_error err)
      | Ok ast ->
          let codes =
            match Cabol_validation.Validator.validate_program ast with
            | Cabol_validation.Validator.Valid -> []
            | Cabol_validation.Validator.Invalid issues ->
                List.filter_map
                  (fun (e : Cabol_validation.Validator.validation_error) ->
                    if e.severity = Cabol_validation.Validator.Error then
                      Some e.code
                    else None)
                  issues
          in
          let purp =
            List.filter
              (fun c -> String.length c >= 4 && String.sub c 0 4 = "PURP")
              codes
          in
          assert_equal ~msg:(label ^ ": no PURP error")
            ~printer:(String.concat ",") [] purp)
    [ ("sp-fee-lock", sp_fee_lock_source);
      ("sp-two-param", sp_two_param_source);
      ("sp-constr-param", sp_constr_param_source) ]

(* ------------------------------------------------------------------ *)
(*  R4-P1 fix round — review finding 1: the SCRIPT-PARAMETERS carrier  *)
(*  table is per-parse state. A params program whose data division is  *)
(*  otherwise EMPTY must never contaminate a later same-process parse: *)
(*  a bare `DATA DIVISION.` lowers to an all-empty-fields record that  *)
(*  the compilers statically allocate once per process, so both        *)
(*  divisions shared one physical Hashtbl key and the later program    *)
(*  inherited the earlier program's declarations (phantom leading      *)
(*  binder on a param-free artifact; spurious cross-file PARSE-045 on  *)
(*  a Midnight program). Both regressions ride the CLI's own parse →   *)
(*  CPS → compile path, twice within THIS process.                     *)
(* ------------------------------------------------------------------ *)

(* The contaminating shape: the section is the ONLY content of the data
   division (division value = the shared all-empty record). *)
let sp_bare_params_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SP-BARE-PARAMS.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
SCRIPT-PARAMETERS SECTION.
05 FEE-THRESHOLD USAGE DATA.
PROCEDURE DIVISION.
CLAIM.
    ACCEPT.
END CONTRACT SP-BARE-PARAMS.
|}

let sp_bare_plain_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SP-BARE-PLAIN.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
PROCEDURE DIVISION.
CLAIM.
    ACCEPT.
END CONTRACT SP-BARE-PLAIN.
|}

let sp_bare_midnight_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SP-BARE-MT.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
PROCEDURE DIVISION.
ENTRY-POINT POST.
    EXIT-CIRCUIT.
END CONTRACT SP-BARE-MT.
|}

let sp_artifact_text = function
  | Sp_compiled (arts, _) -> arts.Cabol_backend.Backend_artifacts.uplc_text
  | Sp_compile_failed msg -> assert_failure ("compile failed: " ^ msg)
  | Sp_sidecar_refused msg -> assert_failure ("sidecar refused: " ^ msg)

let sp_contains needle haystack =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    true
  with Not_found -> false

let test_sp_batch_isolation_params_then_plain _ =
  (* Baseline: the param-free program compiled with no params program
     before it (the fresh-process equivalent). *)
  let alone = sp_artifact_text (sp_compile sp_bare_plain_source) in
  assert_bool "baseline sanity: plain program has no param binder"
    (not (sp_contains "FEE_THRESHOLD" alone));
  (* The contaminating parse+compile: a params program whose data
     division is otherwise empty (audit mode — no sidecar needed; the
     table entry is stored at parse time either way). *)
  ignore (sp_artifact_text (sp_compile sp_bare_params_source));
  (* Same process, immediately after: the plain program must compile to
     the byte-identical artifact — no phantom FEE-THRESHOLD leading
     binder, no silent curried form. *)
  let after = sp_artifact_text (sp_compile sp_bare_plain_source) in
  assert_bool
    "param-free program after a params program in one process is \
     byte-identical to its alone-compile (per-parse table reset)"
    (String.equal alone after);
  assert_bool "no phantom FEE-THRESHOLD binder in the second artifact"
    (not (sp_contains "FEE_THRESHOLD" after))

let test_sp_batch_isolation_params_then_midnight _ =
  (* The contaminating parse (audit-mode compile; the side table is
     written by the parse itself). *)
  ignore (sp_artifact_text (sp_compile sp_bare_params_source));
  (* A Midnight program with a bare DATA DIVISION, same process, right
     after: must parse clean with NO inherited declarations — pre-fix
     this died with a spurious PARSE-045 pointing into the OTHER
     file's source. *)
  match Parse.parse_string ~filename:"sp_bare_midnight.cabol"
          sp_bare_midnight_source
  with
  | Error err ->
      assert_failure
        ("cross-parse leak: Midnight program refused after a params \
          program in the same process: " ^ Parse.format_error err)
  | Ok ast ->
      assert_equal ~msg:"bare-division Midnight program carries no \
                        inherited script parameters"
        [] ast.Cabol_common.Ast.script_parameters

(* ------------------------------------------------------------------ *)
(* R4RI — reference-input census probes (2026-10-13):                  *)
(* count-tx-reference-inputs / count-tx-reference-inputs-at-script.    *)
(* Value-level tests through the real pipeline (compile_from_cps +     *)
(* Eval_reference) on concrete V3 teaching contexts, plus the located  *)
(* usage refusals.                                                     *)
(* ------------------------------------------------------------------ *)

(* TxOut = Constr 0 [Address; Value; OutputDatum; Maybe ScriptHash] —
   the real ledger shape; the at-script walker reads field 0 (Address),
   the Address walker reads field 0 (Credential), typed tag + payload. *)
let ri_txout ~(cred_tag : int) ~(cred_hash : string) =
  let address =
    (Mc_uplc.Constr
      ( Z.zero,
        [ Mc_uplc.Constr
            (Z.of_int cred_tag, [ Mc_uplc.B (Bytes.of_string cred_hash) ]);
          Mc_uplc.Constr (Z.of_int 2, []) ] ) : Mc_uplc.data)
  in
  (Mc_uplc.Constr
    ( Z.zero,
      [ address; Mc_uplc.Map []; Mc_uplc.Constr (Z.of_int 0, []);
        Mc_uplc.Constr (Z.of_int 1, []) ] ) : Mc_uplc.data)

(* TxInInfo = Constr 0 [TxOutRef = Constr 0 [B txid; I ix]; TxOut]. *)
let ri_txin ~(tx_id : string) ~(index : int) ~(cred_tag : int)
    ~(cred_hash : string) =
  (Mc_uplc.Constr
    ( Z.zero,
      [ Mc_uplc.Constr
          ( Z.zero,
            [ Mc_uplc.B (Bytes.of_string tx_id);
              Mc_uplc.I (Z.of_int index) ] );
        ri_txout ~cred_tag ~cred_hash ] ) : Mc_uplc.data)

(* TxInfo = Constr 0 [16 canonical fields]; field 1 carries the
   caller's reference inputs. The spending ScriptInfo is the canonical
   Just-datum shape the spending preamble destructures. *)
let ri_txinfo ~(ref_inputs : Mc_uplc.data list) =
  (Mc_uplc.Constr
    ( Z.zero,
      [ Mc_uplc.DataList []; (*  0 inputs *)
        Mc_uplc.DataList ref_inputs; (*  1 referenceInputs — side under test *)
        Mc_uplc.DataList []; (*  2 outputs *)
        Mc_uplc.I Z.zero; (*  3 fee *)
        Mc_uplc.Map []; (*  4 mint *)
        Mc_uplc.DataList []; (*  5 certificates *)
        Mc_uplc.Map []; (*  6 wdrl *)
        Mc_uplc.Constr
          ( Z.zero,
            [ Mc_uplc.Constr
                ( Z.zero,
                  [ Mc_uplc.Constr (Z.one, [ Mc_uplc.I Z.zero ]);
                    tc_closed_cl ] );
              Mc_uplc.Constr (Z.zero, [ tc_pos_inf_ext; tc_closed_cl ]) ] );
        (*  7 valid_range *)
        Mc_uplc.DataList []; (*  8 signatories *)
        Mc_uplc.Map []; (*  9 redeemers *)
        Mc_uplc.Map []; (* 10 datums *)
        Mc_uplc.B Bytes.empty; (* 11 txId *)
        Mc_uplc.Map []; (* 12 votes *)
        Mc_uplc.DataList []; (* 13 proposalProcedures *)
        Mc_uplc.Constr (Z.one, []); (* 14 treasury (Nothing) *)
        Mc_uplc.Constr (Z.one, []) (* 15 donation (Nothing) *) ] ) : Mc_uplc.data)

let ri_ctx ~(ref_inputs : Mc_uplc.data list)
    ~(redeemer : Mc_uplc.data) : Mc_uplc.data =
  let scriptinfo =
    (Mc_uplc.Constr
      ( Z.one,
        [ Mc_uplc.Constr
            ( Z.zero,
              [ Mc_uplc.B (Bytes.of_string "own_tx");
                Mc_uplc.I Z.zero ] );
          Mc_uplc.Constr
            ( Z.zero,
              [ Mc_uplc.Constr
                  (Z.zero, [ Mc_uplc.I Z.zero; Mc_uplc.I Z.zero ]) ] ) ] ) : Mc_uplc.data)
  in
  (Mc_uplc.Constr
    (Z.zero, [ ri_txinfo ~ref_inputs; redeemer; scriptinfo ]) : Mc_uplc.data)

(* The census policy: the transaction must carry exactly two reference
   inputs total, and exactly one reference input resolved at the
   redeemer-declared config script's credential. *)
let ri_config_program_of ?(tx_decl = "   10 FILLER PIC X(1).") () =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. R4RI-REF-COUNT.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-REF-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-AT-CONFIG PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
%s
05 SPEND-REDEEMER.
   10 EXPECTED-SCRIPT USAGE DATA.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-reference-inputs" RETURNING WS-REF-COUNT.
        IF WS-REF-COUNT IS NOT EQUAL TO 2
           REJECT BECAUSE "reference-input census mismatch"
        END-IF.
        CALL "count-tx-reference-inputs-at-script"
             USING EXPECTED-SCRIPT OF SPEND-REDEEMER
             RETURNING WS-AT-CONFIG.
        IF WS-AT-CONFIG IS NOT EQUAL TO 1
           REJECT BECAUSE "config reference input not present exactly once"
        END-IF.
        ACCEPT.

END CONTRACT R4RI-REF-COUNT.
|}
    tx_decl

let ri_config_program = ri_config_program_of ()

let ri_eval source ctx =
  match Parse.parse_string ~filename:"r4ri_ref_count.cabol" source with
  | Error err -> `Compile_failed ("parse: " ^ Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cir_fixture.lower ast in
        let field_info = Field_analysis.analyze_program ast cps_prog in
        let input : Cabol_backend.Backend_input.t =
          { program = cps_prog;
            source_files = [];
            field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None }
        in
        match
          (Cabol_backend.Compile.compile_from_cps
             (Cabol_backend.Backend_config.default ())
             input).artifacts
        with
        | None -> `Compile_failed "compile_from_cps produced no artifacts"
        | Some arts -> (
            match Tc_eval.evaluate_validator_with_data arts ctx with
            | Tc_eval.Success _ -> `Accept
            | Tc_eval.Failure msg -> `Reject msg
            | Tc_eval.Unsupported msg -> `Unsupported msg)
      with
      | Cabol_cps.Transform_error.Error e ->
          `Compile_failed (Cabol_cps.Transform_error.to_string e))

let ri_expect_accept ~label source ctx =
  match ri_eval source ctx with
  | `Accept -> ()
  | `Reject msg | `Unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)
  | `Compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* An evaluator gap must never count as a rejection (no faked gates). *)
let ri_expect_reject ~label source ctx =
  match ri_eval source ctx with
  | `Reject _ -> ()
  | `Accept ->
      assert_failure (Printf.sprintf "%s: expected reject, got accept" label)
  | `Unsupported msg ->
      assert_failure (Printf.sprintf "%s: unsupported eval: %s" label msg)
  | `Compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

let ri_config_script_hash = "configscript5678"

let ri_redeemer_of hash =
  (Mc_uplc.Constr (Z.zero, [ Mc_uplc.B (Bytes.of_string hash) ]) : Mc_uplc.data)

(* Concrete fixture: two reference inputs — one script-credentialed at
   the config hash (credential tag 1), one pubkey-credentialed (tag 0). *)
let ri_two_ref_ctx ~script_hash =
  ri_ctx
    ~ref_inputs:
      [ ri_txin ~tx_id:"cfg" ~index:0 ~cred_tag:1 ~cred_hash:script_hash;
        ri_txin ~tx_id:"roy" ~index:1 ~cred_tag:0
          ~cred_hash:"somepubkeyhash000000000000000000000000" ]
    ~redeemer:(ri_redeemer_of script_hash)

let test_r4ri_ref_count_accepts_exactly_one_at_config _ =
  ri_expect_accept
    ~label:"ref-input census accepts 2 total / exactly 1 at config"
    ri_config_program (ri_two_ref_ctx ~script_hash:ri_config_script_hash)

let test_r4ri_ref_count_at_script_rejects_absent_script _ =
  (* The census total still reads 2 (both pubkey-credentialed), but no
     reference input is resolved at the declared config script's
     credential — the exactly-once leg fails. *)
  let absent_ctx =
    ri_ctx
      ~ref_inputs:
        [ ri_txin ~tx_id:"roy" ~index:0 ~cred_tag:0
            ~cred_hash:"somepubkeyhash000000000000000000000000";
          ri_txin ~tx_id:"misc" ~index:1 ~cred_tag:0
            ~cred_hash:"otherpubkeyhash0000000000000000000000" ]
      ~redeemer:(ri_redeemer_of ri_config_script_hash)
  in
  ri_expect_reject
    ~label:"ref-input at-script count 0 rejects the exactly-once policy"
    ri_config_program absent_ctx

let test_r4ri_ref_count_rejects_empty_reference_input_set _ =
  (* Zero reference inputs: the total-count leg fails first. *)
  ri_expect_reject
    ~label:"empty reference-input set rejects the census policy"
    ri_config_program
    (ri_ctx ~ref_inputs:[]
       ~redeemer:(ri_redeemer_of ri_config_script_hash))

let test_r4ri_ref_count_pubkey_reference_inputs_do_not_count_at_script _ =
  (* A pubkey-credentialed reference input at the SAME hash bytes never
     matches the script-credential probe (typed credential equality). *)
  let pubkey_only_ctx =
    ri_ctx
      ~ref_inputs:
        [ ri_txin ~tx_id:"impostor" ~index:0 ~cred_tag:0
            ~cred_hash:ri_config_script_hash;
          ri_txin ~tx_id:"other" ~index:1 ~cred_tag:0
            ~cred_hash:"somepubkeyhash000000000000000000000000" ]
      ~redeemer:(ri_redeemer_of ri_config_script_hash)
  in
  ri_expect_reject
    ~label:"pubkey reference input at the config hash does not count"
    ri_config_program pubkey_only_ctx

let test_r4ri_ref_count_bounded_declaration_compiles_and_evaluates _ =
  (* A declared FIELD-INDEX REFERENCE-INPUTS OCCURS 2 bound takes the
     bounded-scan path; the value-level census inside the declared
     bound is unchanged. *)
  let bounded =
    ri_config_program_of
      ~tx_decl:
        "   10 SCR-REF-INPUTS FIELD-INDEX REFERENCE-INPUTS OCCURS 2 TIMES."
      ()
  in
  ri_expect_accept
    ~label:"bounded declaration keeps the census value"
    bounded (ri_two_ref_ctx ~script_hash:ri_config_script_hash)

let test_r4ri_ref_count_usage_refusals_are_located _ =
  let malformed_call call_sentence = Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-r4ri-malformed.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT test-r4ri-malformed.
|} call_sentence in
  vc_expect_located_error
    "count-tx-reference-inputs takes no USING params and requires a \
     RETURNING variable"
    18 8
    (malformed_call
       {|
        CALL "count-tx-reference-inputs" USING WS-A RETURNING WS-B.|});
  vc_expect_located_error
    "count-tx-reference-inputs-at-script requires (script-hash) and a \
     RETURNING variable"
    18 8
    (malformed_call
       {|
        CALL "count-tx-reference-inputs-at-script" USING WS-A.|})

(* ------------------------------------------------------------------ *)
(* R4-MO census class (map operations, 2026-10-13): value-level tests  *)
(* for the keyed datum-map CALL probes (map-value-of-key /             *)
(* map-contains-key / map-entry-count / data-as-integer /              *)
(* data-as-bytestring) through the real compiler and the reference     *)
(* evaluator on concrete V3 Data fixtures — concrete-case accept /     *)
(* reject, the strict fail-closed miss, and the located malformed-use  *)
(* diagnostics.                                                        *)
(* ------------------------------------------------------------------ *)

let mo_int n = Cabol_uplc.Uplc_ast.I (Z.of_int n)

let mo_map entries =
  Cabol_uplc.Uplc_ast.Map
    (List.map (fun (k, v) -> (mo_int k, mo_int v)) entries)

let mo_bytes s = Cabol_uplc.Uplc_ast.B (Bytes.of_string s)

(* Ledger TxOutRef (Constr 0 [txid bytes; index]): a bare integer
   there is not ledger-buildable and the purpose gate rejects it. *)
let mo_txoutref =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero, [ mo_bytes "txid"; mo_int 0 ]) : Cabol_uplc.Uplc_ast.data)

let mo_spending_scriptinfo =
  (Cabol_uplc.Uplc_ast.Constr
    (Z.one, [ mo_txoutref;
               Cabol_uplc.Uplc_ast.Constr
                 (Z.zero,
                  [ Cabol_uplc.Uplc_ast.Constr
                      (Z.zero, [ mo_int 0; mo_int 0 ]) ]) ]) : Cabol_uplc.Uplc_ast.data)

(* Spending ScriptContext whose redeemer slot carries the map under
   test (the probes read any raw Data operand). *)
let mo_ctx ~redeemer =
  xr_ctx_data ~redeemer ~scriptinfo:mo_spending_scriptinfo
    ~wdrl:(Cabol_uplc.Uplc_ast.Map [])

let mo_eval source sc =
  match Parse.parse_string ~filename:"r4mo_map_probes.cabol" source with
  | Error err -> Xr_compile_failed ("parse: " ^ Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cir_fixture.lower ast in
        let field_info = Field_analysis.analyze_program ast cps_prog in
        let input : Cabol_backend.Backend_input.t =
          { program = cps_prog;
            source_files = [];
            field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None }
        in
        match
          (Cabol_backend.Compile.compile_from_cps
             (Cabol_backend.Backend_config.default ())
             input).artifacts
        with
        | None -> Xr_compile_failed "compile_from_cps produced no artifacts"
        | Some arts -> (
            match Tc_eval.evaluate_validator_with_data arts sc with
            | Tc_eval.Success _ -> Xr_accept
            | Tc_eval.Failure msg -> Xr_reject msg
            | Tc_eval.Unsupported msg -> Xr_unsupported msg)
      with
      | Cabol_cps.Transform_error.Error e ->
          Xr_compile_failed (Cabol_cps.Transform_error.to_string e))

let mo_expect_accept ~label source sc =
  match mo_eval source sc with
  | Xr_accept -> ()
  | Xr_reject msg | Xr_unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)
  | Xr_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* An evaluator gap must never count as a rejection (no faked gates). *)
let mo_expect_reject ~label source sc =
  match mo_eval source sc with
  | Xr_reject _ -> ()
  | Xr_accept ->
      assert_failure (Printf.sprintf "%s: expected reject, got accept" label)
  | Xr_unsupported msg ->
      assert_failure (Printf.sprintf "%s: unsupported eval: %s" label msg)
  | Xr_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

(* The price-oracle validator shape CU-027 records as inexpressible
   before this class: read entry key 0 (price) and key 2 (timestamp)
   of a redeemer-carried DataMap, membership-check a forbidden key,
   and census the entries. The redeemer field is DECLARED
   MAP-OF INTEGER TO INTEGER, so the value unwrap rides the landed
   MAP-OF type discipline (UnIData at the probe). *)
let mo_source_price_map =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. R4MO-MAP-PROBES.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-PRICE    PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-TS       PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-HAS-NINE PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-COUNT    PIC S9(18) USAGE COMP-5 VALUE 0.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 PRICE-REDEEMER USAGE DATA MAP-OF INTEGER TO INTEGER.
05 SPEND-SCRIPT-INFO.
   10 FILLER PIC X(1).

PROCEDURE DIVISION USING SCRIPT-CONTEXT.
    MAIN.
        CALL "map-value-of-key" USING PRICE-REDEEMER 0
             RETURNING WS-PRICE.
        IF WS-PRICE IS LESS THAN 50
           REJECT BECAUSE "PRICE BELOW FLOOR"
        END-IF.
        CALL "map-value-of-key" USING PRICE-REDEEMER 2
             RETURNING WS-TS.
        IF WS-TS IS GREATER THAN 2000000000
           REJECT BECAUSE "ORACLE STALE"
        END-IF.
        CALL "map-contains-key" USING PRICE-REDEEMER 9
             RETURNING WS-HAS-NINE.
        IF WS-HAS-NINE IS EQUAL TO 1
           REJECT BECAUSE "FORBIDDEN KEY PRESENT"
        END-IF.
        CALL "map-entry-count" USING PRICE-REDEEMER
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 2
           REJECT BECAUSE "UNEXPECTED ENTRY COUNT"
        END-IF.
        ACCEPT.

END CONTRACT R4MO-MAP-PROBES.
|}

(* The mint-cardinality composition CU-115 records as lost: two raw
   Data maps carried in a Constr redeemer (the undeclared-map path
   — fields reached via data-constr-field-data). Look up the
   policy's inner token map, census it (len(mint[policy]) == 1),
   look the token up inside it, and unwrap the quantity strictly
   (data-as-integer). A second map exercises the strict
   data-as-bytestring unwrap and the raw-bytes equality. *)
let mo_source_mint_shape =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. R4MO-MINT-SHAPE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINT-MAP    USAGE DATA.
77 WS-NAME-MAP    USAGE DATA.
77 WS-INNER       USAGE DATA.
77 WS-TOKEN-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-QTY-RAW     USAGE DATA.
77 WS-QTY         PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-NAME-RAW    USAGE DATA.
77 WS-NAME-VAL    PIC X(8).
77 WS-NAME-COUNT  PIC S9(18) USAGE COMP-5 VALUE 0.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 R4MO-REDEEMER USAGE DATA.
05 SPEND-SCRIPT-INFO.
   10 FILLER PIC X(1).

PROCEDURE DIVISION USING SCRIPT-CONTEXT.
    MAIN.
        CALL "data-constr-field-data" USING R4MO-REDEEMER 0
             RETURNING WS-MINT-MAP.
        CALL "data-constr-field-data" USING R4MO-REDEEMER 1
             RETURNING WS-NAME-MAP.
        CALL "map-value-of-key" USING WS-MINT-MAP "aabb"
             RETURNING WS-INNER.
        CALL "map-entry-count" USING WS-INNER
             RETURNING WS-TOKEN-COUNT.
        IF WS-TOKEN-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "POLICY MINTS MORE THAN ONE TOKEN"
        END-IF.
        CALL "map-value-of-key" USING WS-INNER "cafe"
             RETURNING WS-QTY-RAW.
        CALL "data-as-integer" USING WS-QTY-RAW
             RETURNING WS-QTY.
        IF WS-QTY IS LESS THAN 1
           REJECT BECAUSE "MINT QUANTITY BELOW ONE"
        END-IF.
        CALL "map-value-of-key" USING WS-NAME-MAP 1
             RETURNING WS-NAME-RAW.
        CALL "data-as-bytestring" USING WS-NAME-RAW
             RETURNING WS-NAME-VAL.
        IF WS-NAME-VAL IS NOT EQUAL TO "marker"
           REJECT BECAUSE "UNEXPECTED TOKEN NAME"
        END-IF.
        CALL "map-entry-count" USING WS-NAME-MAP
             RETURNING WS-NAME-COUNT.
        IF WS-NAME-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "UNEXPECTED NAME COUNT"
        END-IF.
        ACCEPT.

END CONTRACT R4MO-MINT-SHAPE.
|}

let mo_mint_ctx =
  let inner =
    Cabol_uplc.Uplc_ast.Map [ (mo_bytes "cafe", mo_int 1) ] in
  mo_ctx
    ~redeemer:
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.zero,
          [ Cabol_uplc.Uplc_ast.Map
              [ (mo_bytes "aabb", inner) ];
            Cabol_uplc.Uplc_ast.Map
              [ (mo_int 1, mo_bytes "marker") ] ]) : Cabol_uplc.Uplc_ast.data))

(* Empty-map law: membership reads 0 and the census reads 0 — the
   checked probes answer on an empty map (no false presence). *)
let mo_source_empty =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. R4MO-EMPTY-MAP.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-HAS  PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 PRICE-REDEEMER USAGE DATA MAP-OF INTEGER TO INTEGER.
05 SPEND-SCRIPT-INFO.
   10 FILLER PIC X(1).

PROCEDURE DIVISION USING SCRIPT-CONTEXT.
    MAIN.
        CALL "map-contains-key" USING PRICE-REDEEMER 7
             RETURNING WS-HAS.
        IF WS-HAS IS NOT EQUAL TO 0
           REJECT BECAUSE "GHOST KEY ON EMPTY MAP"
        END-IF.
        CALL "map-entry-count" USING PRICE-REDEEMER
             RETURNING WS-COUNT.
        IF WS-COUNT IS NOT EQUAL TO 0
           REJECT BECAUSE "EMPTY MAP COUNTS NONZERO"
        END-IF.
        ACCEPT.

END CONTRACT R4MO-EMPTY-MAP.
|}

(* Strict unwraps fail closed: data-as-integer on a non-integer Data
   faults the transaction. *)
let mo_source_strict_unwrap =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. R4MO-STRICT-UNWRAP.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-QTY PIC S9(18) USAGE COMP-5 VALUE 0.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 PRICE-REDEEMER USAGE DATA.
05 SPEND-SCRIPT-INFO.
   10 FILLER PIC X(1).

PROCEDURE DIVISION USING SCRIPT-CONTEXT.
    MAIN.
        CALL "data-as-integer" USING PRICE-REDEEMER
             RETURNING WS-QTY.
        ACCEPT.

END CONTRACT R4MO-STRICT-UNWRAP.
|}

let test_mo_price_map_accepts_concrete_entries _ =
  mo_expect_accept ~label:"price-map probes accept the concrete oracle map"
    mo_source_price_map
    (mo_ctx ~redeemer:(mo_map [ (0, 100); (2, 1_700_000_000) ]))

let test_mo_price_map_rejects_below_floor _ =
  mo_expect_reject ~label:"price-map probe rejects a below-floor price"
    mo_source_price_map
    (mo_ctx ~redeemer:(mo_map [ (0, 49); (2, 1_700_000_000) ]))

let test_mo_price_map_rejects_stale_timestamp _ =
  mo_expect_reject ~label:"price-map probe rejects a stale timestamp"
    mo_source_price_map
    (mo_ctx ~redeemer:(mo_map [ (0, 100); (2, 2_000_000_001) ]))

let test_mo_price_map_rejects_forbidden_key _ =
  mo_expect_reject ~label:"map-contains-key rejects a forbidden key"
    mo_source_price_map
    (mo_ctx ~redeemer:(mo_map [ (0, 100); (2, 1_700_000_000); (9, 1) ]))

let test_mo_price_map_rejects_wrong_entry_count _ =
  mo_expect_reject ~label:"map-entry-count rejects a 3-entry map"
    mo_source_price_map
    (mo_ctx ~redeemer:(mo_map [ (0, 100); (2, 1_700_000_000); (3, 7) ]))

let test_mo_strict_lookup_fails_closed_on_missing_key _ =
  (* The strict KeyError reading: an absent key faults the
     transaction (the evaluator reports a Failure, never an
     accept). *)
  mo_expect_reject
    ~label:"map-value-of-key fails closed on a missing key"
    mo_source_price_map
    (mo_ctx ~redeemer:(mo_map [ (0, 100); (5, 1_700_000_000) ]))

let test_mo_mint_shape_accepts_single_token_policy _ =
  mo_expect_accept
    ~label:"mint-shape composition accepts the single-token policy"
    mo_source_mint_shape mo_mint_ctx

let test_mo_mint_shape_rejects_second_token _ =
  let inner =
    Cabol_uplc.Uplc_ast.Map
      [ (mo_bytes "cafe", mo_int 1); (mo_bytes "beef", mo_int 2) ] in
  let redeemer =
    (Cabol_uplc.Uplc_ast.Constr
      (Z.zero,
       [ Cabol_uplc.Uplc_ast.Map [ (mo_bytes "aabb", inner) ];
         Cabol_uplc.Uplc_ast.Map [ (mo_int 1, mo_bytes "marker") ] ]) : Cabol_uplc.Uplc_ast.data) in
  mo_expect_reject
    ~label:"mint-shape composition rejects a second token under the policy"
    mo_source_mint_shape (mo_ctx ~redeemer)

let test_mo_mint_shape_rejects_zero_quantity _ =
  let inner = Cabol_uplc.Uplc_ast.Map [ (mo_bytes "cafe", mo_int 0) ] in
  let redeemer =
    (Cabol_uplc.Uplc_ast.Constr
      (Z.zero,
       [ Cabol_uplc.Uplc_ast.Map [ (mo_bytes "aabb", inner) ];
         Cabol_uplc.Uplc_ast.Map [ (mo_int 1, mo_bytes "marker") ] ]) : Cabol_uplc.Uplc_ast.data) in
  mo_expect_reject
    ~label:"data-as-integer leg rejects a zero mint quantity"
    mo_source_mint_shape (mo_ctx ~redeemer)

let test_mo_empty_map_law _ =
  mo_expect_accept ~label:"empty-map membership and census read zero"
    mo_source_empty (mo_ctx ~redeemer:(mo_map []))

let test_mo_empty_map_rejects_on_singleton _ =
  mo_expect_reject ~label:"singleton map fails the empty-map census"
    mo_source_empty (mo_ctx ~redeemer:(mo_map [ (7, 1) ]))

let test_mo_strict_unwrap_faults_on_non_integer _ =
  mo_expect_reject
    ~label:"data-as-integer faults on a non-integer Data"
    mo_source_strict_unwrap
    (mo_ctx ~redeemer:((Cabol_uplc.Uplc_ast.Constr (Z.zero, [ mo_int 1 ]) : Cabol_uplc.Uplc_ast.data)))

let test_mo_map_probe_misuse_located _ =
  let malformed_call call_sentence = Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-r4mo-malformed.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT test-r4mo-malformed.
|} call_sentence in
  vc_expect_located_error
    "map-value-of-key requires (map, key) and a RETURNING variable"
    17 8
    (malformed_call
       "        CALL \"map-value-of-key\" USING WS-A RETURNING WS-B.");
  vc_expect_located_error
    "map-contains-key requires (map, key) and a RETURNING variable"
    17 8
    (malformed_call
       "        CALL \"map-contains-key\" USING WS-A WS-B WS-A \
        RETURNING WS-B.");
  vc_expect_located_error
    "map-entry-count requires (map) and a RETURNING variable"
    17 8
    (malformed_call
       "        CALL \"map-entry-count\" USING WS-A WS-B RETURNING WS-B.");
  vc_expect_located_error
    "data-as-integer requires (data) and a RETURNING variable"
    17 8
    (malformed_call
       "        CALL \"data-as-integer\" USING WS-A WS-B RETURNING WS-B.");
  vc_expect_located_error
    "data-as-bytestring requires (data) and a RETURNING variable"
    17 8
    (malformed_call
       "        CALL \"data-as-bytestring\" RETURNING WS-B.")

let suite =
  "CALL Statement CPS Tests" >::: [
    "test_call_sha256_cps" >:: test_call_sha256_cps;
    "test_call_blake2b_cps" >:: test_call_blake2b_cps;
    "test_call_get_time_cps" >:: test_call_get_time_cps;
    "test_call_unknown_function" >:: test_call_unknown_function;
    "test_assert_because_cps" >:: test_assert_because_cps;
    "test_function_serialise_data_cps" >:: test_function_serialise_data_cps;
    "test_function_index_bytestring_cps" >:: test_function_index_bytestring_cps;
    "test_function_less_than_equals_bytestring_cps" >::
      test_function_less_than_equals_bytestring_cps;
    "test_function_bytes_builtins_cps" >:: test_function_bytes_builtins_cps;
    "test_function_integer_arithmetic_cps" >::
      test_function_integer_arithmetic_cps;
    "test_function_integer_comparison_cps" >::
      test_function_integer_comparison_cps;
    "test_function_tx_valid_endpoints_cps" >::
      test_function_tx_valid_endpoints_cps;
    "test_function_data_wrappers_cps" >::
      test_function_data_wrappers_cps;
    "test_function_data_equality_cps" >::
      test_function_data_equality_cps;
    "test_function_constr_data_cps" >::
      test_function_constr_data_cps;
    "test_function_list_accessors_cps" >::
      test_function_list_accessors_cps;
    "test_function_address_value_helpers_cps" >::
      test_function_address_value_helpers_cps;
    "test_function_count_signatures_in_cps" >::
      test_function_count_signatures_in_cps;
    "test_validate_signature_uses_bounded_signatories_cps" >::
      test_validate_signature_uses_bounded_signatories_cps;
    "test_validate_signature_single_bound_skips_final_tail_cps" >::
      test_validate_signature_single_bound_skips_final_tail_cps;
    "test_validate_signature_two_bounds_keeps_intermediate_tail_cps" >::
      test_validate_signature_two_bounds_keeps_intermediate_tail_cps;
    "test_validate_signature_falls_back_to_list_contains_cps" >::
      test_validate_signature_falls_back_to_list_contains_cps;
    "test_script_count_calls_use_bounded_txinfo_fields_cps" >::
      test_script_count_calls_use_bounded_txinfo_fields_cps;
    "test_dynamic_script_count_uses_local_script_credential_cps" >::
      test_dynamic_script_count_uses_local_script_credential_cps;
    "test_bounded_outputs_cache_txinfo_field_cps" >::
      test_bounded_outputs_cache_txinfo_field_cps;
    "test_single_input_cache_txinfo_field_cps" >::
      test_single_input_cache_txinfo_field_cps;
    "test_multi_input_does_not_cache_txinfo_field_cps" >::
      test_multi_input_does_not_cache_txinfo_field_cps;
    "test_bounded_script_count_reject_guards_use_boolean_cps" >::
      test_bounded_script_count_reject_guards_use_boolean_cps;
    "test_bounded_script_count_reject_guards_allow_zero_below_bound" >::
      test_bounded_script_count_reject_guards_allow_zero_below_bound;
    "test_bounded_script_count_reject_guards_fuse_nonzero_below_bound" >::
      test_bounded_script_count_reject_guards_fuse_nonzero_below_bound;
    "test_bounded_input_script_two_count_guards_fuse_cps" >::
      test_bounded_input_script_two_count_guards_fuse_cps;
    "test_bounded_input_script_two_count_guard_keeps_reused_result_cps" >::
      test_bounded_input_script_two_count_guard_keeps_reused_result_cps;
    "test_bounded_input_count_output_count_value_guards_fuse_cps" >::
      test_bounded_input_count_output_count_value_guards_fuse_cps;
    "test_bounded_input_count_output_value_fusion_requires_same_value_hash" >::
      test_bounded_input_count_output_value_fusion_requires_same_value_hash;
    "test_bounded_input_count_output_value_fusion_keeps_reused_result_cps" >::
      test_bounded_input_count_output_value_fusion_keeps_reused_result_cps;
    "test_bounded_script_count_then_value_guard_fuses_cps" >::
      test_bounded_script_count_then_value_guard_fuses_cps;
    "test_bounded_script_count_then_value_guard_requires_value_bounds" >::
      test_bounded_script_count_then_value_guard_requires_value_bounds;
    "test_exact_output_count_flow_lowers_lovelace_sum_guard_cps" >::
      test_exact_output_count_flow_lowers_lovelace_sum_guard_cps;
    "test_bounded_script_count_guard_keeps_count_when_result_reused" >::
      test_bounded_script_count_guard_keeps_count_when_result_reused;
    "test_unbounded_script_count_reject_guard_keeps_recursive_cps" >::
      test_unbounded_script_count_reject_guard_keeps_recursive_cps;
    "test_script_count_calls_without_bounds_keep_recursive_cps" >::
      test_script_count_calls_without_bounds_keep_recursive_cps;
    "test_script_lovelace_sums_use_bounded_txinfo_fields_cps" >::
      test_script_lovelace_sums_use_bounded_txinfo_fields_cps;
    "test_script_lovelace_sums_without_bounds_keep_recursive_cps" >::
      test_script_lovelace_sums_without_bounds_keep_recursive_cps;
    "test_script_asset_sums_use_bounded_value_maps_cps" >::
      test_script_asset_sums_use_bounded_value_maps_cps;
    "test_script_asset_sums_without_value_bounds_keep_value_walkers_cps" >::
      test_script_asset_sums_without_value_bounds_keep_value_walkers_cps;
    "test_bounded_value_sum_reject_guards_fuse_cps" >::
      test_bounded_value_sum_reject_guards_fuse_cps;
    "test_single_fused_value_sum_guard_does_not_cache_linkage_keys_cps" >::
      test_single_fused_value_sum_guard_does_not_cache_linkage_keys_cps;
    "test_bounded_output_address_lovelace_sum_reject_guard_fuses_cps" >::
      test_bounded_output_address_lovelace_sum_reject_guard_fuses_cps;
    "test_bounded_value_sum_reject_guard_keeps_result_when_reused" >::
      test_bounded_value_sum_reject_guard_keeps_result_when_reused;
    "test_unbounded_value_sum_reject_guard_keeps_recursive_cps" >::
      test_unbounded_value_sum_reject_guard_keeps_recursive_cps;
    "test_mint_asset_value_uses_bounded_value_maps_cps" >::
      test_mint_asset_value_uses_bounded_value_maps_cps;
    "test_bounded_value_map_single_slots_skip_final_tails_cps" >::
      test_bounded_value_map_single_slots_skip_final_tails_cps;
    "test_bounded_value_map_multi_slots_keep_intermediate_tails_cps" >::
      test_bounded_value_map_multi_slots_keep_intermediate_tails_cps;
    "test_indexed_input_asset_one_policy_bound_stops_after_first_slot_cps" >::
      test_indexed_input_asset_one_policy_bound_stops_after_first_slot_cps;
    "test_indexed_input_asset_two_policy_bound_scans_second_slot_cps" >::
      test_indexed_input_asset_two_policy_bound_scans_second_slot_cps;
    "test_mint_asset_value_without_bounds_keeps_value_walkers_cps" >::
      test_mint_asset_value_without_bounds_keeps_value_walkers_cps;
    "test_indexed_input_output_asset_values_use_bounded_maps_cps" >::
      test_indexed_input_output_asset_values_use_bounded_maps_cps;
    "test_repeated_indexed_asset_values_cache_pair_lists_cps" >::
      test_repeated_indexed_asset_values_cache_pair_lists_cps;
    "test_repeated_indexed_asset_values_cache_linkage_keys_cps" >::
      test_repeated_indexed_asset_values_cache_linkage_keys_cps;
    "test_repeated_bounded_asset_values_share_lookup_function_cps" >::
      test_repeated_bounded_asset_values_share_lookup_function_cps;
    "test_single_bounded_asset_value_does_not_share_lookup_function_cps" >::
      test_single_bounded_asset_value_does_not_share_lookup_function_cps;
    "test_bounded_asset_values_with_different_bounds_do_not_share_function_cps" >::
      test_bounded_asset_values_with_different_bounds_do_not_share_function_cps;
    "test_repeated_linkage_record_siblings_cache_fields_cps" >::
      test_repeated_linkage_record_siblings_cache_fields_cps;
    "test_single_linkage_record_field_does_not_cache_fields_cps" >::
      test_single_linkage_record_field_does_not_cache_fields_cps;
    "test_short_circuit_linkage_field_does_not_cache_fields_cps" >::
      test_short_circuit_linkage_field_does_not_cache_fields_cps;
    "test_single_indexed_asset_value_does_not_cache_pair_list_cps" >::
      test_single_indexed_asset_value_does_not_cache_pair_list_cps;
    "test_indexed_output_value_then_assert_caches_txout_fields_cps" >::
      test_indexed_output_value_then_assert_caches_txout_fields_cps;
    "test_repeated_output_script_assert_reuses_selected_credential_cps" >::
      test_repeated_output_script_assert_reuses_selected_credential_cps;
    "test_exact_output_count_guard_proves_following_script_assert_cps" >::
      test_exact_output_count_guard_proves_following_script_assert_cps;
    "test_output_count_guard_does_not_prove_multislot_script_assert_cps" >::
      test_output_count_guard_does_not_prove_multislot_script_assert_cps;
    "test_output_count_guard_does_not_prove_mutable_hash_assert_cps" >::
      test_output_count_guard_does_not_prove_mutable_hash_assert_cps;
    "test_exact_output_count_guard_keeps_continuing_datum_assertion_cps" >::
      test_exact_output_count_guard_keeps_continuing_datum_assertion_cps;
    "test_continuing_datum_clause_sequences_following_value_clause_cps" >::
      test_continuing_datum_clause_sequences_following_value_clause_cps;
    "test_exact_input_count_guard_caches_following_value_fields_cps" >::
      test_exact_input_count_guard_caches_following_value_fields_cps;
    "test_exact_input_count_guard_skips_unused_field_cache_cps" >::
      test_exact_input_count_guard_skips_unused_field_cache_cps;
    "test_input_count_guard_keeps_multislot_value_decode_cps" >::
      test_input_count_guard_keeps_multislot_value_decode_cps;
    "test_v3_preamble_primop_baseline" >:: test_v3_preamble_primop_baseline;
    "test_not_equal_reject_guard_uses_direct_equality_cps" >::
      test_not_equal_reject_guard_uses_direct_equality_cps;
    "test_not_equal_non_reject_keeps_boolean_inversion_cps" >::
      test_not_equal_non_reject_keeps_boolean_inversion_cps;
    "test_not_equal_reject_with_else_keeps_boolean_inversion_cps" >::
      test_not_equal_reject_with_else_keeps_boolean_inversion_cps;
    "test_indexed_asset_value_caches_are_per_index_cps" >::
      test_indexed_asset_value_caches_are_per_index_cps;
    "test_indexed_input_output_lovelace_values_use_direct_lovelace_cps" >::
      test_indexed_input_output_lovelace_values_use_direct_lovelace_cps;
    "test_single_indexed_lovelace_value_keeps_local_ada_data_cps" >::
      test_single_indexed_lovelace_value_keeps_local_ada_data_cps;
    "test_asset_value_function_reject_guards_fuse_cps" >::
      test_asset_value_function_reject_guards_fuse_cps;
    "test_asset_value_function_reject_guard_keeps_non_exact_guard_cps" >::
      test_asset_value_function_reject_guard_keeps_non_exact_guard_cps;
    "test_asset_value_function_reject_guard_keeps_result_when_reused_cps" >::
      test_asset_value_function_reject_guard_keeps_result_when_reused_cps;
    "test_compute_reject_guard_fuses_cps" >::
      test_compute_reject_guard_fuses_cps;
    "test_compute_reject_guard_keeps_nonmatching_condition_cps" >::
      test_compute_reject_guard_keeps_nonmatching_condition_cps;
    "test_compute_reject_guard_keeps_result_when_reused_cps" >::
      test_compute_reject_guard_keeps_result_when_reused_cps;
    "test_indexed_input_output_asset_values_without_bounds_keep_value_walkers_cps" >::
      test_indexed_input_output_asset_values_without_bounds_keep_value_walkers_cps;
    "test_value_of_input_asset_rejects_non_literal_index_cps" >::
      test_value_of_input_asset_rejects_non_literal_index_cps;
    "test_continuing_output_lovelace_value_uses_bounded_outputs_cps" >::
      test_continuing_output_lovelace_value_uses_bounded_outputs_cps;
    "test_continuing_output_lovelace_value_without_bounds_keeps_recursive_cps" >::
      test_continuing_output_lovelace_value_without_bounds_keeps_recursive_cps;
    "test_output_datum_from_keeps_qualified_linkage_data_cps" >::
      test_output_datum_from_keeps_qualified_linkage_data_cps;
    "test_output_datum_constr_literal_bytes_still_wraps_cps" >::
      test_output_datum_constr_literal_bytes_still_wraps_cps;
    "test_output_address_lovelace_call_uses_bounded_outputs_cps" >::
      test_output_address_lovelace_call_uses_bounded_outputs_cps;
    "test_bounded_output_address_lovelace_reject_guard_uses_exists_cps" >::
      test_bounded_output_address_lovelace_reject_guard_uses_exists_cps;
    "test_output_address_lovelace_call_without_bounds_keeps_recursive_cps" >::
      test_output_address_lovelace_call_without_bounds_keeps_recursive_cps;
    "test_output_address_asset_sum_uses_bounded_outputs_cps" >::
      test_output_address_asset_sum_uses_bounded_outputs_cps;
    "test_output_address_asset_sum_two_slots_keeps_accumulator_cps" >::
      test_output_address_asset_sum_two_slots_keeps_accumulator_cps;
    "test_output_address_lovelace_sum_uses_direct_lovelace_cps" >::
      test_output_address_lovelace_sum_uses_direct_lovelace_cps;
    "test_nested_linkage_call_operands_keep_field_position_chain" >::
      test_nested_linkage_call_operands_keep_field_position_chain;
    "test_multi_qualified_call_operands_remain_linkage_data_cps" >::
      test_multi_qualified_call_operands_remain_linkage_data_cps;
    "test_output_address_asset_sum_without_value_bounds_keeps_value_walkers_cps" >::
      test_output_address_asset_sum_without_value_bounds_keeps_value_walkers_cps;
    "test_output_address_asset_sum_without_bounds_keeps_recursive_cps" >::
      test_output_address_asset_sum_without_bounds_keeps_recursive_cps;
    "test_output_address_lovelace_sum_without_bounds_keeps_output_walker_cps" >::
      test_output_address_lovelace_sum_without_bounds_keeps_output_walker_cps;
    "test_read_output_datum_field_uses_bounded_outputs_cps" >::
      test_read_output_datum_field_uses_bounded_outputs_cps;
    "test_read_output_datum_field_without_bounds_keeps_recursive_cps" >::
      test_read_output_datum_field_without_bounds_keeps_recursive_cps;
    "test_read_input_datum_field_uses_bounded_inputs_cps" >::
      test_read_input_datum_field_uses_bounded_inputs_cps;
    "test_read_input_datum_field_without_bounds_keeps_recursive_cps" >::
      test_read_input_datum_field_without_bounds_keeps_recursive_cps;
    "test_read_reference_input_datum_field_uses_bounded_reference_inputs_cps" >::
      test_read_reference_input_datum_field_uses_bounded_reference_inputs_cps;
    "test_read_reference_input_datum_field_without_bounds_keeps_recursive_cps" >::
      test_read_reference_input_datum_field_without_bounds_keeps_recursive_cps;
    "test_read_reference_input_datum_field_data_uses_bounded_reference_inputs_cps" >::
      test_read_reference_input_datum_field_data_uses_bounded_reference_inputs_cps;
    "test_read_reference_input_datum_field_data_without_bounds_keeps_recursive_cps" >::
      test_read_reference_input_datum_field_data_without_bounds_keeps_recursive_cps;
    "test_nested_perform_keeps_linkage_accumulator_unwrapped_cps" >::
      test_nested_perform_keeps_linkage_accumulator_unwrapped_cps;
    "test_vc_sum_output_value_of_asset_bounded_cps" >::
      test_vc_sum_output_value_of_asset_bounded_cps;
    "test_vc_sum_output_value_of_asset_unbounded_cps" >::
      test_vc_sum_output_value_of_asset_unbounded_cps;
    "test_vc_sum_reference_input_value_of_asset_cps" >::
      test_vc_sum_reference_input_value_of_asset_cps;
    "test_vc_side_lovelace_sums_bounded_cps" >::
      test_vc_side_lovelace_sums_bounded_cps;
    "test_vc_side_lovelace_sums_unbounded_cps" >::
      test_vc_side_lovelace_sums_unbounded_cps;
    "test_vc_count_side_at_script_with_asset_bounded_cps" >::
      test_vc_count_side_at_script_with_asset_bounded_cps;
    "test_vc_count_side_at_script_with_asset_unbounded_cps" >::
      test_vc_count_side_at_script_with_asset_unbounded_cps;
    "test_vc_count_inputs_at_script_with_asset_bounded_cps" >::
      test_vc_count_inputs_at_script_with_asset_bounded_cps;
    "test_vc_count_output_assets_bounded_cps" >::
      test_vc_count_output_assets_bounded_cps;
    "test_vc_count_output_assets_unbounded_cps" >::
      test_vc_count_output_assets_unbounded_cps;
    "test_vc_count_input_and_mint_assets_bounded_cps" >::
      test_vc_count_input_and_mint_assets_bounded_cps;
    "test_vc_nth_input_asset_runtime_index_cps" >::
      test_vc_nth_input_asset_runtime_index_cps;
    "test_vc_nth_output_asset_runtime_index_cps" >::
      test_vc_nth_output_asset_runtime_index_cps;
    "test_vc_compile_sum_output_value_of_asset" >::
      test_vc_compile_sum_output_value_of_asset;
    "test_vc_compile_sum_output_lovelace_empty_keys" >::
      test_vc_compile_sum_output_lovelace_empty_keys;
    "test_vc_compile_sum_reference_input_value_of_asset" >::
      test_vc_compile_sum_reference_input_value_of_asset;
    "test_vc_compile_sum_reference_input_lovelace_empty_keys" >::
      test_vc_compile_sum_reference_input_lovelace_empty_keys;
    "test_vc_compile_sum_input_lovelace" >::
      test_vc_compile_sum_input_lovelace;
    "test_vc_compile_sum_output_lovelace" >::
      test_vc_compile_sum_output_lovelace;
    "test_vc_compile_count_outputs_at_script_with_asset" >::
      test_vc_compile_count_outputs_at_script_with_asset;
    "test_vc_compile_count_inputs_at_script_with_asset" >::
      test_vc_compile_count_inputs_at_script_with_asset;
    "test_vc_compile_count_output_assets" >::
      test_vc_compile_count_output_assets;
    "test_vc_compile_count_input_assets" >::
      test_vc_compile_count_input_assets;
    "test_vc_compile_count_mint_assets" >::
      test_vc_compile_count_mint_assets;
    "test_vc_compile_value_of_nth_input_asset" >::
      test_vc_compile_value_of_nth_input_asset;
    "test_vc_compile_value_of_nth_output_asset" >::
      test_vc_compile_value_of_nth_output_asset;
    "test_pi_nth_output_asset_concrete_value" >::
      test_pi_nth_output_asset_concrete_value;
    "test_pi_nth_output_asset_fail_closed" >::
      test_pi_nth_output_asset_fail_closed;
    "test_pi_nth_input_asset_concrete_value" >::
      test_pi_nth_input_asset_concrete_value;
    "test_tc_at_or_before_boundary_ticks" >::
      test_tc_at_or_before_boundary_ticks;
    "test_tc_strict_vs_inclusive_one_tick" >::
      test_tc_strict_vs_inclusive_one_tick;
    "test_tc_infinite_upper_bound_fail_closed" >::
      test_tc_infinite_upper_bound_fail_closed;
    "test_tc_strict_fence_infinite_corner_fail_closed" >::
      test_tc_strict_fence_infinite_corner_fail_closed;
    "test_tc_literal_bound_fence" >::
      test_tc_literal_bound_fence;
    "test_tc_fence_cps_shape" >::
      test_tc_fence_cps_shape;
    "test_tc_fence_reject_is_located" >::
      test_tc_fence_reject_is_located;
    "test_tc_malformed_bound_located" >::
      test_tc_malformed_bound_located;
    "test_tc_missing_bound_parse_error" >::
      test_tc_missing_bound_parse_error;
    "test_tc_call_misuse_located" >::
      test_tc_call_misuse_located;
    "test_tc_valid_to_readable_endpoint" >::
      test_tc_valid_to_readable_endpoint;
    "test_vc_located_diagnostics" >:: test_vc_located_diagnostics;
    "test_ic_own_script_credential_spending_cps" >::
      test_ic_own_script_credential_spending_cps;
    "test_ic_own_script_identity_minting_cps" >::
      test_ic_own_script_identity_minting_cps;
    "test_ic_own_script_identity_rewarding_cps" >::
      test_ic_own_script_identity_rewarding_cps;
    "test_ic_own_script_hash_spending_cps" >::
      test_ic_own_script_hash_spending_cps;
    "test_ic_script_credential_equals_cps" >::
      test_ic_script_credential_equals_cps;
    "test_ic_count_tx_outputs_at_own_script_cps" >::
      test_ic_count_tx_outputs_at_own_script_cps;
    "test_ic_value_paid_to_own_script_cps" >::
      test_ic_value_paid_to_own_script_cps;
    "test_ic_compile_spending_identity_surface" >::
      test_ic_compile_spending_identity_surface;
    "test_ic_compile_minting_identity_surface" >::
      test_ic_compile_minting_identity_surface;
    "test_ic_compile_rewarding_identity_surface" >::
      test_ic_compile_rewarding_identity_surface;
    "test_ic_located_diagnostics" >:: test_ic_located_diagnostics;
    "test_mc_word_mod_lowers_to_pmod_cps" >::
      test_mc_word_mod_lowers_to_pmod_cps;
    "test_mc_glyph_div_and_mul_lower_to_pdiv_pmul_cps" >::
      test_mc_glyph_div_and_mul_lower_to_pdiv_pmul_cps;
    "test_mc_word_and_function_mod_identical_uplc" >::
      test_mc_word_and_function_mod_identical_uplc;
    "test_mc_mul_value_datum_times_ws_constant" >::
      test_mc_mul_value_datum_times_ws_constant;
    "test_mod_sign_follows_divisor" >:: test_mod_sign_follows_divisor;
    "test_mod_negative_divisor" >:: test_mod_negative_divisor;
    "test_mod_positive_case" >:: test_mod_positive_case;
    "test_div_truncates_toward_zero_negative_dividend" >::
      test_div_truncates_toward_zero_negative_dividend;
    "test_div_truncates_toward_zero_negative_divisor" >::
      test_div_truncates_toward_zero_negative_divisor;
    "test_div_positive_case" >:: test_div_positive_case;
    "test_mc_runtime_div_by_zero_fails_closed" >::
      test_mc_runtime_div_by_zero_fails_closed;
    "test_mc_runtime_mod_by_zero_fails_closed" >::
      test_mc_runtime_mod_by_zero_fails_closed;
    "test_mc_mod_constant_route_evaluates" >::
      test_mc_mod_constant_route_evaluates;
    "test_mc_mod_in_condition_evaluates" >::
      test_mc_mod_in_condition_evaluates;
    "test_xr_rewarding_policy_accepts_claimed_reward" >::
      test_xr_rewarding_policy_accepts_claimed_reward;

    (* R4-MO census class (map operations): keyed datum-map probes —
       value-level accept/reject on concrete V3 Data, the strict
       fail-closed miss, and the located malformed-use diagnostics. *)
    "test_mo_price_map_accepts_concrete_entries" >::
      test_mo_price_map_accepts_concrete_entries;
    "test_mo_price_map_rejects_below_floor" >::
      test_mo_price_map_rejects_below_floor;
    "test_mo_price_map_rejects_stale_timestamp" >::
      test_mo_price_map_rejects_stale_timestamp;
    "test_mo_price_map_rejects_forbidden_key" >::
      test_mo_price_map_rejects_forbidden_key;
    "test_mo_price_map_rejects_wrong_entry_count" >::
      test_mo_price_map_rejects_wrong_entry_count;
    "test_mo_strict_lookup_fails_closed_on_missing_key" >::
      test_mo_strict_lookup_fails_closed_on_missing_key;
    "test_mo_mint_shape_accepts_single_token_policy" >::
      test_mo_mint_shape_accepts_single_token_policy;
    "test_mo_mint_shape_rejects_second_token" >::
      test_mo_mint_shape_rejects_second_token;
    "test_mo_mint_shape_rejects_zero_quantity" >::
      test_mo_mint_shape_rejects_zero_quantity;
    "test_mo_empty_map_law" >:: test_mo_empty_map_law;
    "test_mo_empty_map_rejects_on_singleton" >::
      test_mo_empty_map_rejects_on_singleton;
    "test_mo_strict_unwrap_faults_on_non_integer" >::
      test_mo_strict_unwrap_faults_on_non_integer;
    "test_mo_map_probe_misuse_located" >::
      test_mo_map_probe_misuse_located;
    "test_xr_rewarding_policy_rejects_unclaimed_reward" >::
      test_xr_rewarding_policy_rejects_unclaimed_reward;
    "test_xr_rewarding_policy_rejects_other_recipient" >::
      test_xr_rewarding_policy_rejects_other_recipient;
    "test_xr_rewarding_policy_rejects_below_floor" >::
      test_xr_rewarding_policy_rejects_below_floor;
    "test_xr_rewarding_program_on_spending_fixture_rejects" >::
      test_xr_rewarding_program_on_spending_fixture_rejects;
    "test_xr_rewarding_preamble_arity_fail_closed" >::
      test_xr_rewarding_preamble_arity_fail_closed;
    "test_xr_spending_program_on_rewarding_fixture_rejects" >::
      test_xr_spending_program_on_rewarding_fixture_rejects;
    "test_xr_withdrawal_lovelace_sums_and_missing_key_is_zero" >::
      test_xr_withdrawal_lovelace_sums_and_missing_key_is_zero;
    "test_xr_stake_key_predicate_composition" >::
      test_xr_stake_key_predicate_composition;
    "test_xr_reward_credential_rewarding_cps" >::
      test_xr_reward_credential_rewarding_cps;
    "test_xr_withdrawals_probes_cps" >::
      test_xr_withdrawals_probes_cps;
    "test_xr_reward_credential_wrong_purpose_located" >::
      test_xr_reward_credential_wrong_purpose_located;
    "test_xr_preamble_s02a_terror_strings" >::
      test_xr_preamble_s02a_terror_strings;
    "test_xr_withdrawals_probe_misuse_located" >::
      test_xr_withdrawals_probe_misuse_located;
    "test_r4cl_total_counts_value_matrix" >::
      test_r4cl_total_counts_value_matrix;
    "test_r4cl_exactly_one_total_output_reject_leg" >::
      test_r4cl_exactly_one_total_output_reject_leg;
    "test_r4cl_count_non_list_field_fails_closed" >::
      test_r4cl_count_non_list_field_fails_closed;
    "test_r4cl_total_count_codegen_elements_uninspected" >::
      test_r4cl_total_count_codegen_elements_uninspected;
    "test_r4cl_total_count_misuse_located" >::
      test_r4cl_total_count_misuse_located;
    "test_co_omitted_nested_window_presence_semantics" >::
      test_co_omitted_nested_window_presence_semantics;
    "test_co_omitted_nested_window_inverted_semantics" >::
      test_co_omitted_nested_window_inverted_semantics;
    "test_co_lock_form_omission_gate_semantics" >::
      test_co_lock_form_omission_gate_semantics;
    "test_co_lock_form_emits_source_map" >::
      test_co_lock_form_emits_source_map;
    "test_co_root_payload_tag_independent_semantics" >::
      test_co_root_payload_tag_independent_semantics;
    "test_co_root_redeemer_refuses_before_runtime" >::
      test_co_root_redeemer_refuses_before_runtime;
    "test_mcm_mint_policy_accepts_exact_mint" >::
      test_mcm_mint_policy_accepts_exact_mint;
    "test_mcm_mint_policy_rejects_wrong_quantity" >::
      test_mcm_mint_policy_rejects_wrong_quantity;
    "test_mcm_mint_policy_rejects_other_asset_name" >::
      test_mcm_mint_policy_rejects_other_asset_name;
    "test_mcm_mint_policy_rejects_extra_asset_class" >::
      test_mcm_mint_policy_rejects_extra_asset_class;
    "test_mcm_mint_policy_rejects_burn" >::
      test_mcm_mint_policy_rejects_burn;
    "test_mcm_identity_leg_accepts_declared_policy" >::
      test_mcm_identity_leg_accepts_declared_policy;
    "test_mcm_identity_leg_rejects_other_policy" >::
      test_mcm_identity_leg_rejects_other_policy;
    "test_mcm_policy_on_spending_fixture_rejects" >::
      test_mcm_policy_on_spending_fixture_rejects;
    "test_mcm_preamble_arity_fail_closed" >::
      test_mcm_preamble_arity_fail_closed;
    "test_mcm_preamble_extra_field_fail_closed" >::
      test_mcm_preamble_extra_field_fail_closed;
    "test_mcm_preamble_non_bytestring_payload_fail_closed" >::
      test_mcm_preamble_non_bytestring_payload_fail_closed;
    "test_mcm_preamble_wrong_tag_fail_closed" >::
      test_mcm_preamble_wrong_tag_fail_closed;
    "test_mcm_spending_program_on_minting_fixture_rejects" >::
      test_mcm_spending_program_on_minting_fixture_rejects;
    "test_mcm_preamble_s02a_terror_strings" >::
      test_mcm_preamble_s02a_terror_strings;
    "test_mcm_current_policy_id_wrong_purpose_located" >::
      test_mcm_current_policy_id_wrong_purpose_located;
    "test_mcm_scriptinfo_family_gate_located" >::
      test_mcm_scriptinfo_family_gate_located;
    "test_mcm_gate_own_purpose_still_compiles" >::
      test_mcm_gate_own_purpose_still_compiles;
    "test_r4mv_census_accepts_exact_two_names" >::
      test_r4mv_census_accepts_exact_two_names;
    "test_r4mv_census_rejects_foreign_policy_entry" >::
      test_r4mv_census_rejects_foreign_policy_entry;
    "test_r4mv_census_rejects_deviating_count" >::
      test_r4mv_census_rejects_deviating_count;
    "test_r4mv_census_absent_policy_reads_zero" >::
      test_r4mv_census_absent_policy_reads_zero;
    "test_r4mv_census_counts_burn_entries" >::
      test_r4mv_census_counts_burn_entries;
    "test_r4mv_census_usage_refusals_located" >::
      test_r4mv_census_usage_refusals_located;
    "test_xc_cert_policy_accepts_sanctioned_registration" >::
      test_xc_cert_policy_accepts_sanctioned_registration;
    "test_xc_cert_policy_rejects_wrong_index" >::
      test_xc_cert_policy_rejects_wrong_index;
    "test_xc_cert_policy_rejects_deregistration" >::
      test_xc_cert_policy_rejects_deregistration;
    "test_xc_cert_policy_rejects_foreign_key" >::
      test_xc_cert_policy_rejects_foreign_key;
    "test_xc_vote_policy_accepts_declared_committee_member" >::
      test_xc_vote_policy_accepts_declared_committee_member;
    "test_xc_vote_policy_rejects_drep_voter" >::
      test_xc_vote_policy_rejects_drep_voter;
    "test_xc_vote_policy_rejects_other_committee_member" >::
      test_xc_vote_policy_rejects_other_committee_member;
    "test_xc_prop_policy_accepts_sanctioned_proposal" >::
      test_xc_prop_policy_accepts_sanctioned_proposal;
    "test_xc_prop_policy_rejects_below_floor_deposit" >::
      test_xc_prop_policy_rejects_below_floor_deposit;
    "test_xc_prop_policy_rejects_wrong_action" >::
      test_xc_prop_policy_rejects_wrong_action;
    "test_xc_prop_policy_rejects_wrong_index" >::
      test_xc_prop_policy_rejects_wrong_index;
    "test_xc_cert_program_on_spending_fixture_rejects" >::
      test_xc_cert_program_on_spending_fixture_rejects;
    "test_xc_vote_program_on_certifying_fixture_rejects" >::
      test_xc_vote_program_on_certifying_fixture_rejects;
    "test_xc_prop_program_on_voting_fixture_rejects" >::
      test_xc_prop_program_on_voting_fixture_rejects;
    "test_xc_cert_si_short_fields_reject" >::
      test_xc_cert_si_short_fields_reject;
    "test_xc_cert_si_non_integer_index_reject" >::
      test_xc_cert_si_non_integer_index_reject;
    "test_xc_vote_si_empty_fields_reject" >::
      test_xc_vote_si_empty_fields_reject;
    "test_xc_prop_si_long_fields_reject" >::
      test_xc_prop_si_long_fields_reject;
    "test_xc_prop_si_non_integer_index_reject" >::
      test_xc_prop_si_non_integer_index_reject;
    "test_xc_preamble_s02a_terror_strings" >::
      test_xc_preamble_s02a_terror_strings;
    "test_xc_cert_names_wrong_purpose_located" >::
      test_xc_cert_names_wrong_purpose_located;
    "test_xc_voter_name_wrong_purpose_located" >::
      test_xc_voter_name_wrong_purpose_located;
    "test_xc_proposal_names_wrong_purpose_located" >::
      test_xc_proposal_names_wrong_purpose_located;
    "test_xc_own_purpose_policies_still_compile" >::
      test_xc_own_purpose_policies_still_compile;
    "SP fee-lock accepts the applied sidecar value" >::
      test_sp_fee_lock_accepts_applied_value;
    "SP fee-lock rejects a different sidecar value" >::
      test_sp_fee_lock_rejects_other_value;
    "SP fee-lock reject is the policy's own reason" >::
      test_sp_fee_lock_reject_reason;
    "SP determinism: same sidecar byte-identical, hash-after-apply" >::
      test_sp_determinism_and_hash_after_apply;
    "SP applied instance ends with exactly the ctx binder" >::
      test_sp_applied_instance_is_one_binder;
    "SP two params apply in declaration order" >::
      test_sp_two_params_accept_in_declaration_order;
    "SP swapped sidecar order is a located refusal" >::
      test_sp_swapped_sidecar_refused_located;
    "SP constr param floor accepts at the applied value" >::
      test_sp_constr_param_floor_accepts;
    "SP constr param floor rejects below the applied value" >::
      test_sp_constr_param_below_floor_rejects;
    "SP no sidecar compiles the curried audit form with warning" >::
      test_sp_no_sidecar_is_audit_form;
    "SP program without the section has no params stamp" >::
      test_sp_program_without_section_has_no_params_stamp;
    "SP migrated samples pass the purpose validation" >::
      test_sp_samples_pass_purpose_validation;
    "SP per-parse isolation: params program does not contaminate a \
     later param-free compile" >::
      test_sp_batch_isolation_params_then_plain;
    "SP per-parse isolation: params program does not contaminate a \
     later Midnight parse" >::
      test_sp_batch_isolation_params_then_midnight;
    "R4RI ref-input census accepts 2 total / exactly 1 at config" >::
      test_r4ri_ref_count_accepts_exactly_one_at_config;
    "R4RI ref-input at-script count rejects the absent config script" >::
      test_r4ri_ref_count_at_script_rejects_absent_script;
    "R4RI ref-input census rejects an empty reference-input set" >::
      test_r4ri_ref_count_rejects_empty_reference_input_set;
    "R4RI pubkey reference inputs never count at the script probe" >::
      test_r4ri_ref_count_pubkey_reference_inputs_do_not_count_at_script;
    "R4RI declared REFERENCE-INPUTS OCCURS bound keeps the census value" >::
      test_r4ri_ref_count_bounded_declaration_compiles_and_evaluates;
    "R4RI ref-input probe usage refusals are located" >::
      test_r4ri_ref_count_usage_refusals_are_located;
  ]

let () =
  run_test_tt_main suite
