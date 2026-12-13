(** Internal, default-off elapsed instrumentation for the Cardano
    compile path. Only the exact environment value
    [CABOL_PHASE_TIMINGS=1] enables a scope. No mutable global state
    is used. Disabled scopes call their body without clock or output
    work.

    Enabled scopes emit [cardano-phase <fixed-label>.start] before the
    body and [cardano-phase <fixed-label>.ok|error <seconds>] to
    stderr on completion, including exceptions (the start line marks
    a phase that never finishes). Output failures are ignored.
    Values and raw exception backtraces are preserved. Labels cannot
    carry paths, contract names, input values or digests.

    Times use [Unix.gettimeofday], a portable wall clock, not a
    monotonic or CPU clock. Clock adjustments can distort elapsed
    time; negative deltas clamp to zero. Only compare runs with
    stable clocks and comparable host load. An .ok marks a returned
    body, not semantic success. No record is guaranteed for a process
    killed (or [exit]-ed) before its scope completes. *)

type phase =
  | Parse
  | Validate
  | Transform
  | Field_analysis
  | Binding_locations
  | Cps_optimize
  | Cps_wf
  | Codegen
  | Uplc_pre_validate
  | Uplc_optimize
  | Uplc_post_validate
  | Semantic_validate
  | Print

let label = function
  | Parse -> "parse"
  | Validate -> "validate"
  | Transform -> "transform"
  | Field_analysis -> "field-analysis"
  | Binding_locations -> "binding-locations"
  | Cps_optimize -> "cps-optimize"
  | Cps_wf -> "cps-wf"
  | Codegen -> "codegen"
  | Uplc_pre_validate -> "uplc-pre-validate"
  | Uplc_optimize -> "uplc-optimize"
  | Uplc_post_validate -> "uplc-post-validate"
  | Semantic_validate -> "semantic-validate"
  | Print -> "print"

let enabled () =
  match Debug_env.getenv_opt "CABOL_PHASE_TIMINGS" with
  | Some "1" -> true
  | _ -> false

let emit line =
  try
    Printf.eprintf "%s\n%!" line
  with _ -> ()

let with_phase phase body =
  if not (enabled ()) then body ()
  else begin
    emit (Printf.sprintf "cardano-phase %s.start" (label phase));
    let t0 = (try Unix.gettimeofday () with _ -> 0.0) in
    let finish ok =
      let t1 = (try Unix.gettimeofday () with _ -> t0) in
      let dt = Float.max 0.0 (t1 -. t0) in
      emit
        (Printf.sprintf "cardano-phase %s.%s %.3f" (label phase)
           (if ok then "ok" else "error")
           dt)
    in
    match body () with
    | result ->
        finish true;
        result
    | exception exn ->
        finish false;
        raise exn
  end

let with_pass ~round name body =
  if not (enabled ()) then body ()
  else begin
    let w0 = (try Unix.gettimeofday () with _ -> 0.0) in
    let c0 = Sys.time () in
    let finish () =
      let w1 = (try Unix.gettimeofday () with _ -> w0) in
      let c1 = Sys.time () in
      emit
        (Printf.sprintf "cardano-pass %s round=%d wall=%.3f cpu=%.3f" name round
           (Float.max 0.0 (w1 -. w0))
           (Float.max 0.0 (c1 -. c0)))
    in
    match body () with
    | result ->
        finish ();
        result
    | exception exn ->
        finish ();
        raise exn
  end

let note_size ~round name nodes =
  if enabled () then
    emit (Printf.sprintf "cardano-pass-size %s round=%d nodes=%d" name round nodes)
