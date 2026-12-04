(* Karda Plutus V3 purpose release evidence (ADDENDUM 12(4)).
   For every Plutus V3 purpose Karda claims (Spending, Minting,
   Certifying, Rewarding, Voting, Proposing) one TRACKED program under
   examples/karda/ is compiled with the release CLI (no CABOL_DEBUG_*
   env vars in the compile environment) at default and -O1, and the
   pinned pluc evaluates it on a real ScriptContext fixture (accept)
   and on one that must be rejected for the stated reason. Accept
   asserts exit 0 with [(con unit ())] on stdout; reject asserts a
   nonzero exit with [Evaluation error] on stderr. Fixtures are real
   Plutus V3 encodings: every row uses the real ScriptInfo
   constructors (Spending over an outref with a Just datum, Minting
   over a CurrencySymbol, CommitteeVoter over a ScriptCredential,
   RegStaking over a ScriptCredential with a real deposit, a
   ScriptCredential, a ProposalProcedure carrying a real
   ParameterChange action) — over a real-width 16-field TxInfo
   (32-byte tx ids, 28-byte key hashes) whose own ledger record (the
   spent input at the script address with the inline datum, mint,
   txCerts, wdrl, votes, proposals) matches the ScriptInfo. Never synthetic
   dictionaries: a program that rejects every authentic encoding is
   false evidence, so each row carries an authentic accept twin and an
   authentic reject twin.
   The R1 program with the KARD-W001 warning is a separate row
   (accept on any argument: unit and a real context). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3
module Purpose = Cabol_kernel.Script_context
module M = Ep_karda_purpose

let pluc_path =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "KARDA_PURPOSE_CLI"

let src name = required ("KARDA_PURPOSE_SRC_" ^ name)

(* The release compile environment: drop every compiler debug variable
   (ADDENDUM 13(5): release builds ignore them). *)
let is_debug_env entry =
  let prefix = "CABOL_DEBUG" in
  String.length entry >= String.length prefix
  && String.sub entry 0 (String.length prefix) = prefix

let release_env () =
  Array.of_list
    (List.filter
       (fun entry -> not (is_debug_env entry))
       (Array.to_list (Unix.environment ())))

let assert_no_debug_env _ =
  Array.iter
    (fun entry ->
      assert_bool
        ("debug env var leaked into compile environment: " ^ entry)
        (not (is_debug_env entry)))
    (release_env ())

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

(* Compile a tracked source with the CLI at the requested level. Returns
   the artifact path and the compiler stderr. *)
let compile ~label ~level source =
  let out = Filename.temp_file "karda-purpose-evidence-" ".uplc" in
  let argv =
    match level with
    | `Default -> [| cli; "compile"; source; "-o"; out |]
    | `O1 -> [| cli; "compile"; "-O"; "1"; source; "-o"; out |]
  in
  let err_path = Filename.temp_file "karda-purpose-evidence-" ".stderr" in
  let pid =
    Unix.create_process_env cli argv (release_env ()) Unix.stdin
      Unix.stdout
      (Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600)
  in
  let status = status_code (snd (Unix.waitpid [] pid)) in
  let ic = open_in_bin err_path in
  let stderr =
    Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
        really_input_string ic (in_channel_length ic))
  in
  (try Sys.remove err_path with Sys_error _ -> ());
  assert_equal ~msg:(label ^ ": CLI compile exits 0") 0 status;
  (out, stderr)

let contains text needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = needle || loop (i + 1))
  in
  loop 0

let data_arg d = Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data d

type pluc_result = { status : int; stdout : string; stderr : string }

let run_pluc uplc arg =
  if not (Sys.file_exists pluc_path) then
    skip_if true ("pinned pluc missing: " ^ pluc_path);
  let out_path = Filename.temp_file "karda-purpose-evidence-" ".stdout" in
  let err_path = Filename.temp_file "karda-purpose-evidence-" ".stderr" in
  let argv = [| "pluc"; uplc; "--arg"; arg |] in
  let out_fd =
    Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let err_fd =
    Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let pid = Unix.create_process pluc_path argv Unix.stdin out_fd err_fd in
  Unix.close out_fd;
  Unix.close err_fd;
  let status = status_code (snd (Unix.waitpid [] pid)) in
  let read path =
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () ->
        close_in_noerr ic;
        (try Sys.remove path with Sys_error _ -> ()))
      (fun () -> really_input_string ic (in_channel_length ic))
  in
  { status; stdout = read out_path; stderr = read err_path }

let assert_pluc_accept ~label uplc arg =
  let r = run_pluc uplc arg in
  assert_equal ~msg:(label ^ ": pluc exit 0") 0 r.status;
  assert_bool
    (label ^ ": accept is (con unit ()), stdout was: " ^ r.stdout)
    (contains r.stdout "(con unit ())")

