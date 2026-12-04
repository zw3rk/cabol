(** ADDENDUM 12(4) release evidence for AdaBasic (lane 99 r23).

    For every Plutus V3 purpose AdaBasic claims (Spending, Minting,
    Certifying, Rewarding, Voting, Proposing) plus the R1 always-accept
    program, this suite compiles one tracked program under
    [examples/adabasic/] with the real CLI (debug env vars scrubbed) at
    default and -O1, then applies the approved pluc binary to an
    authentic ScriptContext fixture (accept case) and to one fixture the
    program must reject for a stated reason. Accept means pluc prints
    [(program 1.1.0 (con unit ()))]; reject means the program is not
    accepted (evaluation failure). Fixtures reuse the repo's existing
    fixture builders ([Sc_fixture] Spending/Minting encodings, with the
    purpose ScriptInfo patched the way the GEN-7/XA/XR suites do), never
    synthetic dictionaries. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture
module P = Cabol_common.Plutus_v3
module Dsl = Cabol_backend.Residual_line_dsl
module Pp = Cabol_uplc.Uplc_pp

(** The only evaluator (common rules). *)
let pluc =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let project_root () =
  let rec search dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then
        failwith "purpose evidence: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

(** Primary: dune setenv in test/adabasic/dune (hermetic under the runtest
    alias). Fallback: the source tree layout (for direct `dune exec`). *)
let cli =
  match Sys.getenv_opt "ADABASIC_EVIDENCE_CLI" with
  | Some path -> path
  | None ->
      Filename.concat (project_root ())
        "_build/default/src/adabasic/adabasic_main.exe"

let examples =
  match Sys.getenv_opt "ADABASIC_EVIDENCE_EXAMPLES" with
  | Some path -> path
  | None -> Filename.concat (project_root ()) "examples/adabasic"

let contains ~needle text =
  let n = String.length needle in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = needle || loop (i + 1))
    in
    loop 0

(** Release-build evidence runs with no debug env var set. *)
let clean_env () =
  let is_debug kv =
    let starts prefix =
      String.length kv >= String.length prefix
      && String.sub kv 0 (String.length prefix) = prefix
    in
    starts "CABOL_DEBUG" || starts "CABOL_PHASE_TIMINGS="
  in
  Unix.environment () |> Array.to_list
  |> List.filter (fun kv -> not (is_debug kv))
  |> Array.of_list

let require_pluc () =
  (try Unix.access pluc [ Unix.X_OK ]
   with Unix.Unix_error _ ->
     assert_failure ("approved pluc is not executable: " ^ pluc))

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let s = Bytes.create n in
      really_input ic s 0 n;
      Bytes.to_string s)

type proc_result = { status : int; stdout : string; stderr : string }

let run ~label prog argv =
  let out_path = Filename.temp_file "abas_evidence_" ".stdout" in
  let err_path = Filename.temp_file "abas_evidence_" ".stderr" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with Sys_error _ -> ())
        [ out_path; err_path ])
    (fun () ->
      let fd_out =
        Unix.openfile out_path
          [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ]
          0o600
      in
      let fd_err =
        Unix.openfile err_path
          [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ]
          0o600
      in
      let pid =
        Unix.create_process_env prog
          (Array.of_list (prog :: argv))
          (clean_env ()) Unix.stdin fd_out fd_err
      in
      Unix.close fd_out;
      Unix.close fd_err;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with Unix.WEXITED n -> n | _ -> 127
      in
      Printf.printf "%s: exit %d\n%!" label code;
      { status = code; stdout = read_file out_path; stderr = read_file err_path })

let compile ~label ~file ~opt =
  require_pluc ();
  let source = Filename.concat examples file in
  assert_bool ("tracked example exists: " ^ source) (Sys.file_exists source);
  let uplc = Filename.temp_file "abas_evidence_" ".uplc" in
  let result =
    run ~label:("CLI compile " ^ label) cli ([ "compile"; source; "-o"; uplc ] @ opt)
  in
  assert_equal ~msg:("CLI compile exit 0: " ^ label ^ "; stderr=" ^ result.stderr)
    0 result.status;
  assert_bool ("artifact non-empty: " ^ label)
    ((try (Unix.stat uplc).Unix.st_size > 0 with Unix.Unix_error _ -> false));
  (uplc, result)

(** Render ScriptContext Data the way pluc --arg expects it (S-01 shape). *)
let pluc_data data =
  let rendered = Format.asprintf "(con data %a)" Pp.pp_data data in
  let replace_once text needle replacement =
    let n = String.length needle in
    let b = Buffer.create (String.length text) in
    let rec loop i =
      if i > String.length text - n then (
        Buffer.add_substring b text i (String.length text - i);
        Buffer.contents b)
      else if String.sub text i n = needle then (
        Buffer.add_string b replacement;
        loop (i + n))
      else (
        Buffer.add_char b text.[i];
        loop (i + 1))
    in
    if n = 0 then text else loop 0
  in
  List.fold_left
    (fun text (from_, to_) -> replace_once text from_ to_)
    rendered
    [ ("(constr ", "(Constr "); ("(map ", "(Map "); ("(list ", "(List ");
      ("(i ", "(I "); ("(b ", "(B ") ]

