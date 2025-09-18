// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title StringUtils
 * @dev Library for string utility functions
 */
library StringUtils {
    /**
     * @dev Check if string contains substring (case insensitive)
     * @param str The string to search in
     * @param substr The substring to search for
     * @return bool Whether the substring is found
     */
    function contains(string memory str, string memory substr) internal pure returns (bool) {
        bytes memory strBytes = bytes(str);
        bytes memory substrBytes = bytes(substr);

        if (substrBytes.length > strBytes.length) {
            return false;
        }

        for (uint256 i = 0; i <= strBytes.length - substrBytes.length; i++) {
            bool found = true;
            for (uint256 j = 0; j < substrBytes.length; j++) {
                if (toLower(strBytes[i + j]) != toLower(substrBytes[j])) {
                    found = false;
                    break;
                }
            }
            if (found) {
                return true;
            }
        }

        return false;
    }

    /**
     * @dev Convert character to lowercase
     * @param char The character to convert
     * @return bytes1 The lowercase character
     */
    function toLower(bytes1 char) internal pure returns (bytes1) {
        if (char >= 0x41 && char <= 0x5A) {
            return bytes1(uint8(char) + 32);
        }
        return char;
    }
}