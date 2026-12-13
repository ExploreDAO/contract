# ExploreDAO · A collectible for each visit

[Try the silent demo](https://exploredao.github.io/website/) · [iPhone app](https://github.com/ExploreDAO/ios) · [Station firmware](https://github.com/ExploreDAO/firmware) · [Contract checks](https://github.com/ExploreDAO/contract/actions/workflows/test.yml)

The barista can issue *First Pour* after a coffee tasting. A potter can issue *Off the Wheel* after a class. The visitor chooses which experiences to collect, and each host can issue only for the venues they manage.

[**NFTCollection.sol**](contracts/NFTCollection.sol) implements transferable [ERC-721](https://eips.ethereum.org/EIPS/eip-721) tokens with one original issuance per wallet per venue. The contract runs in a local simulation. The web and iPhone demos save previews independently.

## Run all three visits

Use Node.js 24 and npm. The first build downloads the pinned Solidity compiler.

```sh
npm ci --ignore-scripts
npm run check
npm run demo
```

The [demo](script/Demo.s.sol) creates a collection, three hosts and one visitor in a local EVM. It checks ownership and the metadata URI after every issuance. The expected return is `stopsCollected: uint256 3`. No wallet credentials, RPC provider or broadcast are required.

| Venue ID | Experience | Token metadata |
| --- | --- | --- |
| `harbor-roast` | Coffee tasting | [First Pour](https://exploredao.github.io/website/metadata/harbor-roast.json) |
| `clay-room` | Pottery workshop | [Off the Wheel](https://exploredao.github.io/website/metadata/clay-room.json) |
| `night-garden` | Evening garden walk | [After Bloom](https://exploredao.github.io/website/metadata/night-garden.json) |

## From check-in to issuance

1. **Register the business.** The owner calls `setVenueIssuer(venueId, issuer)` and can set a lifetime allocation with `setVenueLimit(venueId, limit)`. IDs contain 1–32 lowercase ASCII letters or digits with single interior hyphens.
2. **Confirm participation.** A station can send `explore:v1:clay-room` over NFC or Bluetooth LE. The app recognizes the venue. Anyone can copy that payload, so staff verify the activity independently.
3. **Get permission.** The visitor calls `consentToVisit(venueId, issuer, metadataURI, deadline)` from the receiving wallet. Permission binds the current issuer revision and exact URI. The deadline is an exclusive Unix timestamp in seconds up to one day ahead. A newer approval replaces the previous one. Visitors can call `cancelConsent(venueId)` before issuance.
4. **Issue the collectible.** The business calls `issue(venueId, visitor, metadataURI)`. A successful call consumes the approval, emits `VisitIssued` and returns the token ID. For groups, `issueBatch` requires independent consent to the same design from 1–20 recipients. A failed check or rejected delivery rolls back the entire batch.
5. **Read the passport.** Use `venueOf`, `tokenURI` and `ownerOf` for each token. A transfer changes ownership. The original visitor's `hasCollected` flag and `mintedPerAddress` count remain intact.

## Controls and limitations

- The constructor takes a name, symbol and nonzero global supply. The deployer owns the collection. Ownership transfers require acceptance and renunciation is disabled so that issuer revocation remains available.
- The lifetime venue limit defaults to the global supply. Set lower limits before opening enrollment to restrict one host's share. Consent does not reserve inventory. Several wallets can belong to one visitor.
- `setMintingEnabled(false)` stops new approvals and issuance while preserving cancellation and transfers. Unexpired approvals can be used after reopening. Setting an issuer to zero revokes access. Every issuer assignment invalidates previous approvals, including reassignment to the same business.
- The URI is fixed at issuance. The contract accepts a restricted ASCII subset of HTTPS and IPFS URIs up to 256 bytes, excluding credentials, query strings and fragments. Hosts must verify content, availability and destination separately. A server can change the bytes at an HTTPS URL.
- **Privacy matters before consent.** On a public chain, even an unredeemed or cancelled approval can permanently associate a wallet with a venue. Explain this before opt-in. Keep personal data, individual tag IDs and sensor readings off-chain. Keep signing material off stations and out of source control.

## Verification

`npm run check` checks formatting, compilation, bytecode size and [tests](test/NFTCollection.t.sol). The suite exercises ERC-165 interfaces, receiver callbacks, transfers, two-step ownership, pause, issuer rotation, expiry, duplicate visits and atomic batches. Three fuzz tests vary addresses, deadlines and inventory limits. Use `npm run coverage` for the per-file report. CI also runs the simulation, dependency audit and credential scan.

The [build configuration](foundry.toml) pins Solidity 0.8.39 for compatibility with [OpenZeppelin Contracts](https://github.com/OpenZeppelin/openzeppelin-contracts#installation) 5.6.1. The transient reentrancy guard requires [EIP-1153](https://eips.ethereum.org/EIPS/eip-1153) support on a Cancun-compatible EVM. This prototype has no independent security audit or live deployment.
