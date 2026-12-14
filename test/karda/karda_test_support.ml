(** Shared fixtures for the Karda batteries: Plutus V3 [Data] fixtures
    (the CU-005 golden-spec shapes), the contained pluc runner and the
    accept/reject assertions. Compilation goes through the real [Karda]
    frontend, never through hand-built IR. *)

open OUnit2

module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process
module O = Cabol_common.Optimization_level

let diag_text ds = String.concat "; " (List.map D.to_string ds)

let project_root =
  let rec loop dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then Sys.getcwd () else loop parent
  in
  loop (Sys.getcwd ())

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

(** An example under [examples/karda] (a dune [source_tree] dep). *)
let example name =
  let candidates =
    [ Filename.concat "../../examples/karda" name;
      Filename.concat (Filename.concat project_root "examples/karda") name ]
  in
  match List.find_opt Sys.file_exists candidates with
  | Some p -> (p, read_file p)
  | None -> failwith ("example not found: " ^ name)

(** Compile source text at [level]; fails the test on any error. *)
let compile_artifacts ?params_sidecar ?debug_labels ?check_policy ?cabol_checks
    ?(path = "t.karda") level src =
  match
    Cabol_karda.Karda.compile_source ~requested_optimization:level
      ?params_sidecar ?debug_labels ?check_policy ?cabol_checks ~path src
  with
  | Error ds -> assert_failure ("compile failed: " ^ diag_text ds)
  | Ok out -> (
      match out.Cabol_backend.Compile.artifacts with
      | None ->
          assert_failure
            ("compile produced no artifacts: "
            ^ diag_text out.Cabol_backend.Compile.diagnostics)
      | Some a -> a)

let compile_text ?params_sidecar ?debug_labels ?check_policy ?cabol_checks
    ?path level src =
  (compile_artifacts ?params_sidecar ?debug_labels ?check_policy
     ?cabol_checks ?path level src)
    .Cabol_backend.Backend_artifacts.uplc_text

(** First error diagnostic of a failed compile (code, message, line). *)
let compile_error ?(path = "t.karda") src =
  match Cabol_karda.Karda.compile_source ~path src with
  | Error (d :: _) -> d
  | Error [] -> assert_failure "failed without a diagnostic"
  | Ok _ -> assert_failure "expected a compile error, compiled cleanly"

(* ------------------------------------------------------------------ *)
(* Plutus Data fixtures (open-world schemas, golden-spec shapes).      *)
(* ------------------------------------------------------------------ *)

let uB s = U.B s
let uI n = U.I (Z.of_int n)
let uC tag fs = (U.Constr (Z.of_int tag, fs) : U.data)
let uL xs = U.DataList xs
let uM kvs = U.Map kvs
let just d = uC 0 [ d ]
let nothing = uC 1 []

let seller_b = Bytes.make 28 'S'
let policy_b = Bytes.make 28 'P'
let token_b = Bytes.of_string "TKN"
let script_h = Bytes.make 28 'H'
let txid_b = Bytes.make 32 'T'

let addr_pkh pkh = uC 0 [ uC 0 [ uB pkh ]; uC 1 [] ]
let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]

let value lovelace assets =
  let ada = (uB Bytes.empty, U.Map [ (uB Bytes.empty, uI lovelace) ]) in
  (* Group tokens by policy: a canonical Value carries one entry per
     policy, so same-policy multi-token outputs keep distinct map keys
     (a naive per-triple entry would duplicate the policy key and skew
     key enumeration). *)
  let grouped =
    List.fold_left
      (fun acc (pol, tok, q) ->
        let pt, tt = (uB pol, uB tok) in
        match List.assoc_opt pt acc with
        | None -> (pt, [ (tt, uI q) ]) :: acc
        | Some toks ->
            (pt, (tt, uI q) :: toks) :: List.remove_assoc pt acc)
      [] assets
  in
  let assets_m =
    List.map
      (fun (pol, toks) -> (pol, U.Map (List.rev toks)))
      (List.rev grouped)
  in
  U.Map (if lovelace = 0 then assets_m else ada :: assets_m)

let txout addr lovelace assets datum =
  let datum_f =
    match datum with
    | None -> uC 0 []
    | Some d -> uC 2 [ d ]
  in
  uC 0 [ addr; value lovelace assets; datum_f; uC 1 [] ]

let txin ref_idx out = uC 0 [ uC 0 [ uB txid_b; uI ref_idx ]; out ]

let bound ext closed = uC 0 [ ext; uC (if closed then 1 else 0) [] ]
let neginf = uC 0 []
let posinf = uC 2 []
let finite t = uC 1 [ uI t ]
let interval lb ub = uC 0 [ lb; ub ]

