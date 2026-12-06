// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;
import {GuaranteeEscrow} from "../src/GuaranteeEscrow.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
interface Vm {function prank(address) external; function startPrank(address) external; function stopPrank() external; function warp(uint256) external; function expectRevert() external;}
contract GuaranteeEscrowTest {
 Vm constant vm=Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
 GuaranteeEscrow e; MockUSDC t;
 address constant CLIENT=address(1); address constant PROVIDER=address(2); address constant TREASURY=address(5);
 function setUp() public virtual {vm.warp(1000);t=new MockUSDC();e=new GuaranteeEscrow(t,150,TREASURY);vm.startPrank(CLIENT);t.faucet();t.approve(address(e),type(uint256).max);vm.stopPrank();}
 function create(uint256 amount) internal returns(uint256 id){vm.prank(CLIENT);id=e.createDeal(GuaranteeEscrow.Terms(PROVIDER,amount,2000,3000,100,keccak256("terms")));}
 function funded(uint256 amount) internal returns(uint256 id){id=create(amount);vm.prank(PROVIDER);e.acceptDeal(id);vm.prank(CLIENT);e.fund(id);}
 function submit(uint256 id) internal {vm.prank(PROVIDER);e.submitDelivery(id,keccak256("result"));}
 function testCreateFreeWithoutAllowance() public {vm.prank(CLIENT);t.approve(address(e),0);create(1000e6);require(e.totalClaimable()==0 && t.balanceOf(address(e))==0);}
 function testMinimum() public {vm.expectRevert();create(999999);create(1e6);}
 function testAcceptanceRequiredAndAuthorized() public {uint256 id=create(1e6);vm.expectRevert();vm.prank(CLIENT);e.fund(id);vm.expectRevert();e.acceptDeal(id);vm.prank(PROVIDER);e.acceptDeal(id);vm.expectRevert();vm.prank(PROVIDER);e.acceptDeal(id);}
 function testPayoutAndSeparateWithdrawal() public {uint256 id=funded(1000e6);submit(id);vm.prank(CLIENT);e.approve(id);require(e.claimable(PROVIDER)==990e6 && e.claimable(TREASURY)==10e6 && t.balanceOf(PROVIDER)==0);vm.prank(PROVIDER);e.withdraw();vm.prank(TREASURY);e.withdraw();require(t.balanceOf(PROVIDER)==990e6 && t.balanceOf(address(e))==0);vm.expectRevert();vm.prank(PROVIDER);e.withdraw();}
 function testRefundBoundary() public {uint256 id=funded(1000e6);vm.warp(2999);vm.expectRevert();e.refundAfterMissedDeadline(id);vm.warp(3000);e.refundAfterMissedDeadline(id);require(e.claimable(CLIENT)==990e6 && e.claimable(TREASURY)==10e6);}
 function testReviewBoundaryAndNoLateRefund() public {uint256 id=funded(1e6);submit(id);vm.warp(1099);vm.expectRevert();e.claimAfterReview(id);vm.warp(1100);e.claimAfterReview(id);require(e.claimable(PROVIDER)==985000 && e.claimable(TREASURY)==15000);vm.expectRevert();e.refundAfterMissedDeadline(id);}
 function testCancellationInReview() public {uint256 id=funded(1000e6);submit(id);vm.prank(CLIENT);e.mutualCancel(id);require(e.locked()==1000e6);vm.expectRevert();vm.prank(CLIENT);e.mutualCancel(id);vm.prank(PROVIDER);e.mutualCancel(id);require(e.claimable(CLIENT)==990e6 && e.claimable(TREASURY)==10e6);vm.expectRevert();e.claimAfterReview(id);}
 function testOutsiderCannotCancelOrSubmit() public {uint256 id=funded(1e6);vm.expectRevert();e.mutualCancel(id);vm.expectRevert();e.submitDelivery(id,keccak256("bad"));}
 function testNoBusinessMaximum() public {create(1000000000e6);require(e.settlementFee(type(uint256).max)==10e6);}
 function testFundingAndDeliveryDeadlines() public {uint256 id=create(1e6);vm.prank(PROVIDER);e.acceptDeal(id);vm.warp(2000);vm.expectRevert();vm.prank(CLIENT);e.fund(id);}
 function testRepeatedFunding() public {uint256 id=funded(1e6);vm.expectRevert();vm.prank(CLIENT);e.fund(id);}
 function testFuzzConservation(uint96 raw,bool refund) public {uint256 amount=uint256(raw)%8000e6+1e6;uint256 id=funded(amount);if(refund){vm.warp(3000);e.refundAfterMissedDeadline(id);}else{submit(id);vm.prank(CLIENT);e.approve(id);}require(e.claimable(CLIENT)+e.claimable(PROVIDER)+e.claimable(TREASURY)==amount);require(e.locked()==0 && e.totalClaimable()==t.balanceOf(address(e)));}
}
