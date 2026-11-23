(* Lane 99 r18 (ADDENDUM 12(8), family-wide txid slot rule), narrowed
   lane 99 r20 per the r18 REVISE (controller ruling: docs, no mechanism
   change): every txid comparison on the AdaBasic forward surface — the
   script's own TxOutRef txid ([Ctx.Script.Ref.Id]) and the
   authority/spent-ref txid ([TRANSACTION_AUTHORITY_SPENT]) — accepts
   only a 64-hex literal (decoded to 32 bytes), a txid-typed declared
   constant, or a value read from the ledger context. A txid-typed
   script parameter is NOT accepted (CONTEXT and PARAMETER are mutually
   exclusive, ABAS-E2101: no PARAMETER AS TxId reaches a slot). ABAS-E2317
   fires only where the slot operand resolves to compile-time-known
   bytes; known bytes through a pass-through helper parameter or a DIM
   keep the nominal-TxId-type refusals (ABAS-E2206 / E2228 / E2245).
   There is no TxId membership slot ([IN] is PaymentKeyHash-only), no
   spent-inputs list read on the forward surface, and no CASE label
   value on a TxId scrutinee (ABAS-E2210).

   Value-level evidence through the real compiler: exact codes, messages
   and spans at default and -O1, accept/reject rows on concrete
   ScriptContext data (in-process reference CEK plus the approved pluc
   binary), and byte-identity of the new direct-literal accept with the
   declared-const accept. *)

open OUnit2

module Cli = Cabol_adabasic.Adabasic_canonical_cli
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture

let tx_a = String.make 32 '\xab'
let tx_b = String.make 32 '\xcd'

let hex_of_string s =
  String.concat ""
    (List.init (String.length s) (fun i -> Printf.sprintf "%02x" (Char.code s.[i])))

let hex_a = hex_of_string tx_a
let _hex_b = hex_of_string tx_b

