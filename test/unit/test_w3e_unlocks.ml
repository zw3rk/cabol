(* Wave 3e-1 unlock regression test (durable collateral).

   For each shipped CALL builtin, asserts:
   - a realistic CALL with correct operand shapes compiles to UPLC at
     default and -O1 (N / field-index are compile-time integer
     literals, mirroring the input/output datum-field families);
   - a wrong-arity CALL is refused naming the builtin;
   - a variable N / field-index is refused by the literal gate.

   Run via: dune runtest test/unit (CABOL_EXE from the dune stanza,
   else _build/default/src/cabol.exe). No ounit dependency: nonzero
   exit fails the gate. *)

let exe =
  match Sys.getenv_opt "CABOL_EXE" with
  | Some e when e <> "" -> e
  | _ -> "_build/default/src/cabol.exe"

let linkage =
  "       LINKAGE SECTION.\n\
   \       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.\n\
   \          02 TX-INFO           USAGE DATA TAG 0.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.\n\
   \             03 SIGNATORY\n\
   \                PIC X(28) USAGE PAYMENT-KEY-HASH\n\
   \                OCCURS DYNAMIC.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \             03 FILLER         USAGE DATA.\n\
   \          02 REDEEMER          USAGE DATA.\n\
   \          02 SPENDING-INFO     USAGE DATA TAG SPENDING.\n\
   \             03 SPENDING-REF   USAGE DATA TAG 0.\n\
   \                04 TX-ID       PIC X(32) USAGE BYTE-STRING.\n\
   \                04 TX-INDEX    USAGE INTEGER.\n\
   \             03 SPEND-DATUM    USAGE DATA TAG 0 OPTIONAL.\n"

let ws =
  "       WORKING-STORAGE SECTION.\n\
   \       01 WS-FLAG PIC S9(18) USAGE COMP-5 VALUE 0.\n\
   \       01 WS-INT  PIC S9(18) USAGE COMP-5 VALUE 0.\n\
   \       01 WS-DATA USAGE DATA.\n\
   \       01 WS-HASH PIC X(28) VALUE SPACES.\n"

let header _name =
  "       IDENTIFICATION DIVISION.\n\
   \       CONTRACT-ID. W3E-PROBE.\n\
   \       SCRIPT-PURPOSE. SPENDING.\n\
   \       ENVIRONMENT DIVISION.\n\
   \       CONFIGURATION SECTION.\n\
   \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
   \       DATA DIVISION.\n"
  ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION USING SCRIPT-CONTEXT.\n\
     \       MAIN-PROBE.\n"

let footer =
  "           ACCEPT.\n       END CONTRACT W3E-PROBE.\n"

(* Realistic CALL shapes, one per shipped builtin. *)
let good_calls =
  [
    ( "value-of-nth-reference-input-asset",
      "CALL \"value-of-nth-reference-input-asset\" USING WS-INT \
       WS-HASH WS-HASH RETURNING WS-INT" );
    ( "value-of-reference-input-asset",
      "CALL \"value-of-reference-input-asset\" USING 0 WS-HASH WS-HASH \
       RETURNING WS-INT" );
    ( "read-output-datum",
      "CALL \"read-output-datum\" USING WS-HASH RETURNING WS-DATA" );
    ( "read-attested-datum-field-int",
      "CALL \"read-attested-datum-field-int\" USING CURRENT-SPENDING-UTXO \
       0 RETURNING WS-INT" );
    ("count-tx-votes", "CALL \"count-tx-votes\" RETURNING WS-INT");
    ( "count-tx-inputs-at-own-address",
      "CALL \"count-tx-inputs-at-own-address\" RETURNING WS-INT" );
    ( "value-geq",
      "CALL \"value-geq\" USING WS-HASH WS-DATA RETURNING WS-INT" );
    ( "value-entry-count",
      "CALL \"value-entry-count\" USING WS-DATA RETURNING WS-INT" );
  ]

(* Operand-shape refusals the surface must keep: N / field-index stay
   compile-time literals (input/output datum-field family norm). *)
let literal_gate_cases =
  [
    ( "value-of-reference-input-asset",
      "CALL \"value-of-reference-input-asset\" USING WS-INT WS-HASH \
       WS-HASH RETURNING WS-INT",
      "must be an integer literal" );
    ( "read-attested-datum-field-int",
      "CALL \"read-attested-datum-field-int\" USING \
       CURRENT-SPENDING-UTXO WS-INT RETURNING WS-INT",
      "must be an integer literal" );
  ]

let run exe args =
  let cmd =
    String.concat " " (exe :: List.map Filename.quote args) ^ " 2>&1"
  in
  let ic = Unix.open_process_in cmd in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_channel buf ic 4096
     done
   with End_of_file -> ());
  let out = Buffer.contents buf in
  let rc = Unix.close_process_in ic in
  let code =
    match rc with Unix.WEXITED n -> n | _ -> 127
  in
  (code, out)

let failures = ref []

let check cond msg =
  if not cond then (
    failures := msg :: !failures;
    Printf.printf "FAIL %s\n%!" msg)

let write_probe body =
  let path = Filename.temp_file "w3e_unlock" ".cabol" in
  let oc = open_out path in
  output_string oc (header "W3E-PROBE" ^ "           " ^ body ^ "\n" ^ footer);
  close_out oc;
  path

let () =
  List.iter
    (fun (name, call) ->
      let path = write_probe call in
      List.iter
        (fun level ->
          let args =
            [ "compile"; path; "-o"; Filename.temp_file "w3e" ".uplc" ]
            @ if level = "default" then [] else [ "-O"; "1" ]
          in
          let code, out = run exe args in
          check (code = 0)
            (Printf.sprintf "%s@%s: exit %d\n%s" name level code out))
        [ "default"; "O1" ];
      Sys.remove path)
    good_calls;
  List.iter
    (fun (name, call, frag) ->
      let path = write_probe call in
      let code, out =
        run exe [ "compile"; path; "-o"; Filename.temp_file "w3e" ".uplc" ]
      in
      check
        (code <> 0
        && (try
              ignore (Str.search_forward (Str.regexp_string frag) out 0);
              true
            with Not_found -> false))
        (Printf.sprintf "%s: literal gate not enforced\n%s" name out);
      Sys.remove path)
    literal_gate_cases;
  (* Wrong-arity CALLs are refused naming the builtin. Zero-param
     builtins get a spurious USING operand instead. *)
  let zero_param = [ "count-tx-votes"; "count-tx-inputs-at-own-address" ] in
  List.iter
    (fun (name, _) ->
      let call =
        if List.mem name zero_param then
          "CALL \"" ^ name ^ "\" USING WS-INT RETURNING WS-INT"
        else "CALL \"" ^ name ^ "\" RETURNING WS-INT"
      in
      let path = write_probe call in
      let code, out =
        run exe [ "compile"; path; "-o"; Filename.temp_file "w3e" ".uplc" ]
      in
      check
        (code <> 0
        && (try
              ignore (Str.search_forward (Str.regexp_string name) out 0);
              true
            with Not_found -> false))
        (Printf.sprintf "%s: wrong-arity CALL accepted\n%s" name out);
      Sys.remove path)
    good_calls;
  (match !failures with
  | [] ->
      Printf.printf "w3e unlocks: %d builtins compile + refuse OK\n%!"
        (List.length good_calls)
  | _ ->
      Printf.printf "%d failures\n%!" (List.length !failures);
      exit 1)
