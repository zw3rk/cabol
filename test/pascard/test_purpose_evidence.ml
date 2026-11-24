(* PasCard release evidence — Plutus V3 purpose accept/reject battery
   (lane 88 r25, ADDENDUM 12(4)).

   For every Plutus V3 purpose PasCard claims (Spending, Minting,
   Rewarding, Certifying, Voting, Proposing) one TRACKED program under
   examples/pascard/ compiles with the public CLI (no debug env vars set)
   at default and -O1, and the pinned pluc evaluator accepts a real
   ScriptContext fixture for that purpose ([(con unit ())]) while a stated
   must-reject twin fails closed. The R1 always-accept program (with its
   PASC-W001 warning) is a separate row: it accepts on any argument.
   Fixtures reuse the repo's existing Cabol_kernel.Sc_fixture builders
   (the same encodings the locked-route unit tests use), rendered to
   pluc's [(con data ...)] argument syntax — never synthetic dicts. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context

(* The only evaluator (common rules 2026-11-10). The work order spells
   this path without the "qs" fragment; that spelling does not exist —
   this is the pinned binary that does. *)
let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let workspace_root =
  match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
  | Some r when r <> "" -> r
  | _ -> Sys.getcwd ()

let repo_path rel = Filename.concat workspace_root rel

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None -> failwith "PASCARD_PUBLIC_CLI unset — run via @test/pascard/runtest"

let example name = repo_path ("examples/pascard/" ^ name)

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let count_occurrences hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i acc =
    if i + n > m then acc
    else if String.sub hay i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let hex_to_bytes hex =
  let n = String.length hex / 2 in
  let buf = Bytes.create n in
  for i = 0 to n - 1 do
    Bytes.set buf i
      (Char.chr
         (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))
  done;
  Bytes.to_string buf

(* Release builds ignore every compiler debug env var (ADDENDUM 13(5));
   the test build honours them, so none may be set while this runs. *)
let test_no_compiler_debug_env _ =
  Array.iter
    (fun entry ->
      assert_bool
        ("compiler debug env var must be unset: " ^ entry)
        (not
           (String.length entry > 6
           && String.sub entry 0 6 = "CABOL_")))
    (Unix.environment ());
  assert_bool "pinned pluc must exist"
    (Sys.file_exists pluc_bin)

(* Compile the TRACKED [name] with the public CLI at [opt] ("" = default).
   Returns the artifact text and the combined compiler log. *)
let compile_cli ~label ~opt name =
  let uplc_path = Filename.temp_file "purpose_ev_uplc" ".uplc" in
  (try Sys.remove uplc_path with Sys_error _ -> ());
  let cmd =
    Printf.sprintf "%s compile %s %s -o %s 2>&1" (Filename.quote cli_path)
      (if opt = "" then "" else "-O " ^ opt)
      (Filename.quote (example name))
      (Filename.quote uplc_path)
  in
  let ic = Unix.open_process_in cmd in
  let log =
    Fun.protect
      ~finally:(fun () -> try ignore (Unix.close_process_in ic) with _ -> ())
      (fun () ->
        let buf = Buffer.create 256 in
        (try
           while true do
             Buffer.add_channel buf ic 4096
           done
         with End_of_file -> ());
        Buffer.contents buf)
  in
  if Sys.file_exists uplc_path then (
    let uplc = read_file uplc_path in
    (try Sys.remove uplc_path with Sys_error _ -> ());
    (uplc, log))
  else
    assert_failure (label ^ " did not compile: " ^ log)

let run_pluc uplc_path arg =
  let out_path = Filename.temp_file "purpose-ev-pluc" ".stdout" in
  let err_path = Filename.temp_file "purpose-ev-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr out_fd;
      close_noerr err_fd;
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| pluc_bin; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg"; arg |]
      in
      let pid = Unix.create_process pluc_bin argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED c -> c
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file out_path, read_file err_path))

type verdict = Accept | Reject

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains blob "error term" || contains blob "Encountered error" then
    Reject
  else if contains blob "Type mismatch:" || contains blob "Evaluation error:" then
    Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "purpose-ev-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject -> "reject" in
  assert_equal ~msg:label ~printer:show expected actual

(* Render Data the way pluc parses an applied constant (same rendering
   the locked-route tests use; see scripts/cost/contexts.py render_arg). *)
let rec render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]" (String.concat ", " (List.map render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) -> Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

