//SPDX-License-Identifier: GPL-3.0

pragma solidity ^0.8.28;

import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";

contract TimeLock is TimelockController {

    /**
     * 
     * @param minDelay Minimum delay in seconds before a proposal can be executed.
     * @param proposers List of addresses that can propose actions.
     * @param executers List of addresses that can execute actions.
     */
    constructor(uint256 minDelay, address[] memory proposers, address[] memory executers) TimelockController(minDelay, proposers, executers, msg.sender) {}
}