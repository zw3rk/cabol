(** Forthano Wave 1 gates: the symbolic stack-effect verifier —
    underflow, branch mismatch, return-stack invariance (branches and
    loop bodies), [ERROR -> bottom], [CASE] payloads/exhaustiveness,
    purpose gating, nominal ranges/lengths. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module Check = Cabol_forthano.Forthano.Check

let codes src =
  let (ds, _) = Check.check_source ~path:"test.4th" src in
  List.map (fun d -> d.D.code) ds

let has_code code src = List.mem code (codes src)
let no_error label src =
  let (ds, _) = Check.check_source ~path:"test.4th" src in
  assert_bool
    (label ^ ": expected clean check, got "
     ^ String.concat "; " (List.map D.to_string ds))
    (not (D.has_error ds))

let prog body_words =
  body_words ^ "\nENTRY SPENDING VALIDATE\n"

let test_valid _ =
  no_error "vesting-shape"
    (prog
       {|RECORD VESTING-DATUM 0 BENEFICIARY:PKH DEADLINE:POSIX END
: VALIDATE ( vesting-datum data -- bool )
  DROP DUP >BENEFICIARY SIGNED-BY?
  SWAP >DEADLINE STARTS-AFTER? AND ;|})

let test_underflow _ =
  assert_bool "underflow"
    (has_code "FRTH-E-UNDERFLOW"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP + 0= ;|}))

let test_branch_mismatch _ =
  assert_bool "branch depth mismatch"
    (has_code "FRTH-E-BRANCH"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP TRUE IF 1 ELSE 1 2 THEN DROP TRUE ;|}))

let test_rstack_branch _ =
  assert_bool "rstack branch mismatch"
    (has_code "FRTH-E-RSTACK"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP TRUE IF 1 >R ELSE THEN TRUE ;|}))

let test_rstack_loop_leak _ =
  assert_bool "rstack loop leak"
    (has_code "FRTH-E-RSTACK"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP 0 3 0 DO 1 >R LOOP DROP TRUE ;|}))

let test_loop_invariant _ =
  assert_bool "loop body not invariant"
    (has_code "FRTH-E-LOOP"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP 0 3 0 DO 1 LOOP TRUE ;|}));
  assert_bool "loop bound"
    (has_code "FRTH-E-UNBOUNDED"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP 0 4097 0 DO LOOP TRUE ;|}))

let test_error_bottom _ =
  no_error "ERROR bottom unifies with sibling"
    (prog
       {|RECORD D 0 X:INT END
: F ( int bool -- int ) IF 1 + ELSE ERROR THEN ;
: VALIDATE ( d data -- bool ) DROP DROP 7 TRUE F 0= ;|})

let test_own_policy_purpose _ =
  let src =
    {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP OWN-POLICY DROP TRUE ;
ENTRY SPENDING VALIDATE
|}
  in
  assert_bool "own-policy purpose gate"
    (has_code "FRTH-E-PURPOSE" src)

let test_nominal _ =
  assert_bool "lov/int mix refused"
    (has_code "FRTH-E-TYPE-MIX"
       (prog
          {|RECORD D 0 P:LOV Q:INT END
: VALIDATE ( d data -- bool ) DROP DUP >P SWAP >Q + DROP TRUE ;|}));
  assert_bool "hex length for pkh"
    (has_code "FRTH-E-LEN"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP 0x00 SIGNED-BY? ;|}));
  assert_bool "bps literal range"
    (has_code "FRTH-E-RANGE"
       (prog
          {|RECORD D 0 X:INT END
: F ( int -- bps ) 20000 ;
: VALIDATE ( d data -- bool ) DROP DROP 1 F DROP TRUE ;|}))