(* ------------------------------------------------------------------ *)
(* Fixtures (Cabol_kernel.Sc_fixture, the repo's existing builders).   *)
(* ------------------------------------------------------------------ *)

let ben = hex_to_bytes "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let other = String.make 28 'x'
let txid32 = String.make 32 't'
let policy = String.make 28 'p'

let spending_ctx signatories =
  Fx.to_script_context_data
    ~signatories ~validity_lower:0 ~output_addrs:[ (ben, 40) ]
    (Fx.Spending
       {
         Fx.tx_id = txid32;
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = ben;
       })

let minting_ctx entries =
  Fx.to_script_context_data ~mint:(Fx.data_mint_value entries)
    (Fx.Minting
       {
         Fx.currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let pubkey_credential pkh = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])

let set_scriptinfo si = function
  | U.Constr (sc_tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

let rewarding_base =
  Fx.to_script_context_data ~signatories:[]
    (Fx.Spending
       {
         Fx.tx_id = txid32;
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = ben;
       })

let rewarding_ctx cred =
  set_scriptinfo (U.Constr (Z.of_int 2, [ cred ])) rewarding_base

(* V3 TxCertRegStaking is Constr 0 [Credential, Maybe Lovelace] (lane 88
   r28 N4: the 1-field shape was not ledger-shaped). Plutus Data Nothing
   is Constr 1 []; Just 2000000 is Constr 0 [I 2000000]. *)
let dummy_tx_cert =
  U.Constr
    (Z.zero, [ pubkey_credential (String.make 28 'c'); U.Constr (Z.one, []) ])

let dummy_tx_cert_just =
  U.Constr
    ( Z.zero,
      [
        pubkey_credential (String.make 28 'c');
        U.Constr (Z.zero, [ U.I (Z.of_int 2000000) ]);
      ] )

let dummy_voter =
  U.Constr (Z.zero, [ pubkey_credential (String.make 28 'v') ])

let dummy_proposal_procedure =
  U.Constr
    (Z.zero,
      [
        U.I Z.zero;
        pubkey_credential (String.make 28 'g');
        U.Constr (Z.of_int 6, []);
      ])

let script_info_of_purpose purpose =
  match purpose with
  | Purpose.Spending -> (
      match spending_ctx [ ben ] with
      | U.Constr (_, [ _; _; ((U.Constr _) as script_info) ]) -> script_info
      | _ -> assert_failure "spending fixture is not a ScriptContext Constr")
  | Purpose.Minting -> U.Constr (Z.zero, [ U.B (Bytes.of_string policy) ])
  | Purpose.Rewarding ->
      U.Constr
        (Z.of_int 2, [ pubkey_credential (Bytes.to_string (Bytes.make 28 'r')) ])
  | Purpose.Certifying ->
      U.Constr (Z.of_int 3, [ U.I Z.zero; dummy_tx_cert ])
  | Purpose.Voting -> U.Constr (Z.of_int 4, [ dummy_voter ])
  | Purpose.Proposing ->
      U.Constr (Z.of_int 5, [ U.I Z.zero; dummy_proposal_procedure ])

let certifying_ctx_just =
  set_scriptinfo
    (U.Constr (Z.of_int 3, [ U.I Z.zero; dummy_tx_cert_just ]))
    rewarding_base

let gov_ctx purpose =
  match purpose with
  | Purpose.Spending -> spending_ctx [ ben ]
  | Purpose.Minting -> minting_ctx [ (policy, [ ("tok", 1) ]) ]
  | Purpose.Rewarding | Purpose.Certifying | Purpose.Voting | Purpose.Proposing
    ->
      set_scriptinfo (script_info_of_purpose purpose) rewarding_base

(* ------------------------------------------------------------------ *)
(* Rows: one cell per (purpose, level).                                *)
(* ------------------------------------------------------------------ *)

let levels = [ ("default", ""); ("-O1", "1") ]

let compile_check ~label ~opt ~name ~want_warning =
  let uplc, log = compile_cli ~label ~opt name in
  assert_bool (label ^ ": artifact must be non-empty")
    (String.length (String.trim uplc) > 0);
  let warns = count_occurrences log "PASC-W001" in
  if want_warning then
    assert_equal ~msg:(label ^ ": exactly one PASC-W001") ~printer:string_of_int
      1 warns
  else
    assert_equal ~msg:(label ^ ": no PASC-W001, got: " ^ log)
      ~printer:string_of_int 0 warns;
  uplc

let cell_spending _ =
  List.iter
    (fun (level, opt) ->
      let label = "spending/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"shared_signer.pascard"
          ~want_warning:false
      in
      assert_verdict (label ^ ": ben signs accepts") Accept
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ])));
      assert_verdict (label ^ ": stranger rejects") Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ other ]))))
    levels

