{-# LANGUAGE DataKinds         #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell   #-}
{-# LANGUAGE TypeApplications  #-}
{-# LANGUAGE TypeFamilies      #-}

-- Source: https://github.com/IntersectMBO/plutus-use-cases/tree/main/src/Plutus/Contracts/Oracle
-- Oracle contract for providing off-chain data on-chain
-- Other contracts can read oracle data for decision making

module Oracle where

import           Plutus.V2.Ledger.Api
import qualified PlutusTx
import           PlutusTx.Prelude

data OracleDatum = OracleDatum
    { odValue    :: Integer  -- The oracle value (e.g., price)
    , odUpdated  :: POSIXTime -- Last update time
    } deriving Show

data OracleRedeemer = Update Integer POSIXTime | Use
    deriving Show

PlutusTx.unstableMakeIsData ''OracleDatum
PlutusTx.unstableMakeIsData ''OracleRedeemer

{-# INLINABLE mkValidator #-}
mkValidator :: PaymentPubKeyHash -> OracleDatum -> OracleRedeemer -> ScriptContext -> Bool
mkValidator oracleOwner dat redeemer ctx = case redeemer of
    Update newValue newTime -> 
        traceIfFalse "not signed by oracle owner" (txSignedBy info $ unPaymentPubKeyHash oracleOwner) &&
        traceIfFalse "invalid update time" (newTime > odUpdated dat) &&
        traceIfFalse "wrong output datum" correctUpdateDatum
    Use -> 
        traceIfFalse "oracle value removed" correctUseDatum
  where
    info :: TxInfo
    info = scriptContextTxInfo ctx

    correctUpdateDatum :: Bool
    correctUpdateDatum = case getContinuingOutputs ctx of
        [o] -> case txOutDatum o of
            OutputDatum (Datum d) -> case fromBuiltinData d of
                Just (OracleDatum val time) -> val == newValue && time == newTime
                Nothing -> False
            _ -> False
        _ -> False
      where
        Update newValue newTime = redeemer

    correctUseDatum :: Bool
    correctUseDatum = case getContinuingOutputs ctx of
        [o] -> case txOutDatum o of
            OutputDatum (Datum d) -> case fromBuiltinData d of
                Just dat' -> dat' == dat
                Nothing   -> False
            _ -> False
        _ -> False

typedValidator :: PaymentPubKeyHash -> TypedValidator OracleDatum
typedValidator owner = mkTypedValidator @OracleDatum
    ($$(PlutusTx.compile [|| mkValidator ||]) `PlutusTx.applyCode` PlutusTx.liftCode owner)

validator :: PaymentPubKeyHash -> Validator
validator = validatorScript . typedValidator