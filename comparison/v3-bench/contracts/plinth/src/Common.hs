{-# LANGUAGE NoImplicitPrelude #-}

-- | Helpers shared by the Plinth benchmark validators.
module Common (lovelacePaidTo, tokenPaidTo) where

import PlutusLedgerApi.V1.Address (toPubKeyHash)
import PlutusLedgerApi.V1.Value (CurrencySymbol, TokenName, getLovelace, lovelaceValueOf, valueOf)
import PlutusLedgerApi.V3 (PubKeyHash, TxOut (..), Value)
import PlutusTx.Prelude

-- | Sum a measure of the value of every output paid to the public key.
-- Payments are summed over ALL outputs; identical outputs are never collapsed.
paidTo :: (Value -> Integer) -> [TxOut] -> PubKeyHash -> Integer
paidTo measure outs pkh = go outs
  where
    go []       = 0
    go (o : os) = case toPubKeyHash (txOutAddress o) of
      Just h | h == pkh -> measure (txOutValue o) + go os
      _                 -> go os
{-# INLINEABLE paidTo #-}

-- | Total lovelace paid to the key over all outputs.
lovelacePaidTo :: [TxOut] -> PubKeyHash -> Integer
lovelacePaidTo = paidTo (getLovelace . lovelaceValueOf)
{-# INLINEABLE lovelacePaidTo #-}

-- | Total quantity of one asset held by outputs paid to the key.
tokenPaidTo :: CurrencySymbol -> TokenName -> [TxOut] -> PubKeyHash -> Integer
tokenPaidTo cs tn = paidTo (\v -> valueOf v cs tn)
{-# INLINEABLE tokenPaidTo #-}
