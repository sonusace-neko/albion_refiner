# Field help sources

Checked October 28, 2026. The refining-chain fields and breakdown figures have
help where explanation is needed. Resource and tier selectors have no tooltips.
Help works by hover, tap, long-press and keyboard activation.

- [Albion Online: A Guide to Refining](https://albiononline.com/news/guide-refining): raw plus lower-tier ingredients, local refining bonuses, Focus, and enchanted stone's increased lower-tier inputs and multiple unenchanted outputs.
- [Albion Online: A Guide to Crafting](https://albiononline.com/news/guide-crafting): resource return, production bonuses, daily bonuses and Focus. Use the station's displayed return rate, not the map's production bonus percentage.
- [Albion Sentinel: How crafting profit works](https://albionsentinel.com/guides/crafting-profit): market sales tax of 4% with Premium / 8% without; 2.5% order setup fee; instant purchases versus buy orders, and instant sales versus sell orders.
- [ScanAlbion: Market Tax & Setup Fee Breakdown](https://scanalbion.com/blog/tax-and-fee-calculations): non-refundable setup fees and Premium sales-tax distinction.
- [Albion Free Market: How Crafting Station Fees Are Calculated](https://albionfreemarket.com/articles/view/how-crafting-station-fees-are-calculated-in-albion-online): station rate denominated in silver per 100 nutrition and conversion from nutrition to silver. The help deliberately does not assume that an equipment Item Value formula applies to every refining recipe.

Official guides support refining mechanics. Market rates were cross-checked
against community references because the official wiki could not be fetched
(HTTP 403). The tooltip asks users to check the in-game market confirmation;
rates remain editable rather than being enforced.

## Calculator-specific details

- Starting refined stock plus each tier's raw quantity limits the forward plan.
  Expected returns are reused; actual recorded output feeds the next tier.
- Material prices are silver per item and include purchase fees. Other expenses
  and actual station payments are totals for the recorded session.
- Station nutrition is per recipe execution. Free stations need no nutrition.
- The chain supports .0–.4 enchanted recipes for wood, ore, fiber and hide, and
  .0–.3 for stone. Enchanted T4 uses normal T3 refined material; T5 and higher
  use matching enchantments. Enchanted stone multiplies lower-tier input and
  output by 2, 4 or 8.
- Actual output and remaining materials cover every reuse pass. Gross recipe
  use minus net consumption gives cumulative returns, not final leftovers.
- Starting and intermediate refined costs are carried forward without duplicate
  purchases. Leftovers are valued at cost, not counted as profit.
- Sale estimates apply entered sales tax plus a setup fee only for Sell order.
  Actual net receipts must already exclude all selling fees, including updates.
- PDF exports are production-cost records only. They include finished unit and
  batch costs, returns and leftovers, and exclude sales, projected profit and ROI.
- The current chain uses the existing saved-chain storage key. Removing the old
  standalone calculator does not modify or clear saved chain records.
