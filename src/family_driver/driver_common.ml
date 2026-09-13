(* M20: infrastructure shared by the sealed D1/D2/D3 family-driver cores.
   The cores are textually inlined into the driver_d1/d2/d3 facade modules by
   the dune preprocessor actions (see src/family_driver/dune), and the same
   sources are copied verbatim into test/family_driver as *_core_testable
   modules.  Every helper here is a behavior-preserving extraction of the
   copies that previously lived (and had started to drift) in each core:
   - D1's protection surface converts only the two expected OS error classes
     and lets unexpected exceptions propagate;
   - D2/D3 additionally convert every unexpected exception (protect_all) so
     nothing leaks across their process boundaries.

   The module is consumed by three different cores, so which helpers are used
   varies per inlining site; the unused-value warning is scoped off for the
   module body only. *)

[@@@warning "-32"]

module type ERROR_RECORD = sig
  type error

  val make : string -> string -> string -> error
  (** [make code location detail] builds the record. *)

  val location : error -> string
  val detail : error -> string
end

module Make_error_kit (E : ERROR_RECORD) = struct
  let message value =
    if String.equal (E.location value) "" then E.detail value
    else E.location value ^ ": " ^ E.detail value

  let protect code location action =
    try Ok (action ()) with
    | Unix.Unix_error (kind, call, path) ->
        Error (E.make code location
                 (Printf.sprintf "%s(%s): %s" call path (Unix.error_message kind)))
    | Sys_error message -> Error (E.make code location message)

  let protect_all code location action =
    try Ok (action ()) with
    | Unix.Unix_error (kind, call, path) ->
        Error (E.make code location
                 (Printf.sprintf "%s(%s): %s" call path (Unix.error_message kind)))
    | Sys_error message -> Error (E.make code location message)
    | exn -> Error (E.make code location (Printexc.to_string exn))

  let let_star value next =
    match value with Ok value -> next value | Error _ as value -> value
end

let open_directory_nofollow path =
  Cabol_common.Secure_os.(or_raise (open_directory_nofollow path))

let entry_matches_descriptor parent leaf descriptor =
  Cabol_common.Secure_os.(or_raise
      (entry_matches_descriptor parent leaf descriptor))

let unlinkat directory leaf directory_flag =
  Cabol_common.Secure_os.(or_raise
      (unlinkat directory leaf ~directory:directory_flag))

let close_noerr descriptor =
  try Unix.close descriptor with Unix.Unix_error _ -> ()
