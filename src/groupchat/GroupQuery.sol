// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {StringUtils} from "../library/StringUtils.sol";
import {IGroupCore} from "./../interfaces/IGroupCore.sol";
import {IGroupQuery} from "./../interfaces/IGroupQuery.sol";
import {Error} from  '../library/Error.sol';

contract GroupQuery is IGroupQuery {
    IGroupCore public immutable CORE_CONTRACT;
    uint256 private _nextGroupId;

    constructor(address _coreContract) {
        if (_coreContract == address(0)) revert Error.InvalidAddress();
        CORE_CONTRACT = IGroupCore(_coreContract);
        _nextGroupId = 1;
    }

    function getPublicGroups(uint256 offset, uint256 limit) external view override returns (IGroupCore.Group[] memory) {
        uint256 totalGroups = _nextGroupId - 1;
        uint256 count = 0;

        for (uint256 i = 1; i <= totalGroups; i++) {
            IGroupCore.Group memory group = CORE_CONTRACT.getGroup(i);
            if (group.isActive && CORE_CONTRACT.getGroupSettings(i).isPublic) {
                count++;
            }
        }

        if (offset >= count) {
            return new IGroupCore.Group[](0);
        }

        uint256 end = offset + limit;
        if (end > count) {
            end = count;
        }

        IGroupCore.Group[] memory publicGroups = new IGroupCore.Group[](end - offset);
        uint256 currentIndex = 0;
        uint256 foundCount = 0;

        for (uint256 i = 1; i <= totalGroups && foundCount < end; i++) {
            IGroupCore.Group memory group = CORE_CONTRACT.getGroup(i);
            if (group.isActive && CORE_CONTRACT.getGroupSettings(i).isPublic) {
                if (foundCount >= offset) {
                    publicGroups[currentIndex] = group;
                    currentIndex++;
                }
                foundCount++;
            }
        }

        return publicGroups;
    }

    function searchGroups(string memory query, uint256 limit) external view override returns (IGroupCore.Group[] memory) {
        if (bytes(query).length == 0) revert Error.EmptySearchQuery();

        IGroupCore.Group[] memory results = new IGroupCore.Group[](limit);
        uint256 resultCount = 0;
        uint256 totalGroups = _nextGroupId - 1;

        for (uint256 i = 1; i <= totalGroups && resultCount < limit; i++) {
            IGroupCore.Group memory group = CORE_CONTRACT.getGroup(i);
            if (group.isActive && CORE_CONTRACT.getGroupSettings(i).isPublic) {
                if (StringUtils.contains(group.name, query)) {
                    results[resultCount] = group;
                    resultCount++;
                }
            }
        }

        IGroupCore.Group[] memory finalResults = new IGroupCore.Group[](resultCount);
        for (uint256 i = 0; i < resultCount; i++) {
            finalResults[i] = results[i];
        }

        return finalResults;
    }

    function getTotalGroups() external view override returns (uint256) {
        return _nextGroupId - 1;
    }
}