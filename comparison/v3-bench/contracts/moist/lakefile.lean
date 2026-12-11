import Lake
open Lake DSL

package v3benchmoist where

require moist from "./vendor/moist"

@[default_target]
lean_lib Contracts

lean_exe gen_uplc where
  root := `GenUplc
