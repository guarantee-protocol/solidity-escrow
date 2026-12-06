// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;
import {GuaranteeEscrowTest} from "./GuaranteeEscrow.t.sol";
contract FeePolicyTest is GuaranteeEscrowTest {
 function testCapBoundaries() public view {require(e.settlementFee(666666666)==9999999);require(e.settlementFee(666666667)==10e6);require(e.settlementFee(0)==0);}
 function testOneCancellationVoteDoesNotStopPayout() public {uint256 id=funded(1000e6);submit(id);vm.prank(CLIENT);e.mutualCancel(id);vm.warp(1100);e.claimAfterReview(id);require(e.claimable(PROVIDER)==990e6);}
 function testFuzzFeeOnEveryOutcome(uint96 raw,uint8 route) public {
 uint256 amount=uint256(raw)%8000e6+1e6;uint256 id=funded(amount);
 uint256 fee=e.settlementFee(amount);uint8 outcome=route%4;
 if(outcome==0){submit(id);vm.prank(CLIENT);e.approve(id);}
 else if(outcome==1){submit(id);vm.warp(1100);e.claimAfterReview(id);}
 else if(outcome==2){vm.warp(3000);e.refundAfterMissedDeadline(id);}
 else{vm.prank(CLIENT);e.mutualCancel(id);vm.prank(PROVIDER);e.mutualCancel(id);}
 require(e.claimable(TREASURY)==fee);
 require(e.claimable(outcome<2?PROVIDER:CLIENT)==amount-fee);
 require(e.claimable(outcome<2?CLIENT:PROVIDER)==0);
 vm.prank(outcome<2?PROVIDER:CLIENT);e.withdraw();vm.prank(TREASURY);e.withdraw();
 require(t.balanceOf(address(e))==0 && e.totalClaimable()==0);
 vm.expectRevert();e.claimAfterReview(id);
 }
 function testInterleavedDealsAndWithdrawals() public {
 uint256 a=funded(100e6);uint256 b=funded(1000e6);uint256 c=funded(1e6);
 submit(a);submit(c);vm.prank(CLIENT);e.mutualCancel(b);
 vm.prank(CLIENT);e.approve(a);require(e.locked()==1001e6);
 vm.prank(TREASURY);e.withdraw();require(t.balanceOf(TREASURY)==1500000);
 vm.prank(PROVIDER);e.mutualCancel(b);require(e.locked()==1e6);
 vm.prank(CLIENT);e.withdraw();require(e.claimable(PROVIDER)==98500000);
 vm.warp(1100);e.claimAfterReview(c);
 require(e.claimable(PROVIDER)==99485000 && e.claimable(TREASURY)==10015000);
 vm.prank(PROVIDER);e.withdraw();vm.prank(TREASURY);e.withdraw();
 require(e.locked()==0 && e.totalClaimable()==0 && t.balanceOf(address(e))==0);
 vm.expectRevert();e.refundAfterMissedDeadline(b);
 }
 function testMinimumRefundAndWithdrawalNoSecondFee() public {
 uint256 id=funded(1e6);vm.warp(3000);e.refundAfterMissedDeadline(id);
 require(e.claimable(CLIENT)==985000 && e.claimable(TREASURY)==15000);
 uint256 beforeBalance=t.balanceOf(CLIENT);vm.prank(CLIENT);e.withdraw();
 require(t.balanceOf(CLIENT)-beforeBalance==985000 && e.claimable(TREASURY)==15000);
 }
}
