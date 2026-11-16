(* FC05 decode-reuse fix: one checked datum envelope for both arms.

   The vault port runs the Maybe/datum envelope exactly once, in the
   review's order (purpose gate -> envelope -> TxInfo decode -> dispatch),
   and both arms project their fields from the shared bindings. Two
   properties are pinned here through the public compile route:

   - F2: a malformed datum combined with a malformed TxInfo must reject
     with the datum envelope's explicit error term ([check]), never with a
     builtin fault ([evaluator]). The envelope runs before any TxInfo
     decode, so "datum tag 99 + TxInfo I 0" is an explicit rejection. A
     reordered decoder would fault on the TxInfo integer first.
   - F1: the shared envelope keeps exactly one explicit [Maybe tag ==
     Nothing] (integer 1) comparison on the shared Maybe wrapper tag, next
     to its Just test, in the prefix before dispatch, covering both arms
     (Claim projects beneficiary/deadline/minimum, Cancel projects
     custodian). The legacy outer guard is gone: its [datum_shape_*]
     binders are absent and the checked [datum_scope_*] envelope binds the
     Maybe pair once. No second envelope walk runs on any path.

   Every verdict is pluc executing compiled UPLC bytes (the guard-flags
   pattern: pluc on PATH, bounded, temp files removed). *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface
module OL = Cabol_common.Optimization_level

let read_file path = In_channel.with_open_text path In_channel.input_all

let port_path rel =
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else
    let from_exe =
      Filename.concat
        (Filename.dirname Sys.argv.(0))
        (Filename.concat "../../../../" rel)
    in
    if Sys.file_exists from_exe then from_exe else rel

let port_source () =
  read_file
    (port_path "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda")

let port_artifacts ?level label =
  let outcome =
    match level with
    | None ->
        M.compile_located ~path:"karda-fc05-datum-envelope-test.karda"
          (port_source ())
    | Some requested_optimization ->
        M.compile_located_with ~requested_optimization
          ~path:"karda-fc05-datum-envelope-test.karda" (port_source ())
  in
  match outcome.Compile.artifacts with
  | Some arts
    when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ ": FC05 port failed to compile: "
        ^ String.concat "\n"
            (List.map Diagnostic.to_string outcome.Compile.diagnostics))

let port_uplc label = (port_artifacts label).Backend_artifacts.uplc_text

(* Substring occurrences of the decode builtin names in the pretty UPLC: the
   static decode sites on the checked path. Binder names are hex-encoded, so
   only builtin applications (and O3 float-out wrappers) contribute. *)
let count_sub hay needle =
  let n = String.length needle in
  let rec go i acc =
    if i + n > String.length hay then acc
    else if String.sub hay i n = needle then go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

let decode_counts uplc =
  ( count_sub uplc "unConstrData",
    count_sub uplc "unListData",
    count_sub uplc "headList" )

(* Reviewer probe "dual_datum_tag_txinfo_integer": datum Constr 99 with the
   vault fields, TxInfo replaced by (I 0). Rendered by
   scripts/cost/contexts.py render_arg on the vault_family_claim and
   vault_family_cancel seeds. *)
let arg_claim_dual =
  "(con data (Constr 0 [I 0, Constr 0 [], Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 99 \
   [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, \
   B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, \
   I 1000, I 40]]]]))"

let arg_cancel_dual =
  "(con data (Constr 0 [I 0, Constr 1 [], Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 99 \
   [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, \
   B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, \
   I 1000, I 40]]]]))"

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

let read_tmp path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for fc05 envelope regressions"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "fc05-envelope-pluc" ".stdout" in
  let err_path = Filename.temp_file "fc05-envelope-pluc" ".stderr" in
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
      (code, read_tmp out_path, read_tmp err_path))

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
  let uplc_path = Filename.temp_file "fc05-envelope-uplc" ".uplc" in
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
  assert_verdict "f2/cancel/datum-99+txinfo-int" (Reject "check")
    (evaluate "f2/cancel/datum-99+txinfo-int" uplc arg_cancel_dual)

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
   program. Per-field and purpose-gate predicates compare fstPair
   applications, never bare variables, so the filter admits only checks on
   already-bound tag variables. *)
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
   the checked envelope's [maybe_tag] binder — next to its Just test, in
   the shared prefix before the redeemer dispatch, covering both
   projecting arms. Every Just check compares against integer 0, so the
   integer-1 filter admits only Nothing predicates; the dispatch's own tag
   tests compare redeemer tag binders, never the shared Maybe tag. *)
