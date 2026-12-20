-- Escrow: shootout ABI exact. Datum Constr 0 [Buyer, Seller, Price];
-- Release = Constr 0 [], Refund = Constr 1 [].
package Escrow is
   type Escrow_Datum is record
      Buyer  : Pub_Key_Hash;
      Seller : Pub_Key_Hash;
      Price  : Lovelace;
   end record with Plutus_Tag => 0;

   type Escrow_Action is (Release, Refund);

   for Escrow_Action use (Release => 0, Refund => 1);

   function Validate (Datum : in Escrow_Datum; Redeemer : in Escrow_Action)
     return Boolean
     with Pre             => (Datum.Price > 0),
          Post            => (if Validate'Result then Signed_By (Datum.Buyer) or else Signed_By (Datum.Seller) else True),
          Global          => (Input => (Tx_Signatories, Tx_Outputs)),
          Depends         => (Validate'Result => (Datum, Redeemer, Tx_Signatories, Tx_Outputs)),
          Validator_Entry => (Purpose => Spending);
end Escrow;

package body Escrow is
   function Validate (Datum : in Escrow_Datum; Redeemer : in Escrow_Action)
     return Boolean is
   begin
      case Redeemer is
         when Release =>
            return Signed_By (Datum.Buyer) and then Paid_To (Datum.Seller) >= Datum.Price;
         when Refund =>
            return Signed_By (Datum.Seller) and then Paid_To (Datum.Buyer) >= Datum.Price;
      end case;
      return False;
   end Validate;
end Escrow;
