{-# LANGUAGE OverloadedStrings #-}

module Main where

import Plutarch
import Plutarch.Prelude
import Plutarch.Script (serialiseScript)
import PlutusLedgerApi.V2
import qualified Data.ByteString as BS
import qualified Data.Text as T
import Codec.Serialise (serialise)
import qualified Data.ByteString.Lazy as LBS
import qualified Data.ByteString.Base16 as Base16

main :: IO ()
main = do
    -- Simple always succeeds validator
    let alwaysSucceeds :: Term s (PData :--> PData :--> PData :--> PUnit)
        alwaysSucceeds = plam $ \_ _ _ -> pconstant ()
        
    case compile def alwaysSucceeds of
        Left err -> putStrLn $ "Compilation failed: " ++ T.unpack err
        Right compiled -> do
            putStrLn "Compilation succeeded!"
            let script = serialiseScript compiled
                hex = Base16.encode $ LBS.toStrict $ serialise script
            BS.putStr hex