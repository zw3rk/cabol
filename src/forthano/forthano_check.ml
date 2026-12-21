(** Forthano static symbolic stack-effect verifier.

    Every word body is executed symbolically over typed data/return
    stacks. Branch/loop/fold joins must agree exactly; the return
    stack is invariant across branches, loop bodies and word exits;
    [ERROR] transitions to bottom [Unreachable] and unifies with any
    sibling. Direct [CASE] on a variant/enum pushes each arm's decoded
    payload. [OWN-POLICY] is purpose-gated to Minting here, because
    [Cardano_ir.validate] does not restrict [EScriptSubject]. *)
open Forthano_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

let lovelace_max = Z.of_string "45000000000000000"
let bps_max = Z.of_string "10000"
let max_depth = 64
let fold_bit_cap = 256

type arm_info = {
  ai_name : string;
  ai_lower : string;
  ai_tag : int;
  ai_fields : (string * fty) list; (** (field lower, type) *)
}

type type_info = {
  ti_name : string;
  ti_lower : string;
  ti_kind : decl_kind;
  ti_tag : int;
  ti_fields : (string * fty) list;
  ti_arms : arm_info list;
}

type word_info = {
  wi_lower : string;
  wi_in : fty list;
  wi_out : fty list;
  wi_def : word_def option;
}

type t = {
  ck_prog : program;
  ck_types : (string, type_info) Hashtbl.t;
  ck_words : (string, word_info) Hashtbl.t;
  ck_params : (string * fty * span) list;
  ck_purpose : purpose option;
  ck_entry_word : string option;
  ck_projections : (string * (string * int * fty) list) list ref;
  ck_enum_lits : (string * (string * int)) list ref;
}

let find_type t ln = Hashtbl.find_opt t.ck_types ln

let word_info_of t ln = Hashtbl.find_opt t.ck_words ln

let projection_candidates t field_lower =
  match List.assoc_opt field_lower !(t.ck_projections) with
  | Some xs -> xs
  | None -> []

let rec wire_ty_of t = function
  | FInt | FLov | FBps -> IR.TInt
  | FPosix -> IR.TPosixTime
  | FBool -> IR.TBool
  | FBytes -> IR.TBytes
  | FPkh | FPolicy | FScriptHash -> IR.THash28
  | FHash32 -> IR.THash32
  | FAsset -> IR.TAssetName
  | FData -> IR.TOpaqueData
  | FUnit -> IR.TUnit
  | FList e -> IR.TList (wire_ty_of t e)
  | FMap (k, v) -> IR.TMap { key = wire_ty_of t k; value = wire_ty_of t v }
  | FNamed ln -> (
      match find_type t ln with
      | None -> IR.TOpaqueData
      | Some i -> (
          match i.ti_kind with
          | Record_kind ->
              IR.TRecord
                { name = i.ti_name; constr_tag = i.ti_tag;
                  arity = IR.Exact_arity;
                  fields =
                    List.map (fun (n, ft) -> (mangle_id n, wire_ty_of t ft)) i.ti_fields }
          | Variant_kind | Enum_kind ->
              IR.TVariant
                { name = i.ti_name;
                  arms =
                    List.map
                      (fun a ->
                        { IR.arm_tag = a.ai_tag; arm_name = mangle_id a.ai_name;
                          arm_fields =
                            List.map (fun (n, ft) -> (mangle_id n, wire_ty_of t ft))
                              a.ai_fields })
                      i.ti_arms }))

(** Fixed-effect primitive words (ambient ledger context: no [tx] slot).
    [AND]/[OR] are eager: both operands are already on the stack. *)
let prim_effect = function
  | "signed-by?" -> Some ([ FPkh ], [ FBool ])
  | "paid-to" -> Some ([ FPkh ], [ FLov ])
  | "paid-to-script" -> Some ([ FScriptHash ], [ FLov ])
  | "starts-after?" -> Some ([ FPosix ], [ FBool ])
  | "starts-at-or-after?" -> Some ([ FPosix ], [ FBool ])
  | "ends-before?" -> Some ([ FPosix ], [ FBool ])
  | "ends-at-or-before?" -> Some ([ FPosix ], [ FBool ])
  | "own-policy" -> Some ([], [ FPolicy ])
  | "own-script-hash" -> Some ([], [ FScriptHash ])
  | "own-tx-out-ref" -> Some ([], [ FData ])
  | "tx-inputs" | "tx-ref-inputs" | "tx-outputs" | "tx-certs"
  | "tx-proposals" ->
      Some ([], [ FList FData ])
  | "tx-signatories" -> Some ([], [ FList FBytes ])
  | "tx-mint" ->
      Some ([], [ FMap (FBytes, FMap (FBytes, FInt)) ])
  | "tx-withdrawals" -> Some ([], [ FMap (FData, FInt) ])
  | "tx-votes" | "tx-redeemers" -> Some ([], [ FMap (FData, FData) ])
  | "tx-datums" -> Some ([], [ FMap (FHash32, FData) ])
  | "tx-fee" -> Some ([], [ FLov ])
  | "tx-id" -> Some ([], [ FHash32 ])
  | "mint-qty" -> Some ([ FPolicy; FAsset ], [ FInt ])
  | "value-qty" ->
      Some ([ FMap (FBytes, FMap (FBytes, FInt)); FPolicy; FAsset ], [ FInt ])
  | "value-lovelace" ->
      Some ([ FMap (FBytes, FMap (FBytes, FInt)) ], [ FLov ])
  | "constr" -> Some ([ FInt; FList FData ], [ FData ])
  | "data-kind" -> Some ([ FData ], [ FInt ])
  | "verify-sig" -> Some ([ FBytes; FBytes; FBytes ], [ FBool ])
  | "blake2b-224" | "blake2b-256" | "sha2-256" | "sha3-256" | "keccak-256"
  | "ripemd160" ->
      Some ([ FBytes ], [ FBytes ])
  | "lov>int" -> Some ([ FLov ], [ FInt ])
  | "int>lov" -> Some ([ FInt ], [ FLov ])
  | "bps>int" -> Some ([ FBps ], [ FInt ])
  | "int>bps" -> Some ([ FInt ], [ FBps ])
  | "posix>int" -> Some ([ FPosix ], [ FInt ])
  | "int>posix" -> Some ([ FInt ], [ FPosix ])
  | "pkh>bytes" -> Some ([ FPkh ], [ FBytes ])
  | "policy>bytes" -> Some ([ FPolicy ], [ FBytes ])
  | "asset>bytes" -> Some ([ FAsset ], [ FBytes ])
  | "hash32>bytes" -> Some ([ FHash32 ], [ FBytes ])
  | "script-hash>bytes" -> Some ([ FScriptHash ], [ FBytes ])
  | "bytes>pkh" -> Some ([ FBytes ], [ FPkh ])
  | "out-lovelace" -> Some ([ FData ], [ FLov ])
  | "out-pays-pkh?" -> Some ([ FPkh; FData ], [ FBool ])
  | "out-pays-script?" -> Some ([ FScriptHash; FData ], [ FBool ])
  | "out-script-hash" -> Some ([ FData ], [ FScriptHash ])
  | "out-payment-pkh" -> Some ([ FData ], [ FBytes ])
  | "out-asset-qty" -> Some ([ FPolicy; FAsset; FData ], [ FInt ])
  | "out-inline-datum" -> Some ([ FData ], [ FData ])
  | "unconstr-tag" -> Some ([ FData ], [ FInt ])
  | "unconstr-fields" -> Some ([ FData ], [ FList FData ])
  | "list-nth-data" -> Some ([ FList FData; FInt ], [ FData ])
  | "idata" -> Some ([ FInt ], [ FData ])
  | "bdata" -> Some ([ FBytes ], [ FData ])
  | "unidata" -> Some ([ FData ], [ FInt ])
  | "unbdata" -> Some ([ FData ], [ FBytes ])
  | "in-out-ref" -> Some ([ FData ], [ FData ])
  | "in-output" -> Some ([ FData ], [ FData ])
  | _ -> None

