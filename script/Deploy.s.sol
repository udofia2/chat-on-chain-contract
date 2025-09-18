// SPDX-License-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script, console} from "@forge-std/Script.sol";
import {ChainChatENS} from "../src/ChainChatENS.sol";
import {ChainChatFriends} from "../src/ChainChatFriends.sol";
import {ChainChatGroups} from "../src/ChainChatGroups.sol";
import {ChatToken} from "../src/ChatToken.sol";
import {GroupCore} from "../src/groupchat/GroupCore.sol";
import {GroupAccess} from "../src/groupchat/GroupAccess.sol";
import {GroupQuery} from "../src/groupchat/GroupQuery.sol";

contract DeployScript is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("Deploying contracts with deployer:", deployer);
        console.log("Deployer balance:", deployer.balance);

        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy ChainChatENS
        ChainChatENS ensContract = new ChainChatENS();
        console.log("ChainChatENS deployed at:", address(ensContract));

        // 2. Deploy ChatToken
        ChatToken chatToken = new ChatToken(address(ensContract), deployer);
        console.log("ChatToken deployed at:", address(chatToken));

        // 3. Deploy ChainChatFriends
        ChainChatFriends friendsContract = new ChainChatFriends(address(ensContract));
        console.log("ChainChatFriends deployed at:", address(friendsContract));

        // 4. Deploy GroupChat components
        GroupAccess accessContract = new GroupAccess(address(ensContract), address(0), deployer);
        console.log("GroupAccess deployed at:", address(accessContract));

        GroupCore coreContract = new GroupCore(address(ensContract), address(accessContract), deployer);
        console.log("GroupCore deployed at:", address(coreContract));

        accessContract.setCoreContract(address(coreContract));
        console.log("GroupAccess updated with GroupCore address");

        GroupQuery queryContract = new GroupQuery(address(coreContract));
        console.log("GroupQuery deployed at:", address(queryContract));

        // 5. Deploy ChainChatGroups facade
        ChainChatGroups groupsContract = new ChainChatGroups(address(coreContract), address(accessContract), address(queryContract));
        console.log("ChainChatGroups deployed at:", address(groupsContract));

        // 6. Set up permissions
        chatToken.addRewardMinter(address(friendsContract));
        chatToken.addRewardMinter(address(groupsContract));
        console.log("Added contracts as reward minters");

        vm.stopBroadcast();

        // Save deployment addresses
        _writeDeploymentInfo(
            address(ensContract),
            address(chatToken),
            address(friendsContract),
            address(groupsContract),
            address(coreContract),
            address(accessContract),
            address(queryContract)
        );
    }

    function _writeDeploymentInfo(
        address ens,
        address token,
        address friends,
        address groups,
        address core,
        address access,
        address query
    ) internal {
        string memory deploymentInfo = string(abi.encodePacked(
            "# ChainChat Contract Deployment\n\n",
            "Network: ", vm.toString(block.chainid), "\n",
            "Block: ", vm.toString(block.number), "\n",
            "Timestamp: ", vm.toString(block.timestamp), "\n\n",
            "## Contract Addresses\n\n",
            "ChainChatENS: ", vm.toString(ens), "\n",
            "ChatToken: ", vm.toString(token), "\n",
            "ChainChatFriends: ", vm.toString(friends), "\n",
            "ChainChatGroups: ", vm.toString(groups), "\n",
            "GroupCore: ", vm.toString(core), "\n",
            "GroupAccess: ", vm.toString(access), "\n",
            "GroupQuery: ", vm.toString(query), "\n\n",
            "## Environment Variables for Frontend\n\n",
            "VITE_ENS_CONTRACT_ADDRESS=", vm.toString(ens), "\n",
            "VITE_CHAT_TOKEN_CONTRACT_ADDRESS=", vm.toString(token), "\n",
            "VITE_FRIENDS_CONTRACT_ADDRESS=", vm.toString(friends), "\n",
            "VITE_GROUPS_CONTRACT_ADDRESS=", vm.toString(groups), "\n"
        ));

        vm.writeFile("deployment.md", deploymentInfo);
        console.log("Deployment info written to deployment.md");
    }
}

