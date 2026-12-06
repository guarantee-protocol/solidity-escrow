// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;
import {MockUSDC} from "../src/MockUSDC.sol";
import {DeployVm} from "./Deploy.s.sol";
contract Faucet {
    DeployVm constant vm = DeployVm(address(uint160(uint256(keccak256("hevm cheat code")))));
    function run() external {
        require(block.chainid == 31337 || block.chainid == 11155111, "TEST NETWORK ONLY");
        MockUSDC token = MockUSDC(vm.envAddress("TEST_TOKEN_ADDRESS"));
        vm.startBroadcast(); token.faucet(); vm.stopBroadcast();
    }
}
