// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {WhitelistRemover} from "../src/WhitelistRemover.sol";
import {IWhitelistRemover} from "../src/interfaces/IWhitelistRemover.sol";
import {MarketId} from "contracts/interfaces/IPoolManager.sol";
import {BaseTest} from "cork-tests/BaseTest.sol";

contract WhitelistRemoverIntegrationTest is BaseTest {
    WhitelistRemover internal whitelistRemoverContract;
    address internal whitelistRemoverOwner = makeAddr("whitelistRemoverOwner");
    MarketId internal whitelistEnabledMarketId;

    function setUp() public override {
        super.setUp();

        // Create a whitelist-enabled market to exercise removals against
        createMarket(1 days, 18, 18, true);
        whitelistEnabledMarketId = defaultPoolId;

        // Clear BaseTest's persistent prank so we can use targeted pranks in this suite
        vm.stopPrank();

        whitelistRemoverContract = new WhitelistRemover(whitelistRemoverOwner, address(defaultCorkController));

        // Allow the remover contract to call into DefaultCorkController's whitelist removal functions
        vm.startPrank(bravo);
        defaultCorkController.grantRole(defaultCorkController.WHITELIST_REMOVER_ROLE(), address(whitelistRemoverContract));
        vm.stopPrank();

        // Refresh balances/approvals for the whitelist-enabled pool assets
        _giveAssets(alice);
        vm.stopPrank();
        _giveAssets(bob);
        vm.stopPrank();
        _approveAllTokens(alice, address(corkPoolManager));
        vm.stopPrank();
        _approveAllTokens(bob, address(corkPoolManager));
        vm.stopPrank();
    }

    function _singleMarket(MarketId marketId) internal pure returns (MarketId[] memory markets) {
        markets = new MarketId[](1);
        markets[0] = marketId;
    }

    function _singleAccount(address account) internal pure returns (address[] memory accounts) {
        accounts = new address[](1);
        accounts[0] = account;
    }

    function _addToGlobalWhitelist(address account) internal {
        address[] memory accounts = new address[](1);
        accounts[0] = account;
        vm.prank(whitelistAdder);
        defaultCorkController.addToGlobalWhitelist(accounts);
    }

    function _addManyToGlobalWhitelist(address[] memory accounts) internal {
        vm.prank(whitelistAdder);
        defaultCorkController.addToGlobalWhitelist(accounts);
    }

    function _addToMarketWhitelist(MarketId marketId, address account) internal {
        address[] memory accounts = new address[](1);
        accounts[0] = account;
        vm.prank(whitelistAdder);
        defaultCorkController.addToMarketWhitelist(marketId, accounts);
    }

    function _addManyToMarketWhitelist(MarketId marketId, address[] memory accounts) internal {
        vm.prank(whitelistAdder);
        defaultCorkController.addToMarketWhitelist(marketId, accounts);
    }

    function test_removeFromWhitelist_Global_RemovesEntry() external {
        _addToGlobalWhitelist(alice);
        assertTrue(whitelistManager.isGlobalWhitelisted(alice));

        vm.prank(whitelistRemoverOwner);
        whitelistRemoverContract.removeFromWhitelist(IWhitelistRemover.WhitelistType.Global, _singleAccount(alice), new MarketId[](0));

        assertFalse(whitelistManager.isGlobalWhitelisted(alice));
    }

    function test_removeFromWhitelist_Market_RemovesAndBlocksMarket() external {
        _addToMarketWhitelist(whitelistEnabledMarketId, alice);

        // While whitelisted deposit should succeed
        vm.prank(alice);
        corkPoolManager.deposit(whitelistEnabledMarketId, 1 ether, alice);

        vm.startPrank(whitelistRemoverOwner);
        whitelistRemoverContract.removeFromWhitelist(IWhitelistRemover.WhitelistType.Market, _singleAccount(alice), _singleMarket(whitelistEnabledMarketId));
        vm.stopPrank();

        assertFalse(whitelistManager.isMarketWhitelisted(whitelistEnabledMarketId, alice));

        vm.startPrank(alice);
        vm.expectRevert(abi.encodeWithSignature("NotWhitelisted(address,bytes32)", alice, MarketId.unwrap(whitelistEnabledMarketId)));
        corkPoolManager.deposit(whitelistEnabledMarketId, 1 ether, alice);
        vm.stopPrank();
    }

    function test_removeFromWhitelist_GlobalAndMarket_RemovesBoth() external {
        _addToGlobalWhitelist(bob);
        _addToMarketWhitelist(whitelistEnabledMarketId, bob);

        vm.prank(whitelistRemoverOwner);
        whitelistRemoverContract.removeFromWhitelist(IWhitelistRemover.WhitelistType.GlobalAndMarket, _singleAccount(bob), _singleMarket(whitelistEnabledMarketId));

        assertFalse(whitelistManager.isGlobalWhitelisted(bob));
        assertFalse(whitelistManager.isMarketWhitelisted(whitelistEnabledMarketId, bob));

        vm.startPrank(bob);
        vm.expectRevert(abi.encodeWithSignature("NotWhitelisted(address,bytes32)", bob, MarketId.unwrap(whitelistEnabledMarketId)));
        corkPoolManager.deposit(whitelistEnabledMarketId, 1 ether, bob);
        vm.stopPrank();
    }

    function test_removeFromWhitelist_Market_RemovesAcrossMultipleMarkets() external {
        MarketId firstMarket = whitelistEnabledMarketId;

        vm.startPrank(bravo);
        createMarket(2 days, 18, 18, true);
        vm.stopPrank();
        MarketId secondMarket = defaultPoolId;
        // Maintain defaultPoolId for other tests
        defaultPoolId = firstMarket;

        _addToMarketWhitelist(firstMarket, charlie);
        _addToMarketWhitelist(secondMarket, charlie);

        MarketId[] memory markets = new MarketId[](2);
        markets[0] = firstMarket;
        markets[1] = secondMarket;

        vm.prank(whitelistRemoverOwner);
        whitelistRemoverContract.removeFromWhitelist(IWhitelistRemover.WhitelistType.Market, _singleAccount(charlie), markets);

        assertFalse(whitelistManager.isMarketWhitelisted(firstMarket, charlie));
        assertFalse(whitelistManager.isMarketWhitelisted(secondMarket, charlie));
    }

    function test_removeFromWhitelist_GlobalAndMarket_RemovesAcrossAllMarkets() external {
        MarketId firstMarket = whitelistEnabledMarketId;

        vm.startPrank(bravo);
        createMarket(2 days, 18, 18, true);
        vm.stopPrank();
        MarketId secondMarket = defaultPoolId;
        defaultPoolId = firstMarket;

        _addToGlobalWhitelist(alice);
        _addToMarketWhitelist(firstMarket, alice);
        _addToMarketWhitelist(secondMarket, alice);

        MarketId[] memory markets = new MarketId[](2);
        markets[0] = firstMarket;
        markets[1] = secondMarket;

        vm.prank(whitelistRemoverOwner);
        whitelistRemoverContract.removeFromWhitelist(IWhitelistRemover.WhitelistType.GlobalAndMarket, _singleAccount(alice), markets);

        assertFalse(whitelistManager.isGlobalWhitelisted(alice));
        assertFalse(whitelistManager.isMarketWhitelisted(firstMarket, alice));
        assertFalse(whitelistManager.isMarketWhitelisted(secondMarket, alice));

        vm.startPrank(alice);
        vm.expectRevert(abi.encodeWithSignature("NotWhitelisted(address,bytes32)", alice, MarketId.unwrap(firstMarket)));
        corkPoolManager.deposit(firstMarket, 1 ether, alice);
        vm.expectRevert(abi.encodeWithSignature("NotWhitelisted(address,bytes32)", alice, MarketId.unwrap(secondMarket)));
        corkPoolManager.deposit(secondMarket, 1 ether, alice);
        vm.stopPrank();
    }

    function test_removeFromWhitelist_Market_RemovesOnlySpecifiedMarket() external {
        MarketId firstMarket = whitelistEnabledMarketId;

        vm.startPrank(bravo);
        createMarket(2 days, 18, 18, true);
        vm.stopPrank();
        MarketId secondMarket = defaultPoolId;
        // Keep defaultPoolId pointing to the primary market for other checks
        defaultPoolId = firstMarket;

        _addToMarketWhitelist(firstMarket, charlie);
        _addToMarketWhitelist(secondMarket, charlie);

        vm.prank(whitelistRemoverOwner);
        whitelistRemoverContract.removeFromWhitelist(IWhitelistRemover.WhitelistType.Market, _singleAccount(charlie), _singleMarket(firstMarket));

        assertFalse(whitelistManager.isMarketWhitelisted(firstMarket, charlie));
        assertTrue(whitelistManager.isMarketWhitelisted(secondMarket, charlie));
    }

    function test_removeFromWhitelist_RevertsForNonOwner() external {
        vm.prank(alice);
        vm.expectRevert(bytes("Only owner can call this function"));
        whitelistRemoverContract.removeFromWhitelist(IWhitelistRemover.WhitelistType.Global, _singleAccount(alice), new MarketId[](0));
    }

    function test_removeFromWhitelist_RevertsWithoutRemoverRole() external {
        address otherOwner = makeAddr("otherOwner");
        WhitelistRemover unauthorizedRemover = new WhitelistRemover(otherOwner, address(defaultCorkController));

        vm.startPrank(otherOwner);
        vm.expectRevert(abi.encodeWithSignature("AccessControlUnauthorizedAccount(address,bytes32)", address(unauthorizedRemover), defaultCorkController.WHITELIST_REMOVER_ROLE()));
        unauthorizedRemover.removeFromWhitelist(IWhitelistRemover.WhitelistType.Global, _singleAccount(alice), new MarketId[](0));
        vm.stopPrank();
    }

    function test_removeFromWhitelist_RevertsWhenRemovingZeroAddress() external {
        vm.prank(whitelistRemoverOwner);
        vm.expectRevert(abi.encodeWithSignature("InvalidAddress()"));
        whitelistRemoverContract.removeFromWhitelist(IWhitelistRemover.WhitelistType.Global, _singleAccount(address(0)), new MarketId[](0));
    }

    function test_removeFromWhitelist_Global_RemovesMultipleAccounts() external {
        address[] memory accounts = new address[](2);
        accounts[0] = alice;
        accounts[1] = bob;

        _addManyToGlobalWhitelist(accounts);
        assertTrue(whitelistManager.isGlobalWhitelisted(alice));
        assertTrue(whitelistManager.isGlobalWhitelisted(bob));

        vm.prank(whitelistRemoverOwner);
        whitelistRemoverContract.removeFromWhitelist(IWhitelistRemover.WhitelistType.Global, accounts, new MarketId[](0));

        assertFalse(whitelistManager.isGlobalWhitelisted(alice));
        assertFalse(whitelistManager.isGlobalWhitelisted(bob));
    }

    function test_removeFromWhitelist_Market_RemovesMultipleAccounts() external {
        address[] memory accounts = new address[](2);
        accounts[0] = alice;
        accounts[1] = bob;

        _addManyToMarketWhitelist(whitelistEnabledMarketId, accounts);
        assertTrue(whitelistManager.isMarketWhitelisted(whitelistEnabledMarketId, alice));
        assertTrue(whitelistManager.isMarketWhitelisted(whitelistEnabledMarketId, bob));

        vm.prank(whitelistRemoverOwner);
        whitelistRemoverContract.removeFromWhitelist(
            IWhitelistRemover.WhitelistType.Market,
            accounts,
            _singleMarket(whitelistEnabledMarketId)
        );

        assertFalse(whitelistManager.isMarketWhitelisted(whitelistEnabledMarketId, alice));
        assertFalse(whitelistManager.isMarketWhitelisted(whitelistEnabledMarketId, bob));
    }
}
