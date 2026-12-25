(** Wave 1A shared-pipeline P0 regressions (2026-12-24 review).

    D1 compact UPLC printer: [(program ...)] must be balanced in
    compact mode (closing [)] present, pluc accepts the text).
    D2 case-case fusion: non-constant / fielded inner branches must
    not miscompile (Eval_reference [-O0] shape vs fused/O3 shape);
    safe constant-branch fusion still fires and matches.
    D3 [EMapFold]: entries visited in forward ledger-map order (the
    [Cardano_ir] 1A contract, R1-1), pinned both ways with a
    non-commutative accumulator; commutative sums stay correct.
    D4 [MapData (MkNilPairData ())]: empty Plutus map, no trap, at IR
    level and end-to-end through the CABOL [MK-NIL-PAIR-DATA]
    intrinsic; malformed operands still refuse.
    D5 PIC widths: [Redefines_utils.pic_length],
    [Cabol_cir.pic_display_length], the VALUE/MOVE width checks and
    [Midnight_ir.pic_width] all apply the pinned
    count-includes-symbol repeat rule: [c(n)] means [n] copies of the
    single preceding symbol ([99(3)] = 4, [X(3)X] = 4), never
    [run * reps]. *)

open OUnit2
open Cir_test_support

module U = Cabol_uplc.Uplc_ast
module PP = Cabol_uplc.Uplc_pp
module Opt = Cabol_uplc.Optimize
module ER = Cabol_backend.Eval_reference
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

(* ------------------------------------------------------------------ *)
(* D1: compact printer closing paren.                                  *)
(* ------------------------------------------------------------------ *)

let balanced_outside_strings s =
  let depth, in_str, ok =
    String.fold_left
      (fun ((depth, in_str, esc, ok) as _state) c ->
        if in_str then
          if esc then (depth, true, false, ok)
          else if c = '\\' then (depth, true, true, ok)
          else if c = '"' then (depth, false, false, ok)
          else (depth, true, false, ok)
        else if c = '"' then (depth, true, false, ok)
        else if c = '(' || c = '[' then (depth + 1, false, false, ok)
        else if c = ')' || c = ']' then
          (depth - 1, false, false, ok && depth - 1 >= 0)
        else (depth, false, false, ok))
      (0, false, false, true) s
    |> fun (d, i, _e, o) -> (d, i, o)
  in
  ok && depth = 0 && not in_str

let pluc_accepts_text label text =
  if pluc_on_path () then
    match
      Pluc.with_temp_files ~prefix:"wave1a_d1_" (fun input _output ->
          match Pluc.try_write_text input text with
          | Error m -> Error m
          | Ok () ->
              let argv = Array.of_list [ "pluc"; input ] in
              match
                Pluc.run_contained ~program:"pluc" ~argv
                  ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                  ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                  ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                  ~output_bytes:Pluc.max_output_bytes
              with
              | Error f -> Error (Pluc.contained_failure_message f)
              | Ok r -> Ok r.Pluc.status)
    with
    | Error m -> assert_failure (label ^ ": " ^ m)
    | Ok (Pluc.Exited 0) -> ()
    | Ok _ -> assert_failure (label ^ ": pluc rejected compact text")
  else skip_if true "pluc not on PATH"

let test_compact_closing_paren _ =
  let term =
    U.Constant (U.Integer (Z.of_int 42))
  in
  let prog = U.mk_program ~version:(1, 1, 0) term in
  let compact = PP.string_of_program_compact prog in
  assert_bool "D1+: compact starts (program 1.1.0"
    (String.length compact >= 15
     && String.sub compact 0 15 = "(program 1.1.0\n");
  assert_bool "D1+: compact ends with closing )"
    (String.length compact > 0
     && compact.[String.length compact - 1] = ')');
  assert_bool "D1+: compact balanced" (balanced_outside_strings compact);
  assert_equal ~msg:"D1 reg: compact == pretty for a small term"
    (PP.string_of_program prog) compact;
  pluc_accepts_text "D1+ compact simple" (compact ^ "\n");
  (* Nested body: every constructor form on the compact spine. *)
  let nested =
    U.mk_program ~version:(1, 1, 0)
      (U.Lambda
         (U.Name ("x", 0),
          U.Case
            ( U.Constr (0, [ U.Constant (U.Integer (Z.of_int 1)) ]),
              [ U.Apply (U.Var (U.Name ("x", 0)), U.Constant U.Unit);
                U.Error ] )))
  in
  let compact2 = PP.string_of_program_compact nested in
  assert_bool "D1+: nested compact ends with )"
    (String.length compact2 > 0
     && compact2.[String.length compact2 - 1] = ')');
  assert_bool "D1+: nested compact balanced"
    (balanced_outside_strings compact2);
  (* Negative: the balanced predicate itself rejects truncation. *)
  assert_bool "D1-: predicate rejects missing close"
    (not (balanced_outside_strings "(program 1.1.0\n(con integer 42)"));
  assert_bool "D1-: predicate rejects extra close"
    (not (balanced_outside_strings "(program 1.1.0 (con integer 42)))"))

