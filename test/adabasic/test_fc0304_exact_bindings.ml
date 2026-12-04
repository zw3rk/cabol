(** FC03/FC04 exact bindings via the public AdaBasic parse_and_compile route.

    Ports carry quoted 56/64-hex literals; the scanner/structured path must
    decode them to 28/32 bytes before lowering. No label hashing, no ASCII
    teaching constants in the artifact. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2_hex = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let a3_hex = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let authority_txid_hex = String.make 64 '1'
let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let env name =
  match Sys.getenv_opt name with
  | Some value -> value
  | None -> assert_failure (name ^ " is not set")

let read_file path = In_channel.with_open_text path In_channel.input_all

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let a1 = decode_hex a1_hex
let a2 = decode_hex a2_hex
let a3 = decode_hex a3_hex
let authority_txid = decode_hex authority_txid_hex
let current_policy = decode_hex current_policy_hex

let assert_arts ~label src =
  let out = Surface.parse_and_compile src in
  match out.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile failed: "
        ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))

let hex_of_ascii label =
  let buf = Buffer.create (String.length label * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    label;
  Buffer.contents buf

let spending_ctx signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    ~validity_lower:0 ~output_addrs:[ ("ben", 1) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let minting_ctx ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let test_fc03_port_exact_public_route _ =
  let src = read_file (env "ADABASIC_FC03_PORT") in
  assert_bool "port carries a1 hex" (includes src a1_hex);
  assert_bool "port carries a2 hex" (includes src a2_hex);
  assert_bool "port carries a3 hex" (includes src a3_hex);
  assert_bool "port has no bare teaching a1 token"
    (not (includes src " OF a1 ") && not (includes src "OF a1 a2"));
  let arts = assert_arts ~label:"FC03" src in
  let uplc = arts.uplc_text in
  assert_bool "artifact embeds decoded a1 hex" (includes uplc a1_hex);
  assert_bool "artifact embeds decoded a2 hex" (includes uplc a2_hex);
  assert_bool "artifact embeds decoded a3 hex" (includes uplc a3_hex);
  assert_bool "artifact excludes ASCII a1 bytestring"
    (not (includes uplc "#6131"));
  assert_bool "artifact excludes ASCII a2 bytestring"
    (not (includes uplc ("#" ^ hex_of_ascii "a2")));
  assert_bool "artifact excludes ASCII a3 bytestring"
    (not (includes uplc ("#" ^ hex_of_ascii "a3")));
  assert_bool "2-of-3 accept"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1; a2 ])));
  assert_bool "a1+a2+a3 accept"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1; a2; a3 ])));
  assert_bool "duplicate a1 counts once → reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1; a1 ])));
  assert_bool "1-of-3 reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1 ])));
  assert_bool ">8 signatories reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx (List.init 9 (fun _ -> a1)))))

let test_fc04_port_exact_public_route _ =
  let src = read_file (env "ADABASIC_FC04_PORT") in
  assert_bool "port carries authority TxId hex" (includes src authority_txid_hex);
  assert_bool "port uses authority index 0" (includes src " 0");
  assert_bool "port has no auth-tx label" (not (includes src "auth-tx"));
  let arts = assert_arts ~label:"FC04" src in
  let uplc = arts.uplc_text in
  assert_bool "artifact embeds decoded authority TxId"
    (includes uplc authority_txid_hex);
  assert_bool "artifact excludes ASCII auth-tx"
    (not (includes uplc ("#" ^ hex_of_ascii "auth-tx")));
  let authority = [ (authority_txid, 0) ] in
  let good = [ (current_policy, [ ("bb", 1) ]) ] in
  assert_bool "one-shot accept"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~entries:good ~input_refs:authority)));
  assert_bool "missing authority reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~entries:good ~input_refs:[])));
  assert_bool "wrong purpose (spending) reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1 ])))

(* FAM-1 (lane 96): the flip is armed - malformed legs keys retire with
   the located ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT
   model, whatever the old key-discipline refusal was. *)
let assert_legs_retired label src =
  let out = Surface.parse_and_compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None out.Cabol_backend.Compile.artifacts;
  (match out.Cabol_backend.Compile.diagnostics with
  | { Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun code -> code) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:(label ^ ": retirement is located at the head")
        ~printer:string_of_int 1 loc.Diagnostic.line_start;
      assert_bool
        (label ^ ": names the forward model")
        (List.exists
           (fun (d : Diagnostic.t) -> includes d.Diagnostic.message "vesting_fc01.abas")
           out.Cabol_backend.Compile.diagnostics)
  | _ -> assert_failure (label ^ ": retirement carried no diagnostic"))

let test_malformed_56_hex_located _ =
  let bad = String.make 55 '0' ^ "g" in
  let src =
    Printf.sprintf
      "PROGRAM Bad\nREQUIRE SIGNER_COUNT 1 OF \"%s\"\nACCEPT\n" bad
  in
  assert_legs_retired "malformed 56-hex legs" src

let test_malformed_64_hex_located _ =
  let bad = String.make 63 '1' ^ "g" in
  let src =
    Printf.sprintf
      "PROGRAM Bad\nREQUIRE AUTHORITY \"%s\" 0\nREQUIRE MINTS_ONE\nACCEPT\n"
      bad
  in
  assert_legs_retired "malformed 64-hex legs" src
(* Cost-exp run 4 adabasic-const-bind-once regression: a keyhash used more
   than once in an AdaBasic Boolean signer REQUIRE is bound once as the
   partial application [contains <pkh> signatories]; a keyhash used once
   stays inline. Shape assertions fail at baseline r8 (inlined at every
   use); the 2-of-3 verdict matrix is identical before and after. *)

