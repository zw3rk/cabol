-- Treasury split: SPARK flagship. Discriminated redeemer with a
-- Basis_Points fee on Release and a deadline on Refund.
package Treasury_Split is
   type Action_Kind is (Release, Refund);

   for Action_Kind use (Release => 0, Refund => 1);

   type Treasury_Redeemer (Kind : Action_Kind) is record
      case Kind is
         when Release =>
            Fee_Bps : Basis_Points;
         when Refund =>
            Deadline : Posix_Time;
      end case;
   end record;

   type Treasury_Datum is record
      Pot        : Lovelace;
      Fee_Target : Pub_Key_Hash;
      Seller     : Pub_Key_Hash;
   end record with Plutus_Tag => 0;

   function Pot_Nonneg (Pot : in Lovelace) return Boolean
     with Ghost => True,
          Post  => (if Pot_Nonneg'Result then Pot >= 0 else True);

   function Validate (Datum : in Treasury_Datum; Redeemer : in Treasury_Redeemer)
     return Boolean
     with Pre             => (Datum.Pot > 0 and then Pot_Nonneg (Datum.Pot)),
          Post            => (if Validate'Result then Paid_To (Datum.Seller) >= 0 else True),
          Contract_Cases  => (Released => (Redeemer.Kind = Release and then Validate'Result),
                              Refunded => (Redeemer.Kind = Refund and then Validate'Result),
                              others   => not Validate'Result),
          Global          => (Input => (Tx_Signatories, Tx_Outputs, Tx_Validity_Range)),
          Depends         => (Validate'Result => (Datum, Redeemer, Tx_Signatories, Tx_Outputs, Tx_Validity_Range)),
          Validator_Entry => (Purpose => Spending);
end Treasury_Split;

package body Treasury_Split is
   function Pot_Nonneg (Pot : in Lovelace) return Boolean is
   begin
      return Pot >= 0;
   end Pot_Nonneg;

   function Validate (Datum : in Treasury_Datum; Redeemer : in Treasury_Redeemer)
     return Boolean is
      Paid : Lovelace;
      Fee  : Lovelace;
   begin
      if not Signed_By (Datum.Seller) then
         return False;
      end if;
      case Redeemer.Kind is
         when Release =>
            Fee  := (Datum.Pot * Lovelace (Redeemer.Fee_Bps)) / 10_000;
            Paid := Paid_To (Datum.Seller);
            return Paid >= Datum.Pot - Fee;
         when Refund =>
            return Signed_By (Datum.Fee_Target) and then Starts_After (Redeemer.Deadline);
      end case;
      return False;
   end Validate;
end Treasury_Split;
