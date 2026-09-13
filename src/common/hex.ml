(** Canonical hexadecimal decoding shared by the backend and the language
    family frontends (M56: eight divergent option-style copies).

    Contract: [decode s] is [Some bytes] iff [s] is a nonempty, even-length
    hex string (either case) with valid digits. Empty input is rejected —
    an empty "hash" is never a valid identity literal — as is any
    odd-length or non-hex input. The kernel's CBOR decoder keeps its own
    positioned-failure variant because it reports byte offsets in
    diagnostics; that is a different contract, not a copy. *)

let of_char = function
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0')
  | 'a' .. 'f' as c -> Some (Char.code c - Char.code 'a' + 10)
  | 'A' .. 'F' as c -> Some (Char.code c - Char.code 'A' + 10)
  | _ -> None

let decode (value : string) : bytes option =
  let n = String.length value in
  if n = 0 || n mod 2 <> 0 then None
  else
    let out = Bytes.create (n / 2) in
    let rec loop i =
      if i = n then Some out
      else
        match (of_char value.[i], of_char value.[i + 1]) with
        | Some hi, Some lo ->
            Bytes.set out (i / 2) (Char.chr ((hi lsl 4) lor lo));
            loop (i + 2)
        | _ -> None
    in
    loop 0
