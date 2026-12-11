# Albion Refiner

A Flutter Web refining-chain planner and cost tracker. All prices and tax rates are entered manually. No backend, API, login, or Premium switch.

## Web version (no terminal needed to use it)

The release is a static website. After it is uploaded to a static web host,
open its URL in your browser. Your computer does not need to run Flutter,
a development server, or a terminal. There is no application backend.

The ready-to-upload bundle is `build/albion-refiner-web.zip`. Extract it and
upload the **contents** to your static host's public directory (the directory
containing `index.html`). Serve over HTTPS. The calculator remembers inputs
in that browser; changing the site's address creates a separate storage location.

The build folder is `build/web`. Double-clicking its `index.html` is not a
supported way to run a Flutter web app; it needs HTTP/HTTPS hosting.
The app does not fetch market data, and the build bundles its web renderer
locally instead of depending on a renderer CDN. Hosting is still needed to
load the website; offline reopening is not guaranteed.

## Publish free on GitHub Pages

The workflow in `.github/workflows/deploy-pages.yml` builds and deploys the
web app whenever `main` or `master` is updated. It sets the Flutter base path
for either a project site (`https://OWNER.github.io/REPOSITORY/`) or an account
site (`https://OWNER.github.io/`).

To publish it:

1. Create a GitHub repository and push this project to its `main` branch.
2. In the repository, open **Settings → Pages** and set **Source** to
   **GitHub Actions**.
3. Open the **Actions** tab and wait for **Deploy Flutter web app to GitHub
   Pages** to finish. GitHub shows the published URL in the workflow run and
   under **Settings → Pages**.

The first deployment needs the Pages source setting. Future pushes to the
deployment branch publish automatically. The app has no server-side component;
its saved calculator data stays in each visitor's browser.

## Rebuild the web release

With the Flutter SDK installed:

```bash
flutter pub get
flutter build web --release --no-web-resources-cdn
cd build/web
zip -r ../albion-refiner-web.zip .
```

Rebuilding is only needed when the application changes. For hosting under a
subdirectory, add `--base-href /your-path/` to the build command.

## Development

```bash
flutter pub get
flutter run -d chrome
```

## Calculation notes

- Start with refined materials you already have; each tier carries its output and
  production cost into the next tier.
- Planned net consumption = gross recipe quantities × (1 − entered return rate).
  Repeated reuse is an average estimate, not a guaranteed small-batch result.
- Estimated station fee = crafts × nutrition per craft × station rate / 100.
  Enter the combined actual station payments to record exact fees.
- Actual consumption = starting stock − final remaining stock. Record the totals
  from all reuse passes, without unrelated inventory changes.
- Material prices include any purchase fees. Banked materials still have value.
- Leftovers retain their entered or carried cost and are separate from profit.
- Actual sale receipts must exclude all market taxes, listing and update fees.
  ROI uses the production cost of the items sold, not the value of leftover stock.

## Tests

```bash
flutter test
```

The web release compiled successfully. Automated tests could not run in the build
workspace because its sandbox blocks local server sockets; run `flutter test`
in your normal development environment.

## Refining chain

The app opens directly on your refining chain. Start with refined materials you already have.
Choose the resource, enchantment, starting refined tier, quantity, value per item,
and final tier. For example, 1,000 T3 planks start a T4 refining step. Enchanted
chains start at T4: T4 recipes use normal T3 refined materials, while T5 and higher
use the matching enchantment on the previous tier. Stone has no enchanted blocks;
enchanted stone produces 2, 4, or 8 normal blocks per cycle and uses that many
lower-tier blocks. Stone enchantments are supported through .3 only.

Enter raw quantities and enchantment-specific prices for each upcoming tier. The estimate moves
forward, limited by both raw stock and lower-tier refined stock. It assumes
repeated reuse of average returns; fractional expected outputs are not guaranteed
whole-item results or exact small-batch forecasts. At least one complete recipe
must be available to start each projected step. Station settings are expandable;
paid stations need nutrition per craft. Include buy-order fees in material prices.