let assert_pluc_reject ~label uplc arg =
  let r = run_pluc uplc arg in
  assert_bool
    (label ^ ": pluc rejects (exit " ^ string_of_int r.status ^ ")")
    (r.status <> 0);
  assert_bool
    (label ^ ": reject is an evaluation failure, stderr was: " ^ r.stderr)
    (contains r.stderr "Evaluation error")

(* ------------------------------------------------------------------ *)
(* Fixtures: authentic ScriptContext encodings for each purpose.       *)
(* ------------------------------------------------------------------ *)

let teaching_range =
  M.interval_data ~lower_closed:true (M.Finite 2000) ~upper_closed:true
    M.Pos_inf

(* Minting (purpose_mint.karda): at most one "nft" of the own policy. *)
let mint_of policy_bytes assets =
  U.Map
    [
      ( U.B policy_bytes,
        U.Map (List.map (fun (name, qty) -> (U.B name, M.i qty)) assets) );
    ]

let policy_bytes = Bytes.of_string M.minting_policy
let nft_name = Bytes.of_string "nft"

(* Lane 90 r35 (review r33 B3): real Plutus V3 encodings for the four
   rebuilt rows. Every tx id is 32 bytes, every key hash 28 bytes; each
   ScriptInfo is the real constructor AND the TxInfo carries that
   purpose's own ledger record. RegStaking is TxCert tag 0 over a
   ScriptCredential with a real 2000000-lovelace deposit (a key
   credential with no deposit never runs a certifying script); the voter
   is CommitteeVoter (Voter tag 0) over a ScriptCredential (a voting
   script runs only for script-credential voters, and the program never
   requires the script hash to sign); the reward credential is a
   ScriptCredential (Credential tag 1, the only credential a script ever
   sees) with its withdrawal entry; and the procedure is
   ProposalProcedure tag 0 [deposit; Credential; GovernanceAction] with
   a real ParameterChange action (tag 0 — InfoAction, tag 6, runs no
   proposing script), listed in txInfoProposalProcedures. Cross-checked
   against Cabol_common.Plutus_v3, src/pascard/gov_boundary.ml and
   scripts/cost/contexts.py. *)
let real_txid = Bytes.make 32 '\x11'

let script_cc = String.concat "" (List.init 28 (fun _ -> "cc"))
let script_dd = String.concat "" (List.init 28 (fun _ -> "dd"))

let pubkey_credential hex = M.constr 0 [ M.fb hex ]
let script_credential hex = M.constr 1 [ M.fb hex ]

let real_txinfo ?(certs = []) ?(wdrl = U.Map []) ?(votes = U.Map [])
    ?(proposals = []) ~signatories ~mint () =
  let empty_list = M.dlist [] in
  let empty_map = U.Map [] in
  M.constr P.TxInfo.constr_tag
    [ M.dlist
        [ M.constr 0
            [ M.constr 0 [ U.B real_txid; M.i 0 ];
              M.txout M.pkh_b (M.value_map 10) ] ];
      empty_list;
      M.dlist [ M.txout M.pkh_b (M.value_map 5) ];
      M.i 0;
      mint;
      M.dlist certs;
      wdrl;
      teaching_range;
      M.dlist signatories;
      empty_map;
      empty_map;
      U.B real_txid;
      votes;
      M.dlist proposals;
      M.nothing;
      M.nothing ]

let real_context ?(certs = []) ?(wdrl = U.Map []) ?(votes = U.Map [])
    ?(proposals = []) ~signatories ~mint ~redeemer script_info =
  M.constr P.ScriptContext.constr_tag
    [ real_txinfo ~certs ~wdrl ~votes ~proposals ~signatories ~mint ();
      redeemer;
      script_info ]

(* Spending (shared_signer.karda): the ben key must have signed.
   Lane 90 r37 (review r36 B3): the spending and minting rows build on
   the same real-width TxInfo as the four rebuilt rows — 32-byte tx
   ids, and the spent input at the script address carrying the inline
   datum named by the spending ScriptInfo's Just (no 5-byte outref
   txid, no 18-byte tx id, no datum-less pubkey input). *)
let ben_hex =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let spend_script_hex = String.concat "" (List.init 28 (fun _ -> "5c"))

let spend_datum = M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000

let script_address_hex hex =
  M.constr 0 [ script_credential hex; M.nothing ]

let txout_inline_datum address value datum =
  M.constr P.TxOut.constr_tag
    [
      address;
      value;
      M.constr P.OutputDatum.inline_datum_tag [ datum ];
      M.nothing;
    ]