(* ------------------------------------------------------------------ *)
(* D2: case-case fusion field application.                             *)
(* ------------------------------------------------------------------ *)

let i_const n = U.Constant (U.Integer (Z.of_int n))
let b_const b = U.Constant (U.Bool b)
let u_var s = U.Var (U.Name (s, 0))
let u_lam s b = U.Lambda (U.Name (s, 0), b)
let u_app f x = U.Apply (f, x)
let u_add a b = u_app (u_app (U.Builtin U.AddInteger) a) b
let u_eq a b = u_app (u_app (U.Builtin U.EqualsInteger) a) b

let eval_int label t =
  match ER.run (U.mk_program ~version:(1, 1, 0) t) with
  | ER.Success (ER.VConst (U.Integer z)) -> Z.to_int z
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected integer, got %s" label
           (ER.string_of_outcome other))

let test_case_fusion_safe_const _ =
  (* +: constant inner branches still fuse and match. *)
  let t = U.Case (U.Case (u_eq (i_const 1) (i_const 2), [ b_const false; b_const true ]),
                  [ i_const 7; i_const 9 ]) in
  let after = Opt.case_scrutinee_fusion t in
  assert_bool "D2+: safe const fusion fires" (after <> t);
  assert_equal ~msg:"D2+: fused matches -O0 value" 7 (eval_int "D2+" after);
  assert_equal ~msg:"D2 reg: original value" 7 (eval_int "D2 reg" t)

let test_case_fusion_fielded_refused _ =
  (* -/reg: inner Data case with a field-lambda branch (tag 7) and
     seven constant branches. Original: (case (constr 7 [7]) branches)
     applies the tag-7 lambda to 7 = constr 7 [7]; outer case applies
     (lam y (y+1)) to 7 = 8. The old fusion wrapped the lambda in
     [(case bi ts)], casing on a function value: a trap. Seven tiny
     constant branches are what make the reassociation strictly
     smaller in flat bits (each saves its constr node) so the size
     guard let it fire: delta = sum(ts[0..6]) + T - 7*13 < 0. *)
  let inner =
    U.Case
      ( U.Constr (7, [ i_const 7 ]),
        [ U.Constr (0, []);
          U.Constr (1, []);
          U.Constr (2, []);
          U.Constr (3, []);
          U.Constr (4, []);
          U.Constr (5, []);
          U.Constr (6, []);
          u_lam "x" (U.Constr (7, [ u_var "x" ])) ] )
  in
  let t =
    U.Case
      ( inner,
        [ U.Error;
          U.Error;
          U.Error;
          U.Error;
          U.Error;
          U.Error;
          U.Error;
          u_lam "y" (u_add (u_var "y") (i_const 1)) ] )
  in
  assert_equal ~msg:"D2 reg: original evaluates to 8" 8
    (eval_int "D2 fielded original" t);
  let after = Opt.case_scrutinee_fusion t in
  assert_equal ~msg:"D2-: fielded fusion refused (term unchanged)" t after;
  assert_equal ~msg:"D2-: fused/O3 shape matches -O0 value" 8
    (eval_int "D2 fielded after" after);
  let o3 = Opt.optimize_at_level Cabol_common.Optimization_level.O3 t in
  assert_equal ~msg:"D2-: full O3 matches -O0 value" 8
    (eval_int "D2 fielded O3" o3);
  (* Fielded constant inner branch (constr with fields) also refused:
     its fields would be dropped/misapplied by a tag fold. *)
  let t2 =
    U.Case
      ( U.Case
          ( u_eq (i_const 1) (i_const 1),
            [ U.Constr (0, [ i_const 3 ]); U.Constr (1, []) ] ),
        [ u_lam "y" (u_add (u_var "y") (i_const 10)); i_const 77 ] )
  in
  assert_equal ~msg:"D2 reg2: original evaluates to 77" 77
    (eval_int "D2 fielded-const original" t2);
  let after2 = Opt.case_scrutinee_fusion t2 in
  assert_equal ~msg:"D2-: fielded const branch refused" t2 after2;
  assert_equal ~msg:"D2-: fielded const matches -O0" 77
    (eval_int "D2 fielded-const after" after2)

