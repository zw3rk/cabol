open OUnit2
module S = Cabol_spada.Spada
module D = Cabol_backend.Diagnostic

let read_file path = In_channel.with_open_bin path In_channel.input_all

let resolve rel =
  let candidates =
    [ "../../examples/" ^ rel; "examples/" ^ rel;
      "_build/default/examples/" ^ rel ]
  in
  match List.find_opt Sys.file_exists candidates with
  | Some p -> p
  | None -> List.hd candidates

let example rel =
  let path = resolve rel in
  (path, read_file path)

let examples =
  [ example "spada/vesting.ada";
    example "spada/escrow.ada";
    example "spada/treasury_split.ada";
    example "spada/mint_policy.ada";
    example "hydra_doom/payout_invariants.ada" ]

let token_key = function
  | S.Lex.Ident s -> "id:" ^ String.lowercase_ascii s
  | S.Lex.Kw s -> "kw:" ^ s
  | S.Lex.Int z -> "int:" ^ Z.to_string z
  | S.Lex.Str s -> "str:" ^ s
  | S.Lex.Sym "(" | S.Lex.Sym ")" -> ""
  | S.Lex.Sym s -> "sym:" ^ s
  | S.Lex.Tick -> "tick"
  | S.Lex.Eof -> ""

let tokens_of path source =
  S.Lex.tokenize ~path source
  |> List.filter_map (fun t ->
         let k = token_key t.S.Lex.kind in
         if k = "" then None else Some k)

let test_roundtrip _ctx =
  List.iter
    (fun (path, source) ->
      let pkg =
        match S.parse_source ~path source with
        | Ok p -> p
        | Error ds -> assert_failure ("parse failed for " ^ path ^ ": "
                                        ^ String.concat "\n" (List.map D.to_string ds))
      in
      let pp1 = S.Pp.to_string pkg in
      let pkg2 =
        match S.parse_source ~path pp1 with
        | Ok p -> p
        | Error ds -> assert_failure ("reparse failed for " ^ path ^ ": "
                                        ^ String.concat "\n" (List.map D.to_string ds))
      in
      let pp2 = S.Pp.to_string pkg2 in
      assert_equal ~printer:(fun s -> s) pp1 pp2;
      assert_equal ~printer:(fun l -> String.concat " " l)
        (tokens_of path source) (tokens_of path pp1))
    examples

let wrap body =
  "package T is\n"
  ^ "   function F return Boolean with Validator_Entry => (Purpose => Spending);\n"
  ^ "end T;\n"
  ^ "package body T is\n"
  ^ "   function F return Boolean is\n"
  ^ body ^ "\n"
  ^ "   end F;\n"
  ^ "end T;\n"

let expect_code code source =
  match S.parse_source ~path:"golden.ada" source with
  | Ok _ -> assert_failure ("expected rejection " ^ code)
  | Error ds ->
      assert_bool ("expected " ^ code ^ " got "
                    ^ String.concat "," (List.map (fun d -> d.D.code) ds))
        (List.exists (fun d -> d.D.code = code) ds);
      ds

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then false
    else if String.sub s i m = sub then true
    else go (i + 1)
  in
  m = 0 || (n >= m && go 0)

let test_refusals _ctx =
  let ds = expect_code "SPADA-E-EQEQ" (wrap "   begin\n      return True == True;\n") in
  assert_bool "EQEQ message suggests ="
    (List.exists (fun d -> contains_sub d.D.message "write =") ds);
  let ds2 = expect_code "SPADA-E-BANGEQ" (wrap "   begin\n      return True != False;\n") in
  assert_bool "BANGEQ message suggests /="
    (List.exists (fun d -> contains_sub d.D.message "/=") ds2);
  ignore (expect_code "SPADA-E-WHILE"
    (wrap "   begin\n      while True loop\n         null;\n      end loop;\n      return True;\n"));
  ignore (expect_code "SPADA-E-GOTO"
    (wrap "   begin\n      goto Done;\n      return True;\n"));
  ignore (expect_code "SPADA-E-MIXED-LOGICAL"
    (wrap "   begin\n      return True and False or True;\n"));
  ignore (expect_code "SPADA-E-UNBOUNDED-ATTR"
    (wrap "      X : Integer := Integer'Last;\n   begin\n      return True;\n"));
  ignore (expect_code "SPADA-E-OTHERS-VARIANT"
    ("package T is\n"
     ^ "   type E is (A, B);\n"
     ^ "   type R (K : E) is record\n"
     ^ "      case K is\n"
     ^ "         when A =>\n"
     ^ "            X : Integer;\n"
     ^ "         when others =>\n"
     ^ "            Y : Integer;\n"
     ^ "      end case;\n"
     ^ "   end record;\n"
     ^ "   function F return Boolean with Validator_Entry => (Purpose => Spending);\n"
     ^ "end T;\n"
     ^ "package body T is\n"
     ^ "   function F return Boolean is\n"
     ^ "   begin\n      return True;\n"
     ^ "   end F;\n"
     ^ "end T;\n"))

let test_case_insensitive _ctx =
  let src =
    "PACKAGE MixedCase IS\n"
    ^ "   FUNCTION F RETURN BOOLEAN WITH Validator_Entry => (Purpose => Spending);\n"
    ^ "END MixedCase;\n"
    ^ "PACKAGE BODY MixedCase IS\n"
    ^ "   FUNCTION F RETURN BOOLEAN IS\n"
    ^ "   BEGIN\n      RETURN TRUE;\n"
    ^ "   END F;\n"
    ^ "END MixedCase;\n"
  in
  (match S.parse_source ~path:"mixed.ada" src with
   | Ok _ -> ()
   | Error ds -> assert_failure (String.concat "\n" (List.map D.to_string ds)))

let suite =
  "SPADA parse"
  >::: [ "roundtrip token identity (5 contracts)" >:: test_roundtrip;
         "refusal goldens" >:: test_refusals;
         "case-insensitive keywords" >:: test_case_insensitive ]

let () = run_test_tt_main suite