let test_case _ =
  assert_bool "case not exhaustive"
    (has_code "FRTH-E-CASE"
       (prog
          {|ENUM E A:0 B:1 END
RECORD D 0 X:INT END
: VALIDATE ( d e -- bool ) CASE A OF TRUE ENDOF ENDCASE ;|}));
  no_error "case payload auto-push"
    (prog
       {|VARIANT V R:0:FEE:BPS S:1:AT:POSIX END
RECORD D 0 X:INT END
: VALIDATE ( d v -- bool )
  CASE
    R OF DROP DROP TRUE ENDOF
    S OF DROP DROP TRUE ENDOF
  ENDCASE ;|})

let test_fold_invariant _ =
  assert_bool "fold body not invariant"
    (has_code "FRTH-E-LOOP"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP 0 FOLD-TX-MINT 1 ENDFOLD DROP TRUE ;|}))

let test_recursion_and_names _ =
  assert_bool "self recursion refused"
    (has_code "FRTH-E-RECURSION"
       (prog
          {|RECORD D 0 X:INT END
: F ( int -- int ) F ;
: VALIDATE ( d data -- bool ) DROP DROP 1 F DROP TRUE ;|}));
  assert_bool "unknown word"
    (has_code "FRTH-E-NAME"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP NOSUCHWORD TRUE ;|}))

let test_div0 _ =
  assert_bool "literal div0"
    (has_code "FRTH-E-DIV0"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP 1 0 / DROP TRUE ;|}))

let test_c2_reserved_prefix _ =
  assert_bool "FR_REDEEMER param reserved"
    (has_code "FRTH-E-RESERVED"
       (prog
          {|PARAM FR_REDEEMER PKH
RECORD D 0 X:INT END
: VALIDATE ( d pkh -- bool ) DROP DROP FR_REDEEMER SIGNED-BY? ;|}));
  assert_bool "frth_ param reserved"
    (has_code "FRTH-E-RESERVED"
       (prog
          {|PARAM FRTH_OWNER PKH
RECORD D 0 X:INT END
: VALIDATE ( d pkh -- bool ) DROP DROP TRUE ;|}));
  assert_bool "frth$ word reserved"
    (has_code "FRTH-E-RESERVED"
       (prog
          {|RECORD D 0 X:INT END
: FRTH$FOO ( int -- int ) ;
: VALIDATE ( d data -- bool ) DROP DROP TRUE ;|}))

let test_c3_schema_bounds _ =
  let buf = Buffer.create 1024 in
  Buffer.add_string buf "RECORD R0 0 A:LOV B:LOV END\n";
  for i = 1 to 30 do
    Buffer.add_string buf
      (Printf.sprintf "RECORD R%d 0 A:R%d B:R%d END\n" i (i - 1) (i - 1))
  done;
  Buffer.add_string buf
    ": VALIDATE ( r30 data -- bool ) DROP DROP TRUE ;\nENTRY SPENDING VALIDATE\n";
  assert_bool "schema DAG bounded"
    (has_code "FRTH-E-CODEC" (Buffer.contents buf))

let test_c4_join_and_loop_soundness _ =
  assert_bool "BAD-BPS refused"
    (has_code "FRTH-E-TYPE-MIX"
       (prog
          {|RECORD D 0 X:INT END
: BAD-BPS ( bool -- bps ) IF 999999 ELSE 5 THEN ;
: VALIDATE ( d data -- bool ) DROP DROP TRUE BAD-BPS DROP TRUE ;|}));
  assert_bool "SMUGGLE-BPS refused"
    (has_code "FRTH-E-TYPE-MIX"
       (prog
          {|RECORD D 0 X:INT END
: SMUGGLE-BPS ( int -- bps ) 0 1 0 DO DROP DUP LOOP NIP ;
: VALIDATE ( d data -- bool ) DROP DROP 7 SMUGGLE-BPS DROP TRUE ;|}));
  assert_bool "OVERFLOW-BPS refused"
    (has_code "FRTH-E-TYPE-MIX"
       (prog
          {|RECORD D 0 X:INT END
: OVERFLOW-BPS ( -- bps ) 0 100 0 DO 1000 + LOOP ;
: VALIDATE ( d data -- bool ) DROP DROP OVERFLOW-BPS DROP TRUE ;|}))

