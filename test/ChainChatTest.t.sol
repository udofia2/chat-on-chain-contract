// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// import "@forge-std/Test.sol";
// import "../src/ChainChatENS.sol";
// import "../src/ChainChatFriends.sol";
// import "../src/ChainChatGroups.sol";
// import "../src/ChatToken.sol";

// contract ChainChatTest is Test {
//     ChainChatENS public ensContract;
//     ChainChatFriends public friendsContract;
//     ChainChatGroups public groupsContract;
//     ChatToken public chatToken;

//     address public alice = makeAddr("alice");
//     address public bob = makeAddr("bob");
//     address public charlie = makeAddr("charlie");

//     uint256 public constant REGISTRATION_FEE = 0.01 ether;

//     function setUp() public {
//         // Deploy contracts
//         ensContract = new ChainChatENS();
//         chatToken = new ChatToken(address(ensContract));
//         friendsContract = new ChainChatFriends(address(ensContract));
//         groupsContract = new ChainChatGroups(address(ensContract));

//         // Set up permissions
//         chatToken.addRewardMinter(address(friendsContract));
//         chatToken.addRewardMinter(address(groupsContract));

//         // Fund test accounts
//         vm.deal(alice, 10 ether);
//         vm.deal(bob, 10 ether);
//         vm.deal(charlie, 10 ether);
//     }

//     function testENSRegistration() public {
//         vm.startPrank(alice);
        
//         // Check username availability
//         assertTrue(ensContract.isAvailable("alice"));
        
//         // Register username
//         uint256 tokenId = ensContract.register{value: REGISTRATION_FEE}("alice");
        
//         // Verify registration
//         assertEq(tokenId, 1);
//         assertEq(ensContract.getUsername(alice), "alice");
//         assertEq(ensContract.getOwner("alice"), alice);
//         assertTrue(ensContract.isRegistered(alice));
//         assertFalse(ensContract.isAvailable("alice"));
        
//         // Check profile
//         ChainChatENS.Profile memory profile = ensContract.getProfile(alice);
//         assertEq(profile.username, "alice");
//         assertTrue(profile.exists);
        
//         vm.stopPrank();
//     }

//     function testENSProfileUpdate() public {
//         // Register first
//         vm.prank(alice);
//         ensContract.register{value: REGISTRATION_FEE}("alice");
        
//         vm.startPrank(alice);
        
//         // Update bio
//         ensContract.setBio("Web3 enthusiast");
        
//         // Update avatar
//         ensContract.setAvatar("QmSomeIPFSHash");
        
//         // Check updates
//         ChainChatENS.Profile memory profile = ensContract.getProfile(alice);
//         assertEq(profile.bio, "Web3 enthusiast");
//         assertEq(profile.avatarHash, "QmSomeIPFSHash");
        
//         vm.stopPrank();
//     }

//     function testFriendRequests() public {
//         // Register users
//         vm.prank(alice);
//         ensContract.register{value: REGISTRATION_FEE}("alice");
        
//         vm.prank(bob);
//         ensContract.register{value: REGISTRATION_FEE}("bob");
        
//         vm.startPrank(alice);
        
//         // Send friend request
//         friendsContract.sendFriendRequest(bob, "Let's be friends!");
        
//         // Check request exists
//         assertTrue(friendsContract.friendRequestExists(alice, bob));
        
//         vm.stopPrank();
        
//         vm.startPrank(bob);
        
//         // Accept friend request
//         friendsContract.acceptFriendRequest(alice);
        
//         // Verify friendship
//         assertTrue(friendsContract.areFriends(alice, bob));
//         assertTrue(friendsContract.areFriends(bob, alice));
//         assertEq(friendsContract.getFriendCount(alice), 1);
//         assertEq(friendsContract.getFriendCount(bob), 1);
        
//         vm.stopPrank();
//     }

//     function testGroupCreation() public {
//         // Register user
//         vm.prank(alice);
//         ensContract.register{value: REGISTRATION_FEE}("alice");
        
//         vm.startPrank(alice);
        
//         // Create group
//         uint256 groupId = groupsContract.createGroup{value: 0.001 ether}(
//             "Web3 Builders",
//             "A group for Web3 developers",
//             "QmGroupAvatarHash",
//             ChainChatGroups.GroupType.Public,
//             true
//         );
        
//         // Verify group creation
//         assertEq(groupId, 1);
//         assertTrue(groupsContract.isMember(groupId, alice));
//         assertTrue(groupsContract.isAdmin(groupId, alice));
        
//         ChainChatGroups.Group memory group = groupsContract.getGroup(groupId);
//         assertEq(group.name, "Web3 Builders");
//         assertEq(group.creator, alice);
//         assertEq(group.memberCount, 1);
        