let fixed_effect t ln =
  match prim_effect ln with
  | Some _ as e -> e
  | None -> (
      match List.assoc_opt ln (t.ck_params |> List.map (fun (n, ty, _) -> (n, ty))) with
      | Some ty -> Some ([], [ ty ])
      | None -> (
          match List.assoc_opt ln !(t.ck_enum_lits) with
          | Some (type_lower, _) -> Some ([], [ FNamed type_lower ])
          | None -> (
              match word_info_of t ln with
              | Some wi -> Some (wi.wi_in, wi.wi_out)
              | None -> None)))

let is_juggling = function
  | "dup" | "drop" | "swap" | "over" | "rot" | "-rot" | "nip" | "tuck"
  | "2dup" | "2drop" | "2swap" ->
      true
  | _ -> false

let is_special_word = function
  | "error" | "verify" | "i" | "elem" | "idx" | ">r" | "r>" | "r@"
  | "+" | "-" | "*" | "/" | "mod" | "*/" | "=" | "<>" | "<" | ">" | "<="
  | ">=" | "0=" | "and" | "or" | "xor" | "invert" | "not" ->
      true
  | _ -> false

let is_reserved ln =
  starts_with ln "cir_" || starts_with ln "cirjoin_" || starts_with ln "fr_"
  || starts_with ln "frth_" || starts_with ln "frth$" || starts_with ln "forthano$"

let equal_fty a b = a = b

let fty_is_intlike = function FInt | FLov | FBps | FPosix -> true | _ -> false

let fty_is_byteslike = function
  | FBytes | FPkh | FPolicy | FHash32 | FScriptHash | FAsset -> true
  | _ -> false

let string_of_fty = function
  | FInt -> "int"
  | FLov -> "lov"
  | FBps -> "bps"
  | FPosix -> "posix"
  | FBool -> "bool"
  | FBytes -> "bytes"
  | FPkh -> "pkh"
  | FPolicy -> "policy"
  | FAsset -> "asset"
  | FHash32 -> "hash32"
  | FScriptHash -> "script-hash"
  | FData -> "data"
  | FUnit -> "unit"
  | FList _ -> "list<...>"
  | FMap _ -> "map<...>"
  | FNamed n -> n

(* ---------- symbolic execution ---------- *)

type slot = S_ty of fty | S_intlit of Z.t | S_hex of bytes

type state = {
  st_stack : slot list; (** bottom .. top *)
  st_ret : slot list;
  st_loop : int;
  st_folds : fty list; (** element types, innermost first *)
}

type ctx = {
  diags : D.t list ref;
  depth_diag_done : bool ref;
  purpose : purpose option;
  cur_word : string ref;
}

let diag ctx code msg sp =
  ctx.diags :=
    D.error ~code ~message:msg ~primary:sp ~origin:D.Typing
      ~language_id:"forthano" ()
    :: !(ctx.diags)

(* Wave P1: diagnostic with optional [~help] / [~related]. *)
let diag_ex ?help ?related ctx code msg sp =
  ctx.diags :=
    D.error ~code ~message:msg ~primary:sp ?help ?related ~origin:D.Typing
      ~language_id:"forthano" ()
    :: !(ctx.diags)

let suggest = Cabol_backend.Diagnostic_suggest.format_unknown

let check_bounds ctx expected z sp =
  match expected with
  | FLov when Z.compare z Z.zero < 0 || Z.compare z lovelace_max > 0 ->
      diag ctx "FRTH-E-RANGE"
        "lovelace literal out of range (0 .. 45000000000000000)" sp
  | FBps when Z.compare z Z.zero < 0 || Z.compare z bps_max > 0 ->
      diag ctx "FRTH-E-RANGE" "bps literal out of range (0 .. 10000)" sp
  | _ -> ()

let check_hex_len ctx expected b sp =
  let len = Bytes.length b in
  let bad want =
    diag ctx "FRTH-E-LEN"
      (Printf.sprintf "hex literal is %d bytes, %s slot needs %s" len
         (string_of_fty expected) want) sp
  in
  match expected with
  | FPkh | FPolicy | FScriptHash -> if len <> 28 then bad "exactly 28"
  | FHash32 -> if len <> 32 then bad "exactly 32"
  | FAsset -> if len > 32 then bad "at most 32"
  | _ -> ()

(** Resolve an actual slot against an expected nominal type (literal
    slots adapt with range/length checks; concrete mixing is refused). *)
let resolve ctx expected actual sp =
  match actual with
  | S_intlit z ->
      if fty_is_intlike expected then check_bounds ctx expected z sp
      else
        diag ctx "FRTH-E-TYPE"
          (Printf.sprintf "integer literal cannot fill %s slot"
             (string_of_fty expected)) sp;
      expected
  | S_hex b ->
      if fty_is_byteslike expected then check_hex_len ctx expected b sp
      else
        diag ctx "FRTH-E-TYPE"
          (Printf.sprintf "hex literal cannot fill %s slot"
             (string_of_fty expected)) sp;
      expected
  | S_ty a ->
      if not (equal_fty a expected) then
        diag ctx "FRTH-E-TYPE-MIX"
          (Printf.sprintf "type mismatch: expected %s, found %s (explicit conversion needed)"
             (string_of_fty expected) (string_of_fty a)) sp;
      expected

let string_of_slot = function
  | S_ty t -> string_of_fty t
  | S_intlit z -> Z.to_string z
  | S_hex _ -> "bytes"

let string_of_stack slots =
  "[" ^ String.concat " " (List.map string_of_slot slots) ^ "]"

