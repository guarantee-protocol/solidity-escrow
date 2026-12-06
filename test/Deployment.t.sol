// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;
import {UsdcAddresses} from "../script/UsdcAddresses.sol";
import {DeployProduction} from "../script/DeployProduction.s.sol";
import {Deploy} from "../script/Deploy.s.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {GuaranteeEscrow} from "../src/GuaranteeEscrow.sol";

interface DeploymentVm {
    function chainId(uint256) external;
    function etch(address,bytes calldata) external;
    function expectRevert() external;
}
contract ProductionHarness is DeployProduction {
    uint256 public selectedChain;
    address public selectedToken;
    address public selectedRecipient = address(5);
    function configure(uint256 chain,address token,address recipient) external { selectedChain=chain;selectedToken=token;selectedRecipient=recipient; }
    function expectedChain() internal view override returns(uint256){return selectedChain;}
    function tokenAddress() internal view override returns(address){return selectedToken;}
    function feeRecipient() internal view override returns(address){return selectedRecipient;}
}
contract TestHarness is Deploy {
    function feeRecipient() internal pure override returns(address){return address(5);}
}
contract DeploymentTest {
    DeploymentVm constant vm=DeploymentVm(address(uint160(uint256(keccak256("hevm cheat code")))));
    ProductionHarness script;
    MockUSDC token;
    function envChain(uint256 id) internal { script.configure(id,address(token),address(5)); }
    function setUp() public { script=new ProductionHarness();token=new MockUSDC(); }
    function testProductionDeploymentOnAllSupportedChainIds() public {
        uint256[9] memory ids=[uint256(1),8453,42161,10,59144,143,137,43114,999];
        for(uint256 i;i<ids.length;i++){
            vm.chainId(ids[i]);address official=UsdcAddresses.token(ids[i]);vm.etch(official,address(token).code);script.configure(ids[i],official,address(5));
            GuaranteeEscrow escrow=script.run();
            require(escrow.feeBps()==150 && escrow.feeRecipient()==address(5) && address(escrow.token())==official);
        }
    }
    function testProductionRejectsTestnet() public {
        vm.chainId(11155111);envChain(11155111);vm.expectRevert();script.run();
    }
    function testProductionRejectsWrongExpectedChain() public {
        vm.chainId(8453);envChain(1);vm.expectRevert();script.run();
    }
    function testProductionRejectsZeroRecipient() public {
        vm.chainId(8453);envChain(8453);address official=UsdcAddresses.token(8453);vm.etch(official,address(token).code);script.configure(8453,official,address(0));vm.expectRevert();script.run();
    }
    function testProductionRejectsTokenWithoutCode() public {
        vm.chainId(8453);envChain(8453);script.configure(8453,address(6),address(5));vm.expectRevert();script.run();
    }
    function testTestScriptRejectsMainnet() public {
        vm.chainId(8453);TestHarness testScript=new TestHarness();vm.expectRevert();testScript.run();
    }
    function testTestDeploymentOnAllSupportedChainIds() public {
        uint256[11] memory ids=[uint256(31337),11155111,84532,421614,11155420,59141,10143,80002,97,43113,998];
        TestHarness testScript=new TestHarness();
        for(uint256 i;i<ids.length;i++){
            vm.chainId(ids[i]);(MockUSDC t,GuaranteeEscrow escrow)=testScript.run();
            require(escrow.feeBps()==150 && address(escrow.token())==address(t));
        }
    }
 function testRejectsFakeSixDecimalToken() public {vm.chainId(8453);envChain(8453);vm.expectRevert();script.run();}
 function testRejectsBNBProduction() public {vm.chainId(56);envChain(56);vm.expectRevert();script.run();}
}
