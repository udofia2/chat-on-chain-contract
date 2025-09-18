// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IGroupCore} from "./interfaces/IGroupCore.sol";
import {IGroupAccess} from "./interfaces/IGroupAccess.sol";
import {IGroupQuery} from "./interfaces/IGroupQuery.sol";

contract ChainChatGroups {
    IGroupCore public immutable CORE;
    IGroupAccess public immutable ACCESS;
    IGroupQuery public immutable QUERY;

    constructor(address _core, address _access, address _query) {
        if (_core == address(0) || _access == address(0) || _query == address(0)) revert InvalidAddress();
        CORE = IGroupCore(_core);
        ACCESS = IGroupAccess(_access);
        QUERY = IGroupQuery(_query);
    }

    function createGroup(
        string memory name,
        string memory description,
        string memory avatarHash,
        uint8 groupType,
        bool isPublic
    ) external payable returns (uint256) {
        return CORE.createGroup(name, description, avatarHash, groupType, isPublic);
    }

    function addMember(uint256 groupId, address member) external {
        ACCESS.addMember(groupId, member);
    }

    function removeMember(uint256 groupId, address member) external {
        ACCESS.removeMember(groupId, member);
    }

    function leaveGroup(uint256 groupId) external {
        ACCESS.leaveGroup(groupId);
    }

    function addAdmin(uint256 groupId, address newAdmin) external {
        ACCESS.addAdmin(groupId, newAdmin);
    }

    function removeAdmin(uint256 groupId, address admin) external {
        ACCESS.removeAdmin(groupId, admin);
    }

    function updateGroupInfo(
        uint256 groupId,
        string memory name,
        string memory description,
        string memory avatarHash
    ) external {
        CORE.updateGroupInfo(groupId, name, description, avatarHash);
    }

    function updateGroupSettings(
        uint256 groupId,
        bool isPublic,
        bool requireApproval,
        bool allowInvites,
        uint256 maxMembers
    ) external {
        CORE.updateGroupSettings(groupId, isPublic, requireApproval, allowInvites, maxMembers);
    }

    function transferOwnership(uint256 groupId, address newOwner) external {
        CORE.transferOwnership(groupId, newOwner);
    }

    function getGroup(uint256 groupId) external view returns (IGroupCore.Group memory) {
        return CORE.getGroup(groupId);
    }

    function getMembers(uint256 groupId) external view returns (address[] memory) {
        return ACCESS.getMembers(groupId);
    }

    function getUserGroups(address user) external view returns (uint256[] memory) {
        return ACCESS.getUserGroups(user);
    }

    function isMember(uint256 groupId, address user) external view returns (bool) {
        return ACCESS.isMember(groupId, user);
    }

    function isAdmin(uint256 groupId, address user) external view returns (bool) {
        return ACCESS.isAdmin(groupId, user);
    }

    function getGroupSettings(uint256 groupId) external view returns (IGroupCore.GroupSettings memory) {
        return CORE.getGroupSettings(groupId);
    }

    function getPublicGroups(uint256 offset, uint256 limit) external view returns (IGroupCore.Group[] memory) {
        return QUERY.getPublicGroups(offset, limit);
    }

    function searchGroups(string memory query, uint256 limit) external view returns (IGroupCore.Group[] memory) {
        return QUERY.searchGroups(query, limit);
    }

    function getTotalGroups() external view returns (uint256) {
        return QUERY.getTotalGroups();
    }

    error InvalidAddress();
}