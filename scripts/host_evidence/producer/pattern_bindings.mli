type binder = { path:Wire.node_path; name:string; namespace:Wire.namespace; role:string; span:Location.t }
val collect : Wire.node_path -> Parsetree.pattern -> binder list
