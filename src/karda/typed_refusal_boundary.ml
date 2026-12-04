(** Private Domain.DLS boundary between public [Invalid_argument] and structured
    {!Typed.Refuse}.

    Default mode is {!Public}: {!rethrow} raises [Invalid_argument] carrying
    {!Typed.string_of_error}. {!with_structured} temporarily switches to
    {!Structured} so {!rethrow} re-raises {!Typed.Refuse}; nested calls restore
    the prior mode via {!Fun.protect}. Not part of the installed API. *)

type mode = Public | Structured

let key : mode Domain.DLS.key =
  Domain.DLS.new_key (fun () -> Public)

let rethrow (error : Typed.error) =
  match Domain.DLS.get key with
  | Structured -> raise (Typed.Refuse error)
  | Public -> raise (Invalid_argument (Typed.string_of_error error))

let with_structured (f : unit -> 'a) : 'a =
  let previous = Domain.DLS.get key in
  Domain.DLS.set key Structured;
  Fun.protect
    ~finally:(fun () -> Domain.DLS.set key previous)
    f
