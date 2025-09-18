// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IGroupCore {
    struct Group {
        uint128 id;
        string name;
        string description;
        string avatarHash;
        address creator;
        address[] admins;
        uint128 createdAt;
        uint128 memberCount;
        bool isActive;
        uint8 groupType; // Enum as uint8
    }

    struct GroupSettings {
        bool isPublic;
        bool requireApproval;
        bool allowInvites;
        uint128 maxMembers;
    }

    function createGroup(
        string memory name,
        string memory description,
        string memory avatarHash,
        uint8 groupType,
        bool isPublic
    ) external payable returns (uint256);

    function updateGroupInfo(
        uint256 groupId,
        string memory name,
        string memory description,
        string memory avatarHash
    ) external;

    function updateGroupSettings(
        uint256 groupId,
        bool isPublic,
        bool requireApproval,
        bool allowInvites,
        uint256 maxMembers
    ) external;

    function getGroup(uint256 groupId) external view returns (Group memory);

    function getGroupSettings(uint256 groupId) external view returns (GroupSettings memory);

    function transferOwnership(uint256 groupId, address newOwner) external;
}