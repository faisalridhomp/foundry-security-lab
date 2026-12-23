// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TestBase} from "./TestBase.sol";
import {VulnerablePayout, SafePayout, RejectingReceiver} from "../src/UncheckedCall.sol";

contract UncheckedCallTest is TestBase {
    /// PoC: the receiver rejects ETH, the send fails silently, the credit
    /// is already zeroed — the payout is lost and the ETH is stuck.
    function test_UncheckedCallLosesPayout() public {
        VulnerablePayout payout = new VulnerablePayout();
        RejectingReceiver receiver = new RejectingReceiver(payout);

        vm.deal(address(receiver), 1 ether);
        receiver.deposit(1 ether);
        assertEq(payout.credits(address(receiver)), 1 ether, "credit recorded");

        receiver.claim(); // does NOT revert despite the failed send

        assertEq(payout.credits(address(receiver)), 0, "credit wiped");
        assertEq(address(receiver).balance, 0, "receiver got nothing");
        assertEq(address(payout).balance, 1 ether, "ETH stuck in payout contract");
    }

    /// The fixed payout reverts on a failed send, so the credit survives.
    function test_CheckedCallPreservesCredit() public {
        SafePayout payout = new SafePayout();
        RejectingReceiver receiver = new RejectingReceiver(payout);

        vm.deal(address(receiver), 1 ether);
        receiver.deposit(1 ether);

        vm.expectRevert();
        receiver.claim();

        assertEq(payout.credits(address(receiver)), 1 ether, "credit preserved");
        assertEq(address(payout).balance, 1 ether, "ETH still backing the credit");
    }

    /// Honest receivers are paid normally by the fixed payout.
    function test_SafePayoutPaysHonestUser() public {
        SafePayout payout = new SafePayout();
        address user = address(0xBEEF);

        vm.deal(user, 2 ether);
        vm.prank(user);
        payout.deposit{value: 2 ether}();

        vm.prank(user);
        payout.payout();

        assertEq(user.balance, 2 ether, "user paid back");
        assertEq(payout.credits(user), 0, "credit cleared");
    }
}