let cell_minting _ =
  List.iter
    (fun (level, opt) ->
      let label = "minting/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"purpose_minting.pascard"
          ~want_warning:false
      in
      assert_verdict (label ^ ": one-shot mint accepts") Accept
        (evaluate label uplc
           (arg_of_data (minting_ctx [ (policy, [ ("tok", 1) ]) ])));
      assert_verdict (label ^ ": empty mint rejects (missing mint)") Reject
        (evaluate label uplc (arg_of_data (minting_ctx [])));
      assert_verdict (label ^ ": spending context rejects (wrong purpose)")
        Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ]))))
    levels

let cell_rewarding _ =
  let target = Bytes.make 28 'r' |> Bytes.to_string in
  List.iter
    (fun (level, opt) ->
      let label = "rewarding/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"purpose_rewarding.pascard"
          ~want_warning:false
      in
      assert_verdict (label ^ ": matching credential accepts") Accept
        (evaluate label uplc
           (arg_of_data (rewarding_ctx (pubkey_credential target))));
      assert_verdict (label ^ ": other credential rejects (wrong credential)")
        Reject
        (evaluate label uplc
           (arg_of_data (rewarding_ctx (pubkey_credential other))));
      assert_verdict (label ^ ": spending context rejects (wrong purpose)")
        Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ]))))
    levels

let cell_gov purpose name _ =
  List.iter
    (fun (level, opt) ->
      let purpose_name = Purpose.purpose_to_string purpose in
      let label = purpose_name ^ "/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name ~want_warning:false
      in
      assert_verdict (label ^ ": matching purpose accepts") Accept
        (evaluate label uplc (arg_of_data (gov_ctx purpose)));
      assert_verdict (label ^ ": spending context rejects (wrong purpose)")
        Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ]))))
    levels

(* Lane 88 r28 N4: the UnRegStaking-shaped cert (Just 2000000 deposit)
   is the second ledger-shaped TxCert the shipped artifact must accept. *)
let cell_certifying_just _ =
  List.iter
    (fun (level, opt) ->
      let label = "certifying-just/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"purpose_certifying.pascard"
          ~want_warning:false
      in
      assert_verdict (label ^ ": UnRegStaking-shaped Just cert accepts") Accept
        (evaluate label uplc (arg_of_data certifying_ctx_just));
      assert_verdict (label ^ ": spending context rejects (wrong purpose)")
        Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ]))))
    levels

let cell_r1 _ =
  List.iter
    (fun (level, opt) ->
      let label = "r1-always-accept/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"always_accept.pascard"
          ~want_warning:true
      in
      assert_verdict (label ^ ": spending argument accepts") Accept
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ])));
      assert_verdict (label ^ ": minting argument accepts") Accept
        (evaluate label uplc
           (arg_of_data (minting_ctx [ (policy, [ ("tok", 1) ]) ]))))
    levels

let suite =
  "purpose-evidence"
  >::: [
         "no compiler debug env vars set" >:: test_no_compiler_debug_env;
         "spending: SharedSigner accept + wrong-signer reject" >:: cell_spending;
         "minting: MintGate accept + missing-mint/wrong-purpose reject"
         >:: cell_minting;
         "rewarding: RewardGate accept + wrong-credential/wrong-purpose \
          reject"
         >:: cell_rewarding;
         "certifying: GovCert accept + wrong-purpose reject"
         >:: cell_gov Purpose.Certifying "purpose_certifying.pascard";
         "certifying: UnRegStaking-shaped Just-deposit cert accepts"
         >:: cell_certifying_just;
         "voting: GovVote accept + wrong-purpose reject"
         >:: cell_gov Purpose.Voting "purpose_voting.pascard";
         "proposing: GovPropose accept + wrong-purpose reject"
         >:: cell_gov Purpose.Proposing "purpose_proposing.pascard";
         "r1: AlwaysAccept warns once and accepts any argument" >:: cell_r1;
       ]

let () = run_test_tt_main suite
