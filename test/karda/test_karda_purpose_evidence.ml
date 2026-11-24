(* Karda Plutus V3 purpose release evidence (ADDENDUM 12(4)).
   For every Plutus V3 purpose Karda claims (Spending, Minting,
   Certifying, Rewarding, Voting, Proposing) one TRACKED program under
   examples/karda/ is compiled with the release CLI (no CABOL_DEBUG_*
   env vars in the compile environment) at default and -O1, and the
   pinned pluc evaluates it on a real ScriptContext fixture (accept)
   and on one that must be rejected for the stated reason. Accept
   asserts exit 0 with [(con unit ())] on stdout; reject asserts a
   nonzero exit with [Evaluation error] on stderr. Fixtures are
   authentic ScriptContext encodings built on Ep_karda_purpose (the
   EP-KARDA M1 six-purpose matrix builders): the 16-field teaching
   TxInfo with the purpose's real ScriptInfo shape — never synthetic
   dictionaries. The R1 program with the KARD-W001 warning is a
   separate row (accept on any argument: unit and a real context). *)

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

let txinfo_of ~signatories ~mint =
  M.txinfo ~valid_range:teaching_range ~signatories ~mint ()

let script_context ~signatories ~mint ~redeemer script_info =
  M.constr P.ScriptContext.constr_tag [ txinfo_of ~signatories ~mint; redeemer;
    script_info ]

(* Spending (shared_signer.karda): the ben key must have signed. *)
let ben_hex =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let spending_accept =
  lazy
    (M.context_of_purpose
       ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
       ~signatories:[ M.fb ben_hex ] Purpose.Spending)

let spending_reject =
  lazy
    (M.context_of_purpose
       ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
       ~signatories:[ M.fb M.pkh_b ] Purpose.Spending)

(* Minting (purpose_mint.karda): at most one "nft" of the own policy. *)
let mint_of policy_bytes assets =
  U.Map
    [
      ( U.B policy_bytes,
        U.Map (List.map (fun (name, qty) -> (U.B name, M.i qty)) assets) );
    ]

let policy_bytes = Bytes.of_string M.minting_policy
let nft_name = Bytes.of_string "nft"

let minting_accept =
  lazy
    (M.context_of_purpose
       ~mint:(Some (mint_of policy_bytes [ (nft_name, 1) ]))
       Purpose.Minting)

let minting_reject =
  lazy
    (M.context_of_purpose
       ~mint:(Some (mint_of policy_bytes [ (nft_name, 2) ]))
       Purpose.Minting)

(* Certifying (purpose_certify.karda): the certificate owner must be the
   28-byte 0x62 key. *)
let cert_ctx cert =
  script_context ~signatories:[] ~mint:(U.Map []) ~redeemer:(M.i 0)
    (M.constr P.ScriptInfo.certifying_tag [ M.i 0; cert ])

let certifying_accept =
  lazy (cert_ctx (M.constr 0 [ M.fb M.pkh_b; M.fb M.pkh_a ]))

let certifying_reject =
  lazy (cert_ctx (M.constr 0 [ M.fb M.pkh_a; M.fb M.pkh_b ]))

(* Rewarding (purpose_reward.karda): the stake key holder must sign. *)
let reward_ctx ~credential ~signatories =
  script_context ~signatories ~mint:(U.Map []) ~redeemer:(M.i 0)
    (M.constr P.ScriptInfo.rewarding_tag [ credential ])

let rewarding_accept =
  lazy
    (reward_ctx
       ~credential:(M.constr 0 [ M.fb M.pkh_a ])
       ~signatories:[ M.fb M.pkh_a; M.fb M.pkh_b ])

let rewarding_reject =
  lazy
    (reward_ctx
       ~credential:(M.constr 0 [ M.fb M.pkh_a ])
       ~signatories:[ M.fb M.pkh_b ])

(* Voting (purpose_vote.karda): the committee voter must sign. *)
let voter_key = String.make 28 'v'
let other_key = String.make 28 'o'

let vote_ctx ~voter ~signatories =
  script_context ~signatories ~mint:(U.Map []) ~redeemer:(M.i 0)
    (M.constr P.ScriptInfo.voting_tag [ voter ])

let voting_accept =
  lazy
    (vote_ctx
       ~voter:(M.constr 0 [ M.b voter_key ])
       ~signatories:[ M.b other_key; M.b voter_key ])

let voting_reject =
  lazy
    (vote_ctx
       ~voter:(M.constr 0 [ M.b voter_key ])
       ~signatories:[ M.b other_key ])

(* Proposing (purpose_propose.karda): the deposit must reach 500. *)
let prop_key = String.make 28 'p'

let propose_ctx deposit =
  script_context ~signatories:[] ~mint:(U.Map []) ~redeemer:(M.i 0)
    (M.constr P.ScriptInfo.proposing_tag
       [ M.i 0; M.constr 0 [ M.i deposit; M.b prop_key; M.b (String.make 28 'b') ] ])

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
      reject_reason = "wrong credential (owner mismatch)";
    };
    {
      name = "rewarding";
      file_key = "REWARD";
      accept = rewarding_accept;
      reject = Some rewarding_reject;
      reject_reason = "stake key holder did not sign";
    };
    {
      name = "voting";
      file_key = "VOTE";
      accept = voting_accept;
      reject = Some voting_reject;
      reject_reason = "voter did not sign";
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
