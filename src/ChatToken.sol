// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {IChainChatENS} from "./interfaces/IChainChatENS.sol";


/**
 * @title ChatToken
 * @dev ERC20 token for ChainChat platform rewards and governance
 */

contract ChatToken is ERC20, Ownable, ReentrancyGuard, Pausable {
    // Constants

    uint256 public constant DAILY_REWARD = 10 * 10 ** 18; // 10 tokens
    uint256 public constant MESSAGE_REWARD = 1 * 10 ** 18; // 1 token
    uint256 public constant GROUP_CREATION_REWARD = 50 * 10 ** 18; // 50 tokens
    uint256 public constant FRIEND_INVITE_REWARD = 25 * 10 ** 18; // 25 tokens
    uint256 public constant PROFILE_COMPLETION_REWARD = 100 * 10 ** 18; // 100 tokens
    uint256 public constant MAX_DAILY_MESSAGE_REWARDS = 10; // Max 10 message rewards per day
    uint256 public constant DAILY_CLAIM_COOLDOWN = 24 hours;

    // State variables
    IChainChatENS public immutable ENS_CONTRACT;

    mapping(address => uint256) private _lastClaimTime;
    mapping(address => uint256) private _pendingRewards;
    mapping(address => uint256) private _totalEarned;
    mapping(address => mapping(string => uint256)) private _activityCount;
    mapping(address => mapping(uint256 => uint256)) private _dailyMessageCount; // user => day => count
    mapping(string => uint256) private _activityRewards;

    // Admin addresses for minting rewards
    mapping(address => bool) private _rewardMinters;

    // Events
    event TokensRewarded(
        address indexed user,
        uint256 amount,
        string reason,
        uint256 timestamp
    );

    event DailyRewardClaimed(
        address indexed user,
        uint256 amount,
        uint256 timestamp
    );

    event PendingRewardAdded(
        address indexed user,
        uint256 amount,
        string activity,
        uint256 timestamp
    );

    event RewardMinterAdded(address indexed minter);
    event RewardMinterRemoved(address indexed minter);

    // Modifiers
    modifier onlyRegistered() {
        require(
            ENS_CONTRACT.isRegistered(msg.sender),
            "ChatToken: User not registered"
        );
        _;
    }

    modifier onlyRewardMinter() {
        require(
            _rewardMinters[msg.sender] || msg.sender == owner(),
            "ChatToken: Not authorized to mint rewards"
        );
        _;
    }

    modifier validAddress(address user) {
        require(user != address(0), "ChatToken: Invalid address");
        require(
            ENS_CONTRACT.isRegistered(user),
            "ChatToken: User not registered"
        );
        _;
    }

    constructor(address _ensContract,
        address initialOwner
    ) ERC20("ChatToken", "CHAT") Ownable(initialOwner) {
        require(_ensContract != address(0), "ChatToken: Invalid ENS contract");
        ENS_CONTRACT = IChainChatENS(_ensContract);

        // Initialize activity rewards
        _activityRewards["daily_login"] = DAILY_REWARD;
        _activityRewards["send_message"] = MESSAGE_REWARD;
        _activityRewards["create_group"] = GROUP_CREATION_REWARD;
        _activityRewards["invite_friend"] = FRIEND_INVITE_REWARD;
        _activityRewards["complete_profile"] = PROFILE_COMPLETION_REWARD;

        // Mint initial supply to owner (for initial distribution)
        _mint(owner(), 1000000 * 10 ** 18); // 1M tokens
    }

    /**
     * @dev Claim daily reward
     */
    function claimDailyReward()
        external
        onlyRegistered
        nonReentrant
        whenNotPaused
    {
        require(
            canClaimDaily(msg.sender),
            "ChatToken: Daily reward already claimed"
        );

        _lastClaimTime[msg.sender] = block.timestamp;
        _totalEarned[msg.sender] += DAILY_REWARD;

        _mint(msg.sender, DAILY_REWARD);

        emit DailyRewardClaimed(msg.sender, DAILY_REWARD, block.timestamp);
        emit TokensRewarded(
            msg.sender,
            DAILY_REWARD,
            "daily_login",
            block.timestamp
        );
    }

    /**
     * @dev Reward user for activity (called by authorized contracts)
     * @param user Address of the user to reward
     * @param activity Type of activity
     */
    function rewardActivity(
        address user,
        string memory activity
    ) external onlyRewardMinter validAddress(user) nonReentrant whenNotPaused {
        uint256 rewardAmount = _activityRewards[activity];
        require(rewardAmount > 0, "ChatToken: Unknown activity");

        // Special handling for message rewards (limited per day)
        if (keccak256(bytes(activity)) == keccak256(bytes("send_message"))) {
            uint256 today = block.timestamp / 86400; // Current day
            require(
                _dailyMessageCount[user][today] < MAX_DAILY_MESSAGE_REWARDS,
                "ChatToken: Daily message reward limit reached"
            );
            _dailyMessageCount[user][today]++;
        }

        _activityCount[user][activity]++;
        _totalEarned[user] += rewardAmount;

        _mint(user, rewardAmount);

        emit TokensRewarded(user, rewardAmount, activity, block.timestamp);
    }

    /**
     * @dev Add pending reward (for delayed claiming)
     * @param user Address of the user
     * @param amount Amount to add to pending rewards
     * @param activity Activity that earned the reward
     */
    function addPendingReward(
        address user,
        uint256 amount,
        string memory activity
    ) external onlyRewardMinter validAddress(user) nonReentrant whenNotPaused {
        _pendingRewards[user] += amount;
        emit PendingRewardAdded(user, amount, activity, block.timestamp);
    }

    /**
     * @dev Claim pending rewards
     */
    function claimPendingRewards()
        external
        onlyRegistered
        nonReentrant
        whenNotPaused
    {
        uint256 pending = _pendingRewards[msg.sender];
        require(pending > 0, "ChatToken: No pending rewards");

        _pendingRewards[msg.sender] = 0;
        _totalEarned[msg.sender] += pending;

        _mint(msg.sender, pending);

        emit TokensRewarded(
            msg.sender,
            pending,
            "pending_claim",
            block.timestamp
        );
    }

    /**
     * @dev Check if user can claim daily reward
     * @param user Address of the user
     */
    function canClaimDaily(address user) public view returns (bool) {
        return block.timestamp >= _lastClaimTime[user] + DAILY_CLAIM_COOLDOWN;
    }

    /**
     * @dev Get pending rewards for a user
     * @param user Address of the user
     */
    function getPendingRewards(address user) external view returns (uint256) {
        return _pendingRewards[user];
    }

    /**
     * @dev Get last claim time for a user
     * @param user Address of the user
     */
    function getLastClaimTime(address user) external view returns (uint256) {
        return _lastClaimTime[user];
    }

    /**
     * @dev Get total tokens earned by a user
     * @param user Address of the user
     */
    function getTotalEarned(address user) external view returns (uint256) {
        return _totalEarned[user];
    }

    /**
     * @dev Get activity count for a user
     * @param user Address of the user
     * @param activity Activity name
     */
    function getActivityCount(
        address user,
        string memory activity
    ) external view returns (uint256) {
        return _activityCount[user][activity];
    }

    /**
     * @dev Get daily message count for a user
     * @param user Address of the user
     * @param day Day (timestamp / 86400)
     */
    function getDailyMessageCount(
        address user,
        uint256 day
    ) external view returns (uint256) {
        return _dailyMessageCount[user][day];
    }

    /**
     * @dev Get reward amount for an activity
     * @param activity Activity name
     */
    function getActivityReward(
        string memory activity
    ) external view returns (uint256) {
        return _activityRewards[activity];
    }

    /**
     * @dev Set reward amount for an activity (only owner)
     * @param activity Activity name
     * @param amount Reward amount
     */
    function setActivityReward(
        string memory activity,
        uint256 amount
    ) external onlyOwner {
        _activityRewards[activity] = amount;
    }

    /**
     * @dev Add reward minter (only owner)
     * @param minter Address to add as reward minter
     */
    function addRewardMinter(address minter) external onlyOwner {
        require(minter != address(0), "ChatToken: Invalid minter address");
        _rewardMinters[minter] = true;
        emit RewardMinterAdded(minter);
    }

    /**
     * @dev Remove reward minter (only owner)
     * @param minter Address to remove as reward minter
     */
    function removeRewardMinter(address minter) external onlyOwner {
        _rewardMinters[minter] = false;
        emit RewardMinterRemoved(minter);
    }

    /**
     * @dev Check if address is reward minter
     * @param minter Address to check
     */
    function isRewardMinter(address minter) external view returns (bool) {
        return _rewardMinters[minter];
    }

    /**
     * @dev Mint tokens directly (only owner, for special events)
     * @param to Address to mint tokens to
     * @param amount Amount to mint
     * @param reason Reason for minting
     */
    function mintSpecial(
        address to,
        uint256 amount,
        string memory reason
    ) external onlyOwner validAddress(to) nonReentrant whenNotPaused {
        _totalEarned[to] += amount;
        _mint(to, amount);
        emit TokensRewarded(to, amount, reason, block.timestamp);
    }

    /**
     * @dev Burn tokens from user's balance (only owner or user themselves)
     * @param amount Amount to burn
     */
    function burn(uint256 amount) external nonReentrant whenNotPaused {
        _burn(msg.sender, amount);
    }

    /**
     * @dev Burn tokens from specified address (only owner)
     * @param from Address to burn tokens from
     * @param amount Amount to burn
     */
    function burnFrom(
        address from,
        uint256 amount
    ) external onlyOwner nonReentrant whenNotPaused {
        _burn(from, amount);
    }

    /**
     * @dev Get user statistics
     * @param user Address of the user
     */
    function getUserStats(
        address user
    )
        external
        view
        returns (
            uint256 balance,
            uint256 totalEarned,
            uint256 pendingRewards,
            uint256 lastClaimTime,
            bool canClaim
        )
    {
        return (
            balanceOf(user),
            _totalEarned[user],
            _pendingRewards[user],
            _lastClaimTime[user],
            canClaimDaily(user)
        );
    }

    /**
     * @dev Get platform statistics
     */
    function getPlatformStats()
        external
        view
        returns (
            uint256 totalSupply_,
            uint256 totalHolders,
            uint256 totalRewardsDistributed
        )
    {
        // Note: totalHolders would need to be tracked separately in a real implementation
        return (
            totalSupply(),
            0, // Placeholder - would need separate tracking
            0 // Placeholder - would need separate tracking
        );
    }

    /**
     * @dev Emergency function to pause the contract
     */
    function pause() external onlyOwner {
        _pause();
    }

    /**
     * @dev Unpause the contract
     */
    function unpause() external onlyOwner {
        _unpause();
    }

    /**
     * @dev Get time until next daily reward claim
     * @param user Address of the user
     */
    function getTimeUntilNextClaim(
        address user
    ) external view returns (uint256) {
        if (canClaimDaily(user)) {
            return 0;
        }
        return (_lastClaimTime[user] + DAILY_CLAIM_COOLDOWN) - block.timestamp;
    }

    /**
     * @dev Batch reward multiple users (only reward minter)
     * @param users Array of user addresses
     * @param amounts Array of reward amounts
     * @param activity Activity type
     */
    function batchReward(
        address[] memory users,
        uint256[] memory amounts,
        string memory activity
    ) external onlyRewardMinter nonReentrant whenNotPaused {
        require(
            users.length == amounts.length,
            "ChatToken: Array length mismatch"
        );
        require(users.length <= 100, "ChatToken: Batch too large");

        for (uint256 i = 0; i < users.length; i++) {
            address user = users[i];
            uint256 amount = amounts[i];

            require(
                ENS_CONTRACT.isRegistered(user),
                "ChatToken: User not registered"
            );
            require(amount > 0, "ChatToken: Invalid amount");

            _totalEarned[user] += amount;
            _mint(user, amount);

            emit TokensRewarded(user, amount, activity, block.timestamp);
        }
    }

    /**
     * @dev Get leaderboard of top token earners
     * @param limit Number of top earners to return
     */
    function getTopEarners(
        uint256 limit
    ) external pure returns (address[] memory, uint256[] memory) {
        // Note: This is a simplified implementation
        // In practice, you'd want to maintain a sorted list or use an off-chain indexer
        address[] memory topEarners = new address[](limit);
        uint256[] memory earnings = new uint256[](limit);

        // This would need to be implemented with proper data structures
        // for efficiency in a production contract

        return (topEarners, earnings);
    }

    /**
     * @dev Calculate reward multiplier based on user activity
     * @param user Address of the user
     */
    function getRewardMultiplier(address user) external view returns (uint256) {
        // Base multiplier is 100 (1.0x)
        uint256 multiplier = 100;

        // Increase multiplier based on various factors
        uint256 totalEarned = _totalEarned[user];

        if (totalEarned >= 10000 * 10 ** 18) {
            multiplier += 50; // 1.5x for high earners
        } else if (totalEarned >= 1000 * 10 ** 18) {
            multiplier += 25; // 1.25x for medium earners
        } else if (totalEarned >= 100 * 10 ** 18) {
            multiplier += 10; // 1.1x for active users
        }

        return multiplier;
    }

    /**
     * @dev Override transfer to include hooks
     */
    // function _transfer(
    //     address from,
    //     address to,
    //     uint256 amount
    // ) internal override {
    //     require(!paused(), "ChatToken: Token transfers paused");
    //     super._transfer(from, to, amount);
    // }

    /**
     * @dev Override mint to include hooks
     */
    function _mintWithChecks(address to, uint256 amount) internal {
    require(!paused(), "ChatToken: Token minting paused");
    super._mint(to, amount);
}

}
