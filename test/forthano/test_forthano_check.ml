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
       "literal div0" >:: test_div0 ])
