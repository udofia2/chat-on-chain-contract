// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IGroupAccess {


    function addMember(uint256 groupId, address member) external;
    function removeMember(uint256 groupId, address member) external;
    function leaveGroup(uint256 groupId) external;
    function addAdmin(uint256 groupId, address newAdmin) external;
    function removeAdmin(uint256 groupId, address admin) external;
    function isMember(uint256 groupId, address user) external view returns (bool);
    function isAdmin(uint256 groupId, address user) external view returns (bool);
    function getMembers(uint256 groupId) external view returns (address[] memory);
    function getUserGroups(address user) external view returns (uint256[] memory);
}