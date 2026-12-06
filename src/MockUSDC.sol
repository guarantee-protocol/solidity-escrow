// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
contract MockUSDC is ERC20 {
    constructor() ERC20("Guarantee TEST USDC", "tUSDC") {}
    function decimals() public pure override returns (uint8) { return 6; }
    /// @notice Public test faucet. This token has no monetary value.
    function faucet() external { _mint(msg.sender, 10000 * 10 ** 6); }
}