let spending_script_info =
  M.constr P.ScriptInfo.spending_tag
    [ M.constr 0 [ U.B real_txid; M.i 0 ]; M.just spend_datum ]

let spending_txinfo ~signatories ~mint =
  let script_in =
    M.constr 0
      [
        M.constr 0 [ U.B real_txid; M.i 0 ];
        txout_inline_datum
          (script_address_hex spend_script_hex)
          (M.value_map 10) spend_datum;
      ]
  in
  let pubkey_in =
    M.constr 0
      [
        M.constr 0 [ U.B real_txid; M.i 1 ];
        M.txout M.pkh_b (M.value_map 5);
      ]
  in
  M.constr P.TxInfo.constr_tag
    [
      M.dlist [ script_in; pubkey_in ];
      M.dlist [];
      M.dlist [ M.txout M.pkh_b (M.value_map 5) ];
      M.i 0;
      mint;
      M.dlist [];
      U.Map [];
      teaching_range;
      M.dlist signatories;
      U.Map [];
      U.Map [];
      U.B real_txid;
      U.Map [];
      M.dlist [];
      M.nothing;
      M.nothing;
    ]

let spending_context ~signatories =
  M.constr P.ScriptContext.constr_tag
    [
      spending_txinfo ~signatories ~mint:(U.Map []);
      M.i 0;
      spending_script_info;
    ]

let spending_accept =
  lazy (spending_context ~signatories:[ M.fb ben_hex ])

let spending_reject =
  lazy (spending_context ~signatories:[ M.fb M.pkh_b ])

let minting_context qty =
  M.constr P.ScriptContext.constr_tag
    [
      spending_txinfo ~signatories:[]
        ~mint:(mint_of policy_bytes [ (nft_name, qty) ]);
      M.i 0;
      M.constr P.ScriptInfo.minting_tag [ U.B policy_bytes ];
    ]

let minting_accept = lazy (minting_context 1)
let minting_reject = lazy (minting_context 2)

(* Certifying (purpose_certify.karda): the RegStaking certificate's
   registered credential must be the 28-byte 0xbb script hash, with a
   real 2000000-lovelace deposit. *)
let reg_staking hex =
  M.constr 0 [ script_credential hex; M.just (M.i 2000000) ]

let cert_ctx cert =
  real_context ~signatories:[] ~mint:(U.Map []) ~redeemer:(M.i 0)
    ~certs:[ cert ]
    (M.constr P.ScriptInfo.certifying_tag [ M.i 0; cert ])

let certifying_accept = lazy (cert_ctx (reg_staking M.pkh_b))
let certifying_reject = lazy (cert_ctx (reg_staking M.pkh_a))

(* Rewarding (purpose_reward.karda): the ScriptCredential must be the
   28-byte 0xcc script hash. *)
let reward_ctx credential =
  real_context ~signatories:[] ~mint:(U.Map []) ~redeemer:(M.i 0)
    ~wdrl:(U.Map [ (credential, M.i 0) ])
    (M.constr P.ScriptInfo.rewarding_tag [ credential ])

let rewarding_accept = lazy (reward_ctx (script_credential script_cc))
let rewarding_reject = lazy (reward_ctx (script_credential script_dd))

(* Voting (purpose_vote.karda): the CommitteeVoter's credential is the
   0xbb script hash, and the admin key 0x070a..f3 signs. A voting script
   runs only for script-credential voters; the script hash itself never
   signs. *)
let committee_voter hex = M.constr 0 [ script_credential hex ]

(* The governance action under vote: tag 0 [32-byte tx id, index] with a
   tag-1 vote — the vote content is not the condition. *)
let gov_txid = Bytes.make 32 '\x44'

let gov_action_id = M.constr 0 [ U.B gov_txid; M.i 0 ]

let votes_of voter = U.Map [ (voter, U.Map [ (gov_action_id, M.constr 1 []) ]) ]

let vote_ctx ~voter ~signatories =
  real_context ~signatories ~mint:(U.Map []) ~redeemer:(M.i 0)
    ~votes:(votes_of voter)
    (M.constr P.ScriptInfo.voting_tag [ voter ])

let voting_accept =
  lazy
    (vote_ctx
       ~voter:(committee_voter M.pkh_b)
       ~signatories:[ M.fb ben_hex ])

let voting_reject =
  lazy
    (vote_ctx
       ~voter:(committee_voter M.pkh_b)
       ~signatories:[ M.fb M.pkh_a ])