(* ------------------------------------------------------------------ *)
(* Shared IR fixtures for D3/D4 (mirrors the Wave 3e mini shape).       *)
(* ------------------------------------------------------------------ *)

let mini ?purpose ?(params = []) ?(fns = []) name body =
  {
    IR.prog_name = name; language_id = None;
    purpose;
    script_params = params;
    check_policy = IR.Strict_lengths;
    source_path = "wave1a.cabol";
    fns;
    body;
  }

let bare_ctx ?(inputs = []) ?(outputs = []) () =
  ctx_of ~inputs ~outputs
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer:(uC 1 []) ~scriptinfo:(uC 1 [])
    ()

let req_int name e expected rest =
  reqn name (ebinop IR.Eq e (eint expected)) rest

let emapfold m acc_ty init acc key value body =
  IR.EMapFold
    ( {
        map_fold_map = m;
        map_fold_acc_ty = acc_ty;
        map_fold_acc_init = init;
        map_fold_acc = acc;
        map_fold_key = key;
        map_fold_value = value;
        map_fold_body = body;
      },
      fresh_sp () )

let eval_ir_accept label prog =
  let _out, arts = compile_outcome O.O1 prog in
  match ER.evaluate_validator_with_data arts (bare_ctx ()) with
  | ER.Success _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected accept, got %s" label
           (ER.string_of_outcome other))

(* ------------------------------------------------------------------ *)
(* D3: EMapFold forward ledger-map order (R1-1 ruling 1A).            *)
(* ------------------------------------------------------------------ *)

let policy_q = Bytes.make 28 'Q'
let token_u2 = Bytes.of_string "U2"
let token_t = Bytes.of_string "T"

(* Ledger order: policy_b assets sum 12 first, policy_q sum 2 second.
   Non-commutative body acc*10 + inner_sum:
   forward visit => ((0*10 + 12) * 10) + 2 = 122 (contract, 1A);
   reverse visit => ((0*10 + 2) * 10) + 12 = 32 (pre-1A behaviour). *)
let mint_prog expected =
  let inner =
    emapfold (evar "inner") IR.TInt (eint 0) "s2" "tok" "q"
      (ebinop IR.Add (evar "s2") (evar "q"))
  in
  let body =
    ebinop IR.Add
      (ebinop IR.Mul (evar "s") (eint 10))
      inner
  in
  mini "wave1a-mapfold-order"
    (req_int "order"
       (emapfold (IR.ETxMintData (fresh_sp ())) IR.TInt (eint 0) "s" "pol"
          "inner" body)
       expected eunit)

let mint_ctx () =
  ctx_of
    ~mint:
      [
        (uB policy_b, uM [ (uB token_b, uI 9); (uB token_u2, uI 3) ]);
        (uB policy_q, uM [ (uB token_t, uI 2) ]);
      ]
    ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer:(uC 1 []) ~scriptinfo:(uC 1 [])
    ()

let eval_ir_accept_mint label prog =
  let _out, arts = compile_outcome O.O1 prog in
  match ER.evaluate_validator_with_data arts (mint_ctx ()) with
  | ER.Success _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected accept, got %s" label
           (ER.string_of_outcome other))

