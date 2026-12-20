-- Minting policy: owner signed, exactly one token minted under the
-- own policy, quantity 1, token name "TKN" (Hex 544b4e).
package Mint_Policy is
   Owner : constant Pub_Key_Hash :=
     Hex ("0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a");

   function Validate (Redeemer : in Opaque_Data) return Boolean
     with Global          => (Input => (Tx_Signatories, Tx_Mint, Own_Policy)),
          Depends         => (Validate'Result => (Tx_Signatories, Tx_Mint, Own_Policy), null => Redeemer),
          Validator_Entry => (Purpose => Minting);
end Mint_Policy;

package body Mint_Policy is
   function Validate (Redeemer : in Opaque_Data) return Boolean is
      Count : Integer := 0;
      Qty   : Integer := 0;
   begin
      if not Signed_By (Owner) then
         return False;
      end if;
      for M of Tx_Mint loop
         if M.Policy = Own_Policy then
            Count := Count + 1;
            if M.Token = Hex ("544b4e") then
               Qty := M.Quantity;
            end if;
         end if;
      end loop;
      return Count = 1 and then Qty = 1;
   end Validate;
end Mint_Policy;