let txinfo ?(wdrl = []) ?(votes = []) ?(mint = []) ?(certs = [])
    ?(red = uM []) ?(dats = uM []) ?(props = []) ~inputs ~outputs ~range
    ~sigs () =
  uC 0
    [
      uL inputs;
      uL [];
      uL outputs;
      uI 1;
      uM mint;
      uL certs;
      uM wdrl;
      range;
      uL (List.map (fun s -> uB s) sigs);
      red;
      dats;
      uB txid_b;
      uM votes;
      uL props;
      nothing;
      nothing;
    ]

let scriptinfo_spending spent_ref datum =
  uC 1 [ spent_ref; just datum ]

let ctx_of ?wdrl ?votes ?mint ?certs ?red ?dats ?props ~inputs ~outputs
    ~range ~sigs ~redeemer ~scriptinfo () =
  uC 0
    [
      txinfo ?wdrl ?votes ?mint ?certs ?red ?dats ?props ~inputs ~outputs
        ~range ~sigs ();
      redeemer;
      scriptinfo;
    ]

let spent_ref = uC 0 [ uB txid_b; uI 0 ]

let spent_input =
  txin 0
    (txout (addr_script script_h) 0 [ (policy_b, token_b, 1) ] None)

(** Run [program] applied to [datas] (in order) under pluc. *)
let pluc_run_args ?(trace = false) ~label program datas =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let arg_flags =
    List.concat_map (fun d -> [ "--arg"; Pluc.data_constant d ]) datas
  in
  match
    Pluc.with_temp_files ~prefix:"cir_auction_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            let argv =
              Array.of_list
                ([ "pluc" ]
                @ (if trace then [ "--trace" ] else [])
                @ arg_flags @ [ input ])
            in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure ->
                Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let includes hay needle =
  let n = String.length needle in
  let h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

let assert_pluc_accept_args ~label program datas =
  let result = pluc_run_args ~label program datas in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0 && includes output "(con unit ())")

(** A reject is a fail-closed script failure: the explicit error term, or
    a builtin that fails closed on a short list ([headList]/[tailList] of
    an empty list). A type mismatch is a compiler bug, never a reject.
    With [expect], the program must be a [~debug_labels:true] -O1 build
    and the [--trace] output must be exactly the expected label, so a
    reject that fires at the wrong check (or fires several) fails. *)