let eval_ir_reject_mint label prog =
  let _out, arts = compile_outcome O.O1 prog in
  match ER.evaluate_validator_with_data arts (mint_ctx ()) with
  | ER.Failure _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected reject, got %s" label
           (ER.string_of_outcome other))

let test_mapfold_forward_order _ =
  (* +: documented forward order (122, R1-1 ruling 1A). *)
  eval_ir_accept_mint "D3+ forward order" (mint_prog 122);
  (* -: reverse order (32) is ruled out. *)
  eval_ir_reject_mint "D3- reverse order ruled out" (mint_prog 32);
  (* reg: commutative sum over the same map stays 14 in any order. *)
  let inner =
    emapfold (evar "inner") IR.TInt (evar "s") "s2" "tok" "q"
      (ebinop IR.Add (evar "s2") (evar "q"))
  in
  let prog =
    mini "wave1a-mapfold-sum"
      (req_int "sum"
         (emapfold (IR.ETxMintData (fresh_sp ())) IR.TInt (eint 0) "s"
            "pol" "inner" inner)
         14 eunit)
  in
  eval_ir_accept_mint "D3 reg commutative sum" prog

(* ------------------------------------------------------------------ *)
(* D4: MapData (MkNilPairData ()).                                     *)
(* ------------------------------------------------------------------ *)

let nil_pair_data sp =
  IR.EUnop (IR.MkNilPairData, IR.EUnit sp, sp)

let test_mknil_pair_data_ir _ =
  let sp = fresh_sp () in
  let empty_map = IR.EUnop (IR.MapData, nil_pair_data sp, sp) in
  (* +: kind is Map (1) and UnMapData length is 0. *)
  let prog =
    mini "wave1a-mknil"
      (req_int "kind"
         (IR.EDataKind (empty_map, fresh_sp ()))
         1
         (req_int "len"
            (IR.EListLen (IR.EUnop (IR.UnMapData, empty_map, fresh_sp ()),
                          fresh_sp ()))
            0 eunit))
  in
  eval_ir_accept "D4+ empty map kind/len" prog;
  (* -: non-unit MkNilPairData operand refuses at typecheck. *)
  (match IR.validate (mini "wave1a-mknil-bad"
                         (IR.EUnop (IR.MapData,
                                    IR.EUnop (IR.MkNilPairData, eint 1,
                                              fresh_sp ()),
                                    fresh_sp ()))) with
   | Ok () -> assert_failure "D4-: MkNilPairData(int) must refuse"
   | Error _ -> ());
  (* -: MapData over a non-list refuses at typecheck. *)
  (match IR.validate (mini "wave1a-mapdata-bad"
                         (IR.EUnop (IR.MapData, eint 1, fresh_sp ()))) with
   | Ok () -> assert_failure "D4-: MapData(int) must refuse"
   | Error _ -> ())

let cabol_compile_eval label code =
  match Cabol_parser.Parse.parse_string ~filename:"wave1a.cabol" code with
  | Error err ->
      assert_failure
        (label ^ ": parse: " ^ Cabol_parser.Parse.format_error err)
  | Ok program -> (
      match
        Cabol_cir.compile ~source_path:"wave1a.cabol"
          ~policy:Cabol_common.Check_policy.all_on
          (Cabol_backend.Backend_config.default ())
          program
      with
      | Error ds ->
          assert_failure
            (label ^ ": compile: "
             ^ String.concat "; " (List.map D.to_string ds))
      | Ok out -> (
          match out.CC.artifacts with
          | None -> assert_failure (label ^ ": no artifacts")
          | Some arts -> arts))

