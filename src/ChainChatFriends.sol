// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IChainChatENS} from "./interfaces/IChainChatENS.sol";

/**
 * @title ChainChatFriends
 * @dev Manages friend relationships and friend requests in ChainChat
 */
contract ChainChatFriends is ReentrancyGuard, Ownable {
    // State variables
    IChainChatENS public immutable ENS_CONTRACT;

    // Mappings
    mapping(address => mapping(address => bool)) private _friends;
    mapping(address => mapping(address => FriendRequest))
        private _friendRequests;
    mapping(address => address[]) private _userFriends;
    mapping(address => address[]) private _pendingRequests;
    mapping(address => uint256) private _friendCount;

    // Structs
    struct FriendRequest {
        address from;
        address to;
        string message;
        uint256 timestamp;
        bool exists;
    }

    // Events
    event FriendRequestSent(
        address indexed from,
        address indexed to,
        string message,
        uint256 timestamp
    );

    event FriendRequestAccepted(
        address indexed from,
        address indexed to,
        uint256 timestamp
    );

    event FriendRequestDeclined(
        address indexed from,
        address indexed to,
        uint256 timestamp
    );

    event FriendshipRemoved(
        address indexed user1,
        address indexed user2,
        uint256 timestamp
    );

    // Modifiers
    modifier onlyRegistered() {
        require(
            ENS_CONTRACT.isRegistered(msg.sender),
            "ChainChatFriends: User not registered"
        );
        _;
    }

    modifier validAddress(address user) {
        require(user != address(0), "ChainChatFriends: Invalid address");
        require(
            user != msg.sender,
            "ChainChatFriends: Cannot interact with yourself"
        );
        require(
            ENS_CONTRACT.isRegistered(user),
            "ChainChatFriends: Target user not registered"
        );
        _;
    }

    constructor(address _ensContract) Ownable(msg.sender) {
        require(
            _ensContract != address(0),
            "ChainChatFriends: Invalid ENS contract"
        );
        ENS_CONTRACT = IChainChatENS(_ensContract);
    }

    /**
     * @dev Send a friend request
     * @param friend Address of the user to send friend request to
     * @param message Optional message with the friend request
     */
    function sendFriendRequest(
        address friend,
        string memory message
    ) external onlyRegistered validAddress(friend) nonReentrant {
        require(
            !_friends[msg.sender][friend],
            "ChainChatFriends: Already friends"
        );
        require(
            !_friendRequests[msg.sender][friend].exists,
            "ChainChatFriends: Friend request already sent"
        );
        require(
            !_friendRequests[friend][msg.sender].exists,
            "ChainChatFriends: Friend request already received from this user"
        );
        require(
            bytes(message).length <= 200,
            "ChainChatFriends: Message too long"
        );

        // Create friend request
        _friendRequests[msg.sender][friend] = FriendRequest({
            from: msg.sender,
            to: friend,
            message: message,
            timestamp: block.timestamp,
            exists: true
        });

        // Add to pending requests for the recipient
        _pendingRequests[friend].push(msg.sender);

        emit FriendRequestSent(msg.sender, friend, message, block.timestamp);
    }

    /**
     * @dev Accept a friend request
     * @param requester Address of the user who sent the friend request
     */
    function acceptFriendRequest(
        address requester
    ) external onlyRegistered validAddress(requester) nonReentrant {
        require(
            _friendRequests[requester][msg.sender].exists,
            "ChainChatFriends: No friend request from this user"
        );

        // Remove the friend request
        delete _friendRequests[requester][msg.sender];
        _removePendingRequest(msg.sender, requester);

        // Add as friends
        _friends[msg.sender][requester] = true;
        _friends[requester][msg.sender] = true;

        // Update friend lists
        _userFriends[msg.sender].push(requester);
        _userFriends[requester].push(msg.sender);

        // Update friend counts
        _friendCount[msg.sender]++;
        _friendCount[requester]++;

        emit FriendRequestAccepted(requester, msg.sender, block.timestamp);
    }

    /**
     * @dev Decline a friend request
     * @param requester Address of the user who sent the friend request
     */
    function declineFriendRequest(
        address requester
    ) external onlyRegistered validAddress(requester) nonReentrant {
        require(
            _friendRequests[requester][msg.sender].exists,
            "ChainChatFriends: No friend request from this user"
        );

        // Remove the friend request
        delete _friendRequests[requester][msg.sender];
        _removePendingRequest(msg.sender, requester);

        emit FriendRequestDeclined(requester, msg.sender, block.timestamp);
    }

    /**
     * @dev Remove a friend
     * @param friend Address of the friend to remove
     */
    function removeFriend(
        address friend
    ) external onlyRegistered validAddress(friend) nonReentrant {
        require(
            _friends[msg.sender][friend],
            "ChainChatFriends: Not friends with this user"
        );

        // Remove friendship
        _friends[msg.sender][friend] = false;
        _friends[friend][msg.sender] = false;

        // Remove from friend lists
        _removeFriendFromList(msg.sender, friend);
        _removeFriendFromList(friend, msg.sender);

        // Update friend counts
        _friendCount[msg.sender]--;
        _friendCount[friend]--;

        emit FriendshipRemoved(msg.sender, friend, block.timestamp);
    }

    /**
     * @dev Get all friends of a user
     * @param user Address of the user
     */
    function getFriends(address user) external view returns (address[] memory) {
        return _userFriends[user];
    }

    /**
     * @dev Get pending friend requests for a user
     * @param user Address of the user
     */
    function getPendingRequests(
        address user
    ) external view returns (FriendRequest[] memory) {
        address[] memory requesters = _pendingRequests[user];
        FriendRequest[] memory requests = new FriendRequest[](
            requesters.length
        );

        for (uint256 i = 0; i < requesters.length; i++) {
            requests[i] = _friendRequests[requesters[i]][user];
        }

        return requests;
    }

    /**
     * @dev Check if two users are friends
     * @param user1 Address of first user
     * @param user2 Address of second user
     */
    function areFriends(
        address user1,
        address user2
    ) external view returns (bool) {
        return _friends[user1][user2];
    }

    /**
     * @dev Get friend count for a user
     * @param user Address of the user
     */
    function getFriendCount(address user) external view returns (uint256) {
        return _friendCount[user];
    }

    /**
     * @dev Check if a friend request exists
     * @param from Sender address
     * @param to Recipient address
     */
    function friendRequestExists(
        address from,
        address to
    ) external view returns (bool) {
        return _friendRequests[from][to].exists;
    }

    /**
     * @dev Get friend request details
     * @param from Sender address
     * @param to Recipient address
     */
    function getFriendRequest(
        address from,
        address to
    ) external view returns (FriendRequest memory) {
        return _friendRequests[from][to];
    }

    /**
     * @dev Get number of pending requests for a user
     * @param user Address of the user
     */
    function getPendingRequestCount(
        address user
    ) external view returns (uint256) {
        return _pendingRequests[user].length;
    }

    /**
     * @dev Get friend suggestions based on mutual friends
     * @param user Address of the user
     * @param limit Maximum number of suggestions to return
     */
    function getFriendSuggestions(
        address user,
        uint256 limit
    ) external view returns (address[] memory) {
        address[] memory userFriends = _userFriends[user];
        address[] memory suggestions = new address[](limit);
        uint256 suggestionCount = 0;

        // Simple algorithm: suggest friends of friends
        for (
            uint256 i = 0;
            i < userFriends.length && suggestionCount < limit;
            i++
        ) {
            address[] memory friendsOfFriend = _userFriends[userFriends[i]];

            for (
                uint256 j = 0;
                j < friendsOfFriend.length && suggestionCount < limit;
                j++
            ) {
                address candidate = friendsOfFriend[j];

                // Skip if already friends, is the user themselves, or already suggested
                if (candidate == user || _friends[user][candidate]) continue;

                bool alreadySuggested = false;
                for (uint256 k = 0; k < suggestionCount; k++) {
                    if (suggestions[k] == candidate) {
                        alreadySuggested = true;
                        break;
                    }
                }

                if (!alreadySuggested) {
                    suggestions[suggestionCount] = candidate;
                    suggestionCount++;
                }
            }
        }

        // Resize array to actual count
        address[] memory result = new address[](suggestionCount);
        for (uint256 i = 0; i < suggestionCount; i++) {
            result[i] = suggestions[i];
        }

        return result;
    }

    /**
     * @dev Internal function to remove a pending request
     * @param user User who received the request
     * @param requester User who sent the request
     */
    function _removePendingRequest(address user, address requester) internal {
        address[] storage requests = _pendingRequests[user];

        for (uint256 i = 0; i < requests.length; i++) {
            if (requests[i] == requester) {
                requests[i] = requests[requests.length - 1];
                requests.pop();
                break;
            }
        }
    }

    /**
     * @dev Internal function to remove a friend from user's friend list
     * @param user User to remove friend from
     * @param friend Friend to remove
     */
    function _removeFriendFromList(address user, address friend) internal {
        address[] storage friends = _userFriends[user];

        for (uint256 i = 0; i < friends.length; i++) {
            if (friends[i] == friend) {
                friends[i] = friends[friends.length - 1];
                friends.pop();
                break;
            }
        }
    }

    /**
     * @dev Emergency function to cancel all outgoing friend requests (user can call)
     */
    function cancelAllOutgoingRequests() external onlyRegistered {
        // This is a simplified implementation
        // In practice, you'd need to track outgoing requests separately
        emit FriendRequestDeclined(msg.sender, address(0), block.timestamp);
    }

    /**
     * @dev Get statistics for the platform
     */
    function getPlatformStats()
        external
        view
        returns (
            uint256 totalUsers,
            uint256 totalFriendships,
            uint256 totalRequests
        )
    {
        totalUsers = ENS_CONTRACT.getTotalUsers();

        // Note: These would need to be tracked separately in a real implementation
        totalFriendships = 0; // Placeholder
        totalRequests = 0; // Placeholder
    }
}
