// SPDX-License-Identifier: SEE LICENSE IN LICENSE
pragma solidity ^0.8.26;

import "forge-std/Script.sol";
import {StakingRewards} from "src/Staking.sol";
import {MockERC20} from "test/MockErc20.sol";

contract DeployScript is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        MockERC20 stakingToken = new MockERC20();
        MockERC20 rewardToken = new MockERC20();
        
        StakingRewards staking = new StakingRewards(
            address(stakingToken), 
            address(rewardToken)
        );
        
        vm.stopBroadcast();
        
        console.log("StakingToken deployed at:", address(stakingToken));
        console.log("RewardToken deployed at:", address(rewardToken));
        console.log("StakingRewards deployed at:", address(staking));
    }
}