let test_mknil_pair_data_cabol _ =
  (* reg e2e: shipped CABOL intrinsic MK-NIL-PAIR-DATA. *)
  let arts =
    cabol_compile_eval "D4 CABOL"
      {|IDENTIFICATION DIVISION.
CONTRACT-ID. WAVE1A-MKNIL.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-M USAGE DATA.
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 0.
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
        CALL "mk-nil-pair-data" RETURNING WS-M.
        CALL "map-entry-count" USING WS-M RETURNING WS-N.
        IF WS-N = 0
           ACCEPT
        ELSE
           REJECT
        END-IF.
END CONTRACT WAVE1A-MKNIL.
|}
  in
  let cabol_ctx =
    ctx_of ~inputs:[] ~outputs:[]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 1 [])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ()
  in
  (match ER.evaluate_validator_with_data arts cabol_ctx with
   | ER.Success _ -> ()
   | other ->
       assert_failure
         (Printf.sprintf "D4 reg CABOL: expected accept, got %s"
            (ER.string_of_outcome other)));
  (* -: MK-NIL-PAIR-DATA with a USING parameter refuses at compile. *)
  (match
     Cabol_parser.Parse.parse_string ~filename:"wave1a.cabol"
       {|IDENTIFICATION DIVISION.
CONTRACT-ID. WAVE1A-MKNIL-BAD.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-M USAGE DATA.
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 0.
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
        CALL "mk-nil-pair-data" USING WS-N RETURNING WS-M.
        ACCEPT.
END CONTRACT WAVE1A-MKNIL-BAD.
|}
   with
   | Error _ -> ()
   | Ok program -> (
       match
         Cabol_cir.compile ~source_path:"wave1a.cabol"
           ~policy:Cabol_common.Check_policy.all_on
           (Cabol_backend.Backend_config.default ())
           program
       with
       | Error _ -> ()
       | Ok _ -> assert_failure "D4-: MK-NIL-PAIR-DATA USING must refuse"))

(* ------------------------------------------------------------------ *)
(* D5: PIC widths, count-includes-symbol.                              *)
(* ------------------------------------------------------------------ *)

let pic_cases =
  [
    ("9", 1);
    ("99", 2);
    ("9(4)", 4);
    ("99(3)", 4);
    ("999(2)", 4);
    ("X(3)X", 4);
    ("XX(2)", 3);
    ("S9(5)V99", 7);
    ("9(5)V9(2)", 7);
    ("A(4)", 4);
    ("XXXX", 4);
    ("9X9", 3);
    ("ZZZ9", 4);
    ("9(8)X", 9);
    ("s9(5)v99", 7);
  ]

let test_pic_agreement _ =
  List.iter
    (fun (pic, expected) ->
      assert_equal ~msg:("D5+ pic_length " ^ pic) expected
        (Cabol_cps.Redefines_utils.pic_length pic);
      assert_equal ~msg:("D5+ pic_display_length " ^ pic) expected
        (Cabol_cir.pic_display_length pic);
      assert_equal ~msg:("D5+ midnight pic_width " ^ pic)
        (Some expected) (Cabol_midnight.Midnight_ir.pic_width pic))
    pic_cases;
  (* Editing positions counted by the display-length sites. *)
  assert_equal ~msg:"D5+ pic_length editing" 7
    (Cabol_cps.Redefines_utils.pic_length "$$$9.99");
  assert_equal ~msg:"D5+ pic_display_length editing" 7
    (Cabol_cir.pic_display_length "$$$9.99");
  (* -: malformed pictures are handled cleanly (no crash, floor 1
     for the total-length sites; the repeat binds only to a real
     preceding symbol). *)
  List.iter
    (fun (pic, expected) ->
      assert_equal ~msg:("D5- malformed pic_length " ^ pic) expected
        (Cabol_cps.Redefines_utils.pic_length pic))
    [ ("9(", 1); ("9()", 1); ("9(x)", 1); ("(3)", 1); ("", 1); ("S", 1) ];
  (* reg: the exact run*reps regression cases. Old run*reps gave
     99(3)=6, 999(2)=6, XX(2)=4; pinned rule gives 4, 4, 3. *)
  assert_equal 4 (Cabol_cps.Redefines_utils.pic_length "99(3)");
  assert_equal 4 (Cabol_cps.Redefines_utils.pic_length "999(2)");
  assert_equal 3 (Cabol_cps.Redefines_utils.pic_length "XX(2)")

let pic_value_program pic value =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. WAVE1A-PIC.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-X PIC %s VALUE "%s".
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
        ACCEPT.
END CONTRACT WAVE1A-PIC.
|}
    pic value

let move_program pic literal =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. WAVE1A-PICMOVE.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-X PIC %s.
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
        MOVE "%s" TO WS-X.
        ACCEPT.
END CONTRACT WAVE1A-PICMOVE.
|}
    pic literal

