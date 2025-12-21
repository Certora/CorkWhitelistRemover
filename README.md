# WhitelistRemover

Owner-controlled helper contract for batching whitelist removals across the Cork protocol, supporting global, market-specific, or combined removal modes.

## API

```solidity
function removeFromWhitelist(
    WhitelistType whitelistType,
    address[] calldata addressToRemoveFromWhitelist,
    MarketId[] calldata marketIds
) external onlyOwner
```

**WhitelistType:**
- `Global` — Remove from global whitelist only
- `Market` — Remove from market-specific whitelists only
- `GlobalAndMarket` — Remove from both

## Installation & Building

```bash
forge install
forge build
FOUNDRY_PROFILE=optimized forge build  # For production
```

## Testing

```bash
forge test
```

## Security

- **Owner-only access** via `onlyOwner` modifier
- **Immutable references** to `OWNER` and `CONTROLLER` prevent modifications