(** Declared [( in -- out )] picture from the word definition,
    preserving the user's original slot spellings. *)
let picture_of_effect eff =
  "( " ^ String.concat " " (List.map fst eff.eff_in) ^ " -- "
  ^ String.concat " " (List.map fst eff.eff_out) ^ " )"

let join_slots ctx a b sp what =
  let mismatch () =
    diag ctx "FRTH-E-BRANCH"
      (Printf.sprintf "%s branches disagree on a stack slot: %s vs %s"
         what (string_of_slot a) (string_of_slot b)) sp;
    None
  in
  match (a, b) with
  | S_intlit x, S_intlit y ->
      if Z.equal x y then Some (S_intlit x) else Some (S_ty FInt)
  | S_intlit z, S_ty t | S_ty t, S_intlit z ->
      if fty_is_intlike t then (check_bounds ctx t z sp; Some (S_ty t))
      else mismatch ()
  | S_hex h, S_ty t | S_ty t, S_hex h ->
      if fty_is_byteslike t then (check_hex_len ctx t h sp; Some (S_ty t))
      else mismatch ()
  | S_hex h1, S_hex h2 ->
      if Bytes.equal h1 h2 then Some (S_hex h1) else Some (S_ty FBytes)
  | S_ty x, S_ty y -> if equal_fty x y then Some (S_ty x) else mismatch ()
  | _ -> mismatch ()

let join_slot_lists ctx what a b sp =
  if List.length a <> List.length b then begin
    diag ctx "FRTH-E-BRANCH"
      (Printf.sprintf "%s branches leave different stack depths (%d vs %d): %s vs %s"
         what (List.length a) (List.length b) (string_of_stack a) (string_of_stack b)) sp;
    a
  end else begin
    let rec go acc = function
      | [], [] -> List.rev acc
      | x :: xs, y :: ys -> (
          match join_slots ctx x y sp what with
          | Some s -> go (s :: acc) (xs, ys)
          | None -> go (x :: acc) (xs, ys))
      | _ -> List.rev acc
    in
    go [] (a, b)
  end

let join_states ctx what a_state b_state sp =
  match (a_state, b_state) with
  | None, x -> x
  | x, None -> x
  | Some a, Some b ->
      if List.length a.st_ret <> List.length b.st_ret then
        diag ctx "FRTH-E-RSTACK"
          (Printf.sprintf "%s branches disagree on return-stack depth" what) sp;
      Some
        { a with
          st_stack = join_slot_lists ctx what a.st_stack b.st_stack sp;
          st_ret =
            (let rec go acc = function
               | [], [] -> List.rev acc
               | x :: xs, y :: ys -> (
                   match join_slots ctx x y sp what with
                   | Some s -> go (s :: acc) (xs, ys)
                   | None ->
                       diag ctx "FRTH-E-RSTACK"
                         (Printf.sprintf "%s branches disagree on a return-stack slot" what) sp;
                       go (x :: acc) (xs, ys))
               | _ -> a.st_ret
             in
             go [] (a.st_ret, b.st_ret)) }

let stack_take ctx st n sp what =
  let len = List.length st in
  if len < n then begin
    diag ctx "FRTH-E-UNDERFLOW"
      (Printf.sprintf "%s needs %d stack item(s), %d present: stack %s"
         what n len (string_of_stack st)) sp;
    ([], List.init n (fun _ -> S_ty FInt))
  end else begin
    let rec split k xs disordered =
      if k = 0 then (List.rev disordered, xs)
      else
        match xs with
        | [] -> (List.rev disordered, [])
        | x :: rest -> split (k - 1) rest (x :: disordered)
    in
    (* st is bottom..top; take from the end *)
    let rev = List.rev st in
    let (taken_rev, rest_rev) = split n rev [] in
    (List.rev rest_rev, List.rev taken_rev)
  end

let push_slots ctx st_state slots sp =
  let st = st_state.st_stack @ slots in
  if List.length st > max_depth && not !(ctx.depth_diag_done) then begin
    ctx.depth_diag_done := true;
    diag ctx "FRTH-E-DEPTH" "symbolic stack exceeds 64 slots" sp
  end;
  { st_state with st_stack = st }

let pop_expect ctx st_state expected sp what =
  let (base, taken) = stack_take ctx st_state.st_stack (List.length expected) sp what in
  let resolved =
    List.map2 (fun e a -> resolve ctx e a sp) expected taken
  in
  ({ st_state with st_stack = base }, resolved)

let pop_any ctx st_state n sp what =
  let (base, taken) = stack_take ctx st_state.st_stack n sp what in
  ({ st_state with st_stack = base }, taken)

let peek_slot ctx st_state sp what =
  match List.rev st_state.st_stack with
  | [] ->
      diag ctx "FRTH-E-UNDERFLOW" (what ^ " needs a non-empty stack: stack []") sp;
      S_ty FInt
  | x :: _ -> x

let nominal_of_slot = function
  | S_ty t -> Some t
  | _ -> None

let bits_ok z = Z.numbits z <= fold_bit_cap

let intlike_result ctx a b sp op =
  (* Nominal result slot for a binary int-like op on slots a (below) b.
     Literal division by zero is diagnosed once by the caller. *)
  match (a, b) with
  | S_intlit x, S_intlit y ->
      if not (bits_ok x && bits_ok y) then S_ty FInt
      else begin
        let r =
          match op with
          | "+" -> Z.add x y
          | "-" -> Z.sub x y
          | "*" -> Z.mul x y
          | "/" -> if Z.equal y Z.zero then Z.zero else Z.div x y
          | "mod" -> if Z.equal y Z.zero then Z.zero else Z.rem x y
          | _ -> Z.zero
        in
        if bits_ok r then S_intlit r else S_ty FInt
      end
  | S_intlit z, S_ty t | S_ty t, S_intlit z ->
      if fty_is_intlike t then begin
        check_bounds ctx t z sp;
        S_ty t
      end else begin
        diag ctx "FRTH-E-TYPE-MIX"
          (Printf.sprintf "%s needs integer-like operands" op) sp;
        S_ty FInt
      end
  | S_ty x, S_ty y ->
      if equal_fty x y && fty_is_intlike x then S_ty x
      else begin
        diag ctx "FRTH-E-TYPE-MIX"
          (Printf.sprintf "%s needs operands of one nominal integer type (found %s and %s)"
             op (string_of_fty x) (string_of_fty y)) sp;
        S_ty x
      end
  | _ ->
      diag ctx "FRTH-E-TYPE-MIX"
        (Printf.sprintf "%s needs integer-like operands" op) sp;
      S_ty FInt

let rec exec_seq ctx t st_state stmts =
  match st_state with
  | None -> None
  | Some st ->
      List.fold_left
        (fun acc stmt ->
          match acc with
          | None -> None
          | Some s -> exec_stmt ctx t s stmt)
        (Some st) stmts

and exec_stmt ctx t st stmt =
  match stmt.s_node with
  | S_int z -> Some (push_slots ctx st [ S_intlit z ] stmt.s_span)
  | S_bool b -> ignore b; Some (push_slots ctx st [ S_ty FBool ] stmt.s_span)
  | S_bytes b -> Some (push_slots ctx st [ S_hex b ] stmt.s_span)
  | S_if { then_body; else_body } ->
      let (st_in, _) = pop_expect ctx st [ FBool ] stmt.s_span "IF" in
      let then_out = exec_seq ctx t (Some st_in) then_body in
      let else_out = exec_seq ctx t (Some st_in) else_body in
      join_states ctx "IF" then_out else_out stmt.s_span
  | S_case { arms; default_body } -> exec_case ctx t st stmt arms default_body
  | S_do_loop { limit; body } -> exec_do ctx t st stmt limit body
  | S_fold { kind; body } -> exec_fold ctx t st stmt kind body
  | S_word w -> exec_word ctx t st w stmt.s_span

and exec_case ctx t st stmt arms default_body =
  let sp = stmt.s_span in
  let (st_base, scrut) = pop_any ctx st 1 sp "CASE" in
  let (ti, scrut_name) =
    match scrut with
    | [ S_ty (FNamed ln) ] -> (
        match find_type t ln with
        | Some ti when ti.ti_kind <> Record_kind -> (Some ti, ln)
        | _ ->
            diag ctx "FRTH-E-CASE"
              "CASE needs a variant/enum scrutinee on top of stack" sp;
            (None, ln))
    | _ ->
        diag ctx "FRTH-E-CASE"
          "CASE needs a variant/enum scrutinee on top of stack" sp;
        (None, "")
  in
  let _ = scrut_name in
  (match ti with
  | None -> Some st_base
  | Some ti ->
      let seen = ref [] in
      let outs = ref [] in
      List.iter
        (fun (arm_name, body, asp) ->
          let al = lower arm_name in
          (match List.find_opt (fun a -> a.ai_lower = al) ti.ti_arms with
          | None ->
              let msg, help = suggest ~kind:"arm" ~name:arm_name
                (List.map (fun a -> a.ai_name) ti.ti_arms) in
              diag_ex ctx "FRTH-E-CASE"
                (Printf.sprintf "%s for %s" msg ti.ti_name) asp ?help
          | Some arm ->
              if List.mem al !seen then
                diag ctx "FRTH-E-CASE" ("duplicate CASE arm " ^ arm_name) asp;
              seen := al :: !seen;
              let payload =
                List.map (fun (_, ft) -> S_ty ft) arm.ai_fields
              in
              if List.length st_base.st_stack + List.length payload > max_depth then
                diag ctx "FRTH-E-DEPTH" "symbolic stack exceeds 64 slots" asp;
              let arm_in = { st_base with st_stack = st_base.st_stack @ payload } in
              (match exec_seq ctx t (Some arm_in) body with
              | Some o -> outs := Some o :: !outs
              | None -> outs := None :: !outs)))
        arms;
      let missing =
        List.filter
          (fun a -> not (List.mem a.ai_lower !seen)) ti.ti_arms
      in
      (match default_body with
      | Some body ->
          if missing <> [] then begin
            match exec_seq ctx t (Some st_base) body with
            | Some o -> outs := Some o :: !outs
            | None -> outs := None :: !outs
          end else begin
            (* Exhaustive: default is dead; still check its words. *)
            ignore (exec_seq ctx t (Some st_base) body)
          end
      | None ->
          if missing <> [] then
            diag ctx "FRTH-E-CASE"
              (Printf.sprintf "CASE on %s is not exhaustive (missing %s)"
                 ti.ti_name
                 (String.concat ", "
                    (List.map (fun a -> a.ai_name) missing))) sp);
      (match !outs with
      | [] -> Some st_base
      | first :: rest ->
          List.fold_left
            (fun acc o -> join_states ctx "CASE" acc o sp) first rest))

and exec_do ctx t st stmt limit body =
  let sp = stmt.s_span in
  (match limit with
  | Lit_limit z ->
      if Z.compare z Z.zero < 0 || Z.compare z (Z.of_int 4096) > 0 then
        diag ctx "FRTH-E-UNBOUNDED"
          "DO limit must be within 0..4096 (0 executes zero iterations)" sp
  | Param_limit (wn, wsp) ->
      let ln = lower wn in
      (match List.assoc_opt ln (List.map (fun (n, ty, _) -> (n, ty)) t.ck_params) with
      | Some (FInt | FLov | FBps) -> ()
      | Some _ ->
          diag ctx "FRTH-E-TYPE" "DO limit parameter must be int-like" wsp
      | None ->
          diag ctx "FRTH-E-NAME"
            (Printf.sprintf "DO limit %s is not a PARAM" wn) wsp));
  let body_in = { st with st_loop = st.st_loop + 1 } in
  let join_loop entry out =
    if List.length out.st_ret <> List.length entry.st_ret then
      diag ctx "FRTH-E-RSTACK" "DO loop body must preserve return stack" sp;
    if List.length out.st_stack <> List.length entry.st_stack then
      diag ctx "FRTH-E-LOOP"
        (Printf.sprintf "DO loop body must be stack-invariant at the loop head: entry stack %s, loop-exit stack %s"
           (string_of_stack entry.st_stack) (string_of_stack out.st_stack)) sp;
    let joined_ret =
      if List.length out.st_ret = List.length entry.st_ret then begin
        let rec go acc = function
          | [], [] -> List.rev acc
          | x :: xs, y :: ys -> (
              match join_slots ctx x y sp "DO" with
              | Some s -> go (s :: acc) (xs, ys)
              | None ->
                  diag ctx "FRTH-E-RSTACK"
                    "DO loop body must preserve return-stack slots" sp;
                  go (x :: acc) (xs, ys))
          | _ -> entry.st_ret
        in
        go [] (entry.st_ret, out.st_ret)
      end else entry.st_ret
    in
    let joined_stack =
      if List.length out.st_stack = List.length entry.st_stack then
        join_slot_lists ctx "DO" entry.st_stack out.st_stack sp
      else entry.st_stack
    in
    { entry with st_stack = joined_stack; st_ret = joined_ret }
  in
  (* Fixed point: re-run the body until BOTH stacks converge. Each
     slot has lattice height 2, so fuel = stack+ret+1 guarantees
     termination (<=129 iterations). *)
  let fuel =
    List.length body_in.st_stack + List.length body_in.st_ret + 1
  in
  let rec iterate entry fuel =
    match exec_seq ctx t (Some entry) body with
    | None -> entry
    | Some out ->
        let joined = join_loop entry out in
        if
          fuel > 0
          && (joined.st_stack <> entry.st_stack || joined.st_ret <> entry.st_ret)
        then iterate joined (fuel - 1)
        else joined
  in
  match exec_seq ctx t (Some body_in) body with
  | None -> Some st
  | Some out ->
      let joined = join_loop body_in out in
      let joined =
        if
          joined.st_stack <> body_in.st_stack
          || joined.st_ret <> body_in.st_ret
        then iterate joined fuel
        else joined
      in
      Some { joined with st_loop = st.st_loop }

and exec_fold ctx t st stmt kind body =
  let sp = stmt.s_span in
  let (acc_state, elem_ty) =
    match kind with
    | Fold_tx_outputs | Fold_tx_inputs -> (st, FData)
    | Fold_tx_mint -> (st, FNamed "mint-entry")
    | Fold_list ->
        let (base, taken) = pop_any ctx st 1 sp "FOLD-LIST" in
        let elem =
          match taken with
          | [ S_ty (FList e) ] -> e
          | [ S_intlit _ ] ->
              diag ctx "FRTH-E-TYPE" "FOLD-LIST needs a list on top of stack" sp;
              FInt
          | _ ->
              diag ctx "FRTH-E-TYPE" "FOLD-LIST needs a list<...> on top of stack" sp;
              FInt
        in
        (base, elem)
  in
  let body_in = { acc_state with st_folds = elem_ty :: acc_state.st_folds } in
  let join_fold entry out =
    if List.length out.st_ret <> List.length entry.st_ret then
      diag ctx "FRTH-E-RSTACK" "fold body must preserve return stack" sp;
    if List.length out.st_stack <> List.length entry.st_stack then
      diag ctx "FRTH-E-LOOP"
        (Printf.sprintf "fold body must be stack-invariant: entry stack %s, fold-exit stack %s"
           (string_of_stack entry.st_stack) (string_of_stack out.st_stack)) sp;
    let joined_stack =
      if List.length out.st_stack = List.length entry.st_stack then
        join_slot_lists ctx "FOLD" entry.st_stack out.st_stack sp
      else entry.st_stack
    in
    let joined_ret =
      if List.length out.st_ret = List.length entry.st_ret then begin
        let rec go acc = function
          | [], [] -> List.rev acc
          | x :: xs, y :: ys -> (
              match join_slots ctx x y sp "FOLD" with
              | Some s -> go (s :: acc) (xs, ys)
              | None ->
                  diag ctx "FRTH-E-RSTACK"
                    "fold body must preserve return-stack slots" sp;
                  go (x :: acc) (xs, ys))
          | _ -> entry.st_ret
        in
        go [] (entry.st_ret, out.st_ret)
      end else entry.st_ret
    in
    { entry with st_stack = joined_stack; st_ret = joined_ret }
  in
  let fuel =
    List.length body_in.st_stack + List.length body_in.st_ret + 1
  in
  let rec iterate entry fuel =
    match exec_seq ctx t (Some entry) body with
    | None -> entry
    | Some out ->
        let joined = join_fold entry out in
        if
          fuel > 0
          && (joined.st_stack <> entry.st_stack || joined.st_ret <> entry.st_ret)
        then iterate joined (fuel - 1)
        else joined
  in
  match exec_seq ctx t (Some body_in) body with
  | None -> Some acc_state
  | Some out ->
      let joined = join_fold body_in out in
      let joined =
        if
          joined.st_stack <> body_in.st_stack
          || joined.st_ret <> body_in.st_ret
        then iterate joined fuel
        else joined
      in
      Some { joined with st_folds = acc_state.st_folds }

and exec_word ctx t st w sp =
  let ln = lower w in
  let what = String.uppercase_ascii w in
  if ln = !(ctx.cur_word) then begin
    diag ctx "FRTH-E-RECURSION"
      (Printf.sprintf "word %s calls itself (recursion refused in v1)" w) sp;
    Some st
  end else if ln = "error" then None
  else if ln = "verify" then begin
    let (st1, _) = pop_expect ctx st [ FBool ] sp "VERIFY" in
    Some st1
  end else if ln = "i" then begin
    if st.st_loop = 0 then
      diag ctx "FRTH-E-NAME" "I is only available inside DO ... LOOP" sp;
    Some (push_slots ctx st [ S_ty FInt ] sp)
  end else if ln = "elem" then begin
    (match st.st_folds with
    | [] ->
        diag ctx "FRTH-E-NAME" "ELEM is only available inside FOLD-* ... ENDFOLD" sp;
        Some (push_slots ctx st [ S_ty FData ] sp)
    | e :: _ -> Some (push_slots ctx st [ S_ty e ] sp))
  end else if ln = "idx" then begin
    (match st.st_folds with
    | [] ->
        diag ctx "FRTH-E-NAME" "IDX is only available inside FOLD-* ... ENDFOLD" sp;
        Some (push_slots ctx st [ S_ty FInt ] sp)
    | _ :: _ -> Some (push_slots ctx st [ S_ty FInt ] sp))
  end else if ln = ">r" then begin
    if List.length st.st_ret >= max_depth then
      diag ctx "FRTH-E-DEPTH" "return stack exceeds 64 slots" sp;
    let (st1, taken) = pop_any ctx st 1 sp ">R" in
    Some { st1 with st_ret = st1.st_ret @ taken }
  end else if ln = "r>" then begin
    (match List.rev st.st_ret with
    | [] ->
        diag ctx "FRTH-E-RSTACK" "R> on empty return stack" sp;
        Some (push_slots ctx st [ S_ty FInt ] sp)
    | x :: rest ->
        Some
          (push_slots ctx { st with st_ret = List.rev rest } [ x ] sp))
  end else if ln = "r@" then begin
    (match List.rev st.st_ret with
    | [] ->
        diag ctx "FRTH-E-RSTACK" "R@ on empty return stack" sp;
        Some (push_slots ctx st [ S_ty FInt ] sp)
    | x :: _ -> Some (push_slots ctx st [ x ] sp))
  end else if is_juggling ln then Some (exec_juggling ctx st ln sp)
  else if ln = "+" || ln = "-" || ln = "*" || ln = "/" || ln = "mod" then begin
    let (st1, taken) = pop_any ctx st 2 sp what in
    if (ln = "/" || ln = "mod") then
      (match taken with
      | [ _; S_intlit z ] when Z.equal z Z.zero ->
          diag ctx "FRTH-E-DIV0" "literal division by zero" sp
      | _ -> ());
    let r =
      match taken with
      | [ a; b ] -> intlike_result ctx a b sp ln
      | _ -> S_ty FInt
    in
    Some (push_slots ctx st1 [ r ] sp)
  end else if ln = "*/" then begin
    let (st1, taken) = pop_any ctx st 3 sp what in
    (match taken with
    | [ _; _; S_intlit z ] when Z.equal z Z.zero ->
        diag ctx "FRTH-E-DIV0" "literal */ by zero" sp
    | _ -> ());
    let r =
      match taken with
      | [ a; b; c ] ->
          let a_ty =
            match a with
            | S_ty t -> Some t
            | S_intlit _ -> Some FInt
            | S_hex _ -> None
          in
          (match a_ty with
          | Some t when fty_is_intlike t ->
              List.iter
                (fun s ->
                  match s with
                  | S_ty u when fty_is_intlike u -> ()
                  | S_intlit _ -> ()
                  | _ ->
                      diag ctx "FRTH-E-TYPE-MIX"
                        "*/ divisor/multiplier must be integer-like" sp)
                [ b; c ];
              S_ty t
          | _ ->
              diag ctx "FRTH-E-TYPE-MIX" "*/ needs an integer-like multiplicand" sp;
              S_ty FInt)
      | _ -> S_ty FInt
    in
    Some (push_slots ctx st1 [ r ] sp)
  end else if ln = "<" || ln = ">" || ln = "<=" || ln = ">=" then begin
    let (st1, taken) = pop_any ctx st 2 sp what in
    (match taken with
    | [ a; b ] ->
        (match (nominal_of_slot a, nominal_of_slot b) with
        | Some x, Some y ->
            if not (equal_fty x y && fty_is_intlike x) then
              diag ctx "FRTH-E-TYPE-MIX"
                (Printf.sprintf "%s needs one nominal integer type" what) sp
        | _ ->
            (match join_slots ctx a b sp what with
            | Some (S_intlit _) -> ()
            | Some (S_ty t) when fty_is_intlike t -> ()
            | _ ->
                diag ctx "FRTH-E-TYPE-MIX"
                  (Printf.sprintf "%s needs integer-like operands" what) sp))
    | _ -> ());
    Some (push_slots ctx st1 [ S_ty FBool ] sp)
  end else if ln = "=" || ln = "<>" then begin
    let (st1, taken) = pop_any ctx st 2 sp what in
    (* Wave P1: [=] does not go through [join_slots] (that emitted a
       misleading FRTH-E-BRANCH); a clean type-mismatch instead. *)
    (match taken with
    | [ a; b ] ->
        let compatible =
          match (a, b) with
          | S_ty x, S_ty y -> equal_fty x y
          | S_intlit _, S_ty t | S_ty t, S_intlit _ -> fty_is_intlike t
          | S_hex _, S_ty t | S_ty t, S_hex _ -> fty_is_byteslike t
          | S_intlit _, S_intlit _ | S_hex _, S_hex _ -> true
          | S_intlit _, S_hex _ | S_hex _, S_intlit _ -> false
        in
        if not compatible then
          diag ctx "FRTH-E-TYPE-MIX"
            (Printf.sprintf "%s needs operands of one nominal type: expected %s, found %s"
               what (string_of_slot a) (string_of_slot b)) sp
    | _ -> ());
    Some (push_slots ctx st1 [ S_ty FBool ] sp)
  end else if ln = "0=" then begin
    let (st1, taken) = pop_any ctx st 1 sp what in
    (match taken with
    | [ S_ty t ] when fty_is_intlike t -> ()
    | [ S_intlit _ ] -> ()
    | _ ->
        diag ctx "FRTH-E-TYPE-MIX" "0= needs an integer-like operand" sp);
    Some (push_slots ctx st1 [ S_ty FBool ] sp)
  end else if ln = "and" || ln = "or" || ln = "xor" then begin
    (* Eager: both operands were evaluated before this word ran. *)
    let (st1, _) = pop_expect ctx st [ FBool; FBool ] sp what in
    Some (push_slots ctx st1 [ S_ty FBool ] sp)
  end else if ln = "invert" || ln = "not" then begin
    let (st1, _) = pop_expect ctx st [ FBool ] sp what in
    Some (push_slots ctx st1 [ S_ty FBool ] sp)
  end else if starts_with ln ">" && String.length ln > 1 then
    exec_projection ctx t st w sp
  else if starts_with ln "decode-" then begin
    let plen = String.length "decode-" in
    let type_lower =
      if String.length ln <= plen then ""
      else String.sub ln plen (String.length ln - plen)
    in
    if type_lower = "" then begin
      diag ctx "FRTH-E-NAME" (what ^ " : unknown generated decode word") sp;
      Some st
    end else
    (match find_type t type_lower with
    | Some _ ->
        let (st1, _) = pop_expect ctx st [ FData ] sp what in
        Some (push_slots ctx st1 [ S_ty (FNamed type_lower) ] sp)
    | None ->
        diag ctx "FRTH-E-NAME" (what ^ " : unknown generated decode word") sp;
        Some st)
  end else if Option.is_some (List.assoc_opt ln (List.map (fun (n, ty, _) -> (n, ty)) t.ck_params)) then begin
    let ty = List.assoc ln (List.map (fun (n, ty, _) -> (n, ty)) t.ck_params) in
    Some (push_slots ctx st [ S_ty ty ] sp)
  end else if Option.is_some (List.assoc_opt ln !(t.ck_enum_lits)) then begin
    let (type_lower, _) = List.assoc ln !(t.ck_enum_lits) in
    Some (push_slots ctx st [ S_ty (FNamed type_lower) ] sp)
  end else begin
    match prim_effect ln with
    | Some (ins, outs) ->
        (* Purpose gates independent of Cardano_ir.validate. *)
        if ln = "own-policy" && ctx.purpose <> Some Minting then
          diag ctx "FRTH-E-PURPOSE"
            "OWN-POLICY is only available in a MINTING entry" sp;
        if (ln = "own-script-hash" || ln = "own-tx-out-ref")
           && ctx.purpose <> Some Spending then
          diag ctx "FRTH-E-PURPOSE"
            (what ^ " is only available in a SPENDING entry") sp;
        let (st1, _) = pop_expect ctx st ins sp what in
        Some (push_slots ctx st1 (List.map (fun o -> S_ty o) outs) sp)
    | None -> (
        match word_info_of t ln with
        | Some wi ->
            ignore wi;
            let (st1, _) = pop_expect ctx st wi.wi_in sp what in
            Some (push_slots ctx st1 (List.map (fun o -> S_ty o) wi.wi_out) sp)
        | None ->
            let prims = List.filter_map (fun n ->
              if Option.is_some (prim_effect n) then Some n else None)
              [ "signed-by?";"paid-to";"tx-inputs";"tx-outputs";"mint-qty";
                "blake2b-256";"sha2-256";"own-policy";"constr";"dup";"drop";
                "swap";"over" ] in
            let known = prims @ Hashtbl.fold (fun k _ acc -> k :: acc) t.ck_words []
              @ List.map (fun (n, _, _) -> n) t.ck_params in
            let msg, help = suggest ~kind:"word" ~name:w known in
            let help = match help with Some _ as h -> h | None ->
              Some (Printf.sprintf "%s (words must be defined before use)" msg) in
            diag_ex ctx "FRTH-E-NAME" msg sp ?help;
            Some st)
  end

and exec_juggling ctx st ln sp =
  let pick n =
    let (base, taken) = pop_any ctx st n sp (String.uppercase_ascii ln) in
    (base, taken)
  in
  match ln with
  | "dup" ->
      let x = peek_slot ctx st sp "DUP" in
      push_slots ctx st [ x ] sp
  | "drop" -> let (b, _) = pick 1 in b
  | "swap" -> let (b, t) = pick 2 in (match t with [ a; c ] -> push_slots ctx b [ c; a ] sp | _ -> b)
  | "over" ->
      (match List.rev st.st_stack with
      | _ :: x :: _ -> push_slots ctx st [ x ] sp
      | _ ->
          ignore (pick 2);
          push_slots ctx st [ S_ty FInt ] sp)
  | "rot" ->
      let (b, t) = pick 3 in
      (match t with [ a; c; d ] -> push_slots ctx b [ c; d; a ] sp | _ -> b)
  | "-rot" ->
      let (b, t) = pick 3 in
      (match t with [ a; c; d ] -> push_slots ctx b [ d; a; c ] sp | _ -> b)
  | "nip" ->
      let (b, t) = pick 2 in
      (match t with [ _; c ] -> push_slots ctx b [ c ] sp | _ -> b)
  | "tuck" ->
      let (b, t) = pick 2 in
      (match t with [ a; c ] -> push_slots ctx b [ c; a; c ] sp | _ -> b)
  | "2dup" ->
      let (_, t) = pick 2 in
      push_slots ctx st t sp
  | "2drop" -> let (b, _) = pick 2 in b
  | "2swap" ->
      let (b, t) = pick 4 in
      (match t with [ a; c; d; e ] -> push_slots ctx b [ d; e; a; c ] sp | _ -> b)
  | _ -> st

and exec_projection ctx t st w sp =
  let ln = lower w in
  let field_lower = String.sub ln 1 (String.length ln - 1) in
  match projection_candidates t field_lower with
  | [] ->
      let field_name =
        if String.length w > 1 then String.sub w 1 (String.length w - 1) else w in
      let known =
        List.concat_map (fun (_, xs) ->
          List.map (fun (r, _, _) -> ">" ^ r) xs) !(t.ck_projections) in
      let msg, help = suggest ~case_insensitive:false ~kind:"projection word"
        ~name:w (known @ [ ">" ^ field_name ]) in
      (* Wave P1: preserve the user's original spelling (e.g. >SELLER). *)
      diag_ex ctx "FRTH-E-NAME"
        (Printf.sprintf "unknown projection word %s" w) sp
        ~help:(match help with
          | Some h -> h
          | None -> (match msg with
              | m when m <> "" -> m | _ -> "no such projection field"));
      Some st
  | candidates ->
      let tos = peek_slot ctx st sp "projection" in
      (match tos with
      | S_ty (FNamed rec_lower) -> (
          match List.find_opt (fun (r, _, _) -> r = rec_lower) candidates with
          | Some (_, _, ft) ->
              let (st1, _) = pop_any ctx st 1 sp "projection" in
              Some (push_slots ctx st1 [ S_ty ft ] sp)
          | None ->
              let rec_name =
                match find_type t rec_lower with Some i -> i.ti_name | None -> rec_lower in
              diag ctx "FRTH-E-TYPE"
                (Printf.sprintf "%s does not project a field of %s" w rec_name) sp;
              Some st)
      | _ ->
          diag ctx "FRTH-E-TYPE"
            (Printf.sprintf "%s needs a record on top of stack" w) sp;
          Some st)

(* ---------- type-name resolution & registry ---------- *)

let prim_ty_of_name = function
  | "int" -> Some FInt
  | "lov" | "lovelace" -> Some FLov
  | "bps" | "basis-points" -> Some FBps
  | "posix" | "posix-time" -> Some FPosix
  | "bool" | "boolean" -> Some FBool
  | "bytes" | "byte-array" -> Some FBytes
  | "pkh" | "pub-key-hash" | "pubkeyhash" -> Some FPkh
  | "policy" | "policy-id" -> Some FPolicy
  | "asset" | "asset-name" -> Some FAsset
  | "hash32" | "tx-id" -> Some FHash32
  | "script-hash" -> Some FScriptHash
  | "data" | "opaque-data" -> Some FData
  | "unit" -> Some FUnit
  | _ -> None

let rec parse_ty_name ctx t name sp : fty =
  let s = String.trim (lower name) in
  match prim_ty_of_name s with
  | Some ty -> ty
  | None when starts_with s "bls" ->
      diag ctx "FRTH-E-CODEC"
        "BLS types cannot appear in Data positions in v1" sp;
      FData
  | None ->
      let list_prefix = "list<" in
      let map_prefix = "map<" in
      if starts_with s list_prefix && s.[String.length s - 1] = '>' then begin
        let inner =
          String.sub s (String.length list_prefix)
            (String.length s - String.length list_prefix - 1)
        in
        FList (parse_ty_name ctx t inner sp)
      end else if starts_with s map_prefix && s.[String.length s - 1] = '>' then begin
        let inner =
          String.sub s (String.length map_prefix)
            (String.length s - String.length map_prefix - 1)
        in
        let rec top_comma depth i =
          if i >= String.length inner then None
          else
            match inner.[i] with
            | '<' -> top_comma (depth + 1) (i + 1)
            | '>' -> top_comma (depth - 1) (i + 1)
            | ',' when depth = 0 -> Some i
            | _ -> top_comma depth (i + 1)
        in
        (match top_comma 0 0 with
        | Some i ->
            let k = String.sub inner 0 i in
            let v = String.sub inner (i + 1) (String.length inner - i - 1) in
            FMap (parse_ty_name ctx t k sp, parse_ty_name ctx t v sp)
        | None ->
            diag ctx "FRTH-E-TYPE" ("malformed map type " ^ name) sp;
            FData)
      end else if Option.is_some (find_type t s) then FNamed s
      else begin
        let known = [ "int";"lov";"bps";"posix";"bool";"bytes";"pkh";"policy";
                      "asset";"hash32";"script-hash";"data";"unit" ]
          @ Hashtbl.fold (fun k _ acc -> k :: acc) t.ck_types [] in
        let msg, help = suggest ~kind:"type" ~name known in
        diag_ex ctx "FRTH-E-TYPE" msg sp ?help;
        FData
      end

let mint_entry_info =
  { ti_name = "Mint_Entry"; ti_lower = "mint-entry"; ti_kind = Record_kind;
    ti_tag = 0;
    ti_fields = [ ("policy", FPolicy); ("token", FAsset); ("quantity", FInt) ];
    ti_arms = [] }

let check_source ~path source =
  let diags = ref [] in
  let depth_done = ref false in
  match
    (try Ok (Forthano_parse.parse_source ~path source)
     with Forthano_ast.Refuse (code, sp, msg) -> Error (code, sp, msg))
  with
  | Error (code, sp, msg) ->
      let d =
        D.error ~code ~message:msg ~primary:sp ~origin:D.Parser
          ~language_id:"forthano" ()
      in
      (diags := d :: !diags; (List.rev !diags, None))
  | Ok prog ->
      let purpose =
        match prog.prog_entry with Some (p, _, _) -> Some p | None -> None
      in
      let ctx : ctx =
        { diags; depth_diag_done = depth_done; purpose; cur_word = ref "" }
      in
      let types : (string, type_info) Hashtbl.t = Hashtbl.create 32 in
      Hashtbl.replace types "mint-entry" mint_entry_info;
      (* skeletons first, so fields may forward-reference types *)
      List.iter
        (fun (td : type_decl) ->
          if is_reserved td.td_lower then
            diag ctx "FRTH-E-RESERVED"
              (Printf.sprintf "type name %s is reserved" td.td_name) td.td_span;
          if Hashtbl.mem types td.td_lower then
            diag ctx "FRTH-E-DUP" ("duplicate type " ^ td.td_name) td.td_span
          else
            Hashtbl.replace types td.td_lower
              { ti_name = td.td_name; ti_lower = td.td_lower; ti_kind = td.td_kind;
                ti_tag = td.td_tag; ti_fields = []; ti_arms = [] })
        prog.prog_types;
      let t : t =
        { ck_prog = prog; ck_types = types; ck_words = Hashtbl.create 32;
          ck_params = []; ck_purpose = purpose; ck_entry_word = None;
          ck_projections = ref []; ck_enum_lits = ref [] }
      in
      let resolve_fields fields =
        List.map
          (fun (f : field_decl) ->
            if is_reserved f.fd_lower then
              diag ctx "FRTH-E-RESERVED"
                (Printf.sprintf "field name %s is reserved" f.fd_name) f.fd_span;
            (f.fd_lower, parse_ty_name ctx t f.fd_ty_name f.fd_span))
          fields
      in
      List.iter
        (fun (td : type_decl) ->
          let old = Hashtbl.find types td.td_lower in
          let fields = resolve_fields td.td_fields in
          let arms =
            List.map
              (fun (a : arm_decl) ->
                { ai_name = a.ad_name; ai_lower = a.ad_lower; ai_tag = a.ad_tag;
                  ai_fields = resolve_fields a.ad_fields })
              td.td_arms
          in
          (if td.td_kind = Enum_kind then
             List.iter
               (fun (a : arm_decl) ->
                 if a.ad_fields <> [] then
                   diag ctx "FRTH-E-PARSE"
                     "ENUM arms cannot carry payload fields" a.ad_span)
               td.td_arms);
          let check_field_list (fields : field_decl list) =
            List.iter
              (fun (f : field_decl) ->
                if f.fd_name = "" || f.fd_ty_name = "" then
                  diag ctx "FRTH-E-PARSE" "empty field or type name" f.fd_span)
              fields;
            let names = List.map (fun f -> f.fd_lower) fields in
            if List.length names <> List.length (List.sort_uniq compare names) then
              diag ctx "FRTH-E-DUP"
                (Printf.sprintf "duplicate field name in %s" td.td_name) td.td_span
          in
          check_field_list td.td_fields;
          List.iter (fun (a : arm_decl) -> check_field_list a.ad_fields) td.td_arms;
          if td.td_kind <> Record_kind && td.td_arms = [] then
            diag ctx "FRTH-E-CODEC"
              (Printf.sprintf "%s needs at least one arm" td.td_name) td.td_span;
          let tags = List.map (fun a -> a.ai_tag) arms in
          if List.length tags <> List.length (List.sort_uniq compare tags) then
            diag ctx "FRTH-E-DUP"
              (Printf.sprintf "duplicate arm tag in %s" td.td_name) td.td_span;
          let arm_names = List.map (fun a -> a.ai_lower) arms in
          if List.length arm_names
             <> List.length (List.sort_uniq compare arm_names) then
            diag ctx "FRTH-E-DUP"
              (Printf.sprintf "duplicate arm name in %s" td.td_name) td.td_span;
          Hashtbl.replace types td.td_lower
            { old with ti_fields = fields; ti_arms = arms })
        prog.prog_types;
      (* recursive named types are refused (wire types are finite) *)
      (let state : (string, int) Hashtbl.t = Hashtbl.create 16 in
       let rec refs_of ty acc =
         match ty with
         | FList e -> refs_of e acc
         | FMap (k, v) -> refs_of k (refs_of v acc)
         | FNamed n -> n :: acc
         | _ -> acc
       in
       let rec visit ln sp =
         match Hashtbl.find_opt state ln with
         | Some 1 ->
             diag ctx "FRTH-E-CODEC"
               (Printf.sprintf "recursive type through %s is refused" ln) sp
         | Some _ -> ()
         | None -> (
             Hashtbl.replace state ln 1;
             (match find_type t ln with
             | Some i ->
                 let all =
                   let from_fields =
                     List.fold_left (fun a (_, ft) -> refs_of ft a) [] i.ti_fields
                   in
                   List.fold_left
                     (fun a arm ->
                       List.fold_left (fun a2 (_, ft) -> refs_of ft a2) a
                         arm.ai_fields)
                     from_fields i.ti_arms
                 in
                 List.iter
                   (fun r ->
                     if r <> "mint-entry" then visit r sp) all
             | None -> ());
             Hashtbl.replace state ln 2)
       in
       Hashtbl.iter (fun ln _ -> visit ln prog.prog_span) types);
      (* schema expansion bounds: depth <= 16, expanded nodes <= 1024 *)
      let bounds_check : (fty -> span -> unit) ref = ref (fun _ _ -> ()) in
      (let depth_memo : (string, int) Hashtbl.t = Hashtbl.create 32 in
       let node_memo : (string, int) Hashtbl.t = Hashtbl.create 32 in
       let visiting : (string, unit) Hashtbl.t = Hashtbl.create 32 in
       let sat_add a b = if a + b > 1024 then 1025 else a + b in
       let rec named_depth ln =
         match Hashtbl.find_opt depth_memo ln with
         | Some d -> d
         | None ->
             if Hashtbl.mem visiting ln then 1000
             else begin
               Hashtbl.replace visiting ln ();
               let d =
                 match find_type t ln with
                 | None -> 1
                 | Some i ->
                     let fields_depth =
                       List.fold_left
                         (fun acc (_, ft) -> max acc (ty_depth ft)) 0 i.ti_fields
                     in
                     let arms_depth =
                       List.fold_left
                         (fun acc a ->
                           List.fold_left
                             (fun acc2 (_, ft) -> max acc2 (ty_depth ft)) acc
                             a.ai_fields)
                         fields_depth i.ti_arms
                     in
                     1 + arms_depth
               in
               Hashtbl.remove visiting ln;
               Hashtbl.replace depth_memo ln d;
               d
             end
       and ty_depth = function
         | FList e -> 1 + ty_depth e
         | FMap (k, v) -> 1 + max (ty_depth k) (ty_depth v)
         | FNamed ln -> named_depth ln
         | _ -> 1
       in
       let rec named_nodes ln =
         match Hashtbl.find_opt node_memo ln with
         | Some n -> n
         | None ->
             if Hashtbl.mem visiting ln then 1025
             else begin
               Hashtbl.replace visiting ln ();
               let n =
                 match find_type t ln with
                 | None -> 1
                 | Some i ->
                     let from_fields =
                       List.fold_left (fun acc (_, ft) -> sat_add acc (ty_nodes ft))
                         0 i.ti_fields
                     in
                     let from_arms =
                       List.fold_left
                         (fun acc a ->
                           List.fold_left
                             (fun acc2 (_, ft) -> sat_add acc2 (ty_nodes ft)) acc
                             a.ai_fields)
                         from_fields i.ti_arms
                     in
                     sat_add 1 from_arms
               in
               Hashtbl.remove visiting ln;
               Hashtbl.replace node_memo ln n;
               n
             end
       and ty_nodes = function
         | FList e -> sat_add 1 (ty_nodes e)
         | FMap (k, v) -> sat_add 1 (sat_add (ty_nodes k) (ty_nodes v))
         | FNamed ln -> named_nodes ln
         | _ -> 1
       in
       let span_of_type ln =
         match List.find_opt (fun (td : type_decl) -> td.td_lower = ln) prog.prog_types with
         | Some td -> td.td_span
         | None -> prog.prog_span
       in
       let check_bounds_ty ty sp =
         if ty_depth ty > 16 || ty_nodes ty > 1024 then
           diag ctx "FRTH-E-CODEC"
             "schema expansion exceeds depth 16 / 1024 nodes" sp
       in
       bounds_check := check_bounds_ty;
       Hashtbl.iter
         (fun ln _ ->
           if ln <> "mint-entry" then check_bounds_ty (FNamed ln) (span_of_type ln))
         types;
       ());
      (* projections from records (incl. the internal mint entry) *)
      let projections = ref [] in
      let add_projections (i : type_info) =
        if i.ti_kind = Record_kind then
          List.iteri
            (fun idx (fl, ft) ->
              let cand = (i.ti_lower, idx, ft) in
              let existing =
                match List.assoc_opt fl !projections with
                | Some xs -> xs
                | None -> []
              in
              projections :=
                (fl, existing @ [ cand ])
                |> fun pair ->
                     (pair :: List.remove_assoc fl !projections))
            i.ti_fields
      in
      Hashtbl.iter (fun _ i -> add_projections i) types;
      t.ck_projections := !projections;
      (* enum / nullary-variant literal words *)
      let enum_lits = ref [] in
      Hashtbl.iter
        (fun _ (i : type_info) ->
          if i.ti_kind <> Record_kind then
            List.iter
              (fun (a : arm_info) ->
                if a.ai_fields = [] then begin
                  match List.assoc_opt a.ai_lower !enum_lits with
                  | Some (other, _) when other <> i.ti_lower ->
                      diag ctx "FRTH-E-DUP"
                        (Printf.sprintf "arm literal %s is ambiguous between %s and %s"
                           a.ai_name other i.ti_name) prog.prog_span
                  | _ ->
                      enum_lits :=
                        (a.ai_lower, (i.ti_lower, a.ai_tag))
                        :: List.remove_assoc a.ai_lower !enum_lits
                end)
              i.ti_arms)
        types;
      t.ck_enum_lits := !enum_lits;
      (* params (SUB-PARAM-1): name+type only *)
      let valid_param_name s =
        let n = String.length s in
        let first_ok =
          n > 0
          && ((s.[0] >= 'a' && s.[0] <= 'z') || (s.[0] >= 'A' && s.[0] <= 'Z')
              || s.[0] = '_')
        in
        let rest_ok =
          let rec go i =
            i >= n
            || ((s.[i] >= 'a' && s.[i] <= 'z') || (s.[i] >= 'A' && s.[i] <= 'Z')
                || (s.[i] >= '0' && s.[i] <= '9') || s.[i] = '_' || s.[i] = '-')
               && go (i + 1)
          in
          go 1
        in
        first_ok && rest_ok
      in
      let params =
        List.map
          (fun (p : param_decl) ->
            if is_reserved p.pd_lower then
              diag ctx "FRTH-E-RESERVED"
                (Printf.sprintf "param name %s is reserved" p.pd_name) p.pd_span;
            if not (valid_param_name p.pd_name) then
              diag ctx "FRTH-E-NAME"
                (Printf.sprintf "invalid PARAM name %s" p.pd_name) p.pd_span;
            if Option.is_some (List.assoc_opt p.pd_lower !enum_lits) then
              diag ctx "FRTH-E-DUP"
                (Printf.sprintf "PARAM %s collides with an enum/variant literal"
                   p.pd_name)
                p.pd_span;
            if Option.is_some (prim_effect p.pd_lower) || is_juggling p.pd_lower
               || is_special_word p.pd_lower then
              diag ctx "FRTH-E-DUP"
                (Printf.sprintf "PARAM %s shadows a primitive" p.pd_name) p.pd_span;
            (p.pd_lower, parse_ty_name ctx t p.pd_ty_name p.pd_span, p.pd_span))
          prog.prog_params
      in
      (let names = List.map (fun (n, _, _) -> n) params in
       if List.length names <> List.length (List.sort_uniq compare names) then
         diag ctx "FRTH-E-DUP" "duplicate PARAM name" prog.prog_span);
      let t =
        { t with ck_params = params;
                 ck_entry_word =
                   (match prog.prog_entry with
                   | Some (_, wn, _) -> Some (lower wn)
                   | None -> None) }
      in
      List.iter (fun (_, ty, sp) -> !bounds_check ty sp) params;
      (* words in definition order *)
      List.iter
        (fun (wd : word_def) ->
          let ln = wd.wd_lower in
          if is_reserved ln then
            diag ctx "FRTH-E-RESERVED"
              (Printf.sprintf "word name %s is reserved" wd.wd_name) wd.wd_span;
          let control_keywords =
            [ "true"; "false"; "if"; "else"; "then"; "case"; "of"; "endof";
              "default"; "default:"; "otherwise"; "endcase"; "do"; "loop";
              "fold-tx-outputs"; "fold-tx-mint"; "fold-tx-inputs"; "fold-list";
              "endfold"; "begin"; "until"; ";"; ":"; "record"; "variant";
              "enum"; "param"; "entry"; "invariant"; "end" ]
          in
          let shadow_prim =
            Option.is_some (prim_effect ln) || is_juggling ln
            || is_special_word ln || List.mem ln control_keywords
            || starts_with ln ">" || starts_with ln "decode-"
            || List.mem ln (List.map (fun (n, _, _) -> n) params)
            || Option.is_some (List.assoc_opt ln !enum_lits)
          in
          if shadow_prim then
            diag ctx "FRTH-E-DUP"
              (Printf.sprintf "word %s shadows a primitive/param" wd.wd_name)
              wd.wd_span;
          if Hashtbl.mem t.ck_words ln then
            diag ctx "FRTH-E-DUP" ("duplicate word " ^ wd.wd_name) wd.wd_span;
          let ins =
            List.map (fun (s, sp) -> parse_ty_name ctx t s sp) wd.wd_effect.eff_in
          in
          let outs =
            List.map (fun (s, sp) -> parse_ty_name ctx t s sp) wd.wd_effect.eff_out
          in
          List.iter2
            (fun ty (_, sp) -> !bounds_check ty sp)
            ins wd.wd_effect.eff_in;
          List.iter2
            (fun ty (_, sp) -> !bounds_check ty sp)
            outs wd.wd_effect.eff_out;
          let wi = { wi_lower = ln; wi_in = ins; wi_out = outs; wi_def = Some wd } in
          ctx.cur_word := ln;
          ctx.depth_diag_done := false;
          let init =
            { st_stack = List.map (fun ty -> S_ty ty) ins; st_ret = [];
              st_loop = 0; st_folds = [] }
          in
          (match exec_seq ctx t (Some init) wd.wd_body with
          | None -> ()
          | Some out ->
              let sig_related =
                [ { D.loc = wd.wd_span; message =
                      Printf.sprintf "declared effect %s here" (picture_of_effect wd.wd_effect) } ] in
              (let (base, _) =
                 pop_expect ctx out outs wd.wd_end_span
                   ("exit of " ^ wd.wd_name
                    ^ ": declared " ^ picture_of_effect wd.wd_effect
                    ^ ", actual stack " ^ string_of_stack out.st_stack)
               in
               if base.st_stack <> [] then
                 diag_ex ctx "FRTH-E-EFFECT"
                   (Printf.sprintf
                      "word %s leaves %d extra stack item(s) beyond its declared effect %s: actual stack %s"
                      wd.wd_name (List.length base.st_stack)
                      (picture_of_effect wd.wd_effect)
                      (string_of_stack out.st_stack))
                   wd.wd_end_span ~related:sig_related
                   ~help:(Printf.sprintf "word must exit with stack %s to match its declared effect %s"
                            (string_of_stack (List.map (fun t -> S_ty t) outs))
                            (picture_of_effect wd.wd_effect));
               if out.st_ret <> [] then
                 diag_ex ctx "FRTH-E-RSTACK"
                   (Printf.sprintf "word %s exits with a non-empty return stack %s"
                      wd.wd_name (string_of_stack out.st_ret))
                   wd.wd_end_span ~related:sig_related));
          ctx.cur_word := "";
          if not (Hashtbl.mem t.ck_words ln) then
            Hashtbl.replace t.ck_words ln wi)
        prog.prog_words;
      (* entry validation *)
      (match prog.prog_entry with
      | None ->
          diag ctx "FRTH-E-PURPOSE" "no ENTRY declaration" prog.prog_span
      | Some (purp, wn, esp) ->
          (match word_info_of t (lower wn) with
          | None ->
              diag ctx "FRTH-E-NAME"
                (Printf.sprintf "ENTRY word %s is not defined" wn) esp
          | Some wi ->
              let need_in =
                match purp with Spending -> 2 | _ -> 1
              in
              let picture =
                match wi.wi_def with
                | Some wd -> picture_of_effect wd.wd_effect
                | None ->
                    "( " ^ String.concat " " (List.map string_of_fty wi.wi_in)
                    ^ " -- " ^ String.concat " " (List.map string_of_fty wi.wi_out) ^ " )" in
              if List.length wi.wi_in <> need_in then
                diag ctx "FRTH-E-EFFECT"
                  (Printf.sprintf
                     "ENTRY %s word %s must take %d input(s) (got %d): declared %s"
                     (string_of_purpose purp) wn need_in
                     (List.length wi.wi_in) picture) esp;
              if wi.wi_out <> [ FBool ] then
                diag ctx "FRTH-E-EFFECT"
                  (Printf.sprintf
                     "ENTRY word %s must return exactly ( bool ): declared %s, actual stack [%s]"
                     wn picture (String.concat " " (List.map string_of_fty wi.wi_out)))
                  esp));
      (List.rev !diags, Some t)