(* Proposing (purpose_propose.karda): the deposit (procedure field 0,
   ScriptInfo field 1 — not the ScriptInfo index) must reach 500. The
   action is a real ParameterChange (tag 0: no update, no move, guarded
   by the fixture's own minting policy hash) — InfoAction (tag 6) runs
   no proposing script. *)
let parameter_change =
  M.constr 0 [ M.nothing; U.Map []; M.just (U.B policy_bytes) ]

let proposal_procedure ~deposit ~credential =
  M.constr 0 [ M.i deposit; credential; parameter_change ]

let propose_ctx deposit =
  let proc =
    proposal_procedure ~deposit ~credential:(pubkey_credential M.pkh_b)
  in
  real_context ~signatories:[] ~mint:(U.Map []) ~redeemer:(M.i 0)
    ~proposals:[ proc ]
    (M.constr P.ScriptInfo.proposing_tag [ M.i 0; proc ])

let proposing_accept = lazy (propose_ctx 1000)
let proposing_reject = lazy (propose_ctx 100)

(* R1 (always_accept.karda): accepts any argument. *)
let r1_unit = "(con unit ())"
let r1_ctx = lazy (data_arg (Lazy.force spending_accept))

(* ------------------------------------------------------------------ *)
(* Rows: purpose | program | accept fixture | reject fixture + reason *)
(* ------------------------------------------------------------------ *)

type row = {
  name : string;
  file_key : string;
  accept : U.data Lazy.t;
  reject : U.data Lazy.t option;
  reject_reason : string;
}

let rows =
  [
    {
      name = "spending";
      file_key = "SHARED_SIGNER";
      accept = spending_accept;
      reject = Some spending_reject;
      reject_reason = "wrong signer (ben did not sign)";
    };
    {
      name = "minting";
      file_key = "MINT";
      accept = minting_accept;
      reject = Some minting_reject;
      reject_reason = "mint cap exceeded (2 > 1)";
    };
    {
      name = "certifying";
      file_key = "CERTIFY";
      accept = certifying_accept;
      reject = Some certifying_reject;
      reject_reason = "wrong registered credential (0xaa, not 0xbb)";
    };
    {
      name = "rewarding";
      file_key = "REWARD";
      accept = rewarding_accept;
      reject = Some rewarding_reject;
      reject_reason = "wrong script credential (0xdd, not 0xcc)";
    };
    {
      name = "voting";
      file_key = "VOTE";
      accept = voting_accept;
      reject = Some voting_reject;
      reject_reason = "admin did not sign";
    };
    {
      name = "proposing";
      file_key = "PROPOSE";
      accept = proposing_accept;
      reject = Some proposing_reject;
      reject_reason = "deposit too small (100 < 500)";
    };
  ]

let levels = [ (`Default, "default"); (`O1, "-O1") ]

let test_row row _ =
  List.iter
    (fun (level, level_name) ->
      let label = Printf.sprintf "purpose-%s-%s" row.name level_name in
      let uplc, stderr = compile ~label ~level (src row.file_key) in
      Fun.protect
        ~finally:(fun () -> (try Sys.remove uplc with Sys_error _ -> ()))
        (fun () ->
          (* Purposeful programs carry no KARD-W001 warning. *)
          assert_bool
            (label ^ ": no KARD-W001, stderr was: " ^ stderr)
            (not (contains stderr "KARD-W001"));
          assert_pluc_accept ~label:(label ^ "-accept") uplc
            (data_arg (Lazy.force row.accept));
          (match row.reject with
          | None -> ()
          | Some reject ->
              assert_pluc_reject
                ~label:(label ^ "-reject-" ^ row.reject_reason)
                uplc
                (data_arg (Lazy.force reject)))))
    levels

let test_r1 _ =
  List.iter
    (fun (level, level_name) ->
      let label = Printf.sprintf "purpose-r1-%s" level_name in
      let uplc, stderr = compile ~label ~level (src "ALWAYS_ACCEPT") in
      Fun.protect
        ~finally:(fun () -> (try Sys.remove uplc with Sys_error _ -> ()))
        (fun () ->
          assert_bool
            (label ^ ": KARD-W001 warning present, stderr was: " ^ stderr)
            (contains stderr "KARD-W001");
          (* Accept on any argument: unit and a real ScriptContext. *)
          assert_pluc_accept ~label:(label ^ "-accept-unit") uplc r1_unit;
          assert_pluc_accept ~label:(label ^ "-accept-ctx") uplc
            (Lazy.force r1_ctx)))
    levels

let suite =
  "karda-purpose-evidence"
  >::: ("no-debug-env" >:: assert_no_debug_env)
       :: ("r1-always-accept" >:: test_r1)
       :: List.map
            (fun row -> ("purpose-" ^ row.name) >:: test_row row)
            rows

let () = run_test_tt_main suite
