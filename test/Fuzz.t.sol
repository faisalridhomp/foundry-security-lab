// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TestBase} from "./TestBase.sol";
import {SafeVault} from "../src/Reentrancy.sol";
import {SafeTreasury} from "../src/AccessControl.sol";

contract FuzzTest is TestBase {
    address internal user = address(0xBEEF);

    /// Fuzz: for any deposit amount (bounded to 1 wei .. 100 ETH), a full
    /// deposit -> withdraw round-trip on SafeVault is value-preserving:
    /// the user ends with exactly what they started with and the vault
    /// holds nothing and owes nothing.
    function testFuzz_SafeVaultRoundTripPreservesValue(uint256 amount) public {
        amount = 1 + (amount % 100 ether);

        SafeVault vault = new SafeVault();
        vm.deal(user, amount);

        vm.prank(user);
        vault.deposit{value: amount}();
        assertEq(vault.balances(user), amount, "credit equals deposit");
        assertEq(address(vault).balance, amount, "vault holds the deposit");

        vm.prank(user);
        vault.withdraw();

        assertEq(user.balance, amount, "user made whole");
        assertEq(address(vault).balance, 0, "vault empty");
        assertEq(vault.balances(user), 0, "no credit left");
    }

    /// Fuzz: no caller other than the owner can ever withdraw from
    /// SafeTreasury, whatever address the fuzzer picks.
    function testFuzz_NonOwnerCanNeverWithdraw(address caller) public {
        SafeTreasury treasury = new SafeTreasury(); // owner = this test contract
        vm.assume(caller != address(this));
        vm.deal(address(treasury), 10 ether);

        vm.prank(caller);
        vm.expectRevert();
        treasury.withdrawAll(payable(caller));

        assertEq(address(treasury).balance, 10 ether, "funds must remain");
    }
}