let compile_ok label code =
  match Cabol_parser.Parse.parse_string ~filename:"wave1a.cabol" code with
  | Error err ->
      assert_failure
        (label ^ ": parse: " ^ Cabol_parser.Parse.format_error err)
  | Ok program -> (
      match
        Cabol_cir.compile ~source_path:"wave1a.cabol"
          ~policy:Cabol_common.Check_policy.all_on
          (Cabol_backend.Backend_config.default ())
          program
      with
      | Error ds ->
          assert_failure
            (label ^ ": compile: "
             ^ String.concat "; " (List.map D.to_string ds))
      | Ok _ -> ())

let compile_refused label code =
  match Cabol_parser.Parse.parse_string ~filename:"wave1a.cabol" code with
  | Error _ -> ()
  | Ok program -> (
      match
        (try
           match
             Cabol_cir.compile ~source_path:"wave1a.cabol"
               ~policy:Cabol_common.Check_policy.all_on
               (Cabol_backend.Backend_config.default ())
               program
           with
           | Ok _ -> `Ok
           | Error _ -> `Refused
         with _ -> `Refused)
      with
      | `Refused -> ()
      | `Ok -> assert_failure (label ^ ": expected refusal"))

let test_pic_value_width _ =
  (* +: PIC XX(2) is width 3 ([X] + [X(2)]), so a 3-byte VALUE fits;
     the old char-count site measured 2 and refused. PIC numeric
     VALUEs are quoted literals here, so the pictures are X-type. *)
  compile_ok "D5+ XX(2) VALUE abc" (pic_value_program "XX(2)" "abc");
  compile_ok "D5+ X(3)X VALUE abcd" (pic_value_program "X(3)X" "abcd");
  (* -: 2-byte VALUE on width-3 picture refuses. *)
  compile_refused "D5- XX(2) VALUE ab" (pic_value_program "XX(2)" "ab");
  (* MOVE literal width (source_strings site) agrees. *)
  compile_ok "D5+ MOVE abc to XX(2)" (move_program "XX(2)" "abc");
  compile_refused "D5- MOVE ab to XX(2)" (move_program "XX(2)" "ab");
  (* Wave-5A 2a: edited PIC widths count every display position.
     +: PIC XBX (width 3: B is a blank-insertion position) takes a
     3-byte VALUE (old X/9/A-only count said 2 and refused); the
     repeat form X(2)B(2) is width 4 likewise.
     -: 2-byte and 4-byte VALUEs on width-3 XBX refuse. (Numeric
     edited PICs like Z(3) are covered by the shared canonical
     [pic_length] agreement asserts above; a quoted VALUE there is
     CBL-76's alphanumeric refusal, a separate rule.) *)
  compile_ok "W5A2a+ PIC XBX VALUE 3 bytes"
    (pic_value_program "XBX" "a b");
  compile_ok "W5A2a+ PIC X(2)B(2) VALUE 4 bytes"
    (pic_value_program "X(2)B(2)" "ab  ");
  compile_refused "W5A2a- PIC XBX VALUE 2 bytes"
    (pic_value_program "XBX" "ab");
  compile_refused "W5A2a- PIC XBX VALUE 4 bytes"
    (pic_value_program "XBX" "abcd")

(* Wave-5A 2b/2d: unsigned stores take abs; REDEFINES edited offsets;
   mixed-kind whole-base REDEFINES refuses. Value-level ACCEPT. *)

let unsigned_program stmt expect =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. WAVE5A-UNSIGNED.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-U PIC 9(3) VALUE 5.
77 WS-S PIC S9(3) VALUE 0.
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
        %s
        IF %s
           ACCEPT
        ELSE
           REJECT
        END-IF.
END CONTRACT WAVE5A-UNSIGNED.
|}
    stmt expect

let eval_accepts label code =
  let arts = cabol_compile_eval label code in
  let cabol_ctx =
    ctx_of ~inputs:[] ~outputs:[]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 1 [])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ()
  in
  match ER.evaluate_validator_with_data arts cabol_ctx with
  | ER.Success _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected accept, got %s" label
           (ER.string_of_outcome other))

let eval_rejects label code =
  let arts = cabol_compile_eval label code in
  let cabol_ctx =
    ctx_of ~inputs:[] ~outputs:[]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 1 [])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ()
  in
  match ER.evaluate_validator_with_data arts cabol_ctx with
  | ER.Success _ ->
      assert_failure (label ^ ": expected reject, got accept")
  | _ -> ()

let test_unsigned_abs _ =
  (* +: MOVE/ADD/SUBTRACT into unsigned PIC 9(3) store abs. *)
  eval_accepts "W5A2b+ MOVE -7 unsigned"
    (unsigned_program "MOVE -7 TO WS-U." "WS-U = 7");
  eval_accepts "W5A2b+ SUBTRACT 12 FROM unsigned 5"
    (unsigned_program "SUBTRACT 12 FROM WS-U." "WS-U = 7");
  eval_accepts "W5A2b+ ADD -12 TO unsigned 5"
    (unsigned_program "ADD -12 TO WS-U." "WS-U = 7");
  (* reg: signed PIC S9(3) keeps the negative sign. *)
  eval_accepts "W5A2b reg signed MOVE -7"
    (unsigned_program "MOVE -7 TO WS-S." "WS-S = -7");
  (* -: an unsigned store is never negative afterwards. *)
  eval_rejects "W5A2b- unsigned MOVE -7 equals -7"
    (unsigned_program "MOVE -7 TO WS-U." "WS-U = -7")

let test_redefines_edited_offset _ =
  (* +/reg: edited PIC lengths are canonical in REDEFINES windows:
     the alias leaf after PIC XBX sits at display offset 3 (the old
     local pic length counted only the two X positions), so WS-R2
     reads "de", not "cd". *)
  eval_accepts "W5A2d1+ edited offset WS-R2"
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. WAVE5A-REDEF.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-BASE PIC XBXBX VALUE "abcde".
01 WS-REC REDEFINES WS-BASE.
   05 WS-R1 PIC XBX.
   05 WS-R2 PIC XX.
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
        IF WS-R2 = "de"
           ACCEPT
        ELSE
           REJECT
        END-IF.
END CONTRACT WAVE5A-REDEF.
|}

let test_redefines_mixed_refused _ =
  (* -: mixed-kind whole-base REDEFINES (numeric base, alphanumeric
     alias read) refuses at compile instead of big-endian converting. *)
  compile_refused "W5A2d2- mixed-kind whole-base REDEFINES"
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. WAVE5A-REDEF-MIX.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-N PIC 9(4) VALUE 1234.
77 WS-A REDEFINES WS-N PIC X(4).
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
        DISPLAY WS-A.
        ACCEPT.
END CONTRACT WAVE5A-REDEF-MIX.
|};
  (* reg: same-kind REDEFINES still compiles and evaluates. *)
  eval_accepts "W5A2d2 reg same-kind REDEFINES"
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. WAVE5A-REDEF-OK.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-DATE PIC 9(8) VALUE 20241231.
01 WS-YEAR REDEFINES WS-DATE PIC 9(4).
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
        IF WS-YEAR = 2024
           ACCEPT
        ELSE
           REJECT
        END-IF.
END CONTRACT WAVE5A-REDEF-OK.
|}

let () =
  run_test_tt_main
    ("wave1a-p0s"
     >::: [
            "D1 compact closing paren" >:: test_compact_closing_paren;
            "D2 safe const fusion" >:: test_case_fusion_safe_const;
            "D2 fielded fusion refused" >:: test_case_fusion_fielded_refused;
            "D3 EMapFold forward order" >:: test_mapfold_forward_order;
            "D4 MkNilPairData IR" >:: test_mknil_pair_data_ir;
            "D4 MK-NIL-PAIR-DATA CABOL" >:: test_mknil_pair_data_cabol;
            "D5 PIC agreement" >:: test_pic_agreement;
            "D5 PIC VALUE/MOVE width" >:: test_pic_value_width;
            "W5A unsigned abs MOVE/ADD/SUBTRACT" >:: test_unsigned_abs;
            "W5A REDEFINES edited offset" >:: test_redefines_edited_offset;
            "W5A REDEFINES mixed-kind refused"
            >:: test_redefines_mixed_refused;
          ])
