(** Base64 VLQ encoding for source maps *)

(* Base64 alphabet for VLQ encoding *)
let base64_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

(* VLQ constants *)
let vlq_base_shift = 5
let vlq_base = 1 lsl vlq_base_shift  (* 32 *)
let vlq_base_mask = vlq_base - 1      (* 0b11111 = 31 *)
let vlq_continuation_bit = vlq_base   (* 0b100000 = 32 *)

(** Convert a number to VLQ encoding *)
let encode_vlq num =
  (* Convert to unsigned representation with sign bit *)
  let value = 
    if num < 0 then 
      ((-num) lsl 1) lor 1  (* Negative: shift left and set sign bit *)
    else 
      num lsl 1              (* Positive: just shift left *)
  in
  
  let buf = Buffer.create 6 in
  let rec encode_digits value =
    let digit = value land vlq_base_mask in
    let value = value lsr vlq_base_shift in
    if value > 0 then begin
      (* More digits to come, set continuation bit *)
      Buffer.add_char buf base64_chars.[digit lor vlq_continuation_bit];
      encode_digits value
    end else begin
      (* Last digit *)
      Buffer.add_char buf base64_chars.[digit]
    end
  in
  encode_digits value;
  Buffer.contents buf

(** Encode a list of integers to VLQ *)
let encode_vlq_list nums =
  String.concat "" (List.map encode_vlq nums)

(** Encode a single segment *)
let encode_segment = encode_vlq_list

(** Encode a line (multiple segments) *)
let encode_line segments =
  String.concat "," (List.map encode_segment segments)

(** Encode full mappings (multiple lines) *)
let encode_mappings lines =
  String.concat ";" (List.map encode_line lines)