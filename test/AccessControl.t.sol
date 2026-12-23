// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TestBase} from "./TestBase.sol";
import {VulnerableTreasury, SafeTreasury} from "../src/AccessControl.sol";

contract AccessControlTest is TestBase {
    address internal stranger = address(0xBAD);

    /// PoC: a random stranger empties the vulnerable treasury.
    function test_StrangerDrainsVulnerableTreasury() public {
        VulnerableTreasury treasury = new VulnerableTreasury();
        vm.deal(address(treasury), 10 ether);

        vm.prank(stranger);
        treasury.withdrawAll(payable(stranger));

        assertEq(address(treasury).balance, 0, "treasury should be drained");
        assertEq(stranger.balance, 10 ether, "stranger took everything");
    }

    /// The fixed treasury rejects non-owners and still serves the owner.
    function test_SafeTreasuryOnlyOwnerWithdraws() public {
        SafeTreasury treasury = new SafeTreasury(); // owner = this test contract
        vm.deal(address(treasury), 10 ether);

        vm.prank(stranger);
        vm.expectRevert();
        treasury.withdrawAll(payable(stranger));
        assertEq(address(treasury).balance, 10 ether, "funds must remain");

        address payable recipient = payable(address(0xCAFE));
        treasury.withdrawAll(recipient);
        assertEq(recipient.balance, 10 ether, "owner withdrawal works");
        assertEq(address(treasury).balance, 0, "treasury empty after owner withdrawal");
    }

    /// Ownership transfer is also owner-only and takes effect immediately.
    function test_SafeTreasuryOwnershipTransfer() public {
        SafeTreasury treasury = new SafeTreasury();
        address newOwner = address(0xA11CE);

        vm.prank(stranger);
        vm.expectRevert();
        treasury.transferOwnership(newOwner);

        treasury.transferOwnership(newOwner);
        assertEq(treasury.owner(), newOwner, "owner updated");

        vm.deal(address(treasury), 1 ether);
        vm.expectRevert(); // old owner (this contract) no longer authorized
        treasury.withdrawAll(payable(address(this)));
    }
}
