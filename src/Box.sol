//SPDX-License-Identifier: GPL-3.0

pragma solidity ^0.8.28;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract Box is Ownable {
    uint256 private s_value;

    constructor() Ownable(msg.sender){}

    function setValue(uint256 newValue) public onlyOwner {
        s_value = newValue;
    }

    function getValue() external view returns(uint256) {
        return s_value;
    }
}