//SPDX-License-Identifier: GPL-3.0

pragma solidity ^0.8.28;

import {Test, console} from "forge-std/Test.sol";
import {Box} from "../src/Box.sol";
import {MyGovernor} from "../src/MyGovernor.sol";
import {TimeLock} from "../src/TImeLock.sol";
import {VotingToken} from "../src/VotingToken.sol";

contract MyGovernorTest is Test {
    Box box;
    MyGovernor myGovernor;
    TimeLock timeLock;
    VotingToken votingToken;

    address public USER = makeAddr("user");
    uint256 public constant INITIAL_SUPPLY = 100 ether;

    // Minimum delay before a proposal can be executed
    uint256 public constant MIN_DELAY = 1 hours; 
    address[] public proposers;
    address[] public executers;

    address[] public targets;
    uint256[] public values;
    bytes[] public calldatas;

    uint256 public constant VOTING_DELAY = 1 days; // Delay before voting starts
    // Duration of the voting period
    uint256 public constant VOTING_PERIOD = 3 weeks;

    function setUp() public {
        votingToken = new VotingToken(address(this));
        votingToken.mint(USER, INITIAL_SUPPLY);

        vm.startPrank(USER);
        votingToken.delegate(USER);
        timeLock = new TimeLock(MIN_DELAY, proposers, executers);
        myGovernor = new MyGovernor(votingToken, timeLock);

        // Get roles for proposers and executers
        bytes32 proposerRole = timeLock.PROPOSER_ROLE();
        bytes32 executerRole = timeLock.EXECUTOR_ROLE();
        bytes32 cancellorRole = timeLock.CANCELLER_ROLE();

        // Grant roles to the various stakeholders
        timeLock.grantRole(proposerRole, address(myGovernor));
        timeLock.grantRole(executerRole, address(0));
        timeLock.revokeRole(cancellorRole, USER);
        
        vm.stopPrank();

        box = new Box();
        box.transferOwnership(address(timeLock));
    }

    function test_CantUpdateBoxValueWithoutGovernance() public {
        vm.expectRevert();
        box.setValue(1);
    }

    function test_UpdateBoxValueWithGovernance() public {
        uint256 newValue = 992;

        // Create a proposal to update the box value
        string memory description = "Set box value to 992";
        bytes memory encodedCall = abi.encodeWithSignature("setValue(uint256)", newValue);
        values.push(0);
        targets.push(address(box));
        calldatas.push(encodedCall);

        // Propose the action
        uint256 proposalId = myGovernor.propose(targets, values, calldatas, description);
        
        // View the state of the proposal
        uint256 proposalState = uint256(myGovernor.state(proposalId));
        console.log("Proposal state: ", proposalState);
        assertEq(proposalState, 0);

        // Advance time to allow the proposal to be active
        vm.warp(block.timestamp + VOTING_DELAY + 1);
        vm.roll(block.number + VOTING_DELAY + 1);

        console.log("Proposal state after voting delay: ", uint256(myGovernor.state(proposalId)));
        // Proposal should be active
        assertEq(uint256(myGovernor.state(proposalId)), 1);

        // 2. Vote on the proposal
        string memory reason = "Coz this is my favourite number";

        uint8 support =  1; // Vote type: For

        vm.prank(USER);
        myGovernor.castVoteWithReason(proposalId, support, reason);

        vm.warp(block.timestamp + VOTING_PERIOD + 1);
        vm.roll(block.number + VOTING_PERIOD + 1);

        // 3. Queue the proposal
        bytes32 descriptionHash = keccak256(abi.encodePacked(description));
        myGovernor.queue(targets, values, calldatas, descriptionHash);

        vm.warp(block.timestamp + MIN_DELAY + 1);
        vm.roll(block.number + MIN_DELAY + 1);

        // 4. Execute the proposal
        myGovernor.execute(targets, values, calldatas, descriptionHash);

        // Check if the value was updated
        assertEq(box.getValue(), newValue);
        console.log("Box value updated successfully to: ", box.getValue());
    }
}