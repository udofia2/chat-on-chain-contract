// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import  { IGroupCore } from "./IGroupCore.sol";

interface IGroupQuery {

    function getPublicGroups(uint256 offset, uint256 limit) external view returns (IGroupCore.Group[] memory);
    function searchGroups(string memory query, uint256 limit) external view returns (IGroupCore.Group[] memory);
    function getTotalGroups() external view returns (uint256);
}