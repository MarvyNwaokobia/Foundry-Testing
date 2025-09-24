// SPDX-License-Identifier: SEE LICENSE IN LICENSE
pragma solidity ^0.8.26;

import  "forge-std/Test.sol";
import {StakingRewards, IERC20} from "src/Staking.sol";
import {MockERC20} from "test/MockERC20.sol";

contract StakingTest is Test {
    StakingRewards staking;
    MockERC20 stakingToken;
    MockERC20 rewardToken;

    address owner = makeAddr("owner");
    address bob = makeAddr("bob");
    address dso = makeAddr("dso");

    function setUp() public {
        vm.startPrank(owner);
        stakingToken = new MockERC20();
        rewardToken = new MockERC20();
        staking = new StakingRewards(address(stakingToken), address(rewardToken));
        vm.stopPrank();
    }

    function test_alwaysPass() public {
        assertEq(staking.owner(), owner, "Wrong owner set");
        assertEq(address(staking.stakingToken()), address(stakingToken), "Wrong staking token address");
        assertEq(address(staking.rewardsToken()), address(rewardToken), "Wrong reward token address");

        assertTrue(true);
    }

    function test_cannot_stake_amount0() public {
        deal(address(stakingToken), bob, 10e18);
        vm.startPrank(bob);
        IERC20(address(stakingToken)).approve(address(staking), type(uint256).max);

        vm.expectRevert("amount = 0");
        staking.stake(0);
        vm.stopPrank();
    }

    function test_can_stake_successfully() public {
        deal(address(stakingToken), bob, 10e18);
        vm.startPrank(bob);
        IERC20(address(stakingToken)).approve(address(staking), type(uint256).max);
        uint256 _totalSupplyBeforeStaking = staking.totalSupply();
        staking.stake(5e18);
        assertEq(staking.balanceOf(bob), 5e18, "Amounts do not match");
        assertEq(staking.totalSupply(), _totalSupplyBeforeStaking + 5e18, "totalsupply didnt update correctly");
        vm.stopPrank();
    }

    function test_cannot_withdraw_amount0() public {
        vm.prank(bob);
        vm.expectRevert("amount = 0");
        staking.withdraw(0);
    }

    function test_can_withdraw_deposited_amount() public {
        deal(address(stakingToken), bob, 10e18);
        vm.startPrank(bob);
        IERC20(address(stakingToken)).approve(address(staking), type(uint256).max);
        staking.stake(5e18);

        uint256 userStakebefore = staking.balanceOf(bob);
        uint256 totalSupplyBefore = staking.totalSupply();
        staking.withdraw(2e18);
        assertEq(staking.balanceOf(bob), userStakebefore - 2e18, "Balance didnt update correctly");
        assertLt(staking.totalSupply(), totalSupplyBefore, "total supply didnt update correctly");
        vm.stopPrank();
    }

    function test_notify_Rewards() public {
        vm.expectRevert("not authorized");
        staking.setRewardsDuration(1 weeks);

        vm.prank(owner);
        staking.setRewardsDuration(1 weeks);
        assertEq(staking.duration(), 1 weeks, "duration not updated correctly");
        console.log("current time", block.timestamp);
        vm.warp(block.timestamp + 200);
        deal(address(rewardToken), owner, 100 ether);
        vm.startPrank(owner); 
        IERC20(address(rewardToken)).transfer(address(staking), 100 ether);
        
        vm.expectRevert("reward rate = 0");
        staking.notifyRewardAmount(1);
    
        vm.expectRevert("reward amount > balance");
        staking.notifyRewardAmount(200 ether);

        staking.notifyRewardAmount(100 ether);
        assertEq(staking.rewardRate(), uint256(100 ether) / uint256(1 weeks));
        assertEq(staking.finishAt(), uint256(block.timestamp) + uint256(1 weeks));
        assertEq(staking.updatedAt(), block.timestamp);
    
        vm.expectRevert("reward duration not finished");
        staking.setRewardsDuration(1 weeks);
        vm.stopPrank();
    }

    function test_earned_rewards_single_user() public {
        deal(address(stakingToken), bob, 10e18);
        deal(address(rewardToken), address(staking), 1000e18);
        
        vm.prank(owner);
        staking.setRewardsDuration(1 weeks);
        
        vm.prank(owner);
        staking.notifyRewardAmount(1000e18);
        
        vm.startPrank(bob);
        IERC20(address(stakingToken)).approve(address(staking), type(uint256).max);
        staking.stake(10e18);
        
        vm.warp(block.timestamp + 1 days);
        
        uint256 earned = staking.earned(bob);
        assertGt(earned, 0, "Should have earned rewards");
        
        uint256 expectedReward = (1000e18 * uint256(1 days)) / uint256(1 weeks);
        assertApproxEqRel(earned, expectedReward, 0.01e18);
        vm.stopPrank();
    }

    function test_getReward_functionality() public {
        deal(address(stakingToken), bob, 10e18);
        deal(address(rewardToken), address(staking), 1000e18);
        
        vm.prank(owner);
        staking.setRewardsDuration(1 weeks);
        
        vm.prank(owner);
        staking.notifyRewardAmount(1000e18);
        
        vm.startPrank(bob);
        IERC20(address(stakingToken)).approve(address(staking), type(uint256).max);
        staking.stake(10e18);
        
        vm.warp(block.timestamp + 1 days);
        
        uint256 earnedBefore = staking.earned(bob);
        uint256 balanceBefore = rewardToken.balanceOf(bob);
        
        staking.getReward();
        
        assertEq(staking.rewards(bob), 0, "Rewards should be reset to 0");
        assertGt(rewardToken.balanceOf(bob), balanceBefore, "Should receive reward tokens");
        vm.stopPrank();
    }

    function test_multiple_users_rewards() public {
        deal(address(stakingToken), bob, 10e18);
        deal(address(stakingToken), dso, 20e18);
        deal(address(rewardToken), address(staking), 1000e18);
        
        vm.prank(owner);
        staking.setRewardsDuration(1 weeks);
        
        vm.prank(owner);
        staking.notifyRewardAmount(1000e18);
        
        vm.startPrank(bob);
        IERC20(address(stakingToken)).approve(address(staking), type(uint256).max);
        staking.stake(10e18);
        vm.stopPrank();
        
        vm.startPrank(dso);
        IERC20(address(stakingToken)).approve(address(staking), type(uint256).max);
        staking.stake(20e18);
        vm.stopPrank();
        
        vm.warp(block.timestamp + 1 days);
        
        uint256 bobEarned = staking.earned(bob);
        uint256 dsoEarned = staking.earned(dso);
        
        assertGt(bobEarned, 0, "Bob should have earned rewards");
        assertGt(dsoEarned, 0, "DSO should have earned rewards");
        assertGt(dsoEarned, bobEarned, "DSO should have earned more than Bob");
    }

    function test_no_rewards_when_no_staking() public {
        rewardToken.mint(address(staking), 1000e18);

        vm.prank(owner);
        staking.setRewardsDuration(1 weeks);

        vm.prank(owner);
        staking.notifyRewardAmount(1000e18);

        vm.warp(block.timestamp + 1 days);

        assertEq(staking.earned(bob), 0, "Should not earn rewards without staking");
    }

    function test_withdraw_more_than_balance() public {
        deal(address(stakingToken), bob, 10e18);
        
        vm.startPrank(bob);
        IERC20(address(stakingToken)).approve(address(staking), type(uint256).max);
        staking.stake(5e18);
        
        vm.expectRevert();
        staking.withdraw(10e18);
        vm.stopPrank();
    }

    function test_reward_period_ends() public {
        deal(address(stakingToken), bob, 10e18);
        deal(address(rewardToken), address(staking), 1000e18);
        
        vm.prank(owner);
        staking.setRewardsDuration(1 weeks);
        
        vm.prank(owner);
        staking.notifyRewardAmount(1000e18);
        
        vm.startPrank(bob);
        IERC20(address(stakingToken)).approve(address(staking), type(uint256).max);
        staking.stake(10e18);
        vm.stopPrank();
        
        vm.warp(block.timestamp + 1 weeks);
        uint256 earnedAtEnd = staking.earned(bob);
        
        vm.warp(block.timestamp + 1 days);
        uint256 earnedAfter = staking.earned(bob);
        
        assertEq(earnedAtEnd, earnedAfter, "Rewards should not increase after period ends");
    }

    function test_rewardPerToken_with_zero_supply() public {
        deal(address(rewardToken), address(staking), 1000e18);
        
        vm.prank(owner);
        staking.setRewardsDuration(1 weeks);
        
        vm.prank(owner);
        staking.notifyRewardAmount(1000e18);
        
        uint256 rewardPerTokenBefore = staking.rewardPerToken();
        
        vm.warp(block.timestamp + 1 days);
        
        uint256 rewardPerTokenAfter = staking.rewardPerToken();
        
        assertEq(rewardPerTokenBefore, rewardPerTokenAfter, "Reward per token should not change with zero supply");
    }

    function test_lastTimeRewardApplicable() public {
        deal(address(rewardToken), address(staking), 1000e18);
    
        vm.prank(owner);
        staking.setRewardsDuration(1 weeks);
        
        vm.prank(owner);
        staking.notifyRewardAmount(1000e18);
        
        uint256 finishAt = staking.finishAt();
        
        assertEq(staking.lastTimeRewardApplicable(), block.timestamp);
        
        vm.warp(finishAt + 1 days);
        
        assertEq(staking.lastTimeRewardApplicable(), finishAt);
    }

    function test_reward_rate_updates_correctly() public {
        rewardToken.mint(address(staking), 2000e18);

        vm.startPrank(owner);
        staking.setRewardsDuration(1 weeks);
        staking.notifyRewardAmount(1000e18);
        
        uint256 firstRewardRate = staking.rewardRate();
        uint256 firstFinishAt = staking.finishAt();
        
        vm.warp(block.timestamp + 3 days);
        staking.notifyRewardAmount(500e18);
        
        uint256 secondRewardRate = staking.rewardRate();
        uint256 secondFinishAt = staking.finishAt();
        
        assertGt(secondRewardRate, firstRewardRate, "Second reward rate should be higher");
        assertGt(secondFinishAt, firstFinishAt, "Second finish time should be later");
        vm.stopPrank();
    }
}