let assert_pluc_reject_args ?expect ~label program datas =
  let result = pluc_run_args ~trace:(expect <> None) ~label program datas in
  let output = pluc_blob result in
  let unwrap_mismatch =
    includes output "Type mismatch:"
    && List.exists (includes output)
         [ "unIData("; "unBData("; "unListData("; "unMapData(";
           "unConstrData(" ]
  in
  assert_bool
    (Printf.sprintf "%s: expected a fail-closed script failure, output %s"
       label (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && (includes output "Encountered error term"
       || includes output "empty list"
       || includes output "Case out of bounds"
       || unwrap_mismatch)
    && (not (includes output "Type mismatch:") || unwrap_mismatch));
  match expect with
  | None -> ()
  | Some want ->
      (* Exactly one trace, and it is the expected check. (At -O3 the
         optimizer hoists total [trace] calls out of their branches, so
         labelled programs are built at -O1.) *)
      let traces =
        List.filter
          (fun l -> String.length l >= 7 && String.sub l 0 7 = "TRACE: ")
          (String.split_on_char '\n' output)
      in
      let starts_with l p =
        String.length l >= String.length p
        && String.sub l 0 (String.length p) = p
      in
      let ok l =
        List.exists
          (fun w -> l = "TRACE: " ^ w || starts_with l ("TRACE: " ^ w ^ " @"))
          want
      in
      assert_bool
        (Printf.sprintf "%s: expected the single reject label in [%s], output %s"
           label (String.concat "; " want) (String.escaped output))
        (match traces with [ l ] -> ok l | _ -> false)

let assert_pluc_accept ~label program data =
  assert_pluc_accept_args ~label program [ data ]

let assert_pluc_reject ?expect ~label program data =
  assert_pluc_reject_args ?expect ~label program [ data ]

(** A program under test in both shapes: the deployable [-O3] artifact
    ([plain]) and the labelled [-O1] build ([dbg]) whose rejects name the
    check that fired. Every check runs on both. *)
type progs = { plain : string; dbg : string }

let progs ?params_sidecar ?check_policy ?path src =
  {
    plain = compile_text ?params_sidecar ?check_policy ?path O.O3 src;
    dbg =
      compile_text ?params_sidecar ?check_policy ?path ~debug_labels:true O.O1
        src;
  }

let check_accept_args ~label p datas =
  assert_pluc_accept_args ~label:(label ^ " [O3]") p.plain datas;
  assert_pluc_accept_args ~label:(label ^ " [O1,labels]") p.dbg datas

let check_reject_args ?expect ~label p datas =
  assert_pluc_reject_args ~label:(label ^ " [O3]") p.plain datas;
  assert_pluc_reject_args ?expect ~label:(label ^ " [O1,labels]") p.dbg datas

let check_accept ~label p ctx = check_accept_args ~label p [ ctx ]
let check_reject ?expect ~label p ctx = check_reject_args ?expect ~label p [ ctx ]

(* ------------------------------------------------------------------ *)
(* Shared helpers for the purpose / family batteries.                  *)
(* ------------------------------------------------------------------ *)

module SC = Cabol_kernel.Script_context

let key28 c = Bytes.make 28 c
let sha256 b = Bytes.of_string (Digestif.SHA256.(to_raw_string (digest_string (Bytes.to_string b))))

let range_all = interval (bound neginf true) (bound posinf true)

(** Lower bound [lo] closed, upper unbounded: the range starts at [lo]. *)
let range_from lo = interval (bound (finite lo) true) (bound posinf true)

(** Upper bound [hi] closed, lower unbounded: the range ends at [hi]. *)
let range_until hi = interval (bound neginf true) (bound (finite hi) true)

(** A ScriptInfo of purpose [p] with [arity] payload fields (the Wave 1
    shapes): Spending carries (out-ref, Just datum). *)
let script_info ?(datum = uI 0) p arity =
  uC (SC.script_info_tag p)
    (List.init arity (fun i ->
         if p = SC.Spending && i = 0 then spent_ref
         else if p = SC.Spending && i = 1 then just datum
         else uI i))

let purpose_arity = function
  | SC.Minting -> 1
  | SC.Spending -> 2
  | SC.Rewarding -> 1
  | SC.Certifying -> 2
  | SC.Voting -> 1
  | SC.Proposing -> 2

(** The ScriptInfo of the purpose "after" [p], used as the wrong purpose. *)
let other_purpose p =
  let all = [ SC.Minting; SC.Spending; SC.Rewarding; SC.Certifying; SC.Voting; SC.Proposing ] in
  let rec idx i = function [] -> 0 | x :: r -> if x = p then i else idx (i + 1) r in
  List.nth all ((idx 0 all + 1) mod List.length all)

(** CBOR (Plutus Data) hex of a byte string / small integer for sidecars. *)
let hex_of_bytes b =
  String.concat "" (List.map (fun c -> Printf.sprintf "%02x" (Char.code c)) (List.of_seq (Bytes.to_seq b)))

let cbor_bytes b =
  let n = Bytes.length b in
  (if n < 24 then Printf.sprintf "%02x" (0x40 + n)
   else Printf.sprintf "58%02x" n)
  ^ hex_of_bytes b

let cbor_int n =
  if n < 24 then Printf.sprintf "%02x" n
  else if n < 256 then Printf.sprintf "18%02x" n
  else Printf.sprintf "19%04x" n

let sidecar_json entries =
  "{\"params\": ["
  ^ String.concat ", "
      (List.map
         (fun (n, d) -> Printf.sprintf "{\"name\": \"%s\", \"data\": \"%s\"}" n d)
         entries)
  ^ "]}"

let req_fail = "cir: require failed"
let wrong_purpose = "cir: wrong purpose"

(* ------------------------------------------------------------------ *)
(* The installed [karda] executable.                                   *)
(* ------------------------------------------------------------------ *)

let karda_exe =
  List.find_opt Sys.file_exists
    [ "../../src/karda/karda_main.exe";
      Filename.concat project_root "_build/default/src/karda/karda_main.exe" ]

(** Run [karda args] with [env] added; returns (exit code, stdout, stderr). *)
let run_exe ?(env = []) args =
  match karda_exe with
  | None ->
      assert_failure "karda_main.exe is not built (test dependency missing)"
  | Some exe ->
      let out_path = Filename.temp_file "karda_out_" ".txt" in
      let err_path = Filename.temp_file "karda_err_" ".txt" in
      let fd p =
        Unix.openfile p [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
      in
      let ofd = fd out_path and efd = fd err_path in
      let environment = Array.append (Unix.environment ()) (Array.of_list env) in
      let pid =
        Unix.create_process_env exe
          (Array.of_list (exe :: args))
          environment Unix.stdin ofd efd
      in
      Unix.close ofd;
      Unix.close efd;
      let _, status = Unix.waitpid [] pid in
      let code = match status with Unix.WEXITED c -> c | _ -> 255 in
      let o = read_file out_path and e = read_file err_path in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_path; err_path ];
      (code, o, e)

(** A fresh scratch directory (removed by the OS tmp reaper). *)
let scratch_dir prefix =
  let f = Filename.temp_file prefix "" in
  Sys.remove f;
  Unix.mkdir f 0o700;
  f
