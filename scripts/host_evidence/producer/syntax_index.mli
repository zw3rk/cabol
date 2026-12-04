type result = { nodes:Wire.syntax_node list; occurrences:Wire.pattern_occurrence list; declarations:Wire.declaration list; applications:Wire.application list; obligations:Wire.obligation list }
val index : source:Wire.source_ref -> Parsetree.structure option -> Parsetree.signature option -> result
