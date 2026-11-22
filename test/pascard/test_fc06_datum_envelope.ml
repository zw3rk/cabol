(* FC06 decode-reuse fix round 2: one datum envelope for both arms.

   The htlc port runs the Maybe/datum envelope exactly once, in the
   review's order (purpose gate -> envelope -> TxInfo decode -> dispatch),
   and both arms project their fields from the shared bindings. Two
   properties are pinned here through the public compile route:

   - F2: a malformed datum combined with a malformed TxInfo must reject
     with the datum envelope's explicit error term ([check]), never with a
     builtin fault ([evaluator]). The envelope runs before any TxInfo
     decode, so "datum tag 99 + TxInfo I 0" is an explicit rejection. A
     reordered decoder would fault on the TxInfo integer first.
   - F1 (restored, retirement disarmed lane 88 r10):
     the shared envelope keeps exactly one explicit [Maybe tag ==
     Nothing] (integer 1) comparison on the shared Maybe wrapper, in
     the prefix before dispatch, covering both arms (both project
     datum fields), with no second envelope walk on any path. The
     frozen verbatim older source below compiles on the admitted
     older route, so the UPLC token pin runs on it.

   Every verdict is pluc executing compiled UPLC bytes (the guard-flags
   pattern: pluc on PATH, bounded, temp files removed).

   Lane-88 item-4 rewrite note: the port file is now the LOCKED port, so
   the two properties split by subject. F2 (behavioral: the dual-invalid
   input rejects by explicit check) runs on the enrolled port through
   PASCARD_FC06_DECODE_PORT — the verdict is route-agnostic. F1 (the
   older fragment's shared-prefix token pin: exactly one Nothing test
   on the shared tag before dispatch, no second envelope walk) keeps
   pinning the frozen verbatim older source below: the older route
   still compiles it, and the pin stays valid until the older routes
   retire (lane-88 item 5) — that retirement has now happened. The
   locked port's envelope behavior is covered by the sha256of suite's
   missing-datum rows on the locked route. F1 runs on the frozen older
   source through the admitted older route. *)

open OUnit2

let project_root =
  let rec search dir =
    let dune_project = Filename.concat dir "dune-project" in
    let git = Filename.concat dir ".git" in
    if Sys.file_exists dune_project && Sys.file_exists git then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then
        failwith
          "pascard test: could not find source root (dune-project + .git)"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let port_source () =
  let path =
    match Sys.getenv_opt "PASCARD_FC06_DECODE_PORT" with
    | Some path -> path
    | None ->
        Filename.concat project_root
          "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard"
  in
  if not (Sys.file_exists path) then
    assert_failure
      ("FC06 port.pascard absent at " ^ path
     ^ " — the dune stanza injects this dependency (L32)");
  In_channel.with_open_text path In_channel.input_all

let port_uplc label =
  let outcome = Cabol_pascard.Pascard.compile_source (port_source ()) in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              outcome.Cabol_backend.Compile.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (label ^ ": FC06 port failed to compile: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               outcome.Cabol_backend.Compile.diagnostics))

(* Verbatim pre-rewrite FC06 port (older route): the frozen F1 subject.
   Must stay byte-identical to the pre-rewrite port file; the F1 token
   pin below is retired with the older route (FAM-1), which no longer
   compiles this source. *)
let older_port_source =
  {|(** Family FC06 HTLC: one artifact, Constr Claim(preimage)/Refund redeemer
    dispatch, operands from Spending Just-datum
    [Constr 0 [seller, buyer, hashlock, deadline]]. Refund requires
    validity lower strictly after the datum deadline. *)

program FamilyHashlockPort;
params Context
type HashlockDatum record
  seller: PaymentKeyHash;
  buyer: PaymentKeyHash;
  hashlock: PaymentKeyHash;
  deadline: Integer;
end;
type HashlockAction = (Claim, Refund);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Redeemer.Sha256(Datum.hashlock);
    require Context.Tx.SignedBy(Datum.buyer);
    accept
  end;
  Refund: begin
    require Context.Validity.StartsAfter(Datum.deadline);
    require Context.Tx.SignedBy(Datum.seller);
    accept
  end
  end
end.
|}

(* Reviewer probe "datum_bad_tag_and_txinfo_integer": datum Constr 99 with
   the claim fields, TxInfo replaced by (I 0). Rendered by
   scripts/cost/contexts.py render_arg on the htlc_family_claim and
   htlc_family_refund seeds; byte-identical to the saved probe .arg. *)
let arg_claim_dual =
  "(con data (Constr 0 [I 0, Constr 0 [B #6333322d72362d707265696d616765], \
   Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 99 \
   [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, \
   B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, \
   B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, \
   I 1000]]]]))"

let arg_refund_dual =
  "(con data (Constr 0 [I 0, Constr 1 [], Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 99 \
   [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, \
   B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, \
   B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, \
   I 1000]]]]))"

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for fc06 envelope regressions"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "fc06-envelope-pluc" ".stdout" in
  let err_path = Filename.temp_file "fc06-envelope-pluc" ".stderr" in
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
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg";
           arg |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file out_path, read_file err_path))

type verdict = Accept | Reject of string

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains blob "Encountered error term" then Reject "check"
  else if contains blob "Type mismatch:" || contains blob "Evaluation error:"
  then Reject "evaluator"
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "fc06-envelope-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject k -> "reject/" ^ k in
  assert_equal ~msg:label ~printer:show expected actual

