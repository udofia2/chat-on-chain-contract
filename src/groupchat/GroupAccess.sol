// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IChainChatENS} from "../interfaces/IChainChatENS.sol";
import {IGroupCore} from "./../interfaces/IGroupCore.sol";
import {IGroupAccess} from "./../interfaces/IGroupAccess.sol";
import {Error} from "../library/Error.sol";
import {ListUtils} from "../library/ListUtils.sol";

contract GroupAccess is IGroupAccess, ReentrancyGuard {
    using ListUtils for address[];
    using ListUtils for uint256[];

    event AdminRemoved(
        uint256 indexed groupId,
        address indexed admin,
        address indexed removedBy,
        uint256 removedAt
    );

    event MemberAdded(
        uint256 indexed groupId,
        address indexed member,
        address indexed addedBy,
        uint256 addedAt
    );

    event MemberRemoved(
        uint256 indexed groupId,
        address indexed member,
        address indexed removedBy,
        uint256 removedAt
    );

    event AdminAdded(
        uint256 indexed groupId,
        address indexed newAdmin,
        address indexed addedBy,
        uint256 addedAt
    );

    IChainChatENS public immutable ENS_CONTRACT;
    IGroupCore public coreContract;
    address public immutable DEPLOYER;

    mapping(uint256 => address[]) private _groupMembers;
    mapping(uint256 => mapping(address => bool)) private _isMember;
    mapping(uint256 => mapping(address => bool)) private _isAdmin;
    mapping(address => uint256[]) private _userGroups;
    mapping(uint256 => address[]) private _groupAdmins;

    constructor(
        address _ensContract,
        address _coreContract,
        address _deployer
    ) {
        if (_ensContract == address(0)) revert Error.InvalidAddress();
        if (_deployer == address(0)) revert Error.InvalidAddress();
        // Allow _coreContract to be address(0) initially
        ENS_CONTRACT = IChainChatENS(_ensContract);
        coreContract = IGroupCore(_coreContract);

        DEPLOYER = _deployer;
    }

    function setCoreContract(address _coreContract) external {
        if (msg.sender != DEPLOYER) revert Error.Unauthorized();
        if (_coreContract == address(0)) revert Error.InvalidAddress();
        coreContract = IGroupCore(_coreContract);
    }

    function addMember(
        uint256 groupId,
        address member
    ) external override nonReentrant {
        if (!ENS_CONTRACT.isRegistered(msg.sender))
            revert Error.UserNotRegistered();
        if (!ENS_CONTRACT.isRegistered(member)) revert Error.InvalidAddress();
        if (coreContract.getGroup(groupId).id == 0)
            revert Error.GroupDoesNotExist();
        if (!coreContract.getGroup(groupId).isActive)
            revert Error.GroupInactive();
        if (!_isAdmin[groupId][msg.sender]) revert Error.NotGroupAdmin();
        if (_isMember[groupId][member]) revert Error.UserAlreadyMember();
        if (
            coreContract.getGroup(groupId).memberCount >=
            coreContract.getGroupSettings(groupId).maxMembers
        ) revert Error.GroupFull();

        ListUtils.push(_groupMembers[groupId], member);
        _isMember[groupId][member] = true;
        ListUtils.push(_userGroups[member], groupId);

        IGroupCore.Group memory group = coreContract.getGroup(groupId);
        group.memberCount++;
        coreContract.updateGroupInfo(
            groupId,
            group.name,
            group.description,
            group.avatarHash
        );

        emit MemberAdded(groupId, member, msg.sender, block.timestamp);
    }

    function removeMember(
        uint256 groupId,
        address member
    ) external override nonReentrant {
        if (!ENS_CONTRACT.isRegistered(msg.sender))
            revert Error.UserNotRegistered();
        if (member == address(0) || !ENS_CONTRACT.isRegistered(member))
            revert Error.InvalidAddress();
        if (coreContract.getGroup(groupId).id == 0)
            revert Error.GroupDoesNotExist();
        if (!coreContract.getGroup(groupId).isActive)
            revert Error.GroupInactive();
        if (!_isAdmin[groupId][msg.sender]) revert Error.NotGroupAdmin();
        if (!_isMember[groupId][member]) revert Error.UserNotMember();
        if (member == coreContract.getGroup(groupId).creator)
            revert Error.CannotRemoveCreator();

        _removeMemberInternal(groupId, member);
        emit MemberRemoved(groupId, member, msg.sender, block.timestamp);
    }

    function leaveGroup(uint256 groupId) external override nonReentrant {
        if (!ENS_CONTRACT.isRegistered(msg.sender))
            revert Error.UserNotRegistered();
        if (coreContract.getGroup(groupId).id == 0)
            revert Error.GroupDoesNotExist();
        if (!coreContract.getGroup(groupId).isActive)
            revert Error.GroupInactive();
        if (!_isMember[groupId][msg.sender]) revert Error.NotGroupMember();
        if (msg.sender == coreContract.getGroup(groupId).creator)
            revert Error.CreatorCannotLeave();

        _removeMemberInternal(groupId, msg.sender);
        emit MemberRemoved(groupId, msg.sender, msg.sender, block.timestamp);
    }

    function addAdmin(
        uint256 groupId,
        address newAdmin
    ) external override nonReentrant {
        if (!ENS_CONTRACT.isRegistered(msg.sender))
            revert Error.UserNotRegistered();
        if (newAdmin == address(0) || !ENS_CONTRACT.isRegistered(newAdmin))
            revert Error.InvalidAddress();
        if (coreContract.getGroup(groupId).id == 0)
            revert Error.GroupDoesNotExist();
        if (!coreContract.getGroup(groupId).isActive)
            revert Error.GroupInactive();
        if (!_isAdmin[groupId][msg.sender]) revert Error.NotGroupAdmin();
        if (!_isMember[groupId][newAdmin]) revert Error.NotGroupMember();
        if (_isAdmin[groupId][newAdmin]) revert Error.UserAlreadyAdmin();

        _isAdmin[groupId][newAdmin] = true;
        IGroupCore.Group memory group = coreContract.getGroup(groupId);
        ListUtils.push(_groupAdmins[groupId], newAdmin);
        coreContract.updateGroupInfo(
            groupId,
            group.name,
            group.description,
            group.avatarHash
        );

        emit AdminAdded(groupId, newAdmin, msg.sender, block.timestamp);
    }

    function removeAdmin(
        uint256 groupId,
        address admin
    ) external override nonReentrant {
        if (!ENS_CONTRACT.isRegistered(msg.sender))
            revert Error.UserNotRegistered();
        if (admin == address(0) || !ENS_CONTRACT.isRegistered(admin))
            revert Error.InvalidAddress();
        if (coreContract.getGroup(groupId).id == 0)
            revert Error.GroupDoesNotExist();
        if (!coreContract.getGroup(groupId).isActive)
            revert Error.GroupInactive();
        if (!_isAdmin[groupId][msg.sender]) revert Error.NotGroupAdmin();
        if (!_isAdmin[groupId][admin]) revert Error.UserNotAdmin();
        if (admin == coreContract.getGroup(groupId).creator)
            revert Error.CannotRemoveCreator();
        if (coreContract.getGroup(groupId).admins.length <= 1)
            revert Error.CannotRemoveLastAdmin();

        _isAdmin[groupId][admin] = false;
        IGroupCore.Group memory group = coreContract.getGroup(groupId);
        for (uint256 i = 0; i < group.admins.length; i++) {
            if (group.admins[i] == admin) {
                group.admins[i] = group.admins[group.admins.length - 1];
                ListUtils.remove(_groupAdmins[groupId], admin);
                break;
            }
        }
        coreContract.updateGroupInfo(
            groupId,
            group.name,
            group.description,
            group.avatarHash
        );

        emit AdminRemoved(groupId, admin, msg.sender, block.timestamp);
    }

    function isMember(
        uint256 groupId,
        address user
    ) external view override returns (bool) {
        return _isMember[groupId][user];
    }

    function isAdmin(
        uint256 groupId,
        address user
    ) external view override returns (bool) {
        return _isAdmin[groupId][user];
    }

    function getMembers(
        uint256 groupId
    ) external view override returns (address[] memory) {
        if (coreContract.getGroup(groupId).id == 0)
            revert Error.GroupDoesNotExist();
        if (!coreContract.getGroup(groupId).isActive)
            revert Error.GroupInactive();
        return _groupMembers[groupId];
    }

    function getUserGroups(
        address user
    ) external view override returns (uint256[] memory) {
        return _userGroups[user];
    }

    function _removeMemberInternal(uint256 groupId, address member) internal {
        if (_isAdmin[groupId][member]) {
            _isAdmin[groupId][member] = false;
            IGroupCore.Group memory groupData = coreContract.getGroup(groupId);
            for (uint256 i = 0; i < groupData.admins.length; i++) {
                if (groupData.admins[i] == member) {
                    groupData.admins[i] = groupData.admins[
                        groupData.admins.length - 1
                    ];
                    ListUtils.remove(_groupAdmins[groupId], member);

                    break;
                }
            }
            coreContract.updateGroupInfo(
                groupId,
                groupData.name,
                groupData.description,
                groupData.avatarHash
            );
        }

        _isMember[groupId][member] = false;
        address[] storage members = _groupMembers[groupId];
        for (uint256 i = 0; i < members.length; i++) {
            if (members[i] == member) {
                members[i] = members[members.length - 1];
                members.pop();
                break;
            }
        }

        uint256[] storage userGroups = _userGroups[member];
        for (uint256 i = 0; i < userGroups.length; i++) {
            if (userGroups[i] == groupId) {
                userGroups[i] = userGroups[userGroups.length - 1];
                userGroups.pop();
                break;
            }
        }

        IGroupCore.Group memory group = coreContract.getGroup(groupId);
        group.memberCount--;
        coreContract.updateGroupInfo(
            groupId,
            group.name,
            group.description,
            group.avatarHash
        );
    }
}