let count_occurrences ~needle text =
  let n = String.length needle in
  if n = 0 then 0
  else
    let count = ref 0 in
    let limit = String.length text - n in
    let i = ref 0 in
    while !i <= limit do
      if String.sub text !i n = needle then (incr count; i := !i + n)
      else incr i
    done;
    !count

let is_shared_const_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '_'

let distinct_shared_consts text =
  let marker = "shared_const_" in
  let m = String.length marker in
  let names = Hashtbl.create 7 in
  let limit = String.length text - m in
  let i = ref 0 in
  while !i <= limit do
    if String.sub text !i m = marker then (
      let j = ref (!i + m) in
      while !j < String.length text && is_shared_const_char text.[!j] do
        incr j
      done;
      Hashtbl.replace names (String.sub text !i (!j - !i)) ();
      i := !j)
    else incr i
  done;
  Hashtbl.length names

let single_use_source =
  "CONTRACT SingleUseSigner\n"
  ^ "TARGET Cardano.PlutusV3\n"
  ^ "VALIDATOR Main SPENDING\n"
  ^ Printf.sprintf "CONST Only AS PaymentKeyHash = PaymentKeyHash(\"%s\")\n" a1_hex
  ^ "REQUIRE TRANSACTION_SIGNED_BY(Only)\n"
  ^ "ACCEPT\n"
  ^ "END VALIDATOR\n"
  ^ "END CONTRACT\n"

let test_port_const_bind_once_shape _ =
  let src = read_file (env "ADABASIC_FC03_PORT") in
  let uplc = (assert_arts ~label:"FC03-shape" src).uplc_text in
  (* Each repeated keyhash appears exactly once: bound, not inlined. *)
  List.iter
    (fun (label, hex) ->
      assert_equal ~msg:(label ^ " bound once") ~printer:string_of_int 1
        (count_occurrences ~needle:hex uplc))
    [ ("signer-a", a1_hex); ("signer-b", a2_hex); ("signer-c", a3_hex) ];
  (* One shared [contains <pkh> signatories] binding per repeated keyhash. *)
  assert_equal ~msg:"three shared const bindings" ~printer:string_of_int 3
    (distinct_shared_consts uplc);
  (* Control: a keyhash used once stays inline, with no shared binding. *)
  let single = (assert_arts ~label:"single-use" single_use_source).uplc_text in
  assert_equal ~msg:"single-use keyhash inline" ~printer:string_of_int 1
    (count_occurrences ~needle:a1_hex single);
  assert_equal ~msg:"no shared binding for single use" ~printer:string_of_int
    0
    (count_occurrences ~needle:"shared_const_" single)

let pluc_require _ =
  match Sys.getenv_opt "CABOL_REQUIRE_PLUC" with
  | Some ("1" | "true" | "yes") -> ()
  | _ -> skip_if true "CABOL_REQUIRE_PLUC is not set"

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Cabol_backend.Pluc_process.with_temp_files ~prefix:"abas_const_bind_"
      (fun input _output ->
        match Cabol_backend.Pluc_process.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Cabol_backend.Pluc_process.run_contained ~program:"pluc"
                ~argv:
                  [|
                    "pluc";
                    "--arg";
                    Cabol_backend.Pluc_process.data_constant data;
                    input;
                  |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Cabol_backend.Pluc_process.Dev_null_stdin
                ~wall_seconds:30.0 ~term_grace_seconds:0.25
                ~kill_grace_seconds:0.5
                ~output_bytes:Cabol_backend.Pluc_process.max_output_bytes
            with
            | Error failure ->
                Error (Cabol_backend.Pluc_process.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  let open Cabol_backend.Pluc_process in
  Bytes.to_string result.stdout ^ Bytes.to_string result.stderr

let assert_pluc_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  let open Cabol_backend.Pluc_process in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.status = Exited 0 && includes output "(con unit ())")

let assert_pluc_reject ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  let open Cabol_backend.Pluc_process in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.status <> Exited 0
    && includes output "Encountered error term"
    && not (includes output "Type mismatch:"))

let unknown_signer = String.make 28 '\x00'

let test_port_pluc_verdict_matrix _ =
  pluc_require ();
  let src = read_file (env "ADABASIC_FC03_PORT") in
  let uplc = (assert_arts ~label:"FC03-pluc" src).uplc_text in
  let matrix =
    [
      ("all three accept", true, [ a1; a2; a3 ]);
      ("pair a1+a2 accept", true, [ a1; a2 ]);
      ("pair a1+a3 accept", true, [ a1; a3 ]);
      ("pair a2+a3 accept", true, [ a2; a3 ]);
      ("single a1 reject", false, [ a1 ]);
      ("single a2 reject", false, [ a2 ]);
      ("single a3 reject", false, [ a3 ]);
      ("none reject", false, []);
      ("unknown signer reject", false, [ unknown_signer ]);
    ]
  in
  List.iter
    (fun (label, accept, signers) ->
      let data = spending_ctx signers in
      if accept then assert_pluc_accept ~label uplc data
      else assert_pluc_reject ~label uplc data)
    matrix

let suite =
  "fc0304-exact-bindings"
  >::: [
         "FC03 port exact public route" >:: test_fc03_port_exact_public_route;
         "FC04 port exact public route" >:: test_fc04_port_exact_public_route;
         "malformed 56-hex located" >:: test_malformed_56_hex_located;
         "malformed 64-hex located" >:: test_malformed_64_hex_located;
         "FC03 port const bind-once shape" >:: test_port_const_bind_once_shape;
         "FC03 port pluc verdict matrix" >:: test_port_pluc_verdict_matrix;
       ]

let () = run_test_tt_main suite
