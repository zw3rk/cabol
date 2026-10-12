(** EP-ADABASIC M3: the shipped AdaBasic library, embedded in the binary.

    Each entry is a verbatim copy of its [src/adabasic/lib/*.abas] file
    (hand-synced; the M2 suite guards the shape — any meaningful drift
    breaks the fixture's verdicts, and comment-only drift is invisible
    by construction). USES resolution tries the embedded library after
    the sibling file and before the mined Family_datums set. *)

let libraries =
  [
    ( "VestingDatumV1",
      {|MODULE VestingDatumV1
TYPE VestingDatum AS RECORD
  beneficiary AS PaymentKeyHash
  deadline AS PosixTime
END TYPE
END MODULE
|} );
  ]

let key = String.lowercase_ascii

let find name =
  match
    List.find_opt
      (fun (lib, _) -> String.equal (key lib) (key name))
      libraries
  with
  | Some (_, content) -> Some content
  | None -> None
