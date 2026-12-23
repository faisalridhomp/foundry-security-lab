// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Minimal shared interface so one receiver can target both payouts.
interface IPayout {
    function deposit() external payable;
    function payout() external;
    function credits(address user) external view returns (uint256);
}

/// @title VulnerablePayout
/// @notice INTENTIONALLY VULNERABLE — for education / PoC only. Do not deploy.
/// @dev Bug: the return value of the low-level `call` is ignored. If the
///      receiver rejects ETH, the credit has already been zeroed and the
///      user silently loses their payout while the ETH stays locked here.
contract VulnerablePayout is IPayout {
    mapping(address => uint256) public credits;

    function deposit() external payable {
        require(msg.value > 0, "zero deposit");
        credits[msg.sender] += msg.value;
    }

    function payout() external {
        uint256 amount = credits[msg.sender];
        require(amount > 0, "nothing to pay out");
        credits[msg.sender] = 0;

        // BUG: success flag discarded — a failed send looks like success.
        msg.sender.call{value: amount}("");
    }
}

/// @title SafePayout
/// @notice Fixed version: a failed send reverts, restoring the credit.
contract SafePayout is IPayout {
    mapping(address => uint256) public credits;

    function deposit() external payable {
        require(msg.value > 0, "zero deposit");
        credits[msg.sender] += msg.value;
    }

    function payout() external {
        uint256 amount = credits[msg.sender];
        require(amount > 0, "nothing to pay out");
        credits[msg.sender] = 0;

        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "payout failed");
    }
}

/// @title RejectingReceiver
/// @notice A contract that deposits into a payout contract but always
///         rejects incoming ETH, exposing the unchecked-call bug.
contract RejectingReceiver {
    IPayout public immutable payoutContract;

    constructor(IPayout _payoutContract) {
        payoutContract = _payoutContract;
    }

    function deposit(uint256 amount) external {
        payoutContract.deposit{value: amount}();
    }

    function claim() external {
        payoutContract.payout();
    }

    receive() external payable {
        revert("no ETH accepted");
    }
}
