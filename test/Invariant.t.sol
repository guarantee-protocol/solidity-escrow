// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;
import {GuaranteeEscrowTest, Vm} from "./GuaranteeEscrow.t.sol";
import {GuaranteeEscrow} from "../src/GuaranteeEscrow.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
contract Handler {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    GuaranteeEscrow public e; MockUSDC public t;
    constructor(GuaranteeEscrow e_, MockUSDC t_) { e=e_;t=t_; }
    function exercise(uint96 raw, uint8 path) external {
        uint256 amount = uint256(raw)%1000e6+1000000;
        vm.startPrank(address(1));t.faucet();t.approve(address(e),type(uint256).max);
        uint256 id=e.createDeal(GuaranteeEscrow.Terms(address(2),amount,uint64(block.timestamp+100),uint64(block.timestamp+200),100,keccak256("terms")));
        vm.stopPrank();vm.prank(address(2));e.acceptDeal(id);vm.prank(address(1));e.fund(id);
        if(path%3==0){vm.warp(block.timestamp+200);e.refundAfterMissedDeadline(id);}
        else if(path%3==1){vm.prank(address(2));e.submitDelivery(id,keccak256("delivery"));vm.warp(block.timestamp+100);e.claimAfterReview(id);}
        else{vm.prank(address(1));e.mutualCancel(id);vm.prank(address(2));e.mutualCancel(id);}
        require(e.getDeal(id).state==GuaranteeEscrow.State.Closed);
        (bool repeat,)=address(e).call(abi.encodeCall(e.claimAfterReview,(id)));require(!repeat);
        for(uint160 a=1;a<=5;a++){if(e.claimable(address(a))>0){vm.prank(address(a));e.withdraw();}}
    }
}
contract EscrowInvariantTest is GuaranteeEscrowTest {
    Handler handler;
    function setUp() public override {super.setUp();handler=new Handler(e,t);}
    function targetContracts() public view returns(address[] memory targets){targets=new address[](1);targets[0]=address(handler);}
    function invariantSolvent() public view { require(e.locked() + e.totalClaimable() <= t.balanceOf(address(e))); }
    function invariantNoOutsiderCredit() public view { require(e.claimable(address(0xBAD)) == 0); }
}
