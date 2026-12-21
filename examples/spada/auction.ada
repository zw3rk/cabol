-- English auction (CU-005 shootout ABI): Datum Constr 0 [Seller,
-- Policy, Token, Min_Bid, Deadline, Top]; Top = Some_Bid (Bid) tag 0
-- / No_Bid tag 1; Redeemer Place_Bid (Bidder, Amount) tag 0 /
-- Close_Auction tag 1.
package Auction is
   type Bid_Winner is record
      Bidder : Pub_Key_Hash;
      Amount : Lovelace;
   end record with Plutus_Tag => 0;

   type Opt_Bid_Kind is (Some_Bid, No_Bid);

   for Opt_Bid_Kind use (Some_Bid => 0, No_Bid => 1);

   type Opt_Bid (Kind : Opt_Bid_Kind) is record
      case Kind is
         when Some_Bid =>
            Current : Bid_Winner;
         when No_Bid =>
            null;
      end case;
   end record;

   type Auction_Datum is record
      Seller   : Pub_Key_Hash;
      Policy   : Policy_Id;
      Token    : Asset_Name;
      Min_Bid  : Lovelace;
      Deadline : Posix_Time;
      Top      : Opt_Bid;
   end record with Plutus_Tag => 0;

   type Auction_Kind is (Place_Bid, Close_Auction);

   for Auction_Kind use (Place_Bid => 0, Close_Auction => 1);

   type Auction_Action (Kind : Auction_Kind) is record
      case Kind is
         when Place_Bid =>
            Bidder : Pub_Key_Hash;
            Amount : Lovelace;
         when Close_Auction =>
            null;
      end case;
   end record;

   function Validate (Datum : in Auction_Datum; Redeemer : in Auction_Action)
     return Boolean
     with Global          => (Input => (Tx_Signatories, Tx_Outputs, Tx_Validity_Range, Tx_Inputs, Own_Script_Hash)),
          Validator_Entry => (Purpose => Spending);
end Auction;

package body Auction is
   function Validate (Datum : in Auction_Datum; Redeemer : in Auction_Action)
     return Boolean is
      Script_Count : Integer := 0;
      Ok           : Boolean := True;
      Next         : Auction_Datum := Datum;
   begin
      case Redeemer.Kind is
         when Place_Bid =>
            if not Signed_By (Redeemer.Bidder) then
               return False;
            end if;
            if not Ends_Before (Datum.Deadline) then
               return False;
            end if;
            case Datum.Top.Kind is
               when Some_Bid =>
                  if not (Redeemer.Amount > Datum.Top.Current.Amount) then
                     return False;
                  end if;
                  if Paid_To (Datum.Top.Current.Bidder) < Datum.Top.Current.Amount then
                     return False;
                  end if;
               when No_Bid =>
                  if Redeemer.Amount < Datum.Min_Bid then
                     return False;
                  end if;
            end case;
            for O of Tx_Outputs loop
               if Output_Pays_Script (O, Own_Script_Hash) then
                  Script_Count := Script_Count + 1;
                  Next := Auction_Datum (O.Inline_Datum);
                  if O.Lovelace < Redeemer.Amount then
                     Ok := False;
                  end if;
                  if Output_Asset (O, Datum.Policy, Datum.Token) < 1 then
                     Ok := False;
                  end if;
                  if Next.Seller /= Datum.Seller then
                     Ok := False;
                  end if;
                  if Next.Policy /= Datum.Policy then
                     Ok := False;
                  end if;
                  if Next.Token /= Datum.Token then
                     Ok := False;
                  end if;
                  if Next.Min_Bid /= Datum.Min_Bid then
                     Ok := False;
                  end if;
                  if Next.Deadline /= Datum.Deadline then
                     Ok := False;
                  end if;
                  case Next.Top.Kind is
                     when Some_Bid =>
                        if Next.Top.Current.Bidder /= Redeemer.Bidder then
                           Ok := False;
                        end if;
                        if Next.Top.Current.Amount /= Redeemer.Amount then
                           Ok := False;
                        end if;
                     when No_Bid =>
                        Ok := False;
                  end case;
               end if;
            end loop;
            return Script_Count = 1 and then Ok;
         when Close_Auction =>
            if not Starts_At_Or_After (Datum.Deadline) then
               return False;
            end if;
            case Datum.Top.Kind is
               when Some_Bid =>
                  if Paid_To (Datum.Seller) < Datum.Top.Current.Amount then
                     return False;
                  end if;
                  if Paid_Asset (Datum.Top.Current.Bidder, Datum.Policy, Datum.Token) < 1 then
                     return False;
                  end if;
                  return Signed_By (Datum.Seller)
                    or else Signed_By (Datum.Top.Current.Bidder);
               when No_Bid =>
                  if Paid_Asset (Datum.Seller, Datum.Policy, Datum.Token) < 1 then
                     return False;
                  end if;
                  return Signed_By (Datum.Seller);
            end case;
      end case;
   end Validate;
end Auction;