(* F2: the envelope rejects before any TxInfo decode. With the decoder
   moved across the envelope this case faulted in unConstrData
   ([evaluator]); restored order rejects with the explicit datum error. *)
let test_dual_invalid_explicit _ =
  let uplc = port_uplc "f2/order" in
  assert_verdict "f2/claim/datum-99+txinfo-int" (Reject "check")
    (evaluate "f2/claim/datum-99+txinfo-int" uplc arg_claim_dual);
  assert_verdict "f2/refund/datum-99+txinfo-int" (Reject "check")
    (evaluate "f2/refund/datum-99+txinfo-int" uplc arg_refund_dual)

(* F1 (restored: retirement disarmed, lane 88 r10): exactly one
   integer-1 comparison on the shared Maybe wrapper tag — the checked
   envelope's [maybe_tag] binder — in the shared prefix before the
   redeemer dispatch, covering both projecting arms. Runs on the frozen
   verbatim older source through the admitted older route. *)
(* Backend binder names encode the scope, site and role of every check
   (see Residual_sc_fragment.binder_name): each byte becomes x%02x, so a
   site name maps to one stable token regardless of the numeric suffix
   dune assigns per compile. *)
let encode_token text =
  let buf = Buffer.create (String.length text * 3) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "x%02x" (Char.code c)))
    text;
  Buffer.contents buf

(* Every [(builtin equalsInteger) VAR (con integer N)] with a bare-variable
   operand, as (offset, variable) pairs: the tag comparisons in the emitted
   program. Refund's per-walker predicates and the purpose gate compare
   fstPair applications, never bare variables, so the filter admits only
   checks on already-bound tag variables. *)
let bare_var_equals uplc int =
  let head = "[(builtin equalsInteger) " in
  let tail = Printf.sprintf " (con integer %d)]" int in
  let n = String.length uplc
  and h = String.length head
  and t = String.length tail in
  let is_var_char = function
    | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' -> true
    | _ -> false
  in
  let rec go i acc =
    if i + h > n then List.rev acc
    else if String.sub uplc i h = head then
      let j = ref (i + h) in
      while !j < n && is_var_char uplc.[!j] do
        incr j
      done;
      let var = String.sub uplc (i + h) (!j - i - h) in
      let acc =
        if var <> "" && !j + t <= n && String.sub uplc !j t = tail then
          (i, var) :: acc
        else acc
      in
      go !j acc
    else go (i + 1) acc
  in
  go 0 []

(* F1: exactly one integer-1 comparison on the shared Maybe wrapper tag —
   the checked envelope's [maybe_tag] binder — in the shared prefix before
   the redeemer dispatch, covering both projecting arms. Every Just check
   compares against integer 0, so the integer-1 filter admits only Nothing
   predicates; the dispatch's own tag tests compare redeemer tag binders,
   never the shared Maybe tag. *)
let test_shared_nothing_prefix _ =
  let outcome = Cabol_pascard.Pascard.compile_source older_port_source in
  let uplc =
    match outcome.Cabol_backend.Compile.artifacts with
    | Some arts
      when not
             (Cabol_backend.Diagnostic.has_error
                outcome.Cabol_backend.Compile.diagnostics) ->
        arts.Cabol_backend.Backend_artifacts.uplc_text
    | _ ->
        assert_failure
          ("f1/older: older source failed to compile: "
          ^ String.concat "\n"
              (List.map Cabol_backend.Diagnostic.to_string
                 outcome.Cabol_backend.Compile.diagnostics))
  in
  let shared_tag =
    "_" ^ encode_token "fc06.datum.constr" ^ "_"
    ^ encode_token "datum_scope_maybe_tag"
    ^ "_0_"
  in
  let on_shared =
    List.filter
      (fun (_, var) -> contains var shared_tag)
      (bare_var_equals uplc 1)
  in
  let check_offset =
    match on_shared with
    | [ (offset, _) ] -> offset
    | found ->
        assert_failure
          (Printf.sprintf
             "f1/envelope keeps one Nothing test on the shared tag: found %d"
             (List.length found))
  in
  let dispatch_tag = encode_token "redeemer_constr_tag" in
  let dispatch_zero =
    List.filter
      (fun (_, var) -> contains var dispatch_tag)
      (bare_var_equals uplc 0)
  in
  let dispatch_offset =
    match dispatch_zero with
    | [ (offset, _) ] -> offset
    | found ->
        assert_failure
          (Printf.sprintf "f1/order/single claim dispatch: found %d"
             (List.length found))
  in
  assert_bool "f1/envelope/nothing test sits before the redeemer dispatch"
    (check_offset < dispatch_offset);
  assert_bool "f2/order/single envelope guard recorded"
    (contains uplc (encode_token "fc06.datum.constr"));
  assert_bool "f2/order/no second envelope walk"
    (not (contains uplc (encode_token "fc06.datum.reuse")))

let suite =
  "fc06 datum envelope"
  >::: [ "dual-invalid rejects by explicit check" >:: test_dual_invalid_explicit;
         "shared prefix keeps one Nothing test" >:: test_shared_nothing_prefix
       ]

let () = run_test_tt_main suite
