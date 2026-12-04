{-# LANGUAGE OverloadedStrings #-}

module Main where

import Plutarch
import Plutarch.Prelude

-- Simple test to verify Plutarch can be imported
main :: IO ()
main = do
    putStrLn "Plutarch imports successfully"
    let term :: Term s PInteger = 42
    putStrLn $ "Created term: " ++ show (compile def term)