let rejected src =
  let (ds, _) = Check.check_source ~path:"test.4th" src in
  D.has_error ds

let test_new_c1_fixpoint _ =
  assert_bool "C1 return-stack bytes->pkh bypass refused"
    (rejected
       {|RECORD D 0 X:INT END
: USE-PKH ( pkh -- bool ) SIGNED-BY? ;
: VALIDATE ( bytes data -- bool )
  DROP
  0x0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a >R
  FALSE 2 0 DO DROP R> USE-PKH OVER >R LOOP
  NIP R> DROP ;
ENTRY SPENDING VALIDATE
|});
  assert_bool "C1 return-stack int->bps bypass refused"
    (rejected
       {|RECORD D 0 X:INT END
: USE-BPS ( bps -- bool ) BPS>INT 999999 = ;
: VALIDATE ( int data -- bool )
  DROP
  0 >R
  FALSE 2 0 DO DROP R> USE-BPS OVER >R LOOP
  NIP R> DROP ;
ENTRY SPENDING VALIDATE
|});
  assert_bool "C1 4-slot DO shift-register int->bps refused"
    (rejected
       {|RECORD D 0 X:INT END
: SMUGGLE-BPS ( int -- bps )
  0 0 0 0 5 0 DO DROP >R >R >R DUP R> R> R> LOOP
  >R DROP DROP DROP DROP R> ;
: VALIDATE ( int data -- bool ) DROP SMUGGLE-BPS BPS>INT 999999 = ;
ENTRY SPENDING VALIDATE
|});
  assert_bool "C1 4-slot FOLD-LIST shift-register int->bps refused"
    (rejected
       {|RECORD D 0 X:INT END
: SMUGGLE-BPS-FOLD ( int list<int> -- bps )
  >R 0 0 0 0 R>
  FOLD-LIST DROP >R >R >R DUP R> R> R> ENDFOLD
  >R DROP DROP DROP DROP R> ;
: VALIDATE ( int list<int> -- bool )
  SMUGGLE-BPS-FOLD BPS>INT 999999 = ;
ENTRY SPENDING VALIDATE
|})

let test_new_m1_bounds _ =
  let deep =
    String.concat "" (List.init 22 (fun _ -> "LIST<")) ^ "INT"
    ^ String.concat "" (List.init 22 (fun _ -> ">"))
  in
  assert_bool "M1 22-deep LIST on PARAM refused"
    (has_code "FRTH-E-CODEC"
       (prog
          (Printf.sprintf
             "PARAM DEEP %s\n: VALIDATE ( int data -- bool ) DROP DROP TRUE ;"
             deep)));
  assert_bool "M1 22-deep LIST on word effect refused"
    (has_code "FRTH-E-CODEC"
       (prog
          (Printf.sprintf
             ": VALIDATE ( %s data -- bool ) DROP DROP TRUE ;" deep)))

let test_h4_tuck _ =
  no_error "TUCK two-input"
    (prog
       {|RECORD D 0 X:INT END
: F ( int int -- int int int ) TUCK ;
: VALIDATE ( d data -- bool ) DROP DROP 1 2 F DROP DROP DROP TRUE ;|})

let test_h6_fold_rstack _ =
  assert_bool "fold return-stack slot mismatch"
    (has_code "FRTH-E-RSTACK"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( int data -- bool )
  DROP DROP 1 >R
  0 FOLD-TX-OUTPUTS R> DROP TRUE >R ENDFOLD
  DROP R> 0= ;|}))

let test_m3_ordering _ =
  assert_bool "hex ordering refused"
    (has_code "FRTH-E-TYPE-MIX"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( d data -- bool ) DROP DROP 0x01 0x02 < DROP TRUE ;|}));
  assert_bool "pkh ordering refused"
    (has_code "FRTH-E-TYPE-MIX"
       (prog
          {|RECORD D 0 H:PKH END
: VALIDATE ( d data -- bool ) DROP >H 0x00000000000000000000000000000000000000000000000000000000 < DROP TRUE ;|}))

