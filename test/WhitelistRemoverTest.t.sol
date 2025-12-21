 // SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test, console} from "forge-std/Test.sol";
import {WhitelistRemover} from "../src/WhitelistRemover.sol";

contract WhitelistRemoverTest is Test {
    WhitelistRemover public whitelistRemover;
    // DefaultCorkController public controller;
    address owner = address(0xABCD);

    function setUp() public {
        // controller = new DefaultCorkController();
        whitelistRemover = new WhitelistRemover(owner, address(controller));
        vm.prank(owner);
    }
}