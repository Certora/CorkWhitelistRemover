// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.30;
import {MarketId} from "cork-contracts/interfaces/IPoolManager.sol";

interface IWhitelistRemover {

    /**
     * @notice defines the type of action whitelist to remove from
     * @param Global Indicates removal from the global whitelist only
     * @param Market Indicates removal from the market-specific whitelist only
     * @param GlobalAndMarket Indicates removal from both the global and market-specific whitelists
     */
    enum WhitelistType {
        Global,
        Market,
        GlobalAndMarket
    }

    /** 
     * @notice Removes an address from the relevant whitelists
     * @param whitelistType The type of whitelist to remove from
     * @param addressToRemoveFromWhitelist The list of addresses to remove from the whitelists
     * @param marketId The market IDs to remove the address from
     */
    function removeFromWhitelist(
        WhitelistType whitelistType, 
        address[] calldata addressToRemoveFromWhitelist, 
        MarketId[] calldata marketId
    ) external;   
}