**Final items wanted** is an optional comparison at the final output section;
0 means no target. It never changes your starting stock or projected output.

Record each completed tier once, after all reuse passes. Enter total finished
output, **raw materials remaining**, **lower-tier refined materials remaining**,
and optionally the summed **total station silver paid**. The app subtracts final
leftovers from the starting quantities to calculate net consumption and cost.
Do not mix unrelated purchases, sales or inventory movements into these counts.

**Added cost is automatic**: raw consumed × that tier's raw price + station
charge + optional extras. Blank station payment estimates the charge from output,
nutrition and the per-100-nutrition station rate. Enter a total (including 0 for a
free session) to record the actual charge. Exact and estimated fees are labeled.
Lower-tier production costs are carried automatically and never entered twice.

**Refining breakdown** appears before the final sale/profit result. It shows
starting material value, consumed costs, station payments, extras, each tier's
returns, raw and refined leftovers and their values, and the production cost of
the latest/final output. Gross recipe usage includes every reuse pass. Actual
return rate is (gross usage − net consumption) / gross usage × 100, independently
for raw and lower-tier ingredients. Cumulative returns can exceed final leftovers
because the same items can be reused; leftovers also include untouched stock.
New records reject negative, fractional, out-of-stock and recipe-inconsistent
quantities before saving. Missing data in older records is shown as unavailable,
never inferred from the entered expected return rate.

The breakdown separately values full original raw stock, unused input stock,
remaining output inventory, and consumed material costs. Only recorded tiers
enter actual totals. Starting refined stock is valued once; intermediate output
cost is transferred, not charged again. Leftovers use entered prices/carried
production cost and are not profit or guaranteed sale proceeds.

Expected profit/ROI uses the final output's production cost and entered sale
prices/fees. Realized profit/ROI only appears from recorded actual net sales;
ROI is profit / production cost of items sold × 100. Unsold stock is not profit,
and zero-cost ROI is undefined. Partial sales retain remaining inventory at cost.
Intermediate sales and extra material top-ups are not supported in this version.

Setup locks after the first actual record; unrecorded tier settings stay editable.
Undo the latest unsold step to correct it. Start a new chain to clear records while
keeping prices and quantities. Existing saved chains migrate automatically:
actual records, sales and cost basis are preserved, while starting stock is
inferred from the first recorded lower-tier consumption (previous leftovers were
not entered in the old version). New chains track starting leftovers explicitly.

The chain calculation checks run without a Flutter test server:

```bash
dart test/refining_chain_check.dart
```

## Save a PDF cost reference

Use **Download PDF** in Refining breakdown in the web app to save your production
costs before or while your sell order is waiting. Each export is a separate dated
PDF containing material quantities and costs, station fees, returns, leftover
materials and their value, total finished output, cost per item and total cost of
the finished batch. It excludes listing prices, sales, sale status, profit and ROI.

When everything sells, compare the actual money received after all market fees
with the finished batch cost saved in the PDF. Unused inputs remain separate from
that cost. Even if you later record a sale in the app, the cost-only report stays
the same apart from its export date. The in-app sales and profit features remain
available separately.

The PDF is generated locally in the browser; no report data is uploaded. Files
use your browser's download settings. The app retains one active chain, so save
the PDF before clearing it. PDF downloading is currently for the web app; native
desktop builds direct you to the web version. Older missing details stay marked
as not recorded, and saved files are unchanged by later input edits.

```bash
dart test/refining_report_check.dart
```

## Visual theme

The interface uses dark framing, parchment panels, red accents and gold trim,
with an original forge crest. The top banner credits **Forged by Sonusace**,
with an adjacent **ASIA SERVER** badge identifying the developer’s server.
A compact ledger footer closes the page without repeating the creator credit.
STIX Two Text is bundled locally for consistent serif headings on the web; its
SIL Open Font License and copyright notice are in `assets/fonts/OFL.txt`.