let spend_source decls require =
  String.concat "\n"
    ([ "CONTRACT Probe"; "TARGET Cardano.PlutusV3"; "VALIDATOR Main";
       "SPENDING CONTEXT Ctx" ]
    @ decls @ [ require; "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ])

let mint_source decls require =
  String.concat "\n"
    ([ "CONTRACT Probe"; "TARGET Cardano.PlutusV3"; "VALIDATOR Main MINTING" ]
    @ decls
    @ [ require; "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ])

let compile ~filename source =
  Cli.compile_source ~filename source

let compile_o1 ~filename source =
  Cli.compile_source_with
    ~requested_optimization:Cabol_common.Optimization_level.O1 ~filename
    source

let diagnostics outcome =
  List.map Diagnostic.to_string outcome.Compile.diagnostics

let first_code outcome =
  match outcome.Compile.diagnostics with
  | { Diagnostic.code; _ } :: _ -> Some code
  | [] -> None

let first_diagnostic outcome =
  match outcome.Compile.diagnostics with
  | diagnostic :: _ -> Some diagnostic
  | [] -> None

let assert_refuses ~label ~filename ~code source =
  let check level outcome =
    assert_equal ~msg:(label ^ " " ^ level ^ ": code")
      ~printer:(fun x -> x)
      code
      (match first_code outcome with
      | Some found -> found
      | None -> "COMPILED");
    assert_bool
      (label ^ " " ^ level ^ ": expected no artifact")
      (outcome.Compile.artifacts = None)
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

let assert_code_and_span ~label ~filename ~code ~line ~column source =
  let check level outcome =
    match first_diagnostic outcome with
    | None -> assert_failure (label ^ " " ^ level ^ ": expected a refusal")
    | Some diagnostic ->
        assert_equal ~msg:(label ^ " " ^ level ^ ": code")
          ~printer:(fun x -> x) code diagnostic.Diagnostic.code;
        (match diagnostic.Diagnostic.primary with
        | None -> assert_failure (label ^ " " ^ level ^ ": unlocated refusal")
        | Some loc ->
            assert_equal ~msg:(label ^ " " ^ level ^ ": line")
              ~printer:string_of_int line loc.Diagnostic.line_start;
            assert_equal ~msg:(label ^ " " ^ level ^ ": column")
              ~printer:string_of_int column loc.Diagnostic.col_start)
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

let assert_compiles ~label ~filename source =
  let check level outcome =
    (match outcome.Compile.artifacts with
    | Some _ -> ()
    | None ->
        assert_failure
          (label ^ " " ^ level ^ ": expected artifacts; diags=["
          ^ String.concat "; " (diagnostics outcome)
          ^ "]"));
    assert_bool
      (label ^ " " ^ level ^ ": expected no error")
      (not (Diagnostic.has_error outcome.Compile.diagnostics))
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

let artifacts ~label ~filename source =
  let get level outcome =
    match outcome.Compile.artifacts with
    | Some arts when not (Diagnostic.has_error outcome.Compile.diagnostics)
      ->
        arts
    | _ ->
        assert_failure
          (label ^ " " ^ level ^ ": expected artifacts; diags=["
          ^ String.concat "; " (diagnostics outcome)
          ^ "]")
  in
  (get "default" (compile ~filename source), get "o1" (compile_o1 ~filename source))

(* ------------------------------------------------------------------ *)
(* Width tables: direct literals, untyped consts, keys (S1 and S2)     *)

let widths =
  [ ("w0", "");
    ("w1", "a");
    ("w6", "abc123");
    ("w31", String.make 31 'a');
    ("w32", String.make 32 'a');
    ("w62", String.make 62 'a');
    ("w63", String.make 63 'a');
    ("w64non", String.make 64 'z');
    ("w65", String.make 65 'a');
    ("w66", String.make 66 'a');
    ("w128", String.make 128 'a') ]

let key_hex = String.make 56 '4'

let test_eq_direct_widths _ =
  List.iter
    (fun (tag, literal) ->
      assert_refuses
        ~label:("eq-direct " ^ tag)
        ~filename:("eq-direct-" ^ tag ^ ".abas")
        ~code:"ABAS-E2317"
        (spend_source [] ("REQUIRE Ctx.Script.Ref.Id = \"" ^ literal ^ "\"")))
    widths

let test_eq_direct_accept _ =
  assert_compiles ~label:"eq-direct 64hex" ~filename:"eq-direct-64.abas"
    (spend_source [] ("REQUIRE Ctx.Script.Ref.Id = \"" ^ hex_a ^ "\""));
  assert_compiles ~label:"eq-direct 64hex upper" ~filename:"eq-direct-64up.abas"
    (spend_source []
       ("REQUIRE Ctx.Script.Ref.Id = \"" ^ String.uppercase_ascii hex_a
      ^ "\""))

let test_eq_raw_widths _ =
  List.iter
    (fun (tag, literal) ->
      assert_refuses
        ~label:("eq-raw " ^ tag)
        ~filename:("eq-raw-" ^ tag ^ ".abas")
        ~code:"ABAS-E2317"
        (spend_source [ "CONST R = \"" ^ literal ^ "\"" ]
           "REQUIRE Ctx.Script.Ref.Id = R"))
    widths

let test_eq_key _ =
  assert_refuses ~label:"eq-key-inline" ~filename:"eq-key.abas"
    ~code:"ABAS-E2317"
    (spend_source [] ("REQUIRE Ctx.Script.Ref.Id = PaymentKeyHash(\"" ^ key_hex ^ "\")"));
  assert_refuses ~label:"eq-key-const" ~filename:"eq-keyconst.abas"
    ~code:"ABAS-E2317"
    (spend_source
       [ "CONST K AS PaymentKeyHash = PaymentKeyHash(\"" ^ key_hex ^ "\")" ]
       "REQUIRE Ctx.Script.Ref.Id = K")

let test_auth_direct_widths _ =
  List.iter
    (fun (tag, literal) ->
      assert_refuses
        ~label:("auth-direct " ^ tag)
        ~filename:("auth-direct-" ^ tag ^ ".abas")
        ~code:"ABAS-E2317"
        (mint_source []
           ("REQUIRE TRANSACTION_AUTHORITY_SPENT(\"" ^ literal ^ "\", 0)")))
    widths

let test_auth_raw_widths _ =
  List.iter
    (fun (tag, literal) ->
      assert_refuses
        ~label:("auth-raw " ^ tag)
        ~filename:("auth-raw-" ^ tag ^ ".abas")
        ~code:"ABAS-E2317"
        (mint_source [ "CONST R = \"" ^ literal ^ "\"" ]
           "REQUIRE TRANSACTION_AUTHORITY_SPENT(R, 0)"))
    widths

let test_auth_key _ =
  assert_refuses ~label:"auth-key-const" ~filename:"auth-key.abas"
    ~code:"ABAS-E2317"
    (mint_source
       [ "CONST K AS PaymentKeyHash = PaymentKeyHash(\"" ^ key_hex ^ "\")" ]
       "REQUIRE TRANSACTION_AUTHORITY_SPENT(K, 0)")

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let assert_message_contains ~label ~filename ~needle source =
  let check level outcome =
    match first_diagnostic outcome with
    | None -> assert_failure (label ^ " " ^ level ^ ": expected a refusal")
    | Some diagnostic ->
        assert_bool
          (label ^ " " ^ level ^ ": message [" ^ diagnostic.Diagnostic.message
         ^ "] lacks [" ^ needle ^ "]")
          (contains ~needle diagnostic.Diagnostic.message)
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

(* Exact messages and spans on representative cells. *)
let test_messages_and_spans _ =
  assert_code_and_span ~label:"eq-direct 6" ~filename:"eq-d6.abas"
    ~code:"ABAS-E2317" ~line:5 ~column:29
    (spend_source [] "REQUIRE Ctx.Script.Ref.Id = \"abc123\"");
  assert_code_and_span ~label:"eq-raw 6" ~filename:"eq-r6.abas"
    ~code:"ABAS-E2317" ~line:6 ~column:29
    (spend_source [ "CONST R = \"abc123\"" ] "REQUIRE Ctx.Script.Ref.Id = R");
  assert_code_and_span ~label:"auth-direct 6" ~filename:"auth-d6.abas"
    ~code:"ABAS-E2317" ~line:4 ~column:37
    (mint_source [] "REQUIRE TRANSACTION_AUTHORITY_SPENT(\"abc123\", 0)");
  assert_code_and_span ~label:"auth-raw 6" ~filename:"auth-r6.abas"
    ~code:"ABAS-E2317" ~line:5 ~column:37
    (mint_source [ "CONST R = \"abc123\"" ]
       "REQUIRE TRANSACTION_AUTHORITY_SPENT(R, 0)");
  (* Karda-style width wording, adapted for non-literal known bytes. *)
  assert_message_contains ~label:"literal width wording" ~filename:"eq-w.abas"
    ~needle:"exactly 64 hexadecimal characters (32 bytes), got 6 characters"
    (spend_source [] "REQUIRE Ctx.Script.Ref.Id = \"abc123\"");
  assert_message_contains ~label:"named bytes wording" ~filename:"eq-n.abas"
    ~needle:"holds 6 known bytes, not a decoded 32-byte TxId"
    (spend_source [ "CONST R = \"abc123\"" ] "REQUIRE Ctx.Script.Ref.Id = R");
  assert_message_contains ~label:"key wording" ~filename:"eq-k.abas"
    ~needle:"28 bytes, not a 32-byte TxId"
    (spend_source []
       ("REQUIRE Ctx.Script.Ref.Id = PaymentKeyHash(\"" ^ key_hex ^ "\")"));
  assert_message_contains ~label:"non-hex wording" ~filename:"eq-nh.abas"
    ~needle:"must contain only hexadecimal characters"
    (spend_source []
       ("REQUIRE Ctx.Script.Ref.Id = \"" ^ String.make 64 'z' ^ "\""))

(* ------------------------------------------------------------------ *)
(* Routes: bindings, helpers, call args, <> and both orders            *)

let spend_fun funs decls require =
  String.concat "\n"
    ([ "CONTRACT Probe"; "TARGET Cardano.PlutusV3" ] @ funs
    @ [ "VALIDATOR Main"; "SPENDING CONTEXT Ctx" ]
    @ decls @ [ require; "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ])

let test_allowed_routes _ =
  (* LET alias and chains of an allowed const. *)
  assert_compiles ~label:"let-alias" ~filename:"ok-let.abas"
    (spend_source
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\""; "LET U = T"; "LET V = U" ]
       "REQUIRE Ctx.Script.Ref.Id = V");
  (* Parenthesized allowed value. *)
  assert_compiles ~label:"paren" ~filename:"ok-paren.abas"
    (spend_source
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
       "REQUIRE Ctx.Script.Ref.Id = (T)");
  (* Helpers: TxId params, nested caller names, TxId-returning call. *)
  assert_compiles ~label:"fun-eq" ~filename:"ok-funeq.abas"
    (spend_fun
       [ "FUNCTION Check(X AS TxId, Y AS TxId) AS Boolean"; "RETURN X = Y";
         "END FUNCTION" ]
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ] "REQUIRE Check(T, T)");
  assert_compiles ~label:"fun-nested" ~filename:"ok-funnest.abas"
    (spend_fun
       [ "FUNCTION Inner(A AS TxId, B AS TxId) AS Boolean"; "RETURN A = B";
         "END FUNCTION"; "FUNCTION Outer(Q AS TxId) AS Boolean";
         "RETURN Inner(Q, Q)"; "END FUNCTION" ]
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ] "REQUIRE Outer(T)");
  assert_compiles ~label:"fun-id" ~filename:"ok-funid.abas"
    (spend_fun
       [ "FUNCTION Id(X AS TxId) AS TxId"; "RETURN X"; "END FUNCTION" ]
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
       "REQUIRE Ctx.Script.Ref.Id = Id(T)");
  (* <> and both operand orders. *)
  assert_compiles ~label:"ne-const" ~filename:"ok-ne.abas"
    (spend_source
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
       "REQUIRE Ctx.Script.Ref.Id <> T");
  assert_compiles ~label:"eq-left" ~filename:"ok-left.abas"
    (spend_source
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
       "REQUIRE T = Ctx.Script.Ref.Id")

let test_helper_known_bytes _ =
  (* A known byte literal laundered through a helper is still refused. *)
  assert_refuses ~label:"fun-lit-return" ~filename:"fun-litret.abas"
    ~code:"ABAS-E2317"
    (spend_fun
       [ "FUNCTION F() AS ByteString"; "RETURN \"abc123\""; "END FUNCTION" ]
       [ "CONST R = F()" ] "REQUIRE Ctx.Script.Ref.Id = R");
  (* Raw call arguments into TxId params. *)
  assert_refuses ~label:"fun-rawcall" ~filename:"fun-rawcall.abas"
    ~code:"ABAS-E2317"
    (spend_fun
       [ "FUNCTION Check(X AS TxId, Y AS TxId) AS Boolean"; "RETURN X = Y";
         "END FUNCTION" ]
       [ "CONST R = \"abc123\""; "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
       "REQUIRE Check(R, T)");
  (* A direct short literal as a call argument. *)
  assert_refuses ~label:"fun-litcall" ~filename:"fun-litcall.abas"
    ~code:"ABAS-E2317"
    (spend_fun
       [ "FUNCTION Check(X AS TxId, Y AS TxId) AS Boolean"; "RETURN X = Y";
         "END FUNCTION" ]
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
       "REQUIRE Check(\"abc123\", T)");
  (* A 64-hex literal as a call argument is origin (i): accepted. *)
  assert_compiles ~label:"fun-litcall-64" ~filename:"ok-funlit64.abas"
    (spend_fun
       [ "FUNCTION Check(X AS TxId, Y AS TxId) AS Boolean"; "RETURN X = Y";
         "END FUNCTION" ]
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
       ("REQUIRE Check(\"" ^ hex_a ^ "\", T)"))

let test_no_membership_slot _ =
  (* There is no TxId membership: IN stays PaymentKeyHash-only. *)
  assert_refuses ~label:"in-txid" ~filename:"in-txid.abas" ~code:"ABAS-E2207"
    (spend_source
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
       "REQUIRE T IN Ctx.Signers")

(* Diagnostics the rule must not move: dynamic values keep their codes. *)
let test_unchanged_diagnostics _ =
  (* The (i) gate at the declaration keeps ABAS-E2241. *)
  assert_refuses ~label:"decl-gate" ~filename:"decl.abas" ~code:"ABAS-E2241"
    (spend_source
       [ "CONST T AS TxId = \"abc123\"" ]
       "REQUIRE Ctx.Script.Ref.Id = T");
  (* A dynamic integer in the authority slot keeps ABAS-E2245. *)
  assert_refuses ~label:"auth-int" ~filename:"auth-int.abas" ~code:"ABAS-E2245"
    (mint_source [] "REQUIRE TRANSACTION_AUTHORITY_SPENT(0, 0)");
  (* The opaque redeemer read in a txid slot keeps ABAS-E2206. *)
  assert_refuses ~label:"redeemer" ~filename:"redeemer.abas" ~code:"ABAS-E2206"
    (spend_source [] "REQUIRE Ctx.Script.Ref.Id = Ctx.Redeemer");
  (* A dynamic (non-TxId) call argument keeps ABAS-E2228. *)
  assert_refuses ~label:"dynamic-arg" ~filename:"dynarg.abas"
    ~code:"ABAS-E2228"
    (spend_fun
       [ "FUNCTION Check(X AS TxId, Y AS TxId) AS Boolean"; "RETURN X = Y";
         "END FUNCTION" ]
       [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
       "REQUIRE Check(Ctx.Redeemer, T)")

(* ------------------------------------------------------------------ *)
(* Lane 99 r20 (r18 REVISE B1): PARAMETER AS TxId reaches no slot.    *)
(* Each cell is a reviewer probe pinned verbatim (exact code + span   *)
(* at default and -O1). A Ctx read needs CONTEXT, and CONTEXT and     *)
(* PARAMETER are mutually exclusive (ABAS-E2101), so origin (ii)      *)
(* parameter is unreachable by construction.                          *)

let probe_source lines = String.concat "\n" (lines @ [ "" ])

let test_parameter_gap _ =
  (* Without a WITH block the CONTEXT body itself is refused first. *)
  assert_code_and_span ~label:"param-eq" ~filename:"param-eq.abas"
    ~code:"ABAS-LOWER" ~line:6 ~column:1
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3"; "VALIDATOR Main";
         "SPENDING CONTEXT Ctx"; "PARAMETER P AS TxId";
         "REQUIRE Ctx.Script.Ref.Id = P"; "ACCEPT"; "END VALIDATOR";
         "END CONTRACT" ]);
  (* CONTEXT + PARAMETER: mutually exclusive. *)
  assert_code_and_span ~label:"param-eq-ws" ~filename:"param-eq-ws.abas"
    ~code:"ABAS-E2101" ~line:5 ~column:1
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "VALIDATOR Main SPENDING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
         "PARAMETER P AS TxId"; "WITH Ctx.SCRIPT AS SPENDING";
         "REQUIRE Ctx.Script.Ref.Id = P"; "ACCEPT"; "END WITH";
         "END VALIDATOR"; "END CONTRACT" ]);
  assert_message_contains ~label:"param-exclusivity"
    ~filename:"param-eq-ws.abas"
    ~needle:"CONTEXT and PARAMETER are mutually exclusive"
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "VALIDATOR Main SPENDING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
         "PARAMETER P AS TxId"; "WITH Ctx.SCRIPT AS SPENDING";
         "REQUIRE Ctx.Script.Ref.Id = P"; "ACCEPT"; "END WITH";
         "END VALIDATOR"; "END CONTRACT" ]);
  assert_code_and_span ~label:"param-auth-mw"
    ~filename:"param-auth-mw.abas" ~code:"ABAS-E2101" ~line:5 ~column:1
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "VALIDATOR Main MINTING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
         "PARAMETER P AS TxId"; "WITH Ctx.SCRIPT AS MINTING";
         "REQUIRE TRANSACTION_AUTHORITY_SPENT(P, 0)";
         "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "ACCEPT"; "END WITH";
         "END VALIDATOR"; "END CONTRACT" ]);
  (* Bare PARAMETER with no CONTEXT: no supported lowering. *)
  assert_code_and_span ~label:"param-auth-bare"
    ~filename:"param-auth-bare.abas" ~code:"ABAS-E2402" ~line:3 ~column:1
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "VALIDATOR Main MINTING"; "PARAMETER P AS TxId";
         "REQUIRE TRANSACTION_AUTHORITY_SPENT(P, 0)";
         "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "ACCEPT";
         "END VALIDATOR"; "END CONTRACT" ])