let is_unit_result stdout =
  match String.split_on_char '\n' (String.trim stdout) with
  | first :: _ -> String.trim first = "(program 1.1.0 (con unit ()))"
  | [] -> false

let assert_pluc_accept ~label uplc ctx =
  let result =
    run ~label:("pluc accept " ^ label) pluc
      [ "--timeout"; "15"; "--arg"; pluc_data ctx; uplc ]
  in
  Printf.printf "%s accept stdout: %s\n%!" label (String.trim result.stdout);
  assert_equal
    ~msg:("pluc accept exit 0: " ^ label ^ "; stderr=" ^ result.stderr)
    0 result.status;
  assert_bool
    ("accept is (con unit ()): " ^ label ^ "; stdout=" ^ result.stdout)
    (is_unit_result result.stdout)

let assert_pluc_reject ~label ~reason uplc ctx =
  let result =
    run ~label:("pluc reject " ^ label) pluc
      [ "--timeout"; "15"; "--arg"; pluc_data ctx; uplc ]
  in
  Printf.printf "%s reject (%s) stdout: %s stderr: %s\n%!" label reason
    (String.trim result.stdout) (String.trim result.stderr);
  assert_equal
    ~msg:
      (Printf.sprintf
         "%s: reject must be evaluation failure (pluc exit 6); got exit %d \
          stdout=%s stderr=%s"
         label result.status result.stdout result.stderr)
    6 result.status;
  assert_bool
    (Printf.sprintf "%s: reject must report an encountered error term; got \
                     exit %d stdout=%s stderr=%s"
       label result.status result.stdout result.stderr)
    (contains ~needle:"Encountered error term"
       (result.stdout ^ "\n" ^ result.stderr))

(* ------------------------------------------------------------------ *)
(* Authentic ScriptContext fixtures (existing builders only)           *)

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)
let credential pkh = d_constr 0 [ d_b pkh ]
let script_credential sh = d_constr 1 [ d_b sh ]

let decode_hex_exn hex =
  match Dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> failwith ("bad hex literal: " ^ hex)

(** The key [spending_signer.abas] requires (28 bytes). *)
let signer_key =
  decode_hex_exn
    "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let other_key = String.make 28 '\xcd'
let mint_policy = String.make 28 '\x02'

let spending_base ~signatories ~tx_id =
  Sc.to_script_context_data ~signatories ~validity_lower:0
    (Sc.Spending
       { tx_id; out_index = 0; redeemer_int = 0; deadline_posix_ms = 0;
         lovelace_have = 0; lovelace_need = 0; datum_beneficiary = "" })

