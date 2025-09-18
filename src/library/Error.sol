// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

library Error {
        error UserAlreadyMember();
    error GroupFull();
    error CannotRemoveCreator();
    error UserNotMember();
    
    error serNotRegistered();
    error UserAlreadyAdmin();
    error UserNotAdmin();
    error CannotRemoveLastAdmin();
    
    error CreatorCannotLeave();

    error UserNotRegistered();
    error InvalidAddress();
    error NotGroupAdmin();
    error MaxMembersTooLow();
    error MaxMembersTooHigh();
    error OnlyCreatorCanTransfer();
    error NotGroupMember();
    error NoFundsToWithdraw();
    error WithdrawalFailed();


    error InvalidGroupNameLength();
    error DescriptionTooLong();
    error InsufficientFee();
    error GroupDoesNotExist();
    error GroupInactive();

    error Unauthorized();
    
    error EmptySearchQuery();
}