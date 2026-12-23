// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title VulnerableTreasury
/// @notice INTENTIONALLY VULNERABLE — for education / PoC only. Do not deploy.
/// @dev Bug: `withdrawAll` has no access control at all. Anyone can call it
///      and send the whole treasury balance to themselves.
contract VulnerableTreasury {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    receive() external payable {}

    function withdrawAll(address payable to) external {
        // BUG: missing `require(msg.sender == owner)`.
        (bool ok,) = to.call{value: address(this).balance}("");
        require(ok, "transfer failed");
    }
}

/// @title SafeTreasury
/// @notice Fixed version: withdrawals and ownership changes are owner-only.
contract SafeTreasury {
    address public owner;

    event Withdrawn(address indexed to, uint256 amount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    receive() external payable {}

    function withdrawAll(address payable to) external onlyOwner {
        uint256 amount = address(this).balance;
        (bool ok,) = to.call{value: amount}("");
        require(ok, "transfer failed");
        emit Withdrawn(to, amount);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "zero address");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }
}
