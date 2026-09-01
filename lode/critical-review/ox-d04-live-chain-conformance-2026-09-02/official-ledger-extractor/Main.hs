{-# LANGUAGE DataKinds #-}
{-# LANGUAGE LambdaCase #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}

module Main (main) where

import Cardano.Ledger.Alonzo.Plutus.Context
  ( LedgerTxInfo (..)
  , toPlutusArgs
  , toPlutusTxInfoForPurpose
  )
import Cardano.Ledger.Alonzo.Scripts (toAsPurpose)
import Cardano.Ledger.Alonzo.TxWits (unRedeemersL)
import Cardano.Ledger.BaseTypes
  ( ProtVer (..)
  , StrictMaybe (..)
  , TxIx (..)
  , natVersion
  )
import Cardano.Ledger.Binary (decCBOR, decodeFullAnnotator, mkVersion)
import Cardano.Ledger.Conway (ConwayEra)
import Cardano.Ledger.Conway.Core
import Cardano.Ledger.Conway.TxBody (conwayRedeemerPointerInverse)
import Cardano.Ledger.Plutus.Language (PlutusArgs (..), SLanguage (..))
import Cardano.Ledger.State (UTxO (..))
import Cardano.Ledger.TxIn (TxIn (..), txInToText)
import Cardano.Slotting.EpochInfo (EpochInfo (..))
import Cardano.Slotting.Slot (EpochNo (..), EpochSize (..), SlotNo (..))
import Cardano.Slotting.Time
  ( RelativeTime (..)
  , SystemStart (..)
  , mkSlotLength
  )
import Codec.Serialise (serialise)
import Control.Monad (forM_)
import Data.Aeson (FromJSON (..), eitherDecodeStrict', withObject, (.:))
import qualified Data.ByteString.Base16 as Base16
import qualified Data.ByteString.Char8 as BS
import qualified Data.ByteString.Lazy as BSL
import Data.Foldable (toList)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as TextEncoding
import qualified Data.Text.IO as TextIO
import Data.Time.Clock.POSIX (posixSecondsToUTCTime)
import Lens.Micro ((^.))
import qualified PlutusLedgerApi.V3 as PV3
import System.Environment (getArgs)
import System.IO (stderr)

data TxCbor = TxCbor
  { txHash :: !Text
  , txCbor :: !Text
  }

instance FromJSON TxCbor where
  parseJSON = withObject "TxCbor" $ \o -> TxCbor <$> o .: "tx_hash" <*> o .: "cbor"

decodeTx :: TxCbor -> IO (Tx TopTx ConwayEra)
decodeTx entry = do
  raw <-
    either (fail . show) pure
      (Base16.decode (TextEncoding.encodeUtf8 (txCbor entry)))
  version <- mkVersion (11 :: Int)
  either (fail . show) pure $
    decodeFullAnnotator version "Conway transaction" decCBOR (BSL.fromStrict raw)

loadCorpus :: FilePath -> IO (Map.Map Text (Tx TopTx ConwayEra))
loadCorpus path = do
  encoded <- BS.readFile path
  entries <- either fail pure (eitherDecodeStrict' encoded)
  decoded <- traverse (\entry -> (,) (txHash entry) <$> decodeTx entry) entries
  pure (Map.fromList decoded)

lookupTx :: Map.Map Text (Tx TopTx ConwayEra) -> String -> IO (Tx TopTx ConwayEra)
lookupTx corpus hash =
  maybe (fail ("transaction missing from corpus: " <> hash)) pure $
    Map.lookup (Text.pack hash) corpus

outputsOf :: Tx TopTx ConwayEra -> [(TxIn, TxOut ConwayEra)]
outputsOf tx =
  let body = tx ^. bodyTxL
      txid = txIdTxBody body
   in zipWith
        (\ix txout -> (TxIn txid (TxIx ix), txout))
        [0 ..]
        (toList (body ^. outputsTxBodyL))

traceInputs :: Text -> Set.Set TxIn -> IO ()
traceInputs label inputs =
  TextIO.hPutStrLn stderr $
    label
      <> ": "
      <> Text.intercalate ", " (map txInToText (Set.toAscList inputs))

-- Preprod began with four 21,600-slot Byron epochs at 20 seconds per slot.
-- Shelley epoch 4 starts at global slot 86,400; subsequent epochs contain
-- 432,000 one-second slots.  These values come from the official preprod
-- Byron/Shelley genesis files and are confirmed by the official node's
-- epoch-310 tip tuple (slot 132,584,502, slotInEpoch 306,102).
preprodEpochInfo :: EpochInfo (Either Text)
preprodEpochInfo =
  EpochInfo
    { epochInfoSize_ = \(EpochNo epoch) ->
        Right (EpochSize (if epoch < 4 then 21600 else 432000))
    , epochInfoFirst_ = \(EpochNo epoch) ->
        Right . SlotNo $
          if epoch < 4
            then epoch * 21600
            else 86400 + ((epoch - 4) * 432000)
    , epochInfoEpoch_ = \(SlotNo slot) ->
        Right . EpochNo $
          if slot < 86400
            then slot `div` 21600
            else 4 + ((slot - 86400) `div` 432000)
    , epochInfoSlotToRelativeTime_ = \(SlotNo slot) ->
        Right . RelativeTime . fromIntegral $
          if slot < 86400
            then slot * 20
            else (86400 * 20) + (slot - 86400)
    , epochInfoSlotLength_ = \(SlotNo slot) ->
        Right (mkSlotLength (if slot < 86400 then 20 else 1))
    }

main :: IO ()
main = do
  getArgs >>= \case
    corpusPath : targetHash : sourceHashes -> do
      corpus <- loadCorpus corpusPath
      target <- lookupTx corpus targetHash
      sources <- traverse (lookupTx corpus) sourceHashes
      let body = target ^. bodyTxL
          utxo = UTxO (Map.fromList (concatMap outputsOf sources))
          systemStart = SystemStart (posixSecondsToUTCTime 1654041600)
          lti =
            LedgerTxInfo
              { ltiProtVer = ProtVer (natVersion @11) 0
              , ltiEpochInfo = preprodEpochInfo
              , ltiSystemStart = systemStart
              , ltiUTxO = utxo
              , ltiTx = target
              , ltiMemoizedSubTransactions = mempty
              }
          redeemers = Map.toList (target ^. witsTxL . rdmrsTxWitsL . unRedeemersL)
      traceInputs "regular inputs" (body ^. inputsTxBodyL)
      traceInputs "reference inputs" (body ^. referenceInputsTxBodyL)
      traceInputs "collateral inputs" (body ^. collateralInputsTxBodyL)
      forM_ redeemers $ \(purposeIx, (redeemer, _exUnits)) -> do
        purposeItem <- case conwayRedeemerPointerInverse body purposeIx of
          SNothing -> fail ("unresolved redeemer pointer: " <> show purposeIx)
          SJust p -> pure p
        txInfo <-
          either (fail . show) pure $
            toPlutusTxInfoForPurpose
              SPlutusV3
              lti
              (hoistPlutusPurpose toAsPurpose purposeItem)
        args <-
          either (fail . show) pure $
            toPlutusArgs
              SPlutusV3
              lti
              (error "Plutus V3 toPlutusArgs unexpectedly inspected ScriptHash")
              txInfo
              purposeItem
              redeemer
        case args of
          PlutusV3Args context -> do
            putStrLn (show purposeIx)
            BS.putStrLn (Base16.encode (BSL.toStrict (serialise (PV3.toData context))))
    _ -> fail "usage: ox-d04-extract CORPUS.json TARGET_HASH SOURCE_HASH..."