(* ------------------------------------------------------------------ *)
(* Lane 99 r20 (r18 REVISE B2): shipped type errors. Known bytes that *)
(* reach a txid slot only through a pass-through helper parameter or  *)
(* a DIM assignment keep the nominal-TxId-type refusals, because the  *)
(* TxId type stops every non-TxId operand. Each cell is a reviewer    *)
(* probe pinned verbatim (exact code + span at default and -O1):      *)
(* located refusals either way, never a wrong compile. ABAS-E2317     *)
(* fires only where the operand resolves to compile-time-known bytes. *)

let test_shipped_type_errors _ =
  (* Known bytes through a pass-through helper parameter (equality). *)
  assert_code_and_span ~label:"funid-bs" ~filename:"k-funid-bs.abas"
    ~code:"ABAS-E2206" ~line:8 ~column:9
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "FUNCTION IdB(X AS ByteString) AS ByteString"; "RETURN X";
         "END FUNCTION"; "VALIDATOR Main"; "SPENDING CONTEXT Ctx";
         "REQUIRE Ctx.Script.Ref.Id = IdB(\"abc123\")"; "ACCEPT";
         "END VALIDATOR"; "END CONTRACT" ]);
  assert_code_and_span ~label:"funid-bs-let" ~filename:"k-funid-bs-let.abas"
    ~code:"ABAS-E2206" ~line:9 ~column:9
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "FUNCTION IdB(X AS ByteString) AS ByteString"; "RETURN X";
         "END FUNCTION"; "VALIDATOR Main"; "SPENDING CONTEXT Ctx";
         "LET U = IdB(\"abc123\")"; "REQUIRE Ctx.Script.Ref.Id = U";
         "ACCEPT"; "END VALIDATOR"; "END CONTRACT" ]);
  assert_code_and_span ~label:"funid-bs-const"
    ~filename:"k-funid-bs-const.abas" ~code:"ABAS-E2206" ~line:10
    ~column:9
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "FUNCTION IdB(X AS ByteString) AS ByteString"; "RETURN X";
         "END FUNCTION"; "VALIDATOR Main"; "SPENDING CONTEXT Ctx";
         "CONST R = \"abc123\""; "LET U = IdB(R)";
         "REQUIRE Ctx.Script.Ref.Id = U"; "ACCEPT"; "END VALIDATOR";
         "END CONTRACT" ]);
  (* A 28-byte key through a pass-through helper parameter. *)
  assert_code_and_span ~label:"funid-key" ~filename:"k-funid-key.abas"
    ~code:"ABAS-E2206" ~line:8 ~column:9
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "FUNCTION IdK(X AS PaymentKeyHash) AS PaymentKeyHash"; "RETURN X";
         "END FUNCTION"; "VALIDATOR Main"; "SPENDING CONTEXT Ctx";
         "REQUIRE Ctx.Script.Ref.Id = IdK(PaymentKeyHash(\"" ^ key_hex
         ^ "\"))"; "ACCEPT"; "END VALIDATOR"; "END CONTRACT" ]);
  (* Known bytes through a pass-through helper parameter (authority). *)
  assert_code_and_span ~label:"auth-funid-bs"
    ~filename:"k-auth-funid-bs.abas" ~code:"ABAS-E2245" ~line:7 ~column:37
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "FUNCTION IdB(X AS ByteString) AS ByteString"; "RETURN X";
         "END FUNCTION"; "VALIDATOR Main MINTING";
         "REQUIRE TRANSACTION_AUTHORITY_SPENT(IdB(\"abc123\"), 0)";
         "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "ACCEPT";
         "END VALIDATOR"; "END CONTRACT" ]);
  (* Known bytes through a pass-through helper parameter (call arg). *)
  assert_code_and_span ~label:"funarg-idb" ~filename:"k-funarg-idb.abas"
    ~code:"ABAS-E2228" ~line:11 ~column:32
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "FUNCTION IsT(X AS TxId, Y AS TxId) AS Boolean"; "RETURN X = Y";
         "END FUNCTION";
         "FUNCTION IdB(X AS ByteString) AS ByteString"; "RETURN X";
         "END FUNCTION"; "VALIDATOR Main"; "SPENDING CONTEXT Ctx";
         "REQUIRE IsT(Ctx.Script.Ref.Id, IdB(\"abc123\"))"; "ACCEPT";
         "END VALIDATOR"; "END CONTRACT" ]);
  (* Known bytes stored through a DIM assignment (equality). *)
  assert_code_and_span ~label:"dim-assign-bs"
    ~filename:"k-dim-assign-bs.abas" ~code:"ABAS-E2206" ~line:7 ~column:9
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3"; "VALIDATOR Main";
         "SPENDING CONTEXT Ctx"; "DIM D AS ByteString"; "D = \"abc123\"";
         "REQUIRE Ctx.Script.Ref.Id = D"; "ACCEPT"; "END VALIDATOR";
         "END CONTRACT" ]);
  assert_code_and_span ~label:"dim-assign-bs-const"
    ~filename:"k-dim-assign-bs-const.abas" ~code:"ABAS-E2206" ~line:8
    ~column:9
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3"; "VALIDATOR Main";
         "SPENDING CONTEXT Ctx"; "CONST R = \"abc123\"";
         "DIM D AS ByteString"; "D = R"; "REQUIRE Ctx.Script.Ref.Id = D";
         "ACCEPT"; "END VALIDATOR"; "END CONTRACT" ]);
  (* Known bytes compared against a TxId parameter inside a helper. *)
  assert_code_and_span ~label:"funbody-bsparam64"
    ~filename:"k-funbody-bsparam64.abas" ~code:"ABAS-E2206" ~line:4
    ~column:8
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "FUNCTION Mine(X AS TxId, Y AS ByteString) AS Boolean";
         "RETURN X = Y"; "END FUNCTION"; "VALIDATOR Main";
         "SPENDING CONTEXT Ctx";
         "REQUIRE Mine(Ctx.Script.Ref.Id, \"" ^ String.make 64 'a'
         ^ "\")"; "ACCEPT"; "END VALIDATOR"; "END CONTRACT" ]);
  (* Authority slot inside a helper body over a ByteString parameter. *)
  assert_code_and_span ~label:"auth-funbody-bsparam"
    ~filename:"k-auth-funbody-bsparam.abas" ~code:"ABAS-E2245" ~line:4
    ~column:36
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3";
         "FUNCTION AuthB(X AS ByteString) AS Boolean";
         "RETURN TRANSACTION_AUTHORITY_SPENT(X, 0)"; "END FUNCTION";
         "VALIDATOR Main MINTING"; "REQUIRE AuthB(\"abc123\")";
         "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "ACCEPT";
         "END VALIDATOR"; "END CONTRACT" ])

