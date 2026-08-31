(** Domain-local context for the installed public compile profile.

    The public API stays unchanged while the owning route passes its one
    checked program and exact artifact identity through legacy module entry
    points. Domain-local storage keeps concurrent library calls isolated. *)

type context = {
  checked : Checked.program;
  output_file : string;
  optimization : Cabol_common.Optimization_level.t;
}

let key : context option Domain.DLS.key = Domain.DLS.new_key (fun () -> None)

let current () = Domain.DLS.get key

let with_compile ~checked ~output_file ~optimization f =
  let previous = current () in
  Domain.DLS.set key (Some { checked; output_file; optimization });
  Fun.protect ~finally:(fun () -> Domain.DLS.set key previous) f
