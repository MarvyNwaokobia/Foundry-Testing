// SPDX-License-Identifier: SEE LICENSE IN LICENSE
pragma solidity ^0.8.26;

import "forge-std/Script.sol";
import {StakingRewards, IERC20} from "src/Staking.sol";
import {MockERC20} from "test/MockErc20.sol";

contract InteractScript is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address stakingAddress = vm.envAddress("STAKING_ADDRESS");
        address stakingTokenAddress = vm.envAddress("STAKING_TOKEN_ADDRESS");
        address rewardTokenAddress = vm.envAddress("REWARD_TOKEN_ADDRESS");
        
        vm.startBroadcast(deployerPrivateKey);
        
        StakingRewards staking = StakingRewards(stakingAddress);
        MockERC20 stakingToken = MockERC20(stakingTokenAddress);
        MockERC20 rewardToken = MockERC20(rewardTokenAddress);
        
        staking.setRewardsDuration(7 days);
        
        rewardToken.mint(stakingAddress, 1000 ether);
        staking.notifyRewardAmount(1000 ether);
        
        stakingToken.mint(msg.sender, 100 ether);
        
        vm.stopBroadcast();
        
        console.log("Rewards setup complete");
        console.log("Reward duration:", staking.duration());
        console.log("Reward rate:", staking.rewardRate());
    }
}