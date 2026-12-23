// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Minimal hand-written cheatcode interface.
/// @dev This lab has zero external dependencies (no forge-std). Only the
///      cheatcodes actually used by the tests are declared here, bound to
///      Foundry's well-known cheatcode address.
interface Vm {
    /// @dev Sets `msg.sender` for the next call.
    function prank(address msgSender) external;
    /// @dev Sets `msg.sender` and `tx.origin` for the next call.
    function prank(address msgSender, address txOrigin) external;
    /// @dev Sets an address's ETH balance.
    function deal(address account, uint256 newBalance) external;
    /// @dev Expects the next call to revert (any reason).
    function expectRevert() external;
    /// @dev Discards a fuzz input that does not satisfy the condition.
    function assume(bool condition) external;
}

/// @notice Tiny assertion helpers so tests need no external test library.
///         A failed assertion reverts, which Foundry reports as a test failure.
abstract contract TestBase {
    Vm internal constant vm = Vm(0x7109709ECfa91a80626fF3989D68f67F5b1DD12D);

    function assertEq(uint256 actual, uint256 expected, string memory message) internal pure {
        require(actual == expected, message);
    }

    function assertEq(address actual, address expected, string memory message) internal pure {
        require(actual == expected, message);
    }

    function assertTrue(bool condition, string memory message) internal pure {
        require(condition, message);
    }
}
