/// Shared Albion field help; see docs/field-help-sources.md for sources.
const fieldHelp = <String, String>{
  'Finished product sell price':
      'Silver per refined item before sales tax and order fees. For instant selling, use the buy orders you can actually fill; for sell orders, use your intended listing price. Match the output tier.',
  'Resource return rate (%)':
      'Enter the Resource Return Rate shown at the refining station with your chosen Focus setting and current bonuses. It is not the production bonus shown on the map. Enter 36.7 for 36.7%. This calculator uses average returns; small batches can differ.',
  'Station fee / 100 nutrition':
      'The station’s usage rate in silver per 100 nutrition consumed, including any associate rate you qualify for. This is not a percentage or the total batch charge. Station cost = crafts × nutrition per craft × this rate ÷ 100. Enter 0 for a free station.',
  'Nutrition per craft':
      'Nutrition consumed by one execution of the selected refining recipe, not Focus points, food-item count or the station’s remaining food. Divide batch nutrition by crafts. If you only know the station’s silver charge, nutrition per craft = charge × 100 ÷ usage rate ÷ crafts; use a nonzero rate.',
  'Market sales tax (%)':
      'Marketplace tax deducted when a sale completes, including instant sales. Standard rates are 4% with active Premium and 8% without. Enter the rate shown in your market confirmation; order setup fees are separate. This calculator does not switch rates automatically.',
  'Order setup fee (%)':
      'Marketplace fee for placing a sell order, normally 2.5%, separate from sales tax and not reduced by Premium. Paid upfront and non-refundable. Applied here only for Sell order. The estimate includes one listing. When recording a sale, subtract all listing and update fees from your net receipts; do not also enter them as production expenses.',
};
