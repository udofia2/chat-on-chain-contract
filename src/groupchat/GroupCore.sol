// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IChainChatENS} from "../interfaces/IChainChatENS.sol";
import {IGroupCore} from "./../interfaces/IGroupCore.sol";
import {IGroupAccess} from "./../interfaces/IGroupAccess.sol";
import {Error} from  '../library/Error.sol';

contract GroupCore is IGroupCore, ReentrancyGuard, Ownable {
    event GroupCreated(
        uint256 indexed groupId,
        address indexed creator,
        string name,
        GroupType groupType,
        uint256 createdAt
    );

    event GroupUpdated(
        uint256 indexed groupId,
        string name,
        string description,
        uint256 updatedAt
    );

    event GroupSettingsUpdated(
        uint256 groupId,
        bool isPublic,
        bool requireApproval,
        uint256 updatedAt
    );

    enum GroupType {
        Public, // Open group that anyone can join
        Private, // Closed group that requires approval to join
        Community, // Community-driven group with multiple admins
        Support, // Support group for a specific topic or product
        Announcement // Group for one-way announcements
    }
    uint256 public constant MAX_GROUP_NAME_LENGTH = 50;
    uint256 public constant MAX_GROUP_DESCRIPTION_LENGTH = 200;
    uint256 public constant MAX_GROUP_MEMBERS = 100;
    uint256 public constant GROUP_CREATION_FEE = 0.001 ether;

    IChainChatENS public immutable ENS_CONTRACT;
    IGroupAccess public immutable ACCESS_CONTRACT;
    uint256 private _nextGroupId;

    mapping(uint256 => Group) private _groups;
    mapping(uint256 => GroupSettings) private _groupSettings;

    constructor(
        address _ensContract,
        address _accessContract,
        address _initialOwner
    ) Ownable(_initialOwner) {
        if (_ensContract == address(0)) revert Error.InvalidAddress();
        if (_accessContract == address(0)) revert Error.InvalidAddress();
        ENS_CONTRACT = IChainChatENS(_ensContract);
        ACCESS_CONTRACT = IGroupAccess(_accessContract);
        _nextGroupId = 1;
    }

    function createGroup(
        string memory name,
        string memory description,
        string memory avatarHash,
        uint8 groupType,
        bool isPublic
    ) external payable override nonReentrant returns (uint256) {
        if (!ENS_CONTRACT.isRegistered(msg.sender)) revert Error.UserNotRegistered();
        if (msg.value < GROUP_CREATION_FEE) revert Error.InsufficientFee();
        if (
            bytes(name).length == 0 ||
            bytes(name).length > MAX_GROUP_NAME_LENGTH
        ) revert Error.InvalidGroupNameLength();
        if (bytes(description).length > MAX_GROUP_DESCRIPTION_LENGTH)
            revert Error.DescriptionTooLong();

        uint256 groupId = _nextGroupId++;
        address[] memory initialAdmins = new address[](1);
        initialAdmins[0] = msg.sender;

        _groups[groupId] = Group({
            id: uint128(groupId),
            name: name,
            description: description,
            avatarHash: avatarHash,
            creator: msg.sender,
            admins: initialAdmins,
            createdAt: uint128(block.timestamp),
            memberCount: 1,
            isActive: true,
            groupType: groupType
        });

        _groupSettings[groupId] = GroupSettings({
            isPublic: isPublic,
            requireApproval: groupType == 1,
            allowInvites: true,
            maxMembers: uint128(MAX_GROUP_MEMBERS)
        });

        ACCESS_CONTRACT.addMember(groupId, msg.sender);

        emit GroupCreated(
            groupId,
            msg.sender,
            name,
            GroupType(groupType),
            block.timestamp
        );
        return groupId;
    }

    function updateGroupInfo(
        uint256 groupId,
        string memory name,
        string memory description,
        string memory avatarHash
    ) external override nonReentrant {
        if (!ENS_CONTRACT.isRegistered(msg.sender)) revert Error.UserNotRegistered();
        if (_groups[groupId].id == 0) revert Error.GroupDoesNotExist();
        if (!_groups[groupId].isActive) revert Error.GroupInactive();
        if (!ACCESS_CONTRACT.isAdmin(groupId, msg.sender))
            revert Error.NotGroupAdmin();
        if (
            bytes(name).length == 0 ||
            bytes(name).length > MAX_GROUP_NAME_LENGTH
        ) revert Error.InvalidGroupNameLength();
        if (bytes(description).length > MAX_GROUP_DESCRIPTION_LENGTH)
            revert Error.DescriptionTooLong();

        _groups[groupId].name = name;
        _groups[groupId].description = description;
        _groups[groupId].avatarHash = avatarHash;

        emit GroupUpdated(groupId, name, description, block.timestamp);
    }

    function updateGroupSettings(
        uint256 groupId,
        bool isPublic,
        bool requireApproval,
        bool allowInvites,
        uint256 maxMembers
    ) external override nonReentrant {
        if (!ENS_CONTRACT.isRegistered(msg.sender)) revert Error.UserNotRegistered();
        if (_groups[groupId].id == 0) revert Error.GroupDoesNotExist();
        if (!_groups[groupId].isActive) revert Error.GroupInactive();
        if (!ACCESS_CONTRACT.isAdmin(groupId, msg.sender))
            revert Error.NotGroupAdmin();
        if (maxMembers < _groups[groupId].memberCount)
            revert Error.MaxMembersTooLow();
        if (maxMembers > MAX_GROUP_MEMBERS) revert Error.MaxMembersTooHigh();

        _groupSettings[groupId].isPublic = isPublic;
        _groupSettings[groupId].requireApproval = requireApproval;
        _groupSettings[groupId].allowInvites = allowInvites;
        _groupSettings[groupId].maxMembers = uint128(maxMembers);

        emit GroupSettingsUpdated(
            groupId,
            isPublic,
            requireApproval,
            block.timestamp
        );
    }

    function transferOwnership(
        uint256 groupId,
        address newOwner
    ) external override nonReentrant {
        if (!ENS_CONTRACT.isRegistered(msg.sender)) revert Error.UserNotRegistered();
        if (_groups[groupId].id == 0) revert Error.GroupDoesNotExist();
        if (!_groups[groupId].isActive) revert Error.GroupInactive();
        if (msg.sender != _groups[groupId].creator)
            revert Error.OnlyCreatorCanTransfer();
        if (newOwner == address(0) || !ENS_CONTRACT.isRegistered(newOwner))
            revert Error.InvalidAddress();
        if (!ACCESS_CONTRACT.isMember(groupId, newOwner))
            revert Error.NotGroupMember();

        _groups[groupId].creator = newOwner;
        if (!ACCESS_CONTRACT.isAdmin(groupId, newOwner)) {
            ACCESS_CONTRACT.addAdmin(groupId, newOwner);
        }
    }

    function getGroup(
        uint256 groupId
    ) external view override returns (Group memory) {
        if (_groups[groupId].id == 0) revert Error.GroupDoesNotExist();
        if (!_groups[groupId].isActive) revert Error.GroupInactive();
        return _groups[groupId];
    }

    function getGroupSettings(
        uint256 groupId
    ) external view override returns (GroupSettings memory) {
        if (_groups[groupId].id == 0) revert Error.GroupDoesNotExist();
        if (!_groups[groupId].isActive) revert Error.GroupInactive();
        return _groupSettings[groupId];
    }

    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        if (balance == 0) revert Error.NoFundsToWithdraw();
        (bool success, ) = payable(owner()).call{value: balance}("");
        if (!success) revert Error.WithdrawalFailed();
    }
}
