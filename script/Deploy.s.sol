// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;
import {GuaranteeEscrow} from "../src/GuaranteeEscrow.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
interface DeployVm { function startBroadcast() external; function stopBroadcast() external; function envAddress(string calldata) external returns(address); }
contract Deploy {
    DeployVm constant vm = DeployVm(address(uint160(uint256(keccak256("hevm cheat code")))));
    function feeRecipient() internal virtual returns(address) { return vm.envAddress("FEE_RECIPIENT"); }
    function run() external returns(MockUSDC token, GuaranteeEscrow escrow) {
        require(block.chainid == 31337 || block.chainid == 11155111 || block.chainid == 84532 || block.chainid == 421614 || block.chainid == 11155420 || block.chainid == 59141 || block.chainid == 10143 || block.chainid == 80002 || block.chainid == 97 || block.chainid == 43113 || block.chainid == 998, "TEST NETWORK ONLY");
        address recipient = feeRecipient();
        vm.startBroadcast();
        token = new MockUSDC(); escrow = new GuaranteeEscrow(token, 150, recipient);
        vm.stopBroadcast();
    }
}
