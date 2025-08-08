// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.27;

import "forge-std/Test.sol";
import "../src/CrowdFund.sol";

contract CrowdFundTest is Test {
    CrowdFund public fund;
    address owner;
    address user1;
    address user2;

    uint goal = 5 ether;
    uint deadline = 7 days;

    event ContributionReceived(address indexed contributor, uint256 amount);
    event FundsWithdrawn(address indexed owner, uint256 totalRaised);
    event RefundIssued(address indexed backer, uint256 amountRefunded);

    function setUp() public {
        owner = address(this);
        user1 = vm.addr(1);
        user2 = vm.addr(2);

        fund = new CrowdFund(goal, deadline);

        vm.deal(user1, 10 ether);
        vm.deal(user2, 10 ether);
    }

    function testContribute() public {
        vm.prank(user1);
        vm.expectEmit(true, false, false, true);
        emit ContributionReceived(user1, 1 ether);
        fund.contribute{value: 1 ether}();

        assertEq(fund.getContribution(user1), 1 ether);
        assertEq(address(fund).balance, 1 ether);
    }

    function testRevertZeroContribution() public {
        vm.prank(user1);
        vm.expectRevert(CrowdFund.NoContribution.selector);
        fund.contribute{value: 0 ether}();
    }

    function testRevertAfterDeadlineContribution() public {
        vm.warp(block.timestamp + deadline + 1);
        vm.prank(user1);
        vm.expectRevert(CrowdFund.TooLate.selector);
        fund.contribute{value: 1 ether}();
    }

function testWithdrawSuccess() public {
    vm.prank(user1);
    fund.contribute{value: 3 ether}();
    vm.prank(user2);
    fund.contribute{value: 2 ether}();

    vm.warp(block.timestamp + deadline + 1);

    vm.expectEmit(true, false, false, true);
    emit FundsWithdrawn(owner, 5 ether);

    vm.prank(owner);
    uint balanceBefore = owner.balance;
    fund.withdraw();
    uint balanceAfter = owner.balance;

    assertEq(balanceAfter - balanceBefore, 5 ether);
    assertTrue(fund.isClaimed());
}

    function testRevertWithdrawBeforeDeadline() public {
        vm.prank(user1);
        fund.contribute{value: 5 ether}();

        vm.expectRevert(CrowdFund.TooEarly.selector);
        fund.withdraw();
    }

    function testRevertWithdrawGoalNotMet() public {
        vm.prank(user1);
        fund.contribute{value: 1 ether}();

        vm.warp(block.timestamp + deadline + 1);

        vm.expectRevert(CrowdFund.GoalNotMet.selector);
        fund.withdraw();
    }

    function testRefund() public {
        vm.prank(user1);
        fund.contribute{value: 2 ether}();

        vm.warp(block.timestamp + deadline + 1);

        vm.expectEmit(true, false, false, true);
        emit RefundIssued(user1, 2 ether);

        vm.prank(user1);
        fund.refund();

        assertEq(fund.getContribution(user1), 0);
    }

    function testRevertRefundBeforeDeadline() public {
        vm.prank(user1);
        fund.contribute{value: 1 ether}();

        vm.expectRevert(CrowdFund.TooEarly.selector);
        vm.prank(user1);
        fund.refund();
    }

    function testRevertRefundWhenGoalMet() public {
        vm.prank(user1);
        fund.contribute{value: 5 ether}();
        vm.warp(block.timestamp + deadline + 1);

        vm.expectRevert(CrowdFund.GoalMet.selector);
        vm.prank(user1);
        fund.refund();
    }

    function testRevertDoubleRefund() public {
        vm.prank(user1);
        fund.contribute{value: 2 ether}();
        vm.warp(block.timestamp + deadline + 1);

        vm.prank(user1);
        fund.refund();

        vm.expectRevert(CrowdFund.NoContribution.selector);
        vm.prank(user1);
        fund.refund();
    }

    function testRevertDoubleWithdraw() public {
        vm.prank(user1);
        fund.contribute{value: 5 ether}();
        vm.warp(block.timestamp + deadline + 1);

        fund.withdraw();

        vm.expectRevert(CrowdFund.AlreadyClaimed.selector);
        fund.withdraw();
    }

    function testGetContribution() public {
        vm.prank(user1);
        fund.contribute{value: 2 ether}();
        assertEq(fund.getContribution(user1), 2 ether);
    }

    function testContributeMoreThanGoal() public {
        vm.prank(user1);
        fund.contribute{value: 10 ether}();
        assertEq(fund.getContribution(user1), 10 ether);
        assertEq(address(fund).balance, 10 ether);
    }

    function testRefundWithoutContribution() public {
        vm.warp(block.timestamp + deadline + 1);
        vm.expectRevert(CrowdFund.NoContribution.selector);
        vm.prank(user2);
        fund.refund();
    }

    receive() external payable {}
}
