# ExploreDAO · Venue collectibles

Try a pour-over at Harbor Roast. Take your first pottery class at Clay Room. Each business can give you a different NFT to remember the visit. Collecting the next one gives you a reason to walk into a place you might have passed by.

[Original idea, January 2022](https://mirror.xyz/onmeta.eth/-YTdK7sAwWyc2JVzxr0RVRhPpdhpcDBsYJgPqboYCr8) · [ExploreDAO website](https://github.com/ExploreDAO/website) · [iOS prototype](https://github.com/ExploreDAO/ios)

## Run the two-stop demo

Use Node.js 24 and npm. The lockfile installs Forge and OpenZeppelin. The first build downloads the pinned Solidity compiler.

```sh
npm ci --ignore-scripts
npm run check
npm run demo
```

The [simulation](script/Demo.s.sol) creates two businesses and one visitor in a local EVM. Each venue issues an ERC-721 to the same visitor. Expect `stopsCollected: uint256 2`. All accounts are temporary. The metadata links are placeholders. No wallet, API keys, Firebase project or network transaction is needed.

## How a visit works

1. The collection owner registers a business with `setVenueIssuer(venueId, issuer)`. IDs such as `harbor-roast` use 1–32 lowercase ASCII letters or digits with optional single internal hyphens.
2. The visitor opts in and gives the business a receiving wallet. Staff confirm the activity. An NFC tap, BLE advertisement or sensor reading can help identify the stop. Each signal can be copied, so the business must verify the visit independently.
3. The business calls `issue(venueId, visitor, metadataURI)`. The contract returns a token ID and emits `VisitIssued`. For a workshop, `issueBatch` accepts 1–20 visitors and a shared design. The whole group must pass validation.
4. A client can read `hasCollected(venueId, visitor)`, `venueOf(tokenId)`, `ownerOf(tokenId)` and `tokenURI(tokenId)`. A transfer changes ownership. The original visitor's claim stays recorded, preventing another issue at the same stop.

## Limits and trust

- Only the registered issuer can issue for a venue. The owner can change it, revoke it with the zero address, or pause all new issuance with `toggleMinting()`. Transfers stay enabled. All venues share one fixed supply. A trusted issuer could exhaust it.
- This prototype enforces one issuance per wallet per venue. A person can use several wallets. The contract cannot verify physical presence or consent. The app and hardware do not automatically authorize transactions.
- A public chain reveals the wallet and venue together. Obtain informed consent before issuance. Keep names, exact coordinates, raw sensor readings, tag identifiers and secrets out of metadata. Keep signing material off devices and out of source control.
- Metadata URIs require an `https://` or `ipfs://` prefix, a nonempty suffix and at most 256 printable ASCII bytes without spaces. Verify the destination and content separately.
- This is an unaudited prototype. Version 2 changes the ABI and requires a fresh deployment. The constructor takes name, symbol and supply. The owner starts as the deployer. Business issuance replaces the old paid public mint and withdrawal flow. The Python deployment scripts and Firebase instructions have been retired.

## Checks

`npm run check` checks formatting, compiles with warnings treated as errors and executes the [Solidity tests](test/NFTCollection.t.sol). They cover issuer permissions, rotation and revocation, duplicate claims after transfer, malformed inputs, supply limits, batch rollback and receiver callbacks. CI also runs `npm audit --audit-level=high` and the demo.
