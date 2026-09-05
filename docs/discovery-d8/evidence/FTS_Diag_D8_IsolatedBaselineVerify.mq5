#property strict
#property script_show_confirm false

// D8 reconciliation, step 4: isolated pre-D8 baseline verification.
// This script includes a scratch-only reconstruction of the exact pre-D8
// Domain/FTS_Domain.mqh (verified 803 lines, byte-identical to the removed
// declarations re-inserted at their original position) via an absolute
// quoted path -- it does NOT touch the real, live Domain/FTS_Domain.mqh.
// MarketStructure/Liquidity are included via their real, live, unmodified
// paths, matching the same combination that produced the original D8
// collision. Evidence-only; this file is not part of the production tree.

#include "FTS_Domain_PreD8_reconstructed.mqh"
#include <Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh>
#include <Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh>
#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>

void OnStart()
  {
  }