let test_m4_validations _ =
  assert_bool "duplicate record field"
    (has_code "FRTH-E-DUP"
       (prog
          {|RECORD R 0 X:INT X:PKH END
: VALIDATE ( r data -- bool ) DROP DROP TRUE ;|}));
  assert_bool "duplicate variant field"
    (has_code "FRTH-E-DUP"
       (prog
          {|VARIANT V A:0:X:INT:X:INT B:1 END
: VALIDATE ( int v -- bool ) DROP DROP TRUE ;|}));
  assert_bool "zero-arm variant"
    (has_code "FRTH-E-CODEC"
       (prog
          {|VARIANT V END
: VALIDATE ( int data -- bool ) DROP DROP TRUE ;|}));
  assert_bool "zero-arm enum"
    (has_code "FRTH-E-CODEC"
       (prog
          {|ENUM E END
: VALIDATE ( int data -- bool ) DROP DROP TRUE ;|}));
  assert_bool "keyword shadow IF"
    (has_code "FRTH-E-DUP"
       (prog
          {|RECORD D 0 X:INT END
: IF ( int -- int ) ;
: VALIDATE ( d data -- bool ) DROP DROP TRUE ;|}));
  assert_bool "projection shadow >FOO"
    (has_code "FRTH-E-DUP"
       (prog
          {|RECORD D 0 X:INT END
: >FOO ( int -- int ) ;
: VALIDATE ( d data -- bool ) DROP DROP TRUE ;|}));
  assert_bool "decode shadow"
    (has_code "FRTH-E-DUP"
       (prog
          {|RECORD D 0 X:INT END
: DECODE-D ( data -- d ) ;
: VALIDATE ( d data -- bool ) DROP DROP TRUE ;|}));
  assert_bool "param collides with enum literal"
    (has_code "FRTH-E-DUP"
       (prog
          {|ENUM E A:0 B:1 END
PARAM A INT
: VALIDATE ( int data -- bool ) DROP DROP TRUE ;|}));
  assert_bool "invalid param name"
    (has_code "FRTH-E-NAME"
       (prog
          {|PARAM BAD?NAME INT
: VALIDATE ( int data -- bool ) DROP DROP TRUE ;|}))

let test_c5_decode_empty _ =
  assert_bool "DECODE- refused cleanly"
    (has_code "FRTH-E-NAME"
       (prog
          {|RECORD D 0 X:INT END
: VALIDATE ( data data -- bool ) DROP DECODE- DROP TRUE ;|}))


let () =
  run_test_tt_main
    ("forthano_check" >:::
     [ "valid program" >:: test_valid;
       "stack underflow" >:: test_underflow;
       "branch mismatch" >:: test_branch_mismatch;
       "return-stack branch" >:: test_rstack_branch;
       "return-stack loop leak" >:: test_rstack_loop_leak;
       "loop invariant and bound" >:: test_loop_invariant;
       "ERROR bottom" >:: test_error_bottom;
       "OWN-POLICY purpose" >:: test_own_policy_purpose;
       "nominal ranges and lengths" >:: test_nominal;
       "CASE payloads and exhaustiveness" >:: test_case;
       "fold invariant" >:: test_fold_invariant;
       "recursion and names" >:: test_recursion_and_names;
       "literal div0" >:: test_div0;
       "C2 reserved prefixes" >:: test_c2_reserved_prefix;
       "C3 schema bounds" >:: test_c3_schema_bounds;
       "C4 join/loop soundness" >:: test_c4_join_and_loop_soundness;
       "NEW-C1 full fixpoint" >:: test_new_c1_fixpoint;
       "NEW-M1 schema bounds" >:: test_new_m1_bounds;
       "H4 TUCK" >:: test_h4_tuck;
       "H6 fold return stack" >:: test_h6_fold_rstack;
       "M3 ordering" >:: test_m3_ordering;
       "M4 validations" >:: test_m4_validations;
       "C5 DECODE- empty" >:: test_c5_decode_empty ])
