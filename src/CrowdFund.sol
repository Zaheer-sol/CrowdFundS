// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

contract CrowdFund{
    // SAFETY RULES (Smart Contract Logic)
    // To make this fair and secure:
    // Only creator can withdraw funds (via onlyCreator modifier)
    // Refunds are only allowed if goal was NOT met
    // Withdrawals only happen after the deadline
    // Contributions must be > 0 ETH
    // Contributors can’t refund twice (set their contribution to zero once refunded)
    // Creator can’t withdraw twice (use fundsClaimed flag)

     // --- Custom Errors ---
    error NotOwner();
    error TooLate();
    error TooEarly();
    error GoalNotMet();
    error AlreadyClaimed();
    error NoContribution();
    error GoalMet();
    error AlreadyRefunded();


     // --- State Variables ---
    address public owner;
    uint256 public deadline;
    uint256 public goal;


    uint256 public totalContributed;
    bool public isClaimed;
    mapping(address => uint256) public contributors;

     // --- Events ---

event ContributionReceived(address indexed contributor, uint256 amount);
event FundsWithdrawn(address indexed recipient, uint amount);
event RefundIssued(address indexed backer, uint256 amountRefunded);


     // --- Modifiers ---
    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;     
    }
    modifier onlyBeforeDeadline() {
        if (block.timestamp >= deadline) revert TooLate();
        _;
    }
    modifier onlyAfterDeadline() {
        if (block.timestamp < deadline) revert TooEarly();
        _;
    }

     // --- Constructor ---
    constructor(uint256 _goal, uint256 _deadline ) {
        owner = msg.sender;
        goal = _goal;
        deadline = block.timestamp +_deadline;
    }

    // --- Functions ---
    function contribute () external payable onlyBeforeDeadline  {
        if (msg.value == 0) revert NoContribution();
        contributors[msg.sender] += msg.value;
        totalContributed += msg.value;
        emit ContributionReceived(msg.sender, msg.value);
    }
    function withdraw () external onlyOwner onlyAfterDeadline {
        if (totalContributed < goal) revert GoalNotMet();
        if (isClaimed) revert AlreadyClaimed();

        isClaimed = true;
        payable(owner).transfer(address(this).balance);
        emit FundsWithdrawn(owner, totalContributed);
    }
    function refund () external onlyAfterDeadline{
        uint256 contributed = contributors[msg.sender];
        if (contributed == 0) revert NoContribution();
        if (totalContributed >= goal) revert GoalMet();

        contributors[msg.sender] =0;
        payable(msg.sender).transfer(contributed);

        emit RefundIssued(msg.sender, contributed);
    }
    function getContribution (address _contributor) external view returns (uint256) {
        return contributors[_contributor];
    }
}