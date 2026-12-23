// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TestBase} from "./TestBase.sol";
import {VulnerableVault, SafeVault, ReentrancyAttacker} from "../src/Reentrancy.sol";

contract ReentrancyTest is TestBase {
    address internal victim = address(0xBEEF);

    /// PoC: attacker deposits 1 ETH and drains the victim's 5 ETH too.
    function test_ReentrancyDrainsVulnerableVault() public {
        VulnerableVault vault = new VulnerableVault();
        ReentrancyAttacker attacker = new ReentrancyAttacker(vault);

        vm.deal(victim, 5 ether);
        vm.prank(victim);
        vault.deposit{value: 5 ether}();

        vm.deal(address(attacker), 1 ether);
        attacker.attack(1 ether);

        assertEq(address(vault).balance, 0, "vault should be drained");
        assertEq(address(attacker).balance, 6 ether, "attacker took victim funds");
    }

    /// Same attack against the fixed vault reverts and funds stay put.
    function test_ReentrancyFailsOnSafeVault() public {
        SafeVault vault = new SafeVault();
        ReentrancyAttacker attacker = new ReentrancyAttacker(vault);

        vm.deal(victim, 5 ether);
        vm.prank(victim);
        vault.deposit{value: 5 ether}();

        vm.deal(address(attacker), 1 ether);
        vm.expectRevert();
        attacker.attack(1 ether);

        assertEq(address(vault).balance, 5 ether, "victim funds must remain");
        assertEq(vault.balances(victim), 5 ether, "victim credit must remain");
        assertEq(address(attacker).balance, 1 ether, "attacker keeps only its own ETH");
    }

    /// Honest users can still deposit and withdraw from the fixed vault.
    function test_SafeVaultHonestWithdraw() public {
        SafeVault vault = new SafeVault();

        vm.deal(victim, 2 ether);
        vm.prank(victim);
        vault.deposit{value: 2 ether}();

        vm.prank(victim);
        vault.withdraw();

        assertEq(victim.balance, 2 ether, "victim got funds back");
        assertEq(address(vault).balance, 0, "vault empty after withdraw");
        assertEq(vault.balances(victim), 0, "credit cleared");
    }
}