let minting_ctx ~entries =
  Sc.to_script_context_data
    ~mint:(Sc.data_mint_value entries) ~input_refs:[]
    (Sc.Minting
       { currency_symbol = mint_policy; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

(** Patch one ScriptContext field ([TxInfo; Redeemer; ScriptInfo]). *)
let with_field index value = function
  | U.Constr (tag, fields) when List.length fields = 3 ->
      U.Constr
        ( tag,
          List.mapi (fun i f -> if i = index then value else f) fields )
  | _ -> assert_failure "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let r_hash = String.make 28 'R'
let r_other = String.make 28 'X'
let r_stake = String.make 28 'K'

let rewarding_ctx ~cred ~payto =
  spending_base ~signatories:[] ~tx_id:"ev-reward"
  |> with_field 1 (d_constr 0 [ payto; d_b r_stake; d_i 1 ])
  |> with_field 2 (d_constr P.ScriptInfo.rewarding_tag [ cred ])

let c_bytes = String.make 28 'C'
let c_other = String.make 28 'D'
let tx_cert_reg_staking cred = d_constr 0 [ cred; d_constr 1 [] ]

let certifying_ctx ~index ~cert ~who ~at =
  spending_base ~signatories:[] ~tx_id:"ev-cert"
  |> with_field 1 (d_constr 0 [ d_i at; credential who ])
  |> with_field 2 (d_constr P.ScriptInfo.certifying_tag [ d_i index; cert ])

let voter_committee cred = d_constr 0 [ cred ]

let voting_ctx voter ~who =
  spending_base ~signatories:[] ~tx_id:"ev-vote"
  |> with_field 1 (d_constr 0 [ credential who ])
  |> with_field 2 (d_constr P.ScriptInfo.voting_tag [ voter ])

let action_info = d_constr 6 []

let proposal_procedure ~deposit ~addr ~action =
  d_constr 0 [ d_i deposit; addr; action ]

(** A real ProposalProcedure (lane 99 r27 B1): Constr 0 [deposit;
    returnAddr; governanceAction] with the deposit in its real field 0
    (a bare Integer); the ScriptInfo Integer is the proposal index. *)
let proposing_ctx ~index ~deposit ~bound ~who =
  spending_base ~signatories:[] ~tx_id:"ev-propose"
  |> with_field 1 (d_constr 0 [ d_i bound; credential who ])
  |> with_field 2
       (d_constr P.ScriptInfo.proposing_tag
          [ d_i index;
            proposal_procedure ~deposit ~addr:(credential who)
              ~action:action_info ])

(* ------------------------------------------------------------------ *)
(* Evidence rows                                                       *)

type row = {
  purpose : string;
  file : string;
  accept : unit -> U.data;
  reject : (unit -> U.data) option;
  reject_reason : string;
}

let rows =
  [ { purpose = "Spending"; file = "spending_signer.abas";
      accept =
        (fun () -> spending_base ~signatories:[ signer_key ] ~tx_id:"ev-spend");
      reject =
        Some (fun () -> spending_base ~signatories:[ other_key ] ~tx_id:"ev-spend");
      reject_reason = "wrong signer (signatories lack the required key)" };
    { purpose = "Minting"; file = "mint_once.abas";
      accept =
        (fun () -> minting_ctx ~entries:[ (mint_policy, [ ("evtoken", 1) ]) ]);
      reject = Some (fun () -> minting_ctx ~entries:[]);
      reject_reason = "missing mint (empty mint value)" };
    { purpose = "Rewarding"; file = "rewarding_credential.abas";
      accept =
        (fun () ->
          rewarding_ctx ~cred:(script_credential r_hash)
            ~payto:(script_credential r_hash));
      reject =
        Some
          (fun () ->
            rewarding_ctx ~cred:(script_credential r_hash)
              ~payto:(script_credential r_other));
      reject_reason = "wrong credential (payload PayTo differs from reward credential)" };
    { purpose = "Certifying"; file = "certifying_credential.abas";
      accept =
        (fun () ->
          certifying_ctx ~index:0
            ~cert:(tx_cert_reg_staking (credential c_bytes))
            ~who:c_bytes ~at:0);
      reject =
        Some
          (fun () ->
            certifying_ctx ~index:0
              ~cert:(tx_cert_reg_staking (credential c_other))
              ~who:c_bytes ~at:0);
      reject_reason = "wrong credential (certificate credential differs from payload Who)" };
    { purpose = "Voting"; file = "voting_credential.abas";
      accept =
        (fun () ->
          voting_ctx (voter_committee (credential c_bytes)) ~who:c_bytes);
      reject =
        Some
          (fun () ->
            voting_ctx (voter_committee (credential c_other)) ~who:c_bytes);
      reject_reason = "wrong credential (voter credential differs from payload Who)" };
    { purpose = "Proposing"; file = "proposing_deposit.abas";
      accept =
        (fun () ->
          proposing_ctx ~index:0 ~deposit:100_000_000_000 ~bound:5
            ~who:r_other);
      reject =
        Some
          (fun () ->
            proposing_ctx ~index:7 ~deposit:0 ~bound:5 ~who:r_other);
      reject_reason =
        "zero deposit at index 7 (the deposit, not the index, is compared)" };
    { purpose = "Proposing-zero-deposit"; file = "proposing_deposit.abas";
      accept =
        (fun () ->
          proposing_ctx ~index:0 ~deposit:5 ~bound:5 ~who:r_other);
      reject =
        Some
          (fun () ->
            proposing_ctx ~index:0 ~deposit:0 ~bound:5 ~who:r_other);
      reject_reason = "zero deposit at index 0 (deposit 0 rejects at any index)" } ]

let levels = [ ("default", []); ("-O1", [ "-O"; "1" ]) ]

let test_row ~level_name ~opt row _ =
  let label = row.purpose ^ " " ^ level_name in
  let uplc, _ = compile ~label ~file:row.file ~opt in
  assert_pluc_accept ~label uplc (row.accept ());
  match row.reject with
  | Some reject ->
      assert_pluc_reject ~label ~reason:row.reject_reason uplc (reject ())
  | None -> ()

(** R1: the ABAS-W2406 program accepts on any argument. *)
let test_r1_row ~level_name ~opt _ =
  let label = "R1 always_accept " ^ level_name in
  let uplc, compiled =
    compile ~label ~file:"always_accept.abas" ~opt
  in
  assert_bool
    ("R1 keeps the ABAS-W2406 warning: " ^ label)
    (contains ~needle:"ABAS-W2406" compiled.stderr);
  assert_pluc_accept ~label:(label ^ " spending")
    uplc
    (spending_base ~signatories:[] ~tx_id:"ev-r1");
  assert_pluc_accept ~label:(label ^ " minting")
    uplc
    (minting_ctx ~entries:[ (mint_policy, [ ("evtoken", 1) ]) ])

let suite =
  "purpose_evidence"
  >::: (List.concat
          (List.map
             (fun (level_name, opt) ->
               List.map
                 (fun row ->
                   (row.purpose ^ " " ^ row.file ^ " " ^ level_name)
                   >:: test_row ~level_name ~opt row)
                 rows)
             levels)
        @ List.map
              (fun (level_name, opt) ->
                ("R1 always_accept " ^ level_name)
                >:: test_r1_row ~level_name ~opt)
              levels)

let () = run_test_tt_main suite