contract DeployTestnet is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("TESTNET_PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("Deploying contracts with deployer:", deployer);
        console.log("Deployer balance:", deployer.balance);

        vm.startBroadcast(deployerPrivateKey);

        ChainChatENS ensContract = new ChainChatENS();
        console.log("ChainChatENS deployed at:", address(ensContract));

        ChatToken chatToken = new ChatToken(address(ensContract), deployer);
        console.log("ChatToken deployed at:", address(chatToken));

        ChainChatFriends friendsContract = new ChainChatFriends(address(ensContract));
        console.log("ChainChatFriends deployed at:", address(friendsContract));

        GroupAccess accessContract = new GroupAccess(address(ensContract), address(0), deployer);
        console.log("GroupAccess deployed at:", address(accessContract));

        GroupCore coreContract = new GroupCore(address(ensContract), address(accessContract), deployer);
        console.log("GroupCore deployed at:", address(coreContract));

        accessContract.setCoreContract(address(coreContract));
        console.log("GroupAccess updated with GroupCore address");

        GroupQuery queryContract = new GroupQuery(address(coreContract));
        console.log("GroupQuery deployed at:", address(queryContract));

        ChainChatGroups groupsContract = new ChainChatGroups(address(coreContract), address(accessContract), address(queryContract));
        console.log("ChainChatGroups deployed at:", address(groupsContract));

        chatToken.addRewardMinter(address(friendsContract));
        chatToken.addRewardMinter(address(groupsContract));
        console.log("Added contracts as reward minters");

        vm.stopBroadcast();

        _writeDeploymentInfo(
            address(ensContract),
            address(chatToken),
            address(friendsContract),
            address(groupsContract),
            address(coreContract),
            address(accessContract),
            address(queryContract)
        );
    }

    function _writeDeploymentInfo(
        address ens,
        address token,
        address friends,
        address groups,
        address core,
        address access,
        address query
    ) internal {
        string memory deploymentInfo = string(abi.encodePacked(
            "# ChainChat Contract Deployment (Testnet)\n\n",
            "Network: ", vm.toString(block.chainid), "\n",
            "Block: ", vm.toString(block.number), "\n",
            "Timestamp: ", vm.toString(block.timestamp), "\n\n",
            "## Contract Addresses\n\n",
            "ChainChatENS: ", vm.toString(ens), "\n",
            "ChatToken: ", vm.toString(token), "\n",
            "ChainChatFriends: ", vm.toString(friends), "\n",
            "ChainChatGroups: ", vm.toString(groups), "\n",
            "GroupCore: ", vm.toString(core), "\n",
            "GroupAccess: ", vm.toString(access), "\n",
            "GroupQuery: ", vm.toString(query), "\n\n",
            "## Environment Variables for Frontend\n\n",
            "VITE_ENS_CONTRACT_ADDRESS=", vm.toString(ens), "\n",
            "VITE_CHAT_TOKEN_CONTRACT_ADDRESS=", vm.toString(token), "\n",
            "VITE_FRIENDS_CONTRACT_ADDRESS=", vm.toString(friends), "\n",
            "VITE_GROUPS_CONTRACT_ADDRESS=", vm.toString(groups), "\n"
        ));

        vm.writeFile("deployment_testnet.md", deploymentInfo);
        console.log("Deployment info written to deployment_testnet.md");
    }
}

contract VerifyContracts is Script {
    function run() view external {
        address ensAddress = vm.envAddress("ENS_CONTRACT_ADDRESS");
        address tokenAddress = vm.envAddress("TOKEN_CONTRACT_ADDRESS");
        address friendsAddress = vm.envAddress("FRIENDS_CONTRACT_ADDRESS");
        address groupsAddress = vm.envAddress("GROUPS_CONTRACT_ADDRESS");
        address coreAddress = vm.envAddress("CORE_CONTRACT_ADDRESS");
        address accessAddress = vm.envAddress("ACCESS_CONTRACT_ADDRESS");
        address queryAddress = vm.envAddress("QUERY_CONTRACT_ADDRESS");

        console.log("Verifying contracts...");
        console.log("ChainChatENS:", ensAddress);
        console.log("ChatToken:", tokenAddress);
        console.log("ChainChatFriends:", friendsAddress);
        console.log("ChainChatGroups:", groupsAddress);
        console.log("GroupCore:", coreAddress);
        console.log("GroupAccess:", accessAddress);
        console.log("GroupQuery:", queryAddress);
    }
}