//         vm.stopPrank();
//     }

//     function testChatTokenRewards() public {
//         // Register user
//         vm.prank(alice);
//         ensContract.register{value: REGISTRATION_FEE}("alice");
        
//         vm.startPrank(alice);
        
//         // Check initial balance
//         assertEq(chatToken.balanceOf(alice), 0);
//         assertTrue(chatToken.canClaimDaily(alice));
        
//         // Claim daily reward
//         chatToken.claimDailyReward();
        
//         // Check balance after claim
//         assertEq(chatToken.balanceOf(alice), 10 * 10**18); // 10 tokens
//         assertFalse(chatToken.canClaimDaily(alice));
        
//         vm.stopPrank();
//     }

//     function testGroupMemberManagement() public {
//         // Register users
//         vm.prank(alice);
//         ensContract.register{value: REGISTRATION_FEE}("alice");
        
//         vm.prank(bob);
//         ensContract.register{value: REGISTRATION_FEE}("bob");
        
//         vm.prank(charlie);
//         ensContract.register{value: REGISTRATION_FEE}("charlie");
        
//         // Alice creates group
//         vm.prank(alice);
//         uint256 groupId = groupsContract.createGroup{value: 0.001 ether}(
//             "Test Group",
//             "A test group",
//             "",
//             ChainChatGroups.GroupType.Public,
//             true
//         );
        
//         vm.startPrank(alice);
        
//         // Add Bob as member
//         groupsContract.addMember(groupId, bob);
//         assertTrue(groupsContract.isMember(groupId, bob));
        
//         // Make Bob an admin
//         groupsContract.addAdmin(groupId, bob);
//         assertTrue(groupsContract.isAdmin(groupId, bob));
        
//         vm.stopPrank();
        
//         // Bob adds Charlie
//         vm.prank(bob);
//         groupsContract.addMember(groupId, charlie);
//         assertTrue(groupsContract.isMember(groupId, charlie));
        
//         // Check member count
//         ChainChatGroups.Group memory group = groupsContract.getGroup(groupId);
//         assertEq(group.memberCount, 3);
//     }

//     function testInvalidOperations() public {
//         // Test registration with invalid username
//         vm.prank(alice);
//         vm.expectRevert("ChainChatENS: Invalid username length");
//         ensContract.register{value: REGISTRATION_FEE}("ab"); // Too short
        
//         // Test friend request to unregistered user
//         vm.prank(alice);
//         ensContract.register{value: REGISTRATION_FEE}("alice");
        
//         vm.prank(alice);
//         vm.expectRevert("ChainChatFriends: Target user not registered");
//         friendsContract.sendFriendRequest(bob, "Hello");
        
//         // Test group operations without registration
//         vm.prank(bob);
//         vm.expectRevert("ChainChatGroups: User not registered");
//         groupsContract.createGroup{value: 0.001 ether}(
//             "Test",
//             "Test",
//             "",
//             ChainChatGroups.GroupType.Public,
//             true
//         );
//     }

//     function testTokenRewardMinting() public {
//         // Register users
//         vm.prank(alice);
//         ensContract.register{value: REGISTRATION_FEE}("alice");
        
//         // Test reward minting by authorized contract
//         vm.prank(address(friendsContract));
//         chatToken.rewardActivity(alice, "send_message");
        
//         assertEq(chatToken.balanceOf(alice), 1 * 10**18); // 1 token for message
//     }

//     function testContractInteractions() public {
//         // Register users and create friendship
//         vm.prank(alice);
//         ensContract.register{value: REGISTRATION_FEE}("alice");
        
//         vm.prank(bob);
//         ensContract.register{value: REGISTRATION_FEE}("bob");
        
//         // Send and accept friend request
//         vm.prank(alice);
//         friendsContract.sendFriendRequest(bob, "Friends?");
        
//         vm.prank(bob);
//         friendsContract.acceptFriendRequest(alice);
        
//         // Create group and add friend
//         vm.prank(alice);
//         uint256 groupId = groupsContract.createGroup{value: 0.001 ether}(
//             "Friends Group",
//             "Group for friends",
//             "",
//             ChainChatGroups.GroupType.Private,
//             false
//         );
        
//         vm.prank(alice);
//         groupsContract.addMember(groupId, bob);
        
//         // Verify all relationships
//         assertTrue(friendsContract.areFriends(alice, bob));
//         assertTrue(groupsContract.isMember(groupId, alice));
//         assertTrue(groupsContract.isMember(groupId, bob));
//     }

//     receive() external payable {}
// }