(* ------------------------------------------------------------------ *)
(* Lane 99 r20 (r18 REVISE N1): SELECT CASE on a TxId scrutinee takes *)
(* no CASE label value. Each cell is a reviewer probe pinned verbatim *)
(* (exact code + span at default and -O1). Located refusals, never a *)
(* wrong compile. *)

let test_select_case_gap _ =
  assert_code_and_span ~label:"select-case-lit"
    ~filename:"k-select-case-lit.abas" ~code:"ABAS-E2210" ~line:6 ~column:1
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3"; "VALIDATOR Main";
         "SPENDING CONTEXT Ctx"; "SELECT CASE Ctx.Script.Ref.Id";
         "CASE \"" ^ String.make 64 'a' ^ "\""; "REQUIRE 1 = 1";
         "CASE ELSE"; "REQUIRE 1 = 1"; "END SELECT"; "ACCEPT";
         "END VALIDATOR"; "END CONTRACT" ]);
  assert_message_contains ~label:"select-case-lit-msg"
    ~filename:"k-select-case-lit.abas"
    ~needle:"string literals are diagnostic text"
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3"; "VALIDATOR Main";
         "SPENDING CONTEXT Ctx"; "SELECT CASE Ctx.Script.Ref.Id";
         "CASE \"" ^ String.make 64 'a' ^ "\""; "REQUIRE 1 = 1";
         "CASE ELSE"; "REQUIRE 1 = 1"; "END SELECT"; "ACCEPT";
         "END VALIDATOR"; "END CONTRACT" ]);
  (* A TxId CONST is not visible as a CASE label either. *)
  assert_code_and_span ~label:"select-case-const"
    ~filename:"k-select-case-const.abas" ~code:"ABAS-E2204" ~line:7
    ~column:6
    (probe_source
       [ "CONTRACT Probe"; "TARGET Cardano.PlutusV3"; "VALIDATOR Main";
         "SPENDING CONTEXT Ctx"; "CONST T AS TxId = \"" ^ hex_a ^ "\"";
         "SELECT CASE Ctx.Script.Ref.Id"; "CASE T"; "REQUIRE 1 = 1";
         "CASE ELSE"; "REQUIRE 1 = 1"; "END SELECT"; "ACCEPT";
         "END VALIDATOR"; "END CONTRACT" ])

