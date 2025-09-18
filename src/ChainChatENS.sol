// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721Enumerable} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";

/**
 * @title ChainChatENS
 * @dev Custom ENS system for ChainChat that mints usernames as NFTs
 * Users can register unique usernames as {username}.chainchat.eth
 */
contract ChainChatENS is ERC721, ERC721Enumerable, Ownable, ReentrancyGuard {
    using Strings for uint256;

    // Constants
    uint256 public constant REGISTRATION_FEE = 0.01 ether;
    uint256 public constant MAX_USERNAME_LENGTH = 32;
    uint256 public constant MIN_USERNAME_LENGTH = 3;
    string public constant ENS_SUFFIX = ".chainchat.eth";

    // State variables
    uint256 private _nextTokenId;
    mapping(string => bool) private _usernameExists;
    mapping(string => address) private _usernameToOwner;
    mapping(address => string) private _ownerToUsername;
    mapping(address => Profile) private _profiles;

    // Structs
    struct Profile {
        string username;
        string bio;
        string avatarHash; // IPFS hash
        uint256 registrationTime;
        bool exists;
    }

    // Events
    event UsernameRegistered(
        address indexed owner,
        string username,
        uint256 indexed tokenId,
        uint256 timestamp
    );
    event BioUpdated(address indexed user, string bio);
    event AvatarUpdated(address indexed user, string avatarHash);
    event ProfileUpdated(address indexed user, string bio, string avatarHash);

    // Modifiers
    modifier onlyRegistered() {
        require(
            _profiles[msg.sender].exists,
            "ChainChatENS: User not registered"
        );
        _;
    }

    modifier validUsername(string memory username) {
        require(
            bytes(username).length >= MIN_USERNAME_LENGTH &&
                bytes(username).length <= MAX_USERNAME_LENGTH,
            "ChainChatENS: Invalid username length"
        );
        require(
            _isValidUsername(username),
            "ChainChatENS: Invalid username format"
        );
        _;
    }

    constructor() ERC721("ChainChat ENS", "CCENS") Ownable(msg.sender) {
        _nextTokenId = 1;
    }

    /**
     * @dev Register a new username
     * @param username The desired username (without .chainchat.eth suffix)
     */
    function register(
        string memory username
    ) external payable nonReentrant validUsername(username) returns (uint256) {
        require(
            msg.value >= REGISTRATION_FEE,
            "ChainChatENS: Insufficient registration fee"
        );
        require(
            !_usernameExists[username],
            "ChainChatENS: Username already taken"
        );
        require(
            !_profiles[msg.sender].exists,
            "ChainChatENS: User already registered"
        );

        uint256 tokenId = _nextTokenId++;

        // Update mappings
        _usernameExists[username] = true;
        _usernameToOwner[username] = msg.sender;
        _ownerToUsername[msg.sender] = username;

        // Create profile
        _profiles[msg.sender] = Profile({
            username: username,
            bio: "",
            avatarHash: "",
            registrationTime: block.timestamp,
            exists: true
        });

        // Mint NFT
        _safeMint(msg.sender, tokenId);

        emit UsernameRegistered(msg.sender, username, tokenId, block.timestamp);

        return tokenId;
    }

    /**
     * @dev Check if username is available
     * @param username The username to check
     */
    function isAvailable(
        string memory username
    ) external view validUsername(username) returns (bool) {
        return !_usernameExists[username];
    }

    /**
     * @dev Get username by owner address
     * @param owner The owner's address
     */
    function getUsername(address owner) external view returns (string memory) {
        return _ownerToUsername[owner];
    }

    /**
     * @dev Get owner address by username
     * @param username The username to query
     */
    function getOwner(string memory username) external view returns (address) {
        return _usernameToOwner[username];
    }

    /**
     * @dev Get complete profile by address
     * @param user The user's address
     */
    function getProfile(address user) external view returns (Profile memory) {
        return _profiles[user];
    }

    /**
     * @dev Update user bio
     * @param bio New bio (max 280 characters)
     */
    function setBio(string memory bio) external onlyRegistered {
        require(bytes(bio).length <= 280, "ChainChatENS: Bio too long");

        _profiles[msg.sender].bio = bio;
        emit BioUpdated(msg.sender, bio);
    }

    /**
     * @dev Update user avatar
     * @param avatarHash IPFS hash of the avatar image
     */
    function setAvatar(string memory avatarHash) external onlyRegistered {
        require(
            bytes(avatarHash).length > 0,
            "ChainChatENS: Invalid avatar hash"
        );

        _profiles[msg.sender].avatarHash = avatarHash;
        emit AvatarUpdated(msg.sender, avatarHash);
    }

    /**
     * @dev Update both bio and avatar in one transaction
     * @param bio New bio
     * @param avatarHash New avatar IPFS hash
     */
    function updateProfile(
        string memory bio,
        string memory avatarHash
    ) external onlyRegistered {
        require(bytes(bio).length <= 280, "ChainChatENS: Bio too long");
        require(
            bytes(avatarHash).length > 0,
            "ChainChatENS: Invalid avatar hash"
        );

        _profiles[msg.sender].bio = bio;
        _profiles[msg.sender].avatarHash = avatarHash;

        emit ProfileUpdated(msg.sender, bio, avatarHash);
    }

    /**
     * @dev Get the full ENS name for a username
     * @param username The username
     */
    function getFullEns(
        string memory username
    ) external pure returns (string memory) {
        return string(abi.encodePacked(username, ENS_SUFFIX));
    }

    /**
     * @dev Check if user is registered
     * @param user Address to check
     */
    function isRegistered(address user) external view returns (bool) {
        return _profiles[user].exists;
    }

    /**
     * @dev Get total number of registered users
     */
    function getTotalUsers() external view returns (uint256) {
        return totalSupply();
    }

    /**
     * @dev Get registration fee
     */
    function getRegistrationFee() external pure returns (uint256) {
        return REGISTRATION_FEE;
    }

    /**
     * @dev Internal function to validate username format
     * @param username Username to validate
     */
    function _isValidUsername(
        string memory username
    ) internal pure returns (bool) {
        bytes memory usernameBytes = bytes(username);

        for (uint256 i = 0; i < usernameBytes.length; i++) {
            bytes1 char = usernameBytes[i];

            // Allow lowercase letters, numbers, and underscores
            if (
                !((char >= 0x61 && char <= 0x7A) || // a-z
                    (char >= 0x30 && char <= 0x39) || // 0-9
                    char == 0x5F) // underscore
            ) {
                return false;
            }
        }

        // Username cannot start or end with underscore
        if (
            usernameBytes[0] == 0x5F ||
            usernameBytes[usernameBytes.length - 1] == 0x5F
        ) {
            return false;
        }

        return true;
    }

    /**
     * @dev Override tokenURI to return custom metadata
     * @param tokenId Token ID
     */
    function tokenUri(
        uint256 tokenId
    ) public view returns (string memory) {
        // require(_exists(tokenId), "ChainChatENS: URI query for nonexistent token");

        address owner = ownerOf(tokenId);
        Profile memory profile = _profiles[owner];

        // Return metadata JSON (in real implementation, this would be hosted on IPFS)
        return
            string(
                abi.encodePacked(
                    "data:application/json;base64,",
                    _base64Encode(
                        bytes(
                            abi.encodePacked(
                                '{"name":"',
                                profile.username,
                                ENS_SUFFIX,
                                '",',
                                '"description":"ChainChat ENS Name",',
                                '"image":"',
                                _getTokenImage(profile.username),
                                '",',
                                '"attributes":[',
                                '{"trait_type":"Username","value":"',
                                profile.username,
                                '"},',
                                '{"trait_type":"Registration Date","value":"',
                                block.timestamp.toString(),
                                '"}',
                                "]}"
                            )
                        )
                    )
                )
            );
    }

    /**
     * @dev Generate token image URL
     * @param username The username
     */
    function _getTokenImage(
        string memory username
    ) internal pure returns (string memory) {
        return
            string(
                abi.encodePacked(
                    "https://api.dicebear.com/7.x/avataaars/svg?seed=",
                    username,
                    "&backgroundColor=6366f1"
                )
            );
    }

    /**
     * @dev Base64 encode function
     */
    function _base64Encode(
        bytes memory data
    ) internal pure returns (string memory) {
        if (data.length == 0) return "";

        string
            memory table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        string memory result = new string(4 * ((data.length + 2) / 3));

        assembly {
            let tablePtr := add(table, 1)
            let resultPtr := add(result, 32)

            for {
                let i := 0
            } lt(i, mload(data)) {
                i := add(i, 3)
            } {
                let input := and(mload(add(data, i)), 0xffffff)

                let out := mload(add(tablePtr, and(shr(18, input), 0x3F)))
                out := shl(8, out)
                out := add(
                    out,
                    and(mload(add(tablePtr, and(shr(12, input), 0x3F))), 0xFF)
                )
                out := shl(8, out)
                out := add(
                    out,
                    and(mload(add(tablePtr, and(shr(6, input), 0x3F))), 0xFF)
                )
                out := shl(8, out)
                out := add(
                    out,
                    and(mload(add(tablePtr, and(input, 0x3F))), 0xFF)
                )
                out := shl(224, out)

                mstore(resultPtr, out)

                resultPtr := add(resultPtr, 4)
            }

            switch mod(mload(data), 3)
            case 1 {
                mstore(sub(resultPtr, 2), shl(240, 0x3d3d))
            }
            case 2 {
                mstore(sub(resultPtr, 1), shl(248, 0x3d))
            }
        }

        return result;
    }

    /**
     * @dev Withdraw contract balance (only owner)
     */
    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "ChainChatENS: No funds to withdraw");

        (bool success, ) = payable(owner()).call{value: balance}("");
        require(success, "ChainChatENS: Withdrawal failed");
    }

    function supportsInterface(
        bytes4 interfaceId
    ) public view override(ERC721, ERC721Enumerable) returns (bool) {
        return super.supportsInterface(interfaceId);
    }

    /**
     * @dev Override transfer functions to prevent transfers (soulbound)
     */
    // function transferFrom(
    //     address from,
    //     address to,
    //     uint256 tokenId
    // ) public pure override(ERC721, IERC721) {
    //     revert("ChainChatENS: Transfers not allowed - soulbound token");
    // }

    // function safeTransferFrom(
    //     address from,
    //     address to,
    //     uint256 tokenId
    // ) public pure override(ERC721, IERC721) {
    //     revert("ChainChatENS: Transfers not allowed - soulbound token");
    // }

    // function safeTransferFrom(
    //     address from,
    //     address to,
    //     uint256 tokenId,
    //     bytes memory data
    // ) public pure override(ERC721, IERC721) {
    //     revert("ChainChatENS: Transfers not allowed - soulbound token");
    // }

    // function approve(address, uint256) public pure override(ERC721, IERC721) {
    //     revert("ChainChatENS: Approvals not allowed - soulbound token");
    // }

    // function setApprovalForAll(address, bool) public pure override(ERC721, IERC721) {
    //     revert("ChainChatENS: Approvals not allowed - soulbound token");
    // }

    function _increaseBalance(
        address account,
        uint128 amount
    ) internal override(ERC721, ERC721Enumerable) {
        super._increaseBalance(account, amount);
    }

    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal override(ERC721, ERC721Enumerable) returns (address) {
        return super._update(to, tokenId, auth);
    }
}
