// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;
// Circle: https://developers.circle.com/stablecoins/usdc-contract-addresses (2026-12-04)
library UsdcAddresses {
 function token(uint256 id) internal pure returns(address) {
  if(id==1) return 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
  if(id==8453) return 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
  if(id==42161) return 0xaf88d065e77c8cC2239327C5EDb3A432268e5831;
  if(id==10) return 0x0b2C639c533813f4Aa9D7837CAf62653d097Ff85;
  if(id==59144) return 0x176211869cA2b568f2A7D4EE941E073a821EE1ff;
  if(id==143) return 0x754704Bc059F8C67012fEd69BC8A327a5aafb603;
  if(id==137) return 0x3c499c542cEF5E3811e1192ce70d8cC03d5c3359;
  if(id==999) return 0xb88339CB7199b77E23DB6E890353E22632Ba630f;
  if(id==43114) return 0xB97EF9Ef8734C71904D8002F8b6Bc66Dd9c48a6E;
  revert("NATIVE USDC NOT CONFIGURED");
 }
}
