open Rose_tree
let bytes_of_int_list xs =
  Bytes.init (List.length xs) (fun i -> Char.chr (List.nth xs i))


let concat_mapi f xs = List.concat (List.mapi f xs)

type rng = int64 ref

let rng_of_seed seed = ref seed

let next_int64 (r : rng) =
  let z = ref (Int64.add !r 0x9E3779B97F4A7C15L) in
  r := !z;
  z := Int64.mul (Int64.logxor !z (Int64.shift_right_logical !z 30)) 0xBF58476D1CE4E5B9L;
  z := Int64.mul (Int64.logxor !z (Int64.shift_right_logical !z 27)) 0x94D049BB133111EBL;
  Int64.logxor !z (Int64.shift_right_logical !z 31)

let next_int_in_range r ~lo ~hi =
  if lo > hi then invalid_arg "Gen.next_int_in_range: lo > hi";
  let span = Int64.of_int (hi - lo) in
  let span = if Int64.compare span Int64.zero < 0 then Int64.max_int else span in
  let m = Int64.succ span in
  (* m may be 2^63 when the range spans all host ints; unsigned rem handles it. *)
  let v = Int64.unsigned_rem (next_int64 r) m in
  lo + Int64.to_int v

type 'a t = rng -> 'a tree

let draw r g = g r

let run seed g = g (rng_of_seed seed)

let return x _r = pure x

let map f g r = Rose_tree.map f (g r)

let bind g f r = Rose_tree.bind (g r) (fun a -> f a r)

let pair ga gb =
  bind ga (fun a -> map (fun b -> (a, b)) gb)

let rec filter_tree p (Node (x, cs) as t) =
  if p x then Node (x, Seq.filter_map (fun c -> let Node (v, _) = c in if p v then Some (filter_tree p c) else None) cs)
  else t

let filter ?(max_retries = 100) p g r =
  let rec loop n =
    let t = g r in
    if p (root t) then filter_tree p t
    else if n <= 0 then failwith "Gen.filter: predicate unsatisfiable within max_retries"
    else loop (n - 1)
  in
  loop max_retries

(* --- integers: binary search toward lo (and 0 when straddled) --- *)

let dedup xs = List.filteri (fun i x -> not (List.mem x (List.take i xs))) xs

let rec int_tree ~lo n =
  let cands =
    lo :: (if lo < 0 && 0 < n then [ 0 ] else [])
    @ [ lo + ((n - lo) / 2); n - 1 ]
    |> List.filter (fun c -> lo <= c && c < n)
    |> dedup
  in
  Node (n, Seq.map (int_tree ~lo) (List.to_seq cands))

let int_range ~lo ~hi r =
  if lo > hi then invalid_arg "Gen.int_range: lo > hi";
  let n = next_int_in_range r ~lo ~hi in
  int_tree ~lo n

let bool r =
  let b = Int64.logand (next_int64 r) 1L = 1L in
  Node (b, if b then Seq.return (pure false) else Seq.empty)

(* --- byte strings --- *)

let bytes_tree_of_values vals =
  (* Each candidate keeps the full shrink structure of its own byte
     vector, computed lazily by recursion on the candidate vector.
     The all-zero vector (when not already the root) is the first
     candidate, so greedy shrinking reaches it in one step; without
     it, zeroing bytes one at a time still converges in [n] steps
     for an [n]-byte value. Candidates are deduplicated: for
     [v = 1], zeroing and halving both give [0], and for [n = 1]
     the all-zero candidate coincides with the per-byte one. *)
  let rec tree_of vs =
    (* Deduplication is O(n): per-byte candidates at distinct
       positions, or zero vs half at one position with [v > 1],
       always differ. The only collisions are halving [v = 1]
       (gives 0, handled by omitting the half candidate) and the
       all-zero candidate coinciding with zeroing the sole non-zero
       byte (handled by omitting that per-byte candidate). *)
    let nonzero_idx =
      List.fold_left
        (fun acc (i, v) -> if v <> 0 then i :: acc else acc)
        []
        (List.mapi (fun i v -> (i, v)) vs)
      |> List.rev
    in
    let sole_nonzero = match nonzero_idx with [ i ] -> Some i | _ -> None in
    let zero_cand =
      if nonzero_idx = [] then [] else [ List.map (fun _ -> 0) vs ]
    in
    let per_byte =
      concat_mapi
        (fun i v ->
          if v = 0 then []
          else
            let zero_i =
              if sole_nonzero = Some i then []
              else [ List.mapi (fun j w -> if j = i then 0 else w) vs ]
            in
            let half_i =
              if v = 1 then []
              else [ List.mapi (fun j w -> if j = i then v / 2 else w) vs ]
            in
            zero_i @ half_i)
        vs
    in
    let cs = zero_cand @ per_byte in
    Node (bytes_of_int_list vs, Seq.map tree_of (List.to_seq cs))
  in
  tree_of vals