(* ------------------------------------------------------------------ *)
(* Value proofs: the 64-hex literal denotes the decoded 32 bytes      *)

let spending_ctx ~tx_id =
  Fx.to_script_context_data ~signatories:[] ~validity_lower:0
    (Fx.Spending
       { tx_id; out_index = 0; redeemer_int = 0; deadline_posix_ms = 0;
         lovelace_have = 0; lovelace_need = 0; datum_beneficiary = "" })

let mint_policy = String.make 28 '\x02'

let minting_ctx ~entries ~input_refs =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries)
    ~input_refs
    (Fx.Minting
       { currency_symbol = mint_policy; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

let one_token = [ (mint_policy, [ ("token", 1) ]) ]

let assert_accept ~label (arts, arts_o1) data =
  let check level artifact =
    assert_bool (label ^ " " ^ level ^ ": expected accept")
      (Eval.is_unit_success (Eval.evaluate_validator_with_data artifact data))
  in
  check "default" arts;
  check "o1" arts_o1

let assert_reject ~label (arts, arts_o1) data =
  let check level artifact =
    assert_bool (label ^ " " ^ level ^ ": expected reject")
      (Eval.is_failure (Eval.evaluate_validator_with_data artifact data))
  in
  check "default" arts;
  check "o1" arts_o1

let test_refid_values _ =
  let arts =
    artifacts ~label:"refid-literal" ~filename:"v-refid.abas"
      (spend_source [] ("REQUIRE Ctx.Script.Ref.Id = \"" ^ hex_a ^ "\""))
  in
  (* The literal denotes the decoded 32 bytes: the real txid accepts. *)
  assert_accept ~label:"refid/match" arts (spending_ctx ~tx_id:tx_a);
  (* Any other 32-byte txid rejects. *)
  assert_reject ~label:"refid/mismatch" arts (spending_ctx ~tx_id:tx_b);
  (* The 64 ASCII bytes of the hex spelling reject: no raw-ASCII reading. *)
  assert_reject ~label:"refid/ascii" arts (spending_ctx ~tx_id:hex_a);
  (* A short txid rejects. *)
  assert_reject ~label:"refid/short" arts (spending_ctx ~tx_id:"abc123")

let test_refid_ne_values _ =
  let arts =
    artifacts ~label:"refid-ne-literal" ~filename:"v-refid-ne.abas"
      (spend_source [] ("REQUIRE Ctx.Script.Ref.Id <> \"" ^ hex_a ^ "\""))
  in
  assert_accept ~label:"refid-ne/other" arts (spending_ctx ~tx_id:tx_b);
  assert_reject ~label:"refid-ne/match" arts (spending_ctx ~tx_id:tx_a)

let test_auth_values _ =
  let arts =
    artifacts ~label:"auth-literal" ~filename:"v-auth.abas"
      (mint_source []
         ("REQUIRE TRANSACTION_AUTHORITY_SPENT(\"" ^ hex_a ^ "\", 0)"))
  in
  assert_accept ~label:"auth/match" arts
    (minting_ctx ~entries:one_token ~input_refs:[ (tx_a, 0) ]);
  assert_reject ~label:"auth/mismatch" arts
    (minting_ctx ~entries:one_token ~input_refs:[ (tx_b, 0) ]);
  assert_reject ~label:"auth/missing" arts
    (minting_ctx ~entries:one_token ~input_refs:[])

(* The direct literal lowers byte-identically to the declared const. *)
let test_literal_const_identical _ =
  let const_arts =
    artifacts ~label:"refid-const" ~filename:"v-const.abas"
      (spend_source
         [ "CONST T AS TxId = \"" ^ hex_a ^ "\"" ]
         "REQUIRE Ctx.Script.Ref.Id = T")
  in
  let literal_arts =
    artifacts ~label:"refid-lit" ~filename:"v-lit.abas"
      (spend_source [] ("REQUIRE Ctx.Script.Ref.Id = \"" ^ hex_a ^ "\""))
  in
  let check level const_art literal_art =
    assert_equal ~msg:("uplc identical " ^ level) ~printer:(fun x -> x)
      const_art.Arts.uplc_text literal_art.Arts.uplc_text
  in
  check "default" (fst const_arts) (fst literal_arts);
  check "o1" (snd const_arts) (snd literal_arts)

(* ------------------------------------------------------------------ *)
(* Approved-pluc proofs for the new accept cells                       *)

let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let write_temp_file ~suffix text =
  let path = Filename.temp_file "r18-txid-slot" suffix in
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text);
  path

let data_text data =
  Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
  |> fun text ->
  List.fold_left
    (fun text (lower, upper) ->
      Str.global_replace (Str.regexp_string lower) upper text)
    text
    [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
      ("(i", "(I"); ("(b", "(B") ]

let run_pluc uplc_text data =
  let uplc_path = write_temp_file ~suffix:".uplc" uplc_text in
  let out_path = Filename.temp_file "r18-pluc" ".stdout" in
  let err_path = Filename.temp_file "r18-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      (try Unix.close out_fd with Unix.Unix_error _ -> ());
      (try Unix.close err_fd with Unix.Unix_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let pid =
        Unix.create_process pluc_bin
          [| pluc_bin; "--costs-stdout"; "--timeout"; "25"; uplc_path;
             "--arg"; data_text data |]
          Unix.stdin out_fd err_fd
      in
      (try Unix.close out_fd with Unix.Unix_error _ -> ());
      (try Unix.close err_fd with Unix.Unix_error _ -> ());
      let _, status = Unix.waitpid [] pid in
      let read path =
        let ic = open_in_bin path in
        Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
            really_input_string ic (in_channel_length ic))
      in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read out_path, read err_path))

