// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TestBase} from "./TestBase.sol";
import {VulnerableTxOriginWallet, SafeWallet, PhishingAttacker} from "../src/TxOrigin.sol";

contract TxOriginTest is TestBase {
    address internal owner = address(0xA11CE);
    address payable internal loot = payable(address(0xBAD));

    /// PoC: the owner is tricked into calling the phishing contract.
    /// `msg.sender` at the wallet is the attacker contract, but
    /// `tx.origin` is the owner, so the vulnerable check passes.
    function test_TxOriginPhishingDrainsVulnerableWallet() public {
        VulnerableTxOriginWallet wallet = new VulnerableTxOriginWallet(owner);
        PhishingAttacker attacker = new PhishingAttacker(wallet, loot);
        vm.deal(address(wallet), 3 ether);

        // Next call: msg.sender = owner, tx.origin = owner (owner signs the tx
        // that calls attacker.trick()).
        vm.prank(owner, owner);
        attacker.trick();

        assertEq(address(wallet).balance, 0, "wallet should be drained");
        assertEq(loot.balance, 3 ether, "loot received the funds");
    }

    /// Same trick against the msg.sender wallet reverts: the immediate
    /// caller is the phishing contract, not the owner.
    function test_TxOriginPhishingFailsOnSafeWallet() public {
        SafeWallet wallet = new SafeWallet(owner);
        PhishingAttacker attacker = new PhishingAttacker(wallet, loot);
        vm.deal(address(wallet), 3 ether);

        vm.prank(owner, owner);
        vm.expectRevert();
        attacker.trick();

        assertEq(address(wallet).balance, 3 ether, "funds must remain");
        assertEq(loot.balance, 0, "loot got nothing");
    }

    /// The owner calling the safe wallet directly still works.
    function test_SafeWalletOwnerDirectTransfer() public {
        SafeWallet wallet = new SafeWallet(owner);
        vm.deal(address(wallet), 3 ether);

        vm.prank(owner);
        wallet.transfer(loot, 1 ether);

        assertEq(loot.balance, 1 ether, "owner transfer works");
        assertEq(address(wallet).balance, 2 ether, "remainder stays");
    }
}
