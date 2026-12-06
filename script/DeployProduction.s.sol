// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;
import {UsdcAddresses} from "./UsdcAddresses.sol";
import {GuaranteeEscrow} from "../src/GuaranteeEscrow.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";

interface ProductionVm {
    function startBroadcast() external;
    function stopBroadcast() external;
    function envAddress(string calldata) external returns(address);
    function envUint(string calldata) external returns(uint256);
}

/// @notice Deployment only. No owner powers are added to the escrow.
contract DeployProduction {
    ProductionVm constant vm = ProductionVm(address(uint160(uint256(keccak256("hevm cheat code")))));
    function expectedChain() internal virtual returns(uint256) { return vm.envUint("ESCROW_CHAIN_ID"); }
    function tokenAddress() internal virtual returns(address) { return vm.envAddress("ESCROW_TOKEN_ADDRESS"); }
    function feeRecipient() internal virtual returns(address) { return vm.envAddress("FEE_RECIPIENT"); }
    function run() external returns (GuaranteeEscrow escrow) {
        require(block.chainid == 1 || block.chainid == 8453 || block.chainid == 42161 || block.chainid == 10 || block.chainid == 59144 || block.chainid == 143 || block.chainid == 137 || block.chainid == 43114 || block.chainid == 999, "UNSUPPORTED PRODUCTION NETWORK");
        require(expectedChain() == block.chainid, "CHAIN ID MISMATCH");
        address token = tokenAddress();
        require(token == UsdcAddresses.token(block.chainid), "OFFICIAL USDC REQUIRED");
        address recipient = feeRecipient();
        require(token.code.length > 0 && recipient != address(0) && recipient != token, "INVALID ADDRESSES");
        require(IERC20Metadata(token).decimals() == 6, "SIX DECIMAL TOKEN REQUIRED");
        vm.startBroadcast();
        escrow = new GuaranteeEscrow(IERC20(token), 150, recipient);
        vm.stopBroadcast();
    }
}
