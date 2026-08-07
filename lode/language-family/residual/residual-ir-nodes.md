# Shared residual IR notes (W6-005)

**Family residual nodes** (desugar target for FE dual-parse):

| Node | Meaning | Residual CEK |
|------|---------|--------------|
| ACCEPT | halt unit | THalt unit |
| REJECT msg | error | TError |
| THRESHOLD / sum ≥ N | fold + PLte | Residual_list_rec / FE folds |
| FOR EACH residual | list walk | UnListData + fold |
| SC.signatories member | W6-001 | Residual_sc_pred.eval_signer_member (Z-walk membership, not head-only) |
| SC.validRange.lower | W6-002 | Residual_sc_pred.eval_validity_lower_ok |
| valuePaidTo(addr) | W6-003 | Residual_sc_pred.eval_value_paid_to_ge (Z-fold address-filtered sum) |
| vault datum fields | W6-004 | UnConstr field walk / residual deadline eq |

FE idiom surfaces must desugar to these (or host-fold labeled) — not invent unbounded Prolog/SQL residual.