let bytes_fixed n r =
  if n < 0 then invalid_arg "Gen.bytes_fixed: negative length";
  let vals = List.init n (fun _ -> Int64.to_int (Int64.logand (next_int64 r) 0xFFL)) in
  bytes_tree_of_values vals

let rec bytes_range_tree ~lo vals =
  let n = List.length vals in
  let shorter =
    if n <= lo then []
    else
      let half = List.take (max lo (n / 2)) vals in
      let minus1 = List.take (n - 1) vals in
      List.filter (fun vs -> List.length vs < n) (dedup [ half; minus1 ])
  in
  let same_len_children =
    (* shrink byte values within the current length *)
    let Node (_, cs) = bytes_tree_of_values vals in cs
  in
  Node
    ( bytes_of_int_list vals,
      (* Lazy: [Seq.map] does not build shorter-length subtrees
         until the runner actually walks into them, keeping rose
         tree construction O(1) (plus the current node's own
         candidate list). *)
      Seq.append
        (Seq.map (bytes_range_tree ~lo) (List.to_seq shorter))
        same_len_children )

let bytes_range ~lo ~hi r =
  if lo > hi || lo < 0 then invalid_arg "Gen.bytes_range: bad bounds";
  let n = next_int_in_range r ~lo ~hi in
  let vals = List.init n (fun _ -> Int64.to_int (Int64.logand (next_int64 r) 0xFFL)) in
  bytes_range_tree ~lo vals

(* --- lists: drop halves/elements first, then shrink elements --- *)

let rec list_tree_of_trees elem_trees =
  let root_vals = List.map root elem_trees in
  let n = List.length elem_trees in
  let removals =
    if n = 0 then []
    else
      let half = List.take (n / 2) elem_trees in
      let minus1 = List.take (n - 1) elem_trees in
      let each =
        List.filteri (fun i _ -> i <> n - 1 || n > 1) (List.init n (fun i -> i))
        |> List.map (fun i -> List.filteri (fun j _ -> j <> i) elem_trees)
      in
      (* dedup by root value to avoid repeated identical candidates *)
      let seen = ref [ root_vals ] in
      List.filter (fun ts ->
        let v = List.map root ts in
        if List.mem v !seen then false else (seen := v :: !seen; true))
        (half :: minus1 :: each)
  in
  (* Children stay lazy: [Seq.map]/[Seq.concat] do not force
     grandchildren until the runner walks them. *)
  let elem_children =
    Seq.concat
      (Seq.map
         (fun (i, t) ->
           Seq.map
             (fun c ->
               list_tree_of_trees
                 (List.mapi (fun j t' -> if j = i then c else t') elem_trees))
             (children t))
         (List.to_seq (List.mapi (fun i t -> (i, t)) elem_trees)))
  in
  Node
    ( root_vals,
      Seq.append
        (Seq.map list_tree_of_trees (List.to_seq removals))
        elem_children )

let list ~lo ~hi elem_gen r =
  if lo > hi || lo < 0 then invalid_arg "Gen.list: bad bounds";
  let n = next_int_in_range r ~lo ~hi in
  let trees = List.init n (fun _ -> elem_gen r) in
  list_tree_of_trees trees

(* --- choice --- *)

let one_of gens r =
  match gens with
  | [] -> invalid_arg "Gen.one_of: empty"
  | [ g ] -> g r
  | _ ->
      let idx = next_int_in_range r ~lo:0 ~hi:(List.length gens - 1) in
      let chosen = List.nth gens idx in
      let others =
        List.filteri (fun i _ -> i <> idx) gens |> List.map (fun g -> g r)
      in
      let Node (v, cs) = chosen r in
      Node (v, Seq.append (List.to_seq others) cs)