let assert_pluc_accept ~label uplc_text data =
  let code, stdout, stderr = run_pluc uplc_text data in
  assert_bool
    (label ^ ": pluc expected accept, got exit " ^ string_of_int code ^ " out=["
   ^ stdout ^ "] err=[" ^ stderr ^ "]")
    (code = 0 && contains ~needle:"(con unit ())" stdout)

let assert_pluc_reject ~label uplc_text data =
  let code, stdout, stderr = run_pluc uplc_text data in
  let blob = stdout ^ "\n" ^ stderr in
  assert_bool
    (label ^ ": pluc expected reject, got exit " ^ string_of_int code
   ^ " out=[" ^ stdout ^ "] err=[" ^ stderr ^ "]")
    (code <> 0
    && (contains ~needle:"Encountered error term" blob
       || contains ~needle:"Type mismatch:" blob
       || contains ~needle:"Evaluation error:" blob))

let test_pluc_values _ =
  let refid_uplc =
    (fst
       (artifacts ~label:"refid-pluc" ~filename:"p-refid.abas"
          (spend_source [] ("REQUIRE Ctx.Script.Ref.Id = \"" ^ hex_a ^ "\""))))
      .Arts.uplc_text
  in
  assert_pluc_accept ~label:"pluc refid/match" refid_uplc
    (spending_ctx ~tx_id:tx_a);
  assert_pluc_reject ~label:"pluc refid/mismatch" refid_uplc
    (spending_ctx ~tx_id:tx_b);
  assert_pluc_reject ~label:"pluc refid/ascii" refid_uplc
    (spending_ctx ~tx_id:hex_a);
  let auth_uplc =
    (fst
       (artifacts ~label:"auth-pluc" ~filename:"p-auth.abas"
          (mint_source []
             ("REQUIRE TRANSACTION_AUTHORITY_SPENT(\"" ^ hex_a ^ "\", 0)"))))
      .Arts.uplc_text
  in
  assert_pluc_accept ~label:"pluc auth/match" auth_uplc
    (minting_ctx ~entries:one_token ~input_refs:[ (tx_a, 0) ]);
  assert_pluc_reject ~label:"pluc auth/mismatch" auth_uplc
    (minting_ctx ~entries:one_token ~input_refs:[ (tx_b, 0) ])

let suite =
  "r18-txid-slot"
  >::: [ "eq-direct-widths" >:: test_eq_direct_widths;
         "eq-direct-accept" >:: test_eq_direct_accept;
         "eq-raw-widths" >:: test_eq_raw_widths;
         "eq-key" >:: test_eq_key;
         "auth-direct-widths" >:: test_auth_direct_widths;
         "auth-raw-widths" >:: test_auth_raw_widths;
         "auth-key" >:: test_auth_key;
         "messages-and-spans" >:: test_messages_and_spans;
         "allowed-routes" >:: test_allowed_routes;
         "helper-known-bytes" >:: test_helper_known_bytes;
         "parameter-gap" >:: test_parameter_gap;
         "shipped-type-errors" >:: test_shipped_type_errors;
         "select-case-gap" >:: test_select_case_gap;
         "no-membership-slot" >:: test_no_membership_slot;
         "unchanged-diagnostics" >:: test_unchanged_diagnostics;
         "refid-values" >:: test_refid_values;
         "refid-ne-values" >:: test_refid_ne_values;
         "auth-values" >:: test_auth_values;
         "literal-const-identical" >:: test_literal_const_identical;
         "pluc-values" >:: test_pluc_values ]

let () = run_test_tt_main suite
