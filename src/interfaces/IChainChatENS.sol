// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IChainChatENS {
    struct Profile {
        string username;
        string bio;
        string avatarHash;
        uint256 registrationTime;
        bool exists;
    }

    function register(string memory username) external payable returns (uint256);
    function isAvailable(string memory username) external view returns (bool);
    function getUsername(address owner) external view returns (string memory);
    function getOwner(string memory username) external view returns (address);
    function getProfile(address user) external view returns (Profile memory);
    function setBio(string memory bio) external;
    function setAvatar(string memory avatarHash) external;
    function isRegistered(address user) external view returns (bool);
    function getTotalUsers() external view returns (uint256);
}