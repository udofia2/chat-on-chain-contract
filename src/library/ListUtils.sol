// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title ListUtils
 * @dev Library for array operations
 */
library ListUtils {
    /**
     * @dev Push an item to a storage array
     */
    function push(address[] storage array, address item) internal {
        array.push(item);
    }

    /**
     * @dev Remove an item from a sto   rage array
     */
    function remove(address[] storage array, address item) internal {
        for (uint256 i = 0; i < array.length; i++) {
            if (array[i] == item) {
                array[i] = array[array.length - 1];
                array.pop();
                break;
            }
        }
    }

    /**
     * @dev Push an item to a storage array
     */
    function push(uint256[] storage array, uint256 item) internal {
        array.push(item);
    }

    /**
     * @dev Remove an item from a storage array
     */
    function remove(uint256[] storage array, uint256 item) internal {
        for (uint256 i = 0; i < array.length; i++) {
            if (array[i] == item) {
                array[i] = array[array.length - 1];
                array.pop();
                break;
            }
        }
    }
}