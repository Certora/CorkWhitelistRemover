// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.30;

import {IWhitelistRemover, WhitelistType} from "./Interfaces/IWhitelistRemover.sol";
// import {IDefaultCorkController} from "cork/Helpers/HelperContracts/Interfaces/IDefaultCorkController.sol";

/**
 * @title WhitelistRemover
 * @notice This Contract batches tx for removing addresses from the global 
 *         and market-specific whitelists within the Cork protocol.
 * @author Certora
 */
contract WhitelistRemover is IWhitelistRemover {

    /**
     * @notice Owner of the contract. The only address that can call the removeFromWhitelist function
     */
    address public immutable OWNER;
    
    /**
     * @notice Cork Controller contract. Provides access to the Cork protocol's whitelist management functions
     */
    IDefaultCorkController public immutable CONTROLLER;

    /**
     * @notice Only owner can call functions marked by this modifier.
     */
    modifier onlyOwner() {
        require(msg.sender == OWNER, "Only owner can call this function");
        _;
    }

    /**
     * @param _owner the address of the contract owner
     * @param _controller the address of the Cork Controller contract
     */
    constructor(address _owner, address _controller) {
        require(_owner != address(0), "Owner address cannot be zero");
        require(_controller != address(0), "Controller address cannot be zero");
        OWNER = _owner;
        CONTROLLER = IDefaultCorkController(_controller);
    }

    /// @inheritdoc IWhitelistRemover
    function removeFromWhitelist(
        WhitelistType whitelistType, 
        address[] calldata addressToRemoveFromWhitelist, 
        MarketId[] calldata marketIds
    ) external onlyOwner(){    
        // If action targets Market-specific only, the address needs to be removed from the market whitelist
        if (whitelistType == WhitelistType.Market) {
            _removeFromMarketWhitelist(addressToRemoveFromWhitelist, marketIds);
        } else {
            _removeFromGlobalWhitelist(addressToRemoveFromWhitelist);
            if (whitelistType == WhitelistType.GlobalAndMarket) {
                _removeFromMarketWhitelist(addressToRemoveFromWhitelist, marketIds);
            }
        }
    }

    /**
     * @dev Removes an address from the global whitelist.
     * @param usersToRemove The addresses to remove from the global whitelist
     */
    function _removeFromGlobalWhitelist(address[] usersToRemove) internal {
        CONTROLLER.removeFromGlobalWhitelist(usersToRemove);
    }

    /**
     * @dev Removes an address from a specific market whitelist.
     * @param addressToRemoveFromWhitelist The address to remove from the global whitelist
     * @param marketId The market ID to remove the address from
     */
    function _removeFromMarketWhitelist(address[] usersToRemove, MarketId[] marketIds) internal {
        for (uint i = 0; i < marketIds.length; ++i) {
            CONTROLLER.removeFromMarketWhitelist(marketIds[i], usersToRemove);
        }
    }

}
