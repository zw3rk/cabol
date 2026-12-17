type 'a tree = Node of 'a * 'a tree Seq.t

let pure x = Node (x, Seq.empty)

let root (Node (x, _)) = x

let children (Node (_, cs)) = cs

let rec map f (Node (x, cs)) = Node (f x, Seq.map (map f) cs)

let rec bind (Node (x, cs)) f =
  let Node (y, ys) = f x in
  Node (y, Seq.append (Seq.map (fun t -> bind t f) cs) ys)

let rec pair (Node (a, acs)) (Node (b, bcs)) =
  Node
    ( (a, b),
      Seq.append
        (Seq.map (fun t -> pair t (Node (b, bcs))) acs)
        (Seq.map (fun t -> pair (Node (a, acs)) t) bcs) )

let rec filter p (Node (x, cs)) =
  Node
    ( x,
      Seq.filter_map
        (fun t ->
          let Node (v, _) = t in
          if p v then Some (filter p t) else None)
        cs )
