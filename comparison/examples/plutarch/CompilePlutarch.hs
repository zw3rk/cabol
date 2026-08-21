{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}

module Main where

import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2
import Plutarch.Evaluate (evalScript)
import PlutusLedgerApi.V2 (serialiseUPLC)
import Data.ByteString qualified as BS
import Data.ByteString.Base16 qualified as Base16
import Data.Text qualified as T
import Data.Text.IO qualified as TIO
import System.FilePath ((</>))
import Control.Monad (forM_)

-- Simple validators
alwaysSucceeds :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
alwaysSucceeds = plam $ \_ _ _ -> pconstant ()

alwaysFails :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
alwaysFails = plam $ \_ _ _ -> perror

checkDatum :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
checkDatum = plam $ \datum _ _ ->
  pif (datum #== pdata (PInteger 42))
      (pconstant ())
      perror

-- Compile and save a validator
saveValidator :: String -> ClosedTerm PValidator -> IO ()
saveValidator name validator = do
  case evalScript (compile validator) of
    Left err -> putStrLn $ "✗ Failed to compile " ++ name ++ ": " ++ T.unpack err
    Right script -> do
      let uplcBytes = serialiseUPLC script
          hexString = Base16.encode uplcBytes
          outputPath = "../../output/uplc/plutarch/" ++ name ++ ".uplc"
      BS.writeFile outputPath hexString
      putStrLn $ "✓ Saved " ++ name ++ ".uplc (" ++ show (BS.length uplcBytes) ++ " bytes)"

-- Convert simple validators to PValidator type
mkValidator :: Term s (PData :--> PData :--> PScriptContext :--> PUnit) -> Term s PValidator
mkValidator logic = phoistAcyclic $ plam $ \datum redeemer ctx ->
  logic # datum # redeemer # ctx

main :: IO ()
main = do
  putStrLn "Compiling Plutarch validators..."
  
  -- Compile validators
  saveValidator "AlwaysSucceeds" (mkValidator alwaysSucceeds)
  saveValidator "AlwaysFails" (mkValidator alwaysFails)
  saveValidator "CheckDatum42" (mkValidator checkDatum)
  
  putStrLn "✓ Compilation complete!"