let test_shared_nothing_prefix _ =
  (* lane 33 beta2 (2026-10-26): single-use redex inlined at O3; intent asserted by position/count; positions and decode counts verified unchanged against CABOL_DEBUG_UPLC_DISABLE=beta2. *)
  let uplc_default = port_uplc "f1/predicate" in
  List.iter
    (fun level ->
      let uplc =
        (port_artifacts ~level "f1/predicate").Backend_artifacts.uplc_text
      in
      (match level with
      | OL.O3 ->
          assert_equal
            ~msg:"f1/route/explicit O3 reproduces the default route" uplc_default
            uplc
      | OL.O0 | OL.O1 | OL.O2 -> ());
      let shared_tag =
        "_" ^ encode_token "datum-constr" ^ "_"
        ^ encode_token "datum_scope_maybe_tag"
        ^ "_0_"
      in
      let on_shared expected label =
        let found =
          List.filter
            (fun (_, var) -> contains var shared_tag)
            (bare_var_equals uplc expected)
        in
        match found with
        | [ (offset, var) ] -> (offset, var)
        | _ ->
            assert_failure
              (Printf.sprintf
                 "f1/envelope keeps one %s test on the shared tag: found %d"
                 label (List.length found))
      in
      let nothing_offset, nothing_var = on_shared 1 "Nothing" in
      let _, just_var = on_shared 0 "Just" in
      assert_equal ~msg:"f1/envelope/Nothing shares the Just wrapper variable"
        ~printer:(fun x -> x)
        just_var nothing_var;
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
      (* The shared-prefix textual order forms at O2: at O0/O1 the unoptimized
         layout nests the dispatch outside the envelope textually (measured
         offsets), so the before-dispatch order is pinned where the prefix
         exists. The F2 verdicts below keep pinning envelope-first behavior
         on the default route. *)
      (match level with
      | OL.O2 | OL.O3 ->
          assert_bool
            "f1/envelope/nothing test sits before the redeemer dispatch"
            (nothing_offset < dispatch_offset)
      | OL.O0 | OL.O1 -> ());
      (* The Maybe pair is decoded once: the checked envelope binds the pair
         binder where it survives, and the static decode-site counts pin the
         shared envelope exactly at every level (O3 counts identical with
         beta2 on and off: unConstrData 14, unListData 3, headList 28).
         Lane 48r2 S5 (2026-11-03): the adapter index Data -> Integer
         changes the elaborated cast prelude; at O3 two unConstrData
         sites and one headList site no longer factor away
         (14/3/28 -> 16/3/29). O0-O2 counts are unchanged (16/3/27);
         the F2 verdicts below still pin the behavior.
         Lane 48r3 C1(b) (2026-11-03): dropping the redundant
         field-level kind test on nested payload fields removes one
         headList descent at O3 (16/3/29 -> 16/3/28); O0-O2 unchanged.
         The F2 verdicts below still pin the behavior.
         Lane 97 (paid-sum dedup fix, 2026-11-14): the byte-identity
         dup walk is gone, removing its headList descent at every level
         (O0-O2 16/3/27 -> 16/3/26, O3 16/3/28 -> 16/3/27).
         The F2 verdicts below still pin the behavior. *)
      (match level with
      | OL.O0 | OL.O1 | OL.O2 ->
          assert_bool "f1/envelope/checked envelope binds the Maybe pair once"
            (contains uplc (encode_token "datum_scope_maybe_pair"));
          assert_equal
            ~msg:"f1/envelope/decode sites pin the shared envelope"
            ~printer:(fun (a, b, c) -> Printf.sprintf "%d/%d/%d" a b c)
            (16, 3, 26) (decode_counts uplc)
      | OL.O3 ->
          assert_equal
            ~msg:"f1/envelope/decode sites pin the shared envelope"
            ~printer:(fun (a, b, c) -> Printf.sprintf "%d/%d/%d" a b c)
            (16, 3, 27) (decode_counts uplc));
      assert_bool "f1/envelope/no legacy outer-guard envelope"
        (not (contains uplc (encode_token "datum_shape_maybe_pair"))))
    [ OL.O0; OL.O1; OL.O2; OL.O3 ]

let suite =
  "fc05 datum envelope"
  >::: [ "dual-invalid rejects by explicit check" >:: test_dual_invalid_explicit;
         "shared prefix keeps one Nothing test" >:: test_shared_nothing_prefix
       ]

let () = run_test_tt_main suite
