-- Vesting: shootout ABI exact. Datum Constr 0 [Beneficiary, Deadline];
-- any redeemer. Accept iff beneficiary signed and validity starts
-- strictly after the deadline.
package Vesting is
   type Vesting_Datum is record
      Beneficiary : Pub_Key_Hash;
      Deadline    : Posix_Time;
   end record with Plutus_Tag => 0;

   function Validate (Datum : in Vesting_Datum; Redeemer : in Opaque_Data)
     return Boolean
     with Pre             => (Datum.Deadline > 0),
          Post            => (if Validate'Result then Signed_By (Datum.Beneficiary) and then Starts_After (Datum.Deadline) else True),
          Global          => (Input => (Tx_Signatories, Tx_Validity_Range)),
          Depends         => (Validate'Result => (Datum, Tx_Signatories, Tx_Validity_Range), null => Redeemer),
          Validator_Entry => (Purpose => Spending);
end Vesting;

package body Vesting is
   function Validate (Datum : in Vesting_Datum; Redeemer : in Opaque_Data)
     return Boolean is
   begin
      if not Signed_By (Datum.Beneficiary) then
         return False;
      end if;
      return Starts_After (Datum.Deadline);
   end Validate;
end Vesting;
