-- Hydra DOOM payout invariants: exact Settlement_Redeemer schema from
-- hydra_doom_schema.json (Start_Match 0, Submit_Checkpoint 1,
-- Settle_Winner 2 [Winner_Pkh, Winner_Payout, Fee_Payout], Abort_Refund 3 []).
package Payout_Invariants is
   type Match_State is (Lobby, Ready, Active, Disputed, Settled, Aborted);

   for Match_State use (Lobby => 0, Ready => 1, Active => 2,
                        Disputed => 3, Settled => 4, Aborted => 5);

   type Match_Datum is record
      Match_Id      : Byte_Array;
      Wad_Hash      : Byte_Array;
      Player1       : Pub_Key_Hash;
      Player2       : Pub_Key_Hash;
      Pot_Lovelace  : Integer;
      State         : Match_State;
      Last_Gametic  : Integer;
      Last_Mem_Hash : Byte_Array;
   end record with Plutus_Tag => 0;

   type Settlement_Kind is (Start_Match, Submit_Checkpoint, Settle_Winner, Abort_Refund);

   for Settlement_Kind use (Start_Match => 0, Submit_Checkpoint => 1,
                            Settle_Winner => 2, Abort_Refund => 3);

   type Settlement_Redeemer (Kind : Settlement_Kind) is record
      case Kind is
         when Start_Match =>
            Wad_Hash : Byte_Array;
         when Submit_Checkpoint =>
            New_Gametic  : Integer;
            New_Mem_Hash : Byte_Array;
         when Settle_Winner =>
            Winner_Pkh     : Pub_Key_Hash;
            Winner_Payout  : Lovelace;
            Fee_Payout     : Lovelace;
         when Abort_Refund =>
            null;
      end case;
   end record;

   function Validate (Datum : in Match_Datum; Redeemer : in Settlement_Redeemer)
     return Boolean
     with Pre             => (Datum.State = Active),
          Post            => (if Validate'Result then Datum.State = Active else True),
          Global          => (Input => (Tx_Signatories, Tx_Outputs)),
          Depends         => (Validate'Result => (Datum, Redeemer, Tx_Signatories, Tx_Outputs)),
          Validator_Entry => (Purpose => Spending);
end Payout_Invariants;

package body Payout_Invariants is
   function Validate (Datum : in Match_Datum; Redeemer : in Settlement_Redeemer)
     return Boolean is
   begin
      if Datum.State /= Active then
         return False;
      end if;
      case Redeemer.Kind is
         when Settle_Winner =>
            return Signed_By (Redeemer.Winner_Pkh)
              and then Paid_To (Redeemer.Winner_Pkh) >= Redeemer.Winner_Payout
              and then Redeemer.Winner_Payout + Redeemer.Fee_Payout = Lovelace (Datum.Pot_Lovelace);
         when Abort_Refund =>
            return Signed_By (Datum.Player1) or else Signed_By (Datum.Player2);
         when others =>
            return False;
      end case;
   end Validate;
end Payout_Invariants;
