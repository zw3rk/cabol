(** CardaLog facade — smoke vertical path + ground fact store + RelCore
    + Surface (the W8…W11 line-oriented policy/explain surface that the W14
    [cardalog] CLI drives). *)

module Facts = Facts
module RelCore = Relcore
module Residual_sc = Residual_sc
module Surface = Surface
module Syntax = Syntax
module Checked = Checked
module Fact_catalog = Fact_catalog
module Planner = Planner
module Cardano_relations = Cardano_relations
module Reference_executor = Reference_executor
include